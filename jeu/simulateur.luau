-- Petit faux Roblox : fait tourner les vrais scripts du jeu sans Studio, avec une horloge simulée.
-- Un monde pour le serveur, un par joueur, et entre eux ce que Roblox recopie : attributs, sièges, messages, positions.
-- Limites : ni physique, ni image, ni son, ni vocal. Les essais dans Studio restent nécessaires.
local fs, luau, rbx = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")

local function ensemble(mots: string): { [string]: boolean }
	local t = {}
	for mot in mots:gmatch("%S+") do
		t[mot] = true
	end
	return t
end
-- Ce que le simulateur joue lui-même. Le reste vient des vrais objets du fichier : un nom inventé y est refusé.
local EVENEMENTS = {
	AttributeChanged = "Instance",
	Triggered = "ProximityPrompt",
	MouseClick = "ClickDetector",
	Activated = "GuiButton",
	OnClientEvent = "RemoteEvent",
	OnServerEvent = "RemoteEvent",
	PlayerAdded = "Players",
	PlayerRemoving = "Players",
	CharacterAdded = "Player",
	CharacterRemoving = "Player",
	Died = "Humanoid",
	Seated = "Humanoid",
	PromptGamePassPurchaseFinished = "MarketplaceService",
	PreRender = "RunService",
	InputBegan = "UserInputService",
}
local SIMULEES = ensemble(
	"Occupant SeatPart Part1 Character LocalPlayer CurrentCamera OnServerInvoke ProcessReceipt ReducedMotionEnabled UserId "
		.. "AbsoluteSize SelectedObject PreferredInput GuiState"
)
-- Lune ne connaît pas encore UIShadow : un objet neutre en tient lieu, avec ses seules vraies propriétés.
local OMBRE = ensemble("Mode BlurRadius Offset Spread Inset ShowBehindParent Color Transparency ZIndex Enabled")

local function copie(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local t = {}
	for k, x in v do
		t[k] = copie(x)
	end
	return t
end

return function(fichier: string)
	local sim = {
		heure = 1766900000,
		pas = 1 / 60,
		clients = {},
		clientDe = {},
		magasin = {},
		magasinEnPanne = false,
		seatPartBloque = false, -- bug connu de Roblox : SeatPart reste rempli après un départ
		emissions = {},
		messages = {},
		avertissements = {}, -- ce que les scripts écrivent avec warn
	} :: any

	-- Horloge et tâches
	local attente, numero = {}, 0
	local function reprendre(fil: thread, ...: any)
		local ok, e = coroutine.resume(fil, ...)
		if not ok then
			error(`{e}\n{debug.traceback(fil)}`, 0)
		end
	end
	local function lancer(f: any, ...: any): thread
		local fil = if type(f) == "thread" then f else coroutine.create(f)
		reprendre(fil, ...)
		return fil
	end
	local function plusTard(duree: number, fil: thread, ...: any)
		numero += 1
		table.insert(attente, { quand = sim.heure + math.max(duree, 0.001), n = numero, fil = fil, args = table.pack(...) })
	end
	local task = {
		spawn = lancer,
		delay = function(duree, f, ...)
			plusTard(duree, coroutine.create(f), ...)
		end,
		wait = function(duree)
			local depuis = sim.heure
			plusTard(duree or 0, coroutine.running())
			coroutine.yield()
			return sim.heure - depuis
		end,
	}

	local function creerMonde(): any
		local natif = rbx.deserializePlace(fs.readFile(fichier))
		local monde = { parCle = {}, assisSur = {}, quittes = {}, rendu = {} } :: any
		local proxys, natifs, props, signaux, cles, ombres, meta = {}, {}, {}, {}, {}, {}, {} :: any

		-- Un objet Roblox = un seul proxy, pour servir de clé dans une table comme dans le vrai moteur.
		local function emballer(v: any): any
			if type(v) == "table" then
				local t = {}
				for k, x in v do
					t[k] = emballer(x)
				end
				return t
			elseif typeof(v) ~= "Instance" then
				return v
			end
			local id = v:GetDebugId()
			if not proxys[id] then
				local p = setmetatable({}, meta)
				proxys[id], natifs[p], props[p], signaux[p] = p, v, {}, {}
			end
			return proxys[id]
		end
		monde.emballer, monde.natifs = emballer, natifs

		local function signal(p: any, nom: string): any
			local s = signaux[p][nom]
			if not s then
				s = { liens = {} }
				function s:Connect(f)
					table.insert(s.liens, f)
					local lien = { Connected = true }
					function lien:Disconnect()
						lien.Connected = false
						local i = table.find(s.liens, f)
						if i then
							table.remove(s.liens, i)
						end
					end
					return lien
				end
				signaux[p][nom] = s
			end
			return s
		end
		local function tirer(p: any, nom: string, ...: any)
			local s = signaux[p][nom]
			for _, f in if s then table.clone(s.liens) else {} do
				lancer(f, ...)
			end
		end
		local function simuler(p: any, nom: string, valeur: any)
			if props[p][nom] ~= valeur then
				props[p][nom] = valeur
				tirer(p, "prop:" .. nom)
			end
		end
		monde.tirer, monde.simuler = tirer, simuler

		-- Le même objet existe dans chaque monde, sous la même clé.
		function monde.lier(cle: any, p: any): any
			monde.parCle[cle], cles[p] = p, cle
			return p
		end
		function monde.double(p: any, autre: any): any
			return autre.parCle[cles[p]]
		end
		local function doubles(p: any): { any }
			local t = {}
			for _, client in if monde == sim.serveur and cles[p] then sim.clients else {} do
				table.insert(t, client.parCle[cles[p]])
			end
			return t
		end

		-- Sièges : une soudure tient le joueur au siège. Bouger l'un entraîne l'autre, même ancré.
		local ASSIS = rbx.CFrame.new(0, 2, 0)
		local function placerSiege(siege: any, cadre: any)
			local n = natifs[siege]
			local soudure = n:FindFirstChild("SeatWeld")
			if soudure then
				natifs[props[emballer(soudure)].Part1].CFrame = cadre * ASSIS
			end
			n.CFrame = cadre
		end
		function monde.asseoir(siege: any, humanoid: any)
			local corps = humanoid.Parent.HumanoidRootPart
			local soudure = rbx.Instance.new("Weld")
			soudure.Name = "SeatWeld"
			soudure.Parent = natifs[siege]
			props[emballer(soudure)].Part1 = corps
			natifs[corps].CFrame = natifs[siege].CFrame * ASSIS
			monde.assisSur[humanoid] = siege
			simuler(humanoid, "SeatPart", siege)
			simuler(siege, "Occupant", humanoid)
			tirer(humanoid, "Seated", true, siege)
		end
		function monde.lever(humanoid: any, retardSoudure: number?)
			local siege = monde.assisSur[humanoid]
			if not siege then
				return
			end
			local function lacher()
				monde.quittes[siege] = { humanoid = humanoid, heure = sim.heure }
				monde.assisSur[humanoid] = nil
				natifs[siege].SeatWeld:Destroy()
				simuler(siege, "Occupant", nil)
			end
			if not sim.seatPartBloque then
				simuler(humanoid, "SeatPart", nil)
			end
			if retardSoudure then
				task.delay(retardSoudure, lacher)
			else
				lacher()
			end
			tirer(humanoid, "Seated", false, nil)
		end

		local methodes = {
			WaitForChild = function(p, nom)
				return (assert(p:FindFirstChild(nom), `{nom} introuvable dans {natifs[p]:GetFullName()}`))
			end,
			GetPropertyChangedSignal = function(p, nom)
				return signal(p, "prop:" .. nom)
			end,
			GetAttributeChangedSignal = function(p, nom)
				return signal(p, "attr:" .. nom)
			end,
			SetAttribute = function(p, nom, valeur)
				if natifs[p]:GetAttribute(nom) ~= valeur then
					natifs[p]:SetAttribute(nom, valeur)
					tirer(p, "attr:" .. nom)
					tirer(p, "AttributeChanged", nom)
					for _, d in doubles(p) do
						d:SetAttribute(nom, valeur)
					end
				end
			end,
			-- Workspace et RunService
			GetServerTimeNow = function()
				return sim.heure
			end,
			BulkMoveTo = function(_, parts, cadres)
				assert(#parts == #cadres, "autant de positions que de pièces")
				for i, part in parts do
					natifs[part].CFrame = cadres[i]
				end
			end,
			BindToRenderStep = function(_, nom, priorite, f)
				table.insert(monde.rendu, { nom = nom, priorite = priorite, f = f })
				table.sort(monde.rendu, function(a, b)
					return a.priorite < b.priorite
				end)
			end,
			Emit = function(p, nombre)
				table.insert(sim.emissions, { heure = sim.heure, monde = monde, gerbe = p, nombre = nombre })
			end,
			Play = function() end,
			Select = function(p, parent) -- GuiService : le plus petit SelectionOrder parmi ce qui se choisit
				local choix
				for _, o in parent:GetDescendants() do
					if o:IsA("GuiObject") and o.Selectable and o.Visible and not (choix and choix.SelectionOrder <= o.SelectionOrder) then
						choix = o
					end
				end
				p.SelectedObject = choix
			end,
			IsLoaded = function()
				return true
			end,
			BindToClose = function(_, f)
				sim.fermer = f
			end,
			BindAction = function() end,
			UnbindAction = function() end,
			-- Joueurs et personnages
			GetPlayers = function(p)
				return p:GetChildren()
			end,
			GetPlayerFromCharacter = function(p, perso)
				for _, joueur in p:GetChildren() do
					if joueur.Character == perso then
						return joueur
					end
				end
				return nil
			end,
			GetPlayerByUserId = function(p, id)
				for _, joueur in p:GetChildren() do
					if joueur.UserId == id then
						return joueur
					end
				end
				return nil
			end,
			HasAppearanceLoaded = function()
				return true
			end,
			AddAccessory = function(p, accessoire)
				accessoire.Parent = p.Parent
			end,
			PivotTo = function(p, cadre)
				local siege = monde.assisSur[p.Humanoid]
				if siege then
					natifs[siege].CFrame = cadre * ASSIS:Inverse()
				end
				natifs[p].HumanoidRootPart.CFrame = cadre
				for _, d in doubles(p) do
					d.HumanoidRootPart.CFrame = cadre
				end
			end,
			Sit = function(siege, humanoid)
				local q = monde.quittes[siege]
				if q and q.humanoid == humanoid and sim.heure - q.heure < 3 then
					return -- le pire cas : la doc parle de 3 s de refus sur le siège qu'on vient de quitter
				end
				monde.asseoir(siege, humanoid)
				for _, client in sim.clients do
					client.asseoir(monde.double(siege, client), monde.double(humanoid, client))
				end
			end,
			-- Réseau
			FireClient = function(p, joueur, ...)
				table.insert(sim.messages, { joueur = joueur.Name, texte = ... })
				local client = sim.clientDe[joueur.Name]
				if client then
					client.tirer(monde.double(p, client), "OnClientEvent", ...)
				end
			end,
			FireAllClients = function(p, ...)
				for _, client in sim.clients do
					client.tirer(monde.double(p, client), "OnClientEvent", ...)
				end
			end,
			FireServer = function(p, ...)
				local serveur = sim.serveur
				serveur.tirer(monde.double(p, serveur), "OnServerEvent", monde.double(monde.joueur, serveur), ...)
			end,
			InvokeServer = function(p, ...)
				local serveur = sim.serveur
				return monde.double(p, serveur).OnServerInvoke(monde.double(monde.joueur, serveur), ...)
			end,
			-- Services Roblox
			GetDataStore = function(_, nom)
				sim.magasin[nom] = sim.magasin[nom] or {}
				return {
					GetAsync = function(_, cle)
						assert(not sim.magasinEnPanne, "panne simulée")
						return copie(sim.magasin[nom][cle])
					end,
					SetAsync = function(_, cle, valeur)
						assert(not sim.magasinEnPanne, "panne simulée")
						sim.magasin[nom][cle] = copie(valeur)
					end,
				}
			end,
			Create = function(_, objet, _, buts)
				return {
					Play = function()
						for nom, valeur in buts do
							objet[nom] = valeur
						end
					end,
				}
			end,
		}

		function meta.__index(p, nom)
			local n = natifs[p]
			if ombres[p] and (OMBRE[nom] or nom == "ClassName") then
				return ombres[p][nom]
			elseif ombres[p] and nom == "IsA" then
				return function(_, classe)
					return classe == "UIShadow"
				end
			elseif SIMULEES[nom] then
				return props[p][nom]
			elseif EVENEMENTS[nom] and n:IsA(EVENEMENTS[nom]) then
				return signal(p, nom)
			elseif methodes[nom] then
				return methodes[nom]
			elseif nom == "Position" and n:IsA("BasePart") then
				return n.CFrame.Position
			end
			local v = n[nom]
			if type(v) == "function" then
				return function(_, ...)
					local args = table.pack(...)
					for i = 1, args.n do
						args[i] = natifs[args[i]] or args[i]
					end
					return emballer(v(n, table.unpack(args, 1, args.n)))
				end
			end
			return emballer(v)
		end
		function meta.__newindex(p, nom, valeur)
			local n = natifs[p]
			if ombres[p] and nom ~= "Parent" then
				assert(OMBRE[nom], nom .. " n'existe pas sur UIShadow")
				ombres[p][nom] = valeur
			elseif SIMULEES[nom] then
				simuler(p, nom, valeur)
			elseif nom == "CFrame" and n:IsA("Seat") then
				placerSiege(p, valeur)
			else
				n[nom] = natifs[valeur] or valeur
				tirer(p, "prop:" .. nom)
			end
		end
		function meta.__tostring(p)
			return natifs[p].Name
		end

		-- Lancer un script du jeu
		local env, modules = {} :: any, {}
		monde.jeu = emballer(natif)
		for _, nom in { "CFrame", "Color3", "Enum", "Font", "NumberRange", "UDim", "UDim2", "Vector2", "Vector3" } do
			env[nom] = (rbx :: any)[nom]
		end
		-- Lune oublie la deuxième valeur de ces deux-là : on passe par les points.
		for _, nom in { "ColorSequence", "NumberSequence" } do
			local point = (rbx :: any)[nom .. "Keypoint"].new
			env[nom] = {
				new = function(debut, fin)
					return (rbx :: any)[nom].new({ point(0, debut), point(1, if fin == nil then debut else fin) })
				end,
			}
		end
		env.Enum = setmetatable({ ApplyShadowMode = { Shape = "Shape", Text = "Text" } }, { __index = rbx.Enum })
		env.game, env.task = monde.jeu, task
		env.warn = function(...)
			local mots = table.pack(...)
			for i = 1, mots.n do
				mots[i] = tostring(mots[i])
			end
			table.insert(sim.avertissements, table.concat(mots, " "))
		end
		env.Instance = {
			new = function(classe)
				if classe == "UIShadow" then
					local p = emballer(rbx.Instance.new("Configuration"))
					ombres[p] = { ClassName = classe, Inset = false, Enabled = true }
					return p
				end
				return emballer(rbx.Instance.new(classe))
			end,
		}
		env.TweenInfo = {
			new = function(duree)
				return { Time = duree }
			end,
		}
		env.os = {
			clock = function() -- chaque appareil a sa propre horloge : seule GetServerTimeNow est commune
				return if monde == sim.serveur then sim.heure else sim.heure - 1234
			end,
		}
		function monde.lancer(script: any): any
			local sien = table.clone(env)
			sien.script = script
			local f = luau.load(script.Source, { debugName = `{script.Parent.Name}/{script.Name}`, environment = sien, injectGlobals = true })
			local resultat
			lancer(function()
				resultat = f()
			end)
			return resultat
		end
		function env.require(module: any): any
			if modules[module] == nil then
				modules[module] = monde.lancer(module)
			end
			return modules[module]
		end

		for i, objet in natif:GetDescendants() do
			monde.lier(i, emballer(objet))
		end
		return monde
	end

	sim.serveur = creerMonde()

	-- Le fichier doit contenir les scripts d'aujourd'hui, sinon on essaie une vieille version sans le savoir.
	local dossiers = { Commun = "src/commun/", Serveur = "src/serveur/", Client = "src/client/" }
	for _, objet in sim.serveur.jeu:GetDescendants() do
		if objet:IsA("LuaSourceContainer") and objet.Name ~= "Poses" then
			local genre = if objet.ClassName == "Script" then ".server" elseif objet.ClassName == "LocalScript" then ".client" else ""
			local source = `{dossiers[objet.Parent.Name] or "src/"}{objet.Name}{genre}.luau`
			assert(fs.isFile(source) and fs.readFile(source) == objet.Source, `{fichier} est plus vieux que {source} : relance construire.luau, puis tester_installateur.luau`)
		end
	end

	-- Joueurs : chacun existe dans tous les mondes, mais seul son appareil commande son personnage.
	local joueurs, numeroJoueur = {}, 0
	local function mondes(): { any }
		return { sim.serveur, table.unpack(sim.clients) }
	end
	local function creerJoueur(monde: any, nom: string, id: number): any
		local joueur = rbx.Instance.new("Player")
		joueur.Name = nom
		rbx.Instance.new("PlayerGui").Parent = joueur
		joueur.Parent = monde.natifs[monde.jeu:GetService("Players")]
		local p = monde.lier("joueur:" .. nom, monde.emballer(joueur))
		p.UserId = id
		return p
	end
	local function creerPersonnage(monde: any, nom: string)
		local perso = rbx.Instance.new("Model")
		perso.Name = nom
		for _, membre in { "HumanoidRootPart", "Head" } do
			local part = rbx.Instance.new("Part")
			part.Name, part.CFrame = membre, rbx.CFrame.new(0, 3, 36)
			part.Parent = perso
		end
		local humanoid = rbx.Instance.new("Humanoid")
		humanoid.Health = 100
		humanoid.Parent = perso
		perso.Parent = monde.natifs[monde.jeu.Workspace]
		local p = monde.lier("perso:" .. nom, monde.emballer(perso))
		monde.lier("humanoid:" .. nom, p.Humanoid)
		local joueur = monde.parCle["joueur:" .. nom]
		monde.simuler(joueur, "Character", p)
		monde.tirer(joueur, "CharacterAdded", p)
	end
	local function supprimerPersonnage(monde: any, nom: string)
		local perso = monde.parCle["perso:" .. nom]
		if perso then
			perso.Humanoid.Health = 0
			monde.tirer(perso.Humanoid, "Died")
			monde.tirer(monde.parCle["joueur:" .. nom], "CharacterRemoving", perso)
			monde.lever(perso.Humanoid)
			perso:Destroy()
		end
	end

	-- options : mouvementReduit (réglage de Roblox), sansAnimations (aucun script côté joueur), fantome (sans appareil simulé), id
	function sim.arriver(nom: string, options: any): any
		options = options or {}
		numeroJoueur += 1
		local serveur = sim.serveur
		table.insert(joueurs, nom)
		for _, monde in mondes() do
			creerJoueur(monde, nom, options.id or numeroJoueur)
		end
		if not options.fantome then
			local client = creerMonde()
			for _, autre in joueurs do
				creerJoueur(client, autre, serveur.parCle["joueur:" .. autre].UserId)
				if autre ~= nom then
					creerPersonnage(client, autre)
					local siege = serveur.assisSur[serveur.parCle["humanoid:" .. autre]]
					if siege then
						client.asseoir(serveur.double(siege, client), client.parCle["humanoid:" .. autre])
					end
				end
			end
			for cle, objet in serveur.parCle do
				for attribut, valeur in serveur.natifs[objet]:GetAttributes() do
					client.natifs[client.parCle[cle]]:SetAttribute(attribut, valeur)
				end
				if objet:IsA("Seat") then
					client.natifs[client.parCle[cle]].CFrame = serveur.natifs[objet].CFrame
				end
			end
			client.joueur = client.parCle["joueur:" .. nom]
			client.jeu:GetService("Players").LocalPlayer = client.joueur
			client.jeu:GetService("GuiService").ReducedMotionEnabled = options.mouvementReduit == true
			client.jeu:GetService("UserInputService").PreferredInput = rbx.Enum.PreferredInput.KeyboardAndMouse
			client.camera = client.emballer(rbx.Instance.new("Camera"))
			client.camera.Focus = rbx.CFrame.new(0, 5, 36)
			client.jeu.Workspace.CurrentCamera = client.camera
			table.insert(sim.clients, client)
			sim.clientDe[nom] = client
		end
		serveur.tirer(serveur.jeu:GetService("Players"), "PlayerAdded", serveur.parCle["joueur:" .. nom])
		local client = sim.clientDe[nom]
		for _, script in if client then client.jeu:GetService("StarterPlayer").StarterPlayerScripts:GetChildren() else {} do
			if not options.sansAnimations then
				client.lancer(script)
			end
		end
		sim.reapparaitre(nom)
		return client
	end
	function sim.reapparaitre(nom: string)
		for _, monde in mondes() do
			supprimerPersonnage(monde, nom)
			creerPersonnage(monde, nom)
		end
	end
	function sim.partir(nom: string)
		local serveur, client = sim.serveur, sim.clientDe[nom]
		serveur.tirer(serveur.jeu:GetService("Players"), "PlayerRemoving", serveur.parCle["joueur:" .. nom])
		table.remove(joueurs, table.find(joueurs, nom))
		if client then
			table.remove(sim.clients, table.find(sim.clients, client))
			sim.clientDe[nom] = nil
		end
		for _, monde in mondes() do
			supprimerPersonnage(monde, nom)
			monde.parCle["joueur:" .. nom]:Destroy()
			for _, genre in { "joueur:", "perso:", "humanoid:" } do
				monde.parCle[genre .. nom] = nil
			end
		end
	end
	-- Le joueur saute : son appareil le détache tout de suite, les autres l'apprennent un peu après.
	function sim.sauter(nom: string, latence: number?, retardSoudure: number?)
		local client = sim.clientDe[nom]
		if client then
			client.lever(client.parCle["humanoid:" .. nom], retardSoudure)
		end
		task.delay(latence or 0.1, function()
			for _, monde in mondes() do
				if monde ~= client then
					monde.lever(monde.parCle["humanoid:" .. nom])
				end
			end
		end)
	end
	-- Appuyer sur une invite (« Monter », « Jouer »…), donnée dans le monde du serveur
	function sim.appuyer(nom: string, invite: any)
		sim.serveur.tirer(invite, "Triggered", sim.serveur.parCle["joueur:" .. nom])
	end

	function sim.avancer(duree: number, chaqueImage: (() -> ())?)
		for _ = 1, math.round(duree / sim.pas) do
			sim.heure += sim.pas
			local dus = {}
			for i = #attente, 1, -1 do
				if attente[i].quand <= sim.heure then
					table.insert(dus, table.remove(attente, i))
				end
			end
			table.sort(dus, function(a, b)
				return if a.quand == b.quand then a.n < b.n else a.quand < b.quand
			end)
			for _, d in dus do
				reprendre(d.fil, table.unpack(d.args, 1, d.args.n))
			end
			for _, client in sim.clients do
				for _, r in client.rendu do
					r.f(sim.pas)
				end
				client.tirer(client.jeu:GetService("RunService"), "PreRender", sim.pas)
			end
			-- Un joueur debout est là où son appareil le dit.
			for nom, client in sim.clientDe do
				local cle = "humanoid:" .. nom
				if not client.assisSur[client.parCle[cle]] then
					local cadre = client.parCle["perso:" .. nom].HumanoidRootPart.CFrame
					for _, monde in mondes() do
						if monde ~= client and not monde.assisSur[monde.parCle[cle]] then
							monde.natifs[monde.parCle["perso:" .. nom]].HumanoidRootPart.CFrame = cadre
						end
					end
				end
			end
			if chaqueImage then
				chaqueImage()
			end
		end
	end

	function sim.demarrer()
		sim.serveur.lancer(sim.serveur.jeu:GetService("ServerScriptService").Serveur)
	end
	return sim
end

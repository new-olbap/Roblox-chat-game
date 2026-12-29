-- Le bazar : des joueurs appuient partout au hasard, partent, meurent, reviennent et envoient des messages truqués.
-- Aucun script ne doit planter, personne ne doit rester coincé, et l'argent ne doit pas sortir de nulle part.
local fs, process, rbx = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local O = require("./outils")
local CFrame, V, V2, Enum = rbx.CFrame, rbx.Vector3.new, rbx.Vector2.new, rbx.Enum

local GENS = {
	Ana = { id = 11, amis = { 12 }, micro = true, materiel = "Touch", ecran = V2(844, 390) },
	Ben = { id = 12, amis = { 11 }, materiel = "Gamepad" },
	Clo = { id = 13, micro = true },
	Dan = { id = 14, materiel = "Touch", ecran = V2(667, 375) },
	Eva = { id = 15, micro = true, mouvementReduit = true },
	Fil = { id = 16, materiel = "Gamepad" },
}
local NOMS = { "Ana", "Ben", "Clo", "Dan", "Eva", "Fil" }
local TOUCHES = {
	Gamepad = { "ButtonA", "ButtonB", "ButtonX", "ButtonY", "ButtonR1", "ButtonR2", "ButtonL2", "DPadUp", "DPadLeft", "DPadRight", "DPadDown" },
	KeyboardAndMouse = { "Space", "E", "F", "Q", "R", "One", "Two", "Return" },
}

-- Notre propre hasard : le même déroulé à chaque fois, quoi que tirent les scripts du jeu.
local function hasard(graine: number): (number) -> number
	local etat = graine
	return function(n)
		etat = (etat * 1103515245 + 12345) % 2147483648
		return etat // 65536 % n + 1
	end
end

local function messages(): { string }
	local noms = {}
	for _, f in fs.readDir("src/serveur") do
		for nom in fs.readFile("src/serveur/" .. f):gmatch('Noyau%.ecouter%("(%w+)"') do
			table.insert(noms, nom)
		end
	end
	table.sort(noms)
	return noms
end

local function bazar(graine: number, duree: number): string
	local tire = hasard(graine)
	local function choix(t: { any }): any
		return t[tire(#t)]
	end
	-- Curieux : trois fois sur quatre, il prend ce qu'il a le moins essayé. Sinon il passerait sa vie dans la boutique.
	local essayes = {}
	local function curieux(t: { any }, cle: (any) -> string): any
		local rares, moins = {}, math.huge
		for _, objet in if tire(4) > 1 then t else {} do
			local n = essayes[cle(objet)] or 0
			if n < moins then
				rares, moins = {}, n
			end
			if n == moins then
				table.insert(rares, objet)
			end
		end
		local objet = choix(if #rares > 0 then rares else t)
		essayes[cle(objet)] = (essayes[cle(objet)] or 0) + 1
		return objet
	end
	local function etiquette(b: any): string
		return if b:IsA("TextButton") then (b.Text:gsub("%d+", "#")) else b.Name
	end
	local sim = O.nouveau()
	sim.pas = 1 / 20
	local serveur, noms, journal, compte = sim.serveur, messages(), {}, {}
	local function note(nom: string, texte: string)
		if process.env.BAZAR_DETAIL then
			print(nom, texte:gsub("\n", " / "))
		end
		compte[texte:match("^%w+")] = (compte[texte:match("^%w+")] or 0) + 1
		table.insert(journal, `{string.format("%.1f", sim.heure % 10000)} {nom} {texte}`)
		if #journal > 25 then
			table.remove(journal, 1)
		end
	end
	local function joueur(nom: string): any
		return serveur.parCle["joueur:" .. nom]
	end
	local function vivant(nom: string): boolean
		local humanoid = serveur.parCle["humanoid:" .. nom]
		return humanoid ~= nil and humanoid.Parent ~= nil and humanoid.Health > 0
	end
	local function visibles(client: any): { any }
		local t = {}
		for _, objet in client.joueur.PlayerGui:GetDescendants() do
			if objet:IsA("GuiButton") and O.visible(objet) and objet.Interactable then
				table.insert(t, objet)
			end
		end
		return t
	end
	local function invites(client: any): { any }
		local t = {}
		if client.jeu:GetService("ProximityPromptService").Enabled then
			for _, objet in client.jeu.Workspace.Carte:GetDescendants() do
				if objet:IsA("ProximityPrompt") and objet.Enabled then
					local autre = client.double(objet, serveur)
					if autre and autre.Enabled then
						table.insert(t, autre)
					end
				end
			end
		end
		return t
	end
	local function presDe(piece: any): any
		while piece and not (piece:IsA("BasePart") or piece:IsA("Attachment")) do
			piece = piece.Parent
		end
		return if piece:IsA("Attachment") then piece.WorldPosition else piece.Position
	end

	local truques = { 0 / 0, math.huge, -math.huge, -1, 0, 1, 2, 3, 6, 12, 1e15, 0.5, "", ("x"):rep(400), "Ana", "Crepes", "amis", true, false, {}, { a = 1 }, { 1, 2 }, V(0, 0, 0), CFrame.new() }
	local ACTIONS = {
		function(nom, client) -- un bouton visible, n'importe lequel
			local t = visibles(client)
			if #t > 0 then
				local b = curieux(t, etiquette)
				note(nom, `bouton « {if b:IsA("TextButton") then b.Text else b.Name} »`)
				sim.toucher(nom, b)
			end
		end,
		function(nom, client) -- une invite, en s'approchant d'abord
			local t = invites(client)
			if #t > 0 and vivant(nom) then
				local invite = curieux(t, function(i)
					return i.ActionText .. i.ObjectText
				end)
				local point = presDe(invite.Parent)
				if not O.siegeDe(client, nom) and not O.corps(serveur, nom).Anchored then
					O.corps(client, nom).CFrame = CFrame.new(point.X + tire(5) - 3, 3, point.Z + tire(5) - 3)
					sim.avancer(0.2)
				end
				if (O.corps(serveur, nom).Position - point).Magnitude < 16 and invite.Parent and invite.Enabled then
					note(nom, `invite « {invite.ActionText} » {invite.Parent.Name}`)
					sim.appuyer(nom, invite)
				end
			end
		end,
		function(nom, client) -- une commande au hasard : doigt, souris, touche
			local ecran = GENS[nom].ecran or V2(1280, 720)
			local ou = V2(tire(ecran.X), tire(ecran.Y - 60))
			local materiel = GENS[nom].materiel or "KeyboardAndMouse"
			if materiel == "Touch" then
				note(nom, "doigt")
				sim.entree(nom, { UserInputType = Enum.UserInputType.Touch, Position = ou })
			elseif materiel == "KeyboardAndMouse" and tire(2) == 1 then
				note(nom, "clic")
				sim.entree(nom, { UserInputType = Enum.UserInputType.MouseButton1, Position = ou })
			else
				local touche = choix(TOUCHES[materiel])
				note(nom, `touche {touche}`)
				sim.entree(nom, { KeyCode = Enum.KeyCode[touche] })
			end
			return client
		end,
		function(nom, client) -- un message truqué
			local message, valeurs = choix(noms), {}
			for i = 1, tire(4) - 1 do
				valeurs[i] = if tire(5) == 1 then sim.heure else choix(truques)
			end
			note(nom, `triche {message} {#valeurs}`)
			client.jouer(function(env)
				local reseau = env.game:GetService("ReplicatedStorage").Reseau
				reseau.Action:FireServer(message, table.unpack(valeurs))
				if tire(4) == 1 then
					env.task.spawn(function()
						reseau.Echange:InvokeServer(valeurs[1])
					end)
				end
			end)
		end,
		function(nom, client)
			if O.siegeDe(client, nom) and tire(3) == 1 then
				note(nom, "saute")
				sim.sauter(nom, tire(4) / 10)
			elseif vivant(nom) and not O.siegeDe(client, nom) and not O.corps(serveur, nom).Anchored then
				note(nom, "marche")
				O.corps(client, nom).CFrame = CFrame.new(tire(200) - 100, 3, tire(200) - 100)
			end
		end,
		function(nom)
			local quoi = tire(12)
			if quoi == 1 and vivant(nom) then
				note(nom, "meurt")
				serveur.parCle["humanoid:" .. nom].Health = 0
			elseif quoi == 2 then
				note(nom, "part")
				sim.partir(nom)
			elseif quoi == 3 then
				note(nom, "reapparait")
				sim.reapparaitre(nom)
			elseif GENS[nom].micro then
				note(nom, "parle")
				sim.parler(nom, if tire(2) == 1 then 0.05 else 0)
			end
		end,
	}
	local function controler()
		for nom in sim.clientDe do
			local j = joueur(nom)
			if process.env.BAZAR_DETAIL and j:GetAttribute("Activite") then
				print("ACTIVITE", j:GetAttribute("Activite"))
			end
			for _, cle in { "Pieces", "Tickets" } do
				local v = j:GetAttribute(cle)
				assert(v == nil or (v == math.floor(v) and v >= 0 and v < 2000), `{nom} : {cle} = {v}`)
			end
			if vivant(nom) and j:GetAttribute("Activite") == nil then
				assert(not O.corps(serveur, nom).Anchored, `{nom} est cloué au sol sans activité`)
			end
		end
	end
	local function taille(monde: any): number -- décor seul : les corps vont et viennent
		return #monde.jeu.Workspace.Carte:GetDescendants()
	end

	for _, nom in NOMS do
		sim.arriver(nom, GENS[nom])
	end
	local ok, faute = xpcall(function()
		sim.avancer(1)
		local debut, avant = sim.heure, taille(serveur)
		while sim.heure < debut + duree do
			local nom = choix(NOMS)
			if sim.clientDe[nom] then
				ACTIONS[({ 1, 1, 1, 1, 1, 2, 2, 2, 3, 3, 4, 5, 6 })[tire(13)]](nom, sim.clientDe[nom])
			else
				note(nom, "arrive")
				sim.arriver(nom, GENS[nom])
			end
			sim.avancer(({ 0.05, 0.05, 0.1, 0.2, 0.3, 0.5, 1, 2 })[tire(8)])
			controler()
		end

		-- Fin du bazar : chacun arrête ce qu'il fait. Tout doit redevenir normal.
		for _ = 1, 4 do
			for nom, client in sim.clientDe do
				client.jouer(function(env)
					env.game:GetService("ReplicatedStorage").Reseau.Action:FireServer("Quitter")
				end)
				if O.siegeDe(client, nom) then
					sim.sauter(nom)
				end
				local fermer = O.bouton(client, "Fermer")
				if fermer then
					sim.toucher(nom, fermer)
				end
				if GENS[nom].micro then
					sim.parler(nom, 0)
				end
			end
			sim.avancer(4)
		end
		sim.avancer(20)
		controler()
		for nom, client in sim.clientDe do
			local j, corps = joueur(nom), O.corps(client, nom)
			local function normal(vrai: any, quoi: string)
				assert(vrai, `{nom} à la fin : {quoi}`)
			end
			normal(vivant(nom) and j:GetAttribute("Activite") == nil, "encore pris par une activité")
			normal(not O.siegeDe(serveur, nom) and not O.siegeDe(client, nom), "encore assis")
			normal(not corps.Anchored and corps.Position.Y > 0 and corps.Position.Y < 12, `corps à {corps.Position}`)
			normal(client.camera.CameraType == Enum.CameraType.Custom and client.camera.FieldOfView == 70, "caméra pas rendue")
			normal(client.camera.CameraSubject == client.parCle["humanoid:" .. nom], "caméra sur un autre")
			normal(client.jeu:GetService("ProximityPromptService").Enabled, "invites coupées")
			normal(client.jeu:GetService("GuiService").TouchControlsEnabled, "commandes tactiles coupées")
			normal(client.joueur.PlayerGui.Fete.Menu.Visible, "menu caché")
			normal(not O.fenetre(client), "une fenêtre reste ouverte")
			normal(not client.parCle["humanoid:" .. nom]:FindFirstChildOfClass("IKControl"), "une pose reste prise")
			normal(j:GetAttribute("Megaphone") == nil, "le mégaphone reste allumé")
		end
		local minutes = duree / 60 + 1
		for nom in sim.clientDe do
			local pieces, tickets = O.donner(sim, nom, "Pieces"), O.donner(sim, nom, "Tickets")
			assert(pieces <= 40 + 15 * (minutes + 1) + 30 * (tickets // 40 + 3) and tickets <= 40 * minutes, `{nom} : {pieces} pièces et {tickets} tickets en {minutes} min`)
		end
		assert(math.abs(taille(serveur) - avant) < 40, `le décor passe de {avant} à {taille(serveur)} objets sur le serveur`)
	end, function(e)
		return `{e}\n{debug.traceback()}`
	end)
	if not ok then
		error(`graine {graine} : {faute}\n    dernières actions :\n    {table.concat(journal, "\n    ")}`, 0)
	end
	local resume = {}
	for quoi, n in compte do
		table.insert(resume, `{n} {quoi}`)
	end
	table.sort(resume)
	return table.concat(resume, ", ")
end

local essais = {}
-- lune run tester_jeu.luau simples bazar ; avec BAZAR=5 : les déroulés 1 à 5 ; avec BAZAR=6-9 : les déroulés 6 à 9.
local premier, dernier = (process.env.BAZAR or "1"):match("^(%d+)%-(%d+)$")
for graine = tonumber(premier) or 1, tonumber(dernier) or tonumber(process.env.BAZAR) or 1 do
	table.insert(essais, {
		`6 joueurs font n'importe quoi pendant 4 minutes, déroulé {graine}`,
		function()
			return bazar(graine, 240)
		end,
	})
end
return essais

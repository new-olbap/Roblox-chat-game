local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Reseau = ReplicatedStorage:WaitForChild("Reseau")
local Notif = Reseau:WaitForChild("Notif") :: RemoteEvent
local Echange = Reseau:WaitForChild("Echange") :: RemoteFunction
local Reglage = Reseau:WaitForChild("Reglage") :: RemoteEvent
local Carte = Workspace:WaitForChild("Carte")

type Donnees = {
	pieces: number,
	tickets: number,
	lots: { [string]: boolean },
	porte: string,
	recus: { string },
	animReduites: boolean?, -- vide tant que le joueur n'a pas choisi
}
local donnees: { [Player]: Donnees } = {}
local sauvable: { [Player]: boolean } = {}
local enJeu: { [Player]: boolean } = {}

-- Échoue dans un jeu non publié : on joue alors sans sauvegarde.
local okStore, magasin = pcall(function()
	return DataStoreService:GetDataStore("Joueurs_v1")
end)

local function notifier(player: Player, texte: string)
	Notif:FireClient(player, texte)
end

local function racine(player: Player): BasePart?
	local perso = player.Character
	return perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function possede(player: Player, cle: string): boolean
	local d = donnees[player]
	return (d ~= nil and d.lots[cle] == true) or player:GetAttribute("Pass_" .. cle) == true
end

local function publier(player: Player)
	local d = donnees[player]
	if not d then
		return
	end
	player:SetAttribute("Pieces", d.pieces)
	player:SetAttribute("Tickets", d.tickets)
	player:SetAttribute("Porte", d.porte)
	player:SetAttribute("AnimReduites", d.animReduites)
	for _, lot in Config.LOTS do
		if lot.genre ~= "pieces" then
			player:SetAttribute("Lot_" .. lot.cle, possede(player, lot.cle))
		end
	end
end

local function sauver(player: Player): boolean
	local d = donnees[player]
	if not d or not sauvable[player] then
		return false
	end
	local ok, erreur = pcall(function()
		(magasin :: DataStore):SetAsync("j_" .. player.UserId, d)
	end)
	if not ok then
		warn("Sauvegarde ratée pour", player.Name, erreur)
	end
	return ok
end

local function charger(player: Player)
	local d: Donnees = { pieces = Config.PIECES_DEPART, tickets = 0, lots = {}, porte = "", recus = {} }
	local lu = false
	if okStore then
		for _ = 1, 3 do
			local ok, valeur = pcall(function()
				return (magasin :: DataStore):GetAsync("j_" .. player.UserId)
			end)
			if ok then
				lu = true
				if type(valeur) == "table" then
					for cle, v in valeur :: any do
						(d :: any)[cle] = v
					end
				end
				break
			end
			task.wait(1)
		end
	end
	if not player.Parent then
		return
	end
	donnees[player] = d
	-- Lecture ratée : ne jamais écraser la vraie sauvegarde.
	sauvable[player] = lu
	if not lu then
		notifier(player, "Sauvegarde indisponible : ta partie ne sera pas gardée.")
	end
end

local function badgeVip(perso: Model, actif: boolean)
	local tete = perso:FindFirstChild("Head")
	if not tete then
		return
	end
	local ancien = tete:FindFirstChild("BadgeVIP")
	if ancien then
		ancien:Destroy()
	end
	if not actif then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "BadgeVIP"
	gui.Size = UDim2.fromOffset(60, 22)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.MaxDistance = 60
	local texte = Instance.new("TextLabel")
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundColor3 = Color3.fromRGB(255, 205, 60)
	texte.TextColor3 = Color3.fromRGB(60, 35, 0)
	texte.Font = Enum.Font.FredokaOne
	texte.TextScaled = true
	texte.Text = "VIP"
	Instance.new("UICorner").Parent = texte
	texte.Parent = gui
	gui.Parent = tete
end

local function appliquer(player: Player)
	local perso = player.Character
	local d = donnees[player]
	local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
	if not perso or not humanoid or not d then
		return
	end
	humanoid.WalkSpeed = if possede(player, "Vitesse") then Config.VITESSE.rapide else Config.VITESSE.normale
	humanoid.UseJumpPower = true
	humanoid.JumpPower = if possede(player, "Saut") then Config.SAUT.haut else Config.SAUT.normal
	badgeVip(perso, possede(player, "VIP"))
	for _, enfant in perso:GetChildren() do
		if enfant:GetAttribute("Lot") then
			enfant:Destroy()
		end
	end
	local modele = d.porte ~= "" and ServerStorage.Accessoires:FindFirstChild(d.porte)
	if modele then
		local copie = modele:Clone()
		copie:SetAttribute("Lot", true)
		humanoid:AddAccessory(copie)
	end
end

local function surPersonnage(player: Player, perso: Model)
	perso:WaitForChild("Humanoid", 10)
	perso:WaitForChild("Head", 10)
	-- L'apparence peut ne jamais finir de charger : on n'attend pas plus de 8 s.
	local limite = os.clock() + 8
	while not player:HasAppearanceLoaded() and os.clock() < limite and player.Parent do
		task.wait(0.2)
	end
	if player.Character == perso then
		appliquer(player)
	end
end

local function surArrivee(player: Player)
	player.CharacterAdded:Connect(function(perso)
		surPersonnage(player, perso)
	end)
	charger(player)
	for _, pass in Config.PASS do
		if pass.id ~= 0 then
			local ok, a = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			player:SetAttribute("Pass_" .. pass.cle, ok and a)
		end
	end
	publier(player)
	if player.Character then
		surPersonnage(player, player.Character)
	end
end

Players.PlayerAdded:Connect(surArrivee)
for _, player in Players:GetPlayers() do
	task.spawn(surArrivee, player)
end

Players.PlayerRemoving:Connect(function(player)
	sauver(player)
	donnees[player] = nil
	sauvable[player] = nil
	enJeu[player] = nil
end)

game:BindToClose(function()
	local restants = 0
	for _, player in Players:GetPlayers() do
		restants += 1
		task.spawn(function()
			sauver(player)
			restants -= 1
		end)
	end
	while restants > 0 do
		task.wait()
	end
end)

-- Argent : un versement par minute, plus gros quand on est avec quelqu'un.
local function estAccompagne(player: Player): boolean
	local moi = racine(player)
	if not moi then
		return false
	end
	for _, autre in Players:GetPlayers() do
		local lui = autre ~= player and racine(autre)
		if lui and (lui.Position - moi.Position).Magnitude <= Config.DISTANCE_ENSEMBLE then
			return true
		end
	end
	return false
end

task.spawn(function()
	local minutes = 0
	while true do
		task.wait(60)
		minutes += 1
		for player, d in donnees do
			local ensemble = estAccompagne(player)
			local gain = Config.gainMinute(ensemble, possede(player, "VIP"), possede(player, "DoublePieces"))
			d.pieces += gain
			publier(player)
			notifier(player, `+{gain} pièces` .. (if ensemble then " (bonus à plusieurs)" else ""))
			if minutes % 3 == 0 then
				task.spawn(sauver, player)
			end
		end
	end
end)

-- Comptoir des lots
Echange.OnServerInvoke = function(player, cle)
	local d = donnees[player]
	if not d or type(cle) ~= "string" then
		return "Réessaie dans un instant."
	end
	for _, lot in Config.LOTS do
		if lot.cle == cle then
			if lot.genre == "accessoire" and d.lots[cle] then
				d.porte = if d.porte == cle then "" else cle
				publier(player)
				appliquer(player)
				return if d.porte == cle then "C'est mis !" else "C'est rangé."
			end
			if lot.genre ~= "pieces" and possede(player, cle) then
				return "Tu l'as déjà."
			end
			if d.tickets < lot.prix then
				return `Il te manque {lot.prix - d.tickets} tickets.`
			end
			d.tickets -= lot.prix
			if lot.genre == "pieces" then
				d.pieces += lot.pieces or 0
			else
				d.lots[cle] = true
				if lot.genre == "accessoire" then
					d.porte = cle
				end
			end
			publier(player)
			appliquer(player)
			return `Gagné : {lot.nom} !`
		end
	end
	return "Lot inconnu."
end

-- Réglage « animations réduites », gardé d'une partie à l'autre
Reglage.OnServerEvent:Connect(function(player, reduites)
	local d = donnees[player]
	if d and type(reduites) == "boolean" then
		d.animReduites = reduites
		publier(player)
	end
end)

-- Achats en Robux
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, achete)
	if not achete then
		return
	end
	for _, pass in Config.PASS do
		if pass.id == passId and passId ~= 0 then
			player:SetAttribute("Pass_" .. pass.cle, true)
			publier(player)
			appliquer(player)
			notifier(player, `Merci ! {pass.nom} est activé.`)
		end
	end
end)

MarketplaceService.ProcessReceipt = function(recu)
	local player = Players:GetPlayerByUserId(recu.PlayerId)
	local d = player and donnees[player]
	if not player or not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(d.recus, recu.PurchaseId) then
		-- Déjà crédité : on confirme seulement si c'est bien enregistré.
		return if sauver(player)
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, produit in Config.PRODUITS do
		if produit.id == recu.ProductId and produit.id ~= 0 then
			d.pieces += produit.pieces
			table.insert(d.recus, recu.PurchaseId)
			if #d.recus > 50 then
				table.remove(d.recus, 1)
			end
			publier(player)
			notifier(player, `Merci ! +{produit.pieces} pièces.`)
			return if sauver(player)
				then Enum.ProductPurchaseDecision.PurchaseGranted
				else Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Stand de tir
local ETEINTE = Color3.fromRGB(70, 60, 110)
local ALLUMEE = Color3.fromRGB(255, 47, 146)
local DOREE = Color3.fromRGB(255, 225, 77)

local function laser(player: Player, cible: BasePart)
	local depart = racine(player)
	if not depart then
		return
	end
	local a, b = depart.Position + Vector3.new(0, 1, 0), cible.Position
	local trait = Instance.new("Part")
	trait.Anchored = true
	trait.CanCollide = false
	trait.CanQuery = false
	trait.CanTouch = false
	trait.Material = Enum.Material.Neon
	trait.Color = Color3.fromRGB(33, 212, 253)
	trait.Size = Vector3.new(0.15, 0.15, (b - a).Magnitude)
	trait.CFrame = CFrame.lookAt(a:Lerp(b, 0.5), b)
	trait.Parent = Workspace
	task.delay(0.1, trait.Destroy, trait)
end

for _, ligne in Carte.StandTir.Lignes:GetChildren() do
	local sol = ligne.Sol :: BasePart
	local invite = sol:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
	local cibles = ligne.Cibles:GetChildren()
	local tireur: Player? = nil
	local active: Instance? = nil
	local touchee = false

	for _, cible in cibles do
		local detecteur = cible:FindFirstChildOfClass("ClickDetector") :: ClickDetector
		detecteur.MouseClick:Connect(function(player)
			if player == tireur and cible == active and not touchee then
				touchee = true
				laser(player, cible.Disque)
			end
		end)
	end

	local function present(player: Player): boolean
		local corps = racine(player)
		return player.Parent ~= nil and corps ~= nil and (corps.Position - sol.Position).Magnitude < 10
	end

	invite.Triggered:Connect(function(player)
		local d = donnees[player]
		if not d or tireur or enJeu[player] then
			return
		end
		if d.pieces < Config.PRIX_TIR then
			notifier(player, `Il te faut {Config.PRIX_TIR} pièces. Tu en gagnes chaque minute !`)
			return
		end
		d.pieces -= Config.PRIX_TIR
		publier(player)
		tireur, enJeu[player] = player, true
		invite.Enabled = false
		local score, numero, precedente = 0, 0, 0
		player:SetAttribute("Score", 0)
		player:SetAttribute("FinTir", Workspace:GetServerTimeNow() + Config.DUREE_TIR)
		player:SetAttribute("Ligne", ligne.Name)
		task.wait(0.6)

		local fin = os.clock() + Config.DUREE_TIR - 0.6
		while os.clock() < fin and present(player) do
			numero += 1
			local choix = math.random(#cibles)
			if choix == precedente then
				choix = choix % #cibles + 1
			end
			precedente = choix
			local cible = cibles[choix]
			local doree = numero % 5 == 0
			cible.Disque.Color = if doree then DOREE else ALLUMEE
			cible.Disque.Material = Enum.Material.Neon
			touchee, active = false, cible
			local limite = math.min(fin, os.clock() + math.max(0.9, 1.8 - numero * 0.04))
			while not touchee and os.clock() < limite do
				task.wait()
			end
			active = nil
			cible.Disque.Color = ETEINTE
			cible.Disque.Material = Enum.Material.SmoothPlastic
			if touchee then
				score += if doree then 2 else 1
				player:SetAttribute("Score", score)
			end
			task.wait(0.12)
		end

		tireur = nil
		enJeu[player] = nil
		player:SetAttribute("Ligne", nil)
		if donnees[player] == d then
			local tickets = Config.tickets(score)
			d.tickets += tickets
			publier(player)
			notifier(player, `Bien joué ! +{tickets} tickets.`)
		end
		task.wait(1)
		invite.Enabled = true
	end)
end

-- SeatPart peut rester rempli après un départ (bug de Roblox) : seul l'occupant du siège fait foi.
local function assis(humanoid: Humanoid): boolean
	local siege = humanoid.SeatPart :: Seat?
	return siege ~= nil and siege.Occupant == humanoid
end

-- Attractions gratuites : on est placé avec quelqu'un si possible.
local quitte: { [string]: Seat } = {} -- dernier siège de chacun : Roblox peut refuser 3 s de l'y rasseoir
for _, attraction in Carte.Attractions:GetChildren() do
	local quai = attraction.Quai :: BasePart
	local groupes: { { Seat } } = {}
	for _, cabine in attraction.Cabines:GetChildren() do
		local sieges: { Seat } = {}
		for _, objet in cabine:GetDescendants() do
			if objet:IsA("Seat") then
				table.insert(sieges, objet)
				local place = objet.CFrame
				objet:SetAttribute("Place", place)
				local occupant: Humanoid? = nil
				objet:GetPropertyChangedSignal("Occupant"):Connect(function()
					local avant = occupant
					occupant = objet.Occupant
					-- Sert au feu d'artifice de la grande roue : à deux ou plus dans la cabine.
					local passagers = 0
					for _, siege in sieges do
						if siege.Occupant then
							passagers += 1
						end
					end
					cabine:SetAttribute("Passagers", passagers)

					local perso = avant and avant.Parent
					if perso then
						quitte[perso.Name] = objet
					end
					if avant and avant.Health > 0 and perso and perso:IsA("Model") and occupant ~= avant then
						-- L'appareil du joueur l'a déjà reposé sur le quai. Ici on rattrape un raté,
						-- et on remet le siège à sa place si le joueur l'a entraîné avec lui.
						task.wait(0.5)
						objet.CFrame = place
						local corps = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
						if corps and not assis(avant) and (corps.Position - quai.Position).Magnitude > 25 then
							perso:PivotTo(quai.CFrame + Vector3.new(math.random(-4, 4), 4, 0))
						end
					end
				end)
			end
		end
		table.insert(groupes, sieges)
	end

	local invite = quai:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
	invite.Triggered:Connect(function(player)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or assis(humanoid) or enJeu[player] then
			return
		end
		local avecQuelquun: Seat?, seul: Seat? = nil, nil
		for _, sieges in groupes do
			local libre: Seat?, occupes = nil, 0
			for _, siege in sieges do
				if siege.Occupant then
					occupes += 1
				elseif not libre or libre == quitte[player.Name] then
					libre = siege
				end
			end
			if libre and occupes > 0 then
				avecQuelquun = avecQuelquun or libre
			elseif libre then
				seul = seul or libre
			end
		end
		local siege = avecQuelquun or seul
		if siege then
			siege:Sit(humanoid)
			task.wait(0.2) -- Roblox peut refuser la place qu'on vient de quitter
			notifier(player, if assis(humanoid) then "Saute pour descendre." else "Réessaie dans un instant.")
		else
			notifier(player, "C'est complet, reviens dans un instant !")
		end
	end)
end

-- Débats : on vote en se plaçant sur une dalle, même sans micro.
local debat = Carte.Debat
local ecran = debat.Ecran.Gui

local function compter(dalle: BasePart): number
	local n = 0
	for _, player in Players:GetPlayers() do
		local corps = racine(player)
		if corps then
			local p = dalle.CFrame:PointToObjectSpace(corps.Position)
			if math.abs(p.X) < dalle.Size.X / 2 and math.abs(p.Z) < dalle.Size.Z / 2 and p.Y < 14 then
				n += 1
			end
		end
	end
	return n
end

task.spawn(function()
	local i = math.random(#Config.DEBATS)
	while true do
		local sujet = Config.DEBATS[i]
		ecran.Question.Text = sujet[1]
		Notif:FireAllClients("Nouveau débat : " .. sujet[1])
		local fin = os.clock() + Config.DUREE_DEBAT
		while os.clock() < fin do
			ecran.ChoixA.Text = `{sujet[2]} : {compter(debat.DalleA)}`
			ecran.ChoixB.Text = `{sujet[3]} : {compter(debat.DalleB)}`
			task.wait(1)
		end
		i = i % #Config.DEBATS + 1
	end
end)

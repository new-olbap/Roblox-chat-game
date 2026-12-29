-- Données des joueurs : chargement, sauvegarde, apparence, pièces de chaque minute.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Commun.Config)
local Noyau = require(script.Parent.Noyau)
local donnees = Noyau.donnees
local racine, possede, publier, notifier = Noyau.racine, Noyau.possede, Noyau.publier, Noyau.notifier

local Joueurs = {}
local sauvable: { [Player]: boolean } = {}

-- Échoue dans un jeu non publié : on joue alors sans sauvegarde.
local okStore, magasin = pcall(function()
	return DataStoreService:GetDataStore("Joueurs_v1")
end)

function Joueurs.sauver(player: Player): boolean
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
	local d: Noyau.Donnees =
		{ pieces = Config.PIECES_DEPART, tickets = 0, lots = {}, porte = "", recus = {}, records = {}, reglages = {} }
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
					-- Avant, ce réglage était rangé tout seul.
					if valeur.animReduites ~= nil then
						d.reglages.AnimReduites = valeur.animReduites
						;(d :: any).animReduites = nil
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

function Joueurs.appliquer(player: Player)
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
		Joueurs.appliquer(player)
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
	Joueurs.sauver(player)
	donnees[player] = nil
	sauvable[player] = nil
end)

game:BindToClose(function()
	local restants = 0
	for _, player in Players:GetPlayers() do
		restants += 1
		task.spawn(function()
			Joueurs.sauver(player)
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
		if autre ~= player and Noyau.pres(autre, moi.Position, Config.DISTANCE_ENSEMBLE) then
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
				task.spawn(Joueurs.sauver, player)
			end
		end
	end
end)

-- Réglages oui ou non, gardés d'une partie à l'autre
Noyau.ecouter("Reglage", function(player, cle, valeur)
	local d = donnees[player]
	if d and table.find(Config.REGLAGES, cle) and type(valeur) == "boolean" then
		d.reglages[cle] = valeur
		publier(player)
	end
end)

return Joueurs

-- Données des joueurs : chargement, sauvegarde, apparence, pièces de chaque minute.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Noyau = require(script.Parent.Noyau)
local Pseudo = require(script.Parent.Pseudo)
local donnees = Noyau.donnees
local racine, possede, publier, notifier = Noyau.racine, Noyau.possede, Noyau.publier, Noyau.notifier

local Joueurs = {}
local sauvable: { [Player]: boolean } = {}

-- Échoue dans un jeu non publié : on joue alors sans sauvegarde. Les essais dans Studio ont leur propre rayon.
local okStore, magasin = pcall(function()
	return DataStoreService:GetDataStore(if RunService:IsStudio() then "Joueurs_essai" else "Joueurs_v1")
end)

-- Verrou : un seul serveur à la fois écrit la partie d'un joueur. Sans lui, changer vite de serveur peut effacer des gains.
-- Il vit à côté de la sauvegarde (métadonnées), donc une ancienne sauvegarde sans verrou est simplement libre.
local EXPIRATION = 150 -- on sauve au plus toutes les 110 s : un verrou plus vieux vient d'un serveur mort
local ESSAIS = if RunService:IsStudio() then 1 else 8 -- 8 : une panne d'une minute passe. Dans Studio, l'accès est souvent coupé : ne pas faire attendre
local jetons: { [Player]: string } = {}
local departs = 0 -- départs pas encore enregistrés

-- mode : « prendre », « garder » ou « rendre ». Rend « ok », « occupe » (ouvert ailleurs) ou « erreur », puis la valeur.
local function acces(player: Player, mode: string, d: Noyau.Donnees?): (string, any)
	local refus, jeton = false, jetons[player]
	local ok, valeur = pcall(function()
		return (magasin :: DataStore):UpdateAsync("j_" .. player.UserId, function(ancien: any, info: DataStoreKeyInfo?)
			local meta: any = info and info:GetMetadata() or {}
			local aMoi = jeton ~= nil and meta.verrou == jeton
			local age = if info then os.time() - info.UpdatedTime / 1000 else 0
			refus = if mode == "prendre" then meta.verrou ~= nil and not aMoi and age < EXPIRATION else not aMoi
			if refus then
				return nil -- rien n'est écrit
			end
			meta.verrou = if mode == "rendre" then nil else jeton
			return d or ancien or {}, { player.UserId }, meta
		end)
	end)
	if not ok then
		warn("Sauvegarde ratée pour", player.Name, valeur)
	end
	return if not ok then "erreur" elseif refus then "occupe" else "ok", valeur
end

function Joueurs.sauver(player: Player): boolean
	local d = donnees[player]
	if not d or not sauvable[player] then
		return false
	end
	local etat = acces(player, "garder", d)
	if etat == "occupe" and donnees[player] == d then
		sauvable[player] = false -- verrou perdu : ne plus jamais écrire
		notifier(player, "Ta partie est ouverte ailleurs : elle n'est plus gardée ici.")
	end
	return etat == "ok"
end

-- Enregistre une dernière fois et rend le verrou. PlayerRemoving et la fermeture du serveur se croisent : une seule passe.
local function partir(player: Player)
	task.spawn(Noyau.quitter, player) -- d'abord : une partie de tir en cours rend ses pièces ou donne ses tickets. À part : une erreur là-bas n'empêche pas de sauver
	local d = donnees[player]
	if not d then
		return
	end
	donnees[player] = nil
	if sauvable[player] then
		departs += 1
		for essai = 1, 10 do -- le dernier après 45 s : bien avant que le verrou expire
			if acces(player, "rendre", d) ~= "erreur" then
				break
			end
			task.wait(essai)
		end
		departs -= 1
	end
	sauvable[player], jetons[player] = nil, nil
end

local function prendre(player: Player): (boolean, any)
	jetons[player] = HttpService:GenerateGUID(false)
	local erreurs, attente = 0, 1
	while okStore and player.Parent and erreurs < ESSAIS do
		local etat, valeur = acces(player, "prendre")
		if etat == "ok" then
			return true, valeur
		end
		erreurs += if etat == "erreur" then 1 else 0
		if attente == 1 and erreurs < ESSAIS then
			notifier(player, if etat == "occupe" then "Ta partie se ferme ailleurs, elle arrive." else "Ta partie met du temps à arriver. Encore un instant !")
		end
		task.wait(attente + math.random())
		attente = math.min(attente * 2, 15)
	end
	return false, nil
end

local function charger(player: Player)
	local lu, valeur = prendre(player)
	local d: Noyau.Donnees =
		{ pieces = Config.PIECES_DEPART, tickets = 0, lots = {}, porte = {}, recus = {}, records = {}, reglages = {}, jour = {}, album = {}, actif = 0 }
	for cle, v in if type(valeur) == "table" then valeur else {} do
		(d :: any)[cle] = v
	end
	-- Avant, ce réglage était rangé tout seul.
	if (d :: any).animReduites ~= nil then
		d.reglages.AnimReduites = (d :: any).animReduites
		;(d :: any).animReduites = nil
	end
	if type(d.porte) ~= "table" then
		d.porte, d.lots = {}, {} -- les lots de l'ancien comptoir n'existent plus
	end
	local nouveau = not d.bienvenue
	if nouveau then
		d.bienvenue = true
		d.tickets += Config.TICKETS_BIENVENUE
	end
	donnees[player] = d
	sauvable[player] = lu -- lecture ratée : ne jamais écraser la vraie sauvegarde
	if nouveau and player.Parent then
		notifier(player, `Bienvenue ! {Config.TICKETS_BIENVENUE} tickets offerts.`)
	end
	if not player.Parent then
		partir(player)
	elseif not lu then
		notifier(player, "Sauvegarde indisponible : ta partie ne sera pas gardée.")
	end
end

function Joueurs.appliquer(player: Player)
	local perso = player.Character
	local d = donnees[player]
	local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
	if not perso or not humanoid or not d then
		return
	end
	humanoid.WalkSpeed = Noyau.vitesse(player)
	humanoid.UseJumpPower = true
	humanoid.JumpPower = if Noyau.avantage(player, "SansSaut") then Config.SAUT.haut else Config.SAUT.normal
end

-- Demande à Roblox s'il a ce pass : à chaque apparition, car un essai gratuit finit, et après un achat.
-- Pas de réponse : on redemande, sinon il perdrait ce qu'il a payé pendant toute sa visite.
function Joueurs.verifierPass(player: Player, pass: { id: number, cle: string }): boolean
	while player.Parent do
		local ok, a = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
		end)
		if ok then
			if (player:GetAttribute("Pass_" .. pass.cle) == true) ~= a then
				player:SetAttribute("Pass_" .. pass.cle, a)
				publier(player)
				Joueurs.appliquer(player)
			end
			return a
		end
		task.wait(30)
	end
	return false
end

-- Les joueurs se traversent : sinon, un cheval qui passe pousse ceux qui sont debout, et on peut bloquer un passage.
Workspace:RegisterCollisionGroup("Joueurs")
Workspace:CollisionGroupSetCollidable("Joueurs", "Joueurs", false)
local function traverser(objet: Instance)
	if objet:IsA("BasePart") then
		objet.CollisionGroup = "Joueurs"
	end
end

local function surPersonnage(player: Player, perso: Model)
	perso.DescendantAdded:Connect(traverser) -- l'apparence arrive après le corps
	for _, objet in perso:GetDescendants() do
		traverser(objet)
	end
	local humanoid = perso:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- client/Pseudo.luau dessine le nom à la place de Roblox
	end
	perso:WaitForChild("Head", 10)
	-- L'apparence peut ne jamais finir de charger : on n'attend pas plus de 8 s.
	local limite = os.clock() + 8
	while not player:HasAppearanceLoaded() and os.clock() < limite and player.Parent do
		task.wait(0.2)
	end
	if player.Character == perso then
		Joueurs.appliquer(player)
		for _, pass in Config.PASS do
			if pass.id ~= 0 then
				task.spawn(Joueurs.verifierPass, player, pass)
			end
		end
	end
end

-- « f » est appelée une fois pour chaque joueur, dès que sa partie est chargée.
local arrivees: { (Player) -> () } = {}
function Joueurs.arrive(f: (Player) -> ())
	table.insert(arrivees, f)
	for player in donnees do
		task.spawn(f, player)
	end
end

local function surArrivee(player: Player)
	player.CharacterAdded:Connect(function(perso)
		surPersonnage(player, perso)
	end)
	if player.Character then -- déjà là avant ce script : son nom Roblox se cache sans attendre la sauvegarde
		task.spawn(surPersonnage, player, player.Character)
	end
	charger(player)
	publier(player)
	Pseudo.publier(player)
	for _, f in if donnees[player] then arrivees else {} do
		task.spawn(f, player)
	end
	if player.Character then
		surPersonnage(player, player.Character)
	end
end

Players.PlayerAdded:Connect(surArrivee)
for _, player in Players:GetPlayers() do
	task.spawn(surArrivee, player)
end

Players.PlayerRemoving:Connect(partir)

game:BindToClose(function()
	for player in table.clone(donnees) do
		task.spawn(partir, player)
	end
	while departs > 0 do -- compte aussi ceux qui partaient déjà ; Roblox coupe au bout de 30 s
		task.wait(0.1)
	end
end)

-- Argent : un versement par minute, plus gros quand on est avec quelqu'un.
local function estAccompagne(player: Player): boolean
	local moi = racine(player)
	if not moi then
		return false
	end
	for _, autre in Players:GetPlayers() do
		if autre ~= player and not autre:GetAttribute("Absent") and Noyau.pres(autre, moi.Position, Config.DISTANCE_ENSEMBLE) then
			return true
		end
	end
	return false
end

-- « PiecesAbsent » : ce qu'il a gagné depuis qu'il est absent, dit à son retour.
Joueurs.arrive(function(player)
	player:GetAttributeChangedSignal("Absent"):Connect(function()
		local gagnees = player:GetAttribute("PiecesAbsent")
		player:SetAttribute("PiecesAbsent", nil)
		if gagnees and not player:GetAttribute("Absent") then
			notifier(player, `Pendant ton absence : +{gagnees} pièces`)
		end
	end)
end)

task.spawn(function()
	while true do
		task.wait(60)
		for player, d in donnees do
			local absent = player:GetAttribute("Absent") == true
			local ensemble = not absent and estAccompagne(player)
			local gain = Config.PIECES_PAR_MINUTE[if absent then "absent" elseif ensemble then "ensemble" else "seul"]
			d.pieces += gain
			if absent then
				player:SetAttribute("PiecesAbsent", (player:GetAttribute("PiecesAbsent") or 0) + gain)
			else
				d.actif += 1
				notifier(player, `+{gain} pièces` .. (if ensemble then " (bonus à plusieurs)" else ""), true)
			end
			publier(player)
			if not absent and d.actif == Config.MINUTES_AVANTAGES then
				Joueurs.appliquer(player)
				Noyau.dire(player, "Avantages") -- la petite fête : voir client/Avantages.luau
			end
			task.delay(math.random() * 50, Joueurs.sauver, player) -- chacun à son instant, et le verrou est renouvelé
		end
	end
end)

-- Réglages oui ou non, gardés d'une partie à l'autre
Noyau.ecouter("Reglage", function(player, cle, valeur)
	local d = donnees[player]
	if d and table.find(Config.REGLAGES, cle) and type(valeur) == "boolean" then
		d.reglages[cle] = valeur
		publier(player)
		Joueurs.appliquer(player) -- la vitesse et le saut changent tout de suite
	end
end)

return Joueurs

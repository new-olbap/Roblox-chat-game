-- Buvettes : acheter ou préparer une gourmandise, puis la manger, trinquer ou l'offrir. Aucun effet sur la vitesse ni la santé.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Buvettes = require(ReplicatedStorage.Commun.Buvettes)
local Noyau = require(script.Parent.Noyau)
local Poses = require(script.Parent.Poses)
local PLATS = Buvettes.PLATS :: any

-- 1. La gourmandise en main : une seule par joueur. Offerte, c'est le même objet qui change de main, jamais une copie.
local enMain: { [Player]: Tool } = {}

local function vivant(player: Player): Humanoid?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

-- Rangée pendant une activité (elle gênerait la carabine), ressortie après.
local function tenir(player: Player)
	local objet, humanoid = enMain[player], vivant(player)
	if objet and player:GetAttribute("Activite") then
		objet.Parent = nil
	elseif objet and humanoid and objet.Parent ~= player.Character then
		objet.Parent = player.Character -- pas EquipTool : Roblox l'ignore quand l'objet n'est rangé nulle part
	end
end

local function lacher(player: Player): Tool?
	local objet = enMain[player]
	enMain[player] = nil
	player:SetAttribute("BuvettePlat", nil)
	return objet
end

local function jeter(player: Player)
	local objet = lacher(player)
	if objet then
		objet:Destroy()
	end
end

-- « Depuis » et « Servi » : d'où elle part et à quelle heure, pour que chaque appareil la montre voler vers la main.
local function confier(player: Player, objet: Tool, depuis: Vector3, servi: number)
	jeter(player)
	enMain[player] = objet
	objet:SetAttribute("Depuis", depuis)
	objet:SetAttribute("Servi", servi)
	player:SetAttribute("BuvettePlat", objet:GetAttribute("Plat"))
	tenir(player)
	local humanoid = vivant(player)
	if humanoid then
		humanoid.Died:Once(function()
			jeter(player)
		end)
	end
end

local function servir(player: Player, numero: number, maison: boolean, depuis: Vector3, servi: number?): Tool
	local objet = ServerStorage.Accessoires[PLATS[numero].cle .. (if maison then "Maison" else "")]:Clone() :: Tool
	objet:SetAttribute("Plat", numero)
	objet:SetAttribute("Reste", Buvettes.BOUCHEES)
	objet:SetAttribute("Morceaux", #objet:GetChildren()) -- chaque appareil attend de les avoir tous
	confier(player, objet, depuis, servi or Workspace:GetServerTimeNow())
	return objet
end

-- Celle dont le joueur peut se servir maintenant : vivant, sans activité, vraiment dans sa main, et retirée du feu de camp.
local function tenue(player: Player): Tool?
	local objet = enMain[player]
	return if objet and vivant(player) and objet.Parent == player.Character and not objet:GetAttribute("FeuGrille") then objet else nil
end

local function suivre(player: Player)
	player:GetAttributeChangedSignal("Activite"):Connect(function()
		tenir(player)
	end)
	player.CharacterRemoving:Connect(function()
		jeter(player)
	end)
end
Players.PlayerAdded:Connect(suivre)
for _, player in Players:GetPlayers() do
	suivre(player)
end

-- La main droite va jusqu'à cette place, vue du corps, puis revient. Seulement pour faire joli.
local REPOS = Vector3.new(1, 0.4, -1.4) -- là où elle tient la gourmandise
local function tendre(player: Player, place: Vector3, duree: number)
	local corps = Noyau.racine(player)
	if not corps then
		return
	end
	local repere = Instance.new("Attachment")
	repere.Position = REPOS
	repere.Parent = corps
	local allerRetour = TweenInfo.new(duree / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true)
	TweenService:Create(repere, allerRetour, { Position = place }):Play()
	local relacher = Poses.prendre(player, { RightHand = repere })
	task.delay(duree, function()
		relacher()
		repere:Destroy()
	end)
end

-- 2. Commander. Rend la buvette, ou rien si la demande ne tient pas debout.
local function commande(player: Player, numero: any, remplacer: any): any
	local buvette = type(numero) == "number" and numero <= Buvettes.STANDS and PLATS[numero] and Workspace.Carte.Decor["Buvette" .. numero]
	if not buvette or Noyau.tropVite(player, "BuvetteCommande", 0.5) or not Noyau.pret(player) then
		return nil
	end
	local non = if not Noyau.pres(player, buvette.Comptoir.Position, Buvettes.COMPTOIR)
		then "Rapproche-toi du comptoir."
		elseif enMain[player] and remplacer ~= true then "Tu as déjà une gourmandise en main."
		else nil
	if non then
		Noyau.notifier(player, non)
		return nil
	end
	return buvette
end

Noyau.ecouter("BuvetteAcheter", function(player, numero, remplacer)
	local buvette = commande(player, numero, remplacer)
	if buvette and Noyau.payer(player, Buvettes.PRIX) then
		local comptoir = buvette.Comptoir.CFrame
		local devantLui = math.clamp(comptoir:PointToObjectSpace((Noyau.racine(player) :: BasePart).Position).X, -5, 5)
		servir(player, numero, false, comptoir * Vector3.new(devantLui, 2.9, -1.3))
		Noyau.notifier(player, PLATS[numero].voila)
	end
end)

-- 3. Préparer soi-même : 3 gestes en 10 secondes, jugés ici à l'heure où le joueur a appuyé.
type Cuisine = { place: Model, debut: number, faits: { [number]: boolean }, reussites: number }
local cuisines: { [Player]: Cuisine } = {}

Noyau.ecouter("BuvettePreparer", function(player, numero, remplacer)
	local buvette = commande(player, numero, remplacer)
	if not buvette then
		return
	end
	local place = if not buvette.Place1:GetAttribute("Debut") then buvette.Place1 else buvette.Place2
	if place:GetAttribute("Debut") then
		Noyau.notifier(player, "Les deux places sont prises. Encore quelques secondes !")
		return
	elseif Noyau.tropVite(player, "BuvettePreparer", Buvettes.PAUSE) then
		Noyau.notifier(player, `Ça refroidit : une préparation toutes les {Buvettes.PAUSE} secondes.`)
		return
	end
	local debut = Workspace:GetServerTimeNow()
	local cuisine: Cuisine = { place = place, debut = debut, faits = {}, reussites = 0 }
	-- Avant l'activité : l'appareil du joueur les lit en la voyant commencer.
	player:SetAttribute("BuvetteStand", numero)
	player:SetAttribute("BuvettePlace", place.Name)
	player:SetAttribute("BuvetteDebut", debut)
	local relacher = function() end
	local poste = Noyau.installer(player, "Cuisine", Noyau.debout(player, place.Centre.CFrame), function()
		cuisines[player] = nil
		place:SetAttribute("Debut", nil)
		relacher()
	end)
	if not poste then
		return
	end
	cuisines[player] = cuisine
	place:SetAttribute("Debut", debut) -- la place est prise, et tout le monde voit l'appareil travailler
	relacher = Poses.prendre(player, {
		RightHand = place:FindFirstChild("MainDroite", true) :: Attachment,
		LeftHand = place:FindFirstChild("MainGauche", true) :: Attachment,
	})

	task.wait(Buvettes.DUREE + 0.5) -- le dernier appui peut voyager une demi-seconde
	if cuisines[player] ~= cuisine then
		return -- il a quitté avant la fin
	end
	local maison = cuisine.reussites >= Buvettes.REUSSITES
	poste.quitter()
	local objet = servir(player, numero, maison, (place.Centre.CFrame * CFrame.new(0, 3.4, -2.2)).Position)
	if not maison then
		objet.Grip = CFrame.Angles(0, 0, 0.3) -- un peu tordue, comme promis
	end
	Noyau.notifier(player, if maison then PLATS[numero].bravo else PLATS[numero].rate)
end)

Noyau.ecouter("BuvetteGeste", function(player, heure)
	local cuisine, t = cuisines[player], Noyau.heure(heure)
	if not cuisine or not t then
		return
	end
	local geste, reussi = Buvettes.juger(cuisine.debut, t)
	if geste and cuisine.faits[geste] == nil then
		cuisine.faits[geste] = reussi
		cuisine.reussites += if reussi then 1 else 0
		Noyau.dire(nil, "BuvetteGeste", cuisine.place, reussi, player)
	end
end)

-- 4. Manger. Trois bouchées, et l'objet rapetisse autour de la main.
local BOUCHE = Vector3.new(0.35, 0.9, -1.3)

local function taille(reste: number): number
	return 0.4 + 0.6 * reste / Buvettes.BOUCHEES
end

Noyau.ecouter("BuvetteManger", function(player)
	local objet = tenue(player)
	if not objet or Noyau.tropVite(player, "BuvetteManger", 0.9) then
		return
	end
	tendre(player, BOUCHE, 0.7)
	task.wait(0.35) -- la main arrive à la bouche
	if tenue(player) ~= objet then
		return -- offerte, rangée ou perdue entre-temps
	end
	Noyau.dire(nil, "BuvetteBouchee", player)
	local reste = (objet:GetAttribute("Reste") :: number) - 1
	if reste <= 0 then
		lacher(player)
		task.delay(0.25, objet.Destroy, objet) -- le temps que les dernières miettes partent
		return
	end
	objet:SetAttribute("Reste", reste)
	local f = taille(reste) / taille(reste + 1)
	for _, piece in objet:GetChildren() do
		local soudure = piece:FindFirstChildOfClass("Weld")
		if soudure and piece:IsA("BasePart") then
			piece.Size *= f
			soudure.C0 = CFrame.new(soudure.C0.Position * f) * soudure.C0.Rotation
		end
	end
end)

-- 5. Trinquer avec le plus proche qui a aussi une gourmandise.
Noyau.ecouter("BuvetteTrinquer", function(player)
	local corps = Noyau.racine(player)
	if not corps or not tenue(player) or Noyau.tropVite(player, "BuvetteTrinquer", Buvettes.ENTRE_TCHINS) then
		return
	end
	local ami: Player?, distance = nil, Buvettes.PROCHE
	for _, autre in Players:GetPlayers() do
		local la = autre ~= player and tenue(autre) and Noyau.racine(autre)
		local d = if la then (la.Position - corps.Position).Magnitude else math.huge
		if d <= distance then
			ami, distance = autre, d
		end
	end
	if not ami then
		Noyau.notifier(player, "Approche-toi de quelqu'un qui a aussi une gourmandise.", true)
		return
	elseif Noyau.tropVite(ami, "BuvetteTrinquer", Buvettes.ENTRE_TCHINS) then
		return -- il vient de trinquer : on ne lui secoue pas le bras sans arrêt
	end
	local milieu = (corps.Position + (Noyau.racine(ami) :: BasePart).Position) / 2
	for _, p in { player, ami } do
		-- Debout, son appareil le tourne vers l'autre. Assis, il ne tourne pas : on vise le vrai point.
		local assis = Noyau.assis(vivant(p) :: Humanoid)
		local place = if assis
			then (Noyau.racine(p) :: BasePart).CFrame:PointToObjectSpace(milieu)
			else Vector3.new(0.4, 0, -distance / 2)
		tendre(p, place + Vector3.new(0, 1.2, 0), 1)
	end
	Noyau.dire(nil, "BuvetteTchin", player, ami)
end)

-- 6. Offrir. Une seule offre à la fois, et on n'insiste pas : un silence compte comme un refus.
type Offre = { de: Player, objet: Tool }
local offres: { [Player]: Offre } = {} -- par celui qui doit répondre
local refus: { [string]: { nombre: number, quand: number } } = {} -- « id de l'un > id de l'autre » : partir et revenir n'efface rien

local function paire(de: Player, a: Player): string
	return `{de.UserId} > {a.UserId}`
end

local function refuser(player: Player)
	local offre = offres[player]
	offres[player] = nil
	local cle = paire(offre.de, player)
	refus[cle] = { nombre = (if refus[cle] then refus[cle].nombre else 0) + 1, quand = os.clock() }
	Noyau.notifier(offre.de, "Pas cette fois.", true)
end

Noyau.ecouter("BuvetteOffrir", function(player, autre)
	local objet = tenue(player)
	if not objet or typeof(autre) ~= "Instance" or not autre:IsA("Player") or autre == player then
		return
	end
	local cle = paire(player, autre)
	if refus[cle] and refus[cle].nombre >= Buvettes.REFUS and os.clock() - refus[cle].quand >= Buvettes.TREVE then
		refus[cle] = nil -- la trêve est finie
	end
	local attend = false
	for _, offre in offres do
		attend = attend or offre.de == player
	end
	local la = Noyau.racine(autre)
	local non = if not la or not Noyau.pres(player, la.Position, Buvettes.PROCHE + 2) -- 2 studs : le temps du message, il a bougé
		then `{autre.DisplayName} est trop loin.`
		elseif refus[cle] and refus[cle].nombre >= Buvettes.REFUS then `{autre.DisplayName} n'en veut pas pour le moment.`
		elseif enMain[autre] or offres[autre] or autre:GetAttribute("Activite") or not vivant(autre)
		then `{autre.DisplayName} a les mains prises pour l'instant.`
		elseif attend then "Attends d'abord la réponse."
		elseif Noyau.tropVite(player, "BuvetteOffrir", Buvettes.ENTRE_OFFRES) then "Attends un peu avant de proposer encore."
		else nil
	if non then
		Noyau.notifier(player, non, true)
		return
	end
	local offre = { de = player, objet = objet }
	offres[autre] = offre
	local plat = PLATS[objet:GetAttribute("Plat")]
	local entamee = (objet:GetAttribute("Reste") :: number) < Buvettes.BOUCHEES
	Noyau.dire(autre, "BuvetteOffre", `{player.DisplayName} t'offre {if entamee then "la fin de " .. plat.sa else plat.une} !`)
	Noyau.notifier(player, `Tu proposes {plat.ta} à {autre.DisplayName}.`, true)
	task.wait(Buvettes.REPONSE + 0.5) -- une demi-seconde de plus pour une réponse de dernière minute
	if offres[autre] == offre then
		refuser(autre)
	end
end)

Noyau.ecouter("BuvetteReponse", function(player, oui)
	local offre = offres[player]
	if not offre then
		return
	elseif oui ~= true then
		refuser(player)
		return
	end
	offres[player] = nil
	local de, objet = offre.de, offre.objet
	local la = Noyau.racine(de)
	-- Dix secondes ont pu passer : tout est revérifié.
	local non = if not de.Parent or not la then `{de.DisplayName} n'est plus là.`
		elseif tenue(de) ~= objet then `Trop tard : {de.DisplayName} n'a plus rien à offrir.`
		elseif not Noyau.pres(player, la.Position, Buvettes.PROCHE + 5) then `{de.DisplayName} est trop loin.`
		elseif enMain[player] or player:GetAttribute("Activite") or not vivant(player) then "Tu as déjà les mains prises."
		else nil
	if non then
		Noyau.notifier(player, non)
		if de.Parent then
			Noyau.notifier(de, "Pas cette fois.", true)
		end
		return
	end
	refus[paire(de, player)] = nil
	lacher(de)
	objet.Parent = nil
	confier(player, objet, (la :: BasePart).CFrame * REPOS, Workspace:GetServerTimeNow() - Buvettes.REBOND) -- sans rebond : elle file d'une main à l'autre
	Noyau.notifier(de, `{player.DisplayName} prend {PLATS[objet:GetAttribute("Plat")].ta} !`)
	Noyau.notifier(player, `Dis merci à {de.DisplayName} !`)
end)

Players.PlayerRemoving:Connect(function(player)
	jeter(player)
	if offres[player] then
		Noyau.notifier(offres[player].de, `{player.DisplayName} n'est plus là.`, true)
		offres[player] = nil
	end
end)

return { servir = servir, jeter = jeter } -- pour le feu de camp

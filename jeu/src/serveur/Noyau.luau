-- Ce que toutes les attractions partagent côté serveur : messages, argent, et « postes » qui retiennent un joueur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Lots = require(ReplicatedStorage.Commun.Lots)
local Reseau = ReplicatedStorage.Reseau

export type Donnees = {
	pieces: number,
	tickets: number,
	lots: { [string]: string }, -- « jeu » : gagné à la machine ; « robux » : acheté, ou reçu à la place d'un lot acheté. Un double rend des tickets seulement dans le premier cas
	porte: { [string]: string }, -- le titre, la traînée et l'aura portés, par sorte ; vide : rangé
	attente: string?, -- lot tiré et payé, boule pas encore ouverte
	eclipse: number?, -- dernière fois que ce joueur a lancé l'Éclipse
	choix: { [string]: string }?, -- modèles choisis dans la boutique, avant de payer
	actif: number, -- minutes de jeu sans être absent, toutes visites comprises
	bienvenue: boolean?, -- tickets de bienvenue déjà donnés
	tirOffert: boolean?, -- première partie de tir déjà jouée
	recus: { string },
	records: { [string]: number },
	reglages: { [string]: boolean }, -- vide tant que le joueur n'a rien choisi
	jour: { [string]: number }, -- tickets gagnés aujourd'hui, par activité, et la date du jour
	album: { any }, -- bandes du photomaton
	pseudo: any?, -- style choisi pour le pseudo ; vide : le style par défaut
}
-- Un poste retient le joueur : stand de tir, cuisine, scène… Un seul à la fois.
export type Poste = { joueur: Player, nom: string, quitter: () -> () }

local Noyau = {}
Noyau.donnees = {} :: { [Player]: Donnees }

-- 1. Messages. Une seule porte dans chaque sens : le premier mot dit quelle attraction est concernée.
local ecoutes: { [string]: (Player, ...any) -> () } = {}
local derniers: { [Player]: { [string]: number } } = {}
local seaux: { [Player]: { reste: number, vu: number } } = {}

-- Vrai si le joueur redemande la même chose trop vite : on ignore alors sa demande.
function Noyau.tropVite(player: Player, quoi: string, delai: number): boolean
	local t = derniers[player] or {}
	derniers[player] = t
	local maintenant = os.clock()
	if maintenant - (t[quoi] or -math.huge) < delai then
		return true
	end
	t[quoi] = maintenant
	return false
end

-- Ce que les joueurs envoient avec Reseau.Action:FireServer(nom, …). Tout peut être faux : chaque attraction vérifie.
function Noyau.ecouter(nom: string, f: (Player, ...any) -> ())
	assert(not ecoutes[nom], nom)
	ecoutes[nom] = f
end
-- 30 messages d'un coup, puis 30 par seconde : personne n'appuie aussi vite, au-delà c'est un tricheur.
local function deborde(player: Player): boolean
	local seau = seaux[player] or { reste = 30, vu = os.clock() }
	seaux[player] = seau
	seau.reste = math.min(30, seau.reste + (os.clock() - seau.vu) * 30)
	seau.vu = os.clock()
	if seau.reste < 1 then
		return true
	end
	seau.reste -= 1
	return false
end
(Reseau.Action :: RemoteEvent).OnServerEvent:Connect(function(player, nom, ...)
	local f = type(nom) == "string" and ecoutes[nom]
	if f and not deborde(player) then
		f(player, ...)
	end
end)

-- L'heure du serveur à laquelle le joueur dit avoir appuyé, pour les jeux d'adresse : un téléphone lent n'est pas puni.
-- On la croit si le trajet du message l'explique. shortcut: un tricheur peut gagner 0,6 s, à revoir si un jeu rapporte gros.
function Noyau.heure(t: any): number?
	local maintenant = Workspace:GetServerTimeNow()
	return if type(t) == "number" and t >= maintenant - 0.6 and t <= maintenant + 0.1 then t else nil
end

-- Vers un joueur (ou tous si « player » est vide) : reçu par Liaison.ecouter(nom, …) sur l'appareil.
function Noyau.dire(player: Player?, nom: string, ...: any)
	local evenement = Reseau.Evenement :: RemoteEvent
	if player then
		evenement:FireClient(player, nom, ...)
	else
		evenement:FireAllClients(nom, ...)
	end
end

-- « discret » : sans son, pour ce qui revient tout le temps.
function Noyau.notifier(player: Player, texte: string, discret: boolean?)
	(Reseau.Notif :: RemoteEvent):FireClient(player, texte, discret)
end

-- 2. Personnages
function Noyau.racine(player: Player): BasePart?
	local perso = player.Character
	return perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Noyau.pres(player: Player, point: Vector3, distance: number): boolean
	local corps = Noyau.racine(player)
	return corps ~= nil and (corps.Position - point).Magnitude <= distance
end

-- SeatPart peut rester rempli après un départ (bug de Roblox) : seul l'occupant du siège fait foi.
function Noyau.assis(humanoid: Humanoid): boolean
	local siege = humanoid.SeatPart :: Seat?
	return siege ~= nil and siege.Occupant == humanoid
end

-- 3. Argent
function Noyau.possede(player: Player, cle: string): boolean
	if cle == "Fly" and Noyau.possede(player, "VIP") then
		return true -- le VIP contient le Fly
	end
	local d = Noyau.donnees[player]
	return (d ~= nil and d.lots[cle] ~= nil) or player:GetAttribute("Pass_" .. cle) == true
end

-- Vitesse et super saut : à tout le monde, après assez de minutes de jeu actif. Chacun peut les couper dans les réglages.
function Noyau.avantage(player: Player, reglage: "SansVitesse" | "SansSaut"): boolean
	local d = Noyau.donnees[player]
	return d ~= nil and d.actif >= Config.MINUTES_AVANTAGES and not d.reglages[reglage]
end

-- À quelle vitesse ce joueur marche. Occupé, il ne marche pas : ancré, son corps courrait sur place.
function Noyau.vitesse(player: Player): number
	if player:GetAttribute("Activite") then
		return 0
	end
	return if Noyau.avantage(player, "SansVitesse") then Config.VITESSE.rapide else Config.VITESSE.normale
end

function Noyau.publier(player: Player)
	local d = Noyau.donnees[player]
	if not d then
		return
	end
	player:SetAttribute("Pieces", d.pieces)
	player:SetAttribute("Tickets", d.tickets)
	player:SetAttribute("Actif", math.min(d.actif, Config.MINUTES_AVANTAGES))
	player:SetAttribute("TirOffert", d.tirOffert ~= true)
	for sorte, lot in d.porte do
		player:SetAttribute(sorte, lot) -- « Titre », « Trainee », « Aura » : chaque appareil les dessine
	end
	for cle, valeur in d.reglages do
		player:SetAttribute(cle, valeur)
	end
	for _, lot in Lots.TOUS do
		player:SetAttribute(Lots.attribut(lot), Noyau.possede(player, lot))
	end
end

-- Retire le prix, ou explique ce qui manque.
function Noyau.payer(player: Player, prix: number): boolean
	local d = Noyau.donnees[player]
	if not d then
		Noyau.notifier(player, "Ta partie se charge encore, réessaie dans un instant.")
		return false
	end
	if d.pieces < prix then
		Noyau.notifier(player, `Il te faut {prix} pièces. Tu en gagnes chaque minute !`)
		return false
	end
	d.pieces -= prix
	Noyau.publier(player)
	return true
end

function Noyau.gagner(player: Player, pieces: number, tickets: number)
	local d = Noyau.donnees[player]
	if d then
		d.pieces += pieces
		d.tickets += tickets
		Noyau.publier(player)
	end
end

-- Tickets d'une activité qu'on peut refaire sans fin : pas plus de « maximum » par jour, même en revenant. Rend ce qui est donné.
function Noyau.gagnerDuJour(player: Player, activite: string, tickets: number, maximum: number): number
	local d = Noyau.donnees[player]
	if not d then
		return 0
	end
	local date = os.time() // 86400 -- le jour change à minuit, heure de Londres
	if d.jour.date ~= date then
		d.jour = { date = date }
	end
	local deja = d.jour[activite] or 0
	local donnes = math.clamp(maximum - deja, 0, tickets)
	d.jour[activite] = deja + donnes
	Noyau.gagner(player, 0, donnes)
	return donnes
end

-- 4. Postes
local postes: { [Player]: Poste } = {}

-- Vrai si le joueur est vivant, debout et sans activité.
function Noyau.libre(player: Player): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return not postes[player] and humanoid ~= nil and humanoid.Health > 0 and not Noyau.assis(humanoid)
end

-- Pareil, pour répondre à un bouton : sinon, le joueur lit pourquoi rien ne se passe.
function Noyau.pret(player: Player): boolean
	local ok = Noyau.libre(player)
	if not ok then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local assis = humanoid ~= nil and Noyau.assis(humanoid)
		Noyau.notifier(player, if postes[player] then "Finis d'abord ce que tu fais." elseif assis then "Lève-toi d'abord." else "Attends de réapparaître.")
	end
	return ok
end

-- Où mettre le personnage pour que ses pieds touchent ce point du sol. Un corps ancré ne tombe pas : il faut le calculer.
function Noyau.debout(player: Player, sol: CFrame): CFrame
	local humanoid = (player.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	local corps = Noyau.racine(player) :: BasePart
	local jambe = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else 0 -- un vieux corps ne les compte pas dans HipHeight
	return sol * CFrame.new(0, jambe + humanoid.HipHeight + corps.Size.Y / 2, 0)
end

-- Installe le joueur à un poste, ou rend « nil » s'il n'est pas libre. Avec un cadre, il y est posé et ne peut plus marcher.
-- « fin » est appelée une seule fois, quelle que soit la façon de partir : bouton Quitter, mort, réapparition, déconnexion.
function Noyau.installer(player: Player, nom: string, cadre: CFrame?, fin: () -> ()): Poste?
	local perso = player.Character
	local corps = Noyau.racine(player)
	local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
	if not perso or not corps or not humanoid or not Noyau.libre(player) then
		return nil
	end
	local retour = perso:GetPivot()
	local liens: { RBXScriptConnection } = {}
	local poste = { joueur = player, nom = nom } :: Poste
	function poste.quitter()
		if postes[player] ~= poste then
			return
		end
		postes[player] = nil
		for _, lien in liens do
			lien:Disconnect()
		end
		if cadre and corps.Parent then
			if humanoid.Health > 0 then
				perso:PivotTo(retour)
			end
			corps.Anchored = false -- en dernier : Roblox rend alors la main à l'appareil du joueur
		end
		player:SetAttribute("Activite", nil)
		humanoid.WalkSpeed = Noyau.vitesse(player)
		fin()
	end
	postes[player] = poste
	table.insert(liens, humanoid.Died:Connect(poste.quitter))
	table.insert(liens, player.CharacterRemoving:Connect(poste.quitter))
	if cadre then
		humanoid.WalkSpeed = 0 -- arrêté d'abord : ancré en pleine course, il courrait sur place jusqu'à la fin
		perso:PivotTo(cadre)
		task.delay(0.3, function()
			if postes[player] == poste then
				corps.Anchored = true -- puis ancré : l'appareil du joueur ne peut plus contredire le déplacement
				perso:PivotTo(cadre)
			end
		end)
	end
	player:SetAttribute("Activite", nom)
	return poste
end

function Noyau.quitter(player: Player)
	local poste = postes[player]
	if poste then
		poste.quitter()
	end
end
Noyau.ecouter("Quitter", Noyau.quitter)

Players.PlayerRemoving:Connect(function(player)
	Noyau.quitter(player)
	derniers[player] = nil
	seaux[player] = nil
end)

return Noyau

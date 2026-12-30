-- Carrousel gratuit : chacun choisit son cheval et, s'il veut, attrape des anneaux avec les autres.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Regles = require(ReplicatedStorage.Commun.Carrousel)
local Noyau = require(script.Parent.Noyau)
local Poses = require(script.Parent.Poses)
local Sieges = require(script.Parent.Sieges)
local carrousel = Workspace.Carte.Attractions.Carrousel
local quai = carrousel.Quai :: BasePart

-- 1. Les cavaliers. L'attribut « CarrouselCheval » d'un joueur dit à tous quel cheval il monte.
type Carnet = { reponses: { [number]: boolean }, bons: number }
local carnets: { [Player]: Carnet } = {} -- un par joueur assis : ses anneaux de ce tour
local chevaux: { Seat } = {}

local function ouvrirCarnet(player: Player)
	carnets[player] = { reponses = {}, bons = 0 }
	player:SetAttribute("CarrouselAnneaux", 0)
end

for i in Regles.CHEVAUX do
	local siege = Sieges.preparer(carrousel.Cabines["Cheval" .. i], quai)[1]
	chevaux[i] = siege
	local cavalier: Player?, relacher: (() -> ())? = nil, nil
	-- Descendre, mourir, réapparaître, se déconnecter : tout passe par ici.
	siege:GetPropertyChangedSignal("Occupant"):Connect(function()
		if cavalier and relacher then
			relacher()
			carnets[cavalier] = nil
			cavalier:SetAttribute("CarrouselCheval", nil)
		end
		cavalier = Sieges.joueur(siege)
		if cavalier then
			local prises = siege :: any
			relacher = Poses.prendre(cavalier, {
				RightHand = prises.MainDroite,
				LeftHand = prises.MainGauche,
				RightFoot = prises.PiedDroit,
				LeftFoot = prises.PiedGauche,
			})
			ouvrirCarnet(cavalier)
			cavalier:SetAttribute("CarrouselCheval", i)
		end
	end)
end

-- 2. Monter. L'invite ouvre la fenêtre du choix sur l'appareil ; la réponse revient ici.
local invite = quai:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
invite.Triggered:Connect(function(player)
	if Noyau.pret(player) then
		Noyau.dire(player, "CarrouselChoix")
	end
end)

local promis: { [Seat]: number } = {} -- quand on l'a donné : le temps de s'asseoir, il n'est plus libre
local function pris(siege: Seat): boolean
	return siege.Occupant ~= nil or os.clock() - (promis[siege] or -math.huge) < 0.5
end

-- Un cheval libre au hasard, à côté de quelqu'un si possible.
local melange = Random.new()
local function auHasard(player: Player): Seat?
	local voisins: { Seat }, tous: { Seat } = {}, {}
	for i, siege in chevaux do
		if not pris(siege) then
			table.insert(tous, siege)
			if chevaux[(i - 2) % #chevaux + 1].Occupant or chevaux[i % #chevaux + 1].Occupant then
				table.insert(voisins, siege)
			end
		end
	end
	melange:Shuffle(voisins)
	melange:Shuffle(tous)
	return Sieges.libre(player, voisins) or Sieges.libre(player, tous)
end

-- « numero » : le cheval choisi, ou 0 pour un cheval au hasard.
Noyau.ecouter("CarrouselMonter", function(player, numero)
	if numero ~= 0 and not chevaux[numero] or Noyau.tropVite(player, "CarrouselMonter", 0.3) or not Noyau.pret(player) then
		return
	elseif not Noyau.pres(player, quai.Position, 25) then
		Noyau.notifier(player, "Reviens près du quai pour monter.")
		return
	end
	local siege = if numero == 0 then auHasard(player) else chevaux[numero]
	if not siege then
		Noyau.notifier(player, "C'est complet, reviens dans un instant !")
	elseif pris(siege) then
		Noyau.notifier(player, "Ce cheval vient d'être pris,\nchoisis-en un autre !")
	else
		promis[siege] = os.clock()
		Sieges.asseoir(player, siege)
	end
end)

-- 3. Jeu des anneaux, seulement pour qui le demande. « CarrouselJeu » reste d'un tour à l'autre et si on remonte plus tard.
local gagnes: { [number]: boolean } = {} -- anneaux de ce tour gagnés ensemble
local ensemble = 0
local payes: { [Player]: boolean } = {} -- à part des carnets : descendre et remonter ne fait pas gagner deux fois

Noyau.ecouter("CarrouselJouer", function(player, oui)
	if type(oui) == "boolean" then
		player:SetAttribute("CarrouselJeu", oui)
	end
end)

local function gagnerEnsemble(numero: number)
	local joueurs, reussites = 0, 0
	for player, carnet in carnets do
		joueurs += if player:GetAttribute("CarrouselJeu") then 1 else 0
		reussites += if carnet.reponses[numero] then 1 else 0
	end
	if gagnes[numero] or not Regles.ensemble(reussites, joueurs) then
		return
	end
	gagnes[numero] = true
	ensemble += 1
	carrousel:SetAttribute("Ensemble", ensemble)
	if ensemble == Regles.ENSEMBLE then
		carrousel:SetAttribute("Lumiere", Workspace:GetServerTimeNow())
	end
end

-- « t » : l'heure à laquelle le joueur dit avoir appuyé. Une seule réponse par anneau, bonne ou mauvaise.
Noyau.ecouter("CarrouselAnneau", function(player, t)
	local heure, carnet = Noyau.heure(t), carnets[player]
	if not heure or not carnet or not player:GetAttribute("CarrouselJeu") then
		return
	end
	local numero, ecart = Regles.anneau(heure)
	if not Regles.juger(ecart) or carnet.reponses[numero] ~= nil then
		return
	end
	carnet.reponses[numero] = math.abs(ecart) <= Regles.REUSSI
	if not carnet.reponses[numero] then
		return
	end
	carnet.bons += 1
	player:SetAttribute("CarrouselAnneaux", carnet.bons)
	gagnerEnsemble(numero)
	-- Le carrousel illuminé, tous ceux qui ont aidé gagnent ; celui qui attrape son premier anneau juste après aussi.
	for gagnant, c in if ensemble >= Regles.ENSEMBLE then carnets else {} do
		if c.bons > 0 and not payes[gagnant] then
			payes[gagnant] = true
			local tickets = Noyau.gagnerDuJour(gagnant, "Carrousel", Config.CARROUSEL.tickets, Config.CARROUSEL.parJour)
			Noyau.notifier(gagnant, if tickets > 0 then `Gagné ensemble ! +{tickets} tickets` else "Gagné ensemble ! Tu as déjà tous tes tickets du jour ici.")
		end
	end
end)

-- À chaque départ, les compteurs repartent de zéro.
task.spawn(function()
	while true do
		gagnes, ensemble, payes = {}, 0, {}
		carrousel:SetAttribute("Ensemble", 0)
		for player in carnets do
			ouvrirCarnet(player)
		end
		task.wait(Regles.DUREE - Regles.depuis(Workspace:GetServerTimeNow()))
	end
end)

return nil

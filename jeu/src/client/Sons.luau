-- Sons : la musique et les effets ont chacun leur volume, réglables, et baissent quand quelqu'un parle à côté.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local LISTE = require(ReplicatedStorage.Commun.Sons) :: any
local player = Players.LocalPlayer
local SOUS_LA_VOIX = 0.3

SoundService.DopplerScale = 0 -- sinon la musique se désaccorde pour qui passe en tournant sur un manège

local Sons = {}
local groupes: { [string]: SoundGroup } = {}
for _, nom in { "Musique", "Sons" } do
	local groupe = Instance.new("SoundGroup")
	groupe.Name = nom
	groupe.Parent = SoundService
	groupes[nom] = groupe
end

-- Un modèle muet de chaque son, dès l'arrivée : Roblox a le temps de charger les fichiers avant le premier « 3, 2, 1 ».
local modeles: { [string]: Sound } = {}
for nom, fiche in LISTE do
	local numero = if fiche.id ~= 0 then fiche.id else fiche.secours
	if not numero then
		continue -- pas encore de fichier, et aucun son de secours : silence
	end
	local son = Instance.new("Sound")
	son.Name = nom
	son.SoundId = "rbxassetid://" .. numero
	son.Volume = fiche.volume
	son.PlaybackSpeed = if fiche.id ~= 0 then 1 else fiche.vitesse or 1
	son.Looped = fiche.boucle == true
	-- Bien fort à côté, éteint en douceur à 80 studs, comme une voix.
	son.RollOffMode = Enum.RollOffMode.InverseTapered
	son.RollOffMinDistance, son.RollOffMaxDistance = fiche.proche or 10, fiche.loin or 80
	son.Parent = SoundService
	modeles[nom] = son
end

-- Chaque appel joue sa propre copie : deux fusées ou deux applaudissements se chevauchent sans se couper.
local function lancer(nom: string, groupe: string, piece: BasePart?): Sound?
	local modele = modeles[nom]
	if not modele then
		return nil
	end
	local son = modele:Clone()
	son.SoundGroup = groupes[groupe]
	son.Parent = piece or SoundService
	son:Play()
	return son
end

-- Un son court. Avec une pièce, on l'entend venir de là ; sans pièce, il est pour toi seul.
function Sons.jouer(nom: string, piece: BasePart?)
	local modele = modeles[nom]
	if modele and piece and ((Workspace.CurrentCamera :: Camera).CFrame.Position - piece.Position).Magnitude > modele.RollOffMaxDistance then
		return -- trop loin pour l'entendre
	end
	local son = lancer(nom, "Sons", piece)
	if son then
		task.delay(10, son.Destroy, son) -- pas l'événement Ended : il ne vient jamais si le fichier n'est pas encore accepté
	end
end

-- Une musique. Rend le son, pour l'arrêter, changer son volume ou sa place (TimePosition : rejoindre un spectacle commencé) ;
-- rien s'il n'y a pas encore de fichier. groupe : « Sons » pour un bruit sans fin, comme le feu, qui n'est pas une musique.
function Sons.musique(nom: string, piece: BasePart?, groupe: string?): Sound?
	return lancer(nom, groupe or "Musique", piece)
end

local function regler()
	local voix = player:GetAttribute("VoixProche")
	-- Baisse vite, remonte lentement : entre deux phrases, la musique ne « pompe » pas.
	local duree = TweenInfo.new(if voix then 0.2 else 1)
	for nom, groupe in groupes do
		local volume = if player:GetAttribute("Sans" .. nom) then 0 elseif voix then SOUS_LA_VOIX else 1
		TweenService:Create(groupe, duree, { Volume = volume }):Play()
	end
end
for _, attribut in { "VoixProche", "SansMusique", "SansSons" } do
	player:GetAttributeChangedSignal(attribut):Connect(regler)
end
regler()

return Sons

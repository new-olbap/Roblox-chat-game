-- Sons : la musique et les effets ont chacun leur volume, réglables, et baissent quand quelqu'un parle à côté.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local LISTE = require(ReplicatedStorage.Commun.Sons) :: any
local player = Players.LocalPlayer
local SOUS_LA_VOIX = 0.3

local Sons = {}
local groupes: { [string]: SoundGroup } = {}
for _, nom in { "Musique", "Sons" } do
	local groupe = Instance.new("SoundGroup")
	groupe.Name = nom
	groupe.Parent = SoundService
	groupes[nom] = groupe
end

local function fabriquer(nom: string, groupe: string, parent: Instance): Sound?
	local fiche = LISTE[nom]
	local numero = if fiche.id ~= 0 then fiche.id else fiche.secours
	if not numero then
		return nil -- pas encore de fichier, et aucun son de secours : silence
	end
	local son = Instance.new("Sound")
	son.Name = nom
	son.SoundId = "rbxassetid://" .. numero
	son.Volume = fiche.volume
	son.PlaybackSpeed = if fiche.id ~= 0 then 1 else fiche.vitesse or 1
	son.SoundGroup = groupes[groupe]
	-- Bien fort à côté, éteint en douceur à 80 studs, comme une voix.
	son.RollOffMode = Enum.RollOffMode.InverseTapered
	son.RollOffMinDistance, son.RollOffMaxDistance = 10, 80
	son.Parent = parent
	return son
end

-- Un son court. Avec une pièce, on l'entend venir de là ; sans pièce, il est pour toi seul.
local prets: { [Instance]: { [string]: Sound | false } } = {}
function Sons.jouer(nom: string, piece: BasePart?)
	local parent: Instance = piece or SoundService
	local sons = prets[parent] or {}
	prets[parent] = sons
	if sons[nom] == nil then
		sons[nom] = fabriquer(nom, "Sons", parent) or false
	end
	local son = sons[nom]
	if son then
		son:Play()
	end
end

-- Une musique en boucle. Rend le son, pour l'arrêter ou changer son volume ; rien s'il n'y a pas encore de fichier.
function Sons.musique(nom: string, piece: BasePart?): Sound?
	local son = fabriquer(nom, "Musique", piece or SoundService)
	if son then
		son.Looped = true
		son:Play()
	end
	return son
end

local function regler()
	local voix = if player:GetAttribute("VoixProche") then SOUS_LA_VOIX else 1
	for nom, groupe in groupes do
		local volume = if player:GetAttribute("Sans" .. nom) then 0 else voix
		TweenService:Create(groupe, TweenInfo.new(0.4), { Volume = volume }):Play()
	end
end
for _, attribut in { "VoixProche", "SansMusique", "SansSons" } do
	player:GetAttributeChangedSignal(attribut):Connect(regler)
end
regler()

return Sons

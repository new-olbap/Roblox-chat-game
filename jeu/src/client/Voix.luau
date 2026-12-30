-- Voix : qui parle, à quel volume, et jusqu'où. Roblox crée tout seul le micro de chaque joueur (UseAudioApi) ;
-- ici on règle seulement la portée, et on mesure. Un joueur sans vocal n'a pas de micro : rien ne casse.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Talents = require(ReplicatedStorage.Commun.Talents)
local player = Players.LocalPlayer

local Voix = {}
-- Le volume d'une voix selon la distance, en studs. « gene » : plus près que ça, elle fait baisser la musique.
local COURBES = {
	Normale = { points = { [7] = 1, [25] = 0.57, [43] = 0.26, [62] = 0.06, [80] = 0 }, gene = 20 }, -- la courbe habituelle du vocal Roblox
	Megaphone = { points = { [100] = 1, [400] = 0.3 }, gene = math.huge }, -- toute la fête
	MegaphoneBas = { points = { [100] = 0.25, [400] = 0.075 }, gene = 0 }, -- la même, au quart
	Talents = { points = { [Talents.PUBLIC] = 1, [75] = 0 }, gene = 75 }, -- pour le public : pleine jusqu'au dernier banc
	Muette = { points = { [0] = 0, [1] = 0 }, gene = 0 },
} :: { [string]: any }
local FEU, RAYON = Vector3.new(-94, 3, 98.5), 20 -- le feu de camp : on y parle doucement
local PAUSE = 1.5 -- secondes de silence avant de remonter la musique
Voix.SEUIL = 0.01 -- le volume à partir duquel c'est une voix

local function micro(joueur: Player): AudioDeviceInput?
	return joueur:FindFirstChildWhichIsA("AudioDeviceInput")
end

function Voix.aUnMicro(joueur: Player): boolean
	return micro(joueur) ~= nil
end

-- Volume de la voix de ce joueur en ce moment : 0 en silence, environ 0,02 à 0,06 quand il parle.
function Voix.niveau(joueur: Player): number
	local source = micro(joueur)
	if not source then
		return 0
	end
	local mesure = source:FindFirstChildOfClass("AudioAnalyzer")
	if not mesure then
		mesure = Instance.new("AudioAnalyzer")
		mesure.SpectrumEnabled = false -- le volume seul : bien moins de calcul
		mesure.Parent = source
		local fil = Instance.new("Wire")
		fil.SourceInstance, fil.TargetInstance = source, mesure
		fil.Parent = mesure
	end
	return mesure.RmsLevel
end

local function emetteur(source: AudioDeviceInput): AudioEmitter?
	for _, fil in source:GetConnectedWires("Output") do
		local cible = fil.TargetInstance
		if cible and cible:IsA("AudioEmitter") then
			return cible
		end
	end
	return nil
end

local function position(joueur: Player): Vector3?
	local corps = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return corps and corps.Position
end

-- Au feu de camp et devant un passage de la scène de talents, le mégaphone de la place ne doit pas couvrir ce qu'on écoute.
local scene = Workspace.Carte.Talents
local function auCalme(ici: Vector3): boolean
	local passage = scene:GetAttribute("Parleur") and (scene:GetAttribute("Fin") or 0) > Workspace:GetServerTimeNow()
	return (ici - FEU).Magnitude < RAYON or (passage and (ici - scene.Centre.Position).Magnitude < Talents.PUBLIC)
end

-- Comment j'entends ce joueur en ce moment : un nom de COURBES.
local function courbe(joueur: Player, calme: boolean): string
	if joueur:GetAttribute("Talents") then
		-- Hors du public, sa voix habituelle : portée, elle couvrait la buvette et le coin des lampions, à 60 studs.
		return if player:GetAttribute("SansTalents") then "Muette" elseif calme then "Talents" else "Normale"
	elseif joueur:GetAttribute("Megaphone") and not player:GetAttribute("SansMegaphone") then
		return if calme then "MegaphoneBas" else "Megaphone"
	end
	return "Normale"
end

task.spawn(function()
	local entendu = -math.huge
	while true do
		task.wait(0.1)
		local ici = position(player)
		local calme = ici ~= nil and auCalme(ici)
		for _, joueur in Players:GetPlayers() do
			local source = joueur ~= player and micro(joueur)
			if not source then
				continue
			end
			local e, nom = emetteur(source), courbe(joueur, calme)
			if e and e:GetAttribute("Courbe") ~= nom then -- l'émetteur est neuf à chaque réapparition
				e:SetAttribute("Courbe", nom)
				e.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Custom -- dans un autre mode, Roblox ignore notre courbe
				e:SetDistanceAttenuation(COURBES[nom].points)
			end
			local la = position(joueur)
			if ici and la and (la - ici).Magnitude < COURBES[nom].gene and Voix.niveau(joueur) > Voix.SEUIL then
				entendu = os.clock()
			end
		end
		player:SetAttribute("VoixProche", os.clock() - entendu < PAUSE)
	end
end)

return Voix

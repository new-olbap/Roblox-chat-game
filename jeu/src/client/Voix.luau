-- Voix : qui parle, à quel volume, et jusqu'où. Roblox crée tout seul le micro de chaque joueur (UseAudioApi) ;
-- ici on règle seulement la portée, et on mesure. Un joueur sans vocal n'a pas de micro : rien ne casse.
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local Voix = {}
local NORMALE = { [7] = 1, [25] = 0.57, [43] = 0.26, [62] = 0.06, [80] = 0 } -- la courbe habituelle du vocal Roblox
local MEGAPHONE = { [100] = 1, [400] = 0.3 } -- toute la fête
local SEUIL, PRES, PAUSE = 0.01, 20, 1.5 -- volume d'une voix, studs, secondes de silence avant de remonter la musique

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

task.spawn(function()
	local entendu = -math.huge
	while true do
		task.wait(0.1)
		local ici = position(player)
		for _, joueur in Players:GetPlayers() do
			local source = joueur ~= player and micro(joueur)
			if not source then
				continue
			end
			-- Celui qui tient le mégaphone porte loin, sauf chez ceux qui l'ont coupé. L'émetteur est neuf à chaque réapparition.
			local e = emetteur(source)
			local loin = joueur:GetAttribute("Megaphone") ~= nil and not player:GetAttribute("SansMegaphone")
			if e and e:GetAttribute("Loin") ~= loin then
				e:SetAttribute("Loin", loin)
				e.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Custom -- dans un autre mode, Roblox ignore notre courbe
				e:SetDistanceAttenuation(if loin then MEGAPHONE else NORMALE)
			end
			local la = position(joueur)
			if ici and la and (loin or (la - ici).Magnitude < PRES) and Voix.niveau(joueur) > SEUIL then
				entendu = os.clock()
			end
		end
		player:SetAttribute("VoixProche", os.clock() - entendu < PAUSE)
	end
end)

return Voix

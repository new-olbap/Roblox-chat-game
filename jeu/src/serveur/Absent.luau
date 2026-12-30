-- Absent (AFK) : 5 minutes sans signe de vie. Le serveur décide seul ; l'appareil envoie seulement « je suis là », jamais « je suis absent ».
-- Un absent gagne moins (voir Joueurs), ne compte dans aucun vote et rend sa place dans les attractions. Il garde son banc, ou son coussin ailleurs qu'autour du feu.
-- shortcut: un appareil truqué peut dire « je suis là » sans fin et gagner 6 pièces de plus par minute, à revoir si des joueurs en abusent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Commun.Config)
local Noyau = require(script.Parent.Noyau)

local vus: { [Player]: number } = {} -- dernier signe de vie de chacun

local function present(player: Player)
	vus[player] = os.clock()
	if player:GetAttribute("Absent") then
		player:SetAttribute("Absent", nil)
	end
end

local function partir(player: Player)
	player:SetAttribute("Absent", true)
	Noyau.quitter(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local siege = humanoid and humanoid.SeatPart
	-- « Place » : un manège, voir Sieges.preparer. « FeuPlace » : une des huit places du feu de camp, où l'on vote.
	local soudure = siege and (siege:GetAttribute("Place") or player:GetAttribute("FeuPlace")) and siege:FindFirstChild("SeatWeld")
	if soudure and Noyau.assis(humanoid :: Humanoid) then
		soudure:Destroy() -- la façon officielle de libérer un siège
	end
end

-- Doigt, souris, clavier, manette ou micro : l'appareil regroupe tout (client/Absent.luau).
Noyau.ecouter("Actif", present)

local function arrivee(player: Player)
	present(player)
	player.Chatted:Connect(function()
		present(player)
	end)
end
Players.PlayerAdded:Connect(arrivee)
for _, player in Players:GetPlayers() do
	arrivee(player)
end
Players.PlayerRemoving:Connect(function(player)
	vus[player] = nil
end)

task.spawn(function()
	while true do
		task.wait(5)
		for player, vu in vus do
			-- « signe » en plus : l'appareil a pu garder pour lui un geste fait juste après le dernier signe.
			if os.clock() - vu >= Config.ABSENT.delai + Config.ABSENT.signe and not player:GetAttribute("Absent") then
				partir(player)
			end
		end
	end
end)

return nil

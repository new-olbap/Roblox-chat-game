-- Places assises des attractions : s'asseoir, savoir qui est où, redescendre au quai.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Noyau = require(script.Parent.Noyau)

local Sieges = {}
local quitte: { [Player]: Seat } = {} -- dernier siège de chacun : Roblox peut refuser 3 s de l'y rasseoir

function Sieges.joueur(siege: Seat): Player?
	local occupant = siege.Occupant
	return occupant and Players:GetPlayerFromCharacter(occupant.Parent)
end

-- Suit les sièges d'un groupe (une cabine, un cheval) et écrit combien sont pris dans son attribut « Passagers ».
function Sieges.preparer(groupe: Instance, quai: BasePart): { Seat }
	local sieges: { Seat } = {}
	for _, objet in groupe:GetDescendants() do
		if not objet:IsA("Seat") then
			continue
		end
		table.insert(sieges, objet)
		local place = objet.CFrame
		objet:SetAttribute("Place", place)
		local occupant: Humanoid? = nil
		objet:GetPropertyChangedSignal("Occupant"):Connect(function()
			local avant = occupant
			occupant = objet.Occupant
			local passagers = 0
			for _, siege in sieges do
				if siege.Occupant then
					passagers += 1
				end
			end
			groupe:SetAttribute("Passagers", passagers)

			local perso = avant and avant.Parent
			local player = perso and Players:GetPlayerFromCharacter(perso)
			if player then
				quitte[player] = objet
			end
			if avant and avant.Health > 0 and perso and perso:IsA("Model") and occupant ~= avant then
				-- L'appareil du joueur l'a déjà reposé sur le quai. Ici on rattrape un raté.
				task.wait(0.5)
				local corps = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
				if corps and player and Noyau.libre(player) and (corps.Position - quai.Position).Magnitude > 25 then
					perso:PivotTo(quai.CFrame + Vector3.new(math.random(-4, 4), 4, math.random(-5, 5)))
				end
			end
		end)
	end
	return sieges
end

-- Un siège libre du groupe, en évitant celui que le joueur vient de quitter.
function Sieges.libre(player: Player, sieges: { Seat }): (Seat?, number)
	local libre: Seat?, occupes = nil, 0
	for _, siege in sieges do
		if siege.Occupant then
			occupes += 1
		elseif not libre or libre == quitte[player] then
			libre = siege
		end
	end
	return libre, occupes
end

function Sieges.asseoir(player: Player, siege: Seat): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end
	siege:Sit(humanoid)
	task.wait(0.2) -- Roblox peut refuser la place qu'on vient de quitter
	local assis = Noyau.assis(humanoid)
	Noyau.notifier(player, if assis then "Saute pour descendre." else "Réessaie dans un instant.")
	return assis
end

Players.PlayerRemoving:Connect(function(player)
	quitte[player] = nil
end)

-- Celui qui se relève aussitôt peut emporter son siège, même ancré (défaut de Roblox) : chaque siège de la carte revient à sa place.
for _, siege in Workspace.Carte:GetDescendants() do
	if siege:IsA("Seat") then
		local place = siege.CFrame
		siege:GetPropertyChangedSignal("Occupant"):Connect(function()
			if not siege.Occupant then
				task.wait(0.5)
				siege.CFrame = place
			end
		end)
	end
end

return Sieges

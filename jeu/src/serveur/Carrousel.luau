-- Carrousel gratuit.
local Workspace = game:GetService("Workspace")

local Noyau = require(script.Parent.Noyau)
local Sieges = require(script.Parent.Sieges)
local carrousel = Workspace.Carte.Attractions.Carrousel

local chevaux: { Seat } = {}
for _, groupe in carrousel.Cabines:GetChildren() do
	for _, siege in Sieges.preparer(groupe, carrousel.Quai) do
		table.insert(chevaux, siege)
	end
end

local invite = carrousel.Quai:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
invite.Triggered:Connect(function(player)
	if not Noyau.libre(player) then
		return
	end
	local libre = Sieges.libre(player, chevaux)
	if libre then
		Sieges.asseoir(player, libre)
	else
		Noyau.notifier(player, "C'est complet, reviens dans un instant !")
	end
end)

return nil

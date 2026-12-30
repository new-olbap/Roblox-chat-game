-- Coins détente : on s'assoit sur un coussin en marchant dessus, ou avec son bouton. Tout le reste se passe sur les appareils.
local Workspace = game:GetService("Workspace")

local Noyau = require(script.Parent.Noyau)
local Sieges = require(script.Parent.Sieges)

for _, siege in Workspace.Carte:GetDescendants() do -- il y en a aussi autour de la machine à pince
	if not siege:IsA("Seat") or not siege.Parent.Name:match("^Coussin") then
		continue
	end
	local coussin = siege.Parent :: Model
	local invite = siege:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
	siege:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupe = siege.Occupant ~= nil
		coussin:SetAttribute("Occupe", occupe) -- « Occupant » n'arrive pas sur les appareils des joueurs
		invite.Enabled = not occupe
	end)
	invite.Triggered:Connect(function(player)
		if not siege.Occupant and Noyau.pret(player) then
			Sieges.asseoir(player, siege)
		end
	end)
end

return nil

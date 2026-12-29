-- Grande roue gratuite : on est placé avec quelqu'un si possible.
local Workspace = game:GetService("Workspace")

local Noyau = require(script.Parent.Noyau)
local Sieges = require(script.Parent.Sieges)
local roue = Workspace.Carte.Attractions.GrandeRoue

local cabines: { { Seat } } = {}
for _, cabine in roue.Cabines:GetChildren() do
	table.insert(cabines, Sieges.preparer(cabine, roue.Quai))
end

local invite = roue.Quai:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
invite.Triggered:Connect(function(player)
	if not Noyau.libre(player) then
		return
	end
	local avecQuelquun: Seat?, seul: Seat? = nil, nil
	for _, sieges in cabines do
		local libre, occupes = Sieges.libre(player, sieges)
		if libre and occupes > 0 then
			avecQuelquun = avecQuelquun or libre
		elseif libre then
			seul = seul or libre
		end
	end
	local siege = avecQuelquun or seul
	if siege then
		Sieges.asseoir(player, siege)
	else
		Noyau.notifier(player, "C'est complet, reviens dans un instant !")
	end
end)

return nil

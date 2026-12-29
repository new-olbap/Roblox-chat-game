-- Débats : on vote en se plaçant sur une dalle, même sans micro.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Noyau = require(script.Parent.Noyau)
local debat = Workspace.Carte.Debat
local ecran = debat.Ecran.Gui

local function compter(dalle: BasePart): number
	local n = 0
	for _, player in Players:GetPlayers() do
		local corps = Noyau.racine(player)
		if corps then
			local p = dalle.CFrame:PointToObjectSpace(corps.Position)
			if math.abs(p.X) < dalle.Size.X / 2 and math.abs(p.Z) < dalle.Size.Z / 2 and p.Y < 14 then
				n += 1
			end
		end
	end
	return n
end

task.spawn(function()
	local i = math.random(#Config.DEBATS)
	while true do
		local sujet = Config.DEBATS[i]
		ecran.Question.Text = sujet[1]
		ReplicatedStorage.Reseau.Notif:FireAllClients("Nouveau débat : " .. sujet[1])
		local fin = os.clock() + Config.DUREE_DEBAT
		while os.clock() < fin do
			ecran.ChoixA.Text = `{sujet[2]} : {compter(debat.DalleA)}`
			ecran.ChoixB.Text = `{sujet[3]} : {compter(debat.DalleB)}`
			task.wait(1)
		end
		i = i % #Config.DEBATS + 1
	end
end)

return nil

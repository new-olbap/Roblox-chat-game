local rbx = require("@lune/roblox")
local O = require("./outils")
local CFrame, V, TOUR = rbx.CFrame, rbx.Vector3.new, 2 * math.pi

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

essai("carrousel : exactement le même mouvement qu'avant", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	sim.appuyer("Ana", O.invite(sim, "Carrousel"))
	sim.avancer(7.3)
	local c = O.carte(sim.serveur).Attractions.Carrousel
	local centre = c.Centre.CFrame
	local tour = centre * CFrame.Angles(0, sim.heure % 24 / 24 * TOUR, 0) * centre:Inverse()
	for _, dossier in { c.Tourne, c.Cabines } do
		for _, objet in dossier:GetDescendants() do
			if objet:IsA("BasePart") then
				local vu, prevu = sim.serveur.double(objet, ana).CFrame, tour * objet.CFrame
				assert((vu.Position - prevu.Position).Magnitude < 1e-3 and vu.LookVector:Dot(prevu.LookVector) > 0.999, objet.Name)
			end
		end
	end
	return nil
end)

return essais

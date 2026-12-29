local rbx = require("@lune/roblox")
local O = require("./outils")
local V, V2, Enum = rbx.Vector3.new, rbx.Vector2.new, rbx.Enum

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

essai("fumée", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { id = 11 })
	local recus = {}
	ana.jeu:GetService("ReplicatedStorage").Reseau.Evenement.OnClientEvent:Connect(function(...)
		table.insert(recus, { ... })
	end)
	sim.avancer(1)
	local ligne = O.carte(sim.serveur).StandTir.Lignes.Ligne2
	O.corps(ana, "Ana").CFrame = ligne.Sol.CFrame + V(0, 3, 0)
	sim.avancer(0.1)
	sim.appuyer("Ana", ligne.Sol:FindFirstChildOfClass("ProximityPrompt"))
	sim.avancer(1)
	print(O.donner(sim, "Ana", "Activite"), O.donner(sim, "Ana", "Pieces"), ana.camera.CameraType)
	for texte, objet in O.menu(ana) do
		if O.visible(objet) then print("visible", texte) end
	end
	sim.avancer(10)
	for texte, objet in O.menu(ana) do
		if O.visible(objet) then print("visible", texte) end
	end
	print(#recus)
	sim.avancer(45)
	for texte, objet in O.menu(ana) do
		if O.visible(objet) then print("visible", texte) end
	end
	sim.avancer(16)
	print(O.donner(sim, "Ana", "Activite"), #recus, recus[#recus][1])
	return nil
end)

return essais

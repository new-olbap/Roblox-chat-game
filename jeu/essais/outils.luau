-- Outils partagés par les essais : un faux Roblox tout neuf, et de quoi regarder ce que voit chaque joueur.
local rbx = require("@lune/roblox")
local creerSim = require("../simulateur")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local O = { fichier = "FeteForaine.rbxl" } :: any
function O.nouveau(options: any): any
	local sim = creerSim(O.fichier, options)
	sim.demarrer()
	return sim
end
function O.carte(monde: any): any
	return monde.jeu.Workspace.Carte
end
function O.invite(sim: any, manege: string): any
	return O.carte(sim.serveur).Attractions[manege].Quai:FindFirstChildOfClass("ProximityPrompt")
end
function O.corps(monde: any, nom: string): any
	return monde.parCle["perso:" .. nom].HumanoidRootPart
end
function O.siegeDe(monde: any, nom: string): any
	return monde.assisSur[monde.parCle["humanoid:" .. nom]]
end
function O.donner(sim: any, nom: string, attribut: string): any
	return sim.serveur.parCle["joueur:" .. nom]:GetAttribute(attribut)
end
function O.menu(client: any): { [string]: any }
	local t = {}
	for _, objet in client.joueur.PlayerGui.Fete:GetDescendants() do
		if objet:IsA("TextButton") or objet:IsA("TextLabel") then
			t[objet.Text] = objet
		end
	end
	return t
end
function O.emissions(sim: any, client: any): { any }
	local t = {}
	for _, e in sim.emissions do
		if e.monde == client then
			table.insert(t, e)
		end
	end
	return t
end
function O.luminance(c: any): number
	return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
end

return O

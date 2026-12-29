-- Un débat vu par Ana, sur son téléphone. D'abord depuis la place : la discussion se termine, Dan passe chez les roses.
-- Puis sur la dalle rose, avec eux : la fin du dernier vote, où Fay les rejoint, et le verdict avec ses confettis.
local rbx = require("@lune/roblox")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local debat: any
-- Un point au sol, vu depuis l'écran : x vers la gauche de qui le regarde, z en s'éloignant. « vers » : ce qu'on regarde.
local function place(x: number, z: number): any
	local repere = debat.Ecran.CFrame
	return (repere * CFrame.new(x, 3.4 - repere.Position.Y, -z)).Position
end
local function poser(sim, O, nom: string, x: number, z: number, vx: number, vz: number)
	O.corps(sim.clientDe[nom] or sim.serveur, nom).CFrame = O.viser(place(x, z), place(vx, vz))
end
local function marcher(sim, nom: string, x: number, z: number)
	(sim.clientDe[nom] or sim.serveur).parCle["humanoid:" .. nom]:MoveTo(place(x, z))
end
-- Avance jusqu'à ce qu'il reste ce nombre de secondes à l'étape.
local function attendre(sim, phase: string, reste: number)
	while debat:GetAttribute("Phase") ~= phase or debat:GetAttribute("Fin") - sim.heure > reste do
		sim.avancer(sim.pas)
	end
end

return {
	images = 150,
	ips = 15,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		debat = O.carte(sim.serveur).Debat
		sim.arriver("Ana")
		for _, nom in { "Ben", "Clo", "Dan", "Eva", "Fay", "Gus" } do
			sim.arriver(nom, { fantome = true })
		end
		poser(sim, O, "Ana", -9, 25, 0, 0)
		poser(sim, O, "Ben", 15.5, 10, 4, 11)
		poser(sim, O, "Clo", 6, 8.5, -5, 11)
		poser(sim, O, "Dan", -5, 14, 6, 12)
		poser(sim, O, "Eva", -8, 8.5, 5, 10)
		poser(sim, O, "Fay", -4.5, 11, 10, 12)
		poser(sim, O, "Gus", -14, 12, 0, 11)
		sim.avancer(1)
		debat:SetAttribute("Question", 1) -- pain au chocolat ou chocolatine ?
		attendre(sim, "Discussion", 3)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		if n == 8 then
			marcher(sim, "Dan", 12.5, 7.5)
		elseif n == 46 then
			poser(sim, O, "Ana", 10, 13.5, 6, 0)
			attendre(sim, "Vote", 2.5)
		elseif n == 48 then
			marcher(sim, "Fay", 5, 12.5)
		end
	end,
	camera = function(sim, O, n)
		local tete = O.corps(sim.clientDe.Ana, "Ana").Position + V(0, 1.5, 0)
		if n < 46 then -- le regard levé, pour voir tout l'écran de débat
			return O.viser(place(1, 39) + V(0, 4, 0), place(-1, 0) + V(0, 8, 0)), 52
		end
		return O.viser(place(8.5, 25) + V(0, 4.5, 0), tete + V(0, 1.2, 0)), 70 -- la vue de tous les jours, sur la dalle
	end,
}

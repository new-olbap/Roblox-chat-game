-- Deux photos, sur un téléphone : un moment normal avec les ballons et les guirlandes, puis l'annonce du spectacle.
local Horaires = require("../src/commun/Ambiance")
local V = require("@lune/roblox").Vector3.new

return {
	images = 2,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		for i, p in { { 15, 52 }, { 7.5, 46 }, { 11, 43.5 }, { -3, 30 }, { -6, 27 } } do
			local nom = ({ "Ana", "Ben", "Clo", "Dan", "Eli" })[i]
			sim.arriver(nom, { fantome = i > 1 })
			local vers = if i <= 3 then V(9, 3, 47) else V(-4, 3, 28)
			O.corps(if i > 1 then sim.serveur else sim.clientDe.Ana, nom).CFrame = O.viser(V(p[1], 3, p[2]), vers)
		end
		return "Ana"
	end,
	chaque = function(sim, _, n)
		if n == 2 then
			sim.heure -= Horaires.moment(sim.heure) + Horaires.ANNONCE + 0.5
		end
	end,
	camera = function(_, O, n)
		if n == 1 then
			return O.viser(V(19, 5.5, 59), V(-3, 10.5, 25)), 60
		end
		return O.viser(V(6, 5, 33), V(-20, 14, -8)), 66
	end,
}

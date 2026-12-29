-- La grande roue vue de trois endroits, sans menus : depuis la place, tout près des ampoules, puis devant la cabine d'Ana et Ben.
-- Les trois plans montrent le même moment : le feu d'artifice part quand la cabine arrive en haut, au bout de 3 s.
local V = require("@lune/roblox").Vector3.new
local PAREIL = 840 -- s : un nombre entier de tours de roue (70 s), de vagues de lumière (3 s) et de balancements (8 s)
local depart: number, cabine: any

return {
	images = 320,
	ips = 20,
	largeur = 960,
	hauteur = 540,
	sansInterface = true,
	debut = function(sim, O)
		sim.heure = math.floor(sim.heure / 70) * 70 + PAREIL + 11 -- la première cabine sera en haut au bout de 3 s
		for _, nom in { "Ana", "Ben", "Clo" } do
			sim.arriver(nom)
		end
		sim.appuyer("Ana", O.invite(sim, "GrandeRoue"))
		sim.appuyer("Ben", O.invite(sim, "GrandeRoue"))
		sim.avancer(0.5)
		depart = sim.heure
		cabine = sim.serveur.double(O.siegeDe(sim.serveur, "Ana").Parent, sim.clientDe.Clo)
		return "Clo" -- debout sur la place
	end,
	chaque = function(sim, _, n)
		if n == 151 or n == 211 then
			sim.heure = depart + (if n == 151 then PAREIL else 2 * PAREIL)
		end
	end,
	camera = function(_, O, n)
		if n <= 150 then
			return O.viser(V(26, 24, 8), V(0, 50, -86)), 56.1 -- objectif de 19 mm
		elseif n <= 210 then
			return O.viser(V(27, 60, -38), V(17, 63, -86)), 45.7 -- 24 mm
		end
		local p = cabine.Pivot.Position
		return O.viser(p + V(12.6, -3, 3.4), p + V(0, -2.4, -0.7)), 39.8 -- 28 mm
	end,
}

-- Le spectacle de lumières, sans menus : les faisceaux sortent des lampadaires, une salve, puis le final. 12 secondes.
local Horaires = require("../src/commun/Ambiance")
local V = require("@lune/roblox").Vector3.new

local PLANS = { [1] = 0, [61] = 18.6, [106] = 25 } -- image où commence chaque plan, et à quel moment du spectacle
local debut -- heure où commence le spectacle

return {
	images = 180,
	ips = 15,
	largeur = 960,
	hauteur = 540,
	sansInterface = true,
	debut = function(sim, O)
		debut = (sim.heure // Horaires.TOUTES_LES + 1) * Horaires.TOUTES_LES
		for i, p in { { -4, 25 }, { 1, 27 }, { 5.5, 24 }, { -9.5, 21 }, { 11, 22 }, { -15, 26 }, { 17, 27 } } do
			local nom = ({ "Ana", "Ben", "Clo", "Dan", "Eli", "Fay", "Gus" })[i]
			sim.arriver(nom, { fantome = i > 1 })
			O.corps(if i > 1 then sim.serveur else sim.clientDe.Ana, nom).CFrame = O.viser(V(p[1], 3, p[2]), V(0, 3, -94))
		end
		return "Ana"
	end,
	chaque = function(sim, _, n)
		if PLANS[n] then
			sim.heure = debut + PLANS[n] - 1 / 15
		end
	end,
	camera = function(_, O, n)
		if n <= 60 then -- de l'entrée, entre les ballons
			return O.viser(V(0, 7, 53 - n / 20), V(0, 17 + n / 20, 0)), 64
		elseif n <= 105 then
			return O.viser(V(0, 5, 36), V(0, 40, -60)), 64
		end
		return O.viser(V(0, 4, 36 - (n - 105) / 20), V(0, 44, -60)), 68 -- le final, en avançant doucement
	end,
}

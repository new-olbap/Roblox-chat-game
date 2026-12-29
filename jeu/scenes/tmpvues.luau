local V = require("@lune/roblox").Vector3.new
return {
	images = 4, ips = 1, largeur = 844, hauteur = 390,
	debut = function(sim, O)
		sim.arriver("Ana")
		return "Ana"
	end,
	camera = function(sim, O, n)
		if n == 1 then -- la vue d'un joueur qui vient d'arriver : la caméra de Roblox, 12,5 studs derrière lui
			return O.viser(V(0, 8.5, 47.5), V(0, 5, 36)), 70
		elseif n == 2 then
			return O.viser(V(40, 5, 36), V(56, 6, 47)), 60
		elseif n == 3 then
			return O.viser(V(-36, 5, -14), V(-54, 6.5, -28)), 60
		end
		return O.viser(V(-3, 5, 25), V(-13, 7, 34)), 50
	end,
}

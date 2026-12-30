-- La bande de photos seule, telle qu'elle s'affiche à la fin : quatre amis, quatre photos, chacun sa pose.
local V = require("@lune/roblox").Vector3.new
local FICHES = { { 1, 1, { 1, 2, 3, 4 } }, { 2, 2, { 2, 3, 4, 1 } }, { 5, 4, { 3, 4, 1, 2 } }, { 6, 3, { 4, 1, 2, 3 } } }

return {
	images = 4,
	ips = 1,
	largeur = 1280,
	hauteur = 720,
	debut = function(sim, O)
		for i, nom in { "Ana", "Ben", "Clo", "Dan" } do
			sim.arriver(nom, { id = i, fantome = i > 1 })
		end
		sim.avancer(1)
		return "Ana"
	end,
	chaque = function(sim, _, n)
		local f = FICHES[n]
		local qui = {}
		for i, nom in { "Ana", "Ben", "Clo", "Dan" } do
			if i <= ({ 4, 4, 2, 3 })[n] then
				qui[i] = { id = i, nom = nom, poses = { f[3][i], f[3][i % 4 + 1], f[3][(i + 1) % 4 + 1], f[3][(i + 2) % 4 + 1] } }
			end
		end
		sim.serveur.jouer(function(env)
			env.require(env.game.ServerScriptService.Serveur.Noyau).dire(env.game.Players.Ana, "PhotoBande", { t = 1798635600, fond = f[1], cadre = f[2], qui = qui })
		end)
		sim.avancer(1.5)
	end,
	camera = function(_, O)
		return O.viser(V(22, 7, 84), V(29, 5.5, 62.5)), 50
	end,
}

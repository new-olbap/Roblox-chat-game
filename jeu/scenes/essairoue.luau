local rbx = require("@lune/roblox")
local Roue = require("../src/commun/Roue")
local V = rbx.Vector3.new
local base = require("./roue")
local depart
-- d'où (depuis la tête d'Ana), vers où (degrés : 0 = devant elle, 90 = la fête), hauteur du regard
local VUES = {
	{ V(2.5, 0.2, -5.6), 90, -3 }, -- de profil
	{ V(1.2, 0.8, -7), 90, -6 },
	{ V(0.8, 0.1, 1.2), 90, -3 }, -- entre les deux, vers la fête
	{ V(0.8, 0.1, -1.2), -90, -3 },
}
local s = table.clone(base)
s.images, s.ips, s.sansInterface = #VUES, 1, true
s.chaque = function(sim, O, n)
	local roue = O.carte(sim.serveur).Attractions.GrandeRoue
	depart = depart or Roue.arrive(Roue.lire(roue:GetAttribute("Horaire")))
	sim.heure = depart + 1
end
s.camera = function(sim, O, n)
	local p = sim.clientDe.Ana.parCle["perso:Ana"].Head.Position + VUES[n][1]
	local a, h = math.rad(VUES[n][2]), math.rad(VUES[n][3])
	return O.viser(p, p + V(math.cos(a) * math.cos(h), math.sin(h), math.sin(a) * math.cos(h)) * 10), 70
end
return s

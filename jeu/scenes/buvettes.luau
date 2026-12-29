-- Les buvettes en cinq plans, sur un téléphone : Ana achète du pop-corn, prépare une crêpe en trois gestes, reçoit la version maison,
-- trinque avec Ben, puis offre sa crêpe à Clo, qui croque dedans.
local rbx = require("@lune/roblox")
local Buvettes = require("../src/commun/Buvettes")
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local POPCORN, CREPES = 2, 3
local GESTE = 22 -- images par geste : on appuie à la 11e
-- La première image de chaque plan
local PREPARE, MAISON, TRINQUE, OFFRE = 46, 46 + 3 * GESTE, 46 + 3 * GESTE + 27, 46 + 3 * GESTE + 27 + 30
local buvette: any, debut: number

local function placer(sim: any, O: any, nom: string, x: number, z: number, tour: number)
	O.corps(sim.clientDe[nom], nom).CFrame = buvette.Comptoir.CFrame * CFrame.new(x, 1.2, z) * CFrame.Angles(0, tour, 0)
end
local function aller(sim: any, O: any, numero: number)
	buvette = O.carte(sim.serveur).Decor["Buvette" .. numero]
end
local function touche(sim: any, O: any, nom: string, texte: string)
	sim.toucher(nom, O.bouton(sim.clientDe[nom], texte))
end

-- À quel moment le repère passe au milieu de la zone verte, au deuxième passage : on a le temps de le voir venir.
local function bonMoment(n: number): number
	local bas, largeur = Buvettes.zone(debut, n)
	return debut + Buvettes.ENTREE + (n - 1) * Buvettes.GESTE + (2 - bas - largeur / 2) * Buvettes.ALLER
end

local PLANS: { [number]: (any, any) -> () } = {
	[8] = function(sim, O)
		touche(sim, O, "Ana", "Acheter")
	end,
	[PREPARE] = function(sim, O)
		placer(sim, O, "Ben", 4, -4, math.pi)
		sim.avancer(0.5)
		touche(sim, O, "Ana", "Offrir") -- le pop-corn de Ben, pour trinquer plus tard
		sim.avancer(0.5)
		touche(sim, O, "Ben", "Accepter")
		aller(sim, O, CREPES)
		placer(sim, O, "Ana", -0.4, -5, 0)
		sim.avancer(6)
		sim.appuyer("Ana", buvette.Comptoir.Commander)
		touche(sim, O, "Ana", "Préparer")
		sim.avancer(0.2)
		debut = O.donner(sim, "Ana", "BuvetteDebut")
	end,
	[MAISON] = function(sim)
		sim.avancer(debut + Buvettes.DUREE + 0.4 - sim.heure)
	end,
	[TRINQUE] = function(sim, O)
		placer(sim, O, "Ana", -1.7, -6, -math.pi / 2)
		placer(sim, O, "Ben", 1.7, -6, math.pi / 2)
		placer(sim, O, "Clo", -6, -6, -math.pi / 2)
		sim.avancer(4)
	end,
	[TRINQUE + 3] = function(sim, O)
		touche(sim, O, "Ana", "Trinquer")
	end,
	[OFFRE] = function(sim, O)
		placer(sim, O, "Ana", -1.7, -6, math.pi / 2)
		placer(sim, O, "Ben", 2.4, -4.6, math.pi / 4)
		sim.avancer(1)
		touche(sim, O, "Ana", "Offrir")
	end,
	[OFFRE + 15] = function(sim, O)
		touche(sim, O, "Clo", "Accepter")
	end,
	[OFFRE + 26] = function(sim, O)
		touche(sim, O, "Clo", "Manger")
	end,
}
for n = 1, 3 do
	local premiere = PREPARE + (n - 1) * GESTE
	local avant = PLANS[premiere]
	PLANS[premiere] = function(sim, O)
		if avant then
			avant(sim, O)
		end
		sim.avancer(bonMoment(n) - 10 / 15 - sim.heure)
	end
	PLANS[premiere + 10] = function(sim, O)
		touche(sim, O, "Ana", Buvettes.PLATS[CREPES].geste)
	end
end

return {
	images = OFFRE + 38,
	ips = 15,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		aller(sim, O, POPCORN)
		for i, nom in { "Ana", "Ben", "Clo" } do
			sim.arriver(nom)
			placer(sim, O, nom, i * 12 - 13.6, -4, math.pi)
		end
		sim.avancer(1)
		sim.appuyer("Ana", buvette.Comptoir.Commander)
		sim.avancer(0.5)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		if PLANS[n] then
			PLANS[n](sim, O)
		end
	end,
	camera = function(_, O, n)
		local cadre = buvette.Comptoir.CFrame
		local function vue(d_ou: any, vers: any): any
			return O.viser((cadre * CFrame.new(d_ou)).Position, (cadre * CFrame.new(vers)).Position)
		end
		if n < PREPARE then
			return vue(V(4.2, 3.7, -6.5), V(-1.2, 3.5, -2)), 48
		elseif n < MAISON then
			return buvette.Place1.Vue.CFrame, 55 -- la caméra du jeu
		elseif n < TRINQUE then
			return vue(V(-1.4, 3, -14), V(-0.7, 4.6, -4)), 45
		elseif n < OFFRE then
			return vue(V(0, 2.8, -15.5), V(0, 3, -6)), 42
		end
		return vue(V(-3.4, 2.8, -15.5), V(-3.4, 4, -6)), 42
	end,
}

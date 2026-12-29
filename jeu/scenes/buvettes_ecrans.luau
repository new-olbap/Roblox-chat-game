-- Tout ce qu'un joueur voit aux buvettes, une photo par écran : commander, confirmer, cuisiner, tenir, choisir un ami, répondre, trinquer.
local rbx = require("@lune/roblox")
local Buvettes = require("../src/commun/Buvettes")
local CFrame = rbx.CFrame
local GAUFRES = 4 -- le bouton au texte le plus long

local function comptoir(sim: any, O: any): any
	return O.carte(sim.serveur).Decor["Buvette" .. GAUFRES].Comptoir
end
local function placer(sim: any, O: any, nom: string, x: number, z: number, vers: number)
	O.corps(sim.clientDe[nom], nom).CFrame = comptoir(sim, O).CFrame * CFrame.new(x, 1.2, z) * CFrame.Angles(0, vers, 0)
end
-- Appuie au bon moment (ou au mauvais) pour le geste n.
local function geste(sim: any, O: any, n: number, reussir: boolean)
	local debut = O.donner(sim, "Ana", "BuvetteDebut")
	local bas, largeur = Buvettes.zone(debut, n)
	repeat
		sim.avancer(1 / 60)
		local t = sim.heure - debut
		assert(t < Buvettes.ENTREE + Buvettes.GESTE * n, "le geste est passé : la scène doit viser plus tôt")
		local ecart = math.abs(Buvettes.repere(t) - bas - largeur / 2) - largeur / 2
	until Buvettes.geste(t) == n and (if reussir then ecart < -0.05 else ecart > 0.08)
	sim.toucher("Ana", O.bouton(sim.clientDe.Ana, Buvettes.PLATS[GAUFRES].geste))
	sim.avancer(0.3)
end

local ETAPES: { (any, any) -> () } = {
	function(sim, O) -- 1. commander
		sim.appuyer("Ana", comptoir(sim, O).Commander)
	end,
	function(sim, O) -- 2. cuisiner, le repère va vers la zone verte
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Préparer")) -- la photo est prise une seconde plus tard
	end,
	function(sim, O) -- 3. un geste réussi : le gaufrier s'ouvre
		geste(sim, O, 1, true)
	end,
	function(sim, O) -- 4. un geste raté
		geste(sim, O, 2, false)
	end,
	function(sim, O) -- 5. la version maison en main
		geste(sim, O, 3, true)
		sim.avancer(5)
		placer(sim, O, "Ana", 0, -7, math.pi)
		sim.avancer(1)
	end,
	function(sim, O) -- 6. déjà une gourmandise en main : il faut confirmer
		sim.appuyer("Ana", comptoir(sim, O).Commander)
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Acheter"))
	end,
	function(sim, O) -- 7. l'offrir, à qui ?
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Fermer"))
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Offrir"))
	end,
	function(sim, O) -- 8. trinquer avec Dan, qui a la sienne
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Fermer"))
		sim.appuyer("Dan", comptoir(sim, O).Commander)
		sim.toucher("Dan", O.bouton(sim.clientDe.Dan, "Acheter"))
		sim.avancer(3)
		placer(sim, O, "Dan", 3.5, -7, math.pi)
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Trinquer"))
		sim.avancer(0.75)
	end,
	function(sim, O) -- 9. Ana a tout mangé, Dan lui offre la sienne
		for _ = 1, 3 do
			sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Manger"))
			sim.avancer(1.2)
		end
		sim.clientDe.Dan.jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer("BuvetteOffrir", sim.clientDe.Dan.parCle["joueur:Ana"])
		sim.avancer(1)
	end,
}

return {
	images = #ETAPES,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		for i, nom in { "Ana", "Ben", "Clo", "Dan" } do
			sim.arriver(nom)
			placer(sim, O, nom, i * 4 - 8, -5, math.pi)
		end
		placer(sim, O, "Ana", 0, -5, math.pi)
		sim.avancer(1)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		ETAPES[n](sim, O)
	end,
}

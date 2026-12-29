-- 10 secondes à bord, sur le téléphone d'Ana, avec Ben en face : une nouvelle question, l'arrivée en haut, l'arrêt et le feu d'artifice.
local rbx = require("@lune/roblox")
local Roue = require("../src/commun/Roue")
local V = rbx.Vector3.new
local AVANT = 4.5 -- secondes avant l'arrêt en haut, à la première image

local function monter(sim, O, nom)
	O.corps(sim.clientDe[nom], nom).CFrame = O.carte(sim.serveur).Attractions.GrandeRoue.Quai.CFrame + V(0, 4, 0)
	sim.avancer(0.2)
	sim.appuyer(nom, O.invite(sim, "GrandeRoue"))
	sim.avancer(0.2)
	sim.toucher(nom, O.bouton(sim.clientDe[nom], "Rencontrer quelqu'un"))
	sim.avancer(0.5)
end

return {
	images = 200,
	ips = 20,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		sim.arriver("Ana")
		sim.arriver("Ben")
		monter(sim, O, "Ana")
		monter(sim, O, "Ben")
		sim.avancer(4) -- les messages d'accueil s'en vont
		local roue = O.carte(sim.serveur).Attractions.GrandeRoue
		O.siegeDe(sim.serveur, "Ana").Parent:SetAttribute("Question", 1)
		sim.heure = Roue.arrive(Roue.lire(roue:GetAttribute("Horaire"))) - AVANT
		return "Ana"
	end,
	chaque = function(sim, O, n)
		if n == 40 then
			sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Autre question"))
		end
	end,
	-- On s'approche de la cabine qui monte, puis on entre : Ben et Ana face à face, et le feu d'artifice au-dessus de la fête.
	camera = function(sim, O, n)
		local function tete(nom)
			return sim.clientDe.Ana.parCle["perso:" .. nom].Head.Position
		end
		local milieu = tete("Ana"):Lerp(tete("Ben"), 0.5)
		local t = math.min(n / 20 / 5.5, 1)
		return O.viser(milieu + V(-3, 1.2, -13):Lerp(V(0, 0.2, -4.4), t * t * (3 - 2 * t)), milieu + V(0, 0.2, 0)), 70
	end,
}

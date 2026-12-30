-- Tout ce qu'un joueur voit au feu de camp, une photo par écran : ses deux boutons, voter, griller, offrir, recevoir.
local Feu = require("../src/commun/Feu")

local function touche(sim: any, O: any, nom: string, texte: string)
	sim.toucher(nom, assert(O.bouton(sim.clientDe[nom], texte), texte))
end

-- La photo est prise une seconde après chaque étape.
local ETAPES: { (any, any) -> () } = {
	function() end, -- 1. assise
	function(sim, O) -- 2. elle a voté
		touche(sim, O, "Ana", "Autre question")
	end,
	function(sim, O) -- 3. la guimauve est encore blanche
		touche(sim, O, "Ana", "Griller")
	end,
	function(sim) -- 4. dorée : c'est le moment
		sim.avancer(4.2)
	end,
	function(sim, O) -- 5. retirée : la manger, l'offrir, ou trinquer
		touche(sim, O, "Ana", "Retirer")
	end,
	function(sim, O) -- 6. elle a mangé la sienne, et Ben lui en offre une
		touche(sim, O, "Ben", "Griller")
		for _ = 1, 3 do
			touche(sim, O, "Ana", "Manger")
			sim.avancer(1.2)
		end
		sim.avancer(3)
		touche(sim, O, "Ben", "Retirer")
		sim.avancer(4) -- le temps que les messages s'en aillent
		sim.clientDe.Ben.jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer("BuvetteOffrir", sim.clientDe.Ben.parCle["joueur:Ana"])
	end,
}

return {
	images = #ETAPES,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		for nom, place in { Ana = 8, Ben = 7, Clo = 2, Dan = 3, Eli = 4 } do
			sim.arriver(nom)
			sim.appuyer(nom, O.carte(sim.serveur).Coins.Feu["Coussin" .. place].Siege.Asseoir)
		end
		sim.avancer(6)
		local longue = 1 -- la question la plus longue : si elle se lit bien, les autres aussi
		for i, question in Feu.QUESTIONS do
			longue = if utf8.len(question) :: number > utf8.len(Feu.QUESTIONS[longue]) :: number then i else longue
		end
		O.carte(sim.serveur).Coins.Feu:SetAttribute("FeuQuestion", longue)
		sim.avancer(0.2)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		ETAPES[n](sim, O)
	end,
}

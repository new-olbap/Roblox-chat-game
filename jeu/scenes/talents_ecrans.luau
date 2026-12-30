-- Six photos sur un téléphone : choisir son numéro, danser, chanter, noter avec les étoiles, lire sa moyenne, et la scène vide vue du sentier.
local V = require("@lune/roblox").Vector3.new

return {
	images = 6,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		sim.arriver("Ana")
		O.corps(sim.clientDe.Ana, "Ana").CFrame = O.viser(V(82, 3, 90), V(112, 3, 90))
		for i, nom in { "Ben", "Clo", "Dan", "Eli" } do
			sim.arriver(nom, { fantome = true })
			O.corps(sim.serveur, nom).CFrame = O.viser(V(98, 3, 80 + i * 4), V(112, 3, 90))
		end
		-- Les danses que Roblox range dans chaque corps : le simulateur ne les a pas.
		sim.serveur.jouer(function(env)
			local animate = env.Instance.new("LocalScript")
			animate.Name = "Animate"
			for _, nom in { "dance", "dance2", "dance3" } do
				local dossier = env.Instance.new("StringValue")
				dossier.Name = nom
				env.Instance.new("Animation").Parent = dossier
				dossier.Parent = animate
			end
			animate.Parent = sim.serveur.parCle["perso:Ana"]
		end)
		sim.avancer(0.2)
		sim.appuyer("Ana", O.carte(sim.serveur).Talents.Bornes:GetChildren()[1].Prendre)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local ana, scene = sim.clientDe.Ana, O.carte(sim.serveur).Talents
		local function finir(qui: string, notes: { number })
			O.envoyer(sim, qui, "Quitter")
			sim.avancer(0.5)
			for i, nom in { "Ben", "Clo", "Dan", "Eli" } do
				O.envoyer(sim, nom, "TalentsNote", scene:GetAttribute("Note"), notes[i])
			end
		end
		if n == 2 then
			sim.toucher("Ana", O.bouton(ana, "Danse"))
			sim.avancer(1)
			sim.toucher("Ana", O.bouton(ana, "Monter"))
			sim.avancer(3)
			sim.toucher("Ana", O.bouton(ana, "Danse 2"))
		elseif n == 3 then
			finir("Ana", {})
			sim.avancer(22)
			sim.appuyer("Ana", scene.Bornes:GetChildren()[1].Prendre)
			sim.toucher("Ana", O.bouton(ana, "Chant"))
			sim.avancer(1)
			sim.toucher("Ana", O.bouton(ana, "Monter"))
			sim.avancer(3)
			sim.toucher("Ana", O.bouton(ana, "Musique"))
		elseif n == 4 then
			finir("Ana", {})
			sim.avancer(22)
			O.envoyer(sim, "Ben", "TalentsFile", 5)
			sim.avancer(1)
			O.envoyer(sim, "Ben", "TalentsReponse", true)
			sim.avancer(15)
			finir("Ben", {})
			sim.toucher("Ana", ana.joueur.PlayerGui.Fete:FindFirstChild("Etoile4", true))
			sim.avancer(2)
		elseif n == 5 then
			sim.avancer(22)
			sim.appuyer("Ana", scene.Bornes:GetChildren()[1].Prendre)
			sim.toucher("Ana", O.bouton(ana, "Blague"))
			sim.avancer(1)
			sim.toucher("Ana", O.bouton(ana, "Monter"))
			sim.avancer(25)
			finir("Ana", { 4, 5, 4, 4 })
			sim.avancer(10.4)
		elseif n == 6 then
			sim.avancer(12)
			for _, nom in { "Ben", "Clo", "Dan", "Eli" } do
				sim.partir(nom)
			end
			O.corps(ana, "Ana").CFrame = O.viser(V(73, 3, 84), V(112, 3, 90))
			sim.avancer(3)
		end
	end,
	-- Celle du jeu, derrière Ana ; et pour la dernière, du bout du sentier.
	camera = function(sim, O, n)
		if n == 6 then
			return O.viser(V(69, 7.5, 80), V(110, 9, 90)), 50
		end
		local corps = O.corps(sim.clientDe.Ana, "Ana").CFrame
		local tete = corps.Position + V(0, 1.5, 0)
		return O.viser(tete - corps.LookVector * 12 + V(0, 3.2, 0), tete), 70
	end,
}

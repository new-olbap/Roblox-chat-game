-- Douze secondes à la scène de talents, sur le téléphone de Ben, dans le public : la fin de la blague d'Ana dans la lumière, les
-- réactions, le rideau, puis les étoiles et la moyenne.
local V = require("@lune/roblox").Vector3.new
local PUBLIC = { "Clo", "Dan", "Eli", "Fay", "Gus", "Hugo", "Ines", "Jade", "Kim", "Lou", "Max", "Nina" }

return {
	images = 240,
	ips = 20,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		local scene = O.carte(sim.serveur).Talents
		sim.arriver("Ana", { micro = true })
		sim.arriver("Ben")
		O.corps(sim.clientDe.Ben, "Ben").CFrame = O.viser(V(73, 3, 90), V(112, 3, 90))
		O.corps(sim.clientDe.Ana, "Ana").CFrame = O.viser(V(100, 3, 100), V(112, 3, 90))
		local sieges = {}
		for _, objet in scene:GetDescendants() do
			if objet:IsA("Seat") then
				table.insert(sieges, objet)
			end
		end
		for i, nom in PUBLIC do -- deux places prises sur trois
			sim.arriver(nom, { fantome = true })
			sieges[1 + (i - 1) * 3 // 2]:Sit(sim.serveur.parCle["humanoid:" .. nom])
		end
		sim.avancer(20) -- pour que les pièces de la minute ne tombent pas pendant le film
		sim.clientDe.Ana.jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer("TalentsFile", 1)
		sim.avancer(0.6)
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Monter"))
		sim.avancer(1)
		O.envoyer(sim, "Clo", "TalentsFile", 5)
		O.envoyer(sim, "Jade", "TalentsFile", 3)
		sim.avancer(53.7) -- il lui reste 5 secondes
		return "Ben"
	end,
	chaque = function(sim, O, n)
		local scene = O.carte(sim.serveur).Talents
		-- Sa voix : des phrases, avec de petits silences.
		sim.parler("Ana", if n < 100 and n % 60 < 44 then 0.025 + 0.035 * math.abs(math.sin(n * 0.35)) else 0)
		if n > 12 and n < 100 and n % 5 == 0 then
			O.envoyer(sim, PUBLIC[n // 5 % #PUBLIC + 1], "TalentsReaction", if n > 60 then n // 5 % 2 + 1 else 2)
		end
		if n == 70 then -- la chute de la blague
			sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Confettis"))
			for i, nom in PUBLIC do
				O.envoyer(sim, nom, "TalentsReaction", if i % 2 == 0 then 3 else 1)
			end
		end
		if n == 130 or n == 150 then -- Ben met 4 étoiles, puis change d'avis
			sim.toucher("Ben", sim.clientDe.Ben.joueur.PlayerGui.Fete:FindFirstChild(if n == 130 then "Etoile4" else "Etoile5", true))
			for i, nom in PUBLIC do
				O.envoyer(sim, nom, "TalentsNote", scene:GetAttribute("Note"), if i % 3 == 0 then 4 else 5)
			end
		elseif n == 170 then
			sim.heure += scene:GetAttribute("Note") - sim.heure - 0.4 -- on saute l'attente
		end
	end,
	-- La caméra derrière Ben, dans l'allée entre les bancs.
	camera = function(_, O, n)
		return O.viser(V(73.5, 8, 89) + V(4, -0.4, 0.4) * (n / 240), V(108, 9.4, 90)), 56
	end,
}

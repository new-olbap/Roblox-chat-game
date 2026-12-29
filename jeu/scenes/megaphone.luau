-- Dix secondes au mégaphone, sur le téléphone de Ben, dans le public : Ana raconte une blague, les anneaux suivent sa voix, la place réagit.
local V = require("@lune/roblox").Vector3.new
local PUBLIC = { "Clo", "Dan", "Eli", "Fay", "Gus", "Hugo", "Ines", "Jade" }

return {
	images = 200,
	ips = 20,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		sim.arriver("Ana", { micro = true })
		sim.arriver("Ben")
		O.corps(sim.clientDe.Ben, "Ben").CFrame = O.viser(V(5.4, 3, 13), V(0, 3, 0))
		for i, nom in PUBLIC do
			sim.arriver(nom, { fantome = true })
			-- De chaque côté de l'allée : personne ne cache Ana.
			local a = math.rad(if i <= 4 then -10 - i * 17 else 22 + (i - 4) * 16)
			local r = if i % 2 == 0 then 11.5 else 14.5
			O.corps(sim.serveur, nom).CFrame = O.viser(V(r * math.sin(a), 3, r * math.cos(a)), V(0, 3, 0))
		end
		sim.avancer(0.2)
		sim.clientDe.Ana.jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer("MegaphoneFile", 1)
		sim.avancer(0.6)
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Monter"))
		local reseau = sim.serveur.jeu:GetService("ReplicatedStorage").Reseau.Action
		for i, nom in { "Clo", "Dan", "Eli" } do
			sim.serveur.tirer(reseau, "OnServerEvent", sim.serveur.parCle["joueur:" .. nom], "MegaphoneFile", i)
		end
		sim.avancer(5)
		return "Ben"
	end,
	chaque = function(sim, O, n)
		-- Sa voix : des phrases, avec de petits silences.
		sim.parler("Ana", if n % 60 < 44 then 0.025 + 0.035 * math.abs(math.sin(n * 0.35)) else 0)
		local reseau = sim.serveur.jeu:GetService("ReplicatedStorage").Reseau.Action
		if n > 40 and n % 5 == 0 then
			local i = n // 5
			local reaction = if n > 130 then i % 3 + 1 elseif n > 90 then 2 + i % 2 else 2
			sim.serveur.tirer(reseau, "OnServerEvent", sim.serveur.parCle["joueur:" .. PUBLIC[i % #PUBLIC + 1]], "MegaphoneReaction", reaction)
		end
		if n == 110 or n == 150 then -- la chute de la blague : Ben lance des confettis, et toute la place avec lui
			sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Confettis"))
			for _, nom in PUBLIC do
				sim.serveur.tirer(reseau, "OnServerEvent", sim.serveur.parCle["joueur:" .. nom], "MegaphoneReaction", 3)
			end
		end
	end,
	-- La caméra de Roblox derrière Ben, dans l'allée entre deux bancs, un peu levée pour voir le porte-voix.
	camera = function(_, O, n)
		return O.viser(V(4.4, 6.2, 22.5) + V(-0.8, 0, -0.6) * (n / 200), V(0.4, 9.8, 0)), 64
	end,
}

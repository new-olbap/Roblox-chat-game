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
		O.corps(sim.clientDe.Ben, "Ben").CFrame = O.viser(V(5, 3, 21), V(0, 3, 0))
		for i, nom in PUBLIC do
			sim.arriver(nom, { fantome = true })
			local a = math.rad(-84 + i * 19)
			local r = if i % 2 == 0 then 12.5 else 15.5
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
		if n == 110 then
			sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Confettis"))
		end
	end,
	-- Ben a levé un peu sa caméra pour voir le porte-voix.
	camera = function(_, O, n)
		return O.viser(V(9, 6, 31) + V(-0.6, 0, 0) * (n / 200), V(0, 9.6, 0)), 60
	end,
}

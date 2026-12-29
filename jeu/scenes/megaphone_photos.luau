-- Quatre photos sur un téléphone : choisir un thème, « C'est à toi ! », la vue de celui qui parle, et les options du public.
local V = require("@lune/roblox").Vector3.new

return {
	images = 4,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		sim.arriver("Ana")
		O.corps(sim.clientDe.Ana, "Ana").CFrame = O.viser(V(7.5, 3, 11), V(0, 3, 0))
		for i, nom in { "Ben", "Clo", "Dan", "Eli", "Fay", "Gus" } do
			sim.arriver(nom, { fantome = true })
			local a = math.rad(-70 + i * 20)
			O.corps(sim.serveur, nom).CFrame = O.viser(V(14 * math.sin(a), 3, 14 * math.cos(a)), V(0, 3, 0))
		end
		sim.avancer(0.2)
		sim.appuyer("Ana", O.carte(sim.serveur).Megaphone.Bornes:GetChildren()[1].Prendre)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local ana = sim.clientDe.Ana
		if n == 2 then
			sim.toucher("Ana", O.bouton(ana, "Blague"))
		elseif n == 3 then
			sim.toucher("Ana", O.bouton(ana, "Monter"))
		elseif n == 4 then
			sim.toucher("Ana", O.bouton(ana, "Quitter"))
			local reseau = sim.serveur.jeu:GetService("ReplicatedStorage").Reseau.Action
			local ben = sim.serveur.parCle["joueur:Ben"]
			sim.avancer(9) -- le message « Merci » s'en va
			sim.serveur.tirer(reseau, "OnServerEvent", ben, "MegaphoneFile", 2)
			sim.avancer(1)
			sim.serveur.tirer(reseau, "OnServerEvent", ben, "MegaphoneReponse", true)
			sim.avancer(1)
			sim.toucher("Ana", O.bouton(ana, "Options"))
		end
	end,
}

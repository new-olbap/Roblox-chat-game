-- La machine à pince sur un téléphone, en six photos : devant elle, viser, la prise, la boule bleue qui s'ouvre, la mythique ; puis vue du chemin.
local rbx = require("@lune/roblox")
local V = rbx.Vector3.new

return {
	images = 6,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		local cotes = O.carte(sim.serveur).Machine.Cotes
		for i, nom in { "Ana", "Ben", "Clo" } do
			O.garde(sim, i, { pieces = 350 + 600 * (i - 1), tickets = 620 })
			local client = sim.arriver(nom, { id = i })
			sim.avancer(0.5)
			O.corps(client, nom).CFrame = cotes["Cote" .. i].Sol.CFrame + V(0, 4, 0)
			sim.avancer(0.2)
			if i > 1 then
				sim.appuyer(nom, cotes["Cote" .. i].Sol.Tickets)
				sim.avancer(0.8)
			end
		end
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local ana, invite = sim.clientDe.Ana, O.carte(sim.serveur).Machine.Cotes.Cote1.Sol.Tickets
		local function jouer(tirage: string)
			sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Lots).tirer = function()
				return tirage
			end
			ana.tirer(sim.serveur.double(invite, ana), "PromptHidden")
			sim.appuyer("Ana", invite)
			sim.avancer(0.8)
		end
		if n == 1 then
			ana.tirer(sim.serveur.double(invite, ana), "PromptShown")
		elseif n == 2 then
			jouer("Aura/Lune")
			O.envoyer(sim, "Ana", "MachinePince", 0.8, -2.2)
			sim.avancer(1.5)
		elseif n == 3 then
			O.envoyer(sim, "Ana", "MachineAttraper", 0.8, -2.2)
			sim.avancer(1.9)
		elseif n == 4 then
			sim.avancer(3)
		elseif n == 5 then
			sim.avancer(4)
			jouer("Secret")
			O.envoyer(sim, "Ana", "MachinePasser")
			sim.avancer(1.5)
		end
	end,
	camera = function(sim, O, n)
		if n == 6 then
			return O.viser(V(60, 10, 46), V(88, 8, 30)), 38
		end
		local camera = sim.clientDe.Ana.camera
		return camera.CFrame, camera.FieldOfView
	end,
}

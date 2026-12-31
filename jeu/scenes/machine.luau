-- Un essai à la machine à pince, sur un téléphone : tenir le bouton de Roblox, placer la pince au doigt, attraper, puis la boule s'ouvre. Ben joue à côté.
local rbx = require("@lune/roblox")
local V, Enum = rbx.Vector3.new, rbx.Enum

return {
	images = 230,
	ips = 20,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		local cotes = O.carte(sim.serveur).Machine.Cotes
		for i, nom in { "Ana", "Ben", "Clo" } do
			O.garde(sim, i, { pieces = 350, tickets = 220 })
			local client = sim.arriver(nom, { id = i })
			sim.avancer(0.5)
			O.corps(client, nom).CFrame = cotes["Cote" .. i].Sol.CFrame + V(0, 4, 0)
			sim.avancer(0.2)
		end
		sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Lots).tirer = function()
			return "Aura/Lune"
		end
		local ana = sim.clientDe.Ana
		ana.tirer(sim.serveur.double(cotes.Cote1.Sol.Tickets, ana), "PromptShown")
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local ana, cotes = sim.clientDe.Ana, O.carte(sim.serveur).Machine.Cotes
		local manche, prise = ana.joueur.PlayerGui.Fete.Manche, ana.joueur.PlayerGui.Fete.Prise
		local function deplacer(x: number, y: number, etat: string)
			local milieu = manche.AbsolutePosition + manche.AbsoluteSize / 2
			sim.entree("Ana", { UserInputType = Enum.UserInputType.Touch, Position = V(milieu.X + x, milieu.Y + y, 0), etat = etat })
		end
		if n == 20 then
			ana.tirer(sim.serveur.double(cotes.Cote1.Sol.Tickets, ana), "PromptHidden")
			sim.appuyer("Ana", cotes.Cote1.Sol.Tickets)
		elseif n == 30 then
			sim.appuyer("Ben", cotes.Cote2.Sol.Tickets)
		elseif n == 44 then
			sim.toucher("Ana", manche, "Begin")
		elseif n > 44 and n <= 50 then
			deplacer((n - 44) * -7, 0, "Change")
		elseif n > 60 and n <= 68 then
			deplacer(-42 + (n - 60) * 7, (n - 60) * -4, "Change")
		elseif n == 80 then
			deplacer(0, 0, "End")
		elseif n == 88 then
			sim.toucher("Ana", prise)
		elseif n == 100 then
			O.envoyer(sim, "Ben", "MachineAttraper", 0.5, -2.4)
		end
	end,
}

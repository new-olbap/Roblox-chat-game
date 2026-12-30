-- Un essai à la machine à pince, sur un téléphone : choisir, confirmer, placer la pince au doigt, attraper, puis la boule s'ouvre. Ben et Clo jouent à côté.
local rbx = require("@lune/roblox")
local V, Enum = rbx.Vector3.new, rbx.Enum

local function rond(O: any, ana: any, cote: number): any -- le manche à gauche (0), le bouton rouge à droite (1)
	for _, objet in ana.joueur.PlayerGui.Fete:GetChildren() do
		if objet:IsA("TextButton") and O.visible(objet) and objet.Text == "" and objet.AnchorPoint.X == cote then
			return objet
		end
	end
	error("ce bouton rond n'est pas à l'écran")
end

return {
	images = 260,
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
			sim.appuyer(nom, cotes["Cote" .. i].Sol:FindFirstChildOfClass("ProximityPrompt"))
			sim.avancer(0.8)
		end
		sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Lots).tirer = function()
			return "Aura/Lune"
		end
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local ana = sim.clientDe.Ana
		local function deplacer(x: number, y: number, etat: string)
			local socle = rond(O, ana, 0)
			local milieu = socle.AbsolutePosition + socle.AbsoluteSize / 2
			sim.entree("Ana", { UserInputType = Enum.UserInputType.Touch, Position = V(milieu.X + x, milieu.Y + y, 0), etat = etat })
		end
		if n == 20 then
			local _, textes = O.fenetre(ana)
			sim.toucher("Ana", textes["200 tickets"].Parent)
		elseif n == 36 then
			sim.toucher("Ana", O.bouton(ana, "Confirmer"))
		elseif n == 40 then
			O.envoyer(sim, "Ben", "MachinePayer", "tickets")
		elseif n == 56 then
			sim.toucher("Ana", rond(O, ana, 0), "Begin")
		elseif n > 56 and n <= 62 then
			deplacer((n - 56) * -7, 0, "Change")
		elseif n > 72 and n <= 80 then
			deplacer(-42 + (n - 72) * 7, (n - 72) * -4, "Change")
		elseif n == 92 then
			deplacer(0, 0, "End")
		elseif n == 100 then
			sim.toucher("Ana", rond(O, ana, 1))
		elseif n == 110 then
			O.envoyer(sim, "Ben", "MachineAttraper", 0.5, -2.4)
		end
	end,
}

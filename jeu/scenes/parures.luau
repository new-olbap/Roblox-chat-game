-- Ce que montrent les lots, en cinq photos : les 6 traînées, les 5 auras, le Fly, puis l'Éclipse à deux moments.
local rbx = require("@lune/roblox")
local Config = require("../src/commun/Config") :: any
local Ambiance = require("../src/commun/Ambiance") :: any
local V, CFrame = rbx.Vector3.new, rbx.CFrame
local NOMS = { "Ana", "Ben", "Clo", "Dan", "Eva", "Fay" }

return {
	images = 5,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		while Ambiance.moment(sim.heure) > -300 do
			sim.heure += 60
		end
		for i, nom in NOMS do
			local trainee, aura = "Trainee/" .. Config.MODELES.Trainee[i].cle, Config.MODELES.Aura[i]
			local lots = { [trainee] = "jeu", Fly = if i == 1 then "jeu" else nil, Secret = if i == 1 then "jeu" else nil }
			if aura then
				lots["Aura/" .. aura.cle] = "jeu"
			end
			O.garde(sim, i, { lots = lots, porte = { Trainee = trainee }, pieces = 180, tickets = 65 })
			local client = sim.arriver(nom, { id = i })
			sim.avancer(0.3)
			O.corps(client, nom).CFrame = CFrame.new(-10 + i * 3.2, O.corps(client, nom).Position.Y, 62)
		end
		sim.avancer(1)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		if n == 1 then
			for i, nom in NOMS do
				sim.clientDe[nom].parCle["humanoid:" .. nom]:MoveTo(V(-10 + i * 3.2, 0, 40))
			end
			sim.avancer(1.25)
		elseif n == 2 then
			for i, nom in NOMS do
				local modele = Config.MODELES.Aura[i]
				O.envoyer(sim, nom, "Porter", "Trainee/" .. Config.MODELES.Trainee[i].cle)
				sim.avancer(0.3)
				if modele then
					O.envoyer(sim, nom, "Porter", "Aura/" .. modele.cle)
				end
				local corps = O.corps(sim.clientDe[nom], nom)
				local x = if i == 6 then 40 else -16.5 + i * 5.5
				corps.CFrame = CFrame.new(x, corps.Position.Y, 52) * CFrame.Angles(0, math.pi, 0)
			end
			sim.avancer(1.5)
		elseif n == 3 then
			local ana = sim.clientDe.Ana
			local corps = O.corps(ana, "Ana")
			corps.CFrame = CFrame.new(6, corps.Position.Y, 40)
			sim.toucher("Ana", ana.joueur.PlayerGui.Fete.Vol)
			sim.avancer(2.5, function()
				ana.tirer(ana.jeu:GetService("UserInputService"), "JumpRequest")
				local force = corps:FindFirstChildOfClass("LinearVelocity")
				if force then
					corps.CFrame += (force.VectorVelocity + V(0, 0, -8)) * sim.pas
				end
			end)
			sim.avancer(4)
		elseif n == 4 then
			O.envoyer(sim, "Ana", "Eclipse")
			sim.avancer(7.4)
		elseif n == 5 then
			sim.avancer(9.7)
		end
	end,
	camera = function(sim, O, n)
		if n == 1 then
			return O.viser(V(-14, 6.5, 53), V(3, 1.4, 45)), 62
		elseif n == 2 then
			return O.viser(V(0, 9, 68), V(0, 1.4, 52)), 48
		elseif n == 3 then
			local p = O.corps(sim.clientDe.Ana, "Ana").Position
			return O.viser(p + V(4, 3, 14), p + V(0, 1, 0)), 70
		end
		return O.viser(V(0, 7, 50), V(34, 68, -60)), 75
	end,
}

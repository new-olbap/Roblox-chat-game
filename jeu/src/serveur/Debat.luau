-- Débats : on vote en se plaçant sur une dalle, même sans micro. Le serveur compte et publie des attributs sur Carte.Debat ;
-- chaque appareil en fait un écran (client/Debat.luau). Ce sont :
-- · Phase (« Attente », « Choix », « Discussion », « Vote », « Resultat ») et Fin, l'heure du serveur où elle se termine ;
-- · Question (son numéro) et Seul (il n'y avait qu'une personne à la fin du choix, on attend quelqu'un) ;
-- · A et B, les votants en ce moment ; ConvaincusA et ConvaincusB, ceux qui viennent de l'autre camp depuis le premier vote.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Regles = require(ReplicatedStorage.Commun.Debat)
local Noyau = require(script.Parent.Noyau)
local debat = Workspace.Carte.Debat
local dalles = { A = debat.DalleA, B = debat.DalleB }

-- Il faut être vivant, debout, sans activité et pas absent. À moins de 16 studs au-dessus : un super saut compte encore, voler plus haut non.
local function campDe(player: Player): string?
	local corps = Noyau.racine(player)
	if corps and Noyau.libre(player) and not player:GetAttribute("Absent") then
		for camp, dalle in dalles do
			local p = dalle.CFrame:PointToObjectSpace(corps.Position)
			if math.abs(p.X) < dalle.Size.X / 2 and math.abs(p.Z) < dalle.Size.Z / 2 and p.Y < 16 then
				return camp
			end
		end
	end
	return nil
end

type Votes = { [Player]: string }
local avant: Votes = {} -- le premier vote

-- Rend le vote de chacun, et combien de personnes votent.
local function compter(): (Votes, number)
	local votes: Votes = {}
	local n = { A = 0, B = 0 }
	for _, player in Players:GetPlayers() do
		local camp = campDe(player)
		player:SetAttribute("DebatCamp", camp) -- pour lui dire que son vote est bien compté
		if camp then
			votes[player] = camp
			n[camp] += 1
		end
	end
	for camp, convaincus in Regles.convaincus(avant, votes) do
		debat:SetAttribute(camp, n[camp])
		debat:SetAttribute("Convaincus" .. camp, convaincus)
	end
	return votes, n.A + n.B
end

local function commencer(phase: string)
	debat:SetAttribute("Fin", Workspace:GetServerTimeNow() + Regles.DUREES[phase])
	debat:SetAttribute("Phase", phase) -- en dernier : l'appareil a déjà tout le reste
end

-- Joue une étape en comptant deux fois par seconde. Rend le vote au moment exact où elle se termine.
local function jouer(phase: string): (Votes, number)
	commencer(phase)
	while true do
		local votes, nombre = compter()
		local reste = debat:GetAttribute("Fin") - Workspace:GetServerTimeNow()
		if reste <= 0 then
			return votes, nombre
		end
		task.wait(math.min(reste, 0.5))
	end
end

task.spawn(function()
	local question = math.random(#Regles.QUESTIONS)
	while true do
		avant = {}
		debat:SetAttribute("Question", question)
		debat:SetAttribute("Seul", false)
		if select(2, compter()) == 0 then
			debat:SetAttribute("Phase", "Attente")
			repeat
				task.wait(0.5)
			until select(2, compter()) > 0
		end
		local votes, nombre = jouer("Choix")
		while nombre == 1 do -- tout seul, on ne débat pas : on lui laisse le temps d'appeler quelqu'un
			debat:SetAttribute("Seul", true)
			votes, nombre = jouer("Choix")
		end
		if nombre == 0 then
			continue -- personne n'y a répondu : la même question attend les prochains
		end
		avant = votes
		jouer("Discussion")
		if select(2, jouer("Vote")) > 0 then
			commencer("Resultat") -- on ne compte plus : le score final reste affiché
			task.wait(Regles.DUREES.Resultat)
		end
		question = question % #Regles.QUESTIONS + 1
	end
end)

return nil

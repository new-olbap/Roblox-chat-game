-- Absent (AFK), et la vitesse et le saut gagnés en jouant.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Config = require("../src/commun/Config") :: any
local CFrame, V, Enum = rbx.CFrame, rbx.Vector3.new, rbx.Enum
local DELAI = Config.ABSENT.delai + Config.ABSENT.signe -- après son dernier signe : l'appareil n'en envoie qu'un toutes les 20 secondes

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
local ANA = { id = 11 }
local function absent(sim: any, nom: string): boolean
	return O.donner(sim, nom, "Absent") == true
end
-- Ce que gagne chacun pendant la prochaine minute.
local function minute(sim: any, noms: { string }): { [string]: number }
	local avant, gains = {}, {}
	for _, nom in noms do
		avant[nom] = O.donner(sim, nom, "Pieces")
	end
	sim.avancer(60)
	for _, nom in noms do
		gains[nom] = O.donner(sim, nom, "Pieces") - avant[nom]
	end
	return gains
end
local function bouger(sim: any, nom: string)
	sim.entree(nom, { KeyCode = Enum.KeyCode.W })
end

essai("absent après 5 minutes : 4 pièces, pas de bonus pour lui ni pour son voisin, puis le total au retour", function()
	local sim = O.nouveau()
	sim.pas = 0.5
	O.garde(sim, 11)
	O.garde(sim, 12)
	local ana, ben = sim.arriver("Ana", ANA), sim.arriver("Ben", { id = 12 })
	O.corps(ana, "Ana").CFrame, O.corps(ben, "Ben").CFrame = CFrame.new(-10, 3, 0), CFrame.new(-10, 3, 8)
	local function patienter(secondes: number) -- Ben joue, Ana a posé son téléphone
		local prochain = sim.heure
		sim.avancer(secondes, function()
			if sim.heure >= prochain then
				prochain += 25
				bouger(sim, "Ben")
			end
		end)
	end
	patienter(DELAI - 10)
	assert(not absent(sim, "Ana"), "pas avant 5 minutes")
	patienter(20)
	assert(absent(sim, "Ana") and not absent(sim, "Ben"), "Ana seulement")
	local actif = O.donner(sim, "Ana", "Actif")
	bouger(sim, "Ben")
	local gains = minute(sim, { "Ana", "Ben" })
	assert(gains.Ana == 4 and gains.Ben == 10, `Ana {gains.Ana}, Ben {gains.Ben}`)
	patienter(60)
	assert(O.donner(sim, "Ana", "Actif") == actif, "ce temps ne compte pas pour la vitesse")
	bouger(sim, "Ana")
	sim.avancer(0.5)
	assert(not absent(sim, "Ana") and O.dernierMessage(sim, "Ana") == "Pendant ton absence : +8 pièces", O.dernierMessage(sim, "Ana"))
	bouger(sim, "Ben")
	gains = minute(sim, { "Ana", "Ben" })
	assert(gains.Ana == 15 and gains.Ben == 15, "de retour : les gains redeviennent normaux")
	return nil
end)

essai("5 minutes pleines après le dernier geste, même s'il est trop près du précédent pour être envoyé", function()
	local sim = O.nouveau()
	sim.pas = 0.25
	sim.arriver("Ana", ANA)
	sim.avancer(40)
	bouger(sim, "Ana")
	sim.avancer(Config.ABSENT.signe - 1)
	bouger(sim, "Ana")
	sim.avancer(Config.ABSENT.delai - 1)
	assert(not absent(sim, "Ana"), "absente trop tôt")
	sim.avancer(Config.ABSENT.signe + 7)
	assert(absent(sim, "Ana"))
	return nil
end)

essai("signes de vie : parler, écrire, toucher et pousser le stick comptent ; un capteur ou un stick usé, non", function()
	local vus = {}
	for nom, geste in
		{
			voix = function(sim)
				sim.parler("Ana", 0.05)
			end,
			souffle = function(sim)
				sim.parler("Ana", 0.001)
			end,
			chat = function(sim)
				sim.serveur.tirer(sim.serveur.parCle["joueur:Ana"], "Chatted", "Coucou")
			end,
			doigt = function(sim)
				sim.materiel("Ana", "Touch")
				sim.entree("Ana", { UserInputType = Enum.UserInputType.Touch, Position = V(400, 100, 0) })
			end,
			stick = function(sim)
				sim.clientDe.Ana.tirer(sim.clientDe.Ana.jeu:GetService("UserInputService"), "InputChanged", { UserInputType = Enum.UserInputType.Gamepad1, Position = V(0, 0.9, 0) }, false)
			end,
			stickUse = function(sim)
				sim.clientDe.Ana.tirer(sim.clientDe.Ana.jeu:GetService("UserInputService"), "InputChanged", { UserInputType = Enum.UserInputType.Gamepad1, Position = V(0, 0.08, 0) }, false)
			end,
			capteur = function(sim)
				sim.clientDe.Ana.tirer(sim.clientDe.Ana.jeu:GetService("UserInputService"), "InputChanged", { UserInputType = Enum.UserInputType.Accelerometer, Position = V(0, -9, 0) }, false)
			end,
		} :: { [string]: (any) -> () }
	do
		local sim = O.nouveau()
		sim.pas = 0.5
		sim.arriver("Ana", { id = 11, micro = true })
		sim.avancer(DELAI + 10)
		assert(absent(sim, "Ana"))
		geste(sim)
		sim.avancer(1.5)
		vus[nom] = not absent(sim, "Ana")
	end
	assert(vus.voix and vus.chat and vus.doigt and vus.stick, "un vrai signe suffit")
	assert(not vus.souffle and not vus.stickUse and not vus.capteur, "le bruit ne compte pas")
	return nil
end)

essai("absent dans une attraction : la place est rendue, et un banc est gardé", function()
	local sim = O.nouveau()
	sim.pas = 0.25
	O.garde(sim, 11)
	O.garde(sim, 12)
	sim.arriver("Ana", ANA)
	sim.arriver("Ben", { id = 12 })
	O.monterRoue(sim, "Ana")
	assert(O.siegeDe(sim.serveur, "Ana"), "Ana est dans la roue")
	local banc = nil
	for _, objet in O.carte(sim.serveur):GetDescendants() do
		if objet:IsA("Seat") and not objet:GetAttribute("Place") then
			banc = objet
			break
		end
	end
	banc:Sit(sim.serveur.parCle["humanoid:Ben"])
	sim.avancer(1)
	assert(O.siegeDe(sim.serveur, "Ben") == banc)
	sim.avancer(DELAI + 10)
	assert(absent(sim, "Ana") and absent(sim, "Ben"))
	assert(not O.siegeDe(sim.serveur, "Ana"), "sa place dans la roue est libre")
	assert(O.siegeDe(sim.serveur, "Ben") == banc, "sur un banc, on ne gêne personne")
	return nil
end)

essai("absent au feu de camp ou sur une dalle du débat : il ne compte plus dans les votes", function()
	local sim = O.nouveau()
	sim.pas = 0.25
	for i, nom in { "Ana", "Ben", "Clo" } do
		O.garde(sim, 10 + i)
		sim.arriver(nom, { id = 10 + i })
	end
	local carte = O.carte(sim.serveur)
	local feu, dalle = carte.Coins.Feu, carte.Debat.DalleA
	for i, nom in { "Ana", "Ben" } do
		feu["Coussin" .. i]:FindFirstChildOfClass("Seat"):Sit(sim.serveur.parCle["humanoid:" .. nom])
	end
	O.corps(sim.clientDe.Clo, "Clo").CFrame = CFrame.new(dalle.Position + V(0, 3, 0))
	sim.avancer(2)
	assert(feu:GetAttribute("FeuAssis") == 2 and O.donner(sim, "Clo", "DebatCamp") == "A", "tous comptés")
	local prochain = sim.heure
	sim.avancer(DELAI + 10, function() -- seule Ana donne signe de vie
		if sim.heure >= prochain then
			prochain += 25
			bouger(sim, "Ana")
		end
	end)
	assert(absent(sim, "Ben") and absent(sim, "Clo") and not absent(sim, "Ana"))
	assert(O.siegeDe(sim.serveur, "Ana") and not O.siegeDe(sim.serveur, "Ben") and feu:GetAttribute("FeuAssis") == 1, "la place de Ben au feu est libre")
	assert(O.donner(sim, "Clo", "DebatCamp") == nil, "Clo ne vote plus")
	return nil
end)

essai("vitesse et super saut : gratuits après 20 minutes de jeu, visites additionnées, et on peut les couper", function()
	local sim = O.nouveau()
	sim.pas = 0.5
	O.garde(sim, 11, { actif = 18 })
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	local function corps(): (number, number)
		local h = sim.serveur.parCle["humanoid:Ana"]
		return h.WalkSpeed, h.JumpPower
	end
	local vitesse, saut = corps()
	assert(vitesse == Config.VITESSE.normale and saut == Config.SAUT.normal, "pas encore")
	bouger(sim, "Ana")
	sim.avancer(60)
	assert(corps() == Config.VITESSE.normale and O.donner(sim, "Ana", "Actif") == 19)
	sim.partir("Ana")
	sim.arriver("Ana", ANA)
	bouger(sim, "Ana")
	sim.avancer(62)
	vitesse, saut = corps()
	assert(vitesse == Config.VITESSE.rapide and saut == Config.SAUT.haut, "débloqués, visites additionnées")
	O.envoyer(sim, "Ana", "Reglage", "SansVitesse", true)
	sim.avancer(0.2)
	vitesse, saut = corps()
	assert(vitesse == Config.VITESSE.normale and saut == Config.SAUT.haut, "coupée tout de suite, le saut reste")
	sim.partir("Ana")
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	vitesse, saut = corps()
	assert(vitesse == Config.VITESSE.normale and saut == Config.SAUT.haut, "le choix est gardé")
	return nil
end)

return essais

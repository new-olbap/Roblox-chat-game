-- L'argent du jeu : seulement en jouant, avec les nombres de Config.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Config = require("../src/commun/Config") :: any
local Tir = require("../src/commun/Tir") :: any
local tireur = (require("../scenes/tir") :: any).tireur
local CFrame, V, TOUR = rbx.CFrame, rbx.Vector3.new, 2 * math.pi

O.attendre("Sauvegarde ratée") -- les pannes de ce fichier sont voulues
local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
local ANA = { id = 11 }

essai("pièces de chaque minute, bienvenue, première partie de tir offerte, tickets et sauvegarde", function()
	local sim = O.nouveau()
	sim.pas = 1 / 20
	local ana, ben = sim.arriver("Ana", ANA), sim.arriver("Ben")
	sim.arriver("Clo")
	O.corps(ana, "Ana").CFrame, O.corps(ben, "Ben").CFrame = CFrame.new(-10, 3, 0), CFrame.new(-10, 3, 8)
	O.corps(sim.clientDe.Clo, "Clo").CFrame = CFrame.new(90, 3, 90)
	assert(O.donner(sim, "Ana", "Tickets") == 100 and O.dernierMessage(sim, "Ana"):match("100 tickets offerts"), "bienvenue")
	sim.avancer(61)
	assert(O.donner(sim, "Ana", "Pieces") == 55 and O.donner(sim, "Clo", "Pieces") == 50, "15 pièces à deux, 10 tout seul")

	local ligne = O.carte(sim.serveur).StandTir.Lignes.Ligne2
	local function invite(client: any): string
		return O.carte(client).StandTir.Lignes.Ligne2.Sol.Jouer.ActionText
	end
	O.corps(ana, "Ana").CFrame = ligne.Sol.CFrame + V(0, 3, 0)
	sim.avancer(0.1)
	assert(invite(ana):match("offerte"), "chacun lit son prix : " .. invite(ana))
	sim.appuyer("Ana", ligne.Sol:FindFirstChildOfClass("ProximityPrompt"))
	assert(O.donner(sim, "Ana", "Pieces") == 55, "la première partie est offerte")
	sim.avancer(0.1)
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Scriptable, "caméra du stand")
	assert(invite(ana):match("20 pièces") and invite(ben):match("offerte"), "la suivante est payante, et Ben a toujours la sienne")
	local tirer, levers = tireur(sim, "Ana", 0.6)
	local triche = ben.jeu:GetService("ReplicatedStorage").Reseau.Action
	sim.avancer(ligne:GetAttribute("Depart") + Tir.DUREE + Tir.GARDE + 1 - sim.heure, function()
		if #levers > 0 then -- Ben tire sur les cibles d'Ana : il n'y gagne rien, et ne lui enlève rien
			triche:FireServer("TirTirer", levers[#levers].cible, sim.heure, 0, 7)
		end
		tirer()
	end)
	local tickets = O.donner(sim, "Ana", "Tickets")
	assert(tickets >= 110 and tickets <= 120 and O.donner(sim, "Ben", "Tickets") == 100, "tickets selon l'adresse : " .. tickets)
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Custom, "caméra rendue")
	O.corps(ana, "Ana").CFrame = ligne.Sol.CFrame + V(0, 3, 0)
	sim.avancer(0.5)
	local avant = O.donner(sim, "Ana", "Pieces")
	sim.appuyer("Ana", ligne.Sol:FindFirstChildOfClass("ProximityPrompt"))
	assert(O.donner(sim, "Ana", "Pieces") == avant - Config.TIR.prix, "20 pièces la partie")

	sim.partir("Ana")
	assert(sim.magasin.Joueurs_v1.j_11.tickets == tickets, "tickets enregistrés")
	sim.arriver("Ana", ANA)
	assert(O.donner(sim, "Ana", "Tickets") == tickets, "la bienvenue ne revient pas")

	-- Panne de lecture : la vraie sauvegarde n'est jamais écrasée.
	sim.partir("Ana")
	sim.magasinEnPanne = true
	sim.arriver("Ana", ANA)
	sim.avancer(4)
	sim.magasinEnPanne = false
	sim.partir("Ana")
	assert(sim.magasin.Joueurs_v1.j_11.tickets == tickets, "sauvegarde intacte")
	sim.fermer()
	assert(sim.magasin.Joueurs_v1.j_2.pieces == O.donner(sim, "Ben", "Pieces"), "tout est gardé quand le serveur s'arrête")
	return nil
end)

essai("tir : 5 à 20 tickets selon le score, 3 de plus en duel", function()
	local T = Config.TIR
	assert(Tir.tickets(T, 0, false) == 5 and Tir.tickets(T, -10, true) == 8 and Tir.tickets(T, 1e6, false) == 20 and Tir.tickets(T, 1e6, true) == 23)
	local avant, moyens = 0, {}
	for score = 1, Tir.SCORE_PARFAIT do
		local n = Tir.tickets(T, score, false)
		assert(n >= avant and n >= T.minimum and n <= T.maximum, "un meilleur score ne rapporte jamais moins")
		avant = n
	end
	for _, score in { 200, 600, 1200 } do
		table.insert(moyens, Tir.tickets(T, score, false))
	end
	return "200, 600 et 1200 points : " .. table.concat(moyens, ", ") .. " tickets"
end)

essai("tickets avec limite par jour : jamais plus, même en revenant, et ça repart le lendemain", function()
	local sim = O.nouveau()
	O.garde(sim, 11)
	sim.arriver("Ana", ANA)
	local function gagner(tickets: number): number
		local noyau = sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Noyau)
		return noyau.gagnerDuJour(sim.serveur.parCle["joueur:Ana"], "Essai", tickets, 30)
	end
	assert(gagner(20) == 20 and gagner(20) == 10 and gagner(5) == 0 and O.donner(sim, "Ana", "Tickets") == 30, "30 au plus")
	sim.partir("Ana")
	sim.arriver("Ana", ANA)
	assert(gagner(5) == 0, "revenir n'efface pas la limite")
	sim.partir("Ana")
	local garde = sim.magasin.Joueurs_v1.j_11
	garde.jour.date -= 1
	sim.arriver("Ana", ANA)
	assert(gagner(5) == 5 and O.donner(sim, "Ana", "Tickets") == 35, "le lendemain, on regagne")
	sim.partir("Ana")
	sim.magasin.Joueurs_v1.j_11.jour = nil -- une sauvegarde d'avant cette limite
	sim.arriver("Ana", ANA)
	assert(gagner(5) == 5, "ancienne sauvegarde")
end)

return essais

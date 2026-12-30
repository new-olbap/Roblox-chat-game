local rbx = require("@lune/roblox")
local O = require("./outils")
local Tir = require("../src/commun/Tir") :: any
local tireur = (require("../scenes/tir") :: any).tireur
local CFrame, V, TOUR = rbx.CFrame, rbx.Vector3.new, 2 * math.pi

O.attendre("Sauvegarde ratée") -- les pannes de ce fichier sont voulues
local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

essai("pièces, stand de tir, tickets, lots et sauvegarde", function()
	local sim = O.nouveau()
	sim.pas = 1 / 20
	local ana, ben = sim.arriver("Ana", { id = 11 }), sim.arriver("Ben")
	sim.arriver("Clo")
	O.corps(ana, "Ana").CFrame, O.corps(ben, "Ben").CFrame = CFrame.new(-10, 3, 0), CFrame.new(-10, 3, 8)
	O.corps(sim.clientDe.Clo, "Clo").CFrame = CFrame.new(90, 3, 90)
	sim.avancer(61)
	assert(O.donner(sim, "Ana", "Pieces") == 55 and O.donner(sim, "Clo", "Pieces") == 50, "15 pièces à deux, 10 tout seul")

	local ligne = O.carte(sim.serveur).StandTir.Lignes.Ligne2
	O.corps(ana, "Ana").CFrame = ligne.Sol.CFrame + V(0, 3, 0)
	sim.avancer(0.1)
	sim.appuyer("Ana", ligne.Sol:FindFirstChildOfClass("ProximityPrompt"))
	assert(O.donner(sim, "Ana", "Pieces") == 35, "20 pièces la partie")
	sim.avancer(0.1)
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Scriptable, "caméra du stand")
	assert(O.donner(sim, "Ana", "Pieces") == 35, "payée une seule fois")
	local tirer, levers = tireur(sim, "Ana", 0.6)
	local triche = ben.jeu:GetService("ReplicatedStorage").Reseau.Action
	sim.avancer(ligne:GetAttribute("Depart") + Tir.DUREE + Tir.GARDE + 1 - sim.heure, function()
		if #levers > 0 then -- Ben tire sur les cibles d'Ana : il n'y gagne rien, et ne lui enlève rien
			triche:FireServer("TirTirer", levers[#levers].cible, sim.heure, 0, 7)
		end
		tirer()
	end)
	local tickets = O.donner(sim, "Ana", "Tickets")
	assert(tickets >= 12 and tickets <= 25 and O.donner(sim, "Ben", "Tickets") == 0, "tickets selon l'adresse : " .. tickets)
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Custom, "caméra rendue")

	local echange = ana.jeu:GetService("ReplicatedStorage").Reseau.Echange
	assert(echange:InvokeServer("Couronne"):match("Il te manque"), "pas de lot sans tickets")
	sim.partir("Ana")
	local garde = sim.magasin.Joueurs_v1["j_11"]
	assert(garde.tickets == tickets, "tickets enregistrés")
	garde.tickets = 65
	ana = sim.arriver("Ana", { id = 11 })
	echange = ana.jeu:GetService("ReplicatedStorage").Reseau.Echange
	assert(echange:InvokeServer("Couronne"):match("Gagné") and O.donner(sim, "Ana", "Tickets") == 5, "lot échangé")
	assert(sim.serveur.parCle["perso:Ana"]:FindFirstChild("Couronne"), "lot porté")

	-- Panne de lecture : la vraie sauvegarde n'est jamais écrasée.
	sim.partir("Ana")
	sim.magasinEnPanne = true
	sim.arriver("Ana", { id = 11 })
	sim.avancer(4)
	sim.magasinEnPanne = false
	sim.partir("Ana")
	assert(sim.magasin.Joueurs_v1["j_11"].lots.Couronne == true, "sauvegarde intacte")
	sim.fermer()
	assert(sim.magasin.Joueurs_v1["j_2"].pieces == O.donner(sim, "Ben", "Pieces"), "tout est gardé quand le serveur s'arrête")
	return nil
end)

essai("tickets avec limite par jour : jamais plus, même en revenant, et ça repart le lendemain", function()
	local sim = O.nouveau()
	sim.arriver("Ana", { id = 11 })
	local function gagner(tickets: number): number
		local noyau = sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Noyau)
		return noyau.gagnerDuJour(sim.serveur.parCle["joueur:Ana"], "Essai", tickets, 30)
	end
	assert(gagner(20) == 20 and gagner(20) == 10 and gagner(5) == 0 and O.donner(sim, "Ana", "Tickets") == 30, "30 au plus")
	sim.partir("Ana")
	sim.arriver("Ana", { id = 11 })
	assert(gagner(5) == 0, "revenir n'efface pas la limite")
	sim.partir("Ana")
	local garde = sim.magasin.Joueurs_v1["j_11"]
	garde.jour.date -= 1
	sim.arriver("Ana", { id = 11 })
	assert(gagner(5) == 5 and O.donner(sim, "Ana", "Tickets") == 35, "le lendemain, on regagne")
	sim.partir("Ana")
	sim.magasin.Joueurs_v1["j_11"].jour = nil -- une sauvegarde d'avant cette limite
	sim.arriver("Ana", { id = 11 })
	assert(gagner(5) == 5, "ancienne sauvegarde")
end)

return essais

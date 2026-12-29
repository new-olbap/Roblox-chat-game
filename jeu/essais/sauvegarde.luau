-- La sauvegarde ne perd rien et ne double rien : changement de serveur, pannes, achats répétés, double appui.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Enum = rbx.Enum

O.attendre("Sauvegarde ratée") -- les pannes de ce fichier sont voulues
local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
local ANA = { id = 11 }
local function pieces(sim: any): number
	return O.donner(sim, "Ana", "Pieces")
end
-- Le jeu publié n'a pas encore ses numéros de vente : on en donne un pour l'essai.
local function avecProduit(sim: any)
	sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Config).PRODUITS[1].id = 101
end

essai("deux serveurs : le second attend que le premier ait fini d'enregistrer", function()
	local A = O.nouveau()
	local B = O.nouveau({ magasin = A.magasin })
	local function ensemble(duree: number)
		for _ = 1, duree * 10 do
			A.avancer(0.1)
			B.avancer(0.1)
		end
	end
	A.pas, B.pas = 0.1, 0.1
	A.arriver("Ana", ANA)
	ensemble(61)
	assert(pieces(A) == 50, "40 au départ, 10 par minute")

	-- Elle arrive sur B alors que A la garde encore : B ne doit ni lui donner une vieille partie, ni écrire dessus.
	B.arriver("Ana", ANA)
	ensemble(3)
	assert(pieces(B) == nil, "B attend")
	A.partir("Ana")
	ensemble(20)
	assert(pieces(B) == 50, "B reprend la partie de A : " .. tostring(pieces(B)))
	B.partir("Ana")
	ensemble(1)
	assert(A.magasin.Joueurs_v1.j_11.pieces == 50)

	-- A coupé net, sans rendre la partie : elle redevient libre toute seule.
	A.arriver("Ana", ANA)
	ensemble(1)
	B.arriver("Ana", ANA)
	for _ = 1, 1700 do -- A ne répond plus : seul B avance
		B.avancer(0.1)
	end
	assert(pieces(B) ~= nil, "la partie d'un serveur mort revient")
	A.heure = B.heure
	A.serveur.parCle["joueur:Ana"]:SetAttribute("Pieces", 9999)
	A.avancer(120)
	B.partir("Ana")
	B.avancer(1)
	local garde = A.magasin.Joueurs_v1.j_11.pieces
	A.partir("Ana")
	A.avancer(12)
	assert(A.magasin.Joueurs_v1.j_11.pieces == garde, "le serveur qui a perdu la partie n'écrit plus jamais dessus")
	return nil
end)

essai("panne au moment de partir : la sauvegarde est retentée", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	sim.arriver("Ana", ANA)
	sim.avancer(61)
	sim.magasinEnPanne = true
	sim.partir("Ana")
	sim.avancer(2)
	sim.magasinEnPanne = false
	sim.avancer(5)
	assert(sim.magasin.Joueurs_v1.j_11.pieces == 50, "enregistrée après la panne")
	return nil
end)

essai("panne à l'arrivée : la vraie partie revient dès que Roblox répond, et elle est gardée", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	sim.magasin.Joueurs_v1 = { j_11 = { pieces = 500, tickets = 300 } }
	sim.magasinEnPanne = true
	sim.arriver("Ana", ANA)
	sim.avancer(12)
	assert(pieces(sim) == nil and O.dernierMessage(sim, "Ana"):match("met du temps à arriver"), "elle sait pourquoi elle attend")
	sim.magasinEnPanne = false
	sim.avancer(17)
	assert(pieces(sim) == 500 and O.donner(sim, "Ana", "Tickets") == 300, "sa partie est revenue")
	sim.avancer(60)
	sim.partir("Ana")
	sim.avancer(3)
	assert(sim.magasin.Joueurs_v1.j_11.pieces == 510, "et ce qu'elle a gagné depuis est gardé")
	return nil
end)

essai("Game Pass : redemandé tant que Roblox ne répond pas, retiré quand l'essai gratuit finit, et un achat inventé ne donne rien", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	local Config = sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Config)
	Config.PASS[1].id = 201 -- la vitesse
	assert(Config.PASS[1].cle == "Vitesse")
	local function vitesse(): number
		return sim.serveur.parCle["humanoid:Ana"].WalkSpeed
	end
	local function achat(id: number)
		sim.serveur.tirer(sim.serveur.jeu:GetService("MarketplaceService"), "PromptGamePassPurchaseFinished", sim.serveur.parCle["joueur:Ana"], id, true)
		sim.avancer(0.2)
	end
	sim.passEnPanne = true
	sim.arriver("Ana", { id = 11, pass = { 201 } })
	sim.avancer(2)
	assert(vitesse() == Config.VITESSE.normale, "Roblox ne répond pas : pas d'avantage")
	sim.passEnPanne = false
	sim.avancer(30)
	assert(vitesse() == Config.VITESSE.rapide, "redemandé tout seul")
	sim.passEnPanne = true
	sim.reapparaitre("Ana")
	sim.avancer(2)
	assert(vitesse() == Config.VITESSE.rapide, "une panne ne retire pas ce qui est déjà vérifié")

	sim.passEnPanne, sim.passDe[11] = false, {}
	sim.avancer(30) -- le temps que la demande en panne finisse
	sim.reapparaitre("Ana")
	sim.avancer(2)
	assert(vitesse() == Config.VITESSE.normale, "essai gratuit fini")
	achat(201)
	assert(vitesse() == Config.VITESSE.normale and not O.dernierMessage(sim, "Ana"):match("Merci"), "un achat inventé ne donne rien")
	sim.passDe[11] = { 201 }
	achat(201)
	assert(vitesse() == Config.VITESSE.rapide and O.dernierMessage(sim, "Ana"):match("Merci"), "un vrai achat marche tout de suite")
	return nil
end)

essai("achats en Robux : payés une seule fois, même avant le chargement ou après une panne", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	avecProduit(sim)
	sim.magasinLatence = 2
	sim.arriver("Ana", ANA)
	local tot = sim.acheter("Ana", 101)
	assert(pieces(sim) == nil, "la partie charge encore")
	sim.avancer(10)
	assert(tot.reponse == Enum.ProductPurchaseDecision.PurchaseGranted and pieces(sim) == 140, "acheté en entrant : " .. tostring(pieces(sim)))

	-- L'enregistrement échoue : Roblox redemande plus tard, sans donner les pièces deux fois.
	sim.magasinLatence, sim.magasinEnPanne = 0, true
	local rate = sim.acheter("Ana", 101)
	sim.avancer(1)
	assert(rate.reponse == Enum.ProductPurchaseDecision.NotProcessedYet and pieces(sim) == 240)
	sim.magasinEnPanne = false
	sim.relancerAchats("Ana")
	sim.avancer(1)
	assert(rate.reponse == Enum.ProductPurchaseDecision.PurchaseGranted and pieces(sim) == 240, "une seule fois : " .. pieces(sim))
	sim.partir("Ana")
	sim.avancer(1)
	assert(sim.magasin.Joueurs_v1.j_11.pieces == 240)
	return nil
end)

essai("comptoir des lots : un double appui n'achète qu'une fois", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	sim.magasin.Joueurs_v1 = { j_11 = { pieces = 0, tickets = 100 } }
	local ana = sim.arriver("Ana", ANA)
	sim.avancer(1)
	local echange = ana.jeu:GetService("ReplicatedStorage").Reseau.Echange
	assert(echange:InvokeServer("Sac"):match("Gagné") and echange:InvokeServer("Sac") == "")
	assert(O.donner(sim, "Ana", "Tickets") == 60 and pieces(sim) == 30, "40 tickets, une seule fois")
	sim.avancer(1)
	assert(echange:InvokeServer("Sac"):match("Gagné") and pieces(sim) == 60, "un vrai second achat marche")
	return nil
end)

return essais

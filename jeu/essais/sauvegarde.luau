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
local function a(sim: any, lot: string): boolean
	return O.donner(sim, "Ana", "Lot_" .. lot:gsub("/", "_")) == true
end
-- Le jeu publié n'a pas encore ses numéros de vente : on en donne pour l'essai. Rend les réglages lus par le serveur.
local function avecProduits(sim: any): any
	local config = sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Config)
	for i, cle in { "Titre", "Trainee", "Aura" } do
		assert(config.PRODUITS[i].cle == cle)
		config.PRODUITS[i].id = 100 + i
	end
	return config
end
-- Ana ferme la fenêtre de Roblox : « achete » si elle a payé. Le reçu, lui, arrive quand Roblox veut (sim.acheter).
local function fermer(sim: any, produit: number, achete: boolean)
	sim.serveur.tirer(sim.serveur.jeu:GetService("MarketplaceService"), "PromptProductPurchaseFinished", 11, produit, achete)
	sim.avancer(0.2)
end
-- Ana touche « Acheter ». Faux si la fenêtre de Roblox ne s'ouvre pas.
local function choisir(sim: any, lot: string): boolean
	local avant = #sim.demandes
	sim.avancer(1)
	O.envoyer(sim, "Ana", "Acheter", lot)
	sim.avancer(0.2)
	return #sim.demandes > avant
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

essai("panne de 40 secondes au moment de partir : la sauvegarde est retentée, et la partie n'attend pas au retour", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	sim.arriver("Ana", ANA)
	sim.avancer(61)
	sim.magasinEnPanne = true
	sim.partir("Ana")
	sim.avancer(40)
	sim.magasinEnPanne = false
	sim.avancer(7)
	assert(sim.magasin.Joueurs_v1.j_11.pieces == 50, "enregistrée après la panne")
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	assert(pieces(sim) == 50, "le verrou est rendu : elle retrouve sa partie tout de suite")
	return nil
end)

essai("panne à l'arrivée : la vraie partie revient dès que Roblox répond, et elle est gardée", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	O.garde(sim, 11, { pieces = 500, tickets = 300 })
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
	Config.PASS[2].id = 201
	assert(Config.PASS[2].cle == "VIP")
	local function achat(id: number)
		sim.serveur.tirer(sim.serveur.jeu:GetService("MarketplaceService"), "PromptGamePassPurchaseFinished", sim.serveur.parCle["joueur:Ana"], id, true)
		sim.avancer(0.2)
	end
	sim.passEnPanne = true
	sim.arriver("Ana", { id = 11, pass = { 201 } })
	sim.avancer(2)
	assert(not a(sim, "VIP"), "Roblox ne répond pas : pas d'avantage")
	sim.passEnPanne = false
	sim.avancer(30)
	assert(a(sim, "VIP") and a(sim, "Fly"), "redemandé tout seul ; le VIP contient le Fly")
	sim.passEnPanne = true
	sim.reapparaitre("Ana")
	sim.avancer(2)
	assert(a(sim, "VIP"), "une panne ne retire pas ce qui est déjà vérifié")

	sim.passEnPanne, sim.passDe[11] = false, {}
	sim.avancer(30) -- le temps que la demande en panne finisse
	sim.reapparaitre("Ana")
	sim.avancer(2)
	assert(not a(sim, "VIP") and not a(sim, "Fly"), "essai gratuit fini")
	achat(201)
	assert(not a(sim, "VIP") and not O.dernierMessage(sim, "Ana"):match("Merci"), "un achat inventé ne donne rien")
	sim.passDe[11] = { 201 }
	achat(201)
	assert(a(sim, "VIP") and O.dernierMessage(sim, "Ana"):match("Merci"), "un vrai achat marche tout de suite")
	return nil
end)

essai("achats en Robux : le modèle choisi, une seule fois, même après une panne, et jamais de pièces ni de tickets", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	avecProduits(sim)
	O.garde(sim, 11)
	sim.magasinLatence = 2
	sim.arriver("Ana", ANA)
	local tot = sim.acheter("Ana", 101)
	assert(pieces(sim) == nil, "la partie charge encore")
	sim.avancer(10)
	assert(tot.reponse == Enum.ProductPurchaseDecision.PurchaseGranted and a(sim, "Titre/PopCorn"), "acheté en entrant, sans choix : le premier qui manque")

	-- Le choix est gardé avant d'ouvrir la fenêtre de Roblox. L'enregistrement de l'achat échoue : Roblox redemande plus tard.
	sim.magasinLatence = 0
	O.envoyer(sim, "Ana", "Acheter", "Titre/Voix")
	sim.avancer(1)
	assert(sim.magasin.Joueurs_v1.j_11.choix.Titre == "Titre/Voix" and not a(sim, "Titre/Voix"), "choisi, pas encore payé")
	sim.magasinEnPanne = true
	local rate = sim.acheter("Ana", 101)
	sim.avancer(1)
	assert(rate.reponse == Enum.ProductPurchaseDecision.NotProcessedYet and a(sim, "Titre/Voix"))
	sim.magasinEnPanne = false
	sim.relancerAchats("Ana")
	sim.avancer(1)
	assert(rate.reponse == Enum.ProductPurchaseDecision.PurchaseGranted, "une panne ne perd pas l'achat")
	sim.partir("Ana")
	sim.avancer(1)
	local d = sim.magasin.Joueurs_v1.j_11
	local n = 0
	for _, origine in d.lots do
		n += 1
		assert(origine == "robux")
	end
	assert(n == 2 and d.pieces == 40 and d.tickets == 0, "deux achats, deux titres, et rien d'autre")
	return nil
end)

essai("deux achats à la suite : le second attend le reçu du premier, et chaque paiement donne le modèle choisi", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	avecProduits(sim)
	O.garde(sim, 11)
	sim.arriver("Ana", ANA)
	assert(choisir(sim, "Titre/Voix"))
	fermer(sim, 101, true)
	for _, autre in { "Titre/Cheval", "Aura/Lune" } do
		assert(not choisir(sim, autre) and O.dernierMessage(sim, "Ana") == "Ton achat arrive. Un instant !", O.dernierMessage(sim, "Ana"))
	end
	sim.acheter("Ana", 101)
	sim.avancer(0.2)
	assert(a(sim, "Titre/Voix") and not a(sim, "Titre/Cheval"), "elle reçoit celui qu'elle a payé")

	-- Le reçu arrive souvent avant que la fenêtre se ferme : là, rien à attendre. Et une fenêtre annulée ne bloque rien.
	assert(choisir(sim, "Titre/Cheval"), "Voix est là : elle peut continuer")
	sim.acheter("Ana", 101)
	fermer(sim, 101, true)
	assert(a(sim, "Titre/Cheval") and choisir(sim, "Titre/Gaufres"), "déjà reçu")
	fermer(sim, 101, false)
	assert(choisir(sim, "Titre/Cabine"), "annulé")
	fermer(sim, 101, true)
	sim.avancer(20)
	assert(choisir(sim, "Titre/Cabine"), "aucun reçu en 20 secondes : le paiement a échoué, elle peut recommencer")
	return nil
end)

essai("payé, mais plus rien à donner dans cette sorte : un modèle d'une autre sorte, et il le lit ; s'il a tout, il sait que son achat est gardé", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	local config = avecProduits(sim)
	local lots = {}
	for _, m in config.MODELES.Aura do
		lots["Aura/" .. m.cle] = "jeu"
	end
	O.garde(sim, 11, { lots = table.clone(lots) })
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	local recu = sim.acheter("Ana", 103)
	sim.avancer(1)
	assert(recu.reponse == Enum.ProductPurchaseDecision.PurchaseGranted and a(sim, "Trainee/Etoiles"), "une aura payée ne se perd pas")
	assert(O.dernierMessage(sim, "Ana") == "Merci ! Tu as déjà tout dans « Aura ». À la place : Traînée de pas « Petites étoiles ».", O.dernierMessage(sim, "Ana"))
	sim.partir("Ana")

	for _, sorte in { "Trainee", "Titre" } do
		for _, m in config.MODELES[sorte] do
			lots[`{sorte}/{m.cle}`] = "jeu"
		end
	end
	O.garde(sim, 11, { lots = lots })
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	recu = sim.acheter("Ana", 103)
	sim.avancer(1)
	assert(recu.reponse == Enum.ProductPurchaseDecision.NotProcessedYet and O.dernierMessage(sim, "Ana"):match("Ton achat est gardé"), O.dernierMessage(sim, "Ana"))
	sim.partir("Ana")
	sim.avancer(1)
	sim.magasin.Joueurs_v1.j_11.lots["Aura/Lune"] = nil -- comme si ce modèle venait d'être ajouté au jeu
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	assert(recu.reponse == Enum.ProductPurchaseDecision.PurchaseGranted and a(sim, "Aura/Lune"), "il l'a dès qu'il existe")
	return nil
end)

essai("acheté hors du jeu, et la partie met du temps à arriver : l'achat est donné dès qu'elle est là", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	avecProduits(sim)
	O.garde(sim, 11, { choix = { Aura = "Aura/Lune" } })
	sim.magasinEnPanne = true
	sim.arriver("Ana", ANA)
	local recu = sim.acheter("Ana", 103)
	sim.avancer(12)
	sim.magasinEnPanne = false
	sim.avancer(17)
	assert(a(sim, "Aura/Lune") and recu.reponse == Enum.ProductPurchaseDecision.PurchaseGranted, tostring(recu.reponse))
	return nil
end)

essai("boule gardée avec un Fly, et VIP acheté en Robux : Roblox confirme d'abord le VIP, puis la boule rend 100 tickets", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	avecProduits(sim).PASS[2].id = 201
	O.garde(sim, 11, { attente = "Fly" })
	sim.passEnPanne = true
	sim.arriver("Ana", { id = 11, pass = { 201 } })
	sim.avancer(5)
	assert(O.dernierMessage(sim, "Ana") == "", "Roblox ne répond pas : la boule attend")
	sim.passEnPanne = false
	sim.avancer(30)
	assert(a(sim, "VIP") and O.dernierMessage(sim, "Ana"):match("gardé une boule"), O.dernierMessage(sim, "Ana"))
	sim.partir("Ana")
	sim.avancer(1)
	local d = sim.magasin.Joueurs_v1.j_11
	assert(not d.attente and not d.lots.Fly and d.tickets == 100, `{d.tickets} tickets`)
	return nil
end)

essai("machine : un double appui ne paie qu'une fois, et partir avant d'ouvrir la boule ne perd pas le lot", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	O.garde(sim, 11, { tickets = 450 })
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	local function machine(): any
		return sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Lots)
	end
	local ana = sim.serveur.parCle["joueur:Ana"]
	assert(machine().essayer(ana, "tickets") and not machine().essayer(ana, "tickets") and O.donner(sim, "Ana", "Tickets") == 250, "payé une fois")
	local attend = sim.magasin.Joueurs_v1.j_11.attente
	assert(attend, "le lot est enregistré dès le paiement")
	sim.partir("Ana")
	sim.avancer(1)
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	assert(a(sim, attend) and O.dernierMessage(sim, "Ana"):match("gardé une boule"), "le lot attendait : " .. O.dernierMessage(sim, "Ana"))
	sim.partir("Ana")
	sim.avancer(1)
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	assert(not sim.magasin.Joueurs_v1.j_11.attente and O.donner(sim, "Ana", "Tickets") == 250, "donné une seule fois")
	return nil
end)

return essais

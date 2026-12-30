-- Les lots côté serveur : essais de la machine, doubles, achats en Robux, ce qu'on porte.
local O = require("./outils")
local Config = require("../src/commun/Config") :: any

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
-- Ana arrive avec cette sauvegarde. « tirage » : le lot que la machine donnera, quoi qu'il arrive.
local function partie(d: any, tirage: string?): (any, any, any)
	local sim = O.nouveau()
	sim.pas = 0.1
	O.garde(sim, 11, d)
	sim.arriver("Ana", { id = 11 })
	sim.avancer(0.5)
	if tirage then
		sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Lots).tirer = function()
			return tirage
		end
	end
	return sim, sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Lots), sim.serveur.parCle["joueur:Ana"]
end
local function soldes(sim: any): string
	return `{O.donner(sim, "Ana", "Tickets")} tickets, {O.donner(sim, "Ana", "Pieces")} pièces`
end

essai("un essai : 200 tickets ou 600 pièces, jamais sans assez, et le premier lot se met tout seul", function()
	local sim, Lots, ana = partie({ tickets = 200, pieces = 1199 }, "Titre/Voix")
	assert(Lots.essayer(ana, "tickets") and soldes(sim) == "0 tickets, 1199 pièces")
	assert(not Lots.essayer(ana, "pieces"), "une boule à la fois")
	local r = Lots.ouvrir(ana)
	assert(r.lot == "Titre/Voix" and not r.rendu and Lots.ouvrir(ana) == nil, "ouverte une seule fois")
	assert(O.donner(sim, "Ana", "Titre") == "Titre/Voix", "le premier titre se met tout seul")
	assert(not Lots.essayer(ana, "tickets") and O.dernierMessage(sim, "Ana") == "Il te manque 200 tickets.", O.dernierMessage(sim, "Ana"))
	assert(Lots.essayer(ana, "pieces") and soldes(sim) == "0 tickets, 599 pièces")
	r = Lots.ouvrir(ana)
	assert(r.rendu == 100 and soldes(sim) == "100 tickets, 599 pièces", "déjà gagné : 100 tickets, même payé en pièces")
	assert(not Lots.essayer(ana, "pieces") and O.dernierMessage(sim, "Ana") == "Il te manque 1 pièce.")
	for _, faux in { "robux", "lots", 5, {} } :: { any } do
		assert(not Lots.essayer(ana, faux), "seulement tickets ou pièces")
	end
	return nil
end)

essai("un double rend 100 tickets, gagné ou acheté en Robux, et un Fly aussi pour un VIP", function()
	for _, cas in { { "Titre/Voix", "Titre/Voix", "jeu" }, { "Titre/Voix", "Titre/Voix", "robux" }, { "VIP", "Fly", "robux" } } do
		local sim, Lots, ana = partie({ tickets = 200, lots = { [cas[1]] = cas[3] } }, cas[2])
		assert(O.donner(sim, "Ana", if cas[2] == "Fly" then "Lot_Fly" else "Lot_Titre_Voix") == true)
		Lots.essayer(ana, "tickets")
		local r = Lots.ouvrir(ana)
		assert(r.lot == cas[2] and r.rendu == 100 and O.donner(sim, "Ana", "Tickets") == 100, `{cas[1]}, {cas[3]} : {r.rendu}`)
		assert(Lots.phrase(r):match("déjà") and Lots.phrase(r):match("%+100 tickets"), Lots.phrase(r))
	end
	return nil
end)

essai("réglages faux, le total des chances ne fait pas 100 : l'essai ne commence pas, et rien n'est pris", function()
	local sim, Lots, ana = partie({ tickets = 200 })
	for _, s in sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Config).SORTES do
		s.chance = 0
	end
	assert(not pcall(Lots.essayer, ana, "tickets"), "une erreur dit quoi corriger")
	sim.partir("Ana")
	sim.avancer(1)
	local d = sim.magasin.Joueurs_v1.j_11
	assert(d.tickets == 200 and not d.attente, `{d.tickets} tickets`)
	return nil
end)

essai("porter : un seul de chaque sorte, rangé en appuyant encore, et jamais ce qu'on n'a pas", function()
	local sim = partie({ lots = { ["Aura/Lune"] = "jeu", ["Aura/Doree"] = "robux", Fly = "jeu" } })
	local function porter(lot: any): any
		O.envoyer(sim, "Ana", "Porter", lot)
		sim.avancer(0.3)
		return O.donner(sim, "Ana", "Aura")
	end
	assert(porter("Aura/Lune") == "Aura/Lune" and porter("Aura/Doree") == "Aura/Doree", "le nouveau remplace l'ancien")
	assert(porter("Aura/Fleurs") == "Aura/Doree" and porter("Fly") == "Aura/Doree" and porter({}) == "Aura/Doree", "refusés")
	assert(porter("Aura/Doree") == "", "rangé")
	sim.partir("Ana")
	sim.arriver("Ana", { id = 11 })
	sim.avancer(0.5)
	assert(O.donner(sim, "Ana", "Aura") == "", "le choix est gardé")
	return nil
end)

return essais

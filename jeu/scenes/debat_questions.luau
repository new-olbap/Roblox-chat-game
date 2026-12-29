-- Pas un aperçu, un contrôle : chaque question, chaque camp et chaque verdict, sur l'écran de débat et dans le bandeau.
--   lune run filmer.luau debat_questions ; node ecran.mjs debat_questions verifier
local rbx = require("@lune/roblox")
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local Regles = require("../src/commun/Debat")
local NB = #Regles.QUESTIONS

-- Ce que publierait le serveur : sans camp, puis dans chaque camp, puis le verdict pour chaque camp.
local ETAPES = {
	{ Phase = "Discussion" },
	{ Phase = "Discussion", camp = "A" },
	{ Phase = "Vote", camp = "B" },
	{ Phase = "Resultat", ConvaincusA = 12, ConvaincusB = 9 },
	{ Phase = "Resultat", ConvaincusA = 9, ConvaincusB = 12 },
}

return {
	images = #ETAPES * NB,
	ips = 5,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		local ana = sim.arriver("Ana")
		local ecran = O.carte(sim.serveur).Debat.Ecran.CFrame
		-- Devant les dalles, dos à l'écran de débat : c'est là que le bandeau se montre.
		O.corps(ana, "Ana").CFrame = O.viser((ecran * CFrame.new(0, -12.6, -21)).Position, (ecran * CFrame.new(0, -12.6, -60)).Position)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local etape = ETAPES[(n - 1) // NB + 1]
		local ana = sim.clientDe.Ana
		local debat = O.carte(ana).Debat -- la copie d'Ana : le serveur, lui, attend que quelqu'un vote
		for nom, valeur in { A = 16, B = 24, ConvaincusA = 9, ConvaincusB = 12, Fin = sim.heure + 60, Question = (n - 1) % NB + 1 } do
			debat:SetAttribute(nom, etape[nom] or valeur)
		end
		debat:SetAttribute("Phase", etape.Phase)
		ana.joueur:SetAttribute("DebatCamp", etape.camp)
	end,
}

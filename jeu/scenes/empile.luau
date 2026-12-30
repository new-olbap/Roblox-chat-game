-- Contrôle : tout ce qui peut s'afficher en même temps sur un petit téléphone. Pas une scène d'aperçu.
local rbx = require("@lune/roblox")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local function envoyer(sim, nom, ...)
	sim.clientDe[nom].jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer(...)
end
local function acheter(sim, O, nom, numero)
	local comptoir = O.carte(sim.serveur).Decor["Buvette" .. numero].Comptoir
	O.corps(sim.clientDe[nom], nom).CFrame = comptoir.CFrame * CFrame.new(0, 1.2, -4)
	sim.avancer(0.6)
	sim.appuyer(nom, comptoir.Commander)
	sim.toucher(nom, O.bouton(sim.clientDe[nom], "Acheter"))
	sim.avancer(1.6)
end
local function appui(sim, O, nom, texte)
	local b = O.bouton(sim.clientDe[nom], texte)
	if b then sim.toucher(nom, b) else print("pas de bouton", nom, texte) end
end
local function voir(O, client, quoi)
	local t = {}
	for texte, objet in O.menu(client) do
		if O.visible(objet) then table.insert(t, (texte:gsub("\n", " / "))) end
	end
	print(quoi, table.concat(t, " | "))
end

return {
	images = 7, ips = 1, largeur = 667, hauteur = 375,
	debut = function(sim, O)
		sim.pas = 1 / 20
		for _, nom in { "Ana", "Ben", "Clo", "Dan" } do sim.arriver(nom) end
		sim.avancer(1)
		acheter(sim, O, "Ana", 1)
		acheter(sim, O, "Ben", 2)
		-- Clo prend le mégaphone ; Dan et Ben sont là
		O.corps(sim.clientDe.Clo, "Clo").CFrame = O.viser(V(7.5, 3, 11), V(0, 3, 0))
		O.corps(sim.clientDe.Ana, "Ana").CFrame = O.viser(V(-20, 3, 10), V(0, 3, 0))
		O.corps(sim.clientDe.Ben, "Ben").CFrame = O.viser(V(-20, 3, 14), V(0, 3, 0))
		sim.avancer(0.3)
		sim.appuyer("Clo", O.carte(sim.serveur).Megaphone.Bornes:GetChildren()[1].Prendre)
		appui(sim, O, "Clo", "Blague")
		sim.avancer(0.6)
		appui(sim, O, "Clo", "Monter")
		sim.avancer(1)
		local debat = O.carte(sim.serveur).Debat
		O.corps(sim.clientDe.Dan, "Dan").CFrame = debat.Ecran.CFrame * CFrame.new(10, 3.4 - debat.Ecran.Position.Y, -11)
		sim.avancer(1)
		voir(O, sim.clientDe.Ana, "1 mégaphone + gourmandise + débat")
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local ana, ben = sim.clientDe.Ana, sim.clientDe.Ben
		if n == 2 then
			appui(sim, O, "Ben", "Offrir")
			sim.avancer(0.5)
			voir(O, ana, "2 on lui offre")
			voir(O, ben, "2 Ben")
		elseif n == 3 then
			appui(sim, O, "Ana", "Non merci")
			sim.avancer(0.5)
			appui(sim, O, "Ana", "Options")
			sim.avancer(0.3)
			voir(O, ana, "3 options du mégaphone")
		elseif n == 4 then
			appui(sim, O, "Ana", "Fermer")
			O.corps(ana, "Ana").CFrame = O.viser(V(4, 4, -65), V(0, 4, -88))
			sim.avancer(0.5)
			sim.appuyer("Ana", O.invite(sim, "GrandeRoue"))
			sim.avancer(0.3)
			appui(sim, O, "Ana", "Rencontrer quelqu'un")
			sim.avancer(3)
			voir(O, ana, "4 roue + gourmandise")
		elseif n == 5 then
			sim.sauter("Ana"); sim.avancer(1.5)
			O.corps(ana, "Ana").CFrame = O.viser(V(-63.5, 3, -31), V(-95.5, 3, -31))
			sim.avancer(0.5)
			sim.appuyer("Ana", O.invite(sim, "Carrousel"))
			sim.avancer(0.3)
			voir(O, ana, "5a carrousel, fenêtre")
			appui(sim, O, "Ana", "Un cheval au hasard")
			sim.avancer(12)
			voir(O, ana, "5b carrousel + gourmandise")
		elseif n == 6 then
			sim.sauter("Ana"); sim.avancer(1.5)
			local debat = O.carte(sim.serveur).Debat
			O.corps(ana, "Ana").CFrame = O.viser((debat.Ecran.CFrame * CFrame.new(0, 3.4 - debat.Ecran.Position.Y, -30)).Position, V(-20, 3, 0))
			sim.avancer(1)
			voir(O, ana, "6 débat, dos à l'écran + gourmandise")
		elseif n == 7 then
			sim.appuyer("Ana", O.carte(sim.serveur).Decor.Buvette1.Comptoir.Commander)
			O.corps(ana, "Ana").CFrame = O.carte(sim.serveur).Decor.Buvette1.Comptoir.CFrame * CFrame.new(0, 1.2, -4)
			sim.avancer(0.6)
			sim.appuyer("Ana", O.carte(sim.serveur).Decor.Buvette1.Comptoir.Commander)
			sim.avancer(0.3)
			voir(O, ana, "7 comptoir, déjà une gourmandise")
		end
	end,
}

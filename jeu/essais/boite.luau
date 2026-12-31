-- La boîte à outils de l'écran (client/Interface.luau) : un essai par défaut trouvé en la relisant.
local rbx = require("@lune/roblox")
local O = require("./outils")
local V2 = rbx.Vector2.new

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
local function interface(client: any): any
	return client.require(client.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Interface)
end
local function p(u: any): string
	return `({math.round(u.X.Offset * 10) / 10}, {math.round(u.Y.Offset * 10) / 10})`
end

-- 1. La discussion de Roblox : rien ne passe dessous
essai("tablette au doigt : le menu ne passe pas sur la discussion de Roblox", function()
	local sorties = {}
	for _, cas in { { "tablette", "Touch", V2(1024, 768) }, { "ordinateur", "KeyboardAndMouse", V2(1024, 768) } } do
		local sim = O.nouveau()
		local ana = sim.arriver("Ana", { materiel = cas[2], ecran = cas[3] })
		local TCS = ana.jeu:GetService("TextChatService")
		local fen, barre = TCS:FindFirstChildOfClass("ChatWindowConfiguration"), TCS:FindFirstChildOfClass("ChatInputBarConfiguration")
		barre.AbsolutePosition, barre.AbsoluteSize = V2(17, 213), V2(461, 40)
		fen.AbsolutePosition, fen.AbsoluteSize = V2(8, 4), V2(480, 258)
		sim.avancer(0.2)
		table.insert(sorties, `{cas[1]} : menu à y = {interface(ana).menu.Position.Y.Offset}, discussion de y = 4 à 262`)
		if cas[1] == "tablette" then
			sorties.y = interface(ana).menu.Position.Y.Offset
		end
	end
	assert(sorties.y >= 262, table.concat(sorties, " ; "))
	return table.concat(sorties, " ; ")
end)

essai("PC : la question et ses boutons ne passent pas sous la discussion de Roblox", function()
	local t, rate = {}, false
	for _, l in { 1280, 1366, 1536, 1920 } do
		local sim = O.nouveau()
		local ana = sim.arriver("Ana", { ecran = V2(l, l * 9 // 16) })
		local fen = ana.jeu:GetService("TextChatService"):FindFirstChildOfClass("ChatWindowConfiguration")
		fen.AbsolutePosition, fen.AbsoluteSize = V2(8, 4), V2(480, 258)
		local Interface = interface(ana)
		local etiquette
		ana.jouer(function()
			local rangee
			etiquette, rangee = Interface.question()
			etiquette.Text = "Quel animal ferait le pire chauffeur de bus ?"
			etiquette.Visible, rangee.Visible = true, true
		end)
		local bloc = etiquette.Parent.Parent
		bloc.AbsoluteSize = V2(888, 112) -- mesuré sur l'image de l'écran
		sim.avancer(0.2)
		local e = bloc.Parent:FindFirstChildOfClass("UIScale")
		local k = if e then e.Scale else 1
		local gauche = l / 2 + Interface.haut.Position.X.Offset - 888 * k / 2
		rate = rate or gauche < 488
		table.insert(t, `{l} : de {math.round(gauche)} à {math.round(gauche + 888 * k)}{if k < 1 then ` (taille {math.round(k * 100)} %)` else ""}`)
	end
	local texte = "la discussion finit à x = 488 ; la question : " .. table.concat(t, ", ")
	assert(not rate, texte)
	return texte
end)

essai("PC : une fenêtre ouverte ne passe pas sous la discussion de Roblox", function()
	local t, rate = {}, false
	for _, l in { 1280, 1366, 1536, 1920 } do
		local sim = O.nouveau()
		local ana = sim.arriver("Ana", { ecran = V2(l, l * 9 // 16) })
		local fen = ana.jeu:GetService("TextChatService"):FindFirstChildOfClass("ChatWindowConfiguration")
		fen.AbsolutePosition, fen.AbsoluteSize = V2(8, 4), V2(480, 258)
		sim.toucher("Ana", O.bouton(ana, "Réglages"))
		sim.avancer(0.3)
		local f = O.fenetre(ana)
		rate = rate or f.AbsolutePosition.X < 488
		table.insert(t, `{l} : de {math.round(f.AbsolutePosition.X)} à {math.round(f.AbsolutePosition.X + f.AbsoluteSize.X)}`)
	end
	local texte = "la discussion finit à x = 488 ; « Réglages » : " .. table.concat(t, ", ")
	assert(not rate, texte)
	return texte
end)

essai("la liste des joueurs de Roblox s'efface pendant une question, et revient après", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local function liste(): boolean
		return ana.jeu:GetService("StarterGui"):GetCoreGuiEnabled("PlayerList")
	end
	local etiquette, rangee
	ana.jouer(function()
		etiquette, rangee = interface(ana).question()
	end)
	assert(liste(), "au départ")
	etiquette.Visible, rangee.Visible = true, true
	sim.avancer(0.1)
	assert(not liste(), "elle couvrirait les boutons de la question")
	ana.joueur:SetAttribute("Activite", "Tir")
	etiquette.Visible, rangee.Visible = false, false
	sim.avancer(0.1)
	assert(not liste(), "et « Quitter », pendant une partie")
	ana.joueur:SetAttribute("Activite", nil)
	sim.avancer(0.1)
	assert(liste(), "à la fin")
	return nil
end)

-- 2. Un mouvement s'arrête quand un autre commence
essai("souris puis doigt pendant l'animation : le bouton survolé se range comme les autres", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local menu = ana.joueur.PlayerGui.Fete.Menu
	local boutique, reglages = O.bouton(ana, "Boutique"), O.bouton(ana, "Mon pseudo") -- même colonne
	sim.avancer(0.5)
	sim.survoler("Ana", boutique)
	sim.avancer(0.5)
	sim.materiel("Ana", "Touch") -- la souris s'en va, puis la commande change, dans la même image
	sim.avancer(2)
	local a, b = boutique, reglages
	local texte = `deux secondes après : dessin de « Boutique » {p(a.Dessin.Position)}, de « Mon pseudo » {p(b.Dessin.Position)} ; mot {p(a.Bande.Position)} et {p(b.Bande.Position)}, penché {a.Bande.Rotation} et {b.Bande.Rotation}`
	assert(math.abs(a.Dessin.Position.Y.Offset - b.Dessin.Position.Y.Offset) < 1 and math.abs(a.Bande.Position.Y.Offset - b.Bande.Position.Y.Offset) < 1, texte)
	return texte
end)

essai("un mot qui change au clic : sa bande reste à sa place", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local Interface, gui = interface(ana), ana.joueur.PlayerGui.Fete
	local a, b
	ana.jouer(function()
		a = Interface.autocollant(gui, "musique", "Musique : oui", function()
			a.Text = "Musique : non, plus rien du tout"
		end)
		b = Interface.autocollant(gui, "musique", "Musique : non, plus rien du tout", function() end)
	end)
	sim.avancer(0.5)
	sim.survoler("Ana", a)
	sim.avancer(0.5)
	sim.toucher("Ana", a)
	sim.avancer(0.5)
	sim.survoler("Ana", nil)
	local avant = p(a.Bande.Position)
	sim.avancer(0.01)
	local texte = `une demi-seconde après le clic : bande en {avant} (soulevée de 3), la même posée tout de suite avec ce mot : {p(b.Bande.Position)}`
	assert(math.abs(tonumber(avant:match("%(([%d%.%-]+)")) :: number - b.Bande.Position.X.Offset) < 1, texte)
	return texte
end)

-- 3. Les dessins manquent
essai("deuxième planche refusée (plus de mémoire) : un bouton appuyé ou éteint garde son dessin", function()
	O.attendre("Roblox refuse de les préparer")
	local sim = O.nouveau()
	sim.planchesPermises = 1
	local ana = sim.arriver("Ana")
	sim.avancer(1)
	local boutique = O.bouton(ana, "Boutique")
	local function voir(): string
		local dessin = boutique.Dessin.ImageLabel.ImageContent
		return `dessin {if tostring(dessin.Uri) == "" or dessin.Uri == nil then "VIDE" else dessin.Uri}, mot {if boutique.Bande.Visible then "visible" else "caché"}`
	end
	local t = { `au repos : {voir()}` }
	boutique.Interactable = false
	sim.avancer(0.3)
	table.insert(t, `éteint : {voir()}`)
	boutique.Interactable = true
	sim.avancer(0.3)
	sim.toucher("Ana", boutique, "Begin")
	sim.avancer(0.3)
	table.insert(t, `appuyé : {voir()}`)
	sim.toucher("Ana", boutique, "End")
	table.insert(t, `avertissements : {#sim.avertissements} « {tostring(sim.avertissements[1]):sub(1, 140)} »`)
	local texte = table.concat(t, " ; ")
	assert(not texte:find("VIDE"), texte)
	return texte
end)

-- 4. Taille d'écran qui change, fenêtre ouverte
essai("l'écran rétrécit pendant qu'une fenêtre est ouverte : « Quitter » ne reste pas dessous", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { ecran = V2(1920, 1080) })
	local Interface = interface(ana)
	local f
	ana.jouer(function()
		f = Interface.fenetre("Essai")
		Interface.bouton(Interface.coin, "Partir", false, function() end)
	end)
	Interface.coin.AbsoluteSize = V2(110, 48) -- « Quitter » : le simulateur ne calcule pas les listes
	sim.avancer(0.2)
	ana.jouer(f.ouvrir)
	local avant = Interface.coin.Visible
	ana.ecran = V2(844, 390)
	for _, objet in { Interface.gui, f.cadre } do
		objet.AbsoluteSize = objet.AbsoluteSize -- le simulateur ne prévient pas quand une taille calculée change
	end
	sim.avancer(0.3)
	local droite, coin = f.cadre.AbsolutePosition.X + f.cadre.AbsoluteSize.X, 844 - 122
	local texte = `ouvert en 1920 : coin visible = {avant} ; passé à 844 : coin visible = {Interface.coin.Visible}, bord de la fenêtre {droite}, coin à partir de {coin}`
	assert(not Interface.coin.Visible or droite < coin, texte)
	return texte
end)

-- 5. Une fenêtre par-dessus une question
essai("une fenêtre cache la question : le message reste au milieu de l'écran", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { materiel = "Touch", ecran = V2(667, 375) })
	local Interface = interface(ana)
	local etiquette, rangee, f
	ana.jouer(function()
		etiquette, rangee = Interface.question()
		etiquette.Text = "Encore un tour ?"
		etiquette.Visible, rangee.Visible = true, true
		f = Interface.fenetre("Essai")
	end)
	etiquette.Parent.Parent.AbsoluteSize = V2(444, 78) -- mesuré sur l'image de l'écran
	ana.jouer(f.ouvrir)
	sim.avancer(0.2)
	local h = Interface.haut.Position
	local texte = `question cachée, haut décalé de {h.X.Offset} pixels à droite (y = {h.Y.Offset})`
	assert(h.X.Offset == 0, texte)
	return texte
end)

-- 6. Manette posée, souris reprise
essai("de la manette à la souris : un seul bouton soulevé", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { materiel = "Gamepad" })
	local GuiService = ana.jeu:GetService("GuiService")
	local ouvrir = O.bouton(ana, "Réglages")
	sim.toucher("Ana", ouvrir)
	sim.avancer(0.3)
	local choisi = GuiService.SelectedObject
	sim.materiel("Ana", "KeyboardAndMouse")
	sim.avancer(0.3)
	local musique = O.bouton(ana, "Musique")
	sim.survoler("Ana", musique)
	sim.avancer(0.5)
	local n = {}
	for _, o in O.fenetre(ana):GetDescendants() do
		if o:IsA("TextButton") and o:FindFirstChild("Carton") and o.Carton.Position.Y.Offset < -1 then
			table.insert(n, o.Text)
		end
	end
	local texte = `choisi à la manette : {choisi and choisi.Text}, encore choisi : {GuiService.SelectedObject and GuiService.SelectedObject.Text} ; soulevés : {table.concat(n, ", ")}`
	assert(#n <= 1, texte)
	return texte
end)
essai("de la souris à la manette, fenêtre déjà ouverte : un bouton est choisi", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local GuiService = ana.jeu:GetService("GuiService")
	sim.toucher("Ana", O.bouton(ana, "Réglages"))
	sim.avancer(0.3)
	sim.materiel("Ana", "Gamepad")
	sim.avancer(0.5)
	assert(GuiService.SelectedObject ~= nil, "la manette ne peut que fermer (B) : rien n'est choisi, et la croix ne commande rien")
	return nil
end)

-- 7. Les images envoyées sur Roblox
essai("numéros d'images dans Style : les mots restent tant que les images ne sont pas chargées", function()
	O.attendre("Roblox refuse de les préparer")
	local sim = O.nouveau()
	sim.imagesInterdites = true -- rien de prêt au départ
	local ana = sim.arriver("Ana")
	sim.avancer(1)
	local boutique = O.bouton(ana, "Boutique")
	assert(boutique.Bande.Visible, "avant : tous les mots")
	sim.imagesPerdues = true -- Roblox répond « Failure » pour ces images : modération, mauvais numéro, réseau
	ana.jouer(function()
		ana.require(ana.jeu:GetService("ReplicatedStorage").Commun.Style).planches = { normal = 111, appuye = 222, desactive = 333 }
		ana.require(ana.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Planches).charger(function() end)
	end)
	sim.avancer(0.5)
	interface(ana).gui.AbsoluteSize = V2(1279, 662) -- fait tout replacer
	sim.avancer(0.5)
	local image = boutique.Dessin.ImageLabel
	local texte = `image {image.ImageContent.Uri}, mot visible : {boutique.Bande.Visible}`
	assert(boutique.Bande.Visible or not tostring(image.ImageContent.Uri):find("rbxassetid"), texte)
	return texte
end)

-- 8. Ce que montraient les images
essai("carte : pas d'ombre sur le papier blanc, une ombre sur le jaune ; survolée, elle se soulève sans son dessin", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local Interface, gui = interface(ana), ana.joueur.PlayerGui.Fete
	local carte
	ana.jouer(function()
		carte = Interface.carte(Interface.grille(gui, 4), "musique", "Musique", function() end)
	end)
	sim.avancer(0.5)
	local dessin = carte.Carton.Dessin
	assert(not dessin.Ombre.Visible, "carte blanche : le papier du dessin se fond dedans, son ombre ferait un trait gris")
	carte:SetAttribute("Choisi", true)
	assert(dessin.Ombre.Visible, "carte jaune")
	local avant = dessin.Position
	sim.survoler("Ana", carte)
	sim.avancer(0.5)
	assert(carte.Carton.Position.Y.Offset == -3, "la carte se soulève")
	assert(dessin.Position == avant and dessin:FindFirstChildOfClass("UIScale").Scale == 1, "son dessin reste dedans")
	carte.Interactable = false
	sim.avancer(0.5)
	assert(not dessin.Ombre.Visible, "éteinte : plus d'ombre")
	return nil
end)

essai("question : une phrase par ligne quand elles tiennent, sinon des lignes de même longueur", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local etiquette
	ana.jouer(function()
		etiquette = interface(ana).question()
	end)
	for texte, voulu in {
		["C'est à toi ! Tu as 15 secondes."] = "C'est à toi !\nTu as 15 secondes.",
		["Encore un tour ?"] = "Encore un tour ?",
		["Prêt ? Partez !"] = "Prêt ? Partez !",
		["Quel animal ferait le pire chauffeur de bus ?"] = "Quel animal ferait le\npire chauffeur de bus ?",
		["Oh ! Tu préfères parler aux chats, ou comprendre ce que disent les plantes ?"] = "Oh ! Tu préfères parler\naux chats, ou comprendre ce\nque disent les plantes ?",
	} do
		etiquette.Text = texte
		sim.avancer(0.05)
		assert(etiquette.Text == voulu, `« {etiquette.Text} » au lieu de « {voulu} »`)
	end
	return nil
end)

essai("toutes les fenêtres restent entières, bord et ombre compris, sur chaque écran", function()
	local vues = 0
	for _, taille in { V2(568, 320), V2(667, 375), V2(844, 390), V2(1024, 768), V2(1280, 720), V2(1920, 1080) } do
		local sim = O.nouveau()
		local ana = sim.arriver("Ana", { ecran = taille, materiel = if taille.Y < 700 then "Touch" else "KeyboardAndMouse" })
		sim.avancer(0.3)
		local gui = ana.joueur.PlayerGui.Fete
		for _, cadre in gui:GetChildren() do
			if cadre:FindFirstChildOfClass("ScrollingFrame") then
				local a, b = cadre.AbsolutePosition - gui.AbsolutePosition, gui.AbsoluteSize - cadre.AbsoluteSize
				b -= a
				vues += 1
				assert(math.min(a.X, a.Y, b.X, b.Y) >= 13.9, `{cadre.Bande.Mot.Text}, {taille} : reste {a} et {b}`)
			end
		end
	end
	return `{vues} fenêtres mesurées`
end)

essai("de l'air entre les autocollants d'une rangée et d'un pied : 22 pixels, 14 au téléphone", function()
	for cote, voulu in { [1080] = 22, [375] = 14 } do
		local sim = O.nouveau()
		local ana = sim.arriver("Ana", { ecran = V2(cote * 16 // 9, cote) })
		local Interface = interface(ana)
		ana.jouer(function()
			for _, cadre in { Interface.rangee(50), Interface.fenetre("Essai").pied } do
				assert(cadre:FindFirstChildOfClass("UIListLayout").Padding.Offset == voulu, `écran de {cote}`)
			end
		end)
	end
	return nil
end)

return essais

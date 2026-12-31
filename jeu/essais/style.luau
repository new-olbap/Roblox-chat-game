local fs, rbx = require("@lune/fs"), require("@lune/roblox")
local O = require("./outils")
local Style = require("../src/commun/Style") :: any
local cases = require("../src/planches/cases") :: any

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

-- Contraste entre deux couleurs, de 1 à 21 (formule des règles d'accessibilité du web).
local function contraste(a: string, b: string): number
	local function clarte(hex: string): number
		local c = rbx.Color3.fromHex(hex)
		local function lineaire(v: number): number
			return if v <= 0.04045 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
		end
		return 0.2126 * lineaire(c.R) + 0.7152 * lineaire(c.G) + 0.0722 * lineaire(c.B)
	end
	local x, y = clarte(a), clarte(b)
	return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
end

local function melange(a: string, b: string, part: number): string -- « a » posé sur « b », plus ou moins transparent
	return rbx.Color3.fromHex(b):Lerp(rbx.Color3.fromHex(a), part):ToHex()
end

essai("couleurs : tout ce qu'on lit se détache bien, dans les quatre états et sur les enseignes", function()
	local papier, encre, vif, pire = Style.papier, Style.encre, Style.vif, 21
	local function lire(quoi: string, dessus: string, dessous: string)
		local c = contraste(dessus, dessous)
		assert(c >= 7, `{quoi} : contraste {math.round(c * 100) / 100}, il faut 7`)
		pire = math.min(pire, c)
	end
	lire("bouton, carte choisie", encre, vif)
	lire("carte, question", encre, papier)
	lire("bouton appuyé", vif, encre)
	lire("bouton éteint, sur un fond noir", encre, melange(papier, "000000", 0.86))
	lire("texte d'une fenêtre", papier, melange(papier, encre, 0.1))
	for _, nom in { "rouge", "jaune", "canard", "grenat" } do
		local e = Style.enseigne(Style[nom])
		assert(e.bord == Style[nom] and e.contours[1].couleur == Style[nom], "la couleur de l'attraction")
		lire("enseigne", e.couleur, e.fond)
	end
	for _, p in { "Titre", "Texte" } do
		rbx.Font.new(Style["police" .. p], rbx.Enum.FontWeight[Style["graisse" .. p]])
	end
	return `plus faible contraste : {math.floor(pire * 10) / 10}`
end)

-- Interface.luau, vu par ce joueur
local function interface(client: any): any
	return client.require(client.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Interface)
end
-- Un autocollant et une carte tout neufs, avec leurs dessins
local function deuxBoutons(sim: any, client: any, action: () -> ()): (any, any)
	local colle, carte
	client.jouer(function()
		local Interface, gui = interface(client), client.joueur.PlayerGui.Fete
		colle = Interface.autocollant(gui, "autre", "Autre question", action)
		carte = Interface.carte(Interface.grille(gui, 4), "musique", "Musique", action)
	end)
	sim.avancer(0.5)
	return colle, carte
end
-- Ce qu'on voit d'un bouton : sa planche, son ombre, son échelle, la couleur de son mot
local function aspect(bouton: any): string
	local dessin, mot = bouton:FindFirstChild("Dessin", true), bouton:FindFirstChild("Mot", true)
	local couleur = if mot.TextColor3 == rbx.Color3.fromHex(Style.vif) then "vif" else "encre"
	return `{dessin.ImageLabel.ImageContent.Uri} {if dessin.Ombre.Visible then "ombre" else "à plat"} {math.round(dessin.UIScale.Scale * 100)} {couleur}`
end
local NORMAL, DESSUS = "opaque://1 ombre 100 encre", "opaque://1 ombre 109 encre"
local CARTE = "opaque://1 à plat 100 encre"
local APPUYE, ETEINT = "opaque://2 à plat 92 vif", "opaque://3 à plat 100 encre"

essai("boutons : dessus il se soulève, appuyé il se colle, éteint il pâlit ; puis tout revient", function()
	local sim = O.nouveau()
	local ana, clics = sim.arriver("Ana"), 0
	local colle, carte = deuxBoutons(sim, ana, function()
		clics += 1
	end)
	for nom, bouton in { autocollant = colle, carte = carte } do
		-- Sur une carte, le dessin n'a pas d'ombre et ne bouge pas : c'est elle qui se soulève (essais/boite.luau).
		local NORMAL, DESSUS = if bouton == carte then CARTE else NORMAL, if bouton == carte then CARTE else DESSUS
		local function voir(attendu: string, quand: string)
			sim.avancer(0.3)
			assert(aspect(bouton) == attendu, `{nom}, {quand} : {aspect(bouton)}, il faut {attendu}`)
		end
		voir(NORMAL, "au repos")
		sim.survoler("Ana", bouton)
		voir(DESSUS, "la souris dessus")
		sim.toucher("Ana", bouton, "Begin")
		voir(APPUYE, "appuyé")
		sim.toucher("Ana", bouton, "End")
		voir(DESSUS, "relâché, la souris encore dessus")
		sim.survoler("Ana", nil)
		voir(NORMAL, "la souris partie")
		bouton.Interactable = false
		voir(ETEINT, "éteint")
		bouton.Interactable = true
		voir(NORMAL, "rallumé")
	end
	assert(clics == 2, "un clic chacun")

	colle.Text = "Attends…"
	assert(colle.Bande.Mot.Text == "Attends…" and colle.TextTransparency == 1, "la bande recopie le mot du bouton")
	carte:SetAttribute("Detail", "49 Robux")
	carte:SetAttribute("Choisi", true)
	assert(carte.Carton.Ligne.Text == "49 Robux" and carte.Carton.BackgroundColor3 == rbx.Color3.fromHex(Style.vif), "petite ligne, et jaune une fois choisie")
	return nil
end)

essai("survol : à la souris et à la manette, jamais au doigt ; sans mouvement si les animations sont réduites", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local colle = deuxBoutons(sim, ana, function() end)
	local boutique = ana.joueur.PlayerGui.Fete.Menu:FindFirstChild("Boutique", true)
	assert(not boutique.Bande.Visible, "sur ordinateur, le menu ne montre que ses dessins")
	sim.survoler("Ana", boutique)
	assert(boutique.Bande.Visible and boutique.Bande.Mot.Text == "Boutique", "le mot vient avec la souris")
	sim.survoler("Ana", nil)
	assert(not boutique.Bande.Visible, "et repart avec elle")

	ana.joueur:SetAttribute("AnimReduites", true)
	sim.survoler("Ana", colle)
	sim.avancer(0.3)
	assert(aspect(colle) == NORMAL and colle.Dessin.Rotation == 0 and colle.Dessin.Ombre.Position.X.Offset > 5, "l'ombre s'éloigne, le dessin ne bouge pas")
	sim.survoler("Ana", nil)
	ana.joueur:SetAttribute("AnimReduites", false)

	sim.materiel("Ana", "Touch")
	assert(boutique.Bande.Visible, "au doigt, le mot est toujours là")
	sim.toucher("Ana", colle, "Begin")
	ana.survole = colle[1] -- un doigt laisse parfois « Hover » derrière lui
	sim.toucher("Ana", colle, "End")
	sim.avancer(0.3)
	assert(colle.GuiState.Name == "Hover" and aspect(colle) == NORMAL, "pas de survol au doigt")
	ana.survole = nil

	sim.materiel("Ana", "Gamepad")
	ana.jeu:GetService("GuiService").SelectedObject = colle
	sim.avancer(0.3)
	assert(aspect(colle) == DESSUS, "choisi à la manette")
	assert(ana.joueur.PlayerGui.SelectionImageObject:FindFirstChildOfClass("UIStroke").Color == rbx.Color3.fromHex(Style.vif), "avec un cadre bien visible")
	return nil
end)

essai("boîte : cartes sans dessin ou à dessiner soi-même, gros bouton, coin qui laisse la place, croix toujours entière", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { materiel = "Touch", ecran = rbx.Vector2.new(667, 375) })
	local Interface, gui = interface(ana), ana.joueur.PlayerGui.Fete
	local function rien() end
	local libre, nue, etoile, gros, etiquette, large, etroite
	ana.jouer(function(env)
		local grille = Interface.grille(gui, 4)
		libre, nue = Interface.carte(grille, "libre", "Bulles", rien), Interface.carte(grille, nil, "Gg", rien)
		etoile = Interface.carte(gui, "etoile", "", rien, { Size = env.UDim2.fromOffset(56, 56) })
		gros = Interface.autocollant(gui, "pince", "Attrape !", rien)
		Interface.autocollant(Interface.coin, "quitter", "Quitter", rien)
		etiquette = Interface.question()
		large, etroite = Interface.fenetre("Large"), Interface.fenetre("Étroite")
		large.cadre.Size, etroite.cadre.Size = env.UDim2.fromScale(1, 0.9), env.UDim2.fromScale(0.5, 0.9)
	end)
	assert(not libre.Carton.Dessin:FindFirstChildOfClass("ImageLabel") and libre.Carton.Mot.Position.Y.Offset > 50, "une place vide au-dessus du nom")
	assert(not nue.Carton:FindFirstChild("Dessin") and nue.Carton.Mot.Position.Y.Offset < 10, "le nom prend toute la carte")
	assert(math.abs(etoile.Carton.Dessin.Size.X.Offset - 42 * 88 / 64) < 1, "sans nom, le dessin remplit la carte sans en sortir")
	local avant = gros.Dessin.Size.X.Offset
	gros:SetAttribute("Taille", 1.8)
	assert(math.abs(gros.Dessin.Size.X.Offset - avant * 1.8) < 1 and gros.Bande.Mot.TextSize > 20, "tout grossit ensemble")

	-- La question va jusqu'au coin du petit écran : « Quitter » descend dessous, puis remonte.
	local coin, bloc = Interface.coin, etiquette.Parent.Parent
	coin.AbsoluteSize, bloc.AbsoluteSize = rbx.Vector2.new(88, 64), rbx.Vector2.new(430, 78)
	etiquette.Visible = true
	assert(coin.Position.Y.Offset > Interface.haut.Position.Y.Offset + 78, "dessous")
	etiquette.Visible = false
	assert(coin.Position.Y.Offset == 12, "remis")

	large.cadre.AbsoluteSize = rbx.Vector2.new(667, 285)
	ana.jouer(large.ouvrir)
	local croix = O.bouton(ana, "Fermer")
	assert(croix.AbsolutePosition.X + croix.AbsoluteSize.X <= 667, "la croix ne sort pas de l'écran")
	assert(not coin.Visible, "la fenêtre couvre le coin")
	ana.jouer(etroite.ouvrir)
	assert(coin.Visible, "celle-ci laisse « Quitter » à côté")
	return nil
end)

essai("dessins : trois planches complètes, chaque nom du code existe, et sans eux tous les mots restent", function()
	local sim = O.nouveau()
	sim.arriver("Ana")
	sim.avancer(1)
	assert(#sim.images == 3, "trois planches")
	local nombre = 0
	for nom, case in cases do
		nombre += 1
		for rang, pixels in sim.images do
			local x, y, pleins = case[1] % 9 * 112, case[1] // 9 * 112, 0
			for dy = 0, 111 do
				for dx = 0, 111, if dy == 0 or dy == 111 then 1 else 111 do
					assert(buffer.readu8(pixels, ((y + dy) * 1008 + x + dx) * 4 + 3) == 0, `{nom}, planche {rang} : le dessin déborde sur la case voisine`)
				end
				pleins += if buffer.readu8(pixels, ((y + dy) * 1008 + x + 56) * 4 + 3) > 0 then 1 else 0
			end
			assert(pleins > 10, `{nom}, planche {rang} : case vide`)
		end
	end
	local cites = 0
	for _, fichier in fs.readDir("src/client") do
		local code = fs.readFile("src/client/" .. fichier)
		for _, motif in { 'autocollant%([^"\n]-, "([%w]+)"', 'carte%([^"\n]-, "([%w]+)"', 'compteur%([^"\n]-, "([%w]+)"', 'icone = "([%w]+)"' } do
			for nom in code:gmatch(motif) do
				assert(cases[nom] or nom == "libre", `{fichier} : pas de dessin « {nom} »`)
				cites += 1
			end
		end
	end

	-- Un jeu publié sans le réglage de Roblox
	O.attendre("Roblox refuse de les préparer")
	sim = O.nouveau()
	sim.imagesInterdites = true
	local ben = sim.arriver("Ben")
	sim.avancer(1)
	assert(#sim.images == 0 and #sim.avertissements == 1, "un seul avertissement")
	for _, bouton in ben.joueur.PlayerGui.Fete:GetDescendants() do
		if bouton:IsA("TextButton") and bouton:FindFirstChild("Bande") then
			assert(bouton.Bande.Visible and bouton.Bande.ImageLabel.BackgroundTransparency == 0, bouton.Text .. " : le mot est resté caché")
		end
	end
	return `{nombre} dessins, {cites} cités par le code`
end)

essai("enseigne : ses lettres prennent leur contour et leur ombre, à leur taille", function()
	local ana = O.nouveau().arriver("Ana")
	local e = Style.enseigne(Style.canard)
	local lettres = ana.jouer(function(env)
		local lettres = env.Instance.new("TextLabel")
		lettres.TextScaled, lettres.Size = true, env.UDim2.fromOffset(900, 100)
		lettres.Parent = ana.joueur.PlayerGui.Fete
		interface(ana).lettrer(lettres, e)
		return lettres
	end)
	local contour, ombre = lettres:FindFirstChildOfClass("UIStroke"), lettres:FindFirstChildOfClass("UIShadow")
	assert(contour.Color == rbx.Color3.fromHex(Style.canard) and contour.LineJoinMode.Name ~= "Round")
	assert(ombre.Mode.Name == "Text" and ombre.BlurRadius.Offset == math.round(100 * e.ombres[1].flou), "l'ombre suit la taille des lettres")
	return nil
end)

essai("écran : trois couleurs, rien de rond, boutons d'au moins 48 pixels, textes d'au moins 15, 100 ombres au plus", function()
	local ana = O.nouveau().arriver("Ana")
	local gui = ana.joueur.PlayerGui.Fete
	assert(gui.DisplayOrder == 10)
	assert(gui.ZIndexBehavior.Name == "Sibling", "sinon chaque fenêtre cache son propre contenu")
	local function fenetreDe(objet: any): any
		while objet.Parent ~= gui do
			objet = objet.Parent
		end
		return objet
	end
	local boutons, ailleurs, ombres = 0, 0, {} -- une seule fenêtre à la fois : on compte la plus chargée, plus tout ce qui n'est pas une fenêtre
	for _, o in gui:GetDescendants() do
		if o:IsA("TextButton") then
			local minimum = o:FindFirstChildOfClass("UISizeConstraint").MinSize
			assert(minimum.X >= 48 and minimum.Y >= 48, o.Text .. " : trop petit pour un doigt")
			boutons += 1
		end
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and o.TextTransparency < 1 then
			local taille = if o.TextScaled then o:FindFirstChildOfClass("UITextSizeConstraint").MinTextSize else o.TextSize
			assert(taille >= if o.Name == "Mot" then 13 else 15, `texte trop petit : {o:GetFullName()} « {o.Text} »`)
		end
		if o:IsA("UIShadow") and o.Enabled then
			local fenetre = fenetreDe(o)
			if fenetre:FindFirstChildOfClass("ScrollingFrame") then
				ombres[fenetre] = (ombres[fenetre] or 0) + 1
			else
				ailleurs += 1
			end
		end
	end
	local pire = 0
	for _, n in ombres do
		pire = math.max(pire, n)
	end
	assert(pire + ailleurs <= 100, `{pire} ombres dans une fenêtre, et {ailleurs} ailleurs`)

	-- Les écrans déjà refaits. Quand une attraction passe à l'autocollant, ajoute le titre de sa fenêtre ici.
	local refaits = { gui.Menu, gui.Haut, gui.Manche }
	for _, titre in { "Réglages" } do
		for _, o in gui:GetDescendants() do
			if o.Name == "Mesure" and o.Text == titre and o.Parent.Parent == gui then
				table.insert(refaits, o.Parent)
			end
		end
	end
	assert(#refaits == 4)
	local bonnes = {}
	for _, nom in { "papier", "encre", "vif" } do
		bonnes[rbx.Color3.fromHex(Style[nom]):ToHex()] = true
	end
	for _, ecran in refaits do
		for _, o in ecran:GetDescendants() do
			local couleur = if o:IsA("UIStroke") or o:IsA("UIShadow") then o.Color
				elseif o:IsA("TextLabel") then o.TextColor3
				elseif o:IsA("ImageLabel") then o.ImageColor3
				elseif o:IsA("Frame") and o.BackgroundTransparency < 1 then o.BackgroundColor3
				else nil
			assert(not couleur or bonnes[couleur:ToHex()], `une quatrième couleur : {o:GetFullName()}`)
			assert(not o:IsA("UICorner") and not (o:IsA("UIStroke") and o.LineJoinMode.Name == "Round"), `un arrondi : {o:GetFullName()}`)
			assert(not o:IsA("UIShadow") or (o.BlurRadius.Offset == 0 and o.BlurRadius.Scale == 0), `un halo : {o:GetFullName()}`)
		end
	end
	return `{boutons} boutons, au plus {pire} ombres dans une fenêtre et {ailleurs} ailleurs`
end)

essai("manette : ouvrir une fenêtre choisit un bouton, B la ferme ; au doigt et à la souris, rien n'est choisi", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local GuiService = ana.jeu:GetService("GuiService")
	local function appuyerSurB()
		sim.entree("Ana", { KeyCode = rbx.Enum.KeyCode.ButtonB })
	end
	local ouvrir = ana.joueur.PlayerGui.Fete.Menu:FindFirstChild("Boutique", true)
	sim.toucher("Ana", ouvrir)
	local boutique = O.fenetre(ana)
	assert(boutique and GuiService.SelectedObject == nil, "à la souris")
	sim.materiel("Ana", "Gamepad")
	appuyerSurB()
	assert(not boutique.Visible, "B ferme")
	appuyerSurB() -- aucune fenêtre ouverte : rien à fermer

	sim.toucher("Ana", ouvrir)
	local choix = GuiService.SelectedObject
	assert(choix and choix:IsA("TextButton") and choix.Text ~= "Fermer" and choix:IsDescendantOf(boutique), "un vrai choix, pas « Fermer »")
	assert(boutique.SelectionGroup and boutique.SelectionBehaviorLeft.Name == "Stop", "la sélection reste dans la fenêtre")
	appuyerSurB()
	assert(not boutique.Visible and GuiService.SelectedObject == nil)

	-- Une fenêtre sans croix a sa propre sortie : B la prend.
	local Interface = interface(ana)
	assert(Interface.manette())
	local sorties, choisis = 0, {}
	local question = ana.jouer(function()
		return Interface.fenetre("Question", nil, function()
			sorties += 1
		end)
	end)
	ana.jouer(question.ouvrir)
	appuyerSurB()
	assert(question.ouverte() and sorties == 1)
	ana.jouer(question.fermer)

	-- La croix commande une rangée. Un bouton éteint garde sa branche : les autres ne changent pas de touche.
	local premier
	ana.jouer(function()
		local rangee = Interface.rangee(1)
		for i, icone in { "autre", "descendre" } do
			local bouton = Interface.autocollant(rangee, icone, icone, function()
				table.insert(choisis, icone)
			end, { LayoutOrder = i })
			premier = premier or bouton
		end
		rangee.Visible = true
	end)
	sim.entree("Ana", { KeyCode = rbx.Enum.KeyCode.DPadLeft })
	premier.Interactable = false
	sim.entree("Ana", { KeyCode = rbx.Enum.KeyCode.DPadLeft })
	sim.entree("Ana", { KeyCode = rbx.Enum.KeyCode.DPadRight })
	assert(table.concat(choisis, " ") == "autre descendre", table.concat(choisis, " "))
	return nil
end)

return essais

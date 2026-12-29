local rbx = require("@lune/roblox")
local O = require("./outils")
local Style = require("../src/commun/Style") :: any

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

-- Les réglages d'un style, sans leurs valeurs : les 5 doivent avoir les mêmes, sinon changer de numéro casserait l'écran.
local function forme(t: any): string
	local cles = {}
	for cle, v in t do
		if type(cle) == "string" then
			table.insert(cles, if type(v) == "table" then `{cle}({forme(v)})` else cle)
		end
	end
	table.sort(cles)
	return table.concat(cles, " ")
end

essai("les 5 styles ont les mêmes réglages et se lisent bien, sur la nuit comme sur les boutons", function()
	assert(#Style.tous == 5)
	local detail = {}
	for _, s in Style.tous do
		assert(forme(s) == forme(Style.tous[1]), s.nom .. " n'a pas les mêmes réglages que les autres")
		rbx.Font.new(s.policeTitre, rbx.Enum.FontWeight[s.graisseTitre])
		rbx.Font.new(s.policeTexte, rbx.Enum.FontWeight[s.graisseTexte])
		local pire = 21
		local function lire(quoi: string, dessus: string, dessous: string, minimum: number)
			local c = contraste(dessus, dessous)
			assert(c >= minimum, `{s.nom}, {quoi} : contraste {math.round(c * 100) / 100}, il faut {minimum}`)
			pire = if minimum == 4.5 then math.min(pire, c) else pire
		end
		lire("texte", s.texte, s.nuit, 4.5)
		lire("titre", s.titre.couleur, s.nuit, 4.5)
		lire("bouton principal", s.boutonFort.texte, s.fort, 4.5)
		lire("autre bouton", s.boutonDoux.texte, s.doux, 4.5)
		lire("bord du bouton principal", s.boutonFort.bord, s.nuit, 3)
		lire("bord d'un autre bouton", s.boutonDoux.bord, s.nuit, 3)
		for _, nom in { "rose", "jaune", "cyan" } do -- les attractions écrivent aussi avec ces couleurs
			lire(nom, Style[nom], s.nuit, 4.5)
		end
		for _, couleur in { Style.rose, Style.jaune, Style.cyan, Style.violet, "FFFFFF" } do
			local e = s.enseigne
			lire("enseigne " .. couleur, if e.couleur == "*" then couleur else e.couleur, if e.fond == "*" then couleur else e.fond, 3)
		end
		table.insert(detail, `{s.nom} {math.floor(pire * 10) / 10}`)
	end
	return "plus faible contraste des textes : " .. table.concat(detail, ", ")
end)

-- Interface.luau, vu par ce joueur
local function interface(client: any): any
	return client.lancer({
		Name = "essai",
		Parent = { Name = "essais" },
		Source = 'return require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Interface)',
	})
end

essai("enseigne : la couleur de l'attraction remplace toutes les étoiles, et ses lettres prennent contours et halo", function()
	local function chercher(v: any)
		assert(v ~= "*", "une étoile est restée")
		for _, x in if type(v) == "table" then v else {} do
			chercher(x)
		end
	end
	local e = Style.enseigne(Style.cyan)
	chercher(e)
	assert(e.police == Style.policeTitre)

	local ana = O.nouveau().arriver("Ana")
	local lettres = ana.emballer(rbx.Instance.new("TextLabel"))
	lettres.TextScaled = true
	ana.simuler(lettres, "AbsoluteSize", rbx.Vector2.new(900, 100))
	interface(ana).lettrer(lettres, e)
	local contours, halos = 0, 0
	for _, o in lettres:GetChildren() do
		contours += if o:IsA("UIStroke") then 1 else 0
		if o:IsA("UIShadow") then
			halos += 1
			assert(o.Mode == "Text" and o.BlurRadius.Offset == math.round(100 * e.ombres[-o.ZIndex].flou), "le halo suit la taille des lettres")
		end
	end
	assert(contours == #e.contours and halos == #e.ombres)
	return nil
end)

essai("écran : boutons d'au moins 48 pixels, textes d'au moins 16, 100 lumières au plus", function()
	local ana = O.nouveau().arriver("Ana")
	local gui = ana.joueur.PlayerGui.Fete
	assert(gui.DisplayOrder == 10)
	assert(gui.ZIndexBehavior.Name == "Sibling", "sinon chaque fenêtre cache son propre contenu")
	local titre = O.menu(ana)["Boutique (Robux)"]
	assert(titre.TextColor3 == rbx.Color3.fromHex(Style.titre.couleur) and gui.Haut.ZIndex > titre.Parent.Parent.ZIndex, "un message passe devant une fenêtre")
	local boutons, lumieres = 0, 0
	for _, o in gui:GetDescendants() do
		if o:IsA("TextButton") then
			local minimum = o:FindFirstChildOfClass("UISizeConstraint").MinSize
			assert(minimum.X >= 48 and minimum.Y >= 48, o.Text .. " : trop petit pour un doigt")
			boutons += 1
		end
		assert(not (o:IsA("TextButton") or o:IsA("TextLabel")) or o.TextSize >= 16, "texte trop petit")
		lumieres += if o:IsA("UIShadow") and o.Enabled then 1 else 0
	end
	assert(lumieres <= 100, `{lumieres} lumières allumées si tout était ouvert`)
	return `{boutons} boutons, {lumieres} lumières si tout était ouvert à la fois`
end)

-- La fenêtre de la boutique porte le même texte que son bouton : on cherche donc dans le menu de gauche.
local function boutonDuMenu(client: any, contenu: string): any
	for _, o in client.joueur.PlayerGui.Fete.Menu:GetChildren() do
		if o:IsA("TextButton") and o.Text == contenu then
			return o
		end
	end
	error(contenu .. " introuvable")
end

essai("bouton : appuyé, sa lumière s'éteint, il se creuse et son texte descend ; relâché, tout revient", function()
	local ana = O.nouveau().arriver("Ana")
	local bouton = boutonDuMenu(ana, "Lots et boutique")
	local function etat(): (number, number, number)
		local dehors, dedans = 0, 0
		for _, o in bouton:GetChildren() do
			if o:IsA("UIShadow") and o.Enabled then
				dehors += if o.Inset then 0 else 1
				dedans += if o.Inset then 1 else 0
			end
		end
		return dehors, dedans, bouton:FindFirstChildOfClass("UIPadding").PaddingTop.Offset
	end
	local lumieres = etat()
	ana.simuler(bouton, "GuiState", rbx.Enum.GuiState.Press)
	local dehors, dedans, descente = etat()
	assert(dehors == 0 and dedans == 1 and descente > 0, "l'appui se voit")
	ana.simuler(bouton, "GuiState", rbx.Enum.GuiState.Idle)
	dehors, dedans, descente = etat()
	assert(dehors == lumieres and dedans == 0 and descente == 0, "tout revient")
	return nil
end)

essai("manette : ouvrir une fenêtre choisit un bouton, B la ferme ; au doigt et à la souris, rien n'est choisi", function()
	local ana = O.nouveau().arriver("Ana")
	local function service(nom: string): any
		return ana.jeu:GetService(nom)
	end
	local function appuyerSurB()
		ana.tirer(service("UserInputService"), "InputBegan", { KeyCode = rbx.Enum.KeyCode.ButtonB }, true)
	end
	local ouvrir = boutonDuMenu(ana, "Lots et boutique")
	local boutique = O.menu(ana)["Boutique (Robux)"].Parent.Parent
	appuyerSurB() -- aucune fenêtre ouverte : rien à fermer
	ana.tirer(ouvrir, "Activated")
	assert(boutique.Visible and service("GuiService").SelectedObject == nil, "à la souris")
	appuyerSurB()
	assert(not boutique.Visible, "B ferme")

	service("UserInputService").PreferredInput = rbx.Enum.PreferredInput.Gamepad
	ana.tirer(ouvrir, "Activated")
	local choix = service("GuiService").SelectedObject
	assert(choix and choix:IsA("TextButton") and choix.Text ~= "Fermer" and choix:IsDescendantOf(boutique), "un vrai choix, pas « Fermer »")
	assert(boutique.SelectionGroup and boutique.SelectionBehaviorLeft.Name == "Stop", "la sélection reste dans la fenêtre")
	appuyerSurB()
	assert(not boutique.Visible and service("GuiService").SelectedObject == nil)

	-- Une fenêtre sans bouton « Fermer » attend une réponse : B ne l'enlève pas.
	local Interface = interface(ana)
	assert(Interface.manette())
	local question = Interface.fenetre("Question", nil, true)
	question.ouvrir()
	appuyerSurB()
	assert(question.ouverte())
	question.fermer()
	return nil
end)

return essais

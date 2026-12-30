-- Fenêtre « Mon pseudo » : la police, les couleurs et l'aperçu en direct. Rien ne part au serveur avant « Enregistrer ».
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Anim = require(script.Parent.Anim)
local Commun = require(ReplicatedStorage.Commun.Pseudo)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Pseudo = require(script.Parent.Pseudo)
local Style = require(ReplicatedStorage.Commun.Style)
local creer = Interface.creer
local moi = Players.LocalPlayer

local MonPseudo = {}
local JAUNE, REPOS = "FFE14D", "5A4AA6" -- bord de la case choisie, et des autres
local ECART = 8 -- pixels entre deux cases
local CASE = Vector2.new(64, 50) -- plus étroites que 64, les cases passent sur 3 colonnes. Hautes de 50 : sur téléphone, la suite dépasse un peu et on voit que ça défile
local DOIGT = 48 -- pixels : le plus petit bouton qu'un doigt touche bien

local choix: Commun.Style = table.clone(Commun.DEFAUT)
local cible = 1 -- la couleur que les pastilles et les barres changent
local seconde = Commun.COULEURS[6] -- proposée en passant au dégradé
local garder = false -- on vient d'enregistrer : l'aperçu reste le temps que le serveur réponde
local montrer: (parBarre: boolean?) -> ()

-- 1. La fenêtre, à droite : le personnage et son vrai pseudo restent visibles à côté.
local fenetre = Interface.fenetre("Mon pseudo", function()
	GuiService.TouchControlsEnabled = true
	if not garder then
		Pseudo.essayer(nil)
	end
end)
local cadre, corps = fenetre.cadre, fenetre.corps
cadre.Name = "MonPseudo"
cadre.AnchorPoint = Vector2.new(1, 0.5)
cadre.Position = UDim2.new(1, -8, 0.5, 0)
cadre.Size = UDim2.fromScale(0.4, 0.96)
local limites = cadre:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint
limites.MinSize, limites.MaxSize = Vector2.new(270, 0), Vector2.new(400, 700)

local titre = cadre:FindFirstChildOfClass("TextLabel") :: TextLabel
titre.Position, titre.Size, titre.TextSize = UDim2.fromOffset(16, 7), UDim2.new(1, -132, 0, 20), 16
local apercu = Pseudo.lettrer(cadre, {
	Name = "Apercu",
	Text = moi.DisplayName,
	Position = UDim2.fromOffset(16, 27),
	TextSize = 28,
	TextXAlignment = Enum.TextXAlignment.Left,
})
local mesuree = 0 -- la police dont on connaît la largeur
local function ajuster() -- un pseudo long rétrécit ici aussi
	local police = choix.police
	mesuree = police
	local large = Pseudo.mesurer(apercu.Text, police)
	if police == choix.police then
		apercu.TextSize = math.floor(math.min(28 * Commun.POLICES[police].echelle, (cadre.AbsoluteSize.X - 132) / large))
		apercu.Size = UDim2.fromOffset(math.ceil(large * apercu.TextSize), 32) -- juste le nom : le dégradé va d'un bout à l'autre
	end
end

-- 2. Cases et pastilles
local ordre = 0
local function rangee(hauteur: number): Frame
	ordre += 1
	return creer("Frame", corps, { LayoutOrder = ordre, Size = UDim2.new(1, 0, 0, hauteur), BackgroundTransparency = 1 })
end
local function grille(parent: Frame, taille: UDim2?): UIGridLayout
	return creer("UIGridLayout", parent, {
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		CellSize = taille or UDim2.fromOffset(DOIGT, DOIGT),
		CellPadding = UDim2.fromOffset(ECART, ECART),
	})
end
-- Un bouton qu'on choisit. Rend de quoi l'allumer : bord de néon jaune et lumière autour. Une seule lumière par rangée, qui passe d'une case à l'autre.
local lueurs: { [Instance]: UIShadow } = {}
local function case(parent: Instance, contenu: string, coin: number, action: () -> (), props: { [string]: any }): (boolean) -> ()
	local bouton = Interface.bouton(parent, contenu, false, function()
		action()
		montrer()
	end, props)
	local bord = bouton:FindFirstChildOfClass("UIStroke") :: UIStroke
	(bouton:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0, coin)
	for _, ombre in bouton:GetChildren() do
		if ombre:IsA("UIShadow") and not ombre.Inset then
			ombre:Destroy() -- seule la case choisie s'allume
		end
	end
	local lueur = lueurs[parent] or creer("UIShadow", nil, { Color = Interface.couleur(JAUNE), BlurRadius = UDim.new(0, 20) })
	lueurs[parent] = lueur
	return function(choisie)
		bord.Color = Interface.couleur(if choisie then JAUNE else REPOS)
		bord.Thickness = if choisie then 4 else 2
		if choisie then
			lueur.Parent = bouton
		elseif lueur.Parent == bouton then
			lueur.Parent = nil
		end
	end
end

local polices = rangee(0)
local grillePolices = grille(polices)
local cases: { (boolean) -> () } = {}
for i, p in Commun.POLICES do
	cases[i] = case(polices, "Gg", 14, function()
		choix.police = i
	end, { Name = "Police" .. i, LayoutOrder = i, FontFace = p.police, TextSize = 36 * p.echelle })
end

local MOITIE = UDim2.new(0.5, -ECART / 2, 1, 0)
local modes = rangee(DOIGT)
grille(modes, MOITIE)
local uni = case(modes, "Uni", 14, function()
	seconde = choix.couleur2 or seconde
	choix.couleur2, cible = nil, 1
end, { LayoutOrder = 1 })
local degrade = case(modes, "Dégradé", 14, function()
	choix.couleur2 = choix.couleur2 or (if seconde == choix.couleur1 then Commun.COULEURS[9] else seconde)
	cible = 2
end, { LayoutOrder = 2 })

local deux = rangee(DOIGT) -- dans un dégradé : laquelle des deux on change
grille(deux, MOITIE)
local moities: { (boolean) -> () } = {}
for i = 1, 2 do
	moities[i] = case(deux, "Couleur " .. i, 14, function()
		cible = i
	end, { Name = "Couleur" .. i, LayoutOrder = i, TextColor3 = Interface.couleur("nuit") })
end

local function peindre(c: Color3)
	if cible == 2 then
		choix.couleur2 = c
	else
		choix.couleur1 = c
	end
end
local pastilles = rangee(0)
local grillePastilles = grille(pastilles)
local rondes: { (boolean) -> () } = {}
for i, c in Commun.COULEURS do
	rondes[i] = case(pastilles, "", DOIGT / 2, function()
		peindre(c)
	end, { Name = "Pastille" .. i, LayoutOrder = i, BackgroundColor3 = c })
end

-- Le nombre de colonnes suit la largeur de la fenêtre.
local function ranger()
	local large = corps.AbsoluteSize.X - 16 -- sans ses marges
	local colonnes = if (large - 3 * ECART) / 4 >= CASE.X then 4 else 3
	grillePolices.CellSize = UDim2.fromOffset((large - (colonnes - 1) * ECART) // colonnes, CASE.Y)
	polices.Size = UDim2.new(1, 0, 0, #cases // colonnes * (CASE.Y + ECART) - ECART)
	local parLigne = if large >= 6 * DOIGT + 5 * 4 then 6 else 4
	grillePastilles.CellPadding = UDim2.fromOffset(math.min(16, (large - parLigne * DOIGT) // (parLigne - 1)), ECART)
	pastilles.Size = UDim2.new(1, 0, 0, #rondes // parLigne * (DOIGT + ECART) - ECART)
end
corps:GetPropertyChangedSignal("AbsoluteSize"):Connect(ranger)

-- 3. Une couleur à soi : une barre pour la teinte, une pour la clarté. On glisse au doigt ou à la souris ; à la manette, gauche et droite.
type Barre = { bouton: ImageButton, piste: Frame, curseur: Frame, degrade: UIGradient, valeur: number } -- valeur : de 0 à 1
local function barre(nom: string): Barre
	local bouton = creer("ImageButton", rangee(DOIGT), {
		Name = nom,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	})
	bouton.NextSelectionLeft, bouton.NextSelectionRight = bouton, bouton
	local piste = creer("Frame", bouton, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -20, 0, 22),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	})
	creer("UICorner", piste, { CornerRadius = UDim.new(0.5, 0) })
	local curseur = creer("Frame", piste, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(18, 36),
		BorderSizePixel = 0,
	})
	creer("UICorner", curseur, { CornerRadius = UDim.new(0.5, 0) })
	creer("UIStroke", curseur, { Color = Color3.new(1, 1, 1), Thickness = 3 })
	return { bouton = bouton, piste = piste, curseur = curseur, degrade = creer("UIGradient", piste), valeur = 0 }
end
local teinte, clarte = barre("Teinte"), barre("Clarte")

local function vive(t: number): Color3
	return Color3.fromHSV(t, 1, 1)
end
-- De la plus sombre qui se lit encore jusqu'au blanc : on ne peut donc pas choisir une couleur illisible.
local function nuance(t: number, c: number): Color3
	return Commun.porter(vive(t), Commun.CLARTE + (1 - Commun.CLARTE) * c)
end
local function arcEnCiel(n: number, f: (number) -> Color3): ColorSequence
	local points = {}
	for i = 0, n do
		points[i + 1] = ColorSequenceKeypoint.new(i / n, f(i / n))
	end
	return ColorSequence.new(points)
end
teinte.degrade.Color = arcEnCiel(12, function(t)
	return Commun.eclaircir(vive(t))
end)

local function placeClarte(c: Color3): number
	return math.clamp((Commun.clarte(c) - Commun.CLARTE) / (1 - Commun.CLARTE), 0, 1)
end
-- Met les curseurs sur cette couleur. Un blanc n'a pas de teinte : la barre reste alors où elle est.
local function placer(c: Color3)
	local t, vivacite = c:ToHSV()
	if vivacite > 0.02 then
		teinte.valeur = t
	end
	clarte.valeur = placeClarte(c)
end
local function regler(b: Barre, valeur: number)
	b.valeur = math.clamp(valeur, 0, 1)
	if b == teinte then -- la couleur qu'on voit sous le doigt ; la barre du bas la nuance ensuite
		clarte.valeur = placeClarte(Commun.eclaircir(vive(teinte.valeur)))
	end
	peindre(nuance(teinte.valeur, clarte.valeur))
	montrer(true)
end

local tenue: Barre?, doigt: InputObject? = nil, nil -- la barre qu'on fait glisser, et par quel doigt
local function glisser(entree: InputObject)
	if tenue and fenetre.ouverte() then
		regler(tenue, (entree.Position.X - tenue.piste.AbsolutePosition.X) / tenue.piste.AbsoluteSize.X)
	end
end
local function lacher()
	tenue, doigt = nil, nil
	corps.ScrollingEnabled = true
end
for _, b in { teinte, clarte } do
	b.bouton.InputBegan:Connect(function(entree)
		local appui = entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1
		if appui and entree.UserInputState == Enum.UserInputState.Begin then -- pas un doigt qui passe dessus en faisant défiler
			tenue, doigt = b, entree
			corps.ScrollingEnabled = false -- sinon la fenêtre défilerait sous le doigt
			glisser(entree)
		end
	end)
end
local pousse = 0 -- à la manette : -1 à gauche, 1 à droite
local function pousser()
	for _, b in { teinte, clarte } do
		if pousse ~= 0 and GuiService.SelectedObject == b.bouton then
			regler(b, b.valeur + pousse * 0.03)
		end
	end
end
local CROIX = { [Enum.KeyCode.DPadLeft] = -1, [Enum.KeyCode.DPadRight] = 1 }
UserInputService.InputBegan:Connect(function(entree)
	if CROIX[entree.KeyCode] then
		pousse = CROIX[entree.KeyCode]
		pousser()
	end
end)
UserInputService.InputChanged:Connect(function(entree)
	if entree.KeyCode == Enum.KeyCode.Thumbstick1 then
		pousse = if math.abs(entree.Position.X) > 0.3 then entree.Position.X else 0
	elseif entree == doigt or entree.UserInputType == Enum.UserInputType.MouseMovement then
		glisser(entree)
	end
end)
UserInputService.InputEnded:Connect(function(entree)
	if CROIX[entree.KeyCode] then
		pousse = 0
	elseif entree == doigt or entree.UserInputType == Enum.UserInputType.MouseButton1 then
		lacher()
	end
end)
Anim.ajouter(Vector3.zero, pousser, { lente = true, portee = math.huge })

-- 4. Tout ce que la fenêtre montre
function montrer(parBarre)
	local couleur = if cible == 2 then choix.couleur2 :: Color3 else choix.couleur1
	if not parBarre then
		placer(couleur)
	end
	for i, allumer in cases do
		allumer(i == choix.police)
	end
	uni(choix.couleur2 == nil)
	degrade(choix.couleur2 ~= nil)
	deux.Visible = choix.couleur2 ~= nil
	for i, allumer in moities do
		allumer(i == cible)
		;(deux:FindFirstChild("Couleur" .. i) :: TextButton).BackgroundColor3 = if i == 2 and choix.couleur2 then choix.couleur2 else choix.couleur1
	end
	for i, allumer in rondes do
		allumer(Commun.COULEURS[i] == couleur)
	end
	for _, b in { teinte, clarte } do
		b.curseur.Position = UDim2.fromScale(b.valeur, 0.5)
	end
	teinte.curseur.BackgroundColor3 = Commun.eclaircir(vive(teinte.valeur))
	clarte.curseur.BackgroundColor3 = couleur
	clarte.degrade.Color = arcEnCiel(8, function(c)
		return nuance(teinte.valeur, c)
	end)
	Pseudo.habiller(apercu, choix.police, choix.couleur1, choix.couleur2)
	if mesuree ~= choix.police then
		task.spawn(ajuster)
	end
	Pseudo.essayer(choix)
end

Interface.bouton(rangee(DOIGT), "Style par défaut", false, function()
	choix, cible = table.clone(Commun.DEFAUT), 1
	montrer()
end, { Size = UDim2.fromScale(1, 1), TextSize = 16 })
Interface.bouton(fenetre.pied, "Annuler", false, fenetre.fermer, { LayoutOrder = 1, Size = UDim2.new(0.42, 0, 0, DOIGT), TextSize = 16 })
Interface.bouton(fenetre.pied, "Enregistrer", true, function()
	Liaison.envoyer("Pseudo", choix.police, choix.couleur1, choix.couleur2)
	garder = true
	fenetre.fermer()
	garder = false
	task.delay(1, function() -- le serveur a répondu : son style prend la suite, ou l'ancien s'il a refusé
		if not fenetre.ouverte() then
			Pseudo.essayer(nil)
		end
	end)
end, { LayoutOrder = 2, Size = UDim2.new(0.58, -10, 0, DOIGT), TextSize = 16 })

function MonPseudo.ouvrir()
	local police, couleur1, couleur2 = Commun.lire(moi)
	choix, cible = { police = police, couleur1 = couleur1, couleur2 = couleur2 }, 1
	fenetre.ouvrir()
	GuiService.TouchControlsEnabled = false -- au doigt, le bouton de saut serait sur « Enregistrer »
	ranger()
	mesuree = 0
	local blaka, p = polices:FindFirstChild("Police" .. Commun.BLAKA) :: TextButton, Commun.POLICES[Commun.BLAKA]
	blaka.FontFace, blaka.TextSize = p.police, math.round(36 * p.echelle * Style.echelleTexte) -- elle a pu être remplacée
	montrer()
end

return MonPseudo

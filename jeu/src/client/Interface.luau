-- Boîte à outils de l'écran : textes, boutons, fenêtres, messages. Toutes les attractions s'en servent.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Style = require(ReplicatedStorage.Commun.Style)

local Interface = {}
type Props = { [string]: any }

function Interface.couleur(nom: string): Color3
	return Color3.fromHex((Style :: any)[nom] or nom)
end

function Interface.creer(classe: string, parent: Instance?, props: Props?): any
	local objet = Instance.new(classe :: any) :: any
	for cle, valeur in props or {} do
		objet[cle] = valeur
	end
	objet.Parent = parent
	return objet
end
local creer = Interface.creer

-- La manette est-elle la commande du moment ? (vrai aussi pour une télécommande de télé, « MicroGamepad »)
function Interface.manette(): boolean
	return string.find(UserInputService.PreferredInput.Name, "Gamepad") ~= nil
end

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = creer("ScreenGui", playerGui, {
	Name = "Fete",
	ResetOnSpawn = false,
	DisplayOrder = 10, -- au-dessus du manche tactile, qui sinon garde pour lui les touches du menu de gauche
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, -- créé par un script, c'est « Global » : une fenêtre cacherait son propre contenu
})
Interface.gui = gui

-- 1. Habillage : contour, lumière et forme viennent tous de Style.luau
local function ombrer(objet: Instance, ombres: any, unite: number, props: Props)
	local function pixels(part: number?): number -- arrondi : Roblox couperait 0,9 pixel à 0, et l'ombre disparaîtrait
		return math.round((part or 0) * unite)
	end
	for i, o in ombres do
		local ombre = creer("UIShadow", nil, props)
		ombre.Color = Interface.couleur(o.couleur)
		ombre.Transparency = o.clair or 0
		ombre.BlurRadius = UDim.new(0, pixels(o.flou))
		ombre.Offset = UDim2.fromOffset(pixels(o.x), pixels(o.y))
		ombre.ZIndex = -i
		ombre.Parent = objet
	end
end

-- Contours et halo de grandes lettres : Style.titre pour un titre, Style.enseigne(couleur) pour une enseigne.
function Interface.lettrer(label: TextLabel, lettres: any)
	for i, c in lettres.contours do
		creer("UIStroke", label, {
			Color = Interface.couleur(c.couleur),
			Thickness = c.trait,
			StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
			ZIndex = #lettres.contours - i, -- le premier contour passe devant les suivants, plus larges
		})
	end
	local taille = if label.TextScaled then label.AbsoluteSize.Y else label.TextSize
	ombrer(label, lettres.ombres, taille, { Mode = Enum.ApplyShadowMode.Text })
end

-- Coin, bord et lumière d'un cadre. Sans « tour », ceux des fenêtres.
function Interface.entourer(objet: GuiObject, tour: any?)
	local t = tour or Style.fenetre
	creer("UICorner", objet, { CornerRadius = UDim.new(0, t.coin) })
	creer("UIStroke", objet, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Interface.couleur(t.bord),
		Thickness = t.trait,
		LineJoinMode = if t.coin > 0 then Enum.LineJoinMode.Round else Enum.LineJoinMode.Miter,
	})
	ombrer(objet, t.ombres, 1, { Spread = UDim2.fromOffset(t.trait, t.trait) })
end

-- À la manette, un gros anneau clair entoure le bouton choisi.
local anneau = creer("Frame", nil, {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(-5, -5),
	Size = UDim2.new(1, 10, 1, 10),
})
Interface.entourer(anneau, { coin = Style.boutonFort.coin + 5, bord = "texte", trait = 4, ombres = {} })
playerGui.SelectionImageObject = anneau

-- 2. Textes et boutons
local function ecrire(classe: string, parent: Instance, police: Font, echelle: number, props: Props): any
	local objet = creer(classe, nil, {
		FontFace = police,
		TextColor3 = Interface.couleur("texte"),
		TextSize = 18,
		TextWrapped = true,
		BorderSizePixel = 0,
	})
	for cle, valeur in props do
		objet[cle] = valeur
	end
	objet.TextSize = math.round(objet.TextSize * echelle)
	objet.Parent = parent
	return objet
end
local policeTitre = Font.new(Style.policeTitre, (Enum.FontWeight :: any)[Style.graisseTitre])
local policeTexte = Font.new(Style.policeTexte, (Enum.FontWeight :: any)[Style.graisseTexte])

function Interface.texte(parent: Instance, contenu: string, props: Props?): TextLabel
	local p = table.clone(props or {})
	p.Text = contenu
	p.BackgroundTransparency = p.BackgroundTransparency or 1
	return ecrire("TextLabel", parent, policeTexte, Style.echelleTexte, p)
end

function Interface.titre(parent: Instance, contenu: string, props: Props?): TextLabel
	local p = table.clone(props or {})
	p.Text = contenu
	p.TextSize = p.TextSize or 24
	p.TextColor3 = p.TextColor3 or Interface.couleur(Style.titre.couleur)
	p.BackgroundTransparency = p.BackgroundTransparency or 1
	local titre = ecrire("TextLabel", parent, policeTitre, Style.echelleTitre, p)
	Interface.lettrer(titre, Style.titre)
	return titre
end

-- « fort » : le bouton principal, un seul par endroit.
function Interface.bouton(parent: Instance, contenu: string, fort: boolean, action: () -> (), props: Props?): TextButton
	local p = table.clone(props or {})
	p.Text = contenu
	local style = if fort then Style.boutonFort else Style.boutonDoux
	p.Size = p.Size or UDim2.fromOffset(150, 48)
	p.BackgroundColor3 = p.BackgroundColor3 or Interface.couleur(if fort then "fort" else "doux")
	p.TextColor3 = p.TextColor3 or Interface.couleur(style.texte)
	local bouton = ecrire("TextButton", parent, policeTexte, Style.echelleTexte, p)
	creer("UISizeConstraint", bouton, { MinSize = Vector2.new(48, 48) }) -- la place d'un doigt, quoi que demande l'attraction
	Interface.entourer(bouton, style)
	-- Appuyé : la lumière autour s'éteint, le bouton se creuse et son texte descend.
	creer("UIShadow", bouton, {
		Inset = true,
		Enabled = false,
		Color = Color3.new(),
		Transparency = 0.3,
		BlurRadius = UDim.new(0, 8),
		Offset = UDim2.fromOffset(0, 7),
	})
	local marge = creer("UIPadding", bouton)
	bouton:GetPropertyChangedSignal("GuiState"):Connect(function()
		local appuye = bouton.GuiState == Enum.GuiState.Press
		marge.PaddingTop = UDim.new(0, if appuye then 3 else 0)
		marge.PaddingBottom = UDim.new(0, if appuye then -3 else 0)
		for _, ombre in bouton:GetChildren() do
			if ombre:IsA("UIShadow") then
				ombre.Enabled = ombre.Inset == appuye
			end
		end
	end)
	bouton.Activated:Connect(action)
	return bouton
end

function Interface.liste(parent: Instance, horizontal: boolean, props: Props?): UIListLayout
	local liste = creer("UIListLayout", nil, {
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	})
	for cle, valeur in props or {} do
		(liste :: any)[cle] = valeur
	end
	liste.Parent = parent
	return liste
end

-- 3. Les trois zones de l'écran. À gauche : le menu. En haut : ce qu'on lit. En bas, entre le manche et le saut : ce qu'on touche.
local function zone(nom: string, ancre: Vector2, position: UDim2, props: Props?): Frame
	local cadre = creer("Frame", gui, {
		Name = nom,
		AnchorPoint = ancre,
		Position = position,
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	})
	Interface.liste(cadre, false, props)
	return cadre
end
Interface.menu = zone("Menu", Vector2.new(0, 0.5), UDim2.new(0, 12, 0.5, 0))
Interface.haut = zone("Haut", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 12))
Interface.haut.ZIndex = 6 -- sur téléphone, une fenêtre ouverte couvre cette zone : le message doit passer devant
Interface.bas = zone("Bas", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16), { VerticalAlignment = Enum.VerticalAlignment.Bottom })

-- Un texte sur fond sombre en haut de l'écran : score, temps restant, question…
function Interface.bandeau(ordre: number, props: Props?): TextLabel
	local bandeau = Interface.texte(Interface.haut, "", {
		LayoutOrder = ordre,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Interface.couleur("nuit"),
		BackgroundTransparency = 0,
		Visible = false,
	})
	Interface.entourer(bandeau)
	creer("UISizeConstraint", bandeau, { MaxSize = Vector2.new(440, 90) })
	creer("UIPadding", bandeau, {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
	})
	for cle, valeur in props or {} do
		(bandeau :: any)[cle] = valeur
	end
	return bandeau
end

-- Une rangée de boutons en bas de l'écran, cachée au départ. Trois boutons au plus : au-delà, ça déborde sur téléphone.
function Interface.rangee(ordre: number): Frame
	local rangee = creer("Frame", Interface.bas, {
		LayoutOrder = ordre,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.new(),
		BackgroundTransparency = 1,
		Visible = false,
	})
	Interface.liste(rangee, true)
	return rangee
end

-- 4. Messages : le dernier reste 4 secondes.
local message = Interface.bandeau(0)
local numeroMessage = 0
function Interface.afficher(contenu: string)
	numeroMessage += 1
	local n = numeroMessage
	message.Text = contenu
	message.Visible = true
	task.delay(4, function()
		if numeroMessage == n then
			message.Visible = false
		end
	end)
end
(ReplicatedStorage.Reseau.Notif :: RemoteEvent).OnClientEvent:Connect(Interface.afficher)

-- 5. Fenêtres : une seule ouverte à la fois. Elles se ferment au doigt, à la souris, ou avec B à la manette.
export type Fenetre = {
	cadre: Frame,
	corps: ScrollingFrame,
	pied: Frame, -- les boutons, toujours visibles sous le corps
	ouverte: () -> boolean,
	ouvrir: () -> (),
	fermer: () -> (),
}
local ouverte: Fenetre? = nil
local toucheB: (() -> ())? = nil -- ce que fait B en ce moment

function Interface.fermer()
	if ouverte then
		ouverte.fermer()
	end
end
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and toucheB then
		toucheB()
	end
end)

-- Vrai si une fenêtre est ouverte : B et la croix lui appartiennent alors.
function Interface.occupee(): boolean
	return ouverte ~= nil
end

-- « fermee » est appelée à chaque fermeture. Sans bouton « Fermer » (sansFermer), l'attraction doit offrir une sortie dans le pied.
function Interface.fenetre(titre: string, fermee: (() -> ())?, sansFermer: boolean?): Fenetre
	local cadre = creer("Frame", gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.86),
		BackgroundColor3 = Interface.couleur("nuit"),
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
		SelectionGroup = true,
	})
	for _, cote in { "Up", "Down", "Left", "Right" } do -- à la manette, on ne sort pas vers le menu caché derrière
		cadre["SelectionBehavior" .. cote] = Enum.SelectionBehavior.Stop
	end
	Interface.entourer(cadre)
	creer("UISizeConstraint", cadre, { MaxSize = Vector2.new(460, 520) })
	Interface.titre(cadre, titre, {
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, if sansFermer then -32 else -136, 0, 48),
		TextXAlignment = if sansFermer then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
	})
	local pied = creer("Frame", cadre, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -24, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	Interface.liste(pied, true)
	local corps = creer("ScrollingFrame", cadre, {
		Position = UDim2.fromOffset(4, 58),
		Size = UDim2.new(1, -8, 1, -62),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		SelectionOrder = 1, -- à la manette, d'abord un bouton du corps ou du pied ; « Fermer » en dernier
	})
	local bords = UDim.new(0, 8) -- le corps coupe ce qui dépasse : de la place pour la lumière des boutons
	creer("UIPadding", corps, { PaddingTop = bords, PaddingBottom = bords, PaddingLeft = bords, PaddingRight = bords })
	Interface.liste(corps, false)
	pied:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local h = pied.AbsoluteSize.Y
		corps.Size = UDim2.new(1, -8, 1, if h > 0 then -74 - h else -62)
	end)

	local fenetre = { cadre = cadre, corps = corps, pied = pied } :: Fenetre
	function fenetre.ouverte()
		return ouverte == fenetre
	end
	function fenetre.fermer()
		if ouverte ~= fenetre then
			return
		end
		ouverte = nil
		cadre.Visible = false
		GuiService.SelectedObject = nil
		toucheB = nil
		if fermee then
			fermee()
		end
	end
	function fenetre.ouvrir()
		if ouverte == fenetre then
			return
		end
		Interface.fermer()
		ouverte = fenetre
		cadre.Visible = true
		if not sansFermer then
			toucheB = fenetre.fermer
		end
		if Interface.manette() then
			GuiService:Select(cadre)
		end
	end
	if not sansFermer then
		Interface.bouton(cadre, "Fermer", false, fenetre.fermer, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 8),
			Size = UDim2.fromOffset(96, 48),
			SelectionOrder = 2,
		})
	end
	return fenetre
end

return Interface

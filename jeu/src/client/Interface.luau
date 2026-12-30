-- Boîte à outils de l'écran : textes, boutons, fenêtres, messages. Toutes les attractions s'en servent.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Style = require(ReplicatedStorage.Commun.Style)
local Sons = require(script.Parent.Sons)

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

-- Écoute une touche ou un doigt, sauf quand le joueur écrit, ou quand le menu de Roblox est ouvert : B y revient en arrière, sans quitter la partie.
function Interface.ecouter(action: (InputObject, boolean) -> ())
	UserInputService.InputBegan:Connect(function(entree, prise)
		local discussion = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration") -- celle de Roblox échappe à GetFocusedTextBox
		local ecrit = UserInputService:GetFocusedTextBox() ~= nil or (discussion ~= nil and discussion.IsFocused)
		if not ecrit and not GuiService.MenuIsOpen then
			action(entree, prise)
		end
	end)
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

local actions: { [TextButton]: () -> () } = {} -- pour la croix de la manette, voir la fin du fichier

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
	local function appuyer()
		Sons.jouer("bouton")
		action()
	end
	bouton.Activated:Connect(appuyer)
	actions[bouton] = appuyer
	bouton.Destroying:Connect(function()
		actions[bouton] = nil
	end)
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
-- Sur un téléphone, le menu est tout en haut : le manche est juste dessous. Sur un grand écran, il est vers le milieu, sous la discussion.
Interface.menu = zone("Menu", Vector2.new(0, 0), UDim2.new(0, 12, 0.66, -200))
Interface.haut = zone("Haut", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 12))
Interface.haut.ZIndex = 6 -- sur téléphone, une fenêtre ouverte couvre cette zone : le message doit passer devant
Interface.bas = zone("Bas", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16), { VerticalAlignment = Enum.VerticalAlignment.Bottom })
local bandeaux = creer("Frame", Interface.haut, { -- sous le message
	LayoutOrder = 1,
	AutomaticSize = Enum.AutomaticSize.XY,
	Size = UDim2.new(),
	BackgroundTransparency = 1,
})
Interface.liste(bandeaux, false)

-- Sur un petit téléphone, une fenêtre couvre presque tout : on cache ce qui dépasserait. Seul le message reste.
local function degager(fenetreOuverte: boolean)
	Interface.menu.Visible = not fenetreOuverte and Players.LocalPlayer:GetAttribute("Activite") == nil
	Interface.bas.Visible, bandeaux.Visible = not fenetreOuverte, not fenetreOuverte
end

-- Au doigt, le manche prend 40 % de la largeur à gauche et le saut 95 pixels à droite : la zone du bas se met entre les deux.
local function placerBas()
	local pouces = UserInputService.PreferredInput == Enum.PreferredInput.Touch and GuiService.TouchControlsEnabled
	Interface.bas.Position = if pouces then UDim2.new(0.7, -48, 1, -16) else UDim2.new(0.5, 0, 1, -16)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placerBas)
GuiService:GetPropertyChangedSignal("TouchControlsEnabled"):Connect(placerBas)
placerBas()

-- Un texte sur fond sombre, n'importe où.
function Interface.pancarte(parent: Instance, contenu: string, props: Props?): TextLabel
	local pancarte = Interface.texte(parent, contenu, {
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Interface.couleur("nuit"),
		BackgroundTransparency = 0,
	})
	Interface.entourer(pancarte)
	creer("UISizeConstraint", pancarte, { MaxSize = Vector2.new(340, 90) }) -- plus large, elle toucherait le menu sur un petit téléphone
	creer("UIPadding", pancarte, {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
	})
	for cle, valeur in props or {} do
		(pancarte :: any)[cle] = valeur
	end
	return pancarte
end

-- La même en haut de l'écran, cachée au départ : score, temps restant, question…
function Interface.bandeau(ordre: number, props: Props?): TextLabel
	local p = table.clone(props or {})
	p.LayoutOrder = ordre
	p.Visible = p.Visible == true
	return Interface.pancarte(if ordre > 0 then bandeaux else Interface.haut, "", p)
end

-- Une rangée de boutons, cachée au départ, en bas de l'écran si « parent » est vide.
-- Trois boutons au plus : au-delà, ça déborde sur téléphone, et la croix de la manette n'a plus assez de branches.
local rangees: { Frame } = {}
function Interface.rangee(ordre: number, parent: Instance?): Frame
	local rangee = creer("Frame", parent or Interface.bas, {
		LayoutOrder = ordre,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.new(),
		BackgroundTransparency = 1,
		Visible = false,
	})
	Interface.liste(rangee, true)
	table.insert(rangees, rangee)
	rangee.Destroying:Connect(function()
		table.remove(rangees, table.find(rangees, rangee))
	end)
	return rangee
end

-- 4. Messages : le dernier reste 4 secondes. « discret » : sans son.
local message = Interface.bandeau(0)
local numeroMessage = 0
function Interface.afficher(contenu: string, discret: boolean?)
	if not discret then
		Sons.jouer("message")
	end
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
Interface.ecouter(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and toucheB then
		toucheB()
	end
end)

-- Vrai si une fenêtre est ouverte : B et la croix lui appartiennent alors.
function Interface.occupee(): boolean
	return ouverte ~= nil
end

-- « fermee » est appelée à chaque fermeture. Avec « sortie », pas de bouton « Fermer » : l'attraction offre sa sortie dans le pied, et B fait pareil.
function Interface.fenetre(titre: string, fermee: (() -> ())?, sortie: (() -> ())?): Fenetre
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
		Size = UDim2.new(1, if sortie then -32 else -136, 0, 48),
		TextXAlignment = if sortie then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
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
		degager(false)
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
		degager(true)
		toucheB = sortie or fenetre.fermer
		if Interface.manette() then
			GuiService:Select(cadre)
		end
	end
	if not sortie then
		Interface.bouton(cadre, "Fermer", false, fenetre.fermer, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 8),
			Size = UDim2.fromOffset(96, 48),
			SelectionOrder = 2,
		})
	end
	cadre:GetPropertyChangedSignal("Visible"):Connect(function()
		for _, objet in cadre:GetDescendants() do
			if objet:IsA("TextButton") then
				objet.Modal = cadre.Visible -- à la première personne, Roblox retient la souris au milieu de l'écran : « Modal » la libère
			end
		end
	end)
	return fenetre
end

-- 6. À la manette, la croix appuie sur les boutons d'une rangée sans passer par la sélection : gauche, haut, droite.
local CROIX = { { "DPadUp" }, { "DPadLeft", "DPadRight" }, { "DPadLeft", "DPadUp", "DPadRight" } }

local function seVoit(objet: Instance?): boolean
	while objet and objet:IsA("GuiObject") do
		if not objet.Visible then
			return false
		end
		objet = objet.Parent
	end
	return objet ~= nil
end

-- Les boutons que la croix commande en ce moment : ceux de la dernière rangée créée qui se voit.
-- S'il y en a deux (manger dans la grande roue), la croix vers le bas passe de l'une à l'autre.
local passees = 0
local function boutonsDeCroix(): { [string]: TextButton }
	local trouves: { [string]: TextButton } = {}
	if ouverte or GuiService.SelectedObject then
		return trouves -- la croix sert alors à choisir un bouton
	end
	local vues: { { TextButton } } = {}
	for i = #rangees, 1, -1 do
		local boutons = {}
		for _, enfant in if seVoit(rangees[i]) then rangees[i]:GetChildren() else {} do
			if enfant:IsA("TextButton") and enfant.Visible then
				table.insert(boutons, enfant)
			end
		end
		if #boutons > 0 then
			table.sort(boutons, function(a, b)
				return a.LayoutOrder < b.LayoutOrder
			end)
			table.insert(vues, boutons)
		end
	end
	if #vues < 2 then
		passees = 0
	else
		trouves.DPadDown = vues[(passees + 1) % #vues + 1][1] -- le dessin de la touche montre où elle mène
	end
	if #vues > 0 then
		local boutons = vues[passees % #vues + 1]
		for k, touche in CROIX[math.min(#boutons, 3)] do
			trouves[touche] = boutons[k]
		end
	end
	return trouves
end

Interface.ecouter(function(input)
	local bouton = boutonsDeCroix()[input.KeyCode.Name]
	if bouton and input.KeyCode == Enum.KeyCode.DPadDown then
		passees += 1
	elseif bouton then
		actions[bouton]()
	end
end)

-- Le dessin de la touche, dans le coin du bouton. Sans touche, il s'en va.
function Interface.touche(bouton: TextButton, touche: string?)
	local image = bouton:FindFirstChild("Touche") :: ImageLabel?
	if touche and not image then
		image = creer("ImageLabel", bouton, {
			Name = "Touche",
			AnchorPoint = Vector2.new(0.4, 0.4),
			Size = UDim2.fromOffset(32, 32),
			BackgroundTransparency = 1,
			ZIndex = 2,
		})
	end
	if image then
		image.Visible = touche ~= nil
		if touche then
			image.Image = UserInputService:GetImageForKeyCode((Enum.KeyCode :: any)[touche])
		end
	end
end
task.spawn(function()
	while true do
		task.wait(0.2)
		local touches: { [TextButton]: string } = {}
		for touche, bouton in if Interface.manette() then boutonsDeCroix() else {} do
			touches[bouton] = touche
		end
		for _, rangee in rangees do
			for _, enfant in rangee:GetChildren() do
				if enfant:IsA("TextButton") then
					Interface.touche(enfant, touches[enfant])
				end
			end
		end
	end
end)

return Interface

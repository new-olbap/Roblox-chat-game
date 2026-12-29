-- Boîte à outils de l'écran : textes, boutons, fenêtres, messages. Toutes les attractions s'en servent.
local ContextActionService = game:GetService("ContextActionService")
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

local gui = creer("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Fete", ResetOnSpawn = false })
Interface.gui = gui

-- 1. Textes et boutons
local function ecrire(classe: string, parent: Instance, police: string, props: Props): any
	local objet = creer(classe, nil, {
		FontFace = Font.new(police),
		TextColor3 = Interface.couleur("texte"),
		TextSize = 18,
		TextWrapped = true,
		BorderSizePixel = 0,
	})
	for cle, valeur in props do
		objet[cle] = valeur
	end
	objet.Parent = parent
	return objet
end

function Interface.texte(parent: Instance, contenu: string, props: Props?): TextLabel
	local p = table.clone(props or {})
	p.Text = contenu
	p.BackgroundTransparency = p.BackgroundTransparency or 1
	return ecrire("TextLabel", parent, Style.policeTexte, p)
end

function Interface.titre(parent: Instance, contenu: string, props: Props?): TextLabel
	local p = table.clone(props or {})
	p.Text = contenu
	p.TextSize = p.TextSize or 24
	p.BackgroundTransparency = p.BackgroundTransparency or 1
	return ecrire("TextLabel", parent, Style.policeTitre, p)
end

-- « fort » : le bouton principal, un seul par endroit. Jamais plus petit que 44 pixels : c'est la taille d'un doigt.
function Interface.bouton(parent: Instance, contenu: string, fort: boolean, action: () -> (), props: Props?): TextButton
	local p = table.clone(props or {})
	p.Text = contenu
	p.Size = p.Size or UDim2.fromOffset(150, 44)
	p.BackgroundColor3 = p.BackgroundColor3 or Interface.couleur(if fort then "fort" else "doux")
	local bouton = ecrire("TextButton", parent, Style.policeTexte, p)
	creer("UICorner", bouton, { CornerRadius = UDim.new(0, 10) })
	bouton.Activated:Connect(action)
	return bouton
end

function Interface.liste(parent: Instance, horizontal: boolean, props: Props?): UIListLayout
	local liste = creer("UIListLayout", nil, {
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	})
	for cle, valeur in props or {} do
		(liste :: any)[cle] = valeur
	end
	liste.Parent = parent
	return liste
end

-- 2. Les trois zones de l'écran. À gauche : le menu. En haut : ce qu'on lit. En bas, entre le manche et le saut : ce qu'on touche.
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
	creer("UICorner", bandeau, { CornerRadius = UDim.new(0, 10) })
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

-- 3. Messages : le dernier reste 4 secondes.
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

-- 4. Fenêtres : une seule ouverte à la fois. Elles se ferment au doigt, à la souris, ou avec B à la manette.
export type Fenetre = {
	cadre: Frame,
	corps: ScrollingFrame,
	pied: Frame, -- les boutons, toujours visibles sous le corps
	ouverte: () -> boolean,
	ouvrir: () -> (),
	fermer: () -> (),
}
local ouverte: Fenetre? = nil

function Interface.fermer()
	if ouverte then
		ouverte.fermer()
	end
end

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
	})
	creer("UICorner", cadre, { CornerRadius = UDim.new(0, 14) })
	creer("UISizeConstraint", cadre, { MaxSize = Vector2.new(460, 520) })
	Interface.titre(cadre, titre, {
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, if sansFermer then -32 else -130, 0, 44),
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
		Position = UDim2.fromOffset(12, 60),
		Size = UDim2.new(1, -24, 1, -72),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
	})
	Interface.liste(corps, false)
	pied:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local h = pied.AbsoluteSize.Y
		corps.Size = UDim2.new(1, -24, 1, if h > 0 then -84 - h else -72)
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
		ContextActionService:UnbindAction("FermerFenetre")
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
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = pied:FindFirstChildWhichIsA("TextButton") or corps:FindFirstChildWhichIsA("TextButton")
		end
		if not sansFermer then
			ContextActionService:BindAction("FermerFenetre", function(_, etat)
				if etat == Enum.UserInputState.Begin then
					fenetre.fermer()
				end
			end, false, Enum.KeyCode.ButtonB)
		end
	end
	if not sansFermer then
		Interface.bouton(cadre, "Fermer", false, fenetre.fermer, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 8),
			Size = UDim2.fromOffset(96, 44),
		})
	end
	return fenetre
end

return Interface

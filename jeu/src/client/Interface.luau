-- Boîte à outils de l'écran. Toutes les attractions s'en servent ; trois couleurs et deux polices, celles de commun/Style.luau.
--   autocollant(parent, icone, mot, action, props?, court?) : un bouton, dessin et mot. Le mot suit bouton.Text ; « court » le remplace au doigt.
--     Il se place tout seul : mot au survol dans le menu, à côté du dessin à la souris et au pied d'une fenêtre, dessous au doigt.
--     icone : un nom de src/planches/cases.luau. Éteint : bouton.Interactable = false. Plus gros : attribut Taille (1,8 par exemple).
--   grille(parent, parLigne, lignes?) puis carte(grille, icone, nom, action, props?) : les choix d'une fenêtre, de 2 à 4 par ligne.
--     Attributs d'une carte : Detail (petite ligne : « 49 Robux », « Obtenu » ; « lignes » lui fait de la place), Choisi (elle devient jaune).
--     icone = "libre" : dessine toi-même dans carte.Carton.Dessin. nil : pas de dessin, le nom prend toute la carte. nom = "" : l'inverse.
--   question() rend l'étiquette collée en haut de l'écran et la rangée de ses boutons : écris etiquette.Text, puis Visible sur les deux.
--   fenetre(titre, fermee?, sortie?) : corps (il défile), pied (toujours visible), ouvrir, fermer, ouverte. Elle prend la hauteur de son contenu.
--     Attributs de cadre : Max (Vector2 : sa taille la plus grande, à la place), Entete (des pixels laissés libres au-dessus du corps).
--     Elle reste toujours entière dans l'écran, et à droite de la discussion de Roblox.
--   rangee(ordre, parent?) : trois boutons côte à côte au plus, que la croix de la manette commande. coin : en haut à droite, pour « Quitter ».
--   compteur(parent, icone, ordre) : un dessin et un nombre, à écrire dans l'étiquette rendue.
--   afficher(texte) : un message de 4 secondes, en haut de l'écran ; quand une fenêtre est ouverte, dedans, juste au-dessus de son pied.
--   texte, titre, pancarte, bandeau, liste, entourer : le reste. suivre(objet, f) : f(doigt, petit), puis à chaque fois que l'écran change.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Style = require(ReplicatedStorage.Commun.Style)
local Anim = require(script.Parent.Anim)
local Planches = require(script.Parent.Planches)
local Sons = require(script.Parent.Sons)

local Interface = {}
type Props = { [string]: any }

function Interface.couleur(nom: string): Color3
	return Color3.fromHex((Style :: any)[nom] or nom)
end
local PAPIER, ENCRE, VIF = Interface.couleur("papier"), Interface.couleur("encre"), Interface.couleur("vif")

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

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui = creer("ScreenGui", playerGui, {
	Name = "Fete",
	ResetOnSpawn = false,
	DisplayOrder = 10, -- au-dessus du manche tactile, qui sinon garde pour lui les touches du menu de gauche
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, -- créé par un script, c'est « Global » : une fenêtre cacherait son propre contenu
})
Interface.gui = gui

-- 1. L'écran du moment : commandé au doigt ou non, petit (un téléphone) ou non.
type Placer = (doigt: boolean, petit: boolean) -> ()
local suivis: { [Placer]: boolean } = {}
local function ecran(): (boolean, boolean)
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch, math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= 500
end

-- Appelle f(doigt, petit) maintenant, puis chaque fois que l'écran change ou que des dessins arrivent, tant que l'objet existe.
function Interface.suivre(objet: Instance, f: Placer)
	suivis[f] = true
	objet.Destroying:Connect(function()
		suivis[f] = nil
	end)
	f(ecran())
end
local function toutPlacer()
	for f in suivis do
		f(ecran())
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(toutPlacer)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(toutPlacer)
task.spawn(Planches.charger, toutPlacer)

-- 2. Habillage : tout est droit, l'ombre est nette.
-- Contours et ombres de grandes lettres, par exemple Style.enseigne(couleur) pour une enseigne.
function Interface.lettrer(label: TextLabel, lettres: any)
	for i, c in lettres.contours do
		creer("UIStroke", label, {
			Color = Interface.couleur(c.couleur),
			Thickness = c.trait,
			StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
			LineJoinMode = Enum.LineJoinMode.Bevel,
			ZIndex = #lettres.contours - i, -- le premier contour passe devant les suivants, plus larges
		})
	end
	local taille = if label.TextScaled then label.AbsoluteSize.Y else label.TextSize
	for i, o in lettres.ombres do
		creer("UIShadow", label, {
			Mode = Enum.ApplyShadowMode.Text,
			Color = Interface.couleur(o.couleur),
			Transparency = o.clair,
			BlurRadius = UDim.new(0, math.round(o.flou * taille)),
			Offset = UDim2.fromOffset(0, math.round(o.y * taille)),
			ZIndex = -i,
		})
	end
end

local function ombrer(objet: GuiObject, x: number, y: number, trait: number): UIShadow
	return creer("UIShadow", objet, {
		Color = ENCRE,
		Transparency = 0.4,
		BlurRadius = UDim.new(),
		Offset = UDim2.fromOffset(x, y),
		Spread = UDim2.fromOffset(trait, trait), -- l'ombre du bord avec celle du cadre
	})
end

-- Un bord droit autour d'un cadre.
function Interface.entourer(objet: GuiObject, tour: { bord: string, trait: number })
	creer("UIStroke", objet, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Interface.couleur(tour.bord),
		Thickness = tour.trait,
		LineJoinMode = Enum.LineJoinMode.Miter,
	})
end

-- À la manette, un gros cadre jaune et bleu nuit entoure le bouton choisi.
local choisi = creer("Frame", nil, { BackgroundTransparency = 1, Position = UDim2.fromOffset(-5, -5), Size = UDim2.new(1, 10, 1, 10) })
Interface.entourer(choisi, { bord = "vif", trait = 5 })
local autour = creer("Frame", choisi, { BackgroundTransparency = 1, Position = UDim2.fromOffset(-5, -5), Size = UDim2.new(1, 10, 1, 10) })
Interface.entourer(autour, { bord = "encre", trait = 3 })
playerGui.SelectionImageObject = choisi

-- 3. Textes
local function police(famille: string, graisse: string): Font
	return Font.new(famille, (Enum.FontWeight :: any)[graisse])
end
local policeTitre = police(Style.policeTitre, Style.graisseTitre)
local policeTexte = police(Style.policeTexte, Style.graisseTexte)

function Interface.texte(parent: Instance, contenu: string, props: Props?): TextLabel
	local p: Props = {
		FontFace = policeTexte,
		Text = contenu,
		TextColor3 = PAPIER,
		TextSize = 18,
		TextWrapped = true,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}
	for cle, valeur in props or {} do
		p[cle] = valeur
	end
	return creer("TextLabel", parent, p)
end

-- Coupe un texte en lignes de longueurs voisines, « lignes » au plus : Roblox laisserait son dernier mot tout seul.
local function couper(texte: string, lignes: number): string
	for large = math.ceil(#texte / lignes), #texte do
		local coupe = { "" }
		for mot in texte:gmatch("%S+") do
			local ligne = coupe[#coupe]
			if ligne ~= "" and #ligne + 1 + #mot > large then
				table.insert(coupe, mot)
			else
				coupe[#coupe] = if ligne == "" then mot else ligne .. " " .. mot
			end
		end
		if #coupe <= lignes then
			return table.concat(coupe, "\n")
		end
	end
	return texte
end
local function lignesPour(texte: string): number
	return math.ceil((utf8.len(texte) or #texte) / 24)
end
-- Une phrase par ligne si elles tiennent toutes : « C'est à toi ! », puis « Tu as 15 secondes. » Sinon, des lignes voisines, « max » au plus.
local function equilibrer(texte: string, max: number): string
	local uni = texte:gsub("%s+", " "):gsub(" ([?!:;»])", "\0%1"):gsub("« ", "«\0") -- ces espaces-là ne se coupent pas
	if lignesPour(uni) <= 1 then
		return (uni:gsub("\0", " "))
	end
	local phrases, besoin = uni:gsub("([%.!?]) ", "%1\n"):split("\n"), 0
	for i, phrase in phrases do
		besoin += lignesPour(phrase)
		phrases[i] = couper(phrase, lignesPour(phrase))
	end
	uni = if besoin <= max then table.concat(phrases, "\n") else couper(uni, math.min(lignesPour(uni), max))
	return (uni:gsub("\0", " "))
end

function Interface.titre(parent: Instance, contenu: string, props: Props?): TextLabel
	local p: Props = { FontFace = policeTitre, TextSize = 26 }
	for cle, valeur in props or {} do
		p[cle] = valeur
	end
	local titre = Interface.texte(parent, contenu, p)
	if titre.TextColor3 ~= ENCRE then -- clair : son contour bleu nuit le fait lire même par-dessus le décor
		Interface.lettrer(titre, { contours = { { couleur = "encre", trait = 0.1 } }, ombres = {} })
	end
	return titre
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

-- 4. Les boutons. Quatre états : normal, dessus (la souris ou la manette est dessus), appuye, desactive.
local actions: { [TextButton]: () -> () } = {} -- pour la croix de la manette, voir la fin du fichier
local cadres: { [Instance]: boolean } = {} -- les fenêtres

local function etatDe(bouton: TextButton): string
	if not bouton.Interactable then
		return "desactive"
	elseif bouton.GuiState == Enum.GuiState.Press then
		return "appuye"
	end
	-- Un doigt laisse parfois « Hover » derrière lui : le survol ne compte qu'à la souris.
	local souris = bouton.GuiState == Enum.GuiState.Hover and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	return if souris or GuiService.SelectedObject == bouton then "dessus" else "normal"
end

-- Un bouton vide. « peindre » lui donne l'aspect de son état, avec un mouvement, à chaque changement.
local function nouveauBouton(parent: Instance, mot: string, action: () -> (), props: Props?, peindre: (bouge: boolean) -> ()): TextButton
	local p: Props = {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = policeTitre,
		Text = mot,
		TextSize = 20,
		TextWrapped = true,
	}
	for cle, valeur in props or {} do
		p[cle] = valeur
	end
	local bouton = creer("TextButton", nil, p)
	creer("UISizeConstraint", bouton, { MinSize = Vector2.new(48, 48) }) -- la place d'un doigt, quoi que demande l'attraction
	bouton.Parent = parent
	local function changer()
		peindre(true)
	end
	bouton:GetPropertyChangedSignal("GuiState"):Connect(changer)
	bouton:GetPropertyChangedSignal("Interactable"):Connect(changer)
	bouton.SelectionGained:Connect(changer)
	bouton.SelectionLost:Connect(changer)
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

-- Va vers ces valeurs avec un petit rebond, ou tout de suite.
local enCours: { [Instance]: Tween } = {}
local function aller(objet: Instance, duree: number, buts: Props)
	if enCours[objet] then
		enCours[objet]:Cancel()
		enCours[objet] = nil
	end
	if duree > 0 then
		local mouvement = TweenService:Create(objet, TweenInfo.new(duree, Enum.EasingStyle.Back), buts)
		enCours[objet] = mouvement
		mouvement.Completed:Once(function()
			if enCours[objet] == mouvement then
				enCours[objet] = nil
			end
		end)
		mouvement:Play()
	else
		for cle, valeur in buts do
			(objet :: any)[cle] = valeur
		end
	end
end
local function duree(etat: string, bouge: boolean): number
	return if not bouge or Anim.reduites() then 0 elseif etat == "appuye" then 0.05 else 0.16
end

-- Une case d'une planche, au milieu de son cadre
local function image(parent: Instance, x: number, y: number, l: number, h: number, props: Props?): ImageLabel
	local vue = creer("ImageLabel", nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ImageRectOffset = Vector2.new(x, y),
		ImageRectSize = Vector2.new(l, h),
	})
	for cle, valeur in props or {} do
		vue[cle] = valeur
	end
	vue.Parent = parent
	return vue
end
local OMBRE = { Name = "Ombre", ImageColor3 = ENCRE, ImageTransparency = 0.4, BackgroundColor3 = ENCRE }

-- Un dessin et son ombre. « penche » : sa penchée dans l'image ; il penche davantage quand on passe dessus.
-- Avec « libre », la place reste vide : l'écran y dessine lui-même.
local function nouveauDessin(parent: Instance, icone: string, penche: boolean): any
	local case = Planches.cases[icone] or assert(icone == "libre" and { 0, 0, 0 }, `dessin inconnu : {icone}`)
	local cadre = creer("Frame", parent, { Name = "Dessin", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 })
	local x, y = case[1] % 9 * 112, case[1] // 9 * 112
	local ombre: ImageLabel?, dessin: ImageLabel? = nil, nil
	if icone ~= "libre" then
		ombre, dessin = image(cadre, x, y, 112, 112, OMBRE), image(cadre, x, y, 112, 112)
	end
	local d = { echelle = creer("UIScale", cadre), taille = 0, centre = UDim2.new() }
	function d.poser(centre: UDim2, taille: number)
		d.centre, d.taille = centre, taille
		cadre.Size = UDim2.fromOffset(taille * 88 / 64, taille * 88 / 64) -- la case garde une marge autour du dessin
	end
	function d.peindre(etat: string, bouge: boolean, colle: boolean?) -- « colle » : posé sur du papier blanc, il n'a pas d'ombre
		local leve, simple, temps = etat == "dessus", Anim.reduites(), duree(etat, bouge)
		if ombre and dessin then
			local contenu = Planches.images[if leve then "normal" else etat] or Planches.images.normal or Content.none
			dessin.ImageContent, ombre.ImageContent = contenu, contenu
			ombre.Visible = (leve or etat == "normal") and not colle
			local loin = d.taille / 64
			aller(ombre, temps, { Position = UDim2.new(0.5, (if leve then 7 else 3) * loin, 0.5, (if leve then 10 else 4) * loin) })
		end
		aller(d.echelle, temps, { Scale = if simple then 1 elseif leve then 1.09 elseif etat == "appuye" then 0.92 else 1 })
		aller(cadre, temps, {
			Position = d.centre + (if leve and not simple then UDim2.fromOffset(-1, -5) else UDim2.new()),
			Rotation = if leve and penche and not simple then case[2] * 0.9 else 0,
		})
	end
	return d
end

-- Un mot sur sa bande de papier. « changer » est appelée quand la place qu'il prend change.
local function nouvelleBande(parent: Instance, changer: () -> ()): any
	local mesure = Interface.titre(parent, "", { -- jamais vu : il dit la largeur du mot, sans grossir au survol
		Name = "Mesure",
		AutomaticSize = Enum.AutomaticSize.XY,
		TextColor3 = ENCRE,
		TextTransparency = 1,
		TextWrapped = false,
	})
	local cadre = creer("Frame", parent, { Name = "Bande", BackgroundTransparency = 1 })
	local neuf = { ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(24, 24, 200, 88) } -- le bord garde son épaisseur, quelle que soit la largeur
	local ombre, papier = image(cadre, 336, 896, 224, 112, OMBRE), image(cadre, 336, 896, 224, 112, neuf)
	ombre.ScaleType, ombre.SliceCenter, ombre.Position = neuf.ScaleType, neuf.SliceCenter, UDim2.new(0.5, 2, 0.5, 2)
	Interface.entourer(papier, { bord = "papier", trait = 3 }) -- seulement sans les dessins
	local bord = papier:FindFirstChildOfClass("UIStroke") :: UIStroke
	local mot = Interface.titre(cadre, "", { Name = "Mot", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(1, 1), TextColor3 = ENCRE, TextWrapped = false })
	local b = { cadre = cadre, echelle = creer("UIScale", cadre), place = UDim2.new() }

	-- La largeur du mot en lettres de « corps » pixels, comme dans la maquette. Roblox règle la hauteur de ligne (1,064 fois plus
	-- pour Bangers), et n'écarte pas les lettres : 5 % de plus leur rend la même largeur.
	function b.ecrire(contenu: string, corps: number): number
		mesure.Text, mot.Text = contenu, contenu
		mesure.TextSize = math.round(corps * 1.12 - 1)
		mot.TextSize = mesure.TextSize
		return if mesure.AbsoluteSize.X > 0 then mesure.AbsoluteSize.X else (utf8.len(contenu) or 0) * corps * 0.42
	end
	-- Le milieu du mot est en (x, y) ; la bande le dépasse de tant de pixels en haut, à droite, en bas et à gauche.
	function b.poser(x: number, y: number, large: number, corps: number, haut: number, droite: number, bas: number, gauche: number)
		local l, h, ancre = large + gauche + droite, corps + haut + bas, cadre.AnchorPoint
		b.place = UDim2.fromOffset(x - large / 2 - gauche + ancre.X * l, y - corps / 2 - haut + ancre.Y * h)
		cadre.Size = UDim2.fromOffset(l, h)
		mot.Position = UDim2.new(0.5, (gauche - droite) / 2, 0.5, (haut - bas) / 2)
		local trait = math.max(3, 0.18 * corps)
		papier.SliceScale, ombre.SliceScale, bord.Thickness = trait / 12, trait / 12, trait
	end
	function b.peindre(etat: string)
		local contenu = Planches.images[if etat == "dessus" then "normal" else etat] or Planches.images.normal
		local clair = etat == "normal" or etat == "dessus"
		papier.ImageContent, ombre.ImageContent = contenu or Content.none, contenu or Content.none
		papier.BackgroundColor3 = if etat == "appuye" then ENCRE elseif clair then VIF else PAPIER
		papier.BackgroundTransparency = if contenu then 1 elseif etat == "desactive" then 0.14 else 0
		ombre.BackgroundTransparency = if contenu then 1 else 0.4
		ombre.Visible, bord.Enabled = clair, clair and contenu == nil
		mot.TextColor3 = if etat == "appuye" then VIF else ENCRE
	end
	mesure:GetPropertyChangedSignal("AbsoluteSize"):Connect(changer)
	return b
end

function Interface.autocollant(parent: Instance, icone: string, mot: string, action: () -> (), props: Props?, court: string?): TextButton
	local zone = parent -- le menu, une fenêtre… : ce qui le contient tout en haut
	while zone.Parent and zone.Parent ~= gui do
		zone = zone.Parent
	end
	local menu, pied, croix = zone == Interface.menu, cadres[zone], cadres[parent]
	local droit = parent:IsA("ScrollingFrame") or parent:FindFirstAncestorWhichIsA("ScrollingFrame") ~= nil -- penché, il ne serait plus coupé au bord de la liste
	local place = "" -- où va le mot : « cote » du dessin, « dessous », « loin » (à droite du menu, au survol) ou « aucun »
	local bouton: TextButton, dessin: any, bande: any = nil :: any, nil, nil

	local function peindre(bouge: boolean)
		local etat, simple = etatDe(bouton), Anim.reduites()
		local leve, temps = etat == "dessus" and not simple, duree(etat, bouge)
		dessin.peindre(etat, bouge)
		bande.peindre(etat)
		local avant = bande.cadre.Visible
		bande.cadre.Visible = place == "cote" or place == "dessous" or (place == "loin" and (etat == "dessus" or (avant and etat == "appuye")))
		if place == "loin" and temps > 0 and bande.cadre.Visible and not avant then
			bande.echelle.Scale = 0.6 -- le mot sort de la grille
		end
		local pente = if droit or etat == "appuye" then 0 elseif place == "loin" then -3 else Planches.cases[icone][3]
		local soulevee = leve and place ~= "loin"
		aller(bande.echelle, temps, { Scale = if soulevee then 1.05 else 1 })
		aller(bande.cadre, temps, {
			Position = bande.place + UDim2.fromOffset(0, if soulevee then -3 else 0),
			Rotation = if soulevee then pente * 1.6 else pente,
		})
	end

	-- Les nombres viennent de la maquette choisie : à la souris sur un grand écran, au doigt sur un téléphone. k les réduit ou les agrandit.
	local function poser(doigt: boolean, petit: boolean)
		local pret = Planches.images.normal ~= nil
		place = if croix and pret then "aucun" elseif menu and pret and not doigt then "loin" elseif menu or (doigt and not pied) then "dessous" else "cote"
		local k = if place == "dessous" then (if petit then 1 else 1.35) elseif petit then 0.66 elseif pied then 0.83 else 1
		k *= bouton:GetAttribute("Taille") or 1
		local corps = k * (if place == "dessous" then 13 elseif place == "loin" then 27 else 28)
		local large = bande.ecrire(if court and place == "dessous" then court else bouton.Text, corps)
		bande.cadre.AnchorPoint = Vector2.new(if place == "loin" then 0 else 0.5, 0.5)
		bande.cadre.ZIndex = if place == "cote" then 1 else 3
		local l, h
		if place == "cote" then
			l, h = 93 * k + large, 72 * k
			dessin.poser(UDim2.fromOffset(38 * k, 36 * k), 76 * k)
			bande.poser(85 * k + large / 2, 36 * k, large, corps, 9 * k, 12 * k, 6 * k, 24 * k)
		elseif place == "dessous" then
			l, h = if menu then 72 * k else math.max(88 * k, large + 12), (if menu then 62 else 64) * k
			dessin.poser(UDim2.fromOffset(l / 2, 25 * k), 50 * k)
			bande.poser(l / 2, h - 10 * k, large, corps, 6 * k, 8 * k, 4 * k, 8 * k)
		else
			l, h = 76 * k, 76 * k
			dessin.poser(UDim2.fromOffset(38 * k, 38 * k), 78 * k)
			local apres = if bouton.LayoutOrder % 2 == 1 then 88 * k else 0 -- dans la colonne de gauche, le mot passe après celle de droite
			bande.poser(l + apres + 30 * k + large / 2, 38 * k, large, corps, 8 * k, 12 * k, 6 * k, 10 * k)
		end
		bouton.Size = UDim2.fromOffset(l, h)
		if menu then -- deux colonnes
			local colonne, ligne = 1 - bouton.LayoutOrder % 2, (bouton.LayoutOrder - 1) // 2
			local jourX, jourY = (if place == "loin" then 12 else 4) * k, (if place == "loin" then 12 else 8) * k
			bouton.Position = UDim2.fromOffset(colonne * (l + jourX), ligne * (h + jourY) + jourY - 4 * k)
		end
		peindre(false)
	end
	local function refaire()
		poser(ecran())
	end

	bouton = nouveauBouton(parent, mot, action, props, peindre)
	bouton.TextTransparency = 1 -- la bande montre le mot
	dessin = nouveauDessin(bouton, icone, not droit)
	bande = nouvelleBande(bouton, refaire)
	bouton:GetPropertyChangedSignal("Text"):Connect(refaire)
	bouton:GetAttributeChangedSignal("Taille"):Connect(refaire)
	Interface.suivre(bouton, poser)
	return bouton
end

-- Les choix d'une fenêtre : des cartes, « parLigne » par ligne. « lignes » : la place de leur petite ligne, 1 si on ne dit rien.
local JOUR = 10
local CARTES = { -- au téléphone ; au téléphone à deux par ligne, et sur un grand écran ; sur un grand écran à deux par ligne
	{ dessin = 50, nom = 20, place = 23, ligne = 15, bas = 5 },
	{ dessin = 82, nom = 28, place = 40, ligne = 18, bas = 8 },
	{ dessin = 104, nom = 36, place = 46, ligne = 20, bas = 12 },
}
local function tailleCarte(petit: boolean, grille: Instance): (typeof(CARTES[1]), number)
	local parLigne: number, lignes: number = grille:GetAttribute("ParLigne") or 4, grille:GetAttribute("Lignes") or 1
	local t = CARTES[(if petit then 1 else 2) + (if parLigne <= 2 then 1 else 0)]
	return t, lignes * math.ceil(t.ligne * 1.172) -- la hauteur de ligne de Roboto Condensed
end
function Interface.grille(parent: Instance, parLigne: number, lignes: number?): Frame
	local grille = creer("Frame", parent, {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -20, 0, 0), -- à droite, la place de la barre de défilement
	})
	grille:SetAttribute("ParLigne", parLigne)
	grille:SetAttribute("Lignes", lignes)
	local cases = creer("UIGridLayout", grille, {
		CellPadding = UDim2.fromOffset(JOUR, JOUR),
		FillDirectionMaxCells = parLigne,
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	Interface.suivre(grille, function(_, petit)
		local t, place = tailleCarte(petit, grille)
		cases.CellSize = UDim2.new(1 / parLigne, -JOUR * (parLigne - 1) / parLigne - 0.5, 0, t.dessin + 13 + t.place + place + t.bas) -- 0,5 : un arrondi renverrait la dernière à la ligne
	end)
	return grille
end

-- Un carton droit à bord blanc : un gros dessin, un nom, une petite ligne. Sans dessin, le nom prend toute la place ; sans nom, le dessin.
function Interface.carte(parent: Instance, icone: string?, nom: string, action: () -> (), props: Props?): TextButton
	local bouton: TextButton, dessin: any = nil :: any, nil
	local carton: Frame, bord: UIStroke, echelle: UIScale, ombre: UIShadow, mot: TextLabel, limite: UITextSizeConstraint, detail: TextLabel

	local function peindre(bouge: boolean)
		local etat = etatDe(bouton)
		local leve, temps = etat == "dessus", duree(etat, bouge)
		local jaune = bouton:GetAttribute("Choisi") and etat ~= "desactive"
		if dessin then
			dessin.peindre(if leve then "normal" else etat, bouge, not jaune) -- c'est la carte qui se soulève
		end
		carton.BackgroundColor3 = if etat == "appuye" then ENCRE elseif jaune then VIF else PAPIER
		carton.BackgroundTransparency = if etat == "desactive" then 0.14 else 0
		bord.Color = if etat == "appuye" then ENCRE else PAPIER
		ombre.Enabled = leve or etat == "normal"
		mot.TextColor3 = if etat == "appuye" then VIF else ENCRE
		detail.TextColor3 = mot.TextColor3
		aller(ombre, temps, { Offset = if leve then UDim2.fromOffset(6, 8) else UDim2.fromOffset(3, 4) })
		aller(echelle, temps, { Scale = if etat == "appuye" and not Anim.reduites() then 0.96 else 1 })
		aller(carton, temps, { Position = UDim2.new(0.5, 0, 0.5, if leve and not Anim.reduites() then -3 else 0) })
	end
	local function poser(_, petit: boolean)
		local ligne = bouton:GetAttribute("Detail")
		local t, place = tailleCarte(petit, parent)
		local haut, bas = if dessin then t.dessin + 13 else 8, if ligne then place + t.bas else t.bas
		if dessin and bouton.Text == "" then -- seul, il remplit la carte
			dessin.poser(UDim2.fromScale(0.5, 0.5), math.max(0, math.min(bouton.AbsoluteSize.X, bouton.AbsoluteSize.Y) - 14))
		elseif dessin then
			dessin.poser(UDim2.new(0.5, 0, 0, t.dessin / 2 + 10), t.dessin)
		end
		mot.Text = bouton.Text
		mot.Position, mot.Size = UDim2.fromOffset(13, haut), UDim2.new(1, -26, 1, -haut - bas)
		limite.MaxTextSize = t.nom
		detail.Text = if ligne then equilibrer(ligne, parent:GetAttribute("Lignes") or 1) else ""
		detail.Position, detail.Size = UDim2.new(0, 8, 1, -bas), UDim2.new(1, -16, 0, place)
		detail.TextSize = t.ligne
		peindre(false)
	end

	bouton = nouveauBouton(parent, nom, action, props, peindre)
	bouton.TextTransparency = 1
	carton = creer("Frame", bouton, { Name = "Carton", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 })
	bord = creer("UIStroke", carton, { BorderStrokePosition = Enum.BorderStrokePosition.Inner, LineJoinMode = Enum.LineJoinMode.Miter, Thickness = 4 })
	echelle, ombre = creer("UIScale", carton), ombrer(carton, 3, 4, 0)
	dessin = if icone then nouveauDessin(carton, icone, false) else nil -- jamais penché : la liste ne le couperait plus à son bord
	mot = Interface.titre(carton, "", { Name = "Mot", TextColor3 = ENCRE, TextScaled = true })
	limite = creer("UITextSizeConstraint", mot, { MinTextSize = 13 })
	detail = Interface.texte(carton, "", { Name = "Ligne" })
	Interface.suivre(bouton, poser)
	local function refaire()
		poser(ecran())
	end
	bouton:GetPropertyChangedSignal("Text"):Connect(refaire)
	bouton:GetPropertyChangedSignal("AbsoluteSize"):Connect(refaire)
	bouton:GetAttributeChangedSignal("Detail"):Connect(refaire)
	bouton:GetAttributeChangedSignal("Choisi"):Connect(refaire)
	return bouton
end

-- Bouton provisoire des écrans pas encore refaits : tout en texte, droit, jaune (« fort », le principal) ou blanc.
function Interface.bouton(parent: Instance, contenu: string, fort: boolean, action: () -> (), props: Props?): TextButton
	local p: Props = { BackgroundColor3 = if fort then VIF else PAPIER, BackgroundTransparency = 0, FontFace = policeTexte, Size = UDim2.fromOffset(150, 48), TextColor3 = ENCRE, TextSize = 18 }
	for cle, valeur in props or {} do
		p[cle] = valeur
	end
	local bouton: TextButton, ombre: UIShadow = nil :: any, nil :: any
	bouton = nouveauBouton(parent, contenu, action, p, function()
		ombre.Enabled = etatDe(bouton) ~= "appuye"
	end)
	Interface.entourer(bouton, { bord = "encre", trait = 3 })
	ombre = ombrer(bouton, 3, 4, 3)
	return bouton
end

-- Un dessin et un nombre découpé dans du papier. Écris le nombre dans l'étiquette rendue.
function Interface.compteur(parent: Instance, icone: string, ordre: number): TextLabel
	local ligne = creer("Frame", parent, { LayoutOrder = ordre, BackgroundTransparency = 1 })
	local dessin = nouveauDessin(ligne, icone, false)
	local function chiffres(clair: number, fond: string): TextLabel
		local etiquette = Interface.titre(ligne, "", { TextColor3 = ENCRE, TextTransparency = clair, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left })
		Interface.lettrer(etiquette, { contours = { { couleur = fond, trait = 0.16 } }, ombres = {} })
		;(etiquette:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = clair
		return etiquette
	end
	local ombre, nombre = chiffres(0.4, "encre"), chiffres(0, "papier")
	nombre:GetPropertyChangedSignal("Text"):Connect(function()
		ombre.Text = nombre.Text
	end)
	Interface.suivre(ligne, function(_, petit)
		local cote, haut = if petit then 31 else 48, if petit then 28 else 44
		ligne.Size = UDim2.fromOffset(cote + 120, haut)
		dessin.poser(UDim2.fromOffset(cote / 2, haut / 2), cote)
		dessin.peindre("normal", false)
		nombre.TextSize = if petit then 27 else 40
		ombre.TextSize = nombre.TextSize
		nombre.Position, nombre.Size = UDim2.fromOffset(cote + 7, 0), UDim2.new(1, -cote - 7, 1, 0)
		ombre.Size = nombre.Size
		ombre.Position = nombre.Position + UDim2.fromOffset(if petit then 2 else 3, if petit then 3 else 4)
	end)
	return nombre
end

-- 5. Les zones de l'écran. À gauche : le menu. En haut : ce qu'on lit. En bas, entre le manche et le saut : ce qu'on touche.
-- Le coin en haut à droite : « Quitter ».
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
Interface.menu = zone("Menu", Vector2.new(0, 0), UDim2.new(), { HorizontalAlignment = Enum.HorizontalAlignment.Left })
Interface.haut = zone("Haut", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 12))
Interface.haut.ZIndex = 6 -- sur téléphone, une fenêtre ouverte couvre cette zone : le message doit passer devant
Interface.coin = zone("Coin", Vector2.new(1, 0), UDim2.new(1, -12, 0, 12))
Interface.bas = zone("Bas", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16), { VerticalAlignment = Enum.VerticalAlignment.Bottom })
local bandeaux = creer("Frame", Interface.haut, { -- sous le message
	LayoutOrder = 1,
	AutomaticSize = Enum.AutomaticSize.XY,
	Size = UDim2.new(),
	BackgroundTransparency = 1,
})
Interface.liste(bandeaux, false)

-- Au doigt, le menu est juste sous les boutons de Roblox, et le manche dessous. Sinon, il est sous la discussion, et toujours entier.
local function placerMenu()
	local _, petit = ecran()
	local fin = 0
	for _, classe in { "ChatWindowConfiguration", "ChatInputBarConfiguration" } do
		local d = TextChatService:FindFirstChildOfClass(classe) :: any
		fin = math.max(fin, if d then d.AbsolutePosition.Y + d.AbsoluteSize.Y else 0)
	end
	local y = math.min(if fin > 0 then fin + 12 else 400, gui.AbsoluteSize.Y - Interface.menu.AbsoluteSize.Y - 12)
	Interface.menu.Position = UDim2.fromOffset(if petit then 12 else 24, if petit then 4 else math.max(4, y))
	;(Interface.menu:FindFirstChildOfClass("UIListLayout") :: UIListLayout).Padding = UDim.new(0, if petit then 4 else 8)
end
Interface.suivre(Interface.menu, placerMenu)
Interface.menu:GetPropertyChangedSignal("AbsoluteSize"):Connect(placerMenu)
for _, classe in { "ChatWindowConfiguration", "ChatInputBarConfiguration" } do
	local d = TextChatService:FindFirstChildOfClass(classe)
	if d then
		d:GetPropertyChangedSignal("AbsoluteSize"):Connect(placerMenu)
	end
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
		BackgroundColor3 = ENCRE,
		BackgroundTransparency = 0,
	})
	Interface.entourer(pancarte, { bord = "papier", trait = 3 })
	ombrer(pancarte, 3, 4, 3)
	creer("UISizeConstraint", pancarte, { MaxSize = Vector2.new(340, 90) }) -- plus large, elle toucherait le menu sur un petit téléphone
	creer("UIPadding", pancarte, {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
	})
	for cle, valeur in props or {} do
		(pancarte :: any)[cle] = valeur
	end
	return pancarte
end

-- La même en haut de l'écran, cachée au départ : score, temps restant…
function Interface.bandeau(ordre: number, props: Props?): TextLabel
	local p = table.clone(props or {})
	p.LayoutOrder = ordre
	p.Visible = p.Visible == true
	return Interface.pancarte(if ordre > 0 then bandeaux else Interface.haut, "", p)
end

-- Des boutons côte à côte. Leurs dessins débordent un peu : il leur faut de l'air. « serre » : l'écart au téléphone, 14 si on ne dit rien.
local function aligner(cadre: Frame, serre: number?)
	local liste = Interface.liste(cadre, true, { VerticalAlignment = Enum.VerticalAlignment.Center })
	Interface.suivre(cadre, function(_, petit)
		liste.Padding = UDim.new(0, if petit then serre or 14 else 22)
	end)
end

-- Une rangée de boutons, cachée au départ, en bas de l'écran si « parent » est vide.
-- Trois boutons au plus : au-delà, ça déborde sur téléphone, et la croix de la manette n'a plus assez de branches.
local rangees: { Frame } = {}
function Interface.rangee(ordre: number, parent: Instance?, serre: number?): Frame
	local rangee = creer("Frame", parent or Interface.bas, {
		LayoutOrder = ordre,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.new(),
		BackgroundTransparency = 1,
		Visible = false,
	})
	aligner(rangee, serre)
	table.insert(rangees, rangee)
	rangee.Destroying:Connect(function()
		table.remove(rangees, table.find(rangees, rangee))
	end)
	return rangee
end

-- 6. La question : une étiquette collée en haut de l'écran, à droite des boutons de Roblox, et ses boutons à côté.
local function depart(barre: boolean): number -- le premier pixel libre à gauche : après la discussion, ou après les boutons de Roblox
	local _, petit = ecran()
	local d = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration") :: any
	local discussion = if d and not petit and d.AbsoluteSize.X > 0 then d.AbsolutePosition.X + d.AbsoluteSize.X else 0
	return math.max(discussion, if barre then GuiService.TopbarInset.Min.X else 0) + 8
end
local questions = creer("Frame", Interface.haut, { LayoutOrder = -1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), BackgroundTransparency = 1 })
local posees: { { bloc: Frame, etiquette: TextLabel, rangee: Frame } } = {}
-- Une seule à la fois : la dernière posée cache les autres, qui reviennent quand elle s'en va. Les messages passent dessous.
local echelleQuestions = creer("UIScale", questions)
local function rangerQuestions()
	local vue: Frame? = nil
	for i = #posees, 1, -1 do
		local bloc = posees[i].bloc
		bloc.Visible = vue == nil and (posees[i].etiquette.Visible or posees[i].rangee.Visible)
		vue = if bloc.Visible then bloc else vue
	end
	local _, petit = ecran()
	local seVoit = vue ~= nil and questions.Visible
	local place, large, debut = if vue then vue.AbsoluteSize / echelleQuestions.Scale else Vector2.zero, gui.AbsoluteSize.X, depart(true)
	echelleQuestions.Scale = if place.X > 0 then math.clamp((large - debut - 12) / place.X, 0.6, 1) else 1
	place *= echelleQuestions.Scale
	local milieu, y = math.max(0, debut + place.X / 2 - large / 2), if not seVoit then 12 elseif petit then -49 else -30
	Interface.haut.Position = UDim2.new(0.5, if seVoit then milieu else 0, 0, y)
	-- Sur un petit téléphone, la question va jusqu'au coin : il descend.
	local serre = seVoit and large / 2 + milieu + place.X / 2 > large - Interface.coin.AbsoluteSize.X - 20
	Interface.coin.Position = UDim2.new(1, -12, 0, if serre then y + place.Y + 6 else 12)
	-- Sur PC, la liste des joueurs de Roblox couvre ce coin : elle laisse la place à « Quitter » et aux boutons d'une question.
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not seVoit and player:GetAttribute("Activite") == nil)
end
Interface.coin:GetPropertyChangedSignal("AbsoluteSize"):Connect(rangerQuestions)
player:GetAttributeChangedSignal("Activite"):Connect(rangerQuestions)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(rangerQuestions)

function Interface.question(): (TextLabel, Frame)
	local bloc = creer("Frame", questions, { Name = "Question", AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), BackgroundTransparency = 1, Visible = false })
	local colonnes = Interface.liste(bloc, true, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local place = creer("Frame", bloc, { BackgroundTransparency = 1, Visible = false })
	local papier = image(place, 0, 896, 336, 112, { BackgroundColor3 = PAPIER })
	local etiquette = Interface.titre(place, "", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		LineHeight = 1.15,
		TextColor3 = ENCRE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = false,
		ZIndex = 2,
	})
	local limite = creer("UITextSizeConstraint", etiquette, { MinTextSize = 15 })
	local rangee = Interface.rangee(1, bloc, 6)
	Interface.suivre(bloc, function(_, petit)
		local l, h = if petit then 244 else 388, if petit then 78 else 112
		local contenu = Planches.images.normal
		place.Size = UDim2.fromOffset(l, h)
		papier.ImageContent, papier.BackgroundTransparency = contenu or Content.none, if contenu then 1 else 0
		papier.Position, papier.Size = UDim2.new(0.5, 2 * l / 388, 0.5, 0), if contenu then UDim2.fromScale(405 / 388, 126 / 112) else UDim2.fromScale(1, 1)
		etiquette.Position, etiquette.Size = UDim2.new(0, if petit then 139 else 222, 0.5, 0), UDim2.fromOffset(if petit then 194 else 304, h - 16) -- à droite du coin décollé
		limite.MaxTextSize = if petit then 22 else 38
		colonnes.Padding = UDim.new(0, if petit then 18 else 22)
		rangerQuestions()
	end)
	etiquette:GetPropertyChangedSignal("Text"):Connect(function()
		etiquette.Text = equilibrer(etiquette.Text, 3)
	end)
	local fiche = { bloc = bloc, etiquette = etiquette, rangee = rangee }
	table.insert(posees, fiche)
	etiquette:GetPropertyChangedSignal("Visible"):Connect(function()
		place.Visible = etiquette.Visible
		rangerQuestions()
	end)
	rangee:GetPropertyChangedSignal("Visible"):Connect(rangerQuestions)
	bloc:GetPropertyChangedSignal("AbsoluteSize"):Connect(rangerQuestions)
	bloc.Destroying:Connect(function()
		table.remove(posees, table.find(posees, fiche))
		rangerQuestions()
	end)
	return etiquette, rangee
end

-- 7. Messages : le dernier reste 4 secondes. « discret » : sans son.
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

-- Sur un petit téléphone, une fenêtre couvre presque tout : on cache ce qui dépasserait. Le message entre dedans : en haut, il cacherait le titre.
local function degager(cadre: Frame?)
	local fenetreOuverte = cadre ~= nil
	message.Parent = if cadre then (cadre :: any).Message else Interface.haut
	;(message:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint).MaxSize = Vector2.new(if cadre then cadre.AbsoluteSize.X - 40 else 340, 90)
	Interface.coin.Visible = not cadre or cadre.AbsolutePosition.X + cadre.AbsoluteSize.X < Interface.coin.AbsolutePosition.X
	Interface.menu.Visible = not fenetreOuverte and player:GetAttribute("Activite") == nil
	Interface.bas.Visible, bandeaux.Visible, questions.Visible = not fenetreOuverte, not fenetreOuverte, not fenetreOuverte
	rangerQuestions()
end

-- 8. Fenêtres : une seule ouverte à la fois. Elles se ferment au doigt, à la souris, ou avec B à la manette.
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

-- « fermee » est appelée à chaque fermeture. Avec « sortie », pas de croix : l'attraction offre sa sortie dans le pied, et B fait pareil.
function Interface.fenetre(titre: string, fermee: (() -> ())?, sortie: (() -> ())?): Fenetre
	local cadre = creer("Frame", gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.86),
		BackgroundColor3 = ENCRE,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
		SelectionGroup = true,
	})
	cadres[cadre] = true
	for _, cote in { "Up", "Down", "Left", "Right" } do -- à la manette, on ne sort pas vers le menu caché derrière
		cadre["SelectionBehavior" .. cote] = Enum.SelectionBehavior.Stop
	end
	Interface.entourer(cadre, { bord = "papier", trait = 6 })
	ombrer(cadre, 6, 8, 6)
	creer("Frame", cadre, { Name = "Voile", BackgroundColor3 = PAPIER, BackgroundTransparency = 0.9, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0 }) -- sans lui, l'ombre des cartes ne se verrait pas sur la page
	local limite = creer("UISizeConstraint", cadre)
	local pied = creer("Frame", cadre, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -24, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	aligner(pied)
	local annonce = creer("Frame", cadre, { Name = "Message", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(1, -40, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 4 })
	Interface.liste(annonce, false)
	local corps = creer("ScrollingFrame", cadre, {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		SelectionOrder = 1, -- à la manette, d'abord un bouton du corps ou du pied ; « Fermer » en dernier
	})
	local bords = UDim.new(0, 8) -- le corps coupe ce qui dépasse : de la place pour l'ombre et le survol des cartes
	creer("UIPadding", corps, { PaddingTop = bords, PaddingBottom = bords, PaddingLeft = bords, PaddingRight = bords })
	local liste = Interface.liste(corps, false)

	-- Le titre, sur sa bande un peu de travers, à cheval sur le bord du haut ; la croix, à cheval sur le coin
	local bande: any, croix: TextButton? = nil, nil
	local function poser(_, petit: boolean)
		local corpsTitre, coin = if petit then 24 else 34, cadre.AbsolutePosition
		local gauche = if coin.Y < corpsTitre * 0.9 then math.max(36, 205 - coin.X) else 36 -- tout en haut de l'écran, à droite des boutons de Roblox
		if croix then -- entière, même si la fenêtre touche le bord de l'écran
			local bout = coin.X + cadre.AbsoluteSize.X + croix.AbsoluteSize.X / 2 + 9 -- 9 : sans les dessins, la bande du mot dépasse du bouton
			croix.Position = UDim2.new(1, -4 - math.max(0, bout - gui.AbsoluteSize.X), 0, 2)
		end
		local large = bande.ecrire(titre, corpsTitre)
		bande.poser(gauche + large / 2, 0, large, corpsTitre, corpsTitre * 0.38, corpsTitre * 0.45, corpsTitre * 0.24, corpsTitre * 0.45)
		bande.cadre.Position = bande.place
		bande.peindre("normal")
		local haut = (if petit then 20 else 28) + (cadre:GetAttribute("Entete") or 0)
		local bas, contenu = if pied.AbsoluteSize.Y > 0 then pied.AbsoluteSize.Y + 12 else 4, liste.AbsoluteContentSize.Y
		corps.Position = UDim2.fromOffset(4, haut)
		corps.Size = UDim2.new(1, -8, 1, -haut - bas)
		annonce.Position = UDim2.new(0.5, 0, 1, -bas - 6)
		-- Juste assez haute pour son contenu, à droite de la discussion de Roblox s'il y a la place, et toujours entière : 14 pixels pour son bord et son ombre.
		local max: Vector2 = cadre:GetAttribute("Max") or Vector2.new(800, if contenu > 0 then math.min(620, haut + contenu + 16 + bas) else 620)
		local place = gui.AbsoluteSize - Vector2.new(28, 28)
		if cadre.AnchorPoint.X == 0.5 then
			local debut = depart(false)
			local l = math.min(max.X, place.X, math.max(460, gui.AbsoluteSize.X - debut - 24))
			max = Vector2.new(l, max.Y)
			cadre.Position = UDim2.new(0.5, if petit then 0 else math.max(0, debut + l / 2 + 8 - gui.AbsoluteSize.X / 2), 0.5, 0)
		end
		limite.MaxSize = max:Min(place)
	end
	local function refaire()
		poser(ecran())
	end
	bande = nouvelleBande(cadre, refaire)
	bande.cadre.Rotation = -2
	bande.cadre.ZIndex = 2
	if not sortie then
		croix = Interface.autocollant(cadre, "fermer", "Fermer", Interface.fermer, { AnchorPoint = Vector2.new(0.5, 0.5), SelectionOrder = 2, ZIndex = 2 })
	end
	Interface.suivre(cadre, poser)
	local function refaireEtDegager()
		refaire()
		if cadre.Visible then
			degager(cadre)
		end
	end
	cadre:GetPropertyChangedSignal("AbsolutePosition"):Connect(refaireEtDegager)
	cadre:GetPropertyChangedSignal("AbsoluteSize"):Connect(refaireEtDegager)
	cadre:GetAttributeChangedSignal("Max"):Connect(refaire)
	pied:GetPropertyChangedSignal("AbsoluteSize"):Connect(refaire)
	liste:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refaire)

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
		degager(nil)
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
		degager(cadre)
		toucheB = sortie or fenetre.fermer
		if Interface.manette() then
			GuiService:Select(cadre)
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if ouverte ~= fenetre then
			return
		elseif not Interface.manette() then
			GuiService.SelectedObject = nil
		elseif not GuiService.SelectedObject then
			GuiService:Select(cadre)
		end
	end)
	cadre:GetPropertyChangedSignal("Visible"):Connect(function()
		for _, objet in cadre:GetDescendants() do
			if objet:IsA("TextButton") then
				objet.Modal = cadre.Visible -- à la première personne, Roblox retient la souris au milieu de l'écran : « Modal » la libère
			end
		end
	end)
	return fenetre
end

-- 9. À la manette, la croix appuie sur les boutons d'une rangée sans passer par la sélection : gauche, haut, droite.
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
			trouves[touche] = if boutons[k].Interactable then boutons[k] else nil -- un bouton éteint garde sa place : les autres ne changent pas de touche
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
			ZIndex = 4,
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

-- Pseudos au-dessus des têtes. Chaque appareil dessine les siens, avec le style que le serveur a publié.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local Commun = require(ReplicatedStorage.Commun.Pseudo)
local Interface = require(script.Parent.Interface)
local Lots = require(ReplicatedStorage.Commun.Lots)
local Roue = require(ReplicatedStorage.Commun.Roue)
local creer = Interface.creer
local moi = Players.LocalPlayer
local centreRoue = Workspace.Carte.Attractions.GrandeRoue.Centre :: BasePart

local Pseudo = {}

-- Réglages
local TAILLE = 0.8 -- studs : la hauteur du texte, comme s'il était posé au-dessus de la tête…
local MINI, MAXI = 18, 36 -- … mais jamais plus petit ni plus grand, en pixels : lisible sur téléphone, discret sur ordinateur
local LARGEUR = 10 -- un pseudo plus large que 10 fois sa hauteur rétrécit
local PRES, LOIN = 45, 60 -- studs : il s'efface en douceur entre les deux
local OR, BRUN = Color3.fromRGB(255, 205, 60), Color3.fromRGB(60, 35, 0) -- badge VIP
local CONTOUR = Color3.fromHex("0E0820")
local ABSENT, GRIS, LILAS = "AFK", Color3.fromHex("BDB9C9"), Color3.fromHex("DDD6FF") -- deuxième ligne : absent, ou titre gagné
local BULLE = 1.9 -- studs entre la bulle de discussion et sa place habituelle : la hauteur d'un nom et d'un titre

-- Les bulles et l'indicateur de voix de Roblox commencent au sommet de la tête : on les remonte juste au-dessus du pseudo.
local bulles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
if bulles then
	bulles.VerticalStudsOffset = BULLE
	bulles.LocalPlayerStudsOffset = Vector3.new(0, 1, 2)
end

local function cerner(texte: TextLabel): UIStroke
	return creer("UIStroke", texte, {
		Color = CONTOUR,
		StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, -- il rétrécit avec le texte
		Thickness = 0.09,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
end

-- 1. Un texte au style d'un joueur : au-dessus des têtes, et dans la fenêtre « Mon pseudo ».
function Pseudo.lettrer(parent: Instance, props: { [string]: any }): TextLabel
	local nom = creer("TextLabel", nil, { BackgroundTransparency = 1, TextWrapped = false })
	for cle, valeur in props do
		nom[cle] = valeur
	end
	cerner(nom)
	creer("UIGradient", nom)
	nom.Parent = parent
	return nom
end

function Pseudo.habiller(nom: TextLabel, police: number, couleur1: Color3, couleur2: Color3?)
	local degrade = nom:FindFirstChildOfClass("UIGradient") :: UIGradient
	nom.FontFace = Commun.POLICES[police].police
	nom.TextColor3 = if couleur2 then Color3.new(1, 1, 1) else couleur1
	degrade.Enabled = couleur2 ~= nil
	degrade.Color = ColorSequence.new(couleur1, couleur2 or couleur1)
end

-- Largeur du texte, pour des lettres de taille 1. D'abord à peu près, puis la vraie : la police doit être chargée, la réponse peut prendre un instant.
local function environ(texte: string): number
	return (utf8.len(texte) or #texte) * 0.6
end
function Pseudo.mesurer(texte: string, police: number): number
	local demande = creer("GetTextBoundsParams", nil, { Text = texte, Size = 100, Font = Commun.POLICES[police].police })
	local ok, taille = pcall(TextService.GetTextBoundsAsync, TextService, demande)
	return if ok then taille.X / 100 else environ(texte)
end

-- 2. Les étiquettes : une par joueur, gardée d'une apparition à l'autre.
type Etiquette = {
	gui: BillboardGui,
	nom: TextLabel,
	contour: UIStroke,
	vip: TextLabel?,
	ligne: TextLabel?, -- créée la première fois qu'elle sert
	texte: string?, -- ce qu'elle dit en ce moment ; vide : elle est cachée
	police: number, -- 0 : à habiller
	couleur1: Color3?,
	couleur2: Color3?,
	large: number, -- largeur du nom pour des lettres de taille 1
	corps: number, -- taille du moment, en pixels
	clair: number, -- 0 : bien visible, 1 : effacé
	vuA: number,
}
local etiquettes: { [Player]: Etiquette } = {}
local essaye: Commun.Style? = nil

-- Montre ce style au-dessus de ma tête, sur cet appareil seulement. Rien : le vrai revient.
function Pseudo.essayer(style: Commun.Style?)
	essaye = style
end

local function nouvelle(player: Player): Etiquette
	local gui = creer("BillboardGui", nil, {
		Name = player.Name,
		ResetOnSpawn = false,
		LightInfluence = 0, -- la nuit ne l'assombrit pas ; et sans lumière à lui, il ne fait pas de halo
		SizeOffset = Vector2.new(0, 0.5), -- posé par le bas : il ne descend jamais sur le visage
		StudsOffset = Vector3.new(0, 0.15, 1), -- 1 vers la caméra : devant les cheveux
		MaxDistance = LOIN,
		ClipsDescendants = false,
	})
	local nom = Pseudo.lettrer(gui, { Name = "Nom", Text = player.DisplayName })
	gui.Parent = moi:WaitForChild("PlayerGui")
	local e: Etiquette = { gui = gui, nom = nom, contour = nom:FindFirstChildOfClass("UIStroke") :: UIStroke, police = 0, large = 0, corps = 0, clair = 0, vuA = 0 }
	etiquettes[player] = e
	return e
end

local function petites(corps: number): number -- les lettres de la deuxième ligne
	return math.max(14, math.round(corps * 0.6))
end

-- Tout ce qui dépend de la taille : refait seulement quand elle change.
local function disposer(e: Etiquette)
	local echelle = Commun.POLICES[e.police].echelle
	local lettres = math.floor(e.corps * math.min(echelle, LARGEUR / e.large))
	local insigne = math.max(14, e.corps * 0.7) -- les lettres du badge
	local badge = if e.vip then math.round(insigne * 2.7) else 0
	local large, haut = math.ceil(e.large * lettres + lettres * 0.3) + badge, math.ceil(e.corps * 1.3)
	local petit = petites(e.corps)
	local large2, haut2 = 0, 0
	if e.texte then
		large2, haut2 = math.ceil((environ(e.texte) + 1) * petit), math.ceil(petit * 1.3)
	end
	local tout, y = math.max(large, large2), if e.texte == ABSENT then haut2 else 0 -- « AFK » au-dessus du nom, le titre en dessous
	local gauche = (tout - large) // 2
	e.gui.Size = UDim2.fromOffset(tout, haut + haut2)
	e.nom.Position, e.nom.Size = UDim2.fromOffset(gauche + badge, y), UDim2.fromOffset(large - badge, haut)
	e.nom.TextSize = lettres
	if e.ligne then
		e.ligne.Position, e.ligne.Size = UDim2.fromOffset(0, if y > 0 then 0 else haut), UDim2.new(1, 0, 0, haut2)
		e.ligne.TextSize = petit
	end
	if e.vip then
		e.vip.Position = UDim2.fromOffset(gauche, y + haut // 2)
		e.vip.Size = UDim2.fromOffset(math.round(insigne * 2.4), math.round(insigne * 1.2))
		e.vip.TextSize = math.round(insigne)
	end
end

local function habiller(e: Etiquette, police: number, couleur1: Color3, couleur2: Color3?)
	Pseudo.habiller(e.nom, police, couleur1, couleur2)
	local change = e.police ~= police
	e.police, e.couleur1, e.couleur2 = police, couleur1, couleur2
	if change then
		e.large = environ(e.nom.Text)
		disposer(e)
		task.spawn(function()
			local large = Pseudo.mesurer(e.nom.Text, police)
			if e.police == police and e.gui.Parent then
				e.large = large
				disposer(e)
			end
		end)
	end
end

local function badge(e: Etiquette, vip: boolean)
	if vip then
		local texte = Interface.texte(e.gui, "VIP", {
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = OR,
			BackgroundTransparency = e.clair,
			TextColor3 = BRUN,
			TextTransparency = e.clair,
		})
		creer("UICorner", texte, { CornerRadius = UDim.new(0.3, 0) })
		e.vip = texte
	elseif e.vip then
		e.vip:Destroy()
		e.vip = nil
	end
	e.nom.TextXAlignment = if vip then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	disposer(e)
end

-- « AFK » s'il est absent, sinon son titre. Jamais les deux : trois lignes monteraient jusqu'à la bulle de discussion.
local function deuxieme(player: Player): string?
	if player:GetAttribute("Absent") then
		return ABSENT
	end
	local lot = (player == moi and player:GetAttribute("Essai_Titre")) or player:GetAttribute("Titre")
	return if Lots.sorte(lot) then Lots.nom(lot :: string) else nil
end
local function ecrire(e: Etiquette, texte: string?)
	e.texte = texte
	if texte and not e.ligne then
		local neuve = Interface.texte(e.gui, "", { Name = "Ligne", TextTransparency = e.clair, TextWrapped = false })
		cerner(neuve).Transparency = e.clair
		e.ligne = neuve
	end
	if e.ligne then
		e.ligne.Visible, e.ligne.Text = texte ~= nil, texte or ""
		e.ligne.TextColor3 = if texte == ABSENT then GRIS else LILAS
	end
	disposer(e)
end

-- Du milieu de la tête au sommet du chapeau ou des cheveux. Ce qui tient au dos ou à la main ne compte pas.
local function sommet(perso: Model, tete: BasePart): number
	local haut = tete.Size.Y / 2
	for _, accessoire in perso:GetChildren() do
		local poignee = accessoire:IsA("Accessory") and accessoire:FindFirstChild("Handle")
		for _, attache in if poignee then poignee:GetChildren() else {} do
			local place = attache:IsA("Attachment") and tete:FindFirstChild(attache.Name)
			if not place then
				continue
			end
			local repere = (place :: Attachment).CFrame * attache.CFrame:Inverse() * poignee.CFrame:Inverse()
			for _, piece in accessoire:GetDescendants() do
				if piece:IsA("BasePart") then
					local c, t = repere * piece.CFrame, piece.Size
					haut = math.max(haut, c.Y + (math.abs(c.RightVector.Y) * t.X + math.abs(c.UpVector.Y) * t.Y + math.abs(c.LookVector.Y) * t.Z) / 2)
				end
			end
		end
	end
	return haut
end

-- Un accessoire du catalogue peut s'appeler « Head », lui aussi.
function Pseudo.tete(perso: Model): BasePart?
	for _, objet in perso:GetChildren() do
		if objet.Name == "Head" and objet:IsA("BasePart") then
			return objet
		end
	end
	return nil
end

-- 3. La seule boucle. Rien n'est écrit quand rien ne change : quarante pseudos immobiles ne coûtent presque rien.
function Pseudo.tour(maintenant: number)
	local camera = Workspace.CurrentCamera :: Camera
	local oeil = camera.CFrame.Position
	local stud = camera.ViewportSize.Y / 2 / math.tan(math.rad(camera.FieldOfView) / 2) -- pixels d'un stud vu à 1 stud
	for _, player in Players:GetPlayers() do
		local e = etiquettes[player]
		local perso = player.Character
		local tete = perso and Pseudo.tete(perso)
		local d = if tete then (tete.Position - oeil).Magnitude else math.huge
		local visible = d < LOIN and (tete :: BasePart).LocalTransparencyModifier < 0.5 -- une tête cachée (première personne, stand de tir) cache son nom
		if player == moi and visible then
			visible = d > 1.5 and camera.CameraType ~= Enum.CameraType.Scriptable -- caméra d'une activité : mon nom gênerait la vue
		end
		if e and e.gui.Enabled ~= visible then
			e.gui.Enabled = visible
		end
		if not visible or not perso or not tete then
			continue
		end
		e = e or nouvelle(player) -- créée la première fois qu'on voit la personne

		if e.gui.Adornee ~= tete then
			e.gui.Adornee = tete
			e.vuA = 0
		end
		if maintenant - e.vuA > 1 then -- l'apparence et les lots arrivent après le corps
			e.vuA = maintenant
			local dessus = Vector3.new(0, math.round(sommet(perso, tete) * 20) / 20, 0)
			if e.gui.StudsOffsetWorldSpace ~= dessus then
				e.gui.StudsOffsetWorldSpace = dessus
			end
		end
		local police, couleur1, couleur2 = Commun.lire(player)
		if player == moi and essaye then
			police, couleur1, couleur2 = essaye.police, essaye.couleur1, essaye.couleur2
		end
		local corps = math.round(math.clamp(TAILLE * stud / d, MINI, MAXI) / 2) * 2 -- par pas de 2 : sinon le texte serait recomposé à chaque pas
		if e.police ~= police or e.couleur1 ~= couleur1 or e.couleur2 ~= couleur2 then
			e.corps = corps
			habiller(e, police, couleur1, couleur2)
		end
		local vip = player:GetAttribute("Lot_VIP") == true and not player:GetAttribute("SansBadge") -- rangé dans « Mes récompenses »
		if (e.vip ~= nil) ~= vip then
			badge(e, vip)
		end
		if e.corps ~= corps then
			e.corps = corps
			disposer(e)
		end
		local texte = deuxieme(player)
		if texte ~= ABSENT and (corps + petites(corps)) * 1.3 > (0.85 + BULLE) * stud / d + 6 then
			texte = nil -- de loin, les lettres ne rétrécissent plus : le titre toucherait la bulle de discussion
		end
		if e.texte ~= texte then
			ecrire(e, texte)
		end
		local clair = math.round(math.clamp((d - PRES) / (LOIN - PRES), 0, 1) * 20) / 20
		if e.clair ~= clair then
			e.clair = clair
			e.nom.TextTransparency, e.contour.Transparency = clair, clair
			if e.vip then
				e.vip.TextTransparency, e.vip.BackgroundTransparency = clair, clair
			end
			if e.ligne then
				e.ligne.TextTransparency, (e.ligne :: any).UIStroke.Transparency = clair, clair
			end
		end
		-- Dans une cabine de la roue, le toit frôle la tête : le nom passe devant. Ailleurs, un mur le cache, comme la personne.
		local v = tete.Position - centreRoue.Position
		local aBord = math.abs(v.Z) < 8 and v.Magnitude < Roue.RAYON + 10
		if e.gui.AlwaysOnTop ~= aBord then
			e.gui.AlwaysOnTop = aBord
		end
	end
	for player, e in etiquettes do
		if not player.Parent then
			etiquettes[player] = nil
			e.gui:Destroy()
		end
	end
end
Anim.ajouter(Vector3.zero, Pseudo.tour, { lente = true, portee = math.huge })

-- Blaka vient de la boutique : si elle ne se charge pas, une autre police gothique la remplace.
task.spawn(function()
	local blaka = Commun.POLICES[Commun.BLAKA]
	if not pcall(TextService.GetFamilyInfoAsync, TextService, blaka.police.Family) then
		Commun.POLICES[Commun.BLAKA] = Commun.SECOURS
		for _, e in etiquettes do
			e.police = 0
		end
	end
end)

return Pseudo

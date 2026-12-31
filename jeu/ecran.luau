-- Lit ce qu'un joueur simulé a sous les yeux et en fait l'arbre que ecran.mjs dessine. Seulement ce qui est visible.
-- Un objet : { c = classe, n = nom, p = propriétés, e = enfants }. UDim2 = { sx, ox, sy, oy }, UDim = { s, o }, Vector2 = { x, y },
-- Color3 = "RRGGBB", Enum = "Nom", FontFace = { famille, graisse, style }, ColorSequence = { { temps, "RRGGBB" }, … },
-- NumberSequence = { { temps, valeur }, … }. Un BillboardGui porte aussi monde = { x, y, z }.
local rbx = require("@lune/roblox")

local CADRE = "Size Position AnchorPoint ZIndex LayoutOrder Rotation AutomaticSize SizeConstraint ClipsDescendants "
	.. "BackgroundColor3 BackgroundTransparency BorderSizePixel BorderColor3 "
local TEXTE = CADRE
	.. "Text TextColor3 TextTransparency TextSize FontFace TextScaled TextWrapped RichText TextXAlignment TextYAlignment "
	.. "TextTruncate LineHeight MaxVisibleGraphemes TextStrokeColor3 TextStrokeTransparency "
local IMAGE = CADRE .. "Image ImageContent ImageTransparency ImageColor3 ImageRectOffset ImageRectSize ScaleType SliceCenter SliceScale"
local PROPRIETES = {
	Frame = CADRE,
	TextLabel = TEXTE,
	TextButton = TEXTE,
	TextBox = TEXTE .. "PlaceholderText PlaceholderColor3",
	ImageLabel = IMAGE,
	ImageButton = IMAGE,
	ViewportFrame = CADRE .. "ImageTransparency",
	VideoFrame = CADRE,
	CanvasGroup = CADRE .. "GroupColor3 GroupTransparency",
	ScrollingFrame = CADRE
		.. "CanvasSize CanvasPosition AutomaticCanvasSize ScrollBarThickness ScrollBarImageColor3 ScrollBarImageTransparency "
		.. "ScrollingDirection ScrollingEnabled VerticalScrollBarInset HorizontalScrollBarInset",
	ScreenGui = "DisplayOrder IgnoreGuiInset ScreenInsets ZIndexBehavior",
	BillboardGui = "Size SizeOffset StudsOffset MaxDistance ZIndexBehavior ClipsDescendants",
	SurfaceGui = "ZIndexBehavior ClipsDescendants",
	UIListLayout = "FillDirection HorizontalAlignment VerticalAlignment SortOrder Padding Wraps HorizontalFlex VerticalFlex",
	UIGridLayout = "CellSize CellPadding FillDirection FillDirectionMaxCells StartCorner HorizontalAlignment VerticalAlignment SortOrder",
	UIPadding = "PaddingTop PaddingBottom PaddingLeft PaddingRight",
	UICorner = "CornerRadius",
	UIStroke = "ApplyStrokeMode Color Thickness Transparency LineJoinMode BorderStrokePosition BorderOffset StrokeSizingMode ZIndex",
	UIGradient = "Color Transparency Rotation Offset Type TileMode Scale",
	UIShadow = "Mode Color Transparency BlurRadius Offset Spread Inset ShowBehindParent ZIndex",
	UISizeConstraint = "MinSize MaxSize",
	UITextSizeConstraint = "MinTextSize MaxTextSize",
	UIAspectRatioConstraint = "AspectRatio AspectType DominantAxis",
	UIScale = "Scale",
	-- Pas dessinés : ecran.mjs le dira.
	UIPageLayout = "",
	UITableLayout = "",
	UIFlexItem = "",
	Path2D = "",
	Folder = "",
} :: { [string]: string }

local function indexer(objet: any, nom: string): any
	return objet[nom]
end
-- Lune refuse de lire une propriété qu'il ne connaît pas, ou que personne n'a remplie : ecran.mjs prend alors la valeur de Roblox.
local function lire(objet: any, nom: string): any
	local ok, valeur = pcall(indexer, objet, nom)
	return if ok then valeur else nil
end

local function convertir(v: any): any
	local genre = typeof(v)
	if genre == "number" then
		return math.clamp(math.round(v * 1e4) / 1e4, -1e9, 1e9)
	elseif genre == "Color3" then
		return v:ToHex()
	elseif genre == "EnumItem" or (genre == "table" and v.Name) then -- table : un Enum plus récent que Lune
		return v.Name
	elseif genre == "UDim" then
		return { v.Scale, v.Offset }
	elseif genre == "UDim2" then
		return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
	elseif genre == "Content" then
		return v.Uri -- « opaque://n » : une image faite par le jeu, gardée dans sim.images
	elseif genre == "Rect" then
		return { v.Min.X, v.Min.Y, v.Max.X, v.Max.Y }
	elseif genre == "Vector2" then
		return { convertir(v.X), convertir(v.Y) }
	elseif genre == "Vector3" then
		return { convertir(v.X), convertir(v.Y), convertir(v.Z) }
	elseif genre == "Font" then
		return { famille = v.Family:match("([^/]+)%.json$") or v.Family, graisse = v.Weight.Value, style = v.Style.Name }
	elseif genre == "ColorSequence" or genre == "NumberSequence" then
		local suite = {}
		for _, point in v.Keypoints do
			table.insert(suite, { point.Time, convertir(point.Value) })
		end
		return suite
	end
	return v
end

local Ecran = {} :: any -- « Ecran.vue » : filmer.luau y met de quoi numéroter chaque scène 3D posée dans l'interface

-- « ordre » reçoit chaque objet gardé, dans l'ordre de l'arbre.
local function noeud(objet: any, ordre: { any }): any
	local classe = lire(objet, "ClassName")
	if not PROPRIETES[classe] or lire(objet, "Visible") == false or lire(objet, "Enabled") == false then
		return nil
	end
	table.insert(ordre, objet)
	local p, enfants = {}, {}
	for nom in PROPRIETES[classe]:gmatch("%S+") do
		p[nom] = convertir(lire(objet, nom))
	end
	p.vue = if classe == "ViewportFrame" and Ecran.vue then Ecran.vue(objet) else nil
	-- L'ancienne propriété Font change FontFace dans Roblox, pas dans Lune.
	local ancienne = p.FontFace and p.FontFace.famille == "LegacyArial" and lire(objet, "Font")
	if ancienne then
		p.FontFace = convertir(rbx.Font.fromEnum(ancienne))
	end
	for _, enfant in objet:GetChildren() do
		table.insert(enfants, noeud(enfant, ordre))
	end
	return { c = classe, n = objet.Name, p = p, e = if #enfants > 0 then enfants else nil }
end

-- Les interfaces accrochées à une pièce du décor, avec cette pièce
local function accrochees(client: any, classe: string): { any }
	local t = {}
	for _, parent in { client.jeu.Workspace, client.joueur.PlayerGui } do
		for _, gui in parent:GetDescendants() do
			if gui.ClassName == classe then
				table.insert(t, { gui = gui, piece = lire(gui, "Adornee") or gui.Parent })
			end
		end
	end
	return t
end

-- Où est une pièce, une attache ou un modèle ; nil pour le reste
function Ecran.ou(objet: any): any
	if objet:IsA("Attachment") then
		return objet.Parent.CFrame * objet.Position
	end
	return if objet:IsA("BasePart") then objet.Position elseif objet:IsA("Model") then objet:GetPivot().Position else nil
end

-- L'écran d'un joueur, et la liste de ses objets dans l'ordre de l'arbre, pour rendre à chacun la taille calculée par ecran.mjs
function Ecran.interface(client: any): (any, { any })
	local joueur = client.joueur.PlayerGui
	local ordre, guis = { joueur }, {}
	for _, gui in joueur:GetChildren() do
		if gui.ClassName == "ScreenGui" then
			table.insert(guis, noeud(gui, ordre))
		end
	end
	for _, a in accrochees(client, "BillboardGui") do
		local place = Ecran.ou(a.piece)
		local n = place and noeud(a.gui, ordre)
		if n then
			n.monde = convertir(place + (lire(a.gui, "StudsOffsetWorldSpace") or rbx.Vector3.zero))
			table.insert(guis, n)
		end
	end
	local tactile = lire(client.jeu:GetService("GuiService"), "TouchControlsEnabled") -- faux : le jeu a caché le manche et le saut
	return { c = "PlayerGui", n = "PlayerGui", p = { TouchControlsEnabled = tactile }, e = if #guis > 0 then guis else nil }, ordre
end

-- Les écrans du décor : { gui, piece, face, largeurPx, hauteurPx, arbre }
function Ecran.surfaces(client: any): { any }
	local t = {}
	for _, a in accrochees(client, "SurfaceGui") do
		local arbre = a.piece:IsA("BasePart") and noeud(a.gui, {})
		if arbre and arbre.e then
			local s, face = a.piece.Size, a.gui.Face.Name
			local large = if face == "Left" or face == "Right" then s.Z else s.X
			local haut = if face == "Top" or face == "Bottom" then s.Z else s.Y
			local toile = a.gui.CanvasSize
			if a.gui.SizingMode.Name == "PixelsPerStud" then
				toile = rbx.Vector2.new(large, haut) * a.gui.PixelsPerStud
			end
			table.insert(t, { gui = a.gui, piece = a.piece, face = face, largeurPx = toile.X, hauteurPx = toile.Y, arbre = arbre })
		end
	end
	return t
end

return Ecran

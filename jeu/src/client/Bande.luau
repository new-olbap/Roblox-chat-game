-- La bande de photos, redessinée sur l'appareil d'après sa fiche : les fonds, les cadres, et les personnages copiés en 3D dans leurs poses.
-- Tout est en part de la hauteur : la même bande va d'un petit téléphone à un grand écran.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Photo = require(ReplicatedStorage.Commun.Photo)
local Interface = require(script.Parent.Interface)
local creer, couleur = Interface.creer, Interface.couleur

local Bande = {}
Bande.RAPPORT = 2.72 -- sa largeur, pour une hauteur de 1
local BORD = 0.07 -- l'épaisseur du cadre, pour une hauteur de 1

-- 1. Formes. Place du milieu et taille, en part du parent. Rien de tourné ne dépasse d'un bord : Roblox ne le couperait pas.
local function forme(parent: Instance, x: number, y: number, l: number, h: number, teinte: string, props: { [string]: any }?): Frame
	local f = creer("Frame", nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(l, h),
		BackgroundColor3 = couleur(teinte),
		BorderSizePixel = 0,
	})
	for cle, valeur in props or {} do
		f[cle] = valeur
	end
	f.Parent = parent
	return f
end
-- Celles-ci restent aussi larges que hautes : leur taille ne suit que la hauteur.
local function carre(parent: Instance, x: number, y: number, t: number, teinte: string, tourne: number?): Frame
	return forme(parent, x, y, t, t, teinte, { SizeConstraint = Enum.SizeConstraint.RelativeYY, Rotation = tourne or 0 })
end
local function rond(parent: Instance, x: number, y: number, t: number, teinte: string): Frame
	local r = carre(parent, x, y, t, teinte)
	creer("UICorner", r, { CornerRadius = UDim.new(1, 0) })
	return r
end
local function etoile(parent: Instance, x: number, y: number, t: number, teinte: string)
	carre(parent, x, y, t, teinte)
	carre(parent, x, y, t, teinte, 45)
end
local function nuage(parent: Instance, x: number, y: number, t: number)
	local boite = carre(parent, x, y, t, "FFFFFF")
	boite.BackgroundTransparency = 1
	creer("UICorner", forme(boite, 0.5, 0.62, 1, 0.26, "FFFFFF"), { CornerRadius = UDim.new(1, 0) })
	rond(boite, 0.3, 0.54, 0.34, "FFFFFF")
	rond(boite, 0.55, 0.45, 0.46, "FFFFFF")
	rond(boite, 0.76, 0.57, 0.28, "FFFFFF")
end
local function degrader(objet: Frame, haut: string, bas: string)
	objet.BackgroundColor3 = Color3.new(1, 1, 1)
	creer("UIGradient", objet, { Color = ColorSequence.new(couleur(haut), couleur(bas)), Rotation = 90 })
end
-- Des rayures nettes : un dégradé dont la couleur change d'un coup. Roblox accepte 20 repères, donc 10 rayures.
local function rayer(objet: Frame, une: string, deux: string, nombre: number, penche: number)
	local reperes = {}
	for i = 0, nombre - 1 do
		local teinte = couleur(if i % 2 == 0 then une else deux)
		table.insert(reperes, ColorSequenceKeypoint.new(if i == 0 then 0 else i / nombre + 0.001, teinte))
		table.insert(reperes, ColorSequenceKeypoint.new((i + 1) / nombre, teinte))
	end
	objet.BackgroundColor3 = Color3.new(1, 1, 1)
	creer("UIGradient", objet, { Color = ColorSequence.new(reperes), Rotation = penche })
end

-- 2. Les fonds, dans l'ordre de Photo.FONDS. Le hasard est toujours le même : la photo ne change pas d'un jour à l'autre.
local FETE = { "FF2F92", "FFC53D", "21B8E8", "8B5CFF", "3CCB7F" }
local FONDS: { (Frame) -> () } = {
	function(f)
		degrader(f, "17124F", "8A4FBF")
		rond(f, 0.8, 0.2, 0.25, "FFF3C4")
		rond(f, 0.77, 0.17, 0.06, "F1DFA0")
		rond(f, 0.84, 0.23, 0.045, "F1DFA0")
		rond(f, 0.78, 0.26, 0.03, "F1DFA0")
		local hasard = Random.new(4)
		for i = 1, 26 do
			local x, y = hasard:NextNumber(0.04, 0.96), hasard:NextNumber(0.04, 0.72)
			if math.abs(x - 0.8) + math.abs(y - 0.2) < 0.26 then
				continue -- la lune est là
			elseif i % 4 == 0 then
				etoile(f, x, y, 0.028, "FFE88A")
			else
				rond(f, x, y, hasard:NextNumber(0.01, 0.018), "FFFFFF")
			end
		end
	end,
	function(f)
		degrader(f, "2C1A73", "E8609F")
		local roue = carre(f, 0.5, 0.45, 0.84, "FFFFFF")
		roue.BackgroundTransparency = 1
		for i = 0, 3 do
			forme(roue, 0.5, 0.5, 0.86, 0.014, "9C7BE8", { Rotation = i * 45 })
		end
		for _, t in { 0.86, 0.5 } do
			local cercle = rond(roue, 0.5, 0.5, t, "FFFFFF")
			cercle.BackgroundTransparency = 1
			creer("UIStroke", cercle, { Color = couleur("C9B2FF"), Thickness = 0.02, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize })
		end
		for i = 0, 7 do
			local a = i * math.pi / 4
			rond(roue, 0.5 + 0.43 * math.sin(a), 0.5 - 0.43 * math.cos(a), 0.13, FETE[i % 4 + 1])
		end
		rond(roue, 0.5, 0.5, 0.1, "FFE88A")
		rayer(forme(f, 0.5, 0.95, 1, 0.1, "FFFFFF"), "FF5C94", "FFF6EA", 9, 0)
	end,
	function(f)
		rayer(f, "35C4EE", "8BE3FA", 9, 45)
	end,
	function(f)
		f.BackgroundColor3 = couleur("FFF1D2")
		local hasard = Random.new(11)
		for i = 1, 54 do
			local x, y, teinte = hasard:NextNumber(0.05, 0.95), hasard:NextNumber(0.05, 0.95), FETE[i % #FETE + 1]
			if i % 3 == 0 then
				rond(f, x, y, 0.035, teinte)
			else
				forme(f, x, y, 0.055, 0.022, teinte, { SizeConstraint = Enum.SizeConstraint.RelativeYY, Rotation = hasard:NextInteger(0, 179) })
			end
		end
	end,
	function(f)
		degrader(f, "45AEF5", "D3F1FF")
		rond(f, 0.13, 0.14, 0.3, "FFF0A6")
		rond(f, 0.13, 0.14, 0.22, "FFD84D")
		nuage(f, 0.72, 0.14, 0.42)
		nuage(f, 0.16, 0.45, 0.34)
		nuage(f, 0.9, 0.5, 0.36)
		nuage(f, 0.3, 0.9, 0.5)
		nuage(f, 0.82, 0.92, 0.56)
	end,
	function(f)
		degrader(f, "9FDBFF", "FFE3F3")
		for i, teinte in { "FF6B7E", "FFA64D", "FFE061", "66D98A", "4DB5F7", "9A7BF5" } do
			rond(f, 0.5, 0.98, 1.84 - i * 0.14, teinte)
		end
		degrader(rond(f, 0.5, 0.98, 0.86, "FFFFFF"), "C9ECFF", "FFE3F3")
		nuage(f, 0.08, 0.88, 0.62)
		nuage(f, 0.92, 0.88, 0.62)
	end,
}
function Bande.fond(parent: Instance, n: number): Frame
	local f = forme(parent, 0.5, 0.5, 1, 1, "FFFFFF", { Name = "Fond", ClipsDescendants = true })
	FONDS[n](f)
	return f
end

-- 3. Les cadres, dans l'ordre de Photo.CADRES : une couleur, et un motif posé à intervalles réguliers tout autour.
type Cadre = { teinte: string, motif: ((Frame, number, number, number) -> ())? }
local CADRES: { Cadre } = {
	{ teinte = "3B1F96", motif = function(b, x, y, i)
		etoile(b, x, y, 0.032, if i % 2 == 0 then "FFD84D" else "FFFFFF")
	end },
	{ teinte = "8E1650", motif = function(b, x, y)
		rond(b, x, y, 0.058, "C9567F")
		rond(b, x, y, 0.036, "FFEFB0")
	end },
	{ teinte = "FF4F79", motif = function(b, x, y)
		carre(b, x, y, BORD, "FFF6EA")
	end },
	{ teinte = "12A5BD", motif = function(b, x, y)
		rond(b, x, y, 0.034, "FFFFFF")
	end },
	{ teinte = "FFFFFF" },
}
local PAS = 0.17 -- entre deux motifs
function Bande.cadre(parent: Instance, n: number, rapport: number): Frame
	local boite = forme(parent, 0.5, 0.5, 1, 1, "FFFFFF", { Name = "Cadre", BackgroundTransparency = 1 })
	local large, c = 1 / rapport, CADRES[n]
	for _, b in { { 0.5, BORD / 2, 1, BORD }, { 0.5, 1 - BORD / 2, 1, BORD }, { BORD / 2 * large, 0.5, BORD * large, 1 }, { 1 - BORD / 2 * large, 0.5, BORD * large, 1 } } do
		forme(boite, b[1], b[2], b[3], b[4], c.teinte)
	end
	if c.motif then
		local nx, ny = math.round((rapport - BORD) / PAS), math.round((1 - BORD) / PAS)
		for i = 0, nx do
			local x = (BORD / 2 + (rapport - BORD) * i / nx) * large
			c.motif(boite, x, BORD / 2, i)
			c.motif(boite, x, 1 - BORD / 2, i)
		end
		for i = 1, ny - 1 do
			local y = BORD / 2 + (1 - BORD) * i / ny
			c.motif(boite, BORD / 2 * large, y, i)
			c.motif(boite, 1 - BORD / 2 * large, y, i)
		end
	end
	return boite
end

-- 4. Les personnages. En attendant le vrai, ou s'il ne vient pas : une silhouette de couleur.
local SILHOUETTE = {
	HumanoidRootPart = { 0, 3, 0, 2, 2, 1 },
	Torso = { 0, 3, 0, 2, 2, 1 },
	Head = { 0, 4.6, 0, 1.2, 1.2, 1.2 },
	["Right Arm"] = { 1.5, 3, 0, 0.9, 2, 0.9 },
	["Left Arm"] = { -1.5, 3, 0, 0.9, 2, 0.9 },
	["Right Leg"] = { 0.52, 1, 0, 0.94, 2, 0.94 },
	["Left Leg"] = { -0.52, 1, 0, 0.94, 2, 0.94 },
}
local function piece(parent: Instance, nom: string, taille: Vector3, cadre: CFrame, teinte: Color3, trans: number?): Part
	return creer("Part", parent, {
		Name = nom,
		Size = taille,
		CFrame = cadre,
		Color = teinte,
		Transparency = trans or 0,
		Material = Enum.Material.SmoothPlastic,
		Anchored = true,
	})
end
local function disque(parent: Instance, nom: string, cadre: CFrame, haut: number, large: number, teinte: Color3, trans: number?)
	piece(parent, nom, Vector3.new(haut, large, large), cadre * CFrame.Angles(0, 0, math.pi / 2), teinte, trans).Shape = Enum.PartType.Cylinder
end
local function silhouette(id: number): Model
	local modele = creer("Model", nil, { Name = "Silhouette" })
	for nom, m in SILHOUETTE do
		local teinte = Color3.fromHSV(id * 0.618 % 1, 0.45, 0.95)
		piece(modele, nom, Vector3.new(m[4], m[5], m[6]), CFrame.new(m[1], m[2], m[3]), teinte, if nom == "HumanoidRootPart" then 1 else 0)
	end
	return modele
end

-- Il ne reste que ce qui se voit : sans ses articulations ni ses scripts, chaque pièce va où on la pose.
local INUTILES = { "JointInstance", "WeldConstraint", "Constraint", "LuaSourceContainer", "LayerCollector", "Sound", "Light", "ParticleEmitter" }
local function preparer(modele: Model)
	for _, objet in modele:GetChildren() do
		if not (objet:IsA("BasePart") or objet:IsA("Accessory") or objet:IsA("Humanoid") or objet:IsA("CharacterAppearance")) then
			objet:Destroy() -- une crêpe à la main, par exemple
		end
	end
	for _, objet in modele:GetDescendants() do
		if objet:IsA("BasePart") then
			objet.Anchored, objet.LocalTransparencyModifier = true, 0
		elseif objet:IsA("Decal") then
			objet.LocalTransparencyModifier = 0 -- le visage aussi, caché à la première personne
		elseif objet:IsA("Humanoid") then
			objet:ClearAllChildren()
			objet.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- pas de pseudo au-dessus de la tête
			objet.RequiresNeck, objet.EvaluateStateMachine = false, false
		else
			for _, classe in INUTILES do
				if objet:IsA(classe) then
					objet:Destroy()
					break
				end
			end
		end
	end
end
-- S'il est là : une copie de lui. Sinon, Roblox le refabrique d'après son compte ; il faut attendre, et ça peut rater.
local function copier(id: number): Model?
	local joueur = Players:GetPlayerByUserId(id)
	local perso = joueur and joueur.Character
	local ok, modele = true, nil :: any
	if perso and perso:FindFirstChild("HumanoidRootPart") then
		local avant = perso.Archivable
		perso.Archivable = true -- faux sur un personnage de Roblox : Clone ne rendrait rien
		modele = perso:Clone()
		perso.Archivable = avant
	else
		ok, modele = pcall(function()
			return Players:CreateHumanoidModelFromUserIdAsync(id)
		end)
	end
	if not ok or not modele or not modele:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	preparer(modele)
	return modele
end

-- 5. La bande entière, dans un parent qui a déjà les bonnes proportions. Pour l'effacer : Destroy.
function Bande.montrer(parent: Instance, fiche: Photo.Fiche): Frame
	local large = 1 / Bande.RAPPORT
	local bande = forme(parent, 0.5, 0.5, 1, 1, "FFFAEE", { Name = "Bande" })
	Bande.cadre(bande, fiche.cadre, Bande.RAPPORT)
	local n, ecart = #fiche.qui, 0.035
	local cote = (Bande.RAPPORT - 2 * BORD - (Photo.PHOTOS + 1) * ecart) / Photo.PHOTOS
	local mondes = {}
	for k = 1, Photo.PHOTOS do
		local x = BORD + ecart + (k - 0.5) * cote + (k - 1) * ecart
		local photo = forme(bande, x * large, BORD + ecart + cote / 2, cote * large, cote, "FFFFFF", { Name = "Photo" .. k })
		Bande.fond(photo, fiche.fond)
		local vue = creer("ViewportFrame", photo, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 2,
			Ambient = Color3.fromRGB(175, 170, 190),
			LightColor = Color3.fromRGB(255, 244, 228),
			LightDirection = Vector3.new(0.4, -0.7, 1), -- de l'appareil photo vers les visages
		})
		local oeil, champ = Photo.viser(n)
		vue.CurrentCamera = creer("Camera", vue, { CFrame = oeil, FieldOfView = champ })
		mondes[k] = creer("WorldModel", vue)
	end
	local bas = 2 * ecart + BORD + cote
	local haut = 1 - bas - BORD - ecart / 2
	local function legende(texte: string, x: number, l: number, cote2: Enum.TextXAlignment, teinte: string)
		Interface.texte(bande, texte, {
			Position = UDim2.fromScale(x * large, bas),
			Size = UDim2.fromScale(l * large, haut),
			TextColor3 = couleur(teinte),
			TextScaled = true,
			TextXAlignment = cote2,
		})
	end
	local reste = Bande.RAPPORT - 2 * (BORD + ecart)
	legende(Photo.noms(fiche.qui), BORD + ecart, reste * 0.66, Enum.TextXAlignment.Left, "2B1B4B")
	legende(Photo.date(fiche.t), BORD + ecart + reste * 0.7, reste * 0.3, Enum.TextXAlignment.Right, "7A4B93")

	local places = Photo.places(n)
	for rang, q in fiche.qui do
		local function poser(modele: Model): { Model }
			local copies = {}
			for k, monde in mondes do
				copies[k] = modele:Clone()
				for objet, cadre in Photo.poser(copies[k], q.poses[k], k, rang) do
					objet.CFrame = places[rang] * cadre
				end
				copies[k].Parent = monde
			end
			return copies
		end
		local sol = places[rang]
		for _, monde in mondes do
			if sol.Y > 0 then -- au second rang, il est debout sur un podium de cirque
				disque(monde, "Podium", sol * CFrame.new(0, -sol.Y / 2 - 0.1, 0), sol.Y - 0.2, 2.5, couleur("8B5CFF"))
				disque(monde, "Podium", sol * CFrame.new(0, -0.1, 0), 0.2, 2.8, couleur("FFD84D"))
			end
			disque(monde, "Ombre", sol, 0.05, 1.9, Color3.new(), 0.65) -- elle reste au sol : on voit qu'il saute
		end
		local attente = poser(silhouette(q.id))
		task.spawn(function()
			local modele = copier(q.id)
			if modele and bande.Parent then
				for _, copie in attente do
					copie:Destroy()
				end
				poser(modele)
			end
		end)
	end
	return bande
end

return Bande

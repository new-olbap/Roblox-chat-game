-- Animations du décor, jouées seulement sur l'appareil du joueur.
-- Tout suit l'heure du serveur : chacun voit la même chose au même moment, sans rien envoyer sur le réseau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Carte = Workspace:WaitForChild("Carte")
local player = Players.LocalPlayer

local TOUR = 2 * math.pi
local PAS_LENT = 1 / 15 -- pour ce qui n'a pas besoin de chaque image

-- Va de 0 à 1 pendant la durée donnée, puis recommence.
local function cycle(maintenant: number, duree: number): number
	return (maintenant % duree) / duree
end

local function reduites(): boolean
	return player:GetAttribute("AnimReduites") == true
end

local function loin(point: Vector3): boolean
	return ((Workspace.CurrentCamera :: Camera).Focus.Position - point).Magnitude > Config.DISTANCE_ANIMATIONS
end

-- 1. Manèges. Un groupe bouge d'un bloc : la partie tournante, ou une cabine.
type Groupe = {
	modele: Instance,
	pieces: { { rang: number, cf: CFrame } },
	sieges: { { siege: Seat, cf: CFrame } },
	pivot: Vector3?, -- point d'accroche d'une cabine qui doit rester droite
	cote: number, -- position gauche-droite de la cabine à l'image d'avant
}
type Manege = {
	centre: CFrame,
	axeY: boolean,
	periode: number,
	parts: { BasePart },
	cadres: { CFrame },
	groupes: { Groupe },
	vuA: number,
}
local maneges: { Manege } = {}
local quais: { [Instance]: BasePart } = {} -- où redescend-on de chaque siège

for _, attraction in Carte:WaitForChild("Attractions"):GetChildren() do
	local m: Manege = {
		centre = (attraction:WaitForChild("Centre") :: BasePart).CFrame,
		axeY = attraction:GetAttribute("AxeY") == true,
		periode = attraction:GetAttribute("Periode") :: number,
		parts = {},
		cadres = {},
		groupes = {},
		vuA = 0,
	}
	local quai = attraction:WaitForChild("Quai") :: BasePart
	local function ajouter(modele: Instance, pivot: Vector3?)
		local groupe: Groupe = { modele = modele, pieces = {}, sieges = {}, pivot = pivot, cote = 0 }
		for _, objet in modele:GetDescendants() do
			if objet:IsA("Seat") then
				quais[objet] = quai
				-- « Place » vient du serveur : un joueur qui descend peut entraîner son siège une demi-seconde.
				table.insert(groupe.sieges, { siege = objet, cf = objet:GetAttribute("Place") or objet.CFrame })
			elseif objet:IsA("BasePart") then
				objet.CastShadow = false -- une ombre qui bouge coûte cher sur téléphone
				table.insert(m.parts, objet)
				table.insert(m.cadres, objet.CFrame)
				table.insert(groupe.pieces, { rang = #m.parts, cf = objet.CFrame })
			end
		end
		table.insert(m.groupes, groupe)
	end
	ajouter(attraction:WaitForChild("Tourne"))
	for _, cabine in attraction:WaitForChild("Cabines"):GetChildren() do
		ajouter(cabine, if m.axeY then nil else (cabine:WaitForChild("Pivot") :: BasePart).Position)
	end
	table.insert(maneges, m)
end

-- 2. Grande roue : une vague de lumière fait le tour des ampoules.
local roue = Carte.Attractions.GrandeRoue
local centreRoue = roue.Centre :: BasePart
local ampoules: { { part: BasePart, rang: number, couleur: Color3, eteinte: Color3, allumee: Color3 } } = {}
for _, objet in roue.Tourne:GetDescendants() do
	if objet:IsA("BasePart") and objet.Name:match("^Ampoule") then
		local p = centreRoue.CFrame:PointToObjectSpace(objet.Position)
		table.insert(ampoules, {
			part = objet,
			rang = math.atan2(p.Y, p.X) / TOUR * 2, -- deux crêtes de lumière, face à face
			couleur = objet.Color,
			eteinte = objet.Color:Lerp(Color3.new(0, 0, 0), 0.75),
			allumee = objet.Color:Lerp(Color3.new(1, 1, 1), 0.35),
		})
	end
end

-- Chaque ampoule monte et descend en douceur en 3 s, très loin des 3 éclats par seconde interdits.
local function allumer(maintenant: number, calme: boolean)
	for _, a in ampoules do
		if calme then
			a.part.Color = a.couleur
		else
			local eclat = (1 + math.cos((cycle(maintenant, 3) - a.rang) * TOUR)) / 2
			a.part.Color = a.eteinte:Lerp(a.allumee, eclat * eclat)
		end
	end
end

task.spawn(function()
	while true do
		allumer(Workspace:GetServerTimeNow(), reduites() or loin(centreRoue.Position))
		task.wait(PAS_LENT)
	end
end)

-- 3. Grande roue : petit feu d'artifice au sommet, une gerbe toutes les 0,6 s. Trois derrière la roue,
-- puis deux côté fête : sinon, les passagers qui regardent la fête ne verraient pas leur feu d'artifice.
local gerbes: { ParticleEmitter } = {}
for _, g in {
	{ Vector3.new(-26, 39, -12), Color3.fromRGB(255, 47, 146) },
	{ Vector3.new(26, 39, -12), Color3.fromRGB(33, 212, 253) },
	{ Vector3.new(0, 56, -12), Color3.fromRGB(255, 225, 77) },
	{ Vector3.new(-36, 26, 22), Color3.fromRGB(33, 212, 253) },
	{ Vector3.new(36, 26, 22), Color3.fromRGB(255, 47, 146) },
} do
	local point = Instance.new("Attachment")
	point.Position = g[1]
	point.Parent = centreRoue
	local gerbe = Instance.new("ParticleEmitter")
	gerbe.Enabled = false
	gerbe.Color = ColorSequence.new(g[2])
	gerbe.LightEmission = 1
	gerbe.Brightness = 2
	gerbe.Size = NumberSequence.new(4.5, 0)
	gerbe.Lifetime = NumberRange.new(0.9, 1.4)
	gerbe.Speed = NumberRange.new(24, 30)
	gerbe.SpreadAngle = Vector2.new(180, 180)
	gerbe.Drag = 3
	gerbe.Acceleration = Vector3.new(0, -8, 0)
	gerbe.Parent = point
	table.insert(gerbes, gerbe)
end

local function feuArtifice()
	for i, gerbe in gerbes do
		task.delay((i - 1) * 0.6, gerbe.Emit, gerbe, 24)
	end
end

-- 4. Une image des manèges. Juste avant la caméra : après elle, elle suivrait le joueur assis
-- avec une image de retard, et la cabine tremblerait à l'écran.
local BALANCEMENT = math.rad(3)

RunService:BindToRenderStep("Animations", Enum.RenderPriority.Camera.Value - 1, function()
	local maintenant = Workspace:GetServerTimeNow()
	for _, m in maneges do
		-- De loin, on ne garde que la rotation, au ralenti : les passagers restent à leur vraie place.
		local simple = loin(m.centre.Position)
		local ecart = maintenant - m.vuA
		if simple and ecart < PAS_LENT then
			continue
		end
		m.vuA = maintenant
		simple = simple or reduites()

		local angle = cycle(maintenant, m.periode) * TOUR
		local rotation = if m.axeY then CFrame.Angles(0, angle, 0) else CFrame.Angles(0, 0, angle)
		local tour = m.centre * rotation * m.centre:Inverse()
		for i, groupe in m.groupes do
			local mouvement = tour
			if groupe.pivot then
				-- La cabine suit la roue mais reste droite, avec un léger balancement autour de son accroche.
				-- 8 s par aller-retour : entre 2,5 et 5 s, ça donne plus facilement mal au cœur.
				local accroche = tour * groupe.pivot
				local penche = if simple then 0 else BALANCEMENT * math.sin((cycle(maintenant, 8) + i * 0.38) * TOUR)
				mouvement = CFrame.new(accroche) * CFrame.Angles(0, 0, penche) * CFrame.new(-groupe.pivot)

				-- Elle passe au sommet quand elle change de côté dans la moitié haute.
				local p = m.centre:PointToObjectSpace(accroche)
				local auSommet = p.Y > 0 and groupe.cote > 0 and p.X <= 0 and ecart < 1
				groupe.cote = p.X
				if auSommet and not simple and (groupe.modele:GetAttribute("Passagers") or 0) >= 2 then
					feuArtifice()
				end
			end
			for _, piece in groupe.pieces do
				m.cadres[piece.rang] = mouvement * piece.cf
			end
			for _, s in groupe.sieges do
				s.siege.CFrame = mouvement * s.cf -- entraîne aussi le joueur assis
			end
		end
		Workspace:BulkMoveTo(m.parts, m.cadres, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- 5. Descente. L'appareil du joueur commande son personnage : c'est donc lui qui le repose sur le quai,
-- dès que le siège l'a lâché. Le serveur vérifie ensuite.
local function surPersonnage(perso: Model)
	local humanoid = perso:WaitForChild("Humanoid") :: Humanoid
	local dernier: BasePart? = nil
	humanoid.Seated:Connect(function(assis, siege)
		local quitte = dernier
		dernier = if assis then siege else nil
		local quai = quitte and quais[quitte]
		if assis or not quitte or not quai then
			return
		end
		local function tenu(): boolean
			local soudure = quitte:FindFirstChild("SeatWeld") :: Weld?
			return soudure ~= nil and soudure.Part1 ~= nil and soudure.Part1:IsDescendantOf(perso)
		end
		while tenu() do
			task.wait()
		end
		if perso.Parent and humanoid.Health > 0 then
			perso:PivotTo(quai.CFrame + Vector3.new(math.random(-4, 4), 4, 0))
		end
	end)
end
player.CharacterAdded:Connect(surPersonnage)
if player.Character then
	surPersonnage(player.Character)
end

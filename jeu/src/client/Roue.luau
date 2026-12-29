-- Grande roue : cabines droites qui se balancent, vague de lumière, feu d'artifice au sommet.
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local Maneges = require(script.Parent.Maneges)
local roue = Workspace.Carte.Attractions.GrandeRoue
local centre = roue.Centre :: BasePart
local TOUR = Anim.TOUR

-- 1. Une vague de lumière fait le tour des ampoules.
local ampoules: { { part: BasePart, rang: number, couleur: Color3, eteinte: Color3, allumee: Color3 } } = {}
for _, objet in roue.Tourne:GetDescendants() do
	if objet:IsA("BasePart") and objet.Name:match("^Ampoule") then
		local p = centre.CFrame:PointToObjectSpace(objet.Position)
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
Anim.ajouter(centre.Position, function(maintenant, simple)
	for _, a in ampoules do
		if simple then
			a.part.Color = a.couleur
		else
			local eclat = (1 + math.cos((Anim.cycle(maintenant, 3) - a.rang) * TOUR)) / 2
			a.part.Color = a.eteinte:Lerp(a.allumee, eclat * eclat)
		end
	end
end, { lente = true, deLoin = true })

-- 2. Petit feu d'artifice au sommet, une gerbe toutes les 0,6 s. Trois derrière la roue,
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
	point.Parent = centre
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

-- 3. La cabine suit la roue mais reste droite, avec un léger balancement autour de son accroche.
-- 8 s par aller-retour : entre 2,5 et 5 s, ça donne plus facilement mal au cœur.
local BALANCEMENT = math.rad(3)
local periode = roue:GetAttribute("Periode") :: number
local avant: { [Instance]: { x: number, heure: number } } = {} -- où était chaque cabine à l'image d'avant

Maneges.ajouter(roue, function(maintenant)
	return Anim.cycle(maintenant, periode) * TOUR
end, function(cabine, tour, maintenant, simple)
	local accroche = tour * cabine.pivot
	-- Elle passe au sommet quand elle change de côté dans la moitié haute.
	local p = centre.CFrame:PointToObjectSpace(accroche)
	local a = avant[cabine.modele]
	local auSommet = a ~= nil and p.Y > 0 and a.x > 0 and p.X <= 0 and maintenant - a.heure < 1
	avant[cabine.modele] = { x = p.X, heure = maintenant }
	if auSommet and not simple and (cabine.modele:GetAttribute("Passagers") or 0) >= 2 then
		feuArtifice()
	end
	local penche = if simple then 0 else BALANCEMENT * math.sin((Anim.cycle(maintenant, 8) + (cabine.rang + 1) * 0.38) * TOUR)
	return CFrame.new(accroche) * CFrame.Angles(0, 0, penche) * CFrame.new(-cabine.pivot)
end)

return nil

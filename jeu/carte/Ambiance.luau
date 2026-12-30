-- Nuit de fête : ciel violet foncé, brume, léger halo autour des néons, ballons. src/client/Ambiance.luau fait flotter les ballons.
local O = require("./outils")
local creer, hex = O.creer, O.hex
local CFrame, V, A = O.CFrame, O.V, O.A
local pi = math.pi

local lumieres = O.jeu:GetService("Lighting")
lumieres.ClockTime = 0
lumieres.Brightness = 1.2
lumieres.Ambient = hex("7C78B8")
lumieres.OutdoorAmbient = hex("8C8CC8") -- moins violet que le ciel : sinon l'herbe verte paraît noire
lumieres.GlobalShadows = true
lumieres.ExposureCompensation = 0.25
lumieres.FogEnd = 100000
lumieres.Technology = O.Enum.Technology.ShadowMap
-- Les deux réglages qui remplacent « Technology ». Seule la lune fait des ombres : aucune lampe de la fête n'en fait.
lumieres.LightingStyle = O.Enum.LightingStyle.Soft
lumieres.PrioritizeLightingQuality = true
creer("BloomEffect", lumieres, { Intensity = 0.35, Size = 20, Threshold = 2 })
creer("ColorCorrectionEffect", lumieres, { Saturation = 0.12, Contrast = 0.06 })
creer("Sky", lumieres, { StarCount = 1500, CelestialBodiesShown = true })
creer("Atmosphere", lumieres, { Density = 0.22, Color = hex("4B2A8C"), Decay = hex("1A0E45"), Glare = 0, Haze = 1.6, Offset = 0 })

local ambiance = O.lieu("Ambiance")
-- D'où vient la musique, et d'où partent les feux d'artifice.
O.P(ambiance, V(1, 1, 1), CFrame.new(0, 12, 0), O.BLANC, { nom = "Centre", trans = 1, fantome = true })

-- Quatre bouquets de trois ballons, chacun tenu par un petit poids : les deux côtés de l'entrée, les lots, le carrousel.
local ballons = O.modele("Ballons", ambiance)
local fantome = { fantome = true, ombre = false }
for b, q in { { -12, 33 }, { 12, 33 }, { 74.7, 48.4 }, { -66, -48 } } do
	local poids = CFrame.new(q[1], 0, q[2])
	O.pose("Poids", "Ambiance", poids)
	O.cyl(ambiance, 1.3, 0.9, poids * CFrame.new(0, 0.45, 0), O.DORE, fantome)
	for k = 0, 2 do
		local nom, couleur = "Ballon" .. 3 * b + k - 2, O.couleur(b + k)
		local ballon = O.modele(nom, ballons)
		-- Le bas de la ficelle, dans l'axe du ballon. Chacun penche de son côté, et n'a pas la même longueur de ficelle.
		local attache = poids * CFrame.new(0, 0.9, 0) * A(0, k / 3 * 2 * pi + b, 0) * A(0.2, 0, 0)
		ballon:SetAttribute("Attache", attache)
		O.pose("Ballon", "Ambiance/Ballons/" .. nom, attache, couleur, 1 + k * 0.08)
		local milieu = attache * CFrame.new(0, 7.2 * (1 + k * 0.08), 0)
		O.boule(ballon, 2.1, milieu, couleur, fantome)
		O.barre(ballon, attache.Position, milieu.Position, 0.08, O.BLANC, fantome)
	end
end

return function(carte)
	assert(carte.Ambiance.Centre and #carte.Ambiance.Ballons:GetChildren() == 12)
	for _, dossier in { carte.Ambiance.Ballons, carte.Place.Guirlandes } do
		for _, objet in dossier:GetChildren() do
			assert(objet:GetAttribute("Attache"), objet.Name)
		end
	end
end

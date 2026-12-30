-- Un exemplaire de chaque traînée et de chaque aura, et ce que l'Éclipse montre dans le ciel. Rangés sous le sol, loin des yeux :
-- chaque appareil en fait ses copies. Voir src/client/Parures.luau et src/client/Eclipse.luau.
local O = require("./outils")
local Config = require("../src/commun/Config") :: any
local V, CFrame, P = O.V, O.CFrame, O.P

local lieu = O.lieu("Parures")
local SOUS_SOL = -60

local function ranger(rang: number, nom: string, taille: any, couleur: any, options: any): any
	local modele, cadre = O.modele(nom, lieu), CFrame.new(rang * 12 - 80, SOUS_SOL, 0)
	P(modele, V(0.2, 0.2, 0.2), cadre, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
	options.nom, options.fantome, options.ombre = "Forme", true, false
	if options.forme == "Cylinder" then
		O.cyl(modele, taille.X, taille.Y, cadre, couleur, options)
	else
		P(modele, taille, cadre, couleur, options)
	end
	O.pose(nom, `Parures/{nom}`, cadre, couleur)
	return modele
end

for i, m in Config.MODELES.Trainee do
	ranger(i, "Trainee" .. m.cle, V(0.4, 0.4, 0.4), O.hex(m.couleurs[1]), { forme = "Ball" })
end
for i, m in Config.MODELES.Aura do -- à plat autour des pieds
	ranger(6 + i, "Aura" .. m.cle, V(4.4, 0.12, 4.4), O.hex(m.couleurs[1]), { forme = "Cylinder" })
end
-- L'Éclipse : la lune noire et sa couronne, un voile d'aurore, une étoile filante.
ranger(13, "EclipseLune", V(32, 32, 1), O.hex("1B1436"), {})
ranger(14, "EclipseVoile", V(170, 40, 1), O.hex("7FE0B8"), { neon = true })
ranger(15, "EclipseEtoile", V(0.6, 0.6, 14), O.hex("E6F0FF"), { neon = true })

return function(carte: any)
	for _, m in Config.MODELES.Trainee do
		assert(carte.Parures["Trainee" .. m.cle].Pivot, m.cle)
	end
	for _, m in Config.MODELES.Aura do
		assert(carte.Parures["Aura" .. m.cle].Pivot, m.cle)
	end
end

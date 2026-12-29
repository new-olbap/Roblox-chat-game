-- Le décor qui vit au vent : les guirlandes ondulent, les ballons flottent au bout de leur ficelle.
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local carte = Workspace.Carte
local TOUR = Anim.TOUR

-- 1. Chaque guirlande se balance autour de la ligne entre ses deux bouts : eux ne quittent jamais leurs lampadaires.
local BALANCEMENT = math.rad(10)
for _, guirlande in carte.Place.Guirlandes:GetChildren() do
	local milieu = guirlande:GetAttribute("Attache") :: CFrame
	local groupe = Anim.groupe(guirlande, milieu)
	local rang = math.atan2(milieu.X, milieu.Z) / TOUR
	Anim.ajouter(milieu.Position, function(maintenant, simple)
		-- Un aller-retour en 5 s, chacune un peu après sa voisine : le vent fait le tour de la place.
		local penche = if simple then 0 else BALANCEMENT * math.sin((Anim.cycle(maintenant, 5) - rang) * TOUR)
		Anim.placer(groupe, milieu * CFrame.Angles(0, 0, penche))
	end, { lente = true, portee = 60 })
end

-- 2. Les ballons penchent, tournent un peu, et s'écartent de celui qui passe dessous.
local FICELLE = 7.4 -- studs entre le poids et le milieu du ballon
local PASSAGE = 6 -- studs
for i, ballon in carte.Ambiance.Ballons:GetChildren() do
	local attache = ballon:GetAttribute("Attache") :: CFrame
	local groupe = Anim.groupe(ballon, attache)
	local pied, haut = attache.Position, attache * Vector3.new(0, FICELLE, 0)
	Anim.ajouter(pied, function(maintenant, simple)
		if simple then
			Anim.placer(groupe, attache)
			return
		end
		local function onde(duree: number, decalage: number): number
			return math.sin((Anim.cycle(maintenant, duree) + decalage) * TOUR)
		end
		-- Le même vent pour tout le bouquet, et un petit écart à chacun, pour ne pas bouger d'un bloc.
		local x = 0.6 * onde(4.7, pied.X / 40) + 0.2 * onde(3.1, i / 3)
		local z = 0.6 * onde(6.3, pied.Z / 40) + 0.2 * onde(3.7, i / 5)
		-- Rien quand on est pile dessous : sinon le ballon sauterait d'un côté à l'autre.
		local ecart = haut - (Workspace.CurrentCamera :: Camera).Focus.Position
		local pousse = 2 * math.max(0, 1 - Vector2.new(ecart.X, ecart.Z).Magnitude / PASSAGE)
		x += ecart.X * pousse
		z += ecart.Z * pousse
		local penche = CFrame.Angles(z / FICELLE, 0, -x / FICELLE)
		Anim.placer(groupe, CFrame.new(pied) * penche * attache.Rotation * CFrame.Angles(0, 0.6 * onde(11, i / 4), 0))
	end, { portee = 45 })
end

return nil

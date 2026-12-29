-- Spectacle de lumières, 30 secondes toutes les 10 minutes. Chaque appareil le calcule seul, d'après l'heure du serveur :
-- tout le monde voit la même chose au même moment. Les réglages sont dans commun/Ambiance.luau.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Horaires = require(ReplicatedStorage.Commun.Ambiance)
local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Sons = require(script.Parent.Sons)

local player = Players.LocalPlayer
local carte = Workspace.Carte
local centre = carte.Ambiance.Centre :: BasePart
local TOUR = Anim.TOUR
local PARTOUT = 1000 -- studs : on voit le spectacle de toute la fête
local CIEL = carte.Attractions.GrandeRoue.Centre.Position + Vector3.new(0, 58, 0) -- là où tout le monde regarde
local PALETTE = { Interface.couleur("rose"), Interface.couleur("jaune"), Interface.couleur("cyan"), Interface.couleur("violet") }

-- De 0 à 1, sans départ ni arrivée brusques.
local function doux(x: number): number
	local y = math.clamp(x, 0, 1)
	return y * y * (3 - 2 * y)
end
-- Monte au début, redescend à la fin : le spectacle s'ouvre et se ferme en fondu.
local function ouverture(t: number): number
	return doux(math.min(t, Horaires.DUREE - t) / 2.5)
end
local function final(t: number): number
	return doux((t - Horaires.DUREE + Horaires.FINAL) / 1.5)
end

-- 1. Une vague de couleur fait le tour de la place en 8 secondes.
-- « force » : 1, la couleur du spectacle remplace celle de tous les jours. L'air de la fête, lui, se teinte seulement.
type Lumiere = { objet: any, cle: string, repos: Color3, rang: number, force: number }
local lumieres: { Lumiere } = {
	{ objet = Lighting, cle = "Ambient", repos = Lighting.Ambient, rang = 0, force = 0.35 },
	{ objet = Lighting, cle = "OutdoorAmbient", repos = Lighting.OutdoorAmbient, rang = 0, force = 0.35 },
}
for _, dossier in { carte.Place.Lampadaires, carte.Place.Guirlandes } do
	for _, objet in dossier:GetDescendants() do
		local piece = if objet:IsA("PointLight") then objet.Parent else objet
		if objet:IsA("PointLight") or (objet:IsA("BasePart") and objet.Material == Enum.Material.Neon and objet.Transparency < 1) then
			local rang = math.atan2(piece.Position.X, piece.Position.Z) / TOUR
			table.insert(lumieres, { objet = objet, cle = "Color", repos = objet.Color, rang = rang, force = 1 })
		end
	end
end

local function couleur(tours: number): Color3
	local x = tours % 1 * #PALETTE
	local i = math.floor(x)
	return PALETTE[i + 1]:Lerp(PALETTE[(i + 1) % #PALETTE + 1], doux(x - i))
end

-- 2. Musique : celle de tous les jours, douce, au milieu de la place ; elle s'efface pendant celle du spectacle.
local fond = Sons.musique("musique", centre)
local volume = if fond then fond.Volume else 0
local musique: Sound? = nil

-- 3. Annonces. L'écran d'un joueur dans une activité ou sur un manège appartient à ce qu'il fait.
local function occupe(): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local siege = humanoid and humanoid.SeatPart
	return player:GetAttribute("Activite") ~= nil or (siege ~= nil and siege:IsDescendantOf(carte.Attractions))
end
local dit: string? = nil -- la dernière annonce lue
local function annoncer(t: number)
	local quoi = if t >= 0 then "debut" elseif t >= -Horaires.ANNONCE then "avant" else nil
	if quoi == dit or (quoi and occupe()) then
		return -- un joueur occupé la lira dès qu'il sera libre, s'il en est encore temps
	end
	dit = quoi
	if quoi == "avant" then
		local n = math.ceil(-t)
		Interface.afficher(`Spectacle de lumières dans {n} seconde{if n > 1 then "s" else ""} : lève la tête !`, true)
	elseif quoi == "debut" and t < Horaires.DUREE - Horaires.FINAL then
		Interface.afficher("Rejoignez-vous sur la place !", true)
	end
end

local enCours = false
Anim.ajouter(centre.Position, function(maintenant, simple)
	local t = Horaires.moment(maintenant)
	annoncer(t)
	if t < 0 then
		if enCours then -- tout redevient exactement comme avant
			enCours = false
			for _, l in lumieres do
				l.objet[l.cle] = l.repos
			end
			if fond then
				fond.Volume = volume
			end
			if musique then
				musique:Destroy()
				musique = nil
			end
		end
		return
	end
	if not enCours then
		enCours = true
		musique = Sons.musique("spectacle")
		if musique then
			musique.TimePosition = t -- pour qui arrive au milieu
		end
	end
	if fond then
		fond.Volume = volume * (1 - ouverture(t))
	end
	for _, l in lumieres do
		if simple then -- chaque lampe va vers une seule couleur et en revient, en 30 secondes
			l.objet[l.cle] = l.repos:Lerp(couleur(l.rang), l.force * math.sin(t / Horaires.DUREE * math.pi))
		else -- au final, toutes les lumières prennent la même couleur, or
			l.objet[l.cle] = l.repos:Lerp(couleur(l.rang + t / 8):Lerp(PALETTE[2], final(t)), l.force * ouverture(t))
		end
	end
end, { lente = true, portee = PARTOUT })

-- 4. Un faisceau sort de chaque lampadaire et balaie lentement le ciel. Au final, tous se croisent au-dessus de la roue.
local faisceaux = {}
for _, lampadaire in carte.Place.Lampadaires:GetChildren() do
	local sommet = lampadaire.Faisceau:GetAttribute("Attache") :: CFrame
	local vers = sommet:PointToObjectSpace(CIEL).Unit
	table.insert(faisceaux, {
		sommet = sommet,
		groupe = Anim.groupe(lampadaire.Faisceau, sommet),
		rang = math.atan2(sommet.X, sommet.Z) / TOUR,
		final = CFrame.fromAxisAngle(Vector3.yAxis:Cross(vers).Unit, math.acos(vers.Y)),
	})
end
local transparence = faisceaux[1].groupe.pieces[1].part.Transparency
local sortis = false

Anim.ajouter(centre.Position, function(maintenant, simple)
	local t = Horaires.moment(maintenant)
	local force = if simple or t < 0 then 0 else ouverture(t)
	if force == 0 and not sortis then
		return
	end
	sortis = force > 0
	for _, f in faisceaux do
		local elan = doux(t / 4)
		-- L'axe Z du lampadaire s'éloigne de la place : le faisceau se penche surtout vers la fête, un peu vers la place.
		local dehors = elan * math.rad(8 + 16 * math.sin((t / 11 + 2 * f.rang) * TOUR))
		local cote = elan * math.rad(14 * math.sin((t / 8 + f.rang) * TOUR))
		local penche = CFrame.Angles(dehors, 0, cote):Lerp(f.final, final(t))
		Anim.placer(f.groupe, if sortis then f.sommet * penche else f.sommet, math.max(1, Horaires.FAISCEAU * force))
		for _, p in f.groupe.pieces do
			p.part.Transparency = if sortis then 1 - 0.18 * force else transparence
		end
	end
end, { portee = PARTOUT })

-- 5. Feu d'artifice : à gauche, à droite, et au milieu, là où les faisceaux se croisent.
local gerbes: { ParticleEmitter } = {}
for i, x in { -36, 36, 0 } do
	local point = Instance.new("Attachment")
	point.Position = centre.CFrame:PointToObjectSpace(CIEL + Vector3.new(x, -math.abs(x) / 3, 0))
	point.Parent = centre
	local gerbe = Instance.new("ParticleEmitter")
	gerbe.Enabled = false
	gerbe.Color = ColorSequence.new(PALETTE[i])
	gerbe.LightEmission = 1
	gerbe.Brightness = 2
	gerbe.Size = NumberSequence.new(6, 0)
	gerbe.Lifetime = NumberRange.new(1.3, 2)
	gerbe.Speed = NumberRange.new(46, 58)
	gerbe.SpreadAngle = Vector2.new(180, 180)
	gerbe.Drag = 2.5
	gerbe.Acceleration = Vector3.new(0, -8, 0)
	gerbe.Parent = point
	table.insert(gerbes, gerbe)
end

local vuA = 0 -- moment de l'image d'avant : un éclat manqué, avant l'arrivée ou pendant une coupure, ne part pas en retard
Anim.ajouter(centre.Position, function(maintenant, simple)
	local t = Horaires.moment(maintenant)
	for i, quand in Horaires.FEUX do
		if vuA < quand and quand <= t and t - vuA < 1 and not simple then
			local bouquet = quand >= Horaires.DUREE - Horaires.FINAL
			for n, gerbe in gerbes do
				if bouquet or n == (i - 1) % #gerbes + 1 then
					gerbe:Emit(40)
				end
			end
			Sons.jouer("feuArtifice")
		end
	end
	vuA = t
end, { portee = PARTOUT })

return nil

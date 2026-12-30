-- L'Éclipse dans le ciel, 30 secondes : une lune noire et sa couronne, des voiles d'aurore, des étoiles filantes. Rien ne clignote.
-- Tout suit l'heure du départ, donnée par le serveur : chacun voit la même chose au même moment.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Poste = require(script.Parent.Poste)
local modeles = Workspace.Carte.Parures

local DUREE, FONDU = Config.SECRET.duree, 3
local LUNE = Vector3.new(150, 190, -230) -- à droite de la grande roue, au-dessus des immeubles
-- Trois voiles autour de la lune : leur place, et la vitesse à laquelle ils ondulent.
local VOILES = {
	{ place = Vector3.new(-170, 120, -210), tours = 1 / 9 },
	{ place = Vector3.new(20, 150, -300), tours = 1 / 11 },
	{ place = Vector3.new(230, 125, -60), tours = 1 / 10 },
}
local FILANTES, TOUTES_LES, CHUTE = 3, 0.9, 1.3 -- étoiles prêtes, secondes entre deux, durée d'une chute
local SOUS_SOL = CFrame.new(0, -90, 0)
-- Ce que l'Éclipse change dans l'air de la fête. Les visages restent clairs.
local AIR = {
	{ objet = Lighting, cle = "Ambient", but = Color3.fromHex("6E8AA8") },
	{ objet = Lighting, cle = "OutdoorAmbient", but = Color3.fromHex("7FA6C0") },
	{ objet = Lighting:FindFirstChildOfClass("Atmosphere"), cle = "Color", but = Color3.fromHex("1F5A78") },
}

local function vers(place: Vector3): CFrame -- tourné vers la fête
	return CFrame.lookAt(place, Vector3.new(0, 20, 0))
end
local function copier(nom: string, dossier: Folder): Anim.Groupe
	local copie = (modeles :: any)[nom]:Clone()
	local pivot = copie.Pivot.CFrame
	copie.Pivot:Destroy()
	copie.Parent = dossier
	return Anim.groupe(copie, pivot)
end
-- « force » va de 0 (invisible) à 1. La couronne et les bandes des voiles laissent voir le ciel derrière elles.
local LEGERES = { ffe3a3 = 0.22, b8f0c8 = 0.55, a8d8ff = 0.42, ["9cc4ff"] = 0.27, d9c2ff = 0.13 }
local function montrer(groupe: Anim.Groupe, force: number)
	for _, p in groupe.pieces do
		p.part.Transparency = 1 - force * (LEGERES[p.part.Color:ToHex():lower()] or 1)
	end
end

type Ciel = { dossier: Folder, lune: Anim.Groupe, voiles: { Anim.Groupe }, filantes: { Anim.Groupe }, air: { any } }
local ciel: Ciel? = nil

local function ouvrir(): Ciel
	local air = {}
	for i, a in AIR do
		air[i] = a.objet and (a.objet :: any)[a.cle]
	end
	local dossier = Instance.new("Folder")
	dossier.Name, dossier.Parent = "Eclipse", Workspace
	local c: Ciel = { dossier = dossier, lune = copier("EclipseLune", dossier), voiles = {}, filantes = {}, air = air }
	Anim.placer(c.lune, vers(LUNE), 1.7)
	for i in VOILES do
		c.voiles[i] = copier("EclipseVoile", dossier)
	end
	for i = 1, FILANTES do
		c.filantes[i] = copier("EclipseEtoile", dossier)
	end
	if not Poste.occupe() then
		Interface.afficher("Une Éclipse ! Lève la tête…")
	end
	return c
end

local function fermer(c: Ciel)
	for i, a in AIR do
		if a.objet then
			(a.objet :: any)[a.cle] = c.air[i]
		end
	end
	c.dossier:Destroy()
end

-- La n-ième étoile filante : d'où elle part et où elle va. Le même calcul partout, sans hasard.
local function trajet(n: number): (Vector3, Vector3)
	local a = n * 2.4 -- l'angle d'or : deux étoiles de suite sont loin l'une de l'autre
	local depart = Vector3.new(math.sin(a) * 190, 175 + 40 * math.sin(n * 1.7), -150 + math.cos(a) * 110)
	return depart, depart + Vector3.new(-95, -48, 30 * math.cos(n))
end

Anim.ajouter(Vector3.zero, function(maintenant, simple)
	local t = maintenant - (Workspace:GetAttribute("Eclipse") or -math.huge)
	if t < 0 or t >= DUREE then
		if ciel then
			local c = ciel
			ciel = nil
			fermer(c)
		end
		return
	end
	local c = ciel or ouvrir()
	ciel = c
	local f = math.clamp(math.min(t, DUREE - t) / FONDU, 0, 1)
	local force = f * f * (3 - 2 * f)
	for i, a in AIR do
		if a.objet then
			(a.objet :: any)[a.cle] = c.air[i]:Lerp(a.but, force)
		end
	end
	montrer(c.lune, force)
	for i, v in VOILES do
		local vague = if simple then 0 else math.sin(t * v.tours * Anim.TOUR)
		Anim.placer(c.voiles[i], vers(v.place + Vector3.new(0, vague * 5, 0)) * CFrame.new(vague * 14, 0, 0) * CFrame.Angles(0, vague * 0.12, 0), 1.35)
		montrer(c.voiles[i], (0.88 + 0.12 * vague) * force)
	end
	for i, filante in c.filantes do -- chacune son tour : jamais plus d'une ou deux dans le ciel
		local n = math.floor((t - FONDU) / TOUTES_LES)
		n -= (n - i) % FILANTES -- la dernière que cette étoile a jouée
		local u = (t - FONDU - n * TOUTES_LES) / CHUTE
		if simple or n < 0 or u > 1 or t > DUREE - FONDU then
			Anim.placer(filante, SOUS_SOL)
		else
			local depart, arrivee = trajet(n)
			Anim.placer(filante, CFrame.lookAt(depart:Lerp(arrivee, u), arrivee + (arrivee - depart)), math.max(0.05, math.sin(u * math.pi)) * 1.6)
		end
	end
end, { portee = math.huge })

return nil

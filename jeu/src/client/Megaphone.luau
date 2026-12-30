-- Mégaphone de la place, côté joueur : ses textes, et le porte-voix qui s'anime. Le reste est dans Scene.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Megaphone = require(ReplicatedStorage.Commun.Megaphone)
local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Scene = require(script.Parent.Scene)
local Voix = require(script.Parent.Voix)

local place = Scene.ouvrir("Megaphone", "SansMegaphone", Megaphone, {
	choisir = "Choisis ton thème",
	titre = "Mégaphone",
	couper = "Couper le mégaphone pour moi",
	remettre = "Remettre le mégaphone",
	enseigne = "MÉGAPHONE",
	parleur = "AU MICRO",
	entendu = "On t'entend sur toute la place !",
	ecrire = "Écris dans la discussion : tout le monde te lira sur la scène !",
	repos = function()
		return "Parle à toute la fête !", ""
	end,
	apres = function(bilan)
		return "", "On applaudit !", bilan
	end,
})
local scene, centre = place.scene, place.centre

-- 1. Le porte-voix. Au repos, il se balance de 2 degrés. Quelqu'un parle : il gonfle, vibre et lance des anneaux au rythme de la voix.
-- Pas de micro, ou silence : un anneau par seconde.
local VOIX_FORTE = 0.06 -- RmsLevel d'une voix qui parle fort
local VIE = 1.6 -- secondes de voyage d'un anneau
local voix, elan = 0, 0 -- 0 à 1 : volume de la voix, et porte-voix en marche ; adoucis, pour que rien ne clignote
local pivot = (scene.Tete.Pivot :: BasePart).CFrame
local tete = Anim.groupe(scene.Tete, pivot)
local neons: { { part: BasePart, couleur: Color3 } } = {}
for _, p in tete.pieces do
	if p.part.Material == Enum.Material.Neon then
		table.insert(neons, { part = p.part, couleur = p.part.Color })
	end
end
local ondes: { { groupe: Anim.Groupe, depart: number } } = {}
for _, modele in scene.Ondes:GetChildren() do
	table.insert(ondes, { groupe = Anim.groupe(modele, pivot), depart = -math.huge })
end

-- Le néon respire en 4 secondes ; quand on parle, il s'éclaire avec la voix.
Anim.ajouter(centre.Position, function(maintenant, simple)
	local souffle = if simple then 1 else 0.5 + 0.5 * math.cos(Anim.cycle(maintenant, 4) * Anim.TOUR)
	for _, n in neons do
		n.part.Color = n.couleur:Lerp(Color3.new(), 0.5 * (1 - math.max(souffle, elan))):Lerp(Color3.new(1, 1, 1), if simple then 0 else 0.4 * voix)
	end
end, { lente = true, deLoin = true })

-- 2. Tout ce qui bouge, à chaque image.
local avant, coup, phase, taille = 0, 0, 1, 1
Anim.ajouter(centre.Position, function(maintenant, simple)
	local dt = math.min(maintenant - avant, 0.1)
	avant = maintenant
	local parleur = place.enCours(maintenant)
	voix += ((if parleur then math.min(1, Voix.niveau(parleur) / VOIX_FORTE) else 0) - voix) * dt / 0.35
	elan += ((if parleur then 1 else 0) - elan) * dt / 0.35
	elan = if elan < 0.01 then 0 else elan

	-- Un nouvel anneau donne un petit coup au porte-voix.
	coup *= math.exp(-5 * dt)
	phase = if parleur and not simple then phase + Megaphone.cadence(voix) * dt else 1
	if phase >= 1 and parleur and not simple then
		phase, coup = phase - 1, 1
		local onde = table.remove(ondes, 1) :: any
		table.insert(ondes, onde)
		onde.depart = maintenant
		for _, p in onde.groupe.pieces do
			p.part.Color = Interface.couleur(Megaphone.THEMES[scene:GetAttribute("Theme") or 1].couleur)
		end
	end
	for _, onde in ondes do
		local age = (maintenant - onde.depart) / VIE
		local vue = age < 1 and not simple
		for _, p in onde.groupe.pieces do
			p.part.Transparency = if vue then 0.2 + 0.8 * age else 1
		end
		if vue then
			Anim.placer(onde.groupe, pivot, 1 + 1.4 * age)
		end
	end

	if simple then
		Anim.placer(tete, pivot, if taille ~= 1 then 1 else nil)
		taille = 1
	else
		local penche = math.rad(2) * math.sin(Anim.cycle(maintenant, 8) * Anim.TOUR)
		local vibre = math.rad(0.8) * elan * (0.3 + 0.7 * voix) * math.sin(Anim.cycle(maintenant, 0.1) * Anim.TOUR)
		local echelle = 1 + 0.08 * elan * (0.3 + 0.4 * voix + 0.3 * coup)
		Anim.placer(tete, pivot * CFrame.Angles(vibre, 0, penche), if echelle ~= 1 or taille ~= 1 then echelle else nil)
		taille = echelle
	end
end, { deLoin = true })

return nil

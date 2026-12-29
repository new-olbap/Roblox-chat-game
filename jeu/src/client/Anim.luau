-- Boucle commune des animations du décor, jouées seulement sur l'appareil du joueur.
-- Tout suit l'heure du serveur : chacun voit la même chose au même moment, sans rien envoyer sur le réseau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local player = Players.LocalPlayer

local Anim = {}
Anim.TOUR = 2 * math.pi
local PAS_LENT = 1 / 15 -- pour ce qui n'a pas besoin de chaque image

-- Va de 0 à 1 pendant la durée donnée, puis recommence.
function Anim.cycle(maintenant: number, duree: number): number
	return (maintenant % duree) / duree
end

function Anim.reduites(): boolean
	return player:GetAttribute("AnimReduites") == true
end

function Anim.loin(point: Vector3, portee: number?): boolean
	return ((Workspace.CurrentCamera :: Camera).Focus.Position - point).Magnitude > (portee or Config.DISTANCE_ANIMATIONS)
end

-- 1. Un groupe : des pièces qui bougent ensemble autour d'un pivot.
export type Groupe = { pivot: CFrame, pieces: { { part: BasePart, cf: CFrame, taille: Vector3 } } }
local parts: { BasePart }, cadres: { CFrame } = {}, {}

function Anim.groupe(modele: Instance, pivot: CFrame): Groupe
	local groupe: Groupe = { pivot = pivot, pieces = {} }
	for _, objet in modele:GetDescendants() do
		if objet:IsA("BasePart") and not objet:IsA("Seat") then
			objet.CastShadow = false -- une ombre qui bouge coûte cher sur téléphone
			table.insert(groupe.pieces, { part = objet, cf = pivot:ToObjectSpace(objet.CFrame), taille = objet.Size })
		end
	end
	return groupe
end

-- Rassemble les déplacements : Roblox les fait tous d'un coup à la fin de l'image, bien plus vite.
function Anim.poser(part: BasePart, cadre: CFrame)
	table.insert(parts, part)
	table.insert(cadres, cadre)
end

-- Met le pivot du groupe à cet endroit. L'échelle coûte plus cher : seulement pour quelques pièces.
function Anim.placer(groupe: Groupe, cadre: CFrame, echelle: number?)
	for _, p in groupe.pieces do
		if echelle then
			p.part.Size = p.taille * echelle
			Anim.poser(p.part, cadre * CFrame.new(p.cf.Position * echelle) * p.cf.Rotation)
		else
			Anim.poser(p.part, cadre * p.cf)
		end
	end
end

-- 2. Les animations.
export type Options = {
	lente: boolean?, -- 15 fois par seconde suffisent (couleurs, texte)
	deLoin: boolean?, -- continue au ralenti quand le joueur est loin
	portee: number?,
}
type Animation = { point: Vector3, f: (number, boolean) -> (), options: Options, vuA: number }
local animations: { Animation } = {}

-- Appelle f(heure, simple) à chaque image tant que le joueur est près de « point ».
-- « simple » veut dire : pas de balancement ni d'effet, seulement l'essentiel (animations réduites, ou de loin).
function Anim.ajouter(point: Vector3, f: (number, boolean) -> (), options: Options?)
	table.insert(animations, { point = point, f = f, options = options or {}, vuA = 0 })
end

-- Juste avant la caméra : après elle, elle suivrait le joueur assis avec une image de retard, et sa cabine tremblerait à l'écran.
RunService:BindToRenderStep("Animations", Enum.RenderPriority.Camera.Value - 1, function()
	local maintenant = Workspace:GetServerTimeNow()
	local reduites = Anim.reduites()
	for i = #animations, 1, -1 do
		local a = animations[i]
		local loin = Anim.loin(a.point, a.options.portee)
		if (loin and not a.options.deLoin) or ((loin or a.options.lente) and maintenant - a.vuA < PAS_LENT) then
			continue
		end
		a.vuA = maintenant
		local ok, erreur = pcall(a.f, maintenant, loin or reduites)
		if not ok then
			table.remove(animations, i) -- une animation en panne n'arrête pas les autres
			warn("Animation arrêtée :", erreur)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cadres, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(cadres)
	end
end)

return Anim

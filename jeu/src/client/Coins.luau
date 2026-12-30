-- Coins détente : les coussins s'écrasent, les herbes et les fleurs suivent le vent, les lucioles se promènent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local Sons = require(script.Parent.Sons)
local Reglages = require(ReplicatedStorage.Commun.Coins)
local TOUR, HAUT = Anim.TOUR, Vector3.yAxis

-- 1. Un coussin s'aplatit et s'élargit sous le joueur, puis reprend exactement sa forme. Le siège, invisible, ne change jamais.
local FORME = Vector3.new(Reglages.ELARGI, Reglages.ECRASE, Reglages.ELARGI)

local function suivreCoussin(siege: Seat)
	local coussin = siege.Parent :: Model
	local sol = siege.Position - HAUT * siege.Size.Y / 2
	local pieces: { { part: BasePart, libre: any, ecrasee: any } } = {}
	for _, part in coussin:GetChildren() do
		if part:IsA("BasePart") and part ~= siege then
			local axe = part.CFrame:VectorToObjectSpace(HAUT) -- une pièce couchée a sa hauteur sur un autre axe
			table.insert(pieces, {
				part = part,
				libre = { Size = part.Size, CFrame = part.CFrame },
				ecrasee = {
					Size = part.Size * (Vector3.one * FORME.X + axe * axe * (FORME.Y - FORME.X)),
					CFrame = part.CFrame.Rotation + sol + (part.Position - sol) * FORME,
				},
			})
		end
	end

	local function montrer()
		local occupe, loin = coussin:GetAttribute("Occupe") == true, Anim.loin(sol)
		local rebond = TweenInfo.new(if loin or Anim.reduites() then 0 else Reglages.REBOND, Enum.EasingStyle.Back)
		for _, p in pieces do
			TweenService:Create(p.part, rebond, if occupe then p.ecrasee else p.libre):Play()
		end
		if occupe and not loin then
			Sons.jouer("pouf", pieces[1].part)
		end
	end
	coussin:GetAttributeChangedSignal("Occupe"):Connect(montrer)
	montrer() -- des joueurs étaient peut-être assis avant notre arrivée
end

-- 2. Ce qui bouge tout seul. Une même vague de vent traverse toutes les plantes, toujours dans le même sens.
local VENT = Vector3.new(0.8, 0, 0.6)
local AXE = HAUT:Cross(VENT)
local VAGUE = 25 -- studs entre deux plantes qui se penchent ensemble

-- Les lucioles laissent passer les gens : de combien celle-ci doit s'écarter.
local function ecart(place: Vector3, passants: { Vector3 }): Vector3
	local total = Vector3.zero
	for _, passant in passants do
		local vers = (place - passant) * Vector3.new(1, 0, 1)
		local distance = vers.Magnitude
		if distance > 0.1 and distance < Reglages.ESPACE then
			total += vers / distance * (Reglages.ESPACE - distance) / 2
		end
	end
	return total
end

local function animer(coin: Instance)
	local plantes: { { part: BasePart, pied: CFrame, reste: CFrame, rang: number } } = {}
	for _, part in coin.Flore:GetChildren() do
		part.CastShadow = false -- une ombre qui bouge coûte cher sur un téléphone
		local pied = CFrame.new(part.Position * Vector3.new(1, 0, 1))
		table.insert(plantes, { part = part, pied = pied, reste = pied:ToObjectSpace(part.CFrame), rang = pied.Position:Dot(VENT) / VAGUE })
	end
	local lucioles: { { part: BasePart, repos: CFrame } } = {}
	for _, part in coin.Lucioles:GetChildren() do
		table.insert(lucioles, { part = part, repos = part.CFrame })
	end

	local centre, immobile = coin.Lueur.Position, false
	Anim.ajouter(centre, function(maintenant, simple)
		if simple and immobile then
			return
		end
		immobile = simple
		for _, p in plantes do
			local force = if simple then 0 else (1 + math.sin((Anim.cycle(maintenant, Reglages.RAFALE) - p.rang) * TOUR)) / 2
			Anim.poser(p.part, p.pied * CFrame.fromAxisAngle(AXE, math.rad(Reglages.PENCHE) * force) * p.reste)
		end
		if #lucioles == 0 then
			return
		end
		local passants = {}
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(passants, player.Character:GetPivot().Position)
			end
		end
		for i, l in lucioles do
			local t = (Anim.cycle(maintenant, Reglages.PROMENADE) + i * 0.618) * TOUR
			local pas = if simple then Vector3.zero else Vector3.new(math.sin(t * 2), math.sin(t * 3) / 4, math.cos(t)) * 1.6
			Anim.poser(l.part, l.repos + pas + (if simple then Vector3.zero else ecart(l.repos.Position + pas, passants)))
			l.part.Transparency = if simple then 0 else 0.35 + 0.35 * math.sin(t * 4) -- un long fondu, jamais un éclat
		end
	end, { lente = true, portee = Reglages.PORTEE })
end

for _, coin in Workspace.Carte.Coins:GetChildren() do
	animer(coin)
end
for _, objet in Workspace.Carte:GetDescendants() do -- il y en a aussi autour de la machine à pince
	if objet:IsA("Seat") and objet.Parent.Name:match("^Coussin") then
		suivreCoussin(objet)
	end
end

return nil

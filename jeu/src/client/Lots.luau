-- Comptoir des lots : les accessoires en vitrine sautillent chacun leur tour quand quelqu'un approche.
-- Rien de plus : aucune parole, aucun prix, on ne pousse personne à acheter.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local lots = Workspace.Carte.Lots
local comptoir = lots.Comptoir :: BasePart

local PRES = 14 -- studs autour du comptoir
local ENTRE = 1.2 -- secondes d'un saut au suivant

local vitrine: { Anim.Groupe } = {}
for _, modele in lots.Vitrine:GetChildren() do
	table.insert(vitrine, Anim.groupe(modele, CFrame.identity))
end

-- Un petit saut, puis un rebond, comme une balle : une demi-seconde en tout.
local function hauteur(t: number): number
	return if t < 0.34 then 31 * t * (0.34 - t) elseif t < 0.5 then 31 * (t - 0.34) * (0.5 - t) else 0
end

local function quelquun(): boolean
	for _, player in Players:GetPlayers() do
		local corps = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if corps and (corps.Position - comptoir.Position).Magnitude < PRES then
			return true
		end
	end
	return false
end

local tour, saute = 0, false -- à qui le tour, et s'il saute
Anim.ajouter(comptoir.Position, function(maintenant, simple)
	if maintenant // ENTRE ~= tour then
		if saute then
			Anim.placer(vitrine[tour % #vitrine + 1], CFrame.identity) -- bien posé, même si des images ont manqué
		end
		tour = maintenant // ENTRE
		saute = not simple and quelquun() -- décidé au départ du saut : personne ne reste en l'air
	end
	if saute then
		Anim.placer(vitrine[tour % #vitrine + 1], CFrame.new(0, hauteur(maintenant % ENTRE), 0))
	end
end)

return nil

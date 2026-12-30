-- Labyrinthe : la cloche se balance et sonne pour tous ceux qui sont à côté.
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local Liaison = require(script.Parent.Liaison)
local Sons = require(script.Parent.Sons)

local DUREE, PENCHE = 4, math.rad(28)
local cloche = Workspace.Carte.Labyrinthe.Cloche
local repos = (cloche.Pivot :: BasePart).CFrame
local groupe = Anim.groupe(cloche, repos)
local sonnee: number? = nil

Liaison.ecouter("Cloche", function()
	sonnee = Workspace:GetServerTimeNow()
	Sons.jouer("cloche", cloche.Pivot)
end)
Anim.ajouter(repos.Position, function(maintenant, simple)
	if not sonnee then
		return
	end
	local t = maintenant - sonnee
	local force = if simple then 0 else math.clamp(1 - t / DUREE, 0, 1)
	Anim.placer(groupe, repos * CFrame.Angles(PENCHE * force * math.sin(t * Anim.TOUR), 0, 0))
	if force == 0 then
		sonnee = nil
	end
end)

return nil

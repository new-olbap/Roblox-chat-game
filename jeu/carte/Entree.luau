-- Arrivée des joueurs, sous l'arche.
local O = require("./outils")
local CFrame, Enum, V = O.CFrame, O.Enum, O.V
local P = O.P

local entree = O.lieu("Entree")
O.pose("Arche", "Entree", CFrame.new(0, 0, 62))
O.creer("SpawnLocation", entree, {
	Name = "Arrivee",
	Anchored = true,
	Size = V(16, 0.4, 12),
	CFrame = CFrame.new(0, 0.2, 36),
	Color = O.VIOLET,
	Material = Enum.Material.SmoothPlastic,
	Transparency = 0.3,
	Duration = 0,
	Neutral = true,
	TopSurface = Enum.SurfaceType.Smooth,
})
for _, x in { -15, 15 } do
	P(entree, V(4, 22, 4), CFrame.new(x, 11, 62), O.VIOLET)
	P(entree, V(0.6, 20, 0.6), CFrame.new(x, 11, 59.8), O.ROSE)
	O.ampoule(entree, 4, CFrame.new(x, 24, 62), O.CHAUD)
end
O.enseigne(P(entree, V(36, 7, 1.6), CFrame.new(0, 21, 62), O.SOMBRE), "FÊTE FORAINE", O.ROSE)
P(entree, V(37, 0.7, 2), CFrame.new(0, 24.8, 62), O.DORE)
P(entree, V(37, 0.7, 2), CFrame.new(0, 17.2, 62), O.DORE)

return nil

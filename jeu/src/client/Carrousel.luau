-- Carrousel : tout tourne d'un bloc.
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local Maneges = require(script.Parent.Maneges)
local carrousel = Workspace.Carte.Attractions.Carrousel
local periode = carrousel:GetAttribute("Periode") :: number

Maneges.ajouter(carrousel, function(maintenant)
	return Anim.cycle(maintenant, periode) * Anim.TOUR
end)

return nil

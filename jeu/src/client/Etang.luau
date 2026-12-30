-- Étang : les petits canards nagent en rond, chacun autour de son « Centre ».
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local VITESSE = 1.2 -- studs par seconde

for _, canard in Workspace.Carte.Etang.Canards:GetChildren() do
	local centre, rayon = (canard.Centre :: BasePart).CFrame, canard:GetAttribute("Rayon") :: number
	local bord = CFrame.new(rayon, 0, 0)
	local groupe = Anim.groupe(canard, centre * bord)
	Anim.ajouter(centre.Position, function(maintenant, simple)
		if not simple then
			local tour = Anim.cycle(maintenant, Anim.TOUR * rayon / VITESSE) * Anim.TOUR
			local vague = math.sin(maintenant % Anim.TOUR * 2) -- il monte et penche un peu, comme sur de petites vagues
			Anim.placer(groupe, centre * CFrame.Angles(0, tour, 0) * bord * CFrame.new(0, vague * 0.05, 0) * CFrame.Angles(0, 0, vague * 0.07))
		end
	end, { portee = 100 })
end

return nil

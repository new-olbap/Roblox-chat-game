-- Porte-voix géant, au centre de la place.
local O = require("./outils")
local CFrame, A = O.CFrame, O.A
local cyl = O.cyl

local place = O.lieu("Place")
O.pose("PorteVoix", "Place", CFrame.new())
cyl(place, 9, 1.4, CFrame.new(0, 0.7, 0), O.ROSE)
cyl(place, 7, 0.3, CFrame.new(0, 1.55, 0), O.JAUNE, { neon = true })
cyl(place, 1.4, 9, CFrame.new(0, 6, 0), O.BLANC)
for i = 0, 3 do -- quatre pavillons, un par côté
	local pavillon = CFrame.new(0, 10.6, 0) * A(0, i * math.pi / 2 + math.pi / 4, 0) * A(0.2, 0, 0)
	for k = 0, 3 do
		local bord = k == 3
		cyl(place, 1.4 + k * 1.1, 0.9, pavillon * CFrame.new(0, 0, -1.2 - k * 0.9) * A(math.pi / 2, 0, 0), if bord then O.JAUNE else O.ROSE, { neon = bord })
	end
end
O.lumiere(O.boule(place, 2.4, CFrame.new(0, 12.4, 0), O.JAUNE, { neon = true }), O.JAUNE, 50, 1.6)

return nil

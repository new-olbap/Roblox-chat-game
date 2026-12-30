-- La fenêtre « Mon pseudo » sur un téléphone : où elle se cache dans les réglages, les polices, un dégradé, puis une couleur à soi.
local rbx = require("@lune/roblox")
local MOI = "Zoé Éclair"

return {
	images = 4,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim)
		sim.arriver(MOI)
		sim.avancer(1)
		return MOI
	end,
	chaque = function(sim, O, n)
		local moi = sim.clientDe[MOI]
		if n <= 2 then
			sim.toucher(MOI, O.bouton(moi, if n == 1 then "Réglages" else "Mon pseudo"))
		end
		local cadre = O.fenetre(moi)
		local corps = cadre:FindFirstChildOfClass("ScrollingFrame")
		local function choisir(...)
			for _, nom in { ... } do
				sim.toucher(MOI, cadre:FindFirstChild(nom, true))
			end
		end
		if n == 2 then
			choisir("Police3", "Pastille9")
		elseif n == 3 then
			choisir("Police11", "Pastille2")
			sim.toucher(MOI, O.bouton(moi, "Dégradé"))
			choisir("Pastille6")
			corps.CanvasPosition = rbx.Vector2.new(0, 178)
		elseif n == 4 then
			sim.toucher(MOI, O.bouton(moi, "Uni"))
			choisir("Police9")
			local barre = cadre:FindFirstChild("Teinte", true)
			sim.toucher(MOI, barre, "Begin")
			sim.entree(MOI, { UserInputType = if moi.materiel == "Touch" then "Touch" else "MouseMovement", etat = "Change", Position = barre.AbsolutePosition + barre.AbsoluteSize * rbx.Vector2.new(0.78, 0.5) })
			sim.toucher(MOI, barre, "End")
			corps.CanvasPosition = rbx.Vector2.new(0, 400)
		end
		sim.avancer(0.5)
	end,
}

-- Trois photos : les amis devant la grande roue, ceux du banc vus de près, puis deux amis dans une cabine. Chacun a son style.
local rbx = require("@lune/roblox")
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local h = rbx.Color3.fromHex

-- nom, police, couleurs, puis où il se tient sur la première photo
local AMIS = {
	{ "Ana", 9, "FFF1D6", nil, V(0, 3, 33) },
	{ "Ben", 7, "47EA5F", nil, V(-8, 3, 27) },
	{ "Zoé Éclair", 11, "FFCA0D", "FF5454", V(7, 3, 28) },
	{ "Clo", 3, "FF9CB9", "C385FF", V(13, 3, 22) },
	{ "Maximilien_Le_Grand", 2, "33D0FF", nil, V(-3.5, 3, 21) },
	{ "NoaPixel", 6, "44FDDA", nil, V(-15, 3, 20) },
	{ "Lili_33", 12, "FF8F0D", nil, V(4, 3, 13) },
	{ "Sacha", 10, "5395FF", "FC43C8", V(22, 3, 16) },
	{ "Jules", 8, "D0FF36", nil, V(60, 3, 40) }, -- seulement dans la roue,
}
local ASSIS = { Clo = -10.6, Ben = -7.8, ["Zoé Éclair"] = -5, Lili_33 = 7.8 } -- deuxième photo : x de leur place sur les bancs

local function regard(sim, O, n: number): any
	if n == 1 then
		return O.viser(V(0, 7.7, 45), V(0, 4.5, 33)) -- comme la caméra du jeu, derrière Ana
	elseif n == 2 then
		return O.viser(V(-1, 6.4, -6), V(-3.6, 5.4, -19))
	end
	local tete = O.corps(sim.clientDe.Ana, "Ana").Position + V(0, 1.5, 0)
	return O.viser(tete + V(9.5, 1.5, 2.5), tete)
end

return {
	images = 3,
	ips = 1,
	largeur = 1280,
	hauteur = 720,
	debut = function(sim, O)
		sim.magasin.Joueurs_v1 = { j_104 = { lots = { VIP = true } } }
		for i, a in AMIS do
			sim.arriver(a[1], { id = 100 + i, amis = { 101, 109 } })
		end
		sim.avancer(1)
		sim.clientDe.Ana.joueur.PlayerGui.Fete.Enabled = false -- que les pseudos, sans les boutons du jeu
		for _, a in AMIS do
			O.envoyer(sim, a[1], "Pseudo", a[2], h(a[3]), if a[4] then h(a[4]) else nil)
			O.corps(sim.clientDe[a[1]], a[1]).CFrame = CFrame.new(a[5]) * CFrame.Angles(0, if a[1] == "Ana" then 0 else math.pi + a[5].X / 40, 0)
		end
		return "Ana"
	end,
	chaque = function(sim, O, n)
		if n == 2 then
			for nom, x in ASSIS do
				for _, siege in O.carte(sim.serveur):GetDescendants() do
					if siege:IsA("Seat") and (siege.Position - V(x, 2.1, -19)).Magnitude < 1.4 then
						siege:Sit(sim.serveur.parCle["humanoid:" .. nom])
						break
					end
				end
			end
			O.corps(sim.clientDe.Maximilien_Le_Grand, "Maximilien_Le_Grand").CFrame = CFrame.new(0.5, 3, -17) * CFrame.Angles(0, math.pi, 0)
			O.corps(sim.clientDe.Ana, "Ana").CFrame = CFrame.new(20, 3, 30)
		elseif n == 3 then
			O.monterRoue(sim, "Ana", "amis")
			O.monterRoue(sim, "Jules", "amis")
			sim.avancer(12)
			sim.clientDe.Ana.camera.CFrame = regard(sim, O, 3) -- elle est montée : la caméra aussi
		end
	end,
	camera = function(sim, O, n)
		return regard(sim, O, n), 70
	end,
}

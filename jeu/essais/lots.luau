local rbx = require("@lune/roblox")
local O = require("./outils")
local V = rbx.Vector3.new

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

-- La hauteur de chaque accessoire de la vitrine, sur l'écran de ce joueur, par rapport à la carte.
local function hauteurs(sim: any, client: any): { number }
	local t = {}
	for _, modele in O.carte(sim.serveur).Lots.Vitrine:GetChildren() do
		local piece = modele:FindFirstChildWhichIsA("BasePart", true)
		local vu = sim.serveur.double(piece, client)
		assert(math.abs(vu.CFrame.X - piece.CFrame.X) < 1e-3 and math.abs(vu.CFrame.Z - piece.CFrame.Z) < 1e-3, "tout droit vers le haut")
		table.insert(t, vu.CFrame.Y - piece.CFrame.Y)
	end
	return t
end

essai("vitrine : chaque lot saute à son tour quand quelqu'un est là, et se repose bien", function()
	local sim = O.nouveau()
	local ana, dan = sim.arriver("Ana"), sim.arriver("Dan", { mouvementReduit = true })
	local comptoir = O.carte(sim.serveur).Lots.Comptoir
	local function immobile(client: any, secondes: number, pourquoi: string)
		sim.avancer(secondes, function()
			for _, h in hauteurs(sim, client) do
				assert(math.abs(h) < 1e-3, pourquoi)
			end
		end)
	end
	O.corps(ana, "Ana").CFrame = comptoir.CFrame + V(0, 0, -20)
	O.corps(dan, "Dan").CFrame = comptoir.CFrame + V(0, 0, -25)
	sim.avancer(1.3)
	immobile(ana, 5, "à 20 studs, rien ne bouge")

	O.corps(ana, "Ana").CFrame = comptoir.CFrame + V(-6, 1, -6)
	sim.avancer(1.3)
	local plusHaut, enLair, rang = { 0, 0, 0, 0 }, 0, {}
	sim.avancer(4 * 1.2, function()
		local volent = 0
		for i, h in hauteurs(sim, ana) do
			assert(h > -1e-3 and h < 1.2, "un petit saut")
			if h > 0.02 then
				volent += 1
				if rang[#rang] ~= i then
					table.insert(rang, i)
				end
			end
			plusHaut[i] = math.max(plusHaut[i], h)
		end
		assert(volent <= 1, "un seul à la fois")
		enLair += volent
	end)
	for i, h in plusHaut do
		assert(h > 0.7, `le lot {i} a sauté`)
	end
	assert(enLair / 60 < 4 * 0.5, "une demi-seconde chacun")
	for i = 2, #rang do
		assert(rang[i] == rang[i - 1] % 4 + 1, "chacun son tour")
	end
	immobile(dan, 5, "animations réduites : rien ne bouge")

	O.corps(ana, "Ana").CFrame = comptoir.CFrame + V(0, 0, -40)
	sim.avancer(1.3)
	immobile(ana, 3, "elle s'en va : tout est posé")
	return nil
end)

return essais

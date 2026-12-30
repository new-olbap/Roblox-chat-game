-- Le feu de camp, sans menus. Quatre amis sont autour ; Ana et Flo arrivent de la fête et s'assoient : le feu grandit.
-- Puis Ana fait griller une guimauve, la retire bien dorée, l'offre à Ben, son voisin, qui croque dedans.
local rbx = require("@lune/roblox")
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local IPS = 20
local AUTOUR, PRES = 3.4 * IPS, 6.4 * IPS -- la première image du deuxième plan, puis du troisième

-- Le simulateur ne joue pas les animations de Roblox : ces gestes les remplacent, pour l'image seulement.
local function animer(client: any)
	client.jouer(function(env)
		local avant = {}
		env.game:GetService("RunService").PreSimulation:Connect(function()
			for _, joueur in env.game:GetService("Players"):GetPlayers() do
				local perso = joueur.Character
				local place = perso.HumanoidRootPart.Position
				local avance = if avant[joueur] then (place - avant[joueur]).Magnitude else 0
				avant[joueur] = place
				local function plier(articulation: string, degres: number)
					perso:FindFirstChild(articulation, true).Transform = CFrame.Angles(math.rad(degres), 0, 0)
				end
				if perso.Humanoid.Sit then
					plier("LeftShoulder", 22)
					plier("LeftElbow", 40)
					local tient = perso:FindFirstChildOfClass("Tool") -- ce bras-là tient déjà quelque chose
					plier("RightShoulder", if tient then 90 else 22)
					plier("RightElbow", if tient then 0 else 40)
				elseif avance > 0.05 then
					local pas = math.sin(client.sim.heure * 11)
					for cote, sens in { Left = pas, Right = -pas } do
						plier(cote .. "Hip", 35 * sens)
						plier(cote .. "Knee", -20 + 20 * sens)
						plier(cote .. "Shoulder", -30 * sens)
						plier(cote .. "Elbow", 25)
					end
				end
			end
		end)
	end)
end

local GESTES = { -- à quelle seconde, qui, et sur quel bouton il appuie
	{ 2.6, "Ana", "Griller" },
	{ 8.8, "Ana", "Retirer" },
	{ 9.5, "Ana", "Offrir" },
	{ 10.1, "Ben", "Accepter" },
	{ 11.4, "Ben", "Manger" },
}

return {
	images = 12 * IPS,
	ips = IPS,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		for nom, place in { Ben = 2, Clo = 3, Dan = 4, Eli = 6 } do
			sim.arriver(nom)
			sim.appuyer(nom, O.carte(sim.serveur).Coins.Feu["Coussin" .. place].Siege.Asseoir)
		end
		sim.arriver("Ana")
		sim.arriver("Flo")
		O.corps(sim.clientDe.Ana, "Ana").CFrame = CFrame.new(-74, 3, 81) * CFrame.Angles(0, 0.9, 0)
		O.corps(sim.clientDe.Flo, "Flo").CFrame = CFrame.new(-73, 3, 85) * CFrame.Angles(0, 0.9, 0)
		sim.avancer(6)
		-- Vu par Clo, sans ses menus : il reste la question au-dessus du feu.
		local clo = sim.clientDe.Clo
		animer(clo)
		clo.joueur.PlayerGui.Fete.Enabled = false
		return "Clo"
	end,
	chaque = function(sim, O, n)
		local coussins = O.carte(sim.serveur).Coins.Feu
		local function aller(nom: string, x: number, z: number)
			sim.clientDe[nom].parCle["humanoid:" .. nom]:MoveTo(V(x, 3, z))
		end
		if n == 0.4 * IPS then
			aller("Ana", -89.5, 90.5)
			aller("Flo", -88.5, 96)
		elseif n == 1.5 * IPS then
			aller("Flo", -89, 101.5)
		elseif n == 1.8 * IPS then
			sim.appuyer("Ana", coussins.Coussin1.Siege.Asseoir)
		elseif n == 2 * IPS then
			sim.appuyer("Flo", coussins.Coussin7.Siege.Asseoir)
		end
		for _, g in GESTES do
			if n == math.round(g[1] * IPS) then
				sim.toucher(g[2], assert(O.bouton(sim.clientDe[g[2]], g[3]), g[3]))
			end
		end
	end,
	camera = function(_, O, n)
		if n < AUTOUR then -- derrière les deux amies qui arrivent
			local t = n / AUTOUR
			return O.viser(V(-67, 9.5, 77):Lerp(V(-70, 9, 79), t), V(-93, 6.5, 97.5)), 45
		elseif n < PRES then -- de l'autre côté du feu : la fête est au loin
			local t = (n - AUTOUR) / (PRES - AUTOUR)
			return O.viser(V(-104, 8.5, 111):Lerp(V(-102.5, 8, 112), t), V(-91.5, 7, 97.5)), 52
		end
		local t = math.min(1, (n - PRES) / IPS / 4) -- tout près de la guimauve
		return O.viser(V(-80.5, 5.4, 97):Lerp(V(-82.5, 5.2, 96.5), t), V(-93.5, 3.2, 94.4)), 40
	end,
}

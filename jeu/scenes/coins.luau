-- Le grand coin détente, sans menus : quatre amis discutent, Ana arrive de la fête et s'assoit : son coussin s'écrase.
-- Puis Ben se lève et s'en va : le sien reprend sa forme. La caméra part de loin, avec toute la grande roue, et entre dans le cercle.
local rbx = require("@lune/roblox")
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local IPS = 20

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
					for _, cote in { "Left", "Right" } do
						plier(cote .. "Shoulder", 22)
						plier(cote .. "Elbow", 40)
					end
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

return {
	images = 10 * IPS,
	ips = IPS,
	largeur = 844,
	hauteur = 390,
	sansInterface = true,
	debut = function(sim, O)
		animer(sim.arriver("Ana"))
		for i, nom in { "Ben", "Clo", "Dan", "Eli" } do
			sim.arriver(nom)
			sim.appuyer(nom, O.carte(sim.serveur).Coins.GrandeRonde["Coussin" .. ({ 1, 6, 4, 5 })[i]].Siege.Asseoir)
		end
		O.corps(sim.clientDe.Ana, "Ana").CFrame = CFrame.new(1, 3, 73) * CFrame.Angles(0, math.pi, 0)
		sim.avancer(1)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local function aller(nom: string, x: number, z: number)
			sim.clientDe[nom].parCle["humanoid:" .. nom]:MoveTo(V(x, 3, z))
		end
		if n == 2 * IPS then
			aller("Ana", 0, 108)
		elseif n == 4.6 * IPS then
			aller("Ana", -4, 112.6)
		elseif n == 5.2 * IPS then
			sim.appuyer("Ana", O.carte(sim.serveur).Coins.GrandeRonde.Coussin2.Siege.Asseoir)
		elseif n == 7.4 * IPS then
			sim.sauter("Ben")
		elseif n == 8 * IPS then
			aller("Ben", 0, 75)
		end
	end,
	camera = function(_, O, n)
		local t = math.clamp(n / IPS / 4.6, 0, 1)
		t = t * t * (3 - 2 * t)
		local derive = V(0.8, 0, -0.4) * (n / IPS / 10)
		-- Passe au-dessus de la guirlande, puis se pose derrière le coussin libre, près de celui d'Ana.
		local place = V(30, 13, 133):Lerp(V(-6, 20, 137), t):Lerp(V(-6, 20, 137):Lerp(V(-3.5, 6.6, 122.8), t), t)
		return O.viser(place + derive, V(5, 8, 93):Lerp(V(-0.8, 2.6, 109), t)), 55
	end,
}

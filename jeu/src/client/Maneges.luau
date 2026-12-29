-- Moteur des manèges : fait tourner la partie mobile, porte les cabines et leurs passagers, puis repose sur le quai.
local Players = game:GetService("Players")

local Anim = require(script.Parent.Anim)
local player = Players.LocalPlayer

local Maneges = {}
export type Cabine = {
	modele: Instance,
	groupe: Anim.Groupe,
	sieges: { { siege: Seat, cf: CFrame } },
	pivot: Vector3, -- point d'accroche, au repos
	rang: number,
}
local quais: { [Instance]: BasePart } = {} -- où redescend-on de chaque siège

-- « angle » donne la rotation à une heure donnée. « mouvement » dit comment chaque cabine bouge : par défaut, elle suit la rotation.
function Maneges.ajouter(
	attraction: any,
	angle: (maintenant: number) -> number,
	mouvement: ((cabine: Cabine, tour: CFrame, maintenant: number, simple: boolean) -> CFrame)?
)
	local centre = (attraction.Centre :: BasePart).CFrame
	local axeY = attraction:GetAttribute("AxeY") == true
	local tourne = Anim.groupe(attraction.Tourne, CFrame.identity)
	local cabines: { Cabine } = {}
	for i, modele in attraction.Cabines:GetChildren() do
		local cabine: Cabine = {
			modele = modele,
			groupe = Anim.groupe(modele, CFrame.identity),
			sieges = {},
			pivot = (modele :: any).Pivot.Position,
			rang = i,
		}
		for _, objet in modele:GetDescendants() do
			if objet:IsA("Seat") then
				quais[objet] = attraction.Quai
				-- « Place » vient du serveur : un joueur qui descend peut entraîner son siège une demi-seconde.
				table.insert(cabine.sieges, { siege = objet, cf = objet:GetAttribute("Place") or objet.CFrame })
			end
		end
		table.insert(cabines, cabine)
	end

	Anim.ajouter(centre.Position, function(maintenant, simple)
		local a = angle(maintenant)
		local tour = centre * (if axeY then CFrame.Angles(0, a, 0) else CFrame.Angles(0, 0, a)) * centre:Inverse()
		Anim.placer(tourne, tour)
		for _, cabine in cabines do
			local cadre = if mouvement then mouvement(cabine, tour, maintenant, simple) else tour
			Anim.placer(cabine.groupe, cadre)
			for _, s in cabine.sieges do
				s.siege.CFrame = cadre * s.cf -- entraîne aussi le joueur assis
			end
		end
	end, { deLoin = true }) -- les passagers restent à leur vraie place, même vus de loin
end

-- Descente. L'appareil du joueur commande son personnage : c'est donc lui qui le repose sur le quai,
-- dès que le siège l'a lâché. Le serveur vérifie ensuite.
local function surPersonnage(perso: Model)
	local humanoid = perso:WaitForChild("Humanoid") :: Humanoid
	local dernier: BasePart? = nil
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		dernier = humanoid.SeatPart or dernier -- « Seated » arrive parfois avant que le siège soit connu (défaut de Roblox)
	end)
	humanoid.Seated:Connect(function(assis, siege)
		local quitte = dernier
		dernier = if assis then siege else nil
		local quai = quitte and quais[quitte]
		if assis or not quitte or not quai then
			return
		end
		local function tenu(): boolean
			local soudure = quitte:FindFirstChild("SeatWeld") :: Weld?
			return soudure ~= nil and soudure.Part1 ~= nil and soudure.Part1:IsDescendantOf(perso)
		end
		while tenu() do
			task.wait()
		end
		if perso.Parent and humanoid.Health > 0 then
			perso:PivotTo(quai.CFrame + Vector3.new(math.random(-4, 4), 4, math.random(-5, 5))) -- à douze, on ne tombe pas les uns dans les autres
		end
	end)
end
player.CharacterAdded:Connect(surPersonnage)
if player.Character then
	surPersonnage(player.Character)
end

return Maneges

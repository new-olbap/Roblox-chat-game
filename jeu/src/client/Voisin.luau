-- Le bouton de Roblox sur le joueur d'à côté : offrir, trinquer, soutenir… Un seul à la fois, sur le plus proche à qui on a quelque chose
-- à proposer. Il n'existe que sur l'appareil de celui qui le voit ; le serveur vérifie tout ce que l'appui lui envoie.
local Players = game:GetService("Players")

local Interface = require(script.Parent.Interface)
local player = Players.LocalPlayer

local Voisin = {}
type Offre = (Player) -> (string?, (() -> ())?) -- le texte du bouton et ce que fait l'appui, ou rien s'il n'y a rien à lui proposer
local offres: { { portee: number, f: Offre } } = {}

-- « portee » en studs. Pour un même joueur, la première offre ajoutée passe devant.
function Voisin.proposer(portee: number, f: Offre)
	table.insert(offres, { portee = portee, f = f })
end

local invite: ProximityPrompt? = nil
local agir: (() -> ())? = nil

-- Un nouveau bouton pour chaque joueur : Roblox détruit celui qui est posé sur un personnage qui réapparaît.
local function poser(corps: BasePart): ProximityPrompt
	local nouveau: ProximityPrompt = Interface.creer("ProximityPrompt", corps, { Name = "Voisin", RequiresLineOfSight = false })
	nouveau.Triggered:Connect(function()
		if agir then
			agir()
		end
	end)
	return nouveau
end

local function corpsDe(joueur: Player): BasePart?
	return joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function chercher()
	local ici, distance = corpsDe(player), math.huge
	local proche: BasePart?, texte: string, nom: string, portee = nil, "", "", 0
	agir = nil
	for _, joueur in Players:GetPlayers() do
		local la = joueur ~= player and corpsDe(joueur)
		local d = if ici and la then (la.Position - ici.Position).Magnitude else math.huge
		if d >= distance then
			continue
		end
		for _, offre in offres do
			if d <= offre.portee then
				local propose, action = offre.f(joueur)
				if propose then
					proche, distance, agir = la, d, action
					texte, nom, portee = propose, joueur.DisplayName, offre.portee
					break
				end
			end
		end
	end
	if invite and invite.Parent ~= proche then
		invite:Destroy()
		invite = nil
	end
	if proche then
		local bouton = invite or poser(proche)
		bouton.ActionText, bouton.ObjectText, bouton.MaxActivationDistance = texte, nom, portee
		invite = bouton
	end
end

task.spawn(function()
	while true do
		chercher()
		task.wait(0.2)
	end
end)

return Voisin

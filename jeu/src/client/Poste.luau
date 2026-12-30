-- Postes côté joueur : quand le serveur nous installe quelque part (attribut « Activite »), l'attraction prend l'écran.
-- À la fin, tout est rendu ici, une seule fois pour toutes les attractions : caméra, menu, invites.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local player = Players.LocalPlayer

local Poste = {}
local debuts: { [string]: () -> () -> () } = {}
local fin: (() -> ())? = nil
local glissement: Tween? = nil
local CHAMP = 70 -- celui de Roblox

-- « debut » installe l'écran de l'attraction et rend la fonction qui le range.
function Poste.quand(nom: string, debut: () -> () -> ())
	debuts[nom] = debut
end

-- Montre ou cache quelque chose, sur cet appareil seulement. Ce qui est caché revient tout seul à la fin de l'activité.
local caches: { [Instance]: boolean } = {}
function Poste.montrer(objet: Instance, visible: boolean)
	caches[objet] = if visible then nil else true
	for _, piece in objet:GetDescendants() do
		if piece:IsA("BasePart") or piece:IsA("Decal") then
			(piece :: any).LocalTransparencyModifier = if visible then 0 else 1
		end
	end
end
-- Quelqu'un debout devant la caméra cacherait le jeu : son corps ne se voit plus.
local function degager(vue: CFrame)
	for _, autre in Players:GetPlayers() do
		local perso = autre ~= player and autre.Character
		local corps = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if perso and corps then
			local p = vue:PointToObjectSpace(corps.Position)
			local devant = p.Z < 1 and p.Z > -10 and math.abs(p.X) < 1.5 - p.Z * 0.3
			if devant or caches[perso] then -- redit à chaque fois : il peut recevoir une crêpe entre-temps
				Poste.montrer(perso, not devant)
			end
		end
	end
end

-- Pose la caméra. « Focus » suit : la boucle des animations s'en sert pour savoir ce qui est loin.
function Poste.camera(cadre: CFrame, champ: number)
	if glissement then
		glissement:Cancel()
	end
	local camera = Workspace.CurrentCamera :: Camera
	camera.CameraType = Enum.CameraType.Scriptable
	if player.Character then
		Poste.montrer(player.Character, true) -- à la première personne, Roblox nous cache, puis ne nous remontre pas tant que la caméra est à nous
	end
	local t = TweenService:Create(
		camera,
		TweenInfo.new(if Anim.reduites() then 0 else 0.5),
		{ CFrame = cadre, Focus = cadre * CFrame.new(0, 0, -10), FieldOfView = champ }
	)
	glissement = t
	t:Play()
	task.spawn(function()
		while glissement == t do
			degager(cadre)
			task.wait(0.2)
		end
	end)
end

-- Rend la caméra à Roblox. Le glissement en cours est coupé d'abord, sinon il continuerait d'écrire.
local function rendreCamera()
	if glissement then
		glissement:Cancel()
		glissement = nil
	end
	for objet in table.clone(caches) do
		Poste.montrer(objet, true)
	end
	local camera = Workspace.CurrentCamera :: Camera
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
	camera.FieldOfView = CHAMP
	camera.CameraType = Enum.CameraType.Custom
end

-- Le siège où je suis vraiment. SeatPart peut rester rempli après un départ (bug de Roblox) : « Sit », lui, dit vrai.
function Poste.siege(): BasePart?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Sit then humanoid.SeatPart else nil
end

-- Dans la roue, sur le carrousel ou dans une activité, l'écran du joueur appartient à ce qu'il fait.
function Poste.occupe(): boolean
	local siege = Poste.siege()
	return player:GetAttribute("Activite") ~= nil or (siege ~= nil and siege:IsDescendantOf(Workspace.Carte.Attractions))
end

function Poste.quitter()
	Liaison.envoyer("Quitter")
end

-- La sortie est toujours là, à la même place, quelle que soit l'attraction. À la manette : B.
local sortie = Interface.bouton(Interface.gui, "Quitter", false, Poste.quitter, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.fromOffset(110, 48),
	Visible = false,
})
Poste.sortie = sortie
Interface.ecouter(function(entree)
	if entree.KeyCode == Enum.KeyCode.ButtonB and sortie.Visible and not Interface.occupee() then
		Poste.quitter()
	end
end)

local function changer()
	if fin then
		local ranger = fin
		fin = nil
		task.spawn(ranger)
	end
	rendreCamera()
	local nom = player:GetAttribute("Activite")
	Interface.menu.Visible = nom == nil
	sortie.Visible = nom ~= nil
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, nom == nil) -- sur PC, Roblox l'affiche à la place de « Quitter »
	Interface.touche(sortie, if Interface.manette() then "ButtonB" else nil)
	ProximityPromptService.Enabled = nom == nil
	GuiService.TouchControlsEnabled = true -- l'attraction peut les cacher ; ils reviennent toujours
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, nom == nil) -- Espace et A y servent à jouer : le corps mimerait un saut à chaque fois
	end
	Interface.fermer()
	local debut = nom and debuts[nom]
	if debut then
		fin = debut()
	end
end
player:GetAttributeChangedSignal("Activite"):Connect(changer)
player.CharacterAdded:Connect(function(perso)
	perso:WaitForChild("Humanoid")
	if player:GetAttribute("Activite") == nil then
		rendreCamera()
	end
end)

return Poste

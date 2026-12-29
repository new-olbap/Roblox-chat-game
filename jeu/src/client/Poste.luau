-- Postes côté joueur : quand le serveur nous installe quelque part (attribut « Activite »), l'attraction prend l'écran.
-- À la fin, tout est rendu ici, une seule fois pour toutes les attractions : caméra, menu, invites.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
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

-- Pose la caméra. « Focus » suit : la boucle des animations s'en sert pour savoir ce qui est loin.
function Poste.camera(cadre: CFrame, champ: number?, duree: number?)
	if glissement then
		glissement:Cancel()
	end
	local camera = Workspace.CurrentCamera :: Camera
	camera.CameraType = Enum.CameraType.Scriptable
	local t = TweenService:Create(
		camera,
		TweenInfo.new(if Anim.reduites() then 0 else duree or 0.5),
		{ CFrame = cadre, Focus = cadre * CFrame.new(0, 0, -10), FieldOfView = champ or CHAMP }
	)
	glissement = t
	t:Play()
end

-- Rend la caméra à Roblox. Le glissement en cours est coupé d'abord, sinon il continuerait d'écrire.
local function rendreCamera()
	if glissement then
		glissement:Cancel()
		glissement = nil
	end
	local camera = Workspace.CurrentCamera :: Camera
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
	camera.FieldOfView = CHAMP
	camera.CameraType = Enum.CameraType.Custom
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
UserInputService.InputBegan:Connect(function(entree)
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
	Interface.touche(sortie, if Interface.manette() then "ButtonB" else nil)
	ProximityPromptService.Enabled = nom == nil
	GuiService.TouchControlsEnabled = true -- l'attraction peut les cacher ; ils reviennent toujours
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

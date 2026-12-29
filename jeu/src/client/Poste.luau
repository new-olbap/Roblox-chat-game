-- Postes côté joueur : quand le serveur nous installe quelque part (attribut « Activite »), l'attraction prend l'écran.
-- À la fin, tout est rendu ici, une seule fois pour toutes les attractions : caméra, menu, invites.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local player = Players.LocalPlayer

local Poste = {}
local debuts: { [string]: () -> () -> () } = {}
local fin: (() -> ())? = nil
local CHAMP = (Workspace.CurrentCamera :: Camera).FieldOfView

-- « debut » installe l'écran de l'attraction et rend la fonction qui le range.
function Poste.quand(nom: string, debut: () -> () -> ())
	debuts[nom] = debut
end

function Poste.camera(cadre: CFrame, champ: number?)
	local camera = Workspace.CurrentCamera :: Camera
	camera.CameraType = Enum.CameraType.Scriptable
	local duree = if Anim.reduites() then 0 else 0.5
	TweenService:Create(camera, TweenInfo.new(duree), { CFrame = cadre, FieldOfView = champ or CHAMP }):Play()
end

function Poste.quitter()
	Liaison.envoyer("Quitter")
end

local function changer()
	if fin then
		local ranger = fin
		fin = nil
		task.spawn(ranger)
	end
	local camera = Workspace.CurrentCamera :: Camera
	if camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = CHAMP
	end
	local nom = player:GetAttribute("Activite")
	Interface.menu.Visible = nom == nil
	ProximityPromptService.Enabled = nom == nil
	Interface.fermer()
	local debut = nom and debuts[nom]
	if debut then
		fin = debut()
	end
end
player:GetAttributeChangedSignal("Activite"):Connect(changer)

return Poste

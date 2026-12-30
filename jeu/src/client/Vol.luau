-- Le Fly : un vol lent, sous un plafond. Le corps reste celui de Roblox, une seule force le porte : les murs et les toits l'arrêtent donc comme à pied.
-- Rien à demander au serveur : chaque appareil dirige déjà son propre corps, et voler ne donne ni pièce ni place.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Anim = require(script.Parent.Anim)
local Config = require(game:GetService("ReplicatedStorage").Commun.Config)
local Interface = require(script.Parent.Interface)
local Poste = require(script.Parent.Poste)
local Vignette = require(script.Parent.Vignette)
local player = Players.LocalPlayer

local Vol = {}
local DECOLLAGE = 0.8 -- secondes de montée au départ

-- Où aller ? « marche » : le manche ou les flèches, à plat. « regard » : le sens de la caméra. « hauteur » : au-dessus du sol.
-- On monte avec la touche du saut. En avançant, on suit aussi le regard, mais seulement s'il se lève ou plonge vraiment.
function Vol.vitesse(marche: Vector3, regard: Vector3, monte: boolean, hauteur: number): Vector3
	local plat = Vector3.new(regard.X, 0, regard.Z)
	local avance = if plat.Magnitude > 0.05 then marche:Dot(plat.Unit) else 0
	local pente = if regard.Y < -0.5 then (regard.Y + 0.5) / 0.4 elseif regard.Y > 0.15 then (regard.Y - 0.15) / 0.4 else 0
	local y = math.clamp((if monte then 1 else 0) + avance * pente, -1, 1) * Config.VOL.montee
	return marche * Config.VOL.vitesse + Vector3.new(0, math.min(y, Config.VOL.plafond - hauteur), 0) -- trop haut : il redescend tout seul
end

type Etat = { corps: BasePart, humanoid: Humanoid, point: Attachment, force: LinearVelocity, vitesse: Vector3, depuis: number, vu: number, depart: CFrame }
local vol: Etat? = nil
local sautA = -math.huge -- dernier appui sur le saut
UserInputService.JumpRequest:Connect(function()
	sautA = os.clock()
end)

local function essai(): boolean
	return player:GetAttribute("Essai_Fly") ~= nil
end
local function permis(): boolean
	return player:GetAttribute("Lot_Fly") == true or player:GetAttribute("Lot_VIP") == true or essai()
end

local function arreter()
	local v = vol
	if v then
		vol = nil
		v.force:Destroy()
		v.point:Destroy()
	end
end

local aide = false -- l'aide se lit une fois par visite
local function decoller()
	local perso = player.Character
	local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
	local corps = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if vol or not humanoid or not corps or humanoid.Health <= 0 or corps.Anchored then
		return
	end
	if Poste.occupe() then
		Interface.afficher("Finis d'abord ton tour.")
		return
	end
	if not aide and not essai() then -- la boutique explique déjà l'essai
		aide = true
		Interface.afficher("Garde le saut appuyé pour monter. Regarde vers le bas et avance pour descendre.")
	end
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping) -- debout s'il était assis, et un petit élan
	local point = Interface.creer("Attachment", corps, { Name = "Vol" })
	local force = Interface.creer("LinearVelocity", corps, {
		Name = "Vol",
		Attachment0 = point,
		MaxForce = 0, -- réglée à chaque image, plus bas
		VectorVelocity = Vector3.zero,
	})
	local maintenant = Workspace:GetServerTimeNow()
	vol = { corps = corps, humanoid = humanoid, point = point, force = force, vitesse = Vector3.zero, depuis = maintenant, vu = maintenant, depart = corps.CFrame }
end

Anim.ajouter(Vector3.zero, function(maintenant)
	local v = vol
	if not v then
		return
	end
	local decolle = maintenant - v.depuis < DECOLLAGE
	local monte = decolle or v.humanoid.Jump or os.clock() - sautA < 0.3
	local pose = not monte and v.humanoid.FloorMaterial ~= Enum.Material.Air -- les pieds touchent quelque chose : il marche à nouveau
	if not v.corps.Parent or v.humanoid.Health <= 0 or pose or (v.humanoid.Sit and not decolle) then
		arreter()
		return
	end
	local but = Vol.vitesse(v.humanoid.MoveDirection, (Workspace.CurrentCamera :: Camera).CFrame.LookVector, monte, v.corps.Position.Y)
	v.vitesse = v.vitesse:Lerp(but, 1 - math.exp(-5 * (maintenant - v.vu))) -- part et s'arrête en douceur
	v.vu = maintenant
	v.force.VectorVelocity = v.vitesse
	v.force.MaxForce = v.corps.AssemblyMass * 600 -- assez pour porter le corps, pas pour forcer un mur. Encore soudé à un siège, il pèserait « l'infini »
end, { portee = math.huge })

-- Le bouton : des ailes, près du pouce droit, au-dessus du saut sur un téléphone. V au clavier (F ouvre l'album du photomaton), L2 à la manette.
local function basculer()
	if vol then
		arreter()
	else
		decoller()
	end
end
local bouton = Interface.bouton(Interface.gui, "", false, basculer, {
	Name = "Vol",
	AnchorPoint = Vector2.new(1, 1),
	Size = UDim2.fromOffset(56, 48),
	Visible = false,
})
Vignette.dessiner(bouton, "Fly")

local function placer()
	local ecran = Interface.gui.AbsoluteSize
	local pouces = UserInputService.PreferredInput == Enum.PreferredInput.Touch and GuiService.TouchControlsEnabled
	local petit = math.min(ecran.X, ecran.Y) <= 500 -- la règle de Roblox pour la taille de son bouton de saut : 70 pixels, ou 120
	bouton.Position = if not pouces then UDim2.new(1, -16, 1, -16) elseif petit then UDim2.new(1, -32, 1, -104) else UDim2.new(1, -82, 1, -226)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placer)
GuiService:GetPropertyChangedSignal("TouchControlsEnabled"):Connect(placer)
Interface.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placer)
placer()

local function rafraichir()
	bouton.Visible = permis() and Interface.menu.Visible -- caché pendant une activité, ou derrière une fenêtre
	Interface.touche(bouton, if Interface.manette() then "ButtonL2" else nil)
end
Interface.menu:GetPropertyChangedSignal("Visible"):Connect(rafraichir)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(rafraichir)
Interface.ecouter(function(entree)
	if bouton.Visible and (entree.KeyCode == Enum.KeyCode.V or entree.KeyCode == Enum.KeyCode.ButtonL2) then
		basculer()
	end
end)

local essayait = false
player.AttributeChanged:Connect(function(cle)
	if cle == "Activite" or not permis() then
		local v = vol
		arreter()
		if v and essayait and cle == "Essai_Fly" then
			v.corps.AssemblyLinearVelocity = Vector3.zero
			v.corps.CFrame = v.depart -- l'essai est fini : jamais laissé sur un toit d'où il ne saurait pas descendre
		end
	end
	if cle == "Essai_Fly" then
		essayait = essai()
		if essayait then
			decoller()
		end
	end
	rafraichir()
end)
rafraichir()

return Vol

local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Reseau = ReplicatedStorage:WaitForChild("Reseau")
local Notif = Reseau:WaitForChild("Notif") :: RemoteEvent
local Echange = Reseau:WaitForChild("Echange") :: RemoteFunction
local Reglage = Reseau:WaitForChild("Reglage") :: RemoteEvent
local Carte = Workspace:WaitForChild("Carte")
local player = Players.LocalPlayer

local NUIT = Color3.fromRGB(30, 24, 66)
local ROSE = Color3.fromRGB(196, 24, 105)
local VIOLET = Color3.fromRGB(94, 62, 190)
local BLANC = Color3.new(1, 1, 1)

local gui = Instance.new("ScreenGui")
gui.Name = "Fete"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function creer(classe: string, parent: Instance, props: { [string]: any }): any
	local objet = Instance.new(classe :: any) :: any
	for cle, valeur in props do
		objet[cle] = valeur
	end
	objet.Parent = parent
	return objet
end

local function texte(classe: string, parent: Instance, props: { [string]: any }): any
	local objet = creer(classe, parent, {
		Font = Enum.Font.FredokaOne,
		TextColor3 = BLANC,
		TextSize = 18,
		TextWrapped = true,
		BackgroundColor3 = NUIT,
		BorderSizePixel = 0,
	})
	for cle, valeur in props do
		objet[cle] = valeur
	end
	creer("UICorner", objet, { CornerRadius = UDim.new(0, 10) })
	return objet
end

local animations = texte("TextButton", gui, {
	Position = UDim2.new(0, 12, 0.5, -102),
	Size = UDim2.fromOffset(150, 44),
	BackgroundColor3 = VIOLET,
	TextSize = 16,
})
local solde = texte("TextLabel", gui, {
	Position = UDim2.new(0, 12, 0.5, -52),
	Size = UDim2.fromOffset(150, 52),
	TextSize = 16,
})
local bouton = texte("TextButton", gui, {
	Position = UDim2.new(0, 12, 0.5, 6),
	Size = UDim2.fromOffset(150, 44),
	BackgroundColor3 = ROSE,
	Text = "Lots et boutique",
	TextSize = 16,
})
local message = texte("TextLabel", gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 16),
	Size = UDim2.new(0.6, 0, 0, 44),
	Visible = false,
	ZIndex = 2, -- devant le panneau des lots, qui monte jusque-là sur téléphone
})
creer("UISizeConstraint", message, { MaxSize = Vector2.new(440, 60) })
local tir = texte("TextLabel", gui, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -20),
	Size = UDim2.fromOffset(260, 44),
	BackgroundColor3 = VIOLET,
	Visible = false,
})

local numeroMessage = 0
local function afficher(contenu: string)
	numeroMessage += 1
	local n = numeroMessage
	message.Text = contenu
	message.Visible = true
	task.delay(4, function()
		if numeroMessage == n then
			message.Visible = false
		end
	end)
end
Notif.OnClientEvent:Connect(afficher)

-- Panneau des lots et de la boutique : il ne s'ouvre jamais tout seul.
local panneau = creer("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.92, 0.8),
	BackgroundColor3 = NUIT,
	BorderSizePixel = 0,
	Visible = false,
})
creer("UICorner", panneau, { CornerRadius = UDim.new(0, 10) })
creer("UISizeConstraint", panneau, { MaxSize = Vector2.new(460, 520) })
local fermer = texte("TextButton", panneau, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -8, 0, 8),
	Size = UDim2.fromOffset(96, 44),
	BackgroundColor3 = VIOLET,
	Text = "Fermer",
})
local liste = creer("ScrollingFrame", panneau, {
	Position = UDim2.fromOffset(12, 60),
	Size = UDim2.new(1, -24, 1, -72),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 6,
})
creer("UIListLayout", liste, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })

local ordre = 0
local function rangee(classe: string, contenu: string, couleur: Color3): any
	ordre += 1
	return texte(classe, liste, {
		LayoutOrder = ordre,
		Size = UDim2.new(1, -10, 0, 46),
		BackgroundColor3 = couleur,
		BackgroundTransparency = if classe == "TextLabel" then 1 else 0,
		Text = contenu,
	})
end

local rafraichir: { () -> () } = {}
rangee("TextLabel", "Lots à échanger contre des tickets", NUIT)
for _, lot in Config.LOTS do
	local ligne = rangee("TextButton", "", VIOLET)
	table.insert(rafraichir, function()
		local etat = `{lot.prix} tickets`
		if player:GetAttribute("Lot_" .. lot.cle) then
			etat = if lot.genre ~= "accessoire"
				then "obtenu"
				elseif player:GetAttribute("Porte") == lot.cle then "ranger"
				else "mettre"
		end
		ligne.Text = `{lot.nom} : {etat}`
	end)
	ligne.Activated:Connect(function()
		afficher(Echange:InvokeServer(lot.cle))
	end)
end

rangee("TextLabel", "Boutique (Robux)", NUIT)
local function vendre(article: any, demander: () -> (), cle: string?)
	local ligne = rangee("TextButton", "", ROSE)
	table.insert(rafraichir, function()
		local etat = if article.id == 0 then "bientôt" else `{article.robux} Robux`
		if cle and player:GetAttribute("Lot_" .. cle) then
			etat = "obtenu"
		end
		ligne.Text = `{article.nom} : {etat}`
	end)
	ligne.Activated:Connect(function()
		if article.id == 0 then
			afficher("Bientôt disponible !")
		elseif not (cle and player:GetAttribute("Lot_" .. cle)) then
			demander()
		end
	end)
end
for _, pass in Config.PASS do
	vendre(pass, function()
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end, pass.cle)
end
for _, produit in Config.PRODUITS do
	vendre(produit, function()
		MarketplaceService:PromptProductPurchase(player, produit.id)
	end)
end

local function basculer()
	panneau.Visible = not panneau.Visible
end
bouton.Activated:Connect(basculer)
fermer.Activated:Connect(basculer)
local comptoir = Carte:WaitForChild("Lots"):WaitForChild("Comptoir")
comptoir:WaitForChild("Ouvrir").Triggered:Connect(basculer)

-- Réglage « animations réduites » : celui de Roblox au départ, puis le dernier choix du joueur.
local function reduire(reduites: boolean)
	player:SetAttribute("AnimReduites", reduites)
	Reglage:FireServer(reduites)
end
if player:GetAttribute("AnimReduites") == nil then
	player:SetAttribute("AnimReduites", GuiService.ReducedMotionEnabled)
end
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	reduire(GuiService.ReducedMotionEnabled)
end)
animations.Activated:Connect(function()
	reduire(not player:GetAttribute("AnimReduites"))
end)
table.insert(rafraichir, function()
	animations.Visible = player:GetAttribute("Pieces") ~= nil -- avant ça, le serveur ne peut pas garder le choix
	animations.Text = "Animations : " .. (if player:GetAttribute("AnimReduites") then "réduites" else "toutes")
end)

local function toutRafraichir()
	solde.Text = `{player:GetAttribute("Pieces") or 0} pièces\n{player:GetAttribute("Tickets") or 0} tickets`
	for _, f in rafraichir do
		f()
	end
end
player.AttributeChanged:Connect(function(nom)
	if nom ~= "Score" and nom ~= "FinTir" then
		toutRafraichir()
	end
end)
toutRafraichir()

-- Stand de tir : vue de face, puis retour à la caméra normale.
local ping = creer("Sound", gui, { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.4 })
player:GetAttributeChangedSignal("Score"):Connect(function()
	if (player:GetAttribute("Score") or 0) > 0 then
		ping:Play()
	end
end)
player:GetAttributeChangedSignal("Ligne"):Connect(function()
	local camera = Workspace.CurrentCamera
	local nom = player:GetAttribute("Ligne")
	tir.Visible = nom ~= nil
	if nom then
		panneau.Visible = false
		local vue = Carte.StandTir.Lignes:WaitForChild(nom):WaitForChild("Vue") :: BasePart
		camera.CameraType = Enum.CameraType.Scriptable
		local duree = if player:GetAttribute("AnimReduites") then 0 else 0.5
		TweenService:Create(camera, TweenInfo.new(duree), { CFrame = vue.CFrame }):Play()
	else
		camera.CameraType = Enum.CameraType.Custom
	end
end)

RunService.PreRender:Connect(function()
	if tir.Visible then
		local reste = math.max(0, math.ceil((player:GetAttribute("FinTir") or 0) - Workspace:GetServerTimeNow()))
		tir.Text = `Touche les cibles !  {player:GetAttribute("Score") or 0} pts, {reste} s`
	end
end)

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
local panneau = texte("Frame" , gui, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.92, 0.8),
	Visible = false,
} )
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
		TweenService:Create(camera, TweenInfo.new(0.5), { CFrame = vue.CFrame }):Play()
	else
		camera.CameraType = Enum.CameraType.Custom
	end
end)

-- Manèges animés ici, à la même heure pour tous : mouvement fluide et synchronisé.
type Piece = { part: BasePart, cf: CFrame, centreCabine: Vector3? }
local maneges: { { centre: CFrame, axeY: boolean, periode: number, pieces: { Piece } } } = {}
for _, attraction in Carte:WaitForChild("Attractions"):GetChildren() do
	local centre = (attraction:WaitForChild("Centre") :: BasePart).CFrame
	local axeY = attraction:GetAttribute("AxeY") == true
	local pieces: { Piece } = {}
	for _, objet in attraction:WaitForChild("Tourne"):GetDescendants() do
		if objet:IsA("BasePart") then
			table.insert(pieces, { part = objet, cf = objet.CFrame })
		end
	end
	for _, cabine in attraction:WaitForChild("Cabines"):GetChildren() do
		local pivot = (cabine:WaitForChild("Pivot") :: BasePart).Position
		for _, objet in cabine:GetDescendants() do
			if objet:IsA("BasePart") then
				table.insert(pieces, { part = objet, cf = objet.CFrame, centreCabine = if axeY then nil else pivot })
			end
		end
	end
	table.insert(maneges, {
		centre = centre,
		axeY = axeY,
		periode = attraction:GetAttribute("Periode") :: number,
		pieces = pieces,
	})
end

RunService.PreRender:Connect(function()
	local maintenant = Workspace:GetServerTimeNow()
	for _, m in maneges do
		local angle = (maintenant % m.periode) / m.periode * 2 * math.pi
		local rotation = if m.axeY then CFrame.Angles(0, angle, 0) else CFrame.Angles(0, 0, angle)
		local transforme = m.centre * rotation * m.centre:Inverse()
		local parts: { BasePart }, cadres: { CFrame } = {}, {}
		for _, p in m.pieces do
			-- Une cabine suit la roue mais reste droite.
			local cadre = if p.centreCabine then p.cf + (transforme * p.centreCabine - p.centreCabine) else transforme * p.cf
			if p.part:IsA("Seat") then
				p.part.CFrame = cadre -- entraîne aussi le joueur assis
			else
				table.insert(parts, p.part)
				table.insert(cadres, cadre)
			end
		end
		Workspace:BulkMoveTo(parts, cadres, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if tir.Visible then
		local reste = math.max(0, math.ceil((player:GetAttribute("FinTir") or 0) - maintenant))
		tir.Text = `Touche les cibles !  {player:GetAttribute("Score") or 0} pts, {reste} s`
	end
end)

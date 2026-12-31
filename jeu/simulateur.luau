-- Petit faux Roblox : joue les VRAIS scripts de la place (serveur et joueurs) avec Lune, sans Studio. Sévère exprès : ce que Roblox
-- refuserait est une erreur (propriété inconnue ou en lecture seule, mauvais type, méthode du serveur chez un joueur…), et une erreur
-- dans un script arrête l'essai. À lire aussi : essais/outils.luau (O) ; exemples dans essais/simulateur.luau.
--
-- DÉROULEMENT
--   local sim = O.nouveau()                    la place, avec son script serveur lancé. { magasin = autre.magasin } : un deuxième serveur
--   local ana = sim.arriver("Ana", options)    un joueur entre ; rend son monde (voir plus bas). Options, toutes facultatives :
--      id, amis = { id, … }, pass = { id, … }, micro = true, ecran = Vector2 (1280 x 720), materiel = "Touch", mouvementReduit = true,
--      sansAnimations = true (ses scripts ne tournent pas), fantome = true (vu des autres, mais sans appareil : rend nil)
--   sim.avancer(2)                             2 s de jeu, par images de sim.pas (1/60 s). sim.avancer(2, f) : f après chaque image
--   sim.heure                                  l'heure du serveur (GetServerTimeNow), qu'on peut avancer d'un coup
--   sim.reapparaitre("Ana")   sim.partir("Ana")   sim.fermer() (joue BindToClose)
--
-- CE QUE FAIT UN JOUEUR
--   sim.appuyer("Ana", invite)                 un ProximityPrompt. Erreur s'il est coupé ; la distance n'est pas vérifiée
--   sim.toucher("Ana", bouton)                 un bouton de l'écran. Erreur s'il est caché, lui ou un parent (mais pas si un autre cadre
--                                              le recouvre). 3e valeur "Begin" ou "End" : appui tenu
--   sim.survoler("Ana", bouton)                la souris passe dessus sans appuyer ; nil : elle s'en va
--   sim.entree("Ana", { KeyCode = … })         clavier, souris, doigt, manette : UserInputType, KeyCode, Position (compte sous la barre
--      du haut, comme InputObject.Position), Delta, doigt = 2 (le second), prisParInterface = true, etat = "Begin", "Change" ou "End".
--      Sans etat : appui bref, ou mouvement pour MouseMovement, MouseWheel et les sticks
--   sim.materiel("Ana", "Gamepad")             change d'appareil : "KeyboardAndMouse", "Touch" ou "Gamepad"
--   O.corps(ana, "Ana").CFrame = …             se déplace : debout, c'est son appareil qui commande, sauf racine ancrée par le serveur
--   sim.sauter("Ana", latence, retardSoudure)  descend de son siège ; le serveur l'apprend après la latence (0,1 s)
--   sim.parler("Ana", 0.05)                    parle dans son micro à ce volume, jusqu'à sim.parler("Ana", 0)
--   sim.acheter("Ana", idProduit)              paie en Robux ; rend { reponse, essais, PurchaseId }. Sans PurchaseGranted, Roblox redemande
--                                              au prochain achat, au retour du joueur, ou à sim.relancerAchats("Ana")
-- PANNES
--   sim.magasinEnPanne = true                  ou "apres" : c'est écrit, mais l'appel échoue. sim.magasinLatence = 0.3 : secondes d'attente
--   sim.amisEnPanne = true   sim.amisLatence = 0.3   sim.passEnPanne = true   sim.prixEnPanne = true   sim.horsVente = { id, … } (articles retirés de la vente)   sim.seatPartBloque = true (SeatPart ne se vide pas en se levant)   sim.siegeTardif = true (« Seated » arrive avant SeatPart)   sim.motsFiltres = { "mot à cacher" }
--   sim.imagesInterdites = true (EditableImage refusé, comme dans un jeu publié sans le réglage), sim.planchesPermises = 1 (plus de mémoire
--   après la première), sim.imagesPerdues = true (une image envoyée sur Roblox ne se charge pas)
--   sim.capture = "refusee", "muette" (jamais de réponse) ou "panne"   sim.partageInterdit = true   sim.corpsEnPanne = true (CreateHumanoidModelFromUserIdAsync)
--
-- CE QUI S'EST PASSÉ
--   sim.magasin.NomDuMagasin[cle]              les valeurs gardées, à lire ou à écrire (avec une portée : sim.magasin["nom/portée"])
--   sim.sons { heure, monde, son } (lancé par le serveur : une ligne par monde)   sim.avertissements (des textes)
--   sim.emissions { heure, monde, gerbe, nombre } (particules ; Clear : nombre = 0)
--   sim.messages { joueur, texte } (FireClient, Kick, DisplaySystemMessage)   sim.demandes { joueur, genre, id } (achats, invitations, images partagées)
--
-- UN MONDE : sim.serveur, sim.clientDe.Ana ou chacun de sim.clients. Le même objet y a un exemplaire différent, comme en vrai.
--   jeu (game), joueur, camera, nom (nil : serveur), assisSur[humanoid] = siège, parCle["joueur:Ana"], ["perso:Ana"], ["humanoid:Ana"]
--   monde.double(objet, autre)                 l'exemplaire de cet objet dans un autre monde
--   monde.jouer(function(env, …) end, …)       joue ce code comme un script de ce monde : env.game, env.Instance, env.task… L'essai,
--                                              lui, peut tout lire et tout écrire, même ce que Roblox réserve (TimeLength, AbsoluteSize…)
--   monde.tirer(objet, "Touched", …)           fait arriver un événement que rien ne simule : Touched, MessageReceived, PromptShown…
--   monde.require(module)   monde.lancer(script)   monde.asseoir(siege, humanoid)   monde.lever(humanoid)
--   monde.cachePar(objet)                      ce qui cache un objet d'interface (texte), nil s'il se voit
--
-- FIDÈLE : la recopie serveur → joueurs, les corps R15 (articulations, soudures, objets tenus, IKControl, assis), les Tween, la caméra,
-- les rayons et volumes sur boîtes orientées, les commandes, la voix (fils, portée, RmsLevel), les sauvegardes et les achats.
-- PAS SIMULÉ : gravité, chocs, Touched, s'asseoir en marchant sur un siège ; animations (on sait seulement laquelle joue) ; largeur des textes et mise en
-- page des listes (UIListLayout, AutomaticSize ne changent pas AbsoluteSize) ; durée d'un son (1 s, sauf si l'essai écrit TimeLength) ;
-- GetMouse, OrderedDataStore, requêtes HTTP, MemoryStore, MessagingService, TeleportService. Une méthode absente le dit : vérifie-la
-- dans la doc de Roblox avant de l'ajouter. Lune refuse « 2 * vecteur » : écris « vecteur * 2 ».

local fs, luau, rbx, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde")
local V3, V2, CF, Angles = rbx.Vector3.new, rbx.Vector2.new, rbx.CFrame.new, rbx.CFrame.Angles
local IDENTITE, ZERO = rbx.CFrame.identity, rbx.Vector3.zero
local ASSIS = CF(0, 2, 0) -- Roblox soude le joueur 2 studs au-dessus du siège
local ARRIVEE = CF(0, 3, 36)
local BARRE = 58 -- barre du haut de Roblox, en pixels

local function ensemble(mots: string): { [string]: boolean }
	local t = {}
	for mot in mots:gmatch("%S+") do
		t[mot] = true
	end
	return t
end
-- La faute est dans le script ou dans l'essai : on donne sa ligne, pas celle du simulateur.
local ICI = debug.info(1, "s")
local function erreur(texte: string): never
	local niveau = 2
	while true do
		local source, ligne = debug.info(niveau, "sl")
		if not source then
			return error(texte, 0)
		elseif source ~= ICI and source ~= "[C]" then
			return error(`{source}:{ligne}: {texte}`, 0)
		end
		niveau += 1
	end
end
local function copie(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local t = {}
	for k, x in v do
		t[k] = copie(x)
	end
	return t
end

-- 1. Ce que Roblox connaît : classes, propriétés, énumérations --------------------------------------------------

-- Nos objets sont des tables : les scripts doivent croire que ce sont de vrais objets Roblox.
local VERROU = "The metatable is locked"
local TYPES: { [any]: string } = { [VERROU] = "Instance" }
local function typeDe(v: any): string
	local t = typeof(v)
	if t ~= "table" then
		return t
	end
	local mt = getmetatable(v)
	return mt and TYPES[mt] or "table"
end
local function interne(v: any): any -- l'objet du simulateur derrière ce que manipule un script
	return if type(v) == "table" and getmetatable(v) == VERROU then v[1] else nil
end

-- Plus récent que la base de Lune (0.694) : relevé dans la doc de Roblox le 29/12/2026.
local ENUMS_RECENTS: { [string]: { [string]: number } } = {
	ApplyShadowMode = { Shape = 0, Text = 1 },
	CompressionAlgorithm = { Zstd = 0 },
	CreateContentResult = { Success = 1, PermissionDenied = 2, UploadFailed = 3, StorageLimitExceeded = 4, Unknown = 5 },
	ParticleEmitter2DEmissionMode = { Point = 0, BoundingBox = 1 },
	InputSink = { None = 0, Activate = 1, All = 100 },
	DistanceAttenuationMode = { Custom = 0, InverseTapered = 1, Linear = 2, LinearSquared = 3, Inverse = 4 },
	GradientTileMode = { Clamp = 0, Repeat = 1, Mirror = 2 },
	GradientType = { Linear = 0, Radial = 1, Conical = 2, Elliptical = 3 },
	StepFrequency = { Hz60 = 0, Hz30 = 1, Hz15 = 2, Hz10 = 3, Hz5 = 4, Hz1 = 5 },
	ScreenshotCaptureResult = { Success = 0, OtherError = 1, NoDeviceSupport = 2, NoSpaceOnDevice = 3 },
	CoreGuiType = { PlayerList = 0, Health = 1, Backpack = 2, Chat = 3, All = 4, EmotesMenu = 5, SelfView = 6, Captures = 7, AvatarSwitcher = 8, ExperienceShop = 9 },
}
local CLASSES_RECENTES = { UIShadow = "UIComponent", ParticleEmitter2D = "Instance", EncodingService = "Instance" }
local SERVICES_RECENTS = ensemble("EncodingService")
local PROPS_RECENTES = {
	UIShadow = "BlurRadius:UDim Color:Color3 Enabled:Bool Inset:Bool Mode:ApplyShadowMode Offset:UDim2 ShowBehindParent:Bool "
		.. "Spread:UDim2 Transparency:Float32 ZIndex:Int32",
	ParticleEmitter2D = "Acceleration:Vector2 Blend:Float32 Brightness:Float32 Color:ColorSequence Drag:Float32 EmissionAngle:Float32 "
		.. "EmissionMode:ParticleEmitter2DEmissionMode EmissionOffset:Vector2 EmissionSpread:Vector2 Enabled:Bool Lifetime:NumberRange "
		.. "LightInfluence:Float32 LockedToParent:Bool Rate:Float32 RotSpeed:NumberRange Rotation:NumberRange Size:NumberSequence "
		.. "Speed:NumberRange SpreadAngle:Float32 Squash:NumberSequence TextureContent:Content TimeScale:Float32 "
		.. "Transparency:NumberSequence ZIndex:Int32",
	AnimationConstraint = "AngularDamping:Float32 AngularStrength:Float32 LinearDamping:Float32 LinearStrength:Float32",
	AudioEmitter = "DistanceAttenuationBounds:NumberRange DistanceAttenuationMode:DistanceAttenuationMode",
	UICorner = "BottomLeftRadius:UDim BottomRightRadius:UDim TopLeftRadius:UDim TopRightRadius:UDim",
	GuiObject = "InputSink:InputSink",
	UIGradient = "Scale:Float32 TileMode:GradientTileMode Type:GradientType",
	Beam = "TextureContent:Content",
	Trail = "TextureContent:Content",
	ParticleEmitter = "TextureContent:Content FlipbookBlendFrames:Bool",
	Decal = "Rotation:Float32",
	AudioPlayer = "AutoPlay:Bool",
	Lighting = "LightingStyle:Enum.LightingStyle PrioritizeLightingQuality:Bool",
}
local FIGEES = ensemble("SurfaceAppearance MaterialVariant TerrainDetail") -- leurs images ne se changent que dans Studio

local enumeration, interner
do
	-- Roblox n'a qu'un exemplaire de chaque EnumItem, qui peut servir de clé dans une table. Lune en refait un à chaque lecture.
	local Enumeration, ItemRecent = {} :: any, {} :: any
	TYPES[Enumeration], TYPES[ItemRecent] = "Enum", "EnumItem"
	local METHODES_ENUM = {
		GetEnumItems = function(e)
			return table.clone(e[1])
		end,
		FromName = function(e, nom)
			return rawget(e, nom)
		end,
		FromValue = function(e, valeur)
			for _, item in e[1] do
				if item.Value == valeur then
					return item
				end
			end
			return nil
		end,
	}
	function Enumeration.__index(e, nom)
		return METHODES_ENUM[nom] or erreur(`{nom} n'existe pas dans Enum.{e[2]}`)
	end
	function Enumeration.__tostring(e)
		return e[2]
	end
	function ItemRecent.__tostring(item)
		return `Enum.{item.EnumType}.{item.Name}`
	end

	local ENUMS = {} :: { [string]: any }
	function enumeration(nom: string): any -- nil si Roblox ne la connaît pas
		local e = ENUMS[nom]
		if e == nil then
			e = setmetatable({}, Enumeration)
			local items = {}
			for n, valeur in ENUMS_RECENTS[nom] or {} do
				table.insert(items, setmetatable({ Name = n, Value = valeur, EnumType = e }, ItemRecent))
			end
			if not ENUMS_RECENTS[nom] then
				local ok, natifs = pcall(function()
					return (rbx.Enum :: any)[nom]:GetEnumItems()
				end)
				if not ok then
					ENUMS[nom] = false
					return nil
				end
				items = natifs
			end
			table.sort(items, function(a, b)
				return a.Value < b.Value
			end)
			for _, item in items do
				e[item.Name] = item
			end
			e[1], e[2] = items, nom
			ENUMS[nom] = e
		end
		return e or nil
	end
	function interner(item: any): any
		return if type(item) == "table" then item else enumeration(tostring(item.EnumType):sub(6))[item.Name]
	end
end
local E = setmetatable({}, {
	__index = function(t, nom)
		local e = enumeration(nom) or erreur(`Enum.{nom} n'existe pas`)
		t[nom] = e
		return e
	end,
}) :: any

-- Remplies plus bas : ce que le simulateur joue lui-même, classe par classe.
local METHODES, SPECIALES, DEFAUTS = {} :: any, {} :: any, {} :: any
local COTES = {} :: { [string]: string } -- membres réservés au serveur ou au joueur
local EVENEMENTS = {
	Object = "Changed",
	Instance = "AncestryChanged AttributeChanged ChildAdded ChildRemoved DescendantAdded DescendantRemoving Destroying StyledPropertiesChanged",
	BasePart = "TouchEnded Touched",
	Humanoid = "ApplyDescriptionFinished Climbing Died FallingDown FreeFalling GettingUp HealthChanged Jumping MoveToFinished "
		.. "PlatformStanding Ragdoll Running Seated StateChanged StateEnabledChanged Strafing Swimming Touched",
	Player = "CharacterAdded CharacterAppearanceLoaded CharacterRemoving Chatted Idled OnTeleport",
	Players = "PlayerAdded PlayerMembershipChanged PlayerRemoving UserSubscriptionStatusChanged",
	ProximityPrompt = "IndicatorHidden IndicatorShown PromptButtonHoldBegan PromptButtonHoldEnded PromptHidden PromptShown TriggerEnded Triggered",
	ProximityPromptService = "IndicatorHidden IndicatorShown PromptButtonHoldBegan PromptButtonHoldEnded PromptHidden PromptShown "
		.. "PromptTriggerEnded PromptTriggered",
	ClickDetector = "MouseClick MouseHoverEnter MouseHoverLeave RightMouseClick",
	GuiObject = "InputBegan InputChanged InputEnded MouseEnter MouseLeave MouseMoved MouseWheelBackward MouseWheelForward SelectionGained "
		.. "SelectionLost TouchLongPress TouchPan TouchPinch TouchRotate TouchSwipe TouchTap",
	GuiButton = "Activated MouseButton1Click MouseButton1Down MouseButton1Up MouseButton2Click MouseButton2Down MouseButton2Up SecondaryActivated",
	TextBox = "FocusLost Focused ReturnPressedFromOnScreenKeyboard",
	UserInputService = "DeviceAccelerationChanged DeviceGravityChanged DeviceRotationChanged GamepadConnected GamepadDisconnected InputBegan "
		.. "InputChanged InputEnded JumpRequest LastInputTypeChanged PointerAction TextBoxFocusReleased TextBoxFocused TouchDrag TouchEnded "
		.. "TouchLongPress TouchMoved TouchPan TouchPinch TouchRotate TouchStarted TouchSwipe TouchTap TouchTapInWorld WindowFocusReleased WindowFocused",
	ContextActionService = "LocalToolEquipped LocalToolUnequipped",
	GuiService = "MenuClosed MenuOpened",
	RunService = "Heartbeat Misprediction PostSimulation PreAnimation PreRender PreSimulation RenderStepped Rollback Stepped",
	DataModel = "Loaded",
	Workspace = "PersistentLoaded",
	Sound = "DidLoop Ended Loaded Paused Played Resumed Stopped",
	AudioPlayer = "Ended Looped WiringChanged",
	AudioTextToSpeech = "Ended Looped WiringChanged",
	AudioAnalyzer = "WiringChanged",
	AudioDeviceInput = "WiringChanged",
	AudioEmitter = "WiringChanged",
	AudioListener = "WiringChanged",
	BaseRemoteEvent = "OnClientEvent OnServerEvent",
	BindableEvent = "Event",
	Tool = "Activated Deactivated Equipped Unequipped",
	TweenBase = "Completed",
	Animator = "AnimationPlayed",
	AnimationTrack = "DidLoop Ended KeyframeReached Stopped",
	MarketplaceService = "PromptBulkPurchaseFinished PromptBundlePurchaseFinished PromptGamePassPurchaseFinished PromptPremiumPurchaseFinished "
		.. "PromptProductPurchaseFinished PromptPurchaseFinished PromptRobloxSubscriptionPurchaseFinished PromptSubscriptionPurchaseFinished",
	CollectionService = "TagAdded TagRemoved",
	TextChatService = "BubbleDisplayed MessageReceived SendingMessage",
	TextChannel = "MessageReceived",
	Camera = "InterpolationFinished",
	Lighting = "LightingChanged",
	Team = "PlayerAdded PlayerRemoved",
	InputAction = "Pressed Released StateChanged",
	HapticEffect = "Ended",
	DragDetector = "DragContinue DragEnd DragStart",
	UIDragDetector = "DragContinue DragEnd DragStart",
	UIPageLayout = "PageEnter PageLeave Stopped",
	VideoFrame = "DidLoop Ended Loaded Paused Played",
	TeleportService = "LocalPlayerArrivedFromTeleport TeleportInitFailed",
} :: any
for nom, liste in EVENEMENTS do
	EVENEMENTS[nom] = ensemble(liste)
end
-- Ce qui n'est jamais recopié du serveur vers les joueurs, ou que le simulateur tient à jour dans chaque monde.
local LOCALES = ensemble("LocalTransparencyModifier Transform MoveDirection SeatPart Occupant TimePosition CurrentCamera AbsoluteSize AbsolutePosition")

local classe
do
	local db = rbx.getReflectionDatabase()
	local CLASSES = {} :: { [string]: any }
	local JOINTS = { JointInstance = "pièces", WeldConstraint = "pièces", AnimationConstraint = "attaches", RigidConstraint = "attaches" }
	function classe(nom: string): any -- nil si Roblox ne la connaît pas
		local c = CLASSES[nom]
		if c == nil then
			local sur, base = CLASSES_RECENTES[nom], nil
			if not sur then
				base = db:GetClass(nom)
				if not base or base.Name ~= nom then
					CLASSES[nom] = false
					return nil
				end
				sur = base.Superclass
			end
			local parent = if sur and sur ~= "" then classe(sur) else nil
			c = { nom = nom, sur = parent, base = base, est = if parent then table.clone(parent.est) else {}, membres = {}, etiquettes = {} }
			c.est[nom] = true
			for _, e in if base then base.Tags else {} do
				c.etiquettes[e] = true
			end
			c.etiquettes.Service = c.etiquettes.Service or SERVICES_RECENTS[nom]
			c.cachee = c.etiquettes.NotReplicated == true -- ServerStorage, Camera, PlayerScripts…
			c.joint = JOINTS[nom] or (parent and parent.joint)
			CLASSES[nom] = c
		end
		return c or nil
	end
end
local VIDES = {
	Bool = false,
	Int32 = 0,
	Int64 = 0,
	Float32 = 0,
	Float64 = 0,
	String = "",
	BinaryString = "",
	ContentId = "",
	Content = rbx.Content.none,
	Vector2 = rbx.Vector2.zero,
	Vector3 = ZERO,
	CFrame = IDENTITE,
	Color3 = rbx.Color3.new(),
	BrickColor = rbx.BrickColor.new("Medium stone grey"),
	UDim = rbx.UDim.new(),
	UDim2 = rbx.UDim2.new(),
	Rect = rbx.Rect.new(0, 0, 0, 0),
	NumberRange = rbx.NumberRange.new(0),
	NumberSequence = rbx.NumberSequence.new(0),
	ColorSequence = rbx.ColorSequence.new(rbx.Color3.new(1, 1, 1)),
	Font = rbx.Font.new("rbxasset://fonts/families/SourceSansPro.json"),
} :: { [string]: any }
-- La base de Lune oublie ces valeurs de départ, et le premier choix de l'énumération n'est pas le bon.
DEFAUTS.WeldConstraint = { Enabled = true }
DEFAUTS.Part = { Shape = E.PartType.Block }
DEFAUTS.FaceInstance = { Face = E.NormalId.Front }
DEFAUTS.SurfaceGui = { Face = E.NormalId.Front }
DEFAUTS.UIGridStyleLayout = { HorizontalAlignment = E.HorizontalAlignment.Left, VerticalAlignment = E.VerticalAlignment.Top }
DEFAUTS.UIListLayout = { FillDirection = E.FillDirection.Vertical }
DEFAUTS.TextBox = { CursorPosition = -1, SelectionStart = -1 }
local function defaut(c: any, m: any): any
	local d = c.defauts
	if not d then
		d = {}
		for nom, valeur in if c.base then c.base.DefaultProperties else {} do
			d[nom] = valeur
		end
		local chaine, q = {}, c
		while q do
			table.insert(chaine, 1, q)
			q = q.sur
		end
		for _, parent in chaine do
			for nom, valeur in DEFAUTS[parent.nom] or {} do
				d[nom] = valeur
			end
		end
		c.defauts = d
	end
	local v = d[m.nom]
	if v == nil then
		v = if m.enum then m.enum[1][1] else VIDES[m.type]
		d[m.nom] = v
	elseif m.enum and type(v) ~= "table" and not rawequal(v, m.enum[v.Name]) then
		v = interner(v)
		d[m.nom] = v
	end
	return v
end

-- 2. Membres : lire, vérifier, écrire ---------------------------------------------------------------------------

local function chemin(o: any): string
	local noms = {}
	while o and o.classe.nom ~= "DataModel" do
		table.insert(noms, 1, o.props.Name)
		o = o.parent
	end
	return table.concat(noms, ".")
end

local signaler, recopier -- définies avec les signaux et la recopie

local tampon = buffer.create(4)
local function flottant(v: number): number -- Roblox range ces nombres sur 32 bits : 0,1 se relit 0,10000000149
	buffer.writef32(tampon, 0, v)
	return buffer.readf32(tampon, 0)
end
local function refuser(v: any, m: any): never
	local attendu = if m.enum then "Enum." .. m.enum[2] else m.type
	return erreur(`{m.nom} attend {attendu}, pas {typeDe(v)} ({tostring(v)})`)
end
local REFS = {
	Part0 = "BasePart",
	Part1 = "BasePart",
	PrimaryPart = "BasePart",
	Attachment0 = "Attachment",
	Attachment1 = "Attachment",
	Character = "Model",
	CurrentCamera = "Camera",
	SelectedObject = "GuiObject",
	SoundGroup = "SoundGroup",
	Team = "Team",
}
local function verifierNombre(v, m)
	return if type(v) == "number" then v else refuser(v, m)
end
local function verifierEntier(v, m)
	return if type(v) ~= "number" then refuser(v, m) elseif v >= 0 then math.floor(v) else math.ceil(v)
end
local function verifierTexte(v, m)
	return if type(v) == "string" then v elseif type(v) == "number" then tostring(v) else refuser(v, m)
end
local VERIFIER = {
	Bool = function(v, m)
		return if type(v) == "boolean" then v else refuser(v, m)
	end,
	Float32 = function(v, m)
		return if type(v) == "number" then flottant(v) else refuser(v, m)
	end,
	Float64 = verifierNombre,
	Int32 = verifierEntier,
	Int64 = verifierEntier,
	String = verifierTexte,
	ContentId = verifierTexte,
	BinaryString = verifierTexte,
	PhysicalProperties = function(v, m)
		return if v == nil or typeof(v) == "PhysicalProperties" then v else refuser(v, m)
	end,
	Ref = function(v, m, o)
		if v == nil then
			return nil
		end
		local q = interne(v) or refuser(v, m)
		if q.monde ~= o.monde then
			erreur(`{m.nom} : cet objet vient d'un autre monde (passe par serveur.double(objet, client))`)
		end
		return if REFS[m.nom] and not q.classe.est[REFS[m.nom]] then refuser(v, m) else v
	end,
} :: { [string]: any }
local function verifierEnum(v, m)
	local e = m.enum
	local item = nil
	if type(v) == "string" then
		item = rawget(e, v)
	elseif type(v) == "number" then
		item = e:FromValue(v)
	elseif typeDe(v) == "EnumItem" then
		item = rawget(e, v.Name)
		item = if item == v or item == interner(v) then item else nil -- un essai donne ceux de Lune, le jeu ceux d'ici
	end
	return item or refuser(v, m)
end
local function verifierType(v, m)
	return if typeof(v) == m.type then v else refuser(v, m)
end

-- La valeur du fichier, lue une seule fois pour tous les mondes et tous les clones ; sinon celle d'un objet neuf.
local function lireProp(o: any, m: any): any
	if m.type == "Ref" then
		return nil
	end
	local source, nom, v = o.source, m.nom, nil
	if source then
		v = source.valeurs[nom]
		if v == nil then
			local ok, lu = pcall(function()
				return source.natif[nom]
			end)
			v = if not ok or lu == nil then defaut(o.classe, m) elseif m.enum then interner(lu) else lu
			source.valeurs[nom] = v
		end
	else
		v = defaut(o.classe, m)
	end
	o.props[nom] = v
	return v
end
local function poser(o: any, nom: string, v: any)
	o.props[nom] = v
	if o.suivis or o.signaux then
		signaler(o, nom)
	end
	if o.vu and not LOCALES[nom] then
		recopier(o, nom, v)
	end
end
local function ecrireProp(o: any, v: any, m: any)
	if m.seule and o.monde.sim.profondeur > 0 then
		erreur(`{m.nom} est en lecture seule`)
	end
	v = m.verifier(v, m, o)
	local avant = o.props[m.nom]
	if avant == nil then
		avant = lireProp(o, m)
	end
	if avant ~= v then
		poser(o, m.nom, v)
	end
end
local function ecrireSeule(o: any, v: any, m: any)
	if o.monde.sim.profondeur > 0 then
		erreur(`{m.nom} est en lecture seule`)
	end
	poser(o, m.nom, v) -- un essai peut imposer une valeur que Roblox calcule
end
local function lireReservee(o: any, m: any): any
	if o.monde.sim.profondeur > 0 then
		erreur(`{m.nom} est réservée à Roblox`)
	end
	return lireProp(o, m)
end
local function ecrireReservee(o: any, v: any, m: any)
	if o.monde.sim.profondeur > 0 then
		erreur(`{m.nom} est réservée à Roblox`)
	end
	poser(o, m.nom, v)
end
local function ecrireFixe(_, _, m: any)
	erreur(`{m.nom} ne se remplace pas`)
end
local function verifierCote(o: any, m: any)
	if m.cote and (m.cote == "serveur") ~= o.monde.estServeur then
		erreur(`{m.nom} ne marche que dans un script {if m.cote == "serveur" then "serveur" else "joueur"}`)
	end
end
local function lireMethode(o: any, m: any): any
	verifierCote(o, m)
	return m.f
end
local function ecrireRappel(o: any, f: any, m: any) -- OnServerInvoke, ProcessReceipt…
	verifierCote(o, m)
	o.rappels = o.rappels or {}
	o.rappels[m.nom] = if f == nil or type(f) == "function" then f else erreur(`{m.nom} attend une fonction`)
end
local function lireRappel(o: any, m: any): any
	return if o.monde.sim.profondeur > 0 then erreur(`{m.nom} ne se lit pas`) else o.rappels and o.rappels[m.nom]
end
local RAPPELS = {
	RemoteFunction = "OnServerInvoke OnClientInvoke",
	BindableFunction = "OnInvoke",
	MarketplaceService = "ProcessReceipt",
	TextChatService = "OnIncomingMessage OnBubbleAdded OnChatWindowAdded",
	TextChannel = "OnIncomingMessage ShouldDeliverCallback",
} :: any
for nom, liste in RAPPELS do
	RAPPELS[nom] = ensemble(liste)
end
local lireEvenement -- définie avec les signaux

local function definir(c: any, nom: string): any
	local n = c.nom
	local special = SPECIALES[n] and SPECIALES[n][nom]
	if special then
		return { nom = nom, type = special.type, lire = special.lire or lireProp, ecrire = special.ecrire or ecrireSeule }
	elseif METHODES[n] and METHODES[n][nom] then
		return { nom = nom, f = METHODES[n][nom], cote = COTES[nom], lire = lireMethode, ecrire = ecrireFixe }
	elseif EVENEMENTS[n] and EVENEMENTS[n][nom] then
		return { nom = nom, evenement = true, cote = COTES[nom], lire = lireEvenement, ecrire = ecrireFixe }
	elseif RAPPELS[n] and RAPPELS[n][nom] then
		return { nom = nom, cote = COTES[nom], lire = lireRappel, ecrire = ecrireRappel }
	end
	if not c.types then
		c.types, c.scripts = {}, {}
		for p, info in if c.base then c.base.Properties else {} do
			c.types[p], c.scripts[p] = info.Datatype, info.Scriptability
		end
		for p, t in (PROPS_RECENTES[n] or ""):gmatch("(%w+):([%w%.]+)") do
			c.types[p], c.scripts[p] = if ENUMS_RECENTS[t] then "Enum." .. t else t, "ReadWrite"
		end
	end
	local genre = c.types[nom]
	if not genre then
		return nil
	end
	local enum = genre:match("^Enum%.(.+)$")
	local ouverte = c.scripts[nom] == "ReadWrite" or c.scripts[nom] == "Read"
	return {
		nom = nom,
		type = genre,
		enum = enum and enumeration(enum),
		seule = c.scripts[nom] == "Read" or (FIGEES[n] and nom:match("Map") ~= nil),
		verifier = if enum then verifierEnum else VERIFIER[genre] or verifierType,
		lire = if ouverte then lireProp else lireReservee,
		ecrire = if ouverte then ecrireProp else ecrireReservee,
	}
end
local function membre(c: any, nom: string): any -- false si ce membre n'existe pas
	local m = c.membres[nom]
	if m == nil then
		m = definir(c, nom) or (c.sur and membre(c.sur, nom)) or false
		c.membres[nom] = m
	end
	return m
end
local function lire(o: any, nom: string): any
	local v = o.props[nom]
	if v == nil then
		local m = membre(o.classe, nom)
		return m.lire(o, m)
	end
	return v
end
local function inconnu(o: any, nom: any): never
	return erreur(`{nom} n'existe pas dans {o.classe.nom} « {chemin(o)} » (ni propriété, ni enfant) ou manque au simulateur`)
end

local META = {} :: any
function META.__index(p: any, nom: string): any
	local o = p[1]
	local v = o.props[nom]
	if v ~= nil then
		return v
	end
	local m = o.classe.membres[nom]
	if m == nil then
		m = membre(o.classe, nom)
	end
	if m then
		return m.lire(o, m)
	end
	for _, enfant in o.enfants do
		if enfant.props.Name == nom then
			return enfant.p
		end
	end
	if o.classe.nom == "DataModel" and classe(nom) and classe(nom).etiquettes.Service then
		return p:GetService(nom)
	end
	return inconnu(o, nom)
end
function META.__newindex(p: any, nom: string, v: any)
	local o = p[1]
	local m = o.classe.membres[nom]
	if m == nil then
		m = membre(o.classe, nom)
	end
	if not m then
		inconnu(o, nom)
	end
	m.ecrire(o, v, m)
end
function META.__tostring(p: any): string
	return p[1].props.Name
end
function META.__iter()
	erreur("on ne parcourt pas un objet : utilise GetChildren()")
end
META.__len = META.__iter
META.__metatable = VERROU

-- 3. Horloge, tâches, signaux -----------------------------------------------------------------------------------

-- « profondeur » compte les scripts en cours : à 0, c'est l'essai qui parle. L'erreur d'un script attend le retour à
-- l'essai pour l'arrêter : le pcall d'un autre script ne peut pas l'avaler.
local function raconter(e: any, fil: thread): string -- l'erreur, puis les lignes des scripts qui y mènent (pas celles d'ici)
	local lignes = { (tostring(e):gsub("^runtime error: ", ""):gsub("\nstack traceback:.*", "")) }
	for ligne in debug.traceback(fil):gmatch("[^\n]+") do
		if not ligne:find(ICI, 1, true) then
			table.insert(lignes, "    " .. ligne)
		end
	end
	return table.concat(lignes, "\n")
end
local finir
local function reprendre(sim: any, fil: thread, ...: any)
	if coroutine.status(fil) ~= "suspended" then
		return -- annulé entre-temps
	end
	sim.profondeur += 1
	local ok, e = coroutine.resume(fil, ...)
	sim.profondeur -= 1
	if not ok and not sim.echec then
		sim.echec = raconter(e, fil)
	end
	if sim.profondeur == 0 and (sim.echec or sim.differes[1]) then
		finir(sim)
	end
end
function finir(sim: any) -- de retour à l'essai : ce que task.defer a remis à plus tard, puis l'erreur s'il y en a une
	sim.profondeur = 1
	while sim.differes[1] and not sim.echec do
		local d = table.remove(sim.differes, 1)
		reprendre(sim, d.fil, table.unpack(d.args, 1, d.args.n))
	end
	sim.profondeur = 0
	local echec = sim.echec
	sim.echec = nil
	if echec then
		error(echec, 0)
	end
end
local function lancer(sim: any, f: any, ...: any): thread
	local fil = if type(f) == "thread" then f else coroutine.create(f)
	reprendre(sim, fil, ...)
	return fil
end
local function plusTard(monde: any, duree: number, fil: thread, ...: any)
	local sim = monde.sim
	sim.numero += 1
	table.insert(sim.attente, { quand = sim.heure + math.max(duree, 0.001), n = sim.numero, monde = monde, fil = fil, args = table.pack(...) })
end
local function patienter(monde: any, duree: number) -- rend la main ; dans un essai, fait avancer l'horloge
	if monde.sim.profondeur == 0 then
		return monde.sim.avancer(math.max(duree, monde.sim.pas))
	end
	plusTard(monde, duree, coroutine.running())
	coroutine.yield()
end
-- L'essai peut appeler lui-même ce qui rend la main (InvokeServer, GetAsync…) : l'horloge avance jusqu'à la réponse.
local function attendreIci(sim: any, f: any, ...: any): ...any
	if sim.profondeur > 0 then
		return f(...)
	end
	local rendu = nil
	lancer(sim, function(...)
		rendu = table.pack(f(...))
	end, ...)
	local limite = sim.heure + 60
	while not rendu do
		if sim.heure > limite then
			erreur("toujours pas de réponse après 60 s")
		end
		sim.avancer(sim.pas)
	end
	return table.unpack(rendu, 1, rendu.n)
end
local function avertir(sim: any, texte: string)
	table.insert(sim.avertissements, texte)
	for _, attendu in sim.attendus or {} do
		if texte:find(attendu, 1, true) then
			return
		end
	end
	if sim.attendus and not sim.echec then
		sim.echec = `avertissement non annoncé (O.attendre) : {texte}`
	end
end

local Signal, Lien = {} :: any, {} :: any
Signal.__index, Lien.__index = Signal, Lien
TYPES[Signal], TYPES[Lien] = "RBXScriptSignal", "RBXScriptConnection"
local function signal(o: any, genre: string, nom: string): any -- genre : « signaux », « suivis » (propriétés) ou « suivisAttributs »
	local t = o[genre]
	if not t then
		t = {}
		o[genre] = t
	end
	local s = t[nom]
	if not s then
		s = setmetatable({ liens = {}, o = o }, Signal)
		t[nom] = s
	end
	return s
end
local function declencher(s: any, ...: any)
	if #s.liens == 0 or s.o.monde.parti then
		return
	end
	local sim = s.o.monde.sim
	for _, lien in table.clone(s.liens) do
		if lien.fil then
			lien:Disconnect()
			reprendre(sim, lien.fil, ...)
		elseif lien.Connected then
			reprendre(sim, coroutine.create(lien.f), ...)
		end
	end
end
local function tirer(o: any, nom: string, ...: any)
	local s = o.signaux and o.signaux[nom]
	if s then
		declencher(s, ...)
	end
end
function Signal.Connect(s, f)
	if type(f) ~= "function" then
		erreur("Connect attend une fonction")
	end
	local lien = setmetatable({ Connected = true, signal = s, f = f }, Lien)
	if not s.o.detruit then
		table.insert(s.liens, lien)
	end
	-- Roblox garde les messages reçus avant le premier Connect et les livre alors.
	for _, message in s.file or {} do
		local fil = coroutine.create(function()
			declencher(s, table.unpack(message, 1, message.n))
		end)
		table.insert(s.o.monde.sim.differes, { fil = fil, args = table.pack() })
	end
	s.file = nil
	return lien
end
function Signal.Once(s, f)
	local lien
	lien = s:Connect(function(...)
		lien:Disconnect()
		f(...)
	end)
	return lien
end
function Signal.Wait(s)
	return attendreIci(s.o.monde.sim, function()
		table.insert(s.liens, setmetatable({ Connected = true, signal = s, fil = coroutine.running() }, Lien))
		return coroutine.yield()
	end)
end
Signal.ConnectParallel = Signal.Connect
function Lien.Disconnect(lien)
	lien.Connected = false
	local liens = lien.signal.liens
	local i = table.find(liens, lien)
	if i then
		table.remove(liens, i)
	end
end
function lireEvenement(o, m)
	verifierCote(o, m)
	o.monde.suitAncetres = o.monde.suitAncetres or m.nom == "AncestryChanged"
	return signal(o, "signaux", m.nom)
end

local PLACE = { CFrame = "Position Orientation Rotation" } :: any
PLACE.CFrame = ensemble(PLACE.CFrame)
function signaler(o, nom)
	local suivis = o.suivis
	if suivis then
		if suivis[nom] then
			declencher(suivis[nom])
		end
		for autre in PLACE[nom] or {} do
			if suivis[autre] then
				declencher(suivis[autre])
			end
		end
	end
	local change = o.signaux and o.signaux.Changed
	if change and not PLACE[nom] then
		if not o.classe.est.ValueBase then
			declencher(change, nom)
		elseif nom == "Value" then
			declencher(change, o.props.Value)
		end
	end
end

-- 4. Arbre et recopie du serveur vers les joueurs ----------------------------------------------------------------

local function nouveau(monde: any, c: any, nom: string?, cle: any): any
	local o = { monde = monde, classe = c, enfants = {}, props = { Name = nom or c.nom } } :: any
	o.p = setmetatable({ o }, META)
	if monde.estServeur and cle == nil then
		monde.sim.numeroCle += 1
		cle = monde.sim.numeroCle
	end
	if cle then
		o.cle, monde.parCle[cle] = cle, o.p
	end
	return o
end
local function rebaptiser(o: any, cle: string) -- « perso:Ana » : une clé que les essais peuvent écrire
	o.monde.parCle[o.cle] = nil
	o.cle, o.monde.parCle[cle] = cle, o.p
end
local function estDans(o: any, ancetre: any): boolean
	local q = o.parent
	while q do
		if q == ancetre then
			return true
		end
		q = q.parent
	end
	return false
end
local function descendants(o: any, t: { any }): { any }
	for _, enfant in o.enfants do
		table.insert(t, enfant)
		descendants(enfant, t)
	end
	return t
end
local function enfant(o: any, nom: string): any
	for _, e in o.enfants do
		if e.props.Name == nom then
			return e
		end
	end
	return nil
end
local function enfantDeClasse(o: any, nom: string): any
	for _, e in o.enfants do
		if e.classe.est[nom] then
			return e
		end
	end
	return nil
end

-- Où vit un objet : dans le jeu, dans Workspace, et chez qui il est recopié (vrai : tout le monde ; un nom : ce joueur seul).
local PRIVEES = ensemble("PlayerGui Backpack StarterGear")
local function portee(o: any, parent: any): any
	if not o.monde.estServeur or o.classe.cachee or o.prive then
		return nil
	elseif parent.classe.nom == "DataModel" then
		return true
	elseif PRIVEES[o.classe.nom] then
		return parent.vu and parent.props.Name
	end
	return parent.vu
end
local function situer(o: any, parent: any, suites: { any })
	local jeu, espace, vu = parent and parent.jeu, parent and parent.espace, if parent then portee(o, parent) else nil
	if o.classe.nom == "Workspace" then
		espace = true
	end
	if o.jeu == jeu and o.espace == espace and o.vu == vu then
		return
	end
	local monde = o.monde
	if o.espace ~= espace then
		if o.classe.est.BasePart then
			monde.pieces[o] = espace
		end
		if o.classe.joint or o.reliees then
			table.insert(suites, o)
		end
	end
	if o.jeu ~= jeu then
		if o.classe.nom == "Wire" then
			monde.fils[o] = jeu
		elseif o.classe.nom == "AudioEmitter" then
			monde.emetteurs[o] = jeu
		end
		for etiquette in o.etiquettes or {} do
			table.insert(suites, { etiquette = etiquette, o = o, present = jeu })
		end
	end
	o.jeu, o.espace, o.vu = jeu, espace, vu
	for _, e in o.enfants do
		situer(e, o, suites)
	end
end

local montrer, detruire
local revoir, cadreDe, poserCadre, suiteRecopie, surChangementDeParent -- définies avec les joints et les personnages

local function clients(o: any, vu: any): { any } -- les mondes des joueurs qui voient cet objet du serveur
	local t = {}
	for _, client in o.monde.sim.clients do
		if vu == true or vu == client.nom then
			table.insert(t, client)
		end
	end
	return t
end
local function double(o: any, monde: any): any
	local p = o.cle and monde.parCle[o.cle]
	return p and p[1]
end

local function references(c: any): { string } -- les propriétés qui montrent un autre objet
	if not c.references then
		local t = if c.sur then table.clone(references(c.sur)) else {}
		definir(c, "") -- remplit c.types
		for nom, genre in c.types do
			if genre == "Ref" and nom ~= "Parent" then
				table.insert(t, nom)
			end
		end
		c.references = t
	end
	return c.references
end

-- Copie un objet et ce qu'il contient : pour Clone (même monde) ou pour montrer un objet du serveur à un joueur.
local function copier(o: any, monde: any, paires: { [any]: any }): any
	local recopie = monde ~= o.monde
	local d = nouveau(monde, o.classe, nil, if recopie then o.cle else nil)
	paires[o] = d
	d.props, d.source = table.clone(o.props), o.source
	if o.tenu then
		d.props.CFrame = cadreDe(o)
	end
	d.attributs = o.attributs and table.clone(o.attributs)
	d.etiquettes = o.etiquettes and table.clone(o.etiquettes)
	d.courbe = o.courbe
	for _, e in o.enfants do
		if if recopie then not e.classe.cachee and not e.prive else e.props.Archivable ~= false and not e.prive then
			local copieEnfant = copier(e, monde, paires)
			copieEnfant.parent = d
			table.insert(d.enfants, copieEnfant)
		end
	end
	return d
end
local function traduireRef(d: any, nom: string, cible: any)
	local arrive = cible and double(cible, d.monde)
	d.props[nom] = arrive and arrive.p
	if cible and not arrive then -- pas encore chez ce joueur : la propriété se remplira quand l'objet arrivera
		local attendus = d.monde.enAttente[cible.cle] or {}
		d.monde.enAttente[cible.cle] = attendus
		table.insert(attendus, { d = d, nom = nom, cible = cible })
	end
end

local function prevenirAncetres(o: any, evenement: string)
	local q = o.parent
	while q do
		if q.signaux and q.signaux[evenement] then
			tirer(q, evenement, o.p)
			for _, d in descendants(o, {}) do
				tirer(q, evenement, d.p)
			end
		end
		q = q.parent
	end
end
local function changerParent(o: any, parent: any)
	local avant, vuAvant, monde = o.parent, o.vu, o.monde
	if avant == parent then
		return
	end
	if avant then
		prevenirAncetres(o, "DescendantRemoving")
		table.remove(avant.enfants, table.find(avant.enfants, o))
	end
	o.parent = parent
	if parent then
		table.insert(parent.enfants, o)
		if o.classe.etiquettes.Service then
			monde.services[o.classe.nom] = o
		end
	end
	local suites = {}
	situer(o, parent, suites)
	if #suites > 0 or o.reliees then
		table.insert(suites, o)
		revoir(suites)
	end
	-- Chez les joueurs : l'objet arrive, change de place ou s'en va.
	for _, client in if vuAvant and vuAvant ~= o.vu then clients(o, vuAvant) else {} do
		local d = double(o, client)
		if d and o.vu ~= true and o.vu ~= client.nom then
			changerParent(d, nil)
			for _, q in descendants(d, { d }) do
				client.parCle[q.cle or 0] = nil
			end
		end
	end
	for _, client in if o.vu then clients(o, o.vu) else {} do
		local d, chez = double(o, client), double(parent, client)
		if d and chez then
			changerParent(d, chez)
		elseif chez then
			montrer(o, client, chez)
		end
	end
	if avant then
		tirer(avant, "ChildRemoved", o.p)
	end
	if parent then
		tirer(parent, "ChildAdded", o.p)
		prevenirAncetres(o, "DescendantAdded")
	end
	if o.suivis or o.signaux then
		signaler(o, "Parent")
	end
	if monde.suitAncetres then
		for _, d in descendants(o, { o }) do
			tirer(d, "AncestryChanged", o.p, parent and parent.p)
		end
	end
	surChangementDeParent(o, avant)
end
-- Un objet du serveur apparaît chez un joueur, avec tout ce qu'il contient.
function montrer(o: any, client: any, chez: any)
	local paires = {}
	local d = copier(o, client, paires)
	for source, q in paires do
		for _, nom in references(q.classe) do
			local cible = source.props[nom]
			if cible and not LOCALES[nom] then
				traduireRef(q, nom, cible[1])
			end
		end
		for nom in LOCALES do
			q.props[nom] = nil
		end
	end
	-- Comme en vrai, il arrive d'abord vide ; ce qu'il contient suit, un objet après l'autre.
	local suite = {}
	local function vider(x)
		local contenu = x.enfants
		x.enfants = {}
		for _, enfant in contenu do
			enfant.parent = nil
			table.insert(suite, { enfant, x })
			vider(enfant)
		end
	end
	vider(d)
	changerParent(d, chez)
	for _, s in suite do
		changerParent(s[1], s[2])
	end
	for source in paires do
		for _, a in client.enAttente[source.cle] or {} do
			if a.d.props[a.nom] == nil and not a.d.detruit then
				poser(a.d, a.nom, double(source, client).p)
				if a.d.classe.joint then
					revoir({ a.d })
				end
			end
		end
		client.enAttente[source.cle] = nil
	end
end

function recopier(o, nom, v)
	local cible = interne(v)
	for _, client in clients(o, o.vu) do
		local d = double(o, client)
		if d and cible then
			traduireRef(d, nom, cible)
			signaler(d, nom)
		elseif d and d.props[nom] ~= v then
			poser(d, nom, v)
		end
		if d then
			suiteRecopie(d, nom, v)
		end
	end
end

function detruire(o: any)
	if o.detruit then
		return
	end
	local tous = descendants(o, { o })
	for _, d in tous do
		tirer(d, "Destroying")
	end
	if o.vu then
		for _, client in clients(o, o.vu) do
			local d = double(o, client)
			if d then
				detruire(d)
			end
		end
	end
	changerParent(o, nil)
	for _, d in tous do
		d.detruit, d.parent, d.enfants = true, nil, {}
		for _, genre in { "signaux", "suivis", "suivisAttributs" } do
			for _, s in d[genre] or {} do
				for _, lien in s.liens do
					lien.Connected = false
				end
				table.clear(s.liens)
			end
		end
		if d.cle and d.monde.parCle[d.cle] == d.p then
			d.monde.parCle[d.cle] = nil
		end
	end
end
local function verifierParent(o: any, v: any): any
	local parent = interne(v)
	if v ~= nil and not parent then
		erreur(`Parent attend un objet, pas {typeDe(v)}`)
	elseif o.detruit then
		erreur(`le Parent de « {o.props.Name} » est verrouillé : l'objet est détruit`)
	elseif o.classe.etiquettes.Service then
		erreur(`{o.classe.nom} est un service : on ne le déplace pas`)
	elseif parent and (parent == o or estDans(parent, o)) then
		erreur(`« {o.props.Name} » ne peut pas aller dans lui-même`)
	elseif parent and parent.monde ~= o.monde then
		erreur("Parent : cet objet vient d'un autre monde (passe par serveur.double(objet, client))")
	end
	return parent
end
SPECIALES.Object = {
	ClassName = {
		lire = function(o)
			return o.classe.nom
		end,
	},
}
SPECIALES.Instance = {
	Parent = {
		lire = function(o)
			return o.parent and o.parent.p
		end,
		ecrire = function(o, v)
			changerParent(o, verifierParent(o, v))
		end,
	},
}

-- 5. Pièces et joints : une pièce soudée n'a pas de place à elle, elle se déduit de la racine de son assemblage -------

local function bouts(j: any): (any, any, any, any) -- les deux pièces, et les deux objets qui les désignent
	if j.classe.joint == "attaches" then
		local a, b = interne(j.props.Attachment0), interne(j.props.Attachment1)
		return a and a.parent, b and b.parent, a, b
	end
	local a, b = interne(j.props.Part0), interne(j.props.Part1)
	return a, b, a, b
end
local poseDe -- la pose d'une articulation : assis, outil en main, ou la main qui suit un IKControl
local function ecart(j: any): any -- la place de la deuxième pièce vue de la première
	if j.ecart then
		return j.ecart
	elseif j.classe.joint == "attaches" then
		local a, b = lire(interne(j.props.Attachment0), "CFrame"), lire(interne(j.props.Attachment1), "CFrame")
		return if j.classe.nom == "AnimationConstraint" then a * poseDe(j) * b:Inverse() else a * b:Inverse()
	elseif j.classe.est.Motor6D then
		return lire(j, "C0") * lire(j, "Transform") * lire(j, "C1"):Inverse()
	end
	return lire(j, "C0") * lire(j, "C1"):Inverse()
end
function cadreDe(o: any): any
	local t = o.tenu
	if not t then
		return o.props.CFrame or lireProp(o, membre(o.classe, "CFrame"))
	end
	local e = ecart(t.joint)
	return cadreDe(t.par) * (if t.direct then e else e:Inverse())
end
local function racineDe(o: any): any
	while o.tenu do
		o = o.tenu.par
	end
	return o
end
local function assemblage(o: any): { any }
	local groupe, vus, i = { o }, { [o] = true }, 1
	while groupe[i] do
		for _, j in groupe[i].joints or {} do
			local autre = if j.a == groupe[i] then j.b else j.a
			if not vus[autre] then
				vus[autre] = true
				table.insert(groupe, autre)
			end
		end
		i += 1
	end
	return groupe
end
local function figer(o: any) -- chaque pièce garde sa place d'aujourd'hui, avant de refaire les liens
	local groupe, places = assemblage(o), {}
	for i, q in groupe do
		places[i] = cadreDe(q)
	end
	for i, q in groupe do
		q.props.CFrame, q.tenu = places[i], nil
	end
end
local function volume(o: any): number
	local t = lire(o, "Size")
	return t.X * t.Y * t.Z
end
local function poids(o: any): number -- la racine : l'ancrée d'abord, puis HumanoidRootPart, puis la plus grosse
	return (if lire(o, "Anchored") then 1e9 else 0)
		+ (if o.props.Name == "HumanoidRootPart" then 1e6 else 0)
		+ (if lire(o, "Massless") then 0 else volume(o))
end
local function regrouper(o: any, faits: { [any]: boolean })
	if faits[o] then
		return
	elseif not o.joints or #o.joints == 0 then
		o.joints = nil
		return
	end
	local racine, maxi = nil, -1
	for _, q in assemblage(o) do
		local p = poids(q)
		if p > maxi then
			racine, maxi = q, p
		end
	end
	local file, i = { racine }, 1
	faits[racine] = true
	while file[i] do
		for _, j in file[i].joints do
			local autre = if j.a == file[i] then j.b else j.a
			if not faits[autre] then
				faits[autre] = true
				autre.props.CFrame, autre.tenu = nil, { joint = j, par = file[i], direct = j.a == file[i] }
				table.insert(file, autre)
			end
		end
		i += 1
	end
end
local function reancrer(o: any)
	if o.joints then
		figer(o)
		regrouper(o, {})
	end
end
local function presenter(x: any) -- CollectionService : un objet étiqueté entre dans le jeu, ou en sort
	local monde = x.o.monde
	local liste = monde.parEtiquette[x.etiquette] or {}
	monde.parEtiquette[x.etiquette] = liste
	local i = table.find(liste, x.o)
	if x.present and not i then
		table.insert(liste, x.o)
	elseif not x.present and i then
		table.remove(liste, i)
	else
		return
	end
	local service = monde.services.CollectionService
	local s = service and service.suivis and service.suivis[(if x.present then "+" else "-") .. x.etiquette]
	if s then
		declencher(s, x.o.p)
	end
end
-- Refait ce qui dépend de la place des objets : étiquettes, puis joints actifs (le joint et ses deux pièces dans Workspace).
function revoir(suites)
	local joints, faits, changes = {}, {}, {}
	for _, x in suites do
		if x.etiquette then
			presenter(x)
		elseif not faits[x] then
			faits[x] = true
			if x.classe.joint then
				table.insert(joints, x)
			end
			for j in x.reliees or {} do
				if not faits[j] then
					faits[j] = true
					table.insert(joints, j)
				end
			end
		end
	end
	for _, j in joints do
		local a, b, refA, refB = nil, nil, nil, nil
		if j.espace then
			a, b, refA, refB = bouts(j)
		end
		for _, r in { j.refA, j.refB } do
			r.reliees[j] = nil
		end
		for _, r in { refA or refB, refB } do
			r.reliees = r.reliees or {}
			r.reliees[j] = true
		end
		j.refA, j.refB = refA, refB
		local actif = a and b and a ~= b and a.classe.est.BasePart and b.classe.est.BasePart and a.espace and b.espace and lire(j, "Enabled") ~= false
		if not actif then
			a, b = nil, nil
		end
		if a ~= j.a or b ~= j.b then
			table.insert(changes, { j = j, a = a, b = b })
			for _, q in { j.a or a, a, b } do
				figer(q)
			end
		end
	end
	local touchees = {}
	for _, c in changes do
		local j, a, b = c.j, c.a, c.b
		for _, q in { j.a, j.b } do
			table.remove(q.joints, table.find(q.joints, j))
			table.insert(touchees, q)
		end
		j.a, j.b = a, b
		for _, q in { a, b } do
			q.joints = q.joints or {}
			table.insert(q.joints, j)
			table.insert(touchees, q)
		end
		if a and j.classe.nom == "WeldConstraint" then
			j.ecart = cadreDe(a):Inverse() * cadreDe(b)
		end
	end
	faits = {}
	for _, q in touchees do
		regrouper(q, faits)
	end
end
-- Déplacer une pièce déplace tout ce qui lui est soudé, même ancré.
function poserCadre(o: any, cadre: any)
	if (o.vu or o.suivis) and cadreDe(o) == cadre then
		return
	end
	if o.tenu then
		local racine = racineDe(o)
		racine.props.CFrame = cadre * cadreDe(o):Inverse() * cadreDe(racine)
	else
		o.props.CFrame = cadre
	end
	if o.suivis then
		signaler(o, "CFrame")
	end
	for _, client in if o.vu then clients(o, o.vu) else {} do
		local d = double(o, client)
		if d then
			poserCadre(d, cadre)
		end
	end
end
local function exiger(v: any, genre: string, nom: string): any
	return if typeof(v) == genre then v else refuser(v, { nom = nom, type = genre })
end
local cadreMonde
do
	local DEG = 180 / math.pi
	local function degres(cadre: any): any
		local x, y, z = cadre:ToOrientation()
		return V3(x * DEG, y * DEG, z * DEG)
	end
	local function depuisDegres(v: any): any
		return rbx.CFrame.fromOrientation(v.X / DEG, v.Y / DEG, v.Z / DEG)
	end
	local VITESSE = {
		lire = function(o)
			return racineDe(o).props.vitesse or ZERO
		end,
		ecrire = function(o, v)
			racineDe(o).props.vitesse = exiger(v, "Vector3", "AssemblyLinearVelocity") -- aucune physique : seulement gardée
		end,
	}
	SPECIALES.BasePart = {
		CFrame = {
			type = "CFrame",
			lire = cadreDe,
			ecrire = function(o, v)
				poserCadre(o, exiger(v, "CFrame", "CFrame"))
			end,
		},
		Position = {
			lire = function(o)
				return cadreDe(o).Position
			end,
			ecrire = function(o, v)
				if o.joints then
					erreur(`Position décalerait la soudure de « {o.props.Name} » : écris CFrame, ou PivotTo pour tout le modèle`)
				end
				local c = cadreDe(o)
				poserCadre(o, c - c.Position + exiger(v, "Vector3", "Position"))
			end,
		},
		Orientation = {
			lire = function(o)
				return degres(cadreDe(o))
			end,
			ecrire = function(o, v)
				poserCadre(o, CF(cadreDe(o).Position) * depuisDegres(exiger(v, "Vector3", "Orientation")))
			end,
		},
		Rotation = {
			lire = function(o)
				local x, y, z = cadreDe(o):ToEulerAnglesXYZ()
				return V3(x * DEG, y * DEG, z * DEG)
			end,
			ecrire = function(o, v)
				exiger(v, "Vector3", "Rotation")
				poserCadre(o, CF(cadreDe(o).Position) * rbx.CFrame.fromEulerAnglesXYZ(v.X / DEG, v.Y / DEG, v.Z / DEG))
			end,
		},
		Color = {
			ecrire = function(o, v) -- rangée sur 8 bits par couleur, comme dans Roblox
				v = exiger(v, "Color3", "Color")
				v = rbx.Color3.fromRGB(math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255))
				if lire(o, "Color") ~= v then
					poser(o, "Color", v)
				end
			end,
			type = "Color3",
		},
		BrickColor = {
			lire = function(o)
				return rbx.BrickColor.new(lire(o, "Color"))
			end,
			ecrire = function(o, v)
				o.p.Color = exiger(v, "BrickColor", "BrickColor").Color
			end,
		},
		Anchored = {
			type = "Bool",
			ecrire = function(o, v)
				if type(v) ~= "boolean" then
					refuser(v, { nom = "Anchored", type = "Bool" })
				elseif lire(o, "Anchored") ~= v then
					poser(o, "Anchored", v)
					reancrer(o)
				end
			end,
		},
		Mass = {
			lire = function(o)
				return volume(o) * 0.7 -- densité du plastique
			end,
		},
		AssemblyMass = {
			lire = function(o)
				local total = 0
				for _, q in assemblage(o) do
					total += if lire(q, "Anchored") then math.huge else volume(q) * 0.7 -- infinie si une seule pièce est fixée
				end
				return total
			end,
		},
		AssemblyRootPart = {
			lire = function(o)
				return if o.espace then racineDe(o).p else nil
			end,
		},
		AssemblyCenterOfMass = {
			lire = function(o)
				return cadreDe(racineDe(o)).Position
			end,
		},
		AssemblyLinearVelocity = VITESSE,
		AssemblyAngularVelocity = {
			lire = function(o)
				return racineDe(o).props.tour or ZERO
			end,
			ecrire = function(o, v)
				racineDe(o).props.tour = exiger(v, "Vector3", "AssemblyAngularVelocity")
			end,
		},
		ExtentsCFrame = { lire = cadreDe },
		ExtentsSize = {
			lire = function(o)
				return lire(o, "Size")
			end,
		},
	}
	function cadreMonde(o: any): any -- Attachment
		local piece = o.parent
		return if piece and piece.classe.est.BasePart
			then cadreDe(piece) * lire(o, "CFrame")
			elseif piece and piece.classe.nom == "Attachment" then cadreMonde(piece) * lire(o, "CFrame")
			else lire(o, "CFrame")
	end
	local function versPiece(o: any, cadre: any): any -- du monde vers la pièce qui porte l'attache
		return if o.parent and o.parent.classe.est.BasePart then cadreDe(o.parent):Inverse() * cadre else cadre
	end
	SPECIALES.Attachment = {
		Position = {
			lire = function(o)
				return lire(o, "CFrame").Position
			end,
			ecrire = function(o, v)
				local c = lire(o, "CFrame")
				o.p.CFrame = c - c.Position + exiger(v, "Vector3", "Position")
			end,
		},
		Orientation = {
			lire = function(o)
				return degres(lire(o, "CFrame"))
			end,
			ecrire = function(o, v)
				o.p.CFrame = CF(lire(o, "CFrame").Position) * depuisDegres(exiger(v, "Vector3", "Orientation"))
			end,
		},
		Axis = {
			lire = function(o)
				return lire(o, "CFrame").RightVector
			end,
		},
		SecondaryAxis = {
			lire = function(o)
				return lire(o, "CFrame").UpVector
			end,
		},
		WorldCFrame = {
			lire = cadreMonde,
			ecrire = function(o, v)
				o.p.CFrame = versPiece(o, exiger(v, "CFrame", "WorldCFrame"))
			end,
		},
		WorldPosition = {
			lire = function(o)
				return cadreMonde(o).Position
			end,
			ecrire = function(o, v)
				local c = cadreMonde(o)
				o.p.CFrame = versPiece(o, c - c.Position + exiger(v, "Vector3", "WorldPosition"))
			end,
		},
		WorldAxis = {
			lire = function(o)
				return cadreMonde(o).RightVector
			end,
		},
		WorldOrientation = {
			lire = function(o)
				return degres(cadreMonde(o))
			end,
		},
	}
end
-- Un joint se refait quand on change ce qu'il relie.
for nom, props in { JointInstance = "Part0 Part1 Enabled", WeldConstraint = "Part0 Part1 Enabled", Constraint = "Attachment0 Attachment1 Enabled" } do
	SPECIALES[nom] = {}
	for prop in ensemble(props) do
		local m = nil
		SPECIALES[nom][prop] = {
			type = if prop == "Enabled" then "Bool" else "Ref",
			ecrire = function(o, v)
				m = m or { nom = prop, type = if prop == "Enabled" then "Bool" else "Ref", verifier = VERIFIER[if prop == "Enabled" then "Bool" else "Ref"] }
				ecrireProp(o, v, m)
				if o.classe.joint then
					revoir({ o })
				end
			end,
		}
	end
end
local function bout(attache: string, place: boolean): any -- les anciens noms de Motor6D, en lecture seule sur une AnimationConstraint
	return {
		lire = function(o)
			local a = interne(o.props[attache])
			return if place then (if a then lire(a, "CFrame") else IDENTITE) elseif a and a.parent then a.parent.p else nil
		end,
	}
end
SPECIALES.AnimationConstraint = {
	C0 = bout("Attachment0", true),
	C1 = bout("Attachment1", true),
	Part0 = bout("Attachment0", false),
	Part1 = bout("Attachment1", false),
	Transform = {
		type = "CFrame",
		ecrire = function(o, v) -- « not persistent » : à refaire à chaque image dans PreSimulation
			o.props.Transform = exiger(v, "CFrame", "Transform")
			table.insert(o.monde.poses, o)
		end,
	},
}

-- 6. Personnages R15 : 15 membres, articulations, sièges, outils, accessoires --------------------------------------

local ajouter, construireCorps
do
	-- Tailles et attaches d'un corps moyen, pieds 3 studs sous la racine. « * » : côté gauche, le droit est son miroir.
	local MEMBRES = [[
HumanoidRootPart 2 2 1 RootRig 0 -1 0
LowerTorso 2 .4 1 RootRig 0 -.2 0 WaistRig 0 .2 0 LeftHipRig -.5 -.2 0 RightHipRig .5 -.2 0 WaistCenter 0 -.2 0 WaistFront 0 -.2 -.5 WaistBack 0 -.2 .5
UpperTorso 2 1.6 1 WaistRig 0 -.8 0 NeckRig 0 .8 0 LeftShoulderRig -1 .563 0 RightShoulderRig 1 .563 0 BodyFront 0 0 -.5 BodyBack 0 0 .5 LeftCollar -1 .8 0 RightCollar 1 .8 0 Neck 0 .8 0
Head 1.2 1.2 1.2 NeckRig 0 -.5 0 Hat 0 .6 0 Hair 0 .6 0 FaceFront 0 0 -.6 FaceCenter 0 0 0
*UpperArm 1 1.169 1 *ShoulderRig .5 .394 0 *ElbowRig 0 -.334 0 *Shoulder 0 .584 0
*LowerArm 1 1.052 1 *ElbowRig 0 .259 0 *WristRig 0 -.501 0
*Hand 1 .3 1 *WristRig 0 .125 0 *Grip 0 -.15 0
*UpperLeg 1 1.217 1 *HipRig 0 .421 0 *KneeRig 0 -.401 0
*LowerLeg 1 1.193 1 *KneeRig 0 .379 0 *AnkleRig 0 -.547 0
*Foot 1 .3 1 *AnkleRig 0 .102 0 *Foot 0 -.15 0
]]
	local ARTICULATIONS = {
		{ "Root", "HumanoidRootPart", "LowerTorso" },
		{ "Waist", "LowerTorso", "UpperTorso" },
		{ "Neck", "UpperTorso", "Head" },
		{ "*Shoulder", "UpperTorso", "*UpperArm" },
		{ "*Elbow", "*UpperArm", "*LowerArm" },
		{ "*Wrist", "*LowerArm", "*Hand" },
		{ "*Hip", "LowerTorso", "*UpperLeg" },
		{ "*Knee", "*UpperLeg", "*LowerLeg" },
		{ "*Ankle", "*LowerLeg", "*Foot" },
	}
	function ajouter(parent: any, genre: string, nom: string, props: { [string]: any }?): any
		local o = nouveau(parent.monde, classe(genre), nom)
		for cle, valeur in props or {} do
			o.props[cle] = valeur
		end
		changerParent(o, parent)
		return o
	end
	-- Les articulations d'aujourd'hui (« Avatar Joint Upgrade ») : AnimationConstraint et BallSocketConstraint du même nom, plus de Motor6D.
	function construireCorps(monde: any): any
		local corps = nouveau(monde, classe("Model"), "Corps")
		local function membres(ligne: string, cote: string, miroir: number)
			local mots = ligne:gsub("%*", cote):split(" ")
			local x, y, z = tonumber(mots[2]) :: number, tonumber(mots[3]) :: number, tonumber(mots[4]) :: number
			local part = ajouter(corps, if mots[1] == "HumanoidRootPart" then "Part" else "MeshPart", mots[1], {
				Size = V3(x, y, z),
				Transparency = if mots[1] == "HumanoidRootPart" then 1 else 0,
			})
			for i = 5, #mots, 4 do
				local a, b, c = tonumber(mots[i + 1]) :: number, tonumber(mots[i + 2]) :: number, tonumber(mots[i + 3]) :: number
				local tourne = if mots[i]:match("Grip$") then Angles(-math.pi / 2, 0, 0) else IDENTITE
				ajouter(part, "Attachment", mots[i] .. "Attachment", { CFrame = CF(a * miroir, b, c) * tourne })
			end
		end
		for ligne in MEMBRES:gmatch("[^\n]+") do
			if ligne:sub(1, 1) == "*" then
				membres(ligne, "Left", 1)
				membres(ligne, "Right", -1)
			else
				membres(ligne, "", 1)
			end
		end
		for _, cote in { "Left", "Right" } do
			for _, a in ARTICULATIONS do
				local nom, de, vers = a[1]:gsub("%*", cote), a[2]:gsub("%*", cote), a[3]:gsub("%*", cote)
				local piece = enfant(corps, vers)
				if a[1]:sub(1, 1) == "*" or cote == "Left" then
					local attaches = {
						Attachment0 = enfant(enfant(corps, de), nom .. "RigAttachment").p,
						Attachment1 = enfant(piece, nom .. "RigAttachment").p,
					}
					ajouter(piece, "AnimationConstraint", nom, attaches)
					ajouter(piece, "BallSocketConstraint", nom, attaches)
				end
			end
		end
		local humanoid = ajouter(corps, "Humanoid", "Humanoid", { HipHeight = 2, RigType = E.HumanoidRigType.R15 })
		ajouter(humanoid, "Animator", "Animator")
		corps.props.PrimaryPart = enfant(corps, "HumanoidRootPart").p
		return corps
	end
end
-- 6a. Poses
local function rotationEntre(u: any, v: any): any -- la plus petite rotation qui amène u sur v
	local axe, cosinus = u:Cross(v), math.clamp(u:Dot(v), -1, 1)
	if axe.Magnitude < 1e-6 then
		if cosinus > 0 then
			return IDENTITE
		end
		axe = u:Cross(if math.abs(u.X) < 0.9 then V3(1, 0, 0) else V3(0, 1, 0))
	end
	return rbx.CFrame.fromAxisAngle(axe.Unit, math.acos(cosinus))
end
local PLIE = Angles(math.pi / 2, 0, 0)
local POSE_ASSISE = { LeftHip = PLIE, RightHip = PLIE, LeftKnee = PLIE:Inverse(), RightKnee = PLIE:Inverse() }
-- IKControl : la main (ou le pied) va à sa cible, le coude ou le genou se plie. Rend la pose de la pièce demandée.
-- shortcut: chaînes de trois pièces, SmoothTime ignoré ; faire plus le jour où une pose bouge autre chose qu'un bras ou une jambe
local function suivreCible(ik: any, piece: any): any
	local bout, cible = interne(ik.props.EndEffector), interne(ik.props.Target)
	local poidsPose = lire(ik, "Weight")
	if not bout or not cible or not lire(ik, "Enabled") or poidsPose <= 0 then
		return nil
	end
	local main = if bout.classe.nom == "Attachment" then bout.parent else bout
	local poignet = enfantDeClasse(main, "AnimationConstraint")
	local avantBras = poignet and poignet.a
	local coude = avantBras and enfantDeClasse(avantBras, "AnimationConstraint")
	local bras = coude and coude.a
	local epaule = bras and enfantDeClasse(bras, "AnimationConstraint")
	if not epaule or not epaule.a or bras ~= interne(ik.props.ChainRoot) or (piece ~= main and piece ~= avantBras and piece ~= bras) then
		return nil
	elseif ik.enCours then
		erreur("IKControl : la cible est tenue par la main qu'elle guide, la pose tourne en rond")
	end
	ik.enCours = true
	local function attache(j: any, nom: string): any
		return lire(interne(j.props[nom]), "CFrame")
	end
	local e = cadreDe(epaule.a) * attache(epaule, "Attachment0") -- au repos, bras le long du corps
	local c = e * attache(epaule, "Attachment1"):Inverse() * attache(coude, "Attachment0")
	local p = c * attache(coude, "Attachment1"):Inverse() * attache(poignet, "Attachment0")
	local but = (if cible.classe.nom == "Attachment" then cadreMonde(cible) else cible.p:GetPivot()) * lire(ik, "Offset")
	local prise = attache(poignet, "Attachment1"):Inverse() * (if bout ~= main then lire(bout, "CFrame") else IDENTITE) * lire(ik, "EndEffectorOffset")
	local complete = lire(ik, "Type") == E.IKControlType.Transform
	local depuis, vers = (p * prise).Position, but.Position
	if complete then -- la main prend aussi l'orientation de la cible : c'est le poignet qu'on amène
		but *= prise:Inverse()
		depuis, vers = p.Position, but.Position
	end
	vers = depuis:Lerp(vers, math.min(poidsPose, 1))
	local a, b = (c.Position - e.Position).Magnitude, (depuis - c.Position).Magnitude
	local ligne = vers - e.Position
	ik.enCours = false
	if ligne.Magnitude < 1e-3 then
		return nil
	end
	local d, sens = math.clamp(ligne.Magnitude, math.abs(a - b) + 1e-3, a + b - 1e-3), ligne.Unit
	local pole = interne(ik.props.Pole)
	local coudeVers = if pole
		then (if pole.classe.nom == "Attachment" then cadreMonde(pole) else pole.p:GetPivot()).Position - e.Position
		else e:VectorToWorldSpace(if main.props.Name:match("Foot") then V3(0, 0, -1) else V3(0, -0.8, 0.6))
	local cote = coudeVers - sens * coudeVers:Dot(sens)
	if cote.Magnitude < 1e-3 then
		cote = e.UpVector - sens * e.UpVector:Dot(sens)
	end
	local cosinus = math.clamp((a * a + d * d - b * b) / (2 * a * d), -1, 1)
	local c2 = e.Position + sens * (a * cosinus) + cote.Unit * (a * math.sqrt(1 - cosinus * cosinus))
	local r1 = rotationEntre((c.Position - e.Position).Unit, (c2 - e.Position).Unit)
	local r2 = rotationEntre(r1 * (depuis - c.Position).Unit, (e.Position + sens * d - c2).Unit) * r1
	if piece == bras then
		return e.Rotation:Inverse() * r1 * e.Rotation
	elseif piece == avantBras then
		return (r1 * c.Rotation):Inverse() * r2 * c.Rotation
	end
	return if complete then (r2 * p.Rotation):Inverse() * but.Rotation else IDENTITE
end
function poseDe(j)
	local perso = j.parent and j.parent.parent
	local humanoid = perso and enfantDeClasse(perso, "Humanoid")
	if not humanoid then
		return j.props.Transform or IDENTITE
	end
	for _, ik in humanoid.enfants do
		local pose = ik.classe.nom == "IKControl" and suivreCible(ik, j.parent)
		if pose then
			return pose
		end
	end
	if j.props.Transform then
		return j.props.Transform
	elseif j.monde.assisSur[humanoid.p] and POSE_ASSISE[j.props.Name] then
		return POSE_ASSISE[j.props.Name]
	end
	return if j.props.Name == "RightShoulder" and enfantDeClasse(perso, "Tool") then PLIE else IDENTITE
end

-- 6b. Sièges : une soudure tient le joueur au siège. Bouger l'un entraîne l'autre, même ancré.
local function mondes(sim: any): { any }
	return { sim.serveur, table.unpack(sim.clients) }
end
local function etat(humanoid: any, nom: string)
	local avant = humanoid.etat or E.HumanoidStateType.Running
	humanoid.etat = E.HumanoidStateType[nom]
	if avant ~= humanoid.etat then
		tirer(humanoid, "StateChanged", avant, humanoid.etat)
	end
end
local function asseoir(siege: any, humanoid: any)
	local monde, corps = siege.monde, enfant(humanoid.parent, "HumanoidRootPart")
	local soudure = nouveau(monde, classe("Weld"), "SeatWeld")
	soudure.prive, soudure.occupant = true, humanoid
	soudure.props.Part0, soudure.props.Part1, soudure.props.C0 = siege.p, corps.p, ASSIS
	changerParent(soudure, siege)
	monde.assisSur[humanoid.p] = siege.p
	local function connaitre()
		poser(humanoid, "SeatPart", siege.p)
	end
	local tard = monde.sim.siegeTardif and not monde.estServeur -- défaut de Roblox : l'appareil apprend qu'on est assis avant de savoir où
	if tard then
		plusTard(monde, 0.05, coroutine.create(connaitre))
	else
		connaitre()
	end
	poser(siege, "Occupant", humanoid.p)
	etat(humanoid, "Seated")
	tirer(humanoid, "Seated", true, if tard then nil else siege.p)
end
local function lever(humanoid: any, retardSoudure: number?)
	local monde = humanoid.monde
	local siege = interne(monde.assisSur[humanoid.p])
	if not siege then
		return
	end
	local function lacher()
		if monde.assisSur[humanoid.p] ~= siege.p then
			return
		end
		monde.quittes[siege.p] = { humanoid = humanoid.p, heure = monde.sim.heure }
		monde.assisSur[humanoid.p] = nil
		local soudure = enfant(siege, "SeatWeld")
		if soudure then
			soudure.occupant = nil
			detruire(soudure)
		end
		poser(siege, "Occupant", nil)
	end
	if not monde.sim.seatPartBloque then
		poser(humanoid, "SeatPart", nil)
	end
	if retardSoudure then
		plusTard(monde, retardSoudure, coroutine.create(lacher))
	else
		lacher()
	end
	etat(humanoid, "Running")
	tirer(humanoid, "Seated", false, nil)
end
local function descendre(humanoid: any) -- demandé par un script : Sit = false, Jump = true, SeatWeld détruit
	local monde, sim = humanoid.monde, humanoid.monde.sim
	local nom = type(humanoid.cle) == "string" and humanoid.cle:sub(10)
	if nom and not monde.estServeur then
		sim.sauter(nom)
	elseif monde.estServeur then
		for _, m in mondes(sim) do
			local h = double(humanoid, m)
			if h then
				lever(h)
			end
		end
	else
		lever(humanoid)
	end
end
SPECIALES.Seat = {
	Occupant = {
		type = "Ref",
	},
}
METHODES.Seat = {
	Sit = function(p, humanoidP)
		local siege, humanoid = p[1], interne(humanoidP)
		local monde, sim = siege.monde, siege.monde.sim
		if not humanoid or not humanoid.classe.est.Humanoid then
			erreur("Sit attend un Humanoid")
		end
		local q = monde.quittes[p]
		if q and q.humanoid == humanoidP and sim.heure - q.heure < 3 then
			return -- le pire cas : la doc parle de 3 s de refus sur le siège qu'on vient de quitter
		elseif lire(siege, "Disabled") or siege.props.Occupant or lire(humanoid, "Health") <= 0 then
			return
		end
		for _, m in if monde.estServeur then mondes(sim) else { monde } do
			local s, h = if m == monde then siege else double(siege, m), if m == monde then humanoid else double(humanoid, m)
			if s and h and not m.assisSur[h.p] then
				asseoir(s, h)
			end
		end
	end,
}

-- 6c. Vie, outils, accessoires
local function mourir(humanoid: any)
	if humanoid.mort then
		return
	end
	humanoid.mort = true
	etat(humanoid, "Dead")
	tirer(humanoid, "Died")
	if humanoid.monde.estServeur then
		if humanoid.monde.assisSur[humanoid.p] then
			descendre(humanoid) -- Roblox casse les joints à la mort
		end
		humanoid.monde.sim.mort(humanoid)
	end
end
function suiteRecopie(d, nom, v)
	if d.classe.joint then
		revoir({ d })
	elseif nom == "Anchored" then
		reancrer(d)
	elseif nom == "Health" then
		tirer(d, "HealthChanged", v)
		if v <= 0 then
			mourir(d)
		end
	end
end
local function lache(o: any)
	local poignee = enfant(o, "Handle")
	local soudure = o.prise or (poignee and enfant(poignee, "AccessoryRigidConstraint"))
	if soudure then
		detruire(soudure)
		o.prise = nil
	end
end
local function attacher(accessoire: any, perso: any) -- par le nom de l'attache, comme Roblox (HatAttachment sur la tête…)
	local poignee = enfant(accessoire, "Handle")
	for _, a in if poignee then poignee.enfants else {} do
		for _, piece in if a.classe.nom == "Attachment" then perso.enfants else {} do
			local b = piece.classe.est.BasePart and enfant(piece, a.props.Name)
			if b and b.classe.nom == "Attachment" then
				ajouter(poignee, "RigidConstraint", "AccessoryRigidConstraint", { Attachment0 = a.p, Attachment1 = b.p })
				return
			end
		end
	end
end
function surChangementDeParent(o, _avant)
	if o.occupant and not o.parent then
		descendre(o.occupant)
	end
	local outil = o.classe.est.Tool
	if not outil and not o.classe.est.Accoutrement then
		return
	end
	local ici = o.monde.estServeur or not o.cle -- sinon la soudure arrive toute seule du serveur
	if o.porteur then
		if ici then
			lache(o)
		end
		if outil then
			tirer(o, "Unequipped")
		end
	end
	o.porteur = o.parent and enfantDeClasse(o.parent, "Humanoid") and o.parent
	if o.porteur and ici then
		local main, poignee = enfant(o.porteur, "RightHand"), enfant(o, "Handle")
		if not outil then
			attacher(o, o.porteur)
		elseif main and poignee then
			o.prise = ajouter(main, "Weld", "RightGrip", {
				Part0 = main.p,
				Part1 = poignee.p,
				C0 = lire(enfant(main, "RightGripAttachment"), "CFrame"),
				C1 = lire(o, "Grip"),
			})
		end
	end
	if o.porteur and outil then
		tirer(o, "Equipped")
	end
end
local function joueurDe(perso: any): any
	for _, p in perso.monde.jeu:GetService("Players"):GetPlayers() do
		if p.Character == perso.p then
			return p[1]
		end
	end
	return nil
end
local function versServeur(p: any): any -- ce que l'appareil demande pour son propre personnage, le serveur le fait
	local o = p[1]
	return if o.monde.estServeur then o else double(o, o.monde.sim.serveur) or o
end
local function ranger(humanoid: any)
	local joueur = joueurDe(humanoid.parent)
	for _, o in table.clone(humanoid.parent.enfants) do
		if o.classe.est.Tool then
			changerParent(o, joueur and enfant(joueur, "Backpack"))
		end
	end
end
SPECIALES.Tool = {
	Grip = {
		type = "CFrame",
		ecrire = function(o, v)
			poser(o, "Grip", exiger(v, "CFrame", "Grip"))
			if o.prise then
				o.prise.p.C1 = v
			end
		end,
	},
}
METHODES.Tool = {
	Activate = function(p)
		tirer(p[1], "Activated")
		local serveur = versServeur(p)
		if serveur ~= p[1] then
			tirer(serveur, "Activated")
		end
	end,
	Deactivate = function(p)
		tirer(p[1], "Deactivated")
	end,
}
DEFAUTS.Humanoid = { Health = 100 }
SPECIALES.Humanoid = {
	Health = {
		type = "Float32",
		ecrire = function(o, v)
			v = math.clamp(flottant(verifierNombre(v, { nom = "Health", type = "Float32" })), 0, lire(o, "MaxHealth"))
			if o.mort or lire(o, "Health") == v then
				return
			end
			poser(o, "Health", v)
			tirer(o, "HealthChanged", v)
			if v <= 0 then
				mourir(o)
			end
		end,
	},
	RootPart = {
		lire = function(o)
			local corps = o.parent and enfant(o.parent, "HumanoidRootPart")
			return corps and corps.p
		end,
	},
	Sit = {
		lire = function(o)
			return o.monde.assisSur[o.p] ~= nil
		end,
		ecrire = function(o, v)
			if v == false then
				descendre(o)
			end
		end,
	},
	Jump = {
		lire = function()
			return false
		end,
		ecrire = function(o, v)
			if v == true then
				descendre(o)
			end
		end,
	},
}
METHODES.Humanoid = {
	TakeDamage = function(p, degats)
		p.Health = lire(p[1], "Health") - verifierNombre(degats, { nom = "TakeDamage", type = "nombre" })
	end,
	GetState = function(p)
		return p[1].etat or E.HumanoidStateType.Running
	end,
	ChangeState = function(p, voulu)
		if verifierEnum(voulu, { nom = "ChangeState", enum = E.HumanoidStateType }).Name == "Jumping" then
			descendre(p[1])
		end
	end,
	SetStateEnabled = function(p, quoi, actif)
		local nom = verifierEnum(quoi, { nom = "SetStateEnabled", enum = E.HumanoidStateType }).Name
		p[1].coupes = p[1].coupes or {}
		p[1].coupes[nom] = not actif
		tirer(p[1], "StateEnabledChanged", quoi, actif)
	end,
	GetStateEnabled = function(p, quoi)
		return not (p[1].coupes and p[1].coupes[verifierEnum(quoi, { nom = "GetStateEnabled", enum = E.HumanoidStateType }).Name])
	end,
	EquipTool = function(p, outilP)
		local humanoid, outil = versServeur(p), interne(outilP)
		if not outil or not outil.classe.est.Tool then
			erreur("EquipTool attend un Tool")
		end
		outil = versServeur(outilP)
		if not outil.parent then
			return -- comme le vrai Roblox : sans erreur, et la main reste vide
		end
		if outil.monde ~= humanoid.monde then
			humanoid = p[1] -- outil créé sur l'appareil : le serveur ne le connaît pas
		end
		ranger(humanoid)
		changerParent(outil, humanoid.parent)
	end,
	UnequipTools = function(p)
		ranger(versServeur(p))
	end,
	AddAccessory = function(p, accessoire)
		accessoire.Parent = p.Parent
	end,
	GetAccessories = function(p)
		local t = {}
		for _, o in p[1].parent.enfants do
			if o.classe.est.Accessory then
				table.insert(t, o.p)
			end
		end
		return t
	end,
	RemoveAccessories = function(p)
		for _, accessoire in p:GetAccessories() do
			detruire(accessoire[1])
		end
	end,
	MoveTo = function(p, point, piece)
		exiger(point, "Vector3", "MoveTo")
		local o = p[1]
		local nom = type(o.cle) == "string" and o.cle:sub(10)
		local client = nom and o.monde.sim.clientDe[nom]
		local chez = if client then client.parCle[o.cle][1] else o -- c'est l'appareil du joueur qui fait marcher son corps
		chez.marche = { but = if piece then piece.CFrame:PointToWorldSpace(point) else point, fin = o.monde.sim.heure + 8, demande = o }
		o.monde.sim.marcheurs[chez] = true
	end,
}
-- Marche tout droit vers le but, sans obstacle ni pente ; abandonne au bout de 8 s, comme Roblox.
local function marcher(sim: any)
	for humanoid in table.clone(sim.marcheurs) do
		local m, corps = humanoid.marche, humanoid.parent and enfant(humanoid.parent, "HumanoidRootPart")
		local arrive = nil
		if not corps or humanoid.mort then
			arrive = false
		else
			local cadre = cadreDe(corps)
			local reste = (m.but - cadre.Position) * V3(1, 0, 1)
			local bloque = lire(corps, "Anchored") or humanoid.monde.assisSur[humanoid.p] ~= nil or racineDe(corps) ~= corps
			local pas = if bloque then 0 else lire(humanoid, "WalkSpeed") * sim.pas
			if not bloque and reste.Magnitude > 1e-3 then
				local sens = reste.Unit
				humanoid.props.MoveDirection = sens
				local ici = cadre.Position + (if reste.Magnitude <= pas then reste else sens * pas)
				poserCadre(corps, rbx.CFrame.fromMatrix(ici, V3(-sens.Z, 0, sens.X), V3(0, 1, 0), -sens))
			end
			arrive = if not bloque and reste.Magnitude <= pas + 1e-3 then true elseif sim.heure > m.fin then false else nil
		end
		if arrive ~= nil then
			sim.marcheurs[humanoid], humanoid.marche = nil, nil
			humanoid.props.MoveDirection = ZERO
			tirer(humanoid, "MoveToFinished", arrive)
			if m.demande ~= humanoid then
				tirer(m.demande, "MoveToFinished", arrive)
			end
		end
	end
end

-- 7. Objets et Workspace : méthodes communes, modèles, rayons, caméra ----------------------------------------------

METHODES.Object = {
	GetPropertyChangedSignal = function(p, nom)
		local m = membre(p[1].classe, nom)
		if not m or m.f or m.evenement then
			erreur(`{nom} n'est pas une propriété de {p[1].classe.nom}`)
		end
		return signal(p[1], "suivis", nom)
	end,
	IsA = function(p, nom)
		return p[1].classe.est[nom] == true or (classe(nom) == nil and erreur(`{nom} n'est pas une classe de Roblox`))
	end,
}
local ancetre
do
	local ATTRIBUTS = ensemble("string boolean number UDim UDim2 BrickColor Color3 Vector2 Vector3 CFrame NumberSequence ColorSequence NumberRange Rect Font nil")
	local function poserAttribut(o: any, nom: string, valeur: any)
		o.attributs = o.attributs or {}
		if o.attributs[nom] == valeur then
			return
		end
		o.attributs[nom] = valeur
		if o.suivisAttributs and o.suivisAttributs[nom] then
			declencher(o.suivisAttributs[nom])
		end
		tirer(o, "AttributeChanged", nom)
		for _, client in if o.vu then clients(o, o.vu) else {} do
			local d = double(o, client)
			if d then
				poserAttribut(d, nom, valeur)
			end
		end
	end
	local function changerEtiquette(o: any, etiquette: string, present: boolean)
		o.etiquettes = o.etiquettes or {}
		o.etiquettes[etiquette] = if present then true else nil
		presenter({ etiquette = etiquette, o = o, present = present and o.jeu })
		for _, client in if o.vu then clients(o, o.vu) else {} do
			local d = double(o, client)
			if d then
				changerEtiquette(d, etiquette, present)
			end
		end
	end
	local function chercher(o: any, profond: boolean?, f: (any) -> boolean): any
		for _, e in o.enfants do
			if f(e) then
				return e.p
			end
		end
		for _, e in if profond then descendants(o, {}) else {} do
			if f(e) then
				return e.p
			end
		end
		return nil
	end
	function ancetre(o: any, f: (any) -> boolean): any
		local q = o.parent
		while q do
			if f(q) then
				return q.p
			end
			q = q.parent
		end
		return nil
	end
	local function classeExiste(nom: string): string
		return if classe(nom) then nom else erreur(`{nom} n'est pas une classe de Roblox`)
	end
	METHODES.Instance = {
		Destroy = function(p)
			detruire(p[1])
		end,
		ClearAllChildren = function(p)
			for _, e in table.clone(p[1].enfants) do
				detruire(e)
			end
		end,
		Clone = function(p)
			if lire(p[1], "Archivable") == false then
				return nil
			end
			local paires = {}
			local d = copier(p[1], p[1].monde, paires)
			for _, q in paires do
				for _, nom in references(q.classe) do
					local cible = interne(q.props[nom])
					if cible and paires[cible] then
						q.props[nom] = paires[cible].p
					end
				end
			end
			return d.p
		end,
		GetChildren = function(p)
			local t = table.create(#p[1].enfants)
			for i, e in p[1].enfants do
				t[i] = e.p
			end
			return t
		end,
		GetDescendants = function(p)
			local t = descendants(p[1], {})
			for i, e in t do
				t[i] = e.p
			end
			return t
		end,
		GetFullName = function(p)
			return chemin(p[1])
		end,
		FindFirstChild = function(p, nom, profond)
			return chercher(p[1], profond, function(e)
				return e.props.Name == nom
			end)
		end,
		FindFirstDescendant = function(p, nom)
			return chercher(p[1], true, function(e)
				return e.props.Name == nom
			end)
		end,
		FindFirstChildOfClass = function(p, nom)
			classeExiste(nom)
			return chercher(p[1], false, function(e)
				return e.classe.nom == nom
			end)
		end,
		FindFirstChildWhichIsA = function(p, nom, profond)
			classeExiste(nom)
			return chercher(p[1], profond, function(e)
				return e.classe.est[nom] == true
			end)
		end,
		FindFirstAncestor = function(p, nom)
			return ancetre(p[1], function(e)
				return e.props.Name == nom
			end)
		end,
		FindFirstAncestorOfClass = function(p, nom)
			classeExiste(nom)
			return ancetre(p[1], function(e)
				return e.classe.nom == nom
			end)
		end,
		FindFirstAncestorWhichIsA = function(p, nom)
			classeExiste(nom)
			return ancetre(p[1], function(e)
				return e.classe.est[nom] == true
			end)
		end,
		WaitForChild = function(p, nom, delai)
			local o, sim = p[1], p[1].monde.sim
			local trouve = enfant(o, nom)
			if trouve then
				return trouve.p
			elseif sim.profondeur == 0 then
				erreur(`{nom} introuvable dans {chemin(o)}`)
			end
			local fil, fini = coroutine.running(), false
			local lien
			lien = signal(o, "signaux", "ChildAdded"):Connect(function(e)
				if e.Name == nom and not fini then
					fini = true
					lien:Disconnect()
					reprendre(sim, fil, e)
				end
			end)
			plusTard(o.monde, delai or 5, coroutine.create(function()
				if fini then
					return
				elseif delai then
					fini = true
					lien:Disconnect()
					reprendre(sim, fil, nil)
				else
					avertir(sim, `Infinite yield possible on '{chemin(o)}:WaitForChild("{nom}")'`)
				end
			end))
			return coroutine.yield()
		end,
		IsDescendantOf = function(p, autre)
			return estDans(p[1], interne(autre))
		end,
		IsAncestorOf = function(p, autre)
			return estDans(interne(autre), p[1])
		end,
		GetAttribute = function(p, nom)
			return p[1].attributs and p[1].attributs[nom]
		end,
		GetAttributes = function(p)
			return table.clone(p[1].attributs or {})
		end,
		SetAttribute = function(p, nom, valeur)
			if type(nom) ~= "string" or #nom > 100 or not nom:match("^[%w_%.%-/]+$") or nom:match("^RBX") then
				erreur(`« {nom} » ne peut pas servir de nom d'attribut (lettres sans accent, chiffres, _ . - /, 100 au plus)`)
			elseif not ATTRIBUTS[typeDe(valeur)] then
				erreur(`l'attribut {nom} ne peut pas contenir : {typeDe(valeur)}`)
			end
			poserAttribut(p[1], nom, valeur)
		end,
		GetAttributeChangedSignal = function(p, nom)
			return signal(p[1], "suivisAttributs", nom)
		end,
		AddTag = function(p, etiquette)
			changerEtiquette(p[1], etiquette, true)
		end,
		RemoveTag = function(p, etiquette)
			changerEtiquette(p[1], etiquette, false)
		end,
		HasTag = function(p, etiquette)
			return p[1].etiquettes ~= nil and p[1].etiquettes[etiquette] == true
		end,
		GetTags = function(p)
			local t = {}
			for etiquette in p[1].etiquettes or {} do
				table.insert(t, etiquette)
			end
			table.sort(t)
			return t
		end,
	}
end

-- 7a. Modèles
local function pieces(o: any): { any }
	local t = if o.classe.est.BasePart then { o } else {}
	for _, d in descendants(o, {}) do
		if d.classe.est.BasePart then
			table.insert(t, d)
		end
	end
	return t
end
local pivot
do
	local function etendue(cadre: any, taille: any): (number, number, number) -- demi-boîte droite autour d'une boîte tournée
		local _, _, _, a, b, c, d, e, f, g, h, i = cadre:GetComponents()
		local x, y, z = taille.X / 2, taille.Y / 2, taille.Z / 2
		return math.abs(a) * x + math.abs(b) * y + math.abs(c) * z,
			math.abs(d) * x + math.abs(e) * y + math.abs(f) * z,
			math.abs(g) * x + math.abs(h) * y + math.abs(i) * z
	end
	local function boite(o: any, repere: any): (any, any)
		local x1, y1, z1, x2, y2, z2 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
		local vers = repere:Inverse()
		for _, q in pieces(o) do
			local c = vers * cadreDe(q)
			local ex, ey, ez = etendue(c, lire(q, "Size"))
			x1, y1, z1 = math.min(x1, c.X - ex), math.min(y1, c.Y - ey), math.min(z1, c.Z - ez)
			x2, y2, z2 = math.max(x2, c.X + ex), math.max(y2, c.Y + ey), math.max(z2, c.Z + ez)
		end
		if x1 > x2 then
			return repere, ZERO
		end
		return repere * CF((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), V3(x2 - x1, y2 - y1, z2 - z1)
	end
	function pivot(o: any): any
		if o.classe.est.BasePart then
			return cadreDe(o) * lire(o, "PivotOffset")
		elseif not o.classe.est.Model then
			return lire(o, "CFrame")
		end
		local principale = interne(o.props.PrimaryPart)
		if principale and estDans(principale, o) then
			return pivot(principale)
		end
		return o.props.WorldPivot or (boite(o, IDENTITE)) -- jamais réglé : le centre de la boîte, comme Roblox
	end
	local function pivoter(o: any, cadre: any)
		if o.classe.est.BasePart then
			return poserCadre(o, cadre * lire(o, "PivotOffset"):Inverse())
		elseif not o.classe.est.Model then
			o.p.CFrame = cadre
			return
		end
		local delta, faits = cadre * pivot(o):Inverse(), {}
		for _, d in descendants(o, { o }) do
			if d.classe.est.Model and (d.props.WorldPivot or d == o) then
				poser(d, "WorldPivot", if d == o then cadre else delta * d.props.WorldPivot)
			elseif d.classe.est.BasePart then
				local racine = racineDe(d) -- un assemblage se déplace une seule fois, d'un bloc
				if not faits[racine] then
					faits[racine] = true
					poserCadre(racine, delta * cadreDe(racine))
				end
			end
		end
	end
	METHODES.PVInstance = {
		GetPivot = function(p)
			return pivot(p[1])
		end,
		PivotTo = function(p, cadre)
			pivoter(p[1], exiger(cadre, "CFrame", "PivotTo"))
		end,
	}
	SPECIALES.Model = {
		WorldPivot = {
			type = "CFrame",
			lire = pivot,
			ecrire = function(o, v)
				poser(o, "WorldPivot", exiger(v, "CFrame", "WorldPivot"))
			end,
		},
	}
	local function agrandir(o: any, f: number)
		local centre = pivot(o)
		for _, d in descendants(o, {}) do
			if d.classe.est.BasePart then
				local relatif = centre:Inverse() * cadreDe(d)
				if not d.tenu then
					poserCadre(d, centre * (relatif + relatif.Position * (f - 1)))
				end
				d.p.Size = lire(d, "Size") * f
			elseif d.classe.nom == "Attachment" then
				local c = lire(d, "CFrame")
				d.p.CFrame = c + c.Position * (f - 1)
			elseif d.classe.est.JointInstance then
				for _, nom in { "C0", "C1" } do
					local c = lire(d, nom)
					d.p[nom] = c + c.Position * (f - 1)
				end
			elseif d.classe.nom == "WeldConstraint" and d.ecart then
				d.ecart += d.ecart.Position * (f - 1)
			elseif d.classe.est.Humanoid then
				d.p.HipHeight = lire(d, "HipHeight") * f
			end
		end
	end
	METHODES.Model = {
		GetBoundingBox = function(p)
			return boite(p[1], pivot(p[1]))
		end,
		GetExtentsSize = function(p)
			local _, taille = boite(p[1], pivot(p[1]))
			return taille
		end,
		MoveTo = function(p, position)
			pivoter(p[1], pivot(p[1]).Rotation + exiger(position, "Vector3", "MoveTo"))
		end,
		TranslateBy = function(p, vecteur)
			pivoter(p[1], pivot(p[1]) + exiger(vecteur, "Vector3", "TranslateBy"))
		end,
		GetScale = function(p)
			return p[1].echelle or 1
		end,
		ScaleTo = function(p, echelle)
			local o = p[1]
			agrandir(o, echelle / (o.echelle or 1))
			o.echelle = echelle
		end,
	}
end
METHODES.BasePart = {
	GetMass = function(p)
		return p.Mass
	end,
	GetRootPart = function(p)
		return p.AssemblyRootPart
	end,
	GetConnectedParts = function(p)
		local t = {}
		for _, q in assemblage(p[1]) do
			table.insert(t, q.p)
		end
		return t
	end,
	GetJoints = function(p)
		local t = {}
		for _, j in p[1].joints or {} do
			table.insert(t, j.p)
		end
		return t
	end,
	GetTouchingParts = function(p)
		return p[1].monde.jeu.Workspace:GetPartsInPart(p)
	end,
	SetNetworkOwner = function(p, _)
		if lire(racineDe(p[1]), "Anchored") then
			erreur("SetNetworkOwner est refusé sur une pièce ancrée")
		end
	end,
	SetNetworkOwnershipAuto = function() end,
	GetNetworkOwner = function(p)
		local joueur = p[1].parent and joueurDe(p[1].parent)
		return joueur and not lire(p[1], "Anchored") and joueur.p or nil
	end,
	ApplyImpulse = function() end, -- aucune physique ici
	ApplyAngularImpulse = function() end,
}

-- 7b. Rayons et volumes, sur les boîtes orientées des pièces
local FILTRE = {} :: any -- RaycastParams et OverlapParams : un champ mal écrit est refusé
do
	local CHAMPS = {
		RaycastParams = "FilterType FilterDescendantsInstances IgnoreWater CollisionGroup RespectCanCollide BruteForceAllSlow",
		OverlapParams = "FilterType FilterDescendantsInstances MaxParts CollisionGroup RespectCanCollide BruteForceAllSlow Tolerance",
	} :: any
	for nom, champs in CHAMPS do
		local permis = ensemble(champs)
		local mt = {
			__index = function(t, cle)
				if cle == "AddToFilter" then
					return function(_, objets)
						local liste = table.clone(t[1].FilterDescendantsInstances)
						for _, o in if interne(objets) then { objets } else objets do
							table.insert(liste, o)
						end
						t[1].FilterDescendantsInstances = liste
					end
				end
				return if permis[cle] then t[1][cle] else erreur(`{cle} n'existe pas dans {nom}`)
			end,
			__newindex = function(t, cle, v)
				t[1][if permis[cle] then cle else erreur(`{cle} n'existe pas dans {nom}`)] = v
			end,
		}
		TYPES[mt] = nom
		FILTRE[nom] = {
			new = function()
				return setmetatable({
					{ FilterType = E.RaycastFilterType.Exclude, FilterDescendantsInstances = {}, IgnoreWater = false, MaxParts = 0, CollisionGroup = "Default", RespectCanCollide = false, BruteForceAllSlow = false },
				}, mt)
			end,
		}
	end
	local function candidates(monde: any, filtre: any): { any } -- les pièces que la recherche peut voir
		local f = if filtre then filtre[1] else { FilterDescendantsInstances = {} }
		local cites, t = {}, {}
		for _, p in f.FilterDescendantsInstances do
			cites[interne(p) or erreur("le filtre attend une liste d'objets")] = true
		end
		local function garder(o: any)
			if o.espace and (lire(o, "CanQuery") or lire(o, "CanCollide")) and not (f.RespectCanCollide and not lire(o, "CanCollide")) then
				table.insert(t, o)
			end
		end
		if f.FilterType and interner(f.FilterType) == E.RaycastFilterType.Include then
			local vus = {}
			for racine in cites do
				for _, o in pieces(racine) do
					if not vus[o] then
						vus[o] = true
						garder(o)
					end
				end
			end
			return t
		end
		for o in monde.pieces do
			local q = o
			while next(cites) and q and not cites[q] do
				q = q.parent
			end
			if not next(cites) or not q then
				garder(o)
			end
		end
		return t
	end
	local ResultatRayon = {}
	TYPES[ResultatRayon] = "RaycastResult"
	local function rayon(monde: any, origine: any, direction: any, filtre: any): any
		local meilleur, piece, normale = 1, nil, nil
		for _, o in candidates(monde, filtre) do
			local cadre, taille = cadreDe(o), lire(o, "Size")
			local demi = taille * 0.5
			local versPiece2 = cadre.Position - origine
			-- Trop loin de la droite ? On évite le calcul complet.
			local t = math.clamp(versPiece2:Dot(direction) / direction:Dot(direction), 0, 1)
			if (versPiece2 - direction * t).Magnitude <= demi.Magnitude then
				local a, d = cadre:PointToObjectSpace(origine), cadre:VectorToObjectSpace(direction)
				local entree, sortie, face = -math.huge, math.huge, nil
				for _, axe in { "X", "Y", "Z" } do
					local x, dx, h = a[axe], d[axe], demi[axe]
					if math.abs(dx) < 1e-9 then
						if math.abs(x) > h then
							entree, sortie = 1, 0
						end
					else
						local t1, t2 = (-h - x) / dx, (h - x) / dx
						if t1 > t2 then
							t1, t2 = t2, t1
						end
						if t1 > entree then
							entree, face = t1, { axe = axe, signe = -math.sign(dx) }
						end
						sortie = math.min(sortie, t2)
					end
				end
				if entree <= sortie and entree >= 0 and entree <= meilleur then -- parti de l'intérieur : la pièce n'est pas touchée
					meilleur, piece = entree, o
					normale = cadre:VectorToWorldSpace(V3(if face.axe == "X" then face.signe else 0, if face.axe == "Y" then face.signe else 0, if face.axe == "Z" then face.signe else 0))
				end
			end
		end
		return piece
			and setmetatable({
				Instance = piece.p,
				Position = origine + direction * meilleur,
				Normal = normale,
				Distance = (direction * meilleur).Magnitude,
				Material = lire(piece, "Material"),
			}, ResultatRayon)
	end
	local function axes(cadre: any): { any }
		return { cadre.RightVector, cadre.UpVector, cadre.LookVector }
	end
	local function seTouchent(c1: any, t1: any, c2: any, t2: any): boolean -- axes séparateurs de deux boîtes tournées
		local a1, a2 = axes(c1), axes(c2)
		local essais = { a1[1], a1[2], a1[3], a2[1], a2[2], a2[3] }
		for _, u in a1 do
			for _, v in a2 do
				local w = u:Cross(v)
				if w.Magnitude > 1e-6 then
					table.insert(essais, w.Unit)
				end
			end
		end
		local entre = c2.Position - c1.Position
		for _, axe in essais do
			local portee1 = math.abs(axe:Dot(a1[1])) * t1.X + math.abs(axe:Dot(a1[2])) * t1.Y + math.abs(axe:Dot(a1[3])) * t1.Z
			local portee2 = math.abs(axe:Dot(a2[1])) * t2.X + math.abs(axe:Dot(a2[2])) * t2.Y + math.abs(axe:Dot(a2[3])) * t2.Z
			if math.abs(axe:Dot(entre)) >= (portee1 + portee2) / 2 then
				return false
			end
		end
		return true
	end
	local function trouver(monde: any, filtre: any, sauf: any, f: (any, any) -> boolean): { any }
		local t = {}
		for _, o in candidates(monde, filtre) do
			if o ~= sauf and f(cadreDe(o), lire(o, "Size")) then
				table.insert(t, o)
			end
		end
		table.sort(t, function(a, b)
			return chemin(a) < chemin(b)
		end)
		local maxi = if filtre then filtre[1].MaxParts else 0
		for i, o in t do
			t[i] = if maxi > 0 and i > maxi then nil else o.p
		end
		return t
	end
	METHODES.WorldRoot = {
		Raycast = function(p, origine, direction, filtre)
			exiger(origine, "Vector3", "Raycast")
			exiger(direction, "Vector3", "Raycast")
			return if direction.Magnitude == 0 then nil else rayon(p[1].monde, origine, direction, filtre)
		end,
		GetPartBoundsInRadius = function(p, centre, portee2, filtre)
			return trouver(p[1].monde, filtre, nil, function(cadre, taille)
				local a, h = cadre:PointToObjectSpace(centre), taille * 0.5
				return V3(math.max(math.abs(a.X) - h.X, 0), math.max(math.abs(a.Y) - h.Y, 0), math.max(math.abs(a.Z) - h.Z, 0)).Magnitude <= portee2
			end)
		end,
		GetPartBoundsInBox = function(p, cadre1, taille1, filtre)
			return trouver(p[1].monde, filtre, nil, function(cadre, taille)
				return seTouchent(cadre1, taille1, cadre, taille)
			end)
		end,
		GetPartsInPart = function(p, piece, filtre)
			local o = interne(piece)
			return trouver(p[1].monde, filtre, o, function(cadre, taille)
				return seTouchent(cadreDe(o), lire(o, "Size"), cadre, taille)
			end)
		end,
		BulkMoveTo = function(_, parts, cadres)
			if #parts ~= #cadres then
				erreur(`BulkMoveTo : {#parts} pièces pour {#cadres} positions`)
			end
			for i, part in parts do
				local o, cadre = part[1], cadres[i]
				if typeof(cadre) ~= "CFrame" then
					exiger(cadre, "CFrame", "BulkMoveTo")
				elseif o.tenu or o.vu or o.suivis then
					poserCadre(o, cadre)
				else
					o.props.CFrame = cadre
				end
			end
		end,
	}
end
METHODES.Workspace = {
	GetServerTimeNow = function(p)
		return p[1].monde.sim.heure
	end,
	-- shortcut: aucun choc ici, ces deux appels ne font rien ; à écrire le jour où un essai a besoin de corps qui se heurtent
	RegisterCollisionGroup = function() end,
	CollisionGroupSetCollidable = function() end,
}
DEFAUTS.Workspace = { DistributedGameTime = 0 }

-- 7c. Caméra. Deux repères : l'écran entier (« viewport »), et celui des boutons, qui commence sous la barre du haut.
do
	SPECIALES.Camera = {
		ViewportSize = {
			lire = function(o)
				return o.monde.ecran or V2(1, 1)
			end,
		},
	}
	for _, nom in { "CFrame", "Focus" } do
		SPECIALES.Camera[nom] = {
			type = "CFrame",
			ecrire = function(o, v)
				o.tenue = o.tenue or o.monde.sim.profondeur == 0 -- posée par l'essai : elle ne suit plus le joueur
				if lire(o, nom) ~= exiger(v, "CFrame", nom) then
					poser(o, nom, v)
				end
			end,
		}
	end
	local function demiChamp(o: any): (number, number, any) -- demi-largeur et demi-hauteur vues à 1 stud
		local ecran = lire(o, "ViewportSize")
		local h = math.tan(math.rad(lire(o, "FieldOfView")) / 2)
		return h * ecran.X / ecran.Y, h, ecran
	end
	local function versRayon(p: any, x: number, y: number, profondeur: number?): any
		local l, h, ecran = demiChamp(p[1])
		local cadre = lire(p[1], "CFrame")
		local direction = cadre:VectorToWorldSpace(V3((2 * x / ecran.X - 1) * l, (1 - 2 * y / ecran.Y) * h, -1)).Unit
		return rbx.Ray.new(cadre.Position + direction * (profondeur or 0), direction) -- long d'un seul stud
	end
	local function versEcran(p: any, point: any): (any, boolean)
		local l, h, ecran = demiChamp(p[1])
		local a = lire(p[1], "CFrame"):PointToObjectSpace(point)
		local x, y = (1 + a.X / -a.Z / l) * ecran.X / 2, (1 - a.Y / -a.Z / h) * ecran.Y / 2
		return V3(x, y, -a.Z), a.Z < 0 and x >= 0 and x <= ecran.X and y >= 0 and y <= ecran.Y
	end
	METHODES.Camera = {
		ViewportPointToRay = versRayon,
		ScreenPointToRay = function(p, x, y, profondeur)
			return versRayon(p, x, y + BARRE, profondeur)
		end,
		WorldToViewportPoint = versEcran,
		WorldToScreenPoint = function(p, point)
			local v, visible = versEcran(p, point)
			return v - V3(0, BARRE, 0), visible
		end,
		GetRenderCFrame = function(p)
			return lire(p[1], "CFrame")
		end,
	}
end
local RECUL = V3(0, 4.5, 11.7) -- derrière et au-dessus du joueur, comme la caméra de départ de Roblox
local function suivreJoueur(client: any)
	local camera = client.camera[1]
	local mode = lire(camera, "CameraType").Name
	local corps = client.parCle["racine:" .. client.nom]
	if corps and not camera.tenue and mode ~= "Scriptable" and mode ~= "Fixed" then
		local centre = cadreDe(corps[1]).Position + V3(0, 1.5, 0)
		camera.props.Focus, camera.props.CFrame = CF(centre), rotationEntre(V3(0, 0, -1), -RECUL.Unit) + (centre + RECUL)
	end
end

-- 8. Mouvements (Tween), étapes du rendu, commandes des joueurs, interface ------------------------------------------

local function service(monde: any, nom: string): any
	return monde.jeu:GetService(nom)[1]
end

-- 8a. Tween. Seule la courbe « In » est écrite : « Out » et « InOut » s'en déduisent.
local creerTweenInfo, avancerTweens
do
	local COURBES = {
		Linear = function(t)
			return t
		end,
		Sine = function(t)
			return 1 - math.cos(t * math.pi / 2)
		end,
		Quad = function(t)
			return t ^ 2
		end,
		Cubic = function(t)
			return t ^ 3
		end,
		Quart = function(t)
			return t ^ 4
		end,
		Quint = function(t)
			return t ^ 5
		end,
		Exponential = function(t)
			return 2 ^ (10 * t - 10)
		end,
		Circular = function(t)
			return 1 - math.sqrt(1 - t * t)
		end,
		Back = function(t)
			return t * t * (2.70158 * t - 1.70158)
		end,
		Elastic = function(t)
			return -2 ^ (10 * t - 10) * math.sin((t - 1.075) * 2 * math.pi / 0.3)
		end,
		Bounce = function(t)
			local r = 1 - t
			for _, saut in { { 1 / 2.75, 0, 0 }, { 2 / 2.75, 1.5, 0.75 }, { 2.5 / 2.75, 2.25, 0.9375 }, { 2, 2.625, 0.984375 } } do
				if r < saut[1] then
					return 1 - (7.5625 * (r - saut[2] / 2.75) ^ 2 + saut[3])
				end
			end
			return 0
		end,
	} :: { [string]: (number) -> number }
	local function avancement(t: number, style: any, sens: any): number
		if t <= 0 or t >= 1 then
			return math.clamp(t, 0, 1)
		end
		local f = COURBES[style.Name] or erreur(`le style {style.Name} ne va pas dans un Tween`)
		if sens.Name == "In" then
			return f(t)
		elseif sens.Name == "Out" then
			return 1 - f(1 - t)
		end
		return if t < 0.5 then f(2 * t) / 2 else 1 - f(2 - 2 * t) / 2
	end
	local ANIMABLES = ensemble("number boolean CFrame Rect Color3 UDim UDim2 Vector2 Vector3 EnumItem")
	local function melanger(a: any, b: any, k: number): any
		local genre = typeDe(a)
		if genre == "number" then
			return a + (b - a) * k
		elseif genre == "boolean" or genre == "EnumItem" then
			return if k >= 1 then b else a
		elseif genre == "UDim" then
			return rbx.UDim.new(a.Scale + (b.Scale - a.Scale) * k, math.round(a.Offset + (b.Offset - a.Offset) * k))
		elseif genre == "Rect" then
			local mini, maxi = a.Min:Lerp(b.Min, k), a.Max:Lerp(b.Max, k)
			return rbx.Rect.new(mini.X, mini.Y, maxi.X, maxi.Y)
		end
		return a:Lerp(b, k)
	end
	local TweenInfoMeta = {} :: any
	TYPES[TweenInfoMeta] = "TweenInfo"
	function TweenInfoMeta.__index(_, nom)
		return erreur(`{nom} n'existe pas dans TweenInfo`)
	end
	function creerTweenInfo(duree, style, sens, repetitions, retour, delai)
		local nombre = { nom = "TweenInfo", type = "nombre" }
		return table.freeze(setmetatable({
			Time = verifierNombre(if duree == nil then 1 else duree, nombre),
			EasingStyle = verifierEnum(style or "Quad", { nom = "TweenInfo", enum = E.EasingStyle }),
			EasingDirection = verifierEnum(sens or "Out", { nom = "TweenInfo", enum = E.EasingDirection }),
			RepeatCount = verifierNombre(repetitions or 0, nombre),
			Reverses = retour == true,
			DelayTime = verifierNombre(delai or 0, nombre),
		}, TweenInfoMeta))
	end
	SPECIALES.Tween = {
		TweenInfo = {
			lire = function(o)
				return o.info
			end,
		},
	}
	METHODES.TweenService = {
		Create = function(p, objet, info, buts)
			local cible = interne(objet) or erreur("TweenService:Create attend d'abord un objet")
			if typeDe(info) ~= "TweenInfo" then
				erreur("TweenService:Create attend un TweenInfo, puis une table de propriétés")
			end
			for nom, but in buts do
				local m = membre(cible.classe, nom) or inconnu(cible, nom)
				local avant = lire(cible, nom)
				if m.seule or typeDe(avant) ~= typeDe(but) or not ANIMABLES[typeDe(but)] then
					erreur(`TweenService:Create : {nom} ({typeDe(avant)}) ne peut pas aller vers {tostring(but)} ({typeDe(but)})`)
				end
			end
			local t = nouveau(p[1].monde, classe("Tween"))
			t.cible, t.info, t.buts, t.temps, t.props.Instance = cible, info, table.clone(buts), 0, objet
			return t.p
		end,
		GetValue = function(_, alpha, style, sens)
			return avancement(alpha, verifierEnum(style, { nom = "GetValue", enum = E.EasingStyle }), verifierEnum(sens, { nom = "GetValue", enum = E.EasingDirection }))
		end,
	}
	local function finirTween(t: any, etatFinal: any)
		t.monde.tweens[t], t.temps, t.depart = nil, 0, nil
		poser(t, "PlaybackState", etatFinal)
		tirer(t, "Completed", etatFinal)
	end
	METHODES.TweenBase = {
		Play = function(p)
			local t = p[1]
			local tweens = t.monde.tweens
			if tweens[t] then
				return
			end
			for autre in table.clone(tweens) do -- le dernier lancé gagne : l'ancien est annulé
				for nom in if autre.cible == t.cible then t.buts else {} do
					if autre.buts[nom] ~= nil and tweens[autre] then
						finirTween(autre, E.PlaybackState.Cancelled)
					end
				end
			end
			t.monde.sim.numero += 1
			tweens[t] = t.monde.sim.numero
			poser(t, "PlaybackState", if t.temps < t.info.DelayTime then E.PlaybackState.Delayed else E.PlaybackState.Playing)
		end,
		Pause = function(p)
			local t = p[1]
			if t.monde.tweens[t] and p.PlaybackState == E.PlaybackState.Playing then
				t.monde.tweens[t] = nil
				poser(t, "PlaybackState", E.PlaybackState.Paused)
			end
		end,
		Cancel = function(p)
			if p[1].monde.tweens[p[1]] or p.PlaybackState == E.PlaybackState.Paused then
				finirTween(p[1], E.PlaybackState.Cancelled)
			end
		end,
	}
	function avancerTweens(monde: any)
		local tweens, ordre = monde.tweens, {}
		for t in tweens do
			table.insert(ordre, t)
		end
		table.sort(ordre, function(a, b)
			return tweens[a] < tweens[b]
		end)
		for _, t in ordre do
			local info = t.info
			t.temps += monde.sim.pas
			local ecoule = t.temps - info.DelayTime
			if tweens[t] and ecoule > 0 then
				local cible = t.cible.p
				if not t.depart then
					t.depart = {}
					for nom in t.buts do
						t.depart[nom] = cible[nom]
					end
					poser(t, "PlaybackState", E.PlaybackState.Playing)
				end
				local cycle = info.Time * (if info.Reverses then 2 else 1)
				local fini = info.RepeatCount >= 0 and ecoule >= cycle * (info.RepeatCount + 1) - 1e-6
				local phase = if cycle > 0 then ecoule % cycle else 0
				local k = if fini
					then (if info.Reverses then 0 else 1)
					elseif phase > info.Time then (cycle - phase) / info.Time
					else phase / info.Time
				local courbe = avancement(k, info.EasingStyle, info.EasingDirection)
				for nom, but in t.buts do
					cible[nom] = if k >= 1 then but elseif k <= 0 then t.depart[nom] else melanger(t.depart[nom], but, courbe)
				end
				if fini and tweens[t] then
					finirTween(t, E.PlaybackState.Completed)
				end
			end
		end
	end
end

-- 8b. RunService
METHODES.RunService = {
	IsClient = function(p)
		return not p[1].monde.estServeur
	end,
	IsServer = function(p)
		return p[1].monde.estServeur
	end,
	IsStudio = function()
		return false
	end,
	IsRunning = function()
		return true
	end,
	BindToRenderStep = function(p, nom, priorite, f)
		verifierNombre(priorite, { nom = "BindToRenderStep", type = "nombre" })
		table.insert(p[1].monde.rendu, { nom = nom, priorite = priorite, f = f })
		table.sort(p[1].monde.rendu, function(a, b)
			return a.priorite < b.priorite
		end)
	end,
	UnbindFromRenderStep = function(p, nom)
		local rendu = p[1].monde.rendu
		for i = #rendu, 1, -1 do
			if rendu[i].nom == nom then
				table.remove(rendu, i)
			end
		end
	end,
}
local PRIORITE_CAMERA = 200 -- Enum.RenderPriority.Camera
local function simulerImage(monde: any)
	local run, pas, duree = service(monde, "RunService"), monde.sim.pas, monde.sim.heure - 1766900000
	avancerTweens(monde)
	tirer(run, "PreAnimation", pas)
	for _, j in monde.poses do -- « not persistent » : la pose de l'image précédente s'efface
		j.props.Transform = nil
	end
	monde.poses = {}
	tirer(run, "Stepped", duree, pas)
	tirer(run, "PreSimulation", pas)
	tirer(run, "PostSimulation", pas)
	tirer(run, "Heartbeat", pas)
end
local function dessinerImage(client: any)
	local pas, suivie = client.sim.pas, false
	for _, r in table.clone(client.rendu) do
		if r.priorite >= PRIORITE_CAMERA and not suivie then
			suivreJoueur(client)
			suivie = true
		end
		reprendre(client.sim, coroutine.create(r.f), pas)
	end
	if not suivie then
		suivreJoueur(client)
	end
	local run = service(client, "RunService")
	tirer(run, "RenderStepped", pas)
	tirer(run, "PreRender", pas)
end

-- 8c. Interface : place des cadres et ce qui se voit vraiment
do
	-- shortcut: Size, Position, AnchorPoint et UISizeConstraint seulement ; UIListLayout et AutomaticSize le jour où un essai mesure une liste
	local placeEcran
	local function tailleEcran(o: any): any
		local est = o.classe.est
		if est.ScreenGui then
			local ecran = o.monde.ecran or rbx.Vector2.zero
			return if placeEcran(o).Y < 0 then ecran else ecran - V2(0, BARRE)
		elseif est.SurfaceGui then
			return lire(o, "CanvasSize")
		elseif est.BillboardGui then
			return V2(lire(o, "Size").X.Offset, lire(o, "Size").Y.Offset)
		end
		local parent = interne(ancetre(o, function(q)
			return q.classe.est.GuiBase2d == true
		end))
		if not parent or not est.GuiObject then
			return rbx.Vector2.zero
		end
		local cadre, taille = lire(parent, "AbsoluteSize"), lire(o, "Size")
		local x, y = cadre.X * taille.X.Scale + taille.X.Offset, cadre.Y * taille.Y.Scale + taille.Y.Offset
		local limite = enfantDeClasse(o, "UISizeConstraint")
		if limite then
			local mini, maxi = lire(limite, "MinSize"), lire(limite, "MaxSize")
			x, y = math.max(math.min(x, maxi.X), mini.X), math.max(math.min(y, maxi.Y), mini.Y)
		end
		return V2(x, y)
	end
	function placeEcran(o: any): any
		if o.classe.est.LayerCollector then
			local bords = o.classe.est.ScreenGui and lire(o, "ScreenInsets").Name
			return V2(0, if bords == "None" or bords == "DeviceSafeInsets" or (bords and lire(o, "IgnoreGuiInset")) then -BARRE else 0)
		end
		local parent = interne(ancetre(o, function(q)
			return q.classe.est.GuiBase2d == true
		end))
		if not parent or not o.classe.est.GuiObject then
			return rbx.Vector2.zero
		end
		local cadre, place, ancre, taille = lire(parent, "AbsoluteSize"), lire(o, "Position"), lire(o, "AnchorPoint"), lire(o, "AbsoluteSize")
		return lire(parent, "AbsolutePosition")
			+ V2(cadre.X * place.X.Scale + place.X.Offset - ancre.X * taille.X, cadre.Y * place.Y.Scale + place.Y.Offset - ancre.Y * taille.Y)
	end
	SPECIALES.GuiBase2d = { AbsoluteSize = { lire = tailleEcran }, AbsolutePosition = { lire = placeEcran } }
	DEFAUTS.LayerCollector = { Enabled = true, ResetOnSpawn = true }
	DEFAUTS.ScreenGui = { Enabled = true, ResetOnSpawn = true, IgnoreGuiInset = false }
end
local function cachePar(o: any): string? -- nil si l'objet se voit vraiment, sinon ce qui le cache
	local q = o
	while q do
		if q.classe.est.LayerCollector then
			local chezLui = ancetre(q, function(x)
				return x.classe.nom == "PlayerGui"
			end)
			return if not lire(q, "Enabled")
				then `{q.props.Name}.Enabled est faux`
				elseif not chezLui and not (q.espace and not q.classe.est.ScreenGui) then `{q.props.Name} n'est pas dans PlayerGui`
				else nil
		elseif q.classe.est.GuiObject and not lire(q, "Visible") then
			return `{q.props.Name}.Visible est faux`
		end
		q = q.parent
	end
	return "il n'est dans aucune interface"
end

-- 8d. Commandes : clavier et souris, doigt, manette
SPECIALES.GuiObject = {
	GuiState = {
		lire = function(o)
			return if lire(o, "Interactable") then o.appui or E.GuiState.Idle else E.GuiState.NonInteractable
		end,
	},
}
local function changerAppui(o: any, nom: string)
	o.appui = E.GuiState[nom]
	signaler(o, "GuiState")
end
local function survoler(client: any, o: any) -- la souris quitte un bouton pour un autre (nil : aucun)
	local avant = client.survole
	client.survole = o
	if avant and avant ~= o and not avant.detruit then
		changerAppui(avant, "Idle")
		tirer(avant, "MouseLeave", client.souris.X, client.souris.Y)
	end
	if o and avant ~= o then
		changerAppui(o, "Hover")
		tirer(o, "MouseEnter", client.souris.X, client.souris.Y)
	end
end
local function appareil(sim: any, nom: string): any
	return sim.clientDe[nom] or erreur(`« {nom} » n'a pas d'appareil simulé (absent, parti ou fantome)`)
end
local function materiel(client: any, genre: string)
	if not table.find({ "KeyboardAndMouse", "Touch", "Gamepad" }, genre) then
		erreur(`matériel inconnu : {genre} (KeyboardAndMouse, Touch ou Gamepad)`)
	end
	local uis, avant = service(client, "UserInputService"), client.materiel
	client.materiel = genre
	survoler(client, nil)
	local valeurs = {
		TouchEnabled = genre == "Touch",
		KeyboardEnabled = genre == "KeyboardAndMouse",
		MouseEnabled = genre == "KeyboardAndMouse",
		GamepadEnabled = genre == "Gamepad",
		PreferredInput = E.PreferredInput[genre],
	}
	for nom, valeur in valeurs do
		uis.props[nom] = valeur
	end
	for nom in if avant and avant ~= genre then valeurs else {} do
		signaler(uis, nom)
	end
	if genre == "Gamepad" and avant ~= genre then
		tirer(uis, "GamepadConnected", E.UserInputType.Gamepad1)
	elseif avant == "Gamepad" and avant ~= genre then
		tirer(uis, "GamepadDisconnected", E.UserInputType.Gamepad1)
	end
end
local entrer
do
	local FAMILLES = { Touch = "Touch", Keyboard = "KeyboardAndMouse", MouseButton1 = "KeyboardAndMouse", MouseButton2 = "KeyboardAndMouse" }
	FAMILLES.MouseButton3, FAMILLES.MouseMovement, FAMILLES.MouseWheel = "KeyboardAndMouse", "KeyboardAndMouse", "KeyboardAndMouse"
	FAMILLES.Gamepad1 = "Gamepad"
	local EVENEMENT_ENTREE = { Begin = "InputBegan", Change = "InputChanged", End = "InputEnded" }
	local EVENEMENT_DOIGT = { Begin = "TouchStarted", Change = "TouchMoved", End = "TouchEnded" }
	local function concerne(action: any, genre: any, touche: any): boolean
		return table.find(action.touches, genre) ~= nil or table.find(action.touches, touche) ~= nil
	end
	local function envoyerEntree(client: any, entree: any, etatVoulu: any, pris: boolean)
		local genre, touche = entree.props.UserInputType, entree.props.KeyCode
		local uis = service(client, "UserInputService")
		entree.props.UserInputState = etatVoulu
		if client.derniereEntree ~= genre then
			client.derniereEntree = genre
			tirer(uis, "LastInputTypeChanged", genre)
		end
		-- Les actions liées passent d'abord ; celle qui garde l'appui le marque « pris » pour les autres scripts.
		for _, action in if pris then {} else table.clone(client.actions) do
			if concerne(action, genre, touche) and table.find(client.actions, action) then
				local reponse = action.f(action.nom, etatVoulu, entree.p)
				if reponse == nil or reponse == E.ContextActionResult.Sink then
					pris, entree.action = true, action
					break
				end
			end
		end
		tirer(uis, EVENEMENT_ENTREE[etatVoulu.Name], entree.p, pris)
		if genre.Name == "Touch" then
			tirer(uis, EVENEMENT_DOIGT[etatVoulu.Name], entree.p, pris)
		end
	end
	-- e : UserInputType, KeyCode, Position, Delta, doigt (1, 2…), etat (« Begin », « Change », « End » ; absent : appui bref), prisParInterface
	function entrer(client: any, e: any): any
		for cle in e do
			if not table.find({ "UserInputType", "KeyCode", "Position", "Delta", "doigt", "etat", "prisParInterface" }, cle) then
				erreur(`sim.entree ne connaît pas « {cle} »`)
			end
		end
		local touche = verifierEnum(e.KeyCode or "Unknown", { nom = "KeyCode", enum = E.KeyCode })
		local manette = touche.Name:match("^Button[ABXYLRS]") or touche.Name:match("^DPad") or touche.Name:match("^Thumbstick")
		local genre = verifierEnum(e.UserInputType or (if manette then "Gamepad1" else "Keyboard"), { nom = "UserInputType", enum = E.UserInputType })
		local famille = FAMILLES[genre.Name] or erreur(`sim.entree ne joue pas {genre.Name}`)
		if famille ~= client.materiel then
			erreur(`{client.nom} joue avec {client.materiel} : appelle d'abord sim.materiel("{client.nom}", "{famille}")`)
		end
		local cle = `{genre.Name}{touche.Name}{e.doigt or 1}`
		local mouvement = genre.Name == "MouseMovement" or genre.Name == "MouseWheel" or touche.Name:match("^Thumbstick") ~= nil
		local entree = client.entrees[cle]
		local voulu = verifierEnum(e.etat or (if mouvement then "Change" else "Begin"), { nom = "etat", enum = E.UserInputState }).Name
		if voulu == "Begin" and entree then
			erreur(`{client.nom} appuie déjà sur {touche.Name} ({genre.Name})`)
		elseif voulu ~= "Begin" and not entree and not mouvement then
			erreur(`{client.nom} n'appuie pas sur {touche.Name} ({genre.Name})`)
		end
		if not entree then
			entree = nouveau(client, classe("InputObject"))
			entree.props.UserInputType, entree.props.KeyCode, entree.props.Position, entree.props.Delta = genre, touche, ZERO, ZERO
			client.entrees[cle] = entree
		end
		if e.Position then
			local place = V3(e.Position.X, e.Position.Y, if typeof(e.Position) == "Vector3" then e.Position.Z else 0)
			entree.props.Delta = e.Delta or place - entree.props.Position
			entree.props.Position = place
			if genre.Name:match("^Mouse") then
				client.souris = V2(place.X, place.Y)
			end
		end
		lancer(client.sim, function()
			if genre.Name == "MouseMovement" then
				survoler(client, nil)
			end
			envoyerEntree(client, entree, E.UserInputState[voulu], e.prisParInterface == true)
			if voulu == "End" or not e.etat then
				client.entrees[cle] = if mouvement then entree else nil
			end
			if not e.etat and not mouvement then
				envoyerEntree(client, entree, E.UserInputState.End, e.prisParInterface == true)
			end
		end)
		return entree.p
	end
end
do
	local function tenues(p: any, filtre: (any) -> boolean): { any }
		local t = {}
		for _, entree in p[1].monde.entrees do
			if filtre(entree.props) then
				table.insert(t, entree.p)
			end
		end
		return t
	end
	METHODES.UserInputService = {
		GetLastInputType = function(p)
			return p[1].monde.derniereEntree or E.UserInputType.None
		end,
		IsKeyDown = function(p, touche)
			touche = verifierEnum(touche, { nom = "IsKeyDown", enum = E.KeyCode })
			return #tenues(p, function(e)
				return e.KeyCode == touche and e.UserInputType.Name == "Keyboard"
			end) > 0
		end,
		IsGamepadButtonDown = function(p, _, touche)
			touche = verifierEnum(touche, { nom = "IsGamepadButtonDown", enum = E.KeyCode })
			return #tenues(p, function(e)
				return e.KeyCode == touche and e.UserInputType.Name == "Gamepad1"
			end) > 0
		end,
		IsMouseButtonPressed = function(p, bouton)
			bouton = verifierEnum(bouton, { nom = "IsMouseButtonPressed", enum = E.UserInputType })
			return #tenues(p, function(e)
				return e.UserInputType == bouton
			end) > 0
		end,
		GetKeysPressed = function(p)
			return tenues(p, function(e)
				return e.UserInputType.Name == "Keyboard"
			end)
		end,
		GetMouseButtonsPressed = function(p)
			return tenues(p, function(e)
				return e.UserInputType.Name:match("^MouseButton") ~= nil
			end)
		end,
		GetGamepadState = function(p, _)
			return tenues(p, function(e)
				return e.UserInputType.Name == "Gamepad1"
			end)
		end,
		GetMouseLocation = function(p) -- compte la barre du haut, contrairement à InputObject.Position
			return (p[1].monde.souris or rbx.Vector2.zero) + V2(0, BARRE)
		end,
		GetMouseDelta = function(_)
			return rbx.Vector2.zero -- ne vaut autre chose que souris verrouillée
		end,
		GetConnectedGamepads = function(p)
			return if p[1].monde.materiel == "Gamepad" then { E.UserInputType.Gamepad1 } else {}
		end,
		GetNavigationGamepads = function(p)
			return p:GetConnectedGamepads()
		end,
		GetGamepadConnected = function(p, _)
			return p[1].monde.materiel == "Gamepad"
		end,
		GetStringForKeyCode = function(_, touche)
			local nom = verifierEnum(touche, { nom = "GetStringForKeyCode", enum = E.KeyCode }).Name
			return if #nom == 1 then nom else ""
		end,
		GetImageForKeyCode = function()
			return "" -- le simulateur n'a pas les images de Roblox
		end,
		GetFocusedTextBox = function(p)
			return p[1].monde.texteOuvert
		end,
	}
end
DEFAUTS.UserInputService = { MouseIconEnabled = true, MouseDeltaSensitivity = 1 }
METHODES.TextBox = {
	CaptureFocus = function(p)
		p[1].monde.texteOuvert = p
		tirer(p[1], "Focused")
		tirer(service(p[1].monde, "UserInputService"), "TextBoxFocused", p)
	end,
	ReleaseFocus = function(p, valide)
		if p[1].monde.texteOuvert == p then
			p[1].monde.texteOuvert = nil
			tirer(p[1], "FocusLost", valide == true, nil)
			tirer(service(p[1].monde, "UserInputService"), "TextBoxFocusReleased", p)
		end
	end,
	IsFocused = function(p)
		return p[1].monde.texteOuvert == p
	end,
}
do
	local function delier(client: any, nom: string)
		for i, action in client.actions do
			if action.nom == nom then
				table.remove(client.actions, i)
				for _, entree in client.entrees do
					if entree.action == action then -- la touche était encore tenue : Roblox prévient par « Cancel »
						entree.action = nil
						local vide = nouveau(client, classe("InputObject"))
						vide.props.UserInputType, vide.props.KeyCode, vide.props.UserInputState = E.UserInputType.None, E.KeyCode.Unknown, E.UserInputState.Cancel
						lancer(client.sim, action.f, nom, E.UserInputState.Cancel, vide.p)
					end
				end
				if action.bouton then
					detruire(action.bouton)
				end
				return
			end
		end
	end
	local function lierAction(p: any, nom: string, f: any, boutonTactile: any, priorite: number, touches: { any })
		local client = p[1].monde
		if type(f) ~= "function" then
			erreur(`BindAction « {nom} » attend une fonction`)
		end
		for i, t in touches do
			touches[i] = if typeDe(t) == "EnumItem" then interner(t) else erreur(`BindAction « {nom} » attend des Enum.KeyCode ou Enum.UserInputType`)
		end
		delier(client, nom)
		client.sim.numero += 1
		local action = { nom = nom, f = f, priorite = priorite, touches = touches, n = client.sim.numero } :: any
		table.insert(client.actions, action)
		table.sort(client.actions, function(a, b) -- la plus prioritaire, puis la dernière liée
			return if a.priorite == b.priorite then a.n > b.n else a.priorite > b.priorite
		end)
		if boutonTactile and client.materiel == "Touch" then
			local gui = enfantDeClasse(client.joueur[1], "PlayerGui")
			local ecran = enfant(gui, "ContextActionGui") or ajouter(gui, "ScreenGui", "ContextActionGui", { ResetOnSpawn = false })
			local cadre = enfant(ecran, "ContextButtonFrame") or ajouter(ecran, "Frame", "ContextButtonFrame", { Size = rbx.UDim2.fromScale(1, 1) })
			action.bouton = ajouter(cadre, "ImageButton", "ContextActionButton", { Size = rbx.UDim2.fromOffset(45, 45) })
			for _, evenement in { "InputBegan", "InputEnded" } do
				signal(action.bouton, "signaux", evenement):Connect(function(entree)
					f(nom, entree.UserInputState, entree)
				end)
			end
		end
	end
	local function trouverAction(p: any, nom: string): any
		for _, action in p[1].monde.actions do
			if action.nom == nom then
				return action
			end
		end
		return nil
	end
	METHODES.ContextActionService = {
		BindAction = function(p, nom, f, bouton, ...)
			lierAction(p, nom, f, bouton, 2000, { ... })
		end,
		BindActionAtPriority = function(p, nom, f, bouton, priorite, ...)
			lierAction(p, nom, f, bouton, priorite, { ... })
		end,
		UnbindAction = function(p, nom)
			delier(p[1].monde, nom)
		end,
		UnbindAllActions = function(p)
			for _, action in table.clone(p[1].monde.actions) do
				delier(p[1].monde, action.nom)
			end
		end,
		GetBoundActionInfo = function(p, nom)
			local action = trouverAction(p, nom)
			return if action then { inputTypes = action.touches, priorityLevel = action.priorite, createTouchButton = action.bouton ~= nil } else {}
		end,
		GetButton = function(p, nom)
			local action = trouverAction(p, nom)
			return action and action.bouton and action.bouton.p
		end,
		SetTitle = function() end,
		SetImage = function() end,
		SetDescription = function() end,
		SetPosition = function(p, nom, place)
			local action = trouverAction(p, nom)
			if action and action.bouton then
				action.bouton.p.Position = place
			end
		end,
	}
end
-- Appuie sur un bouton de l'écran, seulement s'il se voit et répond. etat : « Begin » ou « End » ; absent : appui bref.
local function toucher(client: any, bouton: any, voulu: string?)
	local o = interne(bouton)
	if not o or not o.classe.est.GuiObject or o.monde ~= client then
		erreur(`sim.toucher : {if bouton == nil then "ce bouton n'existe pas, ou ne se voit pas" else "il faut un objet de l'écran de " .. client.nom}`)
	end
	local raison, q = cachePar(o), o
	while q and not raison do
		if q.classe.est.GuiObject and not lire(q, "Interactable") then
			raison = `{q.props.Name}.Interactable est faux`
		end
		q = q.parent
	end
	if raison then
		erreur(`{client.nom} ne peut pas toucher « {chemin(o)} » : {raison}`)
	end
	local milieu = lire(o, "AbsolutePosition") + lire(o, "AbsoluteSize") * 0.5
	local e = { UserInputType = "MouseButton1", Position = milieu, prisParInterface = true } :: any
	if client.materiel == "Touch" then
		e.UserInputType = "Touch"
	elseif client.materiel == "Gamepad" then
		e = { KeyCode = "ButtonA", prisParInterface = true }
		service(client, "GuiService").p.SelectedObject = bouton -- la manette choisit d'abord, puis appuie
	end
	local souris = client.materiel ~= "Gamepad"
	if voulu ~= "End" then
		if client.materiel == "KeyboardAndMouse" then
			client.souris = milieu
			survoler(client, o)
		end
		e.etat = "Begin"
		local entree = entrer(client, e)
		changerAppui(o, "Press")
		tirer(o, "InputBegan", entree)
		if souris then
			tirer(o, "MouseButton1Down", milieu.X, milieu.Y)
		end
	end
	if voulu ~= "Begin" and not o.detruit then
		e.etat = "End"
		local entree = entrer(client, e)
		changerAppui(o, if client.survole == o then "Hover" else "Idle")
		tirer(o, "InputEnded", entree)
		if o.classe.est.GuiButton then
			if souris then
				tirer(o, "MouseButton1Up", milieu.X, milieu.Y)
				tirer(o, "MouseButton1Click")
			end
			tirer(o, "Activated", entree, 0)
		elseif o.classe.est.TextBox then
			o.p:CaptureFocus()
		end
	end
end
SPECIALES.GuiService = {
	SelectedObject = {
		type = "Ref",
		ecrire = function(o, v)
			local avant = o.props.SelectedObject
			v = VERIFIER.Ref(v, { nom = "SelectedObject", type = "Ref" }, o)
			if avant ~= v then
				poser(o, "SelectedObject", v)
				if avant then
					tirer(avant[1], "SelectionLost")
				end
				if v then
					tirer(v[1], "SelectionGained")
				end
			end
		end,
	},
	TopbarInset = {
		lire = function(o) -- la place libre à droite des boutons de Roblox ; leur largeur est approximative
			return rbx.Rect.new(210, 0, (o.monde.ecran or V2(210, 0)).X, BARRE)
		end,
	},
}
DEFAUTS.GuiService = { AutoSelectGuiEnabled = true, GuiNavigationEnabled = true, CoreGuiNavigationEnabled = true, TouchControlsEnabled = true, PreferredTransparency = 1 }
METHODES.GuiService = {
	GetGuiInset = function()
		return V2(0, BARRE), rbx.Vector2.zero
	end,
	IsTenFootInterface = function(p)
		return p[1].monde.materiel == "Gamepad"
	end,
	Select = function(p, parent)
		local choisi = nil
		for _, o in descendants(interne(parent) or erreur("Select attend un objet"), {}) do
			if o.classe.est.GuiObject and lire(o, "Selectable") and not cachePar(o) and (not choisi or lire(o, "SelectionOrder") < lire(choisi, "SelectionOrder")) then
				choisi = o
			end
		end
		p.SelectedObject = choisi and choisi.p
	end,
}
METHODES.ProximityPrompt = {
	InputHoldBegin = function(p) -- pour une invite dessinée soi-même (Style = Custom)
		p[1].monde.sim.appuyer(p[1].monde.nom, p)
	end,
	InputHoldEnd = function() end,
}

-- 9. Joueurs, amis, voix -------------------------------------------------------------------------------------------

local function joueurParId(monde: any, id: number): any
	for _, o in service(monde, "Players").enfants do
		if o.classe.nom == "Player" and o.props.UserId == id then
			return o
		end
	end
	return nil
end
SPECIALES.Players = {
	NumPlayers = {
		lire = function(o)
			return #o.p:GetPlayers()
		end,
	},
}
METHODES.Players = {
	GetPlayers = function(p)
		local t = {}
		for _, o in p[1].enfants do
			if o.classe.nom == "Player" then
				table.insert(t, o.p)
			end
		end
		return t
	end,
	GetPlayerFromCharacter = function(p, perso)
		for _, o in p[1].enfants do
			if o.classe.nom == "Player" and perso ~= nil and o.props.Character == perso then
				return o.p
			end
		end
		return nil
	end,
	GetPlayerByUserId = function(p, id)
		local o = joueurParId(p[1].monde, id)
		return o and o.p
	end,
	GetNameFromUserIdAsync = function(p, id)
		local o = joueurParId(p[1].monde, id) or erreur(`le simulateur ne connaît que les joueurs présents ({id})`)
		return o.props.Name
	end,
	CreateHumanoidModelFromUserIdAsync = function(p, id) -- présent ou non : le même corps pour tous
		local monde = p[1].monde
		patienter(monde, 0.5)
		if monde.sim.corpsEnPanne or type(id) ~= "number" then
			erreur("CreateHumanoidModelFromUserIdAsync a échoué")
		end
		return construireCorps(monde).p
	end,
	GetUserIdFromNameAsync = function(p, nom)
		local o = enfant(p[1], nom) or erreur(`le simulateur ne connaît que les joueurs présents ({nom})`)
		return o.props.UserId
	end,
	GetUserThumbnailAsync = function(_, id, genre, taille)
		local cote = verifierEnum(taille, { nom = "GetUserThumbnailAsync", enum = E.ThumbnailSize }).Name:match("%d+")
		return `rbxthumb://type={verifierEnum(genre, { nom = "GetUserThumbnailAsync", enum = E.ThumbnailType }).Name}&id={id}&w={cote}&h={cote}`, true
	end,
}
do
	local function sontAmis(sim: any, a: number, b: number): boolean
		if sim.amisEnPanne then
			erreur("panne simulée : liste d'amis")
		end
		local deA, deB = sim.amisDe[a], sim.amisDe[b]
		return (deA ~= nil and table.find(deA, b) ~= nil) or (deB ~= nil and table.find(deB, a) ~= nil)
	end
	local function estAmi(p: any, id: number): boolean
		local sim = p[1].monde.sim
		verifierNombre(id, { nom = "IsFriendsWithAsync", type = "nombre" })
		return attendreIci(sim, function()
			if sim.amisLatence > 0 then
				patienter(p[1].monde, sim.amisLatence)
			end
			return sontAmis(sim, p.UserId, id)
		end)
	end
	METHODES.Player = {
		IsFriendsWithAsync = estAmi,
		IsFriendsWith = estAmi,
		GetFriendsInServerAsync = function(p)
			local t = {}
			for _, autre in service(p[1].monde, "Players").p:GetPlayers() do
				if autre ~= p and sontAmis(p[1].monde.sim, p.UserId, autre.UserId) then
					table.insert(t, autre)
				end
			end
			return t
		end,
		HasAppearanceLoaded = function(p)
			return p.Character ~= nil
		end,
		LoadCharacterAsync = function(p)
			p[1].monde.sim.reapparaitre(p.Name)
		end,
		LoadCharacter = function(p)
			p[1].monde.sim.reapparaitre(p.Name)
		end,
		Kick = function(p, message)
			local monde, nom = p[1].monde, p.Name
			table.insert(monde.sim.messages, { joueur = nom, texte = message or "" })
			plusTard(monde.sim.serveur, 0, coroutine.create(function()
				if enfant(service(monde.sim.serveur, "Players"), nom) then
					monde.sim.partir(nom)
				end
			end))
		end,
		DistanceFromCharacter = function(p, point)
			local tete = p.Character and p.Character:FindFirstChild("Head")
			return if tete then (tete.Position - point).Magnitude else 0
		end,
		IsInGroupAsync = function()
			return false
		end,
		GetRankInGroupAsync = function()
			return 0
		end,
		GetNetworkPing = function()
			return 0.05
		end,
	}
end
DEFAUTS.Player = {
	CameraMaxZoomDistance = 128,
	CameraMinZoomDistance = 0.5,
	HealthDisplayDistance = 100,
	NameDisplayDistance = 100,
	AutoJumpEnabled = true,
	LocaleId = "fr-fr",
	AccountAge = 400,
	Neutral = true,
}

-- 9a. Voix. RmsLevel se calcule en remontant les fils : micro, émetteur, distance, écouteur, mesure.
local AUDIO = "AudioDeviceInput AudioDeviceOutput AudioEmitter AudioListener AudioAnalyzer AudioFader AudioPlayer AudioCompressor "
	.. "AudioEqualizer AudioFilter AudioReverb AudioEcho AudioChorus AudioFlanger AudioDistortion AudioPitchShifter AudioLimiter AudioGate"
for nom in ensemble(AUDIO) do
	METHODES[nom] = {
		GetConnectedWires = function(p, prise)
			local t = {}
			for fil in p[1].monde.fils do
				if (prise == "Output" and fil.props.SourceInstance == p) or (prise == "Input" and fil.props.TargetInstance == p) then
					table.insert(t, fil.p)
				end
			end
			return t
		end,
	}
end
SPECIALES.Wire = {
	Connected = {
		lire = function(o)
			return o.jeu == true and o.props.SourceInstance ~= nil and o.props.TargetInstance ~= nil
		end,
	},
}
do
	local function placeAudio(o: any): any
		local porteur = o.parent
		if not porteur then
			return nil
		elseif porteur.classe.nom == "Attachment" then
			return cadreMonde(porteur).Position
		elseif porteur.classe.nom == "Camera" then
			return lire(porteur, "CFrame").Position
		end
		return if porteur.classe.est.PVInstance then pivot(porteur).Position else nil
	end
	local function attenuation(emetteur: any, distance: number): number
		local courbe = emetteur.courbe
		if not courbe then
			local mode = lire(service(emetteur.monde, "VoiceChatService"), "DefaultDistanceAttenuation").Name
			return if mode == "Legacy" then math.clamp((80 - distance) / 73, 0, 1) ^ 2 else 1 / math.max(distance, 1)
		end
		local avant = nil
		for _, point in courbe do -- segments droits entre les points, bouts prolongés
			if distance <= point[1] then
				return if avant then avant[2] + (point[2] - avant[2]) * (distance - avant[1]) / (point[1] - avant[1]) else point[2]
			end
			avant = point
		end
		return avant[2]
	end
	local function autorise(micro: any, id: number): boolean
		local cite = table.find(micro.acces or {}, id) ~= nil
		return if lire(micro, "AccessType").Name == "Allow" then cite else not cite
	end
	local niveau
	local function entrant(o: any, vus: { [any]: boolean }): number
		local total = 0
		for fil in o.monde.fils do
			if fil.props.TargetInstance == o.p and fil.props.SourceInstance then
				total += niveau(fil.props.SourceInstance[1], vus)
			end
		end
		return total
	end
	function niveau(o: any, vus: { [any]: boolean }): number
		local nom, monde = o.classe.nom, o.monde
		if vus[o] then
			return 0
		end
		vus[o] = true
		local total = 0
		if nom == "AudioDeviceInput" then
			local parleur, moi = interne(o.props.Player), monde.joueur and monde.joueur[1]
			local volume = parleur and monde.sim.voix[parleur.props.Name] or 0
			local recu = parleur and autorise(o, parleur.props.UserId) and (not moi or autorise(o, moi.props.UserId)) -- lui aussi doit y avoir droit
			total = if lire(o, "Muted") or not recu then 0 else volume * lire(o, "Volume")
		elseif nom == "AudioPlayer" then
			total = if lire(o, "IsPlaying") then lire(o, "Volume") else 0
		elseif nom == "AudioListener" then
			local ici = placeAudio(o)
			for emetteur in monde.emetteurs do
				local la = emetteur.jeu and placeAudio(emetteur)
				if ici and la and lire(emetteur, "AudioInteractionGroup") == lire(o, "AudioInteractionGroup") then
					total += entrant(emetteur, vus) * attenuation(emetteur, (la - ici).Magnitude)
				end
			end
		else
			total = entrant(o, vus) * (if nom == "AudioFader" and not lire(o, "Bypass") then lire(o, "Volume") else 1)
		end
		vus[o] = nil
		return total
	end
	local function mesurer(o: any): number
		return if o.monde.estServeur then 0 else entrant(o, {}) -- « sur le serveur, AudioAnalyzer renvoie zéro »
	end
	SPECIALES.AudioAnalyzer = { RmsLevel = { lire = mesurer }, PeakLevel = { lire = mesurer } }
	METHODES.AudioAnalyzer.GetSpectrum = function()
		return {}
	end
	local function poserCourbe(o: any, points: { any }?)
		o.courbe = points
		for _, client in if o.vu then clients(o, o.vu) else {} do
			local d = double(o, client)
			if d then
				poserCourbe(d, points)
			end
		end
	end
	METHODES.AudioEmitter.SetDistanceAttenuation = function(p, courbe)
		local points = {}
		for distance, volume in courbe do
			if type(distance) ~= "number" or type(volume) ~= "number" or not (distance >= 0) or not (volume >= 0 and volume <= 1) then
				erreur("SetDistanceAttenuation attend des distances positives et des volumes de 0 à 1")
			end
			table.insert(points, { distance, volume })
		end
		table.sort(points, function(a, b)
			return a[1] < b[1]
		end)
		poserCourbe(p[1], if #points > 0 then points else nil)
	end
	METHODES.AudioEmitter.GetDistanceAttenuation = function(p)
		local t = {}
		for _, point in p[1].courbe or {} do
			t[point[1]] = point[2]
		end
		return t
	end
	METHODES.AudioEmitter.GetAudibilityFor = function(p, ecouteur)
		local ici, la = placeAudio(p[1]), placeAudio(interne(ecouteur))
		return if ici and la then attenuation(p[1], (ici - la).Magnitude) else 0
	end
	METHODES.AudioDeviceInput.SetUserIdAccessList = function(p, ids)
		p[1].acces = table.clone(ids)
		for _, client in if p[1].vu then clients(p[1], p[1].vu) else {} do
			local d = double(p[1], client)
			if d then
				d.p:SetUserIdAccessList(ids)
			end
		end
	end
	METHODES.AudioDeviceInput.GetUserIdAccessList = function(p)
		return table.clone(p[1].acces or {})
	end
end
METHODES.VoiceChatService = {
	IsVoiceEnabledForUserIdAsync = function(p, id)
		local joueur = joueurParId(p[1].monde, id)
		return joueur ~= nil and enfantDeClasse(joueur, "AudioDeviceInput") ~= nil
	end,
}
local function voixDuPersonnage(serveur: any, joueur: any, perso: any) -- ce que Roblox crée avec UseAudioApi et EnableDefaultVoice
	local micro = enfantDeClasse(joueur, "AudioDeviceInput")
	if micro and lire(service(serveur, "VoiceChatService"), "EnableDefaultVoice") then
		local emetteur = ajouter(perso, "AudioEmitter", "AudioEmitter")
		ajouter(emetteur, "Wire", "Wire", { SourceInstance = micro.p, TargetInstance = emetteur.p })
	end
end

-- 10. Messages entre serveur et joueurs, données gardées, achats ----------------------------------------------------

local function unJoueur(p: any, nom: string): any
	local o = interne(p)
	return if o and o.classe.nom == "Player" then o else erreur(`{nom} attend un joueur`)
end
do
	-- Roblox recopie les tables, et un objet arrive comme son double chez l'autre (nil s'il n'y existe pas).
	local function traduire(v: any, vers: any): any
		if type(v) == "function" or type(v) == "thread" then
			return nil
		elseif type(v) ~= "table" or typeDe(v) == "EnumItem" then
			return v
		end
		local o = interne(v)
		if o then
			local d = if o.monde == vers then o else double(o, vers)
			return d and not d.detruit and d.p or nil
		elseif getmetatable(v) then
			erreur(`un {typeDe(v)} ne passe pas dans un message`)
		end
		local t, liste = {}, #v
		for cle, x in v do
			if (liste > 0 and type(cle) ~= "number") or (liste == 0 and type(cle) ~= "string") then
				erreur(`message : une table est soit une liste sans trou, soit un dictionnaire à clés texte (clé fautive : {tostring(cle)})`)
			end
			t[cle] = traduire(x, vers)
		end
		return t
	end
	local function traduireTout(vers: any, ...: any): ...any
		local args = table.pack(...)
		for i = 1, args.n do
			args[i] = traduire(args[i], vers)
		end
		return table.unpack(args, 1, args.n)
	end
	local function livrer(o: any, evenement: string, ...: any)
		local s = signal(o, "signaux", evenement)
		if #s.liens > 0 then
			return declencher(s, ...)
		elseif o.classe.nom == "RemoteEvent" then -- gardé jusqu'au premier Connect
			s.file = s.file or {}
			table.insert(s.file, table.pack(...))
		end
	end
	local function envoyerA(o: any, client: any, ...: any)
		local d = double(o, client) or erreur(`{chemin(o)} n'existe pas chez {client.nom}`)
		livrer(d, "OnClientEvent", traduireTout(client, ...))
	end
	local EVENEMENT_DISTANT = {
		FireClient = function(p, joueurP, ...)
			local nom, sim = unJoueur(joueurP, "FireClient").props.Name, p[1].monde.sim
			table.insert(sim.messages, { joueur = nom, texte = (...) })
			if sim.clientDe[nom] then
				envoyerA(p[1], sim.clientDe[nom], ...)
			end
		end,
		FireAllClients = function(p, ...)
			for _, client in table.clone(p[1].monde.sim.clients) do
				envoyerA(p[1], client, ...)
			end
		end,
		FireServer = function(p, ...)
			local client = p[1].monde
			local serveur = client.sim.serveur
			local d = double(p[1], serveur) or erreur(`{chemin(p[1])} n'existe pas sur le serveur`)
			livrer(d, "OnServerEvent", double(client.joueur[1], serveur).p, traduireTout(serveur, ...))
		end,
	}
	METHODES.RemoteEvent, METHODES.UnreliableRemoteEvent = EVENEMENT_DISTANT, EVENEMENT_DISTANT
	-- L'autre côté répond dans son propre fil : son erreur arrête l'essai, même si celui qui demande a mis un pcall.
	local function appeler(monde: any, o: any, rappel: string, vers: any, ...: any): ...any
		local f = o and o.rappels and o.rappels[rappel] or erreur(`personne n'a posé {rappel}`)
		local rendu, fil = nil, coroutine.running()
		local attend = false
		lancer(monde.sim, function(...)
			rendu = table.pack(f(...))
			if attend and not monde.parti then
				reprendre(monde.sim, fil)
			end
		end, ...)
		if not rendu then
			attend = true
			coroutine.yield()
		end
		return traduireTout(monde, table.unpack(rendu, 1, rendu.n))
	end
	METHODES.RemoteFunction = {
		InvokeServer = function(p, ...)
			local client = p[1].monde
			local serveur = client.sim.serveur
			return attendreIci(client.sim, appeler, client, double(p[1], serveur), "OnServerInvoke", serveur, double(client.joueur[1], serveur).p, traduireTout(serveur, ...))
		end,
		InvokeClient = function(p, joueurP, ...)
			local serveur = p[1].monde
			local client = appareil(serveur.sim, unJoueur(joueurP, "InvokeClient").props.Name)
			return attendreIci(serveur.sim, appeler, serveur, double(p[1], client), "OnClientInvoke", client, traduireTout(client, ...))
		end,
	}
	METHODES.BindableEvent = {
		Fire = function(p, ...)
			tirer(p[1], "Event", ...)
		end,
	}
	METHODES.BindableFunction = {
		Invoke = function(p, ...)
			return attendreIci(p[1].monde.sim, appeler, p[1].monde, p[1], "OnInvoke", p[1].monde, ...)
		end,
	}
end

-- 10a. DataStore. sim.magasin est une simple table de valeurs, que l'essai lit et modifie ; versions, dates et
-- métadonnées sont rangées à part, avec le magasin lui-même : un autre simulateur qui le partage les retrouve.
do
	local FICHES = setmetatable({}, { __mode = "k" }) :: any
	local function verifierGardable(v: any, ou: string)
		if type(v) == "table" and not getmetatable(v) then
			local liste = #v
			for cle, x in v do
				if (liste > 0 and type(cle) ~= "number") or (liste == 0 and type(cle) ~= "string") then
					erreur(`DataStore : {ou} mélange liste et dictionnaire, ou a un trou (clé {tostring(cle)})`)
				end
				verifierGardable(x, `{ou}.{tostring(cle)}`)
			end
		elseif type(v) == "number" and (v ~= v or math.abs(v) == math.huge) then
			erreur(`DataStore : {ou} vaut {v}, ce n'est pas un nombre qui se garde`)
		elseif type(v) == "string" and not utf8.len(v) then
			erreur(`DataStore : {ou} n'est pas un texte UTF-8`)
		elseif type(v) ~= "table" and type(v) ~= "number" and type(v) ~= "string" and type(v) ~= "boolean" or getmetatable(v) and type(v) ~= "string" then
			erreur(`DataStore : {ou} est un {typeDe(v)}, ça ne se garde pas`)
		end
	end
	local function fiche(magasin: any, cle: string, sim: any): any
		FICHES[magasin] = FICHES[magasin] or {}
		local f = FICHES[magasin][cle]
		if not f then
			local t = math.floor(sim.heure * 1000)
			f = { version = 0, cree = t, modifie = t, ids = {}, meta = {} }
			FICHES[magasin][cle] = f
		end
		return f
	end
	local function infoDe(monde: any, f: any): any
		local o = nouveau(monde, classe("DataStoreKeyInfo"))
		o.props.CreatedTime, o.props.UpdatedTime, o.props.Version = f.cree, f.modifie, tostring(f.version)
		o.fiche = { ids = copie(f.ids), meta = copie(f.meta) }
		return o.p
	end
	METHODES.DataStoreKeyInfo = {
		GetMetadata = function(p)
			return copie(p[1].fiche.meta)
		end,
		GetUserIds = function(p)
			return copie(p[1].fiche.ids)
		end,
	}
	METHODES.DataStoreSetOptions = {
		SetMetadata = function(p, meta)
			verifierGardable(meta, "métadonnées")
			p[1].meta = copie(meta)
		end,
		GetMetadata = function(p)
			return copie(p[1].meta or {})
		end,
	}
	-- f reçoit la table du magasin et rend ce que rend l'appel. ecrit : une panne « apres » n'arrive qu'une fois l'écriture faite.
	local function accesMagasin(p: any, cle: any, ecrit: boolean, f: (any) -> ...any): ...any
		local sim = p[1].monde.sim
		if type(cle) ~= "string" or #cle == 0 or #cle > 50 then
			erreur(`DataStore : « {tostring(cle)} » n'est pas une clé de 1 à 50 caractères`)
		end
		return attendreIci(sim, function()
			if sim.magasinLatence > 0 then
				patienter(p[1].monde, sim.magasinLatence)
			end
			if sim.magasinEnPanne and not (ecrit and sim.magasinEnPanne == "apres") then
				erreur("panne simulée")
			end
			sim.magasin[p[1].magasin] = sim.magasin[p[1].magasin] or {}
			local rendu = table.pack(f(sim.magasin[p[1].magasin]))
			if sim.magasinEnPanne then
				erreur("panne simulée, mais l'écriture est faite")
			end
			return table.unpack(rendu, 1, rendu.n)
		end)
	end
	local function noter(monde: any, magasin: any, cle: string, valeur: any, ids: any, meta: any): any
		verifierGardable(valeur, cle)
		verifierGardable(ids or {}, "UserIds")
		if #(ids or {}) > 4 then
			erreur(`DataStore : {#ids} comptes déclarés avec « {cle} », Roblox en accepte 4 et refuse toute la sauvegarde (erreur 512)`)
		end
		verifierGardable(meta or {}, "métadonnées")
		local neuve = magasin[cle] == nil
		magasin[cle] = copie(valeur)
		local f = fiche(magasin, cle, monde.sim)
		f.modifie = math.floor(monde.sim.heure * 1000)
		f.cree = if neuve then f.modifie else f.cree
		f.version += 1
		f.ids, f.meta = copie(ids or {}), copie(meta or {})
		return f
	end
	METHODES.GlobalDataStore = {
		GetAsync = function(p, cle)
			return accesMagasin(p, cle, false, function(t)
				if t[cle] == nil then
					return nil, nil
				end
				return copie(t[cle]), infoDe(p[1].monde, fiche(t, cle, p[1].monde.sim))
			end)
		end,
		SetAsync = function(p, cle, valeur, ids, options)
			return accesMagasin(p, cle, true, function(t)
				if valeur == nil then
					erreur(`DataStore : SetAsync("{cle}", nil) est refusé, utilise RemoveAsync`)
				end
				return tostring(noter(p[1].monde, t, cle, valeur, ids, options and options:GetMetadata()).version)
			end)
		end,
		UpdateAsync = function(p, cle, f)
			local monde = p[1].monde
			return accesMagasin(p, cle, true, function(t)
				while true do
					local avant = fiche(t, cle, monde.sim).version
					local fil = coroutine.create(f)
					local rendu = table.pack(coroutine.resume(fil, copie(t[cle]), if t[cle] == nil then nil else infoDe(monde, fiche(t, cle, monde.sim))))
					if not rendu[1] then
						error(rendu[2], 0)
					elseif coroutine.status(fil) ~= "dead" then
						erreur("UpdateAsync : la fonction ne doit pas attendre (task.wait, GetAsync…)")
					elseif rendu[2] == nil then
						return nil, nil -- rien n'est écrit
					end
					if monde.sim.magasinLatence > 0 then
						patienter(monde, monde.sim.magasinLatence)
					end
					if fiche(t, cle, monde.sim).version == avant then -- sinon un autre serveur a écrit entre-temps : on recommence
						local note = noter(monde, t, cle, rendu[2], rendu[3], rendu[4])
						return copie(t[cle]), infoDe(monde, note)
					end
				end
			end)
		end,
		IncrementAsync = function(p, cle, delta, ids)
			return accesMagasin(p, cle, true, function(t)
				noter(p[1].monde, t, cle, (t[cle] or 0) + (delta or 1), ids)
				return t[cle], infoDe(p[1].monde, fiche(t, cle, p[1].monde.sim))
			end)
		end,
		RemoveAsync = function(p, cle)
			return accesMagasin(p, cle, true, function(t)
				local ancien = t[cle]
				if ancien == nil then
					return nil, nil
				end
				local f = fiche(t, cle, p[1].monde.sim)
				f.version += 1
				t[cle] = nil
				return ancien, infoDe(p[1].monde, f)
			end)
		end,
	}
	METHODES.DataStoreService = {
		GetDataStore = function(p, nom, portee2)
			local o = nouveau(p[1].monde, classe("DataStore"), nom)
			o.magasin = if portee2 and portee2 ~= "" and portee2 ~= "global" then `{nom}/{portee2}` else nom
			p[1].monde.sim.magasin[o.magasin] = p[1].monde.sim.magasin[o.magasin] or {}
			return o.p
		end,
		GetRequestBudgetForRequestType = function()
			return 1000
		end,
	}
end

-- 10b. Achats. Roblox rappelle ProcessReceipt tant que la réponse n'est pas PurchaseGranted.
local RECUS = setmetatable({}, { __mode = "k" }) :: any
local function relancerAchats(sim: any, nom: string)
	local serveur = sim.serveur
	local joueur = serveur.parCle["joueur:" .. nom]
	for _, achat in table.clone(RECUS[sim.magasin] or {}) do
		if joueur and achat.PlayerId == joueur.UserId and not achat.enCours then
			local o = service(serveur, "MarketplaceService")
			local f = o.rappels and o.rappels.ProcessReceipt or erreur("aucun script n'a posé ProcessReceipt")
			achat.essais += 1
			achat.enCours = true
			lancer(sim, function()
				local reponse = f({
					PurchaseId = achat.PurchaseId,
					PlayerId = achat.PlayerId,
					ProductId = achat.ProductId,
					PlaceIdWherePurchased = serveur.jeu.PlaceId,
					CurrencySpent = 1,
					CurrencyType = E.CurrencyType.Robux,
				})
				achat.enCours = nil
				achat.reponse = verifierEnum(reponse, { nom = "réponse de ProcessReceipt", enum = E.ProductPurchaseDecision })
				if achat.reponse.Name == "PurchaseGranted" then
					table.remove(RECUS[sim.magasin], table.find(RECUS[sim.magasin], achat))
				end
			end)
		end
	end
end
local function demander(genre: string): any -- la fenêtre d'achat de Roblox s'ouvre : on note seulement la demande
	return function(p, joueurP, id)
		table.insert(p[1].monde.sim.demandes, { joueur = unJoueur(joueurP, "Prompt").props.Name, genre = genre, id = id })
	end
end
METHODES.MarketplaceService = {
	PromptProductPurchase = demander("produit"),
	PromptGamePassPurchase = demander("pass"),
	PromptPurchase = demander("objet"),
	PromptPremiumPurchase = demander("premium"),
	UserOwnsGamePassAsync = function(p, id, pass)
		if p[1].monde.sim.passEnPanne then
			erreur("UserOwnsGamePassAsync : Roblox ne répond pas")
		end
		return table.find(p[1].monde.sim.passDe[id] or {}, pass) ~= nil
	end,
	GetProductInfoAsync = function(p, id)
		local sim = p[1].monde.sim
		if sim.prixEnPanne then
			erreur("GetProductInfoAsync : Roblox ne répond pas")
		end
		local vendu = not table.find(sim.horsVente, id)
		return { ProductId = id, Name = `Produit {id}`, Description = "", PriceInRobux = if vendu then 1 else nil, IsForSale = vendu }
	end,
}
METHODES.SocialService = {
	CanSendGameInviteAsync = function()
		return true
	end,
	PromptGameInvite = demander("invitation"),
}

-- 11. Sons et particules -------------------------------------------------------------------------------------------

DEFAUTS.Sound = { IsLoaded = true, TimeLength = 1, Pitch = 1 } -- durée inconnue sans Roblox : l'essai peut l'imposer
DEFAUTS.AudioPlayer = { IsReady = true, TimeLength = 1 }
local finirSons
do
	local EN_BOUCLE = { Sound = "Looped", AudioPlayer = "Looping" }
	local MARCHE = { Sound = "Playing", AudioPlayer = "IsPlaying" }
	local function partout(o: any, f: (any) -> ()) -- ce que le serveur fait à un son s'entend chez tous
		f(o)
		for _, client in if o.vu then clients(o, o.vu) else {} do
			local d = double(o, client)
			if d then
				f(d)
			end
		end
	end
	local function changerMarche(o: any, marche: boolean, evenement: string?)
		local nom = MARCHE[o.classe.nom]
		o.props[nom] = marche
		o.monde.sonsEnCours[o] = if marche then true else nil
		signaler(o, nom)
		if evenement and membre(o.classe, evenement) then
			tirer(o, evenement, o.p.SoundId)
		end
	end
	local function positionSon(o: any): number
		return if o.debutSon then (o.monde.sim.heure - o.debutSon) * lire(o, "PlaybackSpeed") else o.props.TimePosition or 0
	end
	local function jouer(o: any, depuis: number, evenement: string, attente: number?)
		if not o.jeu then
			return -- un son hors du jeu reste muet
		end
		partout(o, function(d)
			local sim = d.monde.sim
			d.debutSon = sim.heure + (attente or 0) - depuis / lire(d, "PlaybackSpeed")
			d.props.TimePosition = nil
			table.insert(sim.sons, { heure = sim.heure + (attente or 0), monde = d.monde, son = d.p })
			changerMarche(d, true, evenement)
		end)
	end
	local function arreter(o: any, position: number, evenement: string?)
		partout(o, function(d)
			if d.monde.sonsEnCours[d] or lire(d, MARCHE[d.classe.nom]) then
				d.debutSon, d.props.TimePosition = nil, position
				changerMarche(d, false, evenement)
			end
		end)
	end
	function finirSons(monde: any)
		for o in table.clone(monde.sonsEnCours) do
			local duree = lire(o, "TimeLength")
			if o.detruit then
				monde.sonsEnCours[o] = nil
			elseif positionSon(o) >= duree - 1e-6 then
				local identifiant = if o.classe.nom == "Sound" then o.p.SoundId else nil
				if lire(o, EN_BOUCLE[o.classe.nom]) then
					o.debutSon += duree / lire(o, "PlaybackSpeed")
					tirer(o, if identifiant then "DidLoop" else "Looped", identifiant, 1)
				else
					o.debutSon = nil
					changerMarche(o, false)
					tirer(o, "Ended", identifiant)
				end
			end
		end
	end
	METHODES.Sound = {
		Play = function(p)
			jouer(p[1], 0, "Played")
		end,
		Resume = function(p)
			if not lire(p[1], "Playing") then
				jouer(p[1], positionSon(p[1]), "Resumed")
			end
		end,
		Pause = function(p)
			arreter(p[1], positionSon(p[1]), "Paused")
		end,
		Stop = function(p)
			arreter(p[1], 0, "Stopped")
		end,
	}
	SPECIALES.Sound = {
		Playing = {
			type = "Bool",
			ecrire = function(o, v)
				if VERIFIER.Bool(v, { nom = "Playing", type = "Bool" }) ~= lire(o, "Playing") then
					if not v then
						arreter(o, positionSon(o), "Paused")
					elseif o.jeu then
						jouer(o, positionSon(o), "Played")
					else
						o.props.Playing = v -- jouera en entrant dans le jeu : non simulé
					end
				end
			end,
		},
		IsPlaying = {
			lire = function(o)
				return lire(o, "Playing")
			end,
		},
		IsPaused = {
			lire = function(o)
				return not lire(o, "Playing")
			end,
		},
		TimePosition = {
			type = "Float64",
			lire = positionSon,
			ecrire = function(o, v)
				v = verifierNombre(v, { nom = "TimePosition", type = "nombre" })
				if o.debutSon then
					o.debutSon = o.monde.sim.heure - v / lire(o, "PlaybackSpeed")
				else
					o.props.TimePosition = v
				end
			end,
		},
	}
	METHODES.AudioPlayer.Play = function(p, quand)
		local maintenant = p[1].monde.sim.heure - 1766900000
		jouer(p[1], p[1].props.TimePosition or 0, "", math.max((quand or 0) - maintenant, 0))
	end
	METHODES.AudioPlayer.Stop = function(p)
		arreter(p[1], 0)
	end
	METHODES.SoundService = {
		PlayLocalSound = function(p, son)
			local o = interne(son)
			if not o or not o.classe.est.Sound then
				erreur("PlayLocalSound attend un Sound")
			end
			table.insert(p[1].monde.sim.sons, { heure = p[1].monde.sim.heure, monde = p[1].monde, son = son })
		end,
		GetMixerTime = function(p)
			return p[1].monde.sim.heure - 1766900000
		end,
	}
end
local PARTICULES = {
	Emit = function(p, nombre)
		local sim = p[1].monde.sim
		table.insert(sim.emissions, { heure = sim.heure, monde = p[1].monde, gerbe = p, nombre = if nombre == nil then 16 else nombre })
	end,
	Clear = function(p)
		local sim = p[1].monde.sim
		table.insert(sim.emissions, { heure = sim.heure, monde = p[1].monde, gerbe = p, nombre = 0 })
	end,
}
METHODES.ParticleEmitter, METHODES.ParticleEmitter2D = PARTICULES, PARTICULES
-- Les animations : seulement laquelle joue. Le corps ne bouge pas, et rien n'arrive chez les autres joueurs (Roblox, lui, recopie).
METHODES.Animator = {
	LoadAnimation = function(p, animation)
		local o, a = p[1], interne(animation)
		if not a or not a.classe.est.Animation then
			erreur("LoadAnimation attend une Animation")
		elseif not o.jeu then
			erreur("LoadAnimation : l'Animator doit être dans le Workspace")
		end
		local piste = nouveau(o.monde, classe("AnimationTrack"), lire(a, "Name"))
		piste.props.Animation, piste.props.IsPlaying = animation, false
		o.pistes = o.pistes or {}
		table.insert(o.pistes, piste)
		if #o.pistes > 256 then
			erreur("LoadAnimation : plus de 256 pistes sur le même corps, Roblox ne jouerait plus rien")
		end
		return piste.p
	end,
	GetPlayingAnimationTracks = function(p)
		local jouees = {}
		for _, piste in p[1].pistes or {} do
			if piste.props.IsPlaying then
				table.insert(jouees, piste.p)
			end
		end
		return jouees
	end,
}
METHODES.AnimationTrack = {
	Play = function(p)
		p[1].props.IsPlaying = true
	end,
	Stop = function(p)
		if p[1].props.IsPlaying then
			p[1].props.IsPlaying = false
			tirer(p[1], "Stopped")
		end
	end,
}
DEFAUTS.ParticleEmitter2D = { Enabled = true }
DEFAUTS.UIShadow = { Enabled = true, ShowBehindParent = true, ZIndex = -1 }
DEFAUTS.UIGradient = { Enabled = true, Scale = 1 }

-- 12. Petits services, puis l'environnement donné aux scripts --------------------------------------------------------

METHODES.ServiceProvider = {
	GetService = function(p, nom)
		local monde = p[1].monde
		local o = monde.services[nom]
		if not o then
			local c = classe(nom)
			if not c or not c.etiquettes.Service then
				erreur(`« {nom} » n'est pas un service de Roblox`)
			end
			o = nouveau(monde, c, nom, "service:" .. nom)
			changerParent(o, p[1])
		end
		if nom == "TextChatService" and #o.enfants == 0 then -- ce que Roblox y crée tout seul
			for _, reglage in { "ChatWindowConfiguration", "ChatInputBarConfiguration", "BubbleChatConfiguration", "ChannelTabsConfiguration" } do
				ajouter(o, reglage, reglage)
			end
			local canaux = ajouter(o, "Folder", "TextChannels")
			ajouter(canaux, "TextChannel", "RBXGeneral")
			ajouter(canaux, "TextChannel", "RBXSystem")
		end
		return o.p
	end,
	FindService = function(p, nom)
		return p[1].monde.services[nom] and p[1].monde.services[nom].p
	end,
}
METHODES.DataModel = {
	IsLoaded = function()
		return true
	end,
	BindToClose = function(p, f)
		table.insert(p[1].monde.sim.fermetures, f)
	end,
}
SPECIALES.DataModel = {
	Workspace = {
		lire = function(o)
			return o.p:GetService("Workspace")
		end,
	},
	JobId = {
		lire = function(o)
			return `simulateur-{o.monde.sim.numeroServeur}`
		end,
	},
	PlaceId = {
		lire = function()
			return 1
		end,
	},
}
METHODES.CollectionService = {
	GetTagged = function(p, etiquette)
		local t = {}
		for _, o in p[1].monde.parEtiquette[etiquette] or {} do
			table.insert(t, o.p)
		end
		return t
	end,
	GetInstanceAddedSignal = function(p, etiquette)
		return signal(p[1], "suivis", "+" .. etiquette)
	end,
	GetInstanceRemovedSignal = function(p, etiquette)
		return signal(p[1], "suivis", "-" .. etiquette)
	end,
	AddTag = function(_, objet, etiquette)
		objet:AddTag(etiquette)
	end,
	RemoveTag = function(_, objet, etiquette)
		objet:RemoveTag(etiquette)
	end,
	HasTag = function(_, objet, etiquette)
		return objet:HasTag(etiquette)
	end,
	GetTags = function(_, objet)
		return objet:GetTags()
	end,
}
METHODES.Debris = {
	AddItem = function(p, objet, duree)
		plusTard(p[1].monde, duree or 10, coroutine.create(function()
			detruire(objet[1])
		end))
	end,
}
METHODES.HttpService = {
	GenerateGUID = function(_, accolades)
		local guid = ("xxxxxxxx-xxxx-4xxx-8xxx-xxxxxxxxxxxx"):gsub("x", function()
			return string.format("%X", math.random(0, 15))
		end)
		return if accolades == false then guid else `\{{guid}}`
	end,
	JSONEncode = function(_, v)
		return serde.encode("json", v)
	end,
	JSONDecode = function(_, texte)
		return serde.decode("json", texte)
	end,
}
METHODES.StarterGui = {
	SetCore = function(p, nom, valeur)
		p[1].coeur = p[1].coeur or {}
		p[1].coeur[nom] = valeur
	end,
	GetCore = function(p, nom)
		return p[1].coeur and p[1].coeur[nom]
	end,
	SetCoreGuiEnabled = function(p, genre, actif)
		p[1].coeur = p[1].coeur or {}
		p[1].coeur[verifierEnum(genre, { nom = "SetCoreGuiEnabled", enum = E.CoreGuiType })] = actif
	end,
	GetCoreGuiEnabled = function(p, genre)
		return not p[1].coeur or p[1].coeur[verifierEnum(genre, { nom = "GetCoreGuiEnabled", enum = E.CoreGuiType })] ~= false
	end,
}
-- Le filtre de Roblox : ici il ne change que les mots de sim.motsFiltres, pour vérifier que le texte y passe bien.
local LETTRES = { FredokaOne = 0.45, Montserrat = 0.46, ComicNeueAngular = 0.5, Blaka = 0.35, PressStart2P = 1, Merriweather = 0.42, Sarpanch = 0.41, GrenzeGotisch = 0.28, Kalam = 0.3 }
METHODES.TextService = {
	FilterStringAsync = function(p, texte, _, _)
		local o = nouveau(p[1].monde, classe("TextFilterResult"))
		for _, mot in p[1].monde.sim.motsFiltres do
			texte = texte:gsub(mot, ("#"):rep(#mot))
		end
		o.texte = texte
		return o.p
	end,
	-- La largeur est approchée : celle d'une lettre moyenne, mesurée sur ../blender/polices. sim.policesEnPanne : Roblox n'arrive pas à les charger.
	GetTextBoundsAsync = function(p, demande)
		local o = p[1].monde.sim.policesEnPanne and erreur("police indisponible") or interne(demande)
		local lettre = LETTRES[lire(o, "Font").Family:match("(%w+)%.json$") or "Blaka"] or 0.38
		return V2((utf8.len(lire(o, "Text")) or 0) * lettre * lire(o, "Size"), lire(o, "Size") * 1.25)
	end,
	GetFamilyInfoAsync = function(p, famille)
		patienter(p[1].monde, 0.1) -- elle se télécharge : la réponse arrive quand le jeu est déjà lancé
		return if p[1].monde.sim.policesEnPanne then erreur("police indisponible") else { Name = famille, Faces = {} }
	end,
}
METHODES.TextFilterResult = {
	GetNonChatStringForBroadcastAsync = function(p)
		return p[1].texte
	end,
}
METHODES.TextFilterResult.GetNonChatStringForUserAsync = METHODES.TextFilterResult.GetNonChatStringForBroadcastAsync
METHODES.TextFilterResult.GetChatForUserAsync = METHODES.TextFilterResult.GetNonChatStringForBroadcastAsync
METHODES.TextChannel = {
	DisplaySystemMessage = function(p, texte, _)
		table.insert(p[1].monde.sim.messages, { joueur = p[1].monde.nom, texte = texte })
	end,
}
METHODES.TextChatService = {
	DisplayBubble = function() end,
}
METHODES.ContentProvider = {
	PreloadAsync = function(p, liste, suivi)
		for _, x in if suivi then liste else {} do
			suivi(tostring(x), if p[1].monde.sim.imagesPerdues then E.AssetFetchStatus.Failure else E.AssetFetchStatus.Success)
		end
	end,
}
-- Les images faites par le jeu : du texte compressé aux pixels. sim.images[n] : ceux de « opaque://n », pour ecran.mjs.
do
	local VALEURS = {}
	for i, lettre in { ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(1, -1) } do
		VALEURS[lettre] = i - 1
	end
	local function base64(texte: string): buffer
		local bourre = #texte:match("=*$") :: number
		if #texte % 4 ~= 0 or texte:find("[^%w+/=]") then
			erreur("Base64Decode : ce texte n'est pas du base64")
		end
		local b, n = buffer.create(#texte // 4 * 3), 0
		for i = 1, #texte, 4 do
			local x = 0
			for _, c in { texte:byte(i, i + 3) } do
				x = x * 64 + (VALEURS[c] or 0)
			end
			buffer.writeu8(b, n, x // 65536)
			buffer.writeu8(b, n + 1, x // 256 % 256)
			buffer.writeu8(b, n + 2, x % 256)
			n += 3
		end
		local fin = buffer.create(n - bourre)
		buffer.copy(fin, 0, b, 0, n - bourre)
		return fin
	end
	local dejaFait = {} -- chaque joueur de chaque essai décode les mêmes planches : une fois suffit
	local function transformer(genre: string, f: (string) -> buffer): (any, buffer, any) -> buffer
		return function(_, entree, _)
			if typeof(entree) ~= "buffer" then
				erreur(`{genre} attend un buffer, pas {typeDe(entree)}`)
			end
			local cle = genre .. buffer.tostring(entree)
			dejaFait[cle] = dejaFait[cle] or f(buffer.tostring(entree))
			return dejaFait[cle]
		end
	end
	METHODES.EncodingService = {
		Base64Decode = transformer("Base64Decode", base64),
		DecompressBuffer = transformer("DecompressBuffer", function(texte)
			return buffer.fromstring(serde.decompress("zstd", texte))
		end),
	}
	METHODES.AssetService = {
		CreateEditableImage = function(p, options)
			local taille = options and options.Size or V2(512, 512)
			if p[1].monde.sim.imagesInterdites then
				erreur("EditableImage est interdit dans ce jeu publié (réglage « Allow Mesh / Image APIs »)")
			elseif math.max(taille.X, taille.Y) > 1024 then
				erreur("une EditableImage fait au plus 1024 x 1024")
			end
			local simu = p[1].monde.sim
			simu.planchesFaites = (simu.planchesFaites or 0) + 1
			if simu.planchesPermises and simu.planchesFaites > simu.planchesPermises then
				return nil -- la doc : « nil » quand la mémoire est épuisée
			end
			local o = nouveau(p[1].monde, classe("EditableImage"))
			o.props.Size = taille
			return o.p
		end,
		CreateDataModelContentAsync = function(p, contenu)
			local image = type(contenu) == "table" and interne(contenu.Object)
			if not image or not image.pixels then
				erreur("CreateDataModelContentAsync attend Content.fromObject(une EditableImage déjà peinte)")
			end
			patienter(p[1].monde, 0.05)
			local images = p[1].monde.sim.images
			local rang = table.find(images, image.pixels) or #images + 1
			images[rang] = image.pixels
			return E.CreateContentResult.Success, rbx.Content.fromUri(`opaque://{rang}`)
		end,
	}
	METHODES.EditableImage = {
		WritePixelsBuffer = function(p, place, taille, pixels)
			if place ~= rbx.Vector2.zero or taille ~= p.Size or buffer.len(pixels) ~= taille.X * taille.Y * 4 then
				erreur("WritePixelsBuffer : le simulateur veut toute l'image d'un coup, quatre octets par pixel")
			end
			p[1].pixels = pixels
		end,
		Destroy = function(p)
			p[1].pixels = nil
		end,
	}
end
METHODES.PolicyService = {
	GetPolicyInfoForPlayerAsync = function(p)
		return {
			AreAdsAllowed = false,
			ArePaidRandomItemsRestricted = false,
			IsPaidItemTradingAllowed = true,
			IsContentSharingAllowed = not p[1].monde.sim.partageInterdit,
			AllowedExternalLinkReferences = {},
		}
	end,
}
local function estCapture(v: any): boolean
	return interne(v) ~= nil and v:IsA("Capture")
end
METHODES.CaptureService = {
	TakeScreenshotCaptureAsync = function(p, pret, options)
		local monde = p[1].monde
		local sim = monde.sim
		if type(pret) ~= "function" or (options and options.UICaptureMode ~= E.UICaptureMode.All and options.UICaptureMode ~= E.UICaptureMode.None) then
			erreur("TakeScreenshotCaptureAsync(fonction, { UICaptureMode = … })")
		elseif sim.capture == "panne" then
			erreur("la capture a échoué")
		elseif sim.capture ~= "muette" then
			local reussie = sim.capture ~= "refusee"
			local prise = if reussie then nouveau(monde, classe("ScreenshotCapture"), "Capture").p else nil
			plusTard(monde, 0.2, coroutine.create(pret), if reussie then E.ScreenshotCaptureResult.Success else E.ScreenshotCaptureResult.OtherError, prise)
		end
	end,
	PromptShareCapture = function(p, contenu, donnees)
		if type(contenu) ~= "table" or not estCapture(contenu.Object) or type(donnees) ~= "string" then
			erreur("PromptShareCapture(Content.fromObject(capture), texte, accepté, refusé)")
		end
		table.insert(p[1].monde.sim.demandes, { joueur = p[1].monde.nom, genre = "partage", id = contenu.Object })
	end,
	PromptSaveCapturesToGallery = function(p, prises, reponse)
		if type(prises) ~= "table" or not estCapture(prises[1]) or type(reponse) ~= "function" then
			erreur("PromptSaveCapturesToGallery({ capture }, fonction)")
		end
		table.insert(p[1].monde.sim.demandes, { joueur = p[1].monde.nom, genre = "galerie", id = prises[1] })
	end,
}
METHODES.HapticEffect = { Play = function() end, Stop = function() end }
for nom in
	ensemble("FireClient FireAllClients OnServerEvent InvokeClient OnServerInvoke GetDataStore GetAsync SetAsync UpdateAsync RemoveAsync IncrementAsync "
		.. "BindToClose ProcessReceipt SetNetworkOwner SetNetworkOwnershipAuto LoadCharacter LoadCharacterAsync FilterStringAsync SetUserIdAccessList")
do
	COTES[nom] = "serveur"
end
for nom in
	ensemble("FireServer InvokeServer OnClientEvent OnClientInvoke BindToRenderStep UnbindFromRenderStep PreRender RenderStepped PlayLocalSound Select "
		.. "SetCore GetCore SetCoreGuiEnabled BindAction BindActionAtPriority UnbindAction DisplaySystemMessage InputBegan InputChanged InputEnded "
		.. "TakeScreenshotCaptureAsync PromptShareCapture PromptSaveCapturesToGallery")
do
	COTES[nom] = "joueur"
end

local COMMUN -- les globales communes à tous les scripts
do
	-- Lune se trompe ou ne sait pas : regarder une cible, et les dégradés à deux valeurs.
	local function viser(a: any, b: any, haut: any?): any
		local dos = (a - b).Unit
		haut = haut or V3(0, 1, 0)
		if math.abs(dos:Dot(haut)) > 0.999 then
			haut = V3(0, 0, 1)
		end
		local droite = haut:Cross(dos).Unit
		return rbx.CFrame.fromMatrix(a, droite, dos:Cross(droite), dos)
	end
	local function complete(origine: any, ajouts: any): any
		local t = {}
		for cle, valeur in origine do
			t[cle] = valeur
		end
		for cle, valeur in ajouts do
			t[cle] = valeur
		end
		return table.freeze(t)
	end
	local Hasard = {} :: any
	TYPES[Hasard] = "Random"
	Hasard.__index = Hasard
	function Hasard.new(graine: number?)
		return setmetatable({ (graine or math.random(2147483647)) % 2147483647 }, Hasard)
	end
	function Hasard.NextNumber(h, a, b)
		h[1] = (h[1] * 48271 + 11) % 2147483647
		a, b = a or 0, b or 1
		return a + (b - a) * h[1] / 2147483647
	end
	function Hasard.NextInteger(h, a, b)
		return math.min(math.floor(h:NextNumber(a, b + 1)), b)
	end
	function Hasard.NextUnitVector(h)
		local y, angle = h:NextNumber(-1, 1), h:NextNumber(0, 2 * math.pi)
		local r = math.sqrt(1 - y * y)
		return V3(r * math.cos(angle), y, r * math.sin(angle))
	end
	function Hasard.Shuffle(h, t)
		for i = #t, 2, -1 do
			local j = h:NextInteger(1, i)
			t[i], t[j] = t[j], t[i]
		end
	end
	function Hasard.Clone(h)
		return setmetatable({ h[1] }, Hasard)
	end
	local Instant = {} :: any
	TYPES[Instant] = "DateTime"
	Instant.__index = Instant
	local function instant(secondes: number): any
		return setmetatable({ UnixTimestamp = math.floor(secondes), UnixTimestampMillis = math.floor(secondes * 1000) }, Instant)
	end
	function Instant.ToIsoDate(t)
		return os.date("!%Y-%m-%dT%H:%M:%SZ", t.UnixTimestamp)
	end

	COMMUN = {
		Enum = E,
		typeof = typeDe,
		type = function(v)
			return if typeDe(v) ~= typeof(v) then "userdata" else type(v)
		end,
		math = complete(math, {
			isfinite = function(x)
				return x == x and math.abs(x) ~= math.huge
			end,
			isnan = function(x)
				return x ~= x
			end,
			isinf = function(x)
				return math.abs(x) == math.huge
			end,
		}),
		CFrame = complete(rbx.CFrame, {
			new = function(...)
				local a, b = ...
				return if typeof(b) == "Vector3" then viser(a, b) else CF(...)
			end,
			lookAt = viser,
			lookAlong = function(place, direction, haut)
				return viser(place, place + direction, haut)
			end,
			fromRotationBetweenVectors = rotationEntre,
		}),
		TweenInfo = { new = creerTweenInfo },
		Random = Hasard,
		RaycastParams = FILTRE.RaycastParams,
		OverlapParams = FILTRE.OverlapParams,
	} :: any
	for _, nom in
		{ "Axes", "BrickColor", "Color3", "ColorSequenceKeypoint", "Content", "Faces", "Font", "NumberRange", "NumberSequenceKeypoint", "PhysicalProperties", "Ray", "Rect", "Region3", "UDim", "UDim2", "Vector2", "Vector2int16", "Vector3", "Vector3int16" }
	do
		COMMUN[nom] = (rbx :: any)[nom]
	end
	COMMUN.Content = complete(rbx.Content, {
		fromObject = function(objet) -- celui de Lune n'accepte pas les objets du simulateur
			return table.freeze({ Object = objet })
		end,
	})
	for _, nom in { "ColorSequence", "NumberSequence" } do
		local point = (rbx :: any)[nom .. "Keypoint"].new
		COMMUN[nom] = {
			new = function(debut, fin)
				return if type(debut) == "table"
					then (rbx :: any)[nom].new(debut)
					else (rbx :: any)[nom].new({ point(0, debut), point(1, if fin == nil then debut else fin) })
			end,
		}
	end
end
local function creerTask(monde: any): any
	local sim = monde.sim
	return {
		spawn = function(f, ...)
			return lancer(sim, f, ...)
		end,
		defer = function(f, ...)
			local fil = if type(f) == "thread" then f else coroutine.create(f)
			table.insert(sim.differes, { fil = fil, args = table.pack(...) })
			return fil
		end,
		delay = function(duree, f, ...)
			local fil = if type(f) == "thread" then f else coroutine.create(f)
			plusTard(monde, duree or 0, fil, ...)
			return fil
		end,
		wait = function(duree)
			local depuis = sim.heure
			patienter(monde, duree or 0)
			return math.max(sim.heure - depuis, duree or 0) -- l'heure n'a que 7 chiffres après la virgule
		end,
		cancel = function(fil)
			if coroutine.status(fil) == "suspended" then
				coroutine.close(fil)
			end
		end,
		synchronize = function() end,
		desynchronize = function() end,
	}
end

local BYTECODES = {} :: { [string]: string }
local function executer(o: any): ...any -- dans le fil de celui qui appelle
	local monde, source = o.monde, o.props.Source or o.source.natif.Source
	BYTECODES[source] = BYTECODES[source] or luau.compile(source)
	local env = table.clone(monde.env)
	env.script = o.p
	return luau.load(BYTECODES[source], { debugName = `{o.parent.props.Name}/{o.props.Name}`, environment = env, injectGlobals = true })()
end
local function creerEnv(monde: any): any
	local sim = monde.sim
	local env = table.clone(COMMUN)
	env.game, env.workspace, env.task = monde.jeu, monde.jeu:GetService("Workspace"), creerTask(monde)
	env.warn = function(...)
		local mots = table.pack(...)
		for i = 1, mots.n do
			mots[i] = tostring(mots[i])
		end
		avertir(sim, table.concat(mots, " "))
	end
	env.Instance = {
		new = function(nom, parent)
			local c = classe(nom)
			if not c or c.etiquettes.NotCreatable or c.etiquettes.Service or nom == "Player" then
				erreur(`Instance.new ne peut pas créer « {nom} »`)
			end
			local o = nouveau(monde, c)
			if parent ~= nil then
				o.p.Parent = parent
			end
			return o.p
		end,
	}
	-- Chaque appareil a sa propre horloge : seule GetServerTimeNow est commune.
	local decalage = if monde.estServeur then 0 else -1234
	env.os = {
		clock = function()
			return sim.heure + decalage
		end,
		time = function(t)
			return if t then os.time(t) else math.floor(sim.heure)
		end,
		date = function(forme, quand)
			return os.date(forme, quand or math.floor(sim.heure))
		end,
		difftime = function(a, b)
			return a - (b or 0)
		end,
	}
	env.tick = env.os.clock
	env.time = function()
		return sim.heure - 1766900000
	end
	env.DateTime = {
		now = function()
			return instant(sim.heure)
		end,
		fromUnixTimestamp = instant,
	}
	env.shared, env._G = {}, {}
	env.require = function(module)
		local o = interne(module)
		if not o or o.classe.nom ~= "ModuleScript" then
			erreur("require attend un ModuleScript")
		end
		local m = monde.modules[o]
		if not m then
			m = { fil = coroutine.running(), attente = {} }
			monde.modules[o] = m
			local rendu = table.pack(executer(o))
			if rendu.n ~= 1 then
				erreur(`le module {o.props.Name} doit rendre une valeur, et une seule`)
			end
			m.pret, m.valeur = true, rendu[1]
			for _, fil in m.attente do
				reprendre(sim, fil)
			end
		elseif not m.pret then -- encore en train de se charger
			if m.fil == coroutine.running() then
				erreur(`{o.props.Name} et un autre module s'appellent en rond`)
			end
			table.insert(m.attente, coroutine.running())
			coroutine.yield()
		end
		return m.valeur
	end
	return env
end

-- 13. Mondes -----------------------------------------------------------------------------------------------------

local gabarit
do
	-- Le fichier n'est lu qu'une fois par processus : tous les mondes en tirent leurs objets.
	local GABARITS = {} :: { [string]: { any } }
	local DOSSIERS = { Commun = "src/commun/", Planches = "src/planches/", Serveur = "src/serveur/", Client = "src/client/" }
	function gabarit(fichier: string): { any }
		if GABARITS[fichier] then
			return GABARITS[fichier]
		end
		local fiches, rangs = {}, {}
		local function ranger(natif: any, parent: number)
			local c = classe(natif.ClassName) or erreur(`{fichier} : classe inconnue {natif.ClassName}`)
			local attributs, etiquettes = natif:GetAttributes(), nil
			for _, nom in natif:GetTags() do
				etiquettes = etiquettes or {}
				etiquettes[nom] = true
			end
			table.insert(fiches, {
				classe = c,
				nom = natif.Name,
				parent = parent,
				attributs = if next(attributs) then attributs else nil,
				etiquettes = etiquettes,
				source = { natif = natif, valeurs = {} },
			})
			local rang = #fiches
			rangs[natif:GetDebugId()] = rang
			-- Le fichier doit contenir les scripts d'aujourd'hui, sinon on essaie une vieille version sans le savoir.
			if c.est.LuaSourceContainer and natif.Name ~= "Poses" then
				local genre = if c.nom == "Script" then ".server" elseif c.nom == "LocalScript" then ".client" else ""
				local source = `{DOSSIERS[fiches[parent].nom] or "src/"}{natif.Name}{genre}.luau`
				if not fs.isFile(source) or fs.readFile(source) ~= natif.Source then
					error(`{fichier} est plus vieux que {source} : relance construire.luau, puis tester_installateur.luau`, 0)
				end
			end
			for _, e in natif:GetChildren() do
				ranger(e, rang)
			end
		end
		ranger(rbx.deserializePlace(fs.readFile(fichier)), 0)
		for _, f in fiches do
			for _, nom in references(f.classe) do
				local ok, cible = pcall(function()
					return f.source.natif[nom]
				end)
				if ok and cible then
					f.refs = f.refs or {}
					f.refs[nom] = rangs[cible:GetDebugId()]
				end
			end
		end
		GABARITS[fichier] = fiches
		return fiches
	end
end
local function creerMonde(sim: any, nom: string?): any -- nom : celui du joueur, nil pour le serveur
	local monde = {
		sim = sim,
		nom = nom,
		estServeur = nom == nil,
		parCle = {},
		services = {},
		pieces = {},
		fils = {},
		emetteurs = {},
		parEtiquette = {},
		enAttente = {},
		modules = {},
		assisSur = {},
		quittes = {},
		tweens = {},
		poses = {},
		rendu = {},
		actions = {},
		entrees = {},
		sonsEnCours = {},
	} :: any
	local jeu = nouveau(monde, classe("DataModel"), "Game", "jeu")
	jeu.jeu, monde.jeu = true, jeu.p
	-- Pour les essais : ils parlent en objets des scripts, l'intérieur du simulateur en objets internes.
	function monde.tirer(p, evenement, ...)
		local m = membre(p[1].classe, evenement)
		if not m or not m.evenement then
			erreur(`{evenement} n'est pas un événement de {p[1].classe.nom}`)
		end
		local args = table.pack(...)
		lancer(sim, function()
			tirer(p[1], evenement, table.unpack(args, 1, args.n))
		end)
	end
	function monde.double(p, autre)
		local d = if p[1].monde == autre then p[1] else double(p[1], autre)
		return d and d.p
	end
	function monde.asseoir(siege, humanoid)
		asseoir(siege[1], humanoid[1])
	end
	function monde.lever(humanoid, retardSoudure)
		lever(humanoid[1], retardSoudure)
	end
	function monde.lancer(script)
		local rendu = nil
		lancer(sim, function()
			rendu = executer(script[1])
		end)
		return rendu
	end
	function monde.jouer(f, ...) -- joue f comme un script de ce monde ; f reçoit ses globales (game, Instance, task…)
		return attendreIci(sim, f, monde.env, ...)
	end
	function monde.require(module) -- le module tel que ce monde l'a chargé
		return attendreIci(sim, monde.env.require, module)
	end
	function monde.cachePar(p) -- nil si l'objet d'interface se voit, sinon ce qui le cache
		return cachePar(p[1])
	end
	return monde
end
local function remplirServeur(serveur: any, fichier: string)
	local fiches, objets = gabarit(fichier), {}
	for i, f in fiches do
		if i == 1 then
			objets[1] = serveur.jeu[1]
			continue
		end
		local o = nouveau(serveur, f.classe, f.nom, if f.parent == 1 and f.classe.etiquettes.Service then "service:" .. f.classe.nom else nil)
		o.source, o.attributs, o.etiquettes = f.source, f.attributs and table.clone(f.attributs), f.etiquettes and table.clone(f.etiquettes)
		o.parent = objets[f.parent]
		table.insert(o.parent.enfants, o)
		objets[i] = o
		if f.parent == 1 then
			serveur.services[f.classe.nom] = o
		end
	end
	for i, f in fiches do
		for nom, rang in f.refs or {} do
			objets[i].props[nom] = objets[rang].p
		end
	end
	local suites = {}
	for _, o in serveur.jeu[1].enfants do
		situer(o, serveur.jeu[1], suites)
	end
	revoir(suites)
end

return function(fichier: string, options: { magasin: any }?): any
	local sim = {
		heure = 1766900000,
		pas = 1 / 60,
		clients = {},
		clientDe = {},
		magasin = options and options.magasin or {},
		magasinEnPanne = false,
		magasinLatence = 0,
		amisEnPanne = false,
		passEnPanne = false,
		prixEnPanne = false,
		horsVente = {},
		amisLatence = 0,
		seatPartBloque = false,
		emissions = {},
		sons = {},
		messages = {},
		demandes = {},
		avertissements = {},
		images = {},
		motsFiltres = {},
		attendus = nil, -- posé par outils.luau : les avertissements annoncés
		-- à usage interne
		profondeur = 0,
		numero = 0,
		numeroCle = 0,
		numeroServeur = math.random(2147483647),
		attente = {},
		differes = {},
		marcheurs = {},
		fermetures = {},
		voix = {},
		amisDe = {},
		passDe = {},
	} :: any
	local serveur = creerMonde(sim, nil)
	sim.serveur = serveur
	remplirServeur(serveur, fichier)
	serveur.env = creerEnv(serveur)
	local players = service(serveur, "Players")
	local corps = construireCorps(serveur) -- le modèle ; chaque personnage en est une copie
	local numeroJoueur = 0

	local function chezServeur(genre: string, nom: string): any
		local p = serveur.parCle[genre .. nom]
		return p and p[1]
	end
	local function supprimerPersonnage(nom: string)
		local perso = chezServeur("perso:", nom)
		if not perso then
			return
		end
		local humanoid = chezServeur("humanoid:", nom)
		humanoid.p.Health = 0
		for _, monde in mondes(sim) do
			local joueur, sien = monde.parCle["joueur:" .. nom], double(perso, monde)
			tirer(joueur[1], "CharacterRemoving", sien and sien.p)
			lever(double(humanoid, monde))
		end
		detruire(perso)
	end
	local function creerPersonnage(nom: string)
		local joueur = chezServeur("joueur:", nom)
		local perso = corps.p:Clone()[1]
		perso.props.Name = nom
		rebaptiser(perso, "perso:" .. nom)
		rebaptiser(enfant(perso, "Humanoid"), "humanoid:" .. nom)
		rebaptiser(enfant(perso, "HumanoidRootPart"), "racine:" .. nom)
		perso.p:PivotTo(ARRIVEE)
		enfant(perso, "Humanoid").props.DisplayName = joueur.props.DisplayName
		changerParent(perso, service(serveur, "Workspace"))
		voixDuPersonnage(serveur, joueur, perso)
		poser(joueur, "Character", perso.p)
		for _, monde in mondes(sim) do
			local sien, chez = double(perso, monde), double(joueur, monde)
			if sien and chez then
				if monde.nom == nom then
					monde.camera[1].props.CameraSubject = enfant(sien, "Humanoid").p
				end
				tirer(chez, "CharacterAdded", sien.p)
				tirer(chez, "CharacterAppearanceLoaded", sien.p)
			end
		end
	end
	-- L'interface de départ arrive avec chaque nouveau corps ; ce qui a ResetOnSpawn repart de zéro.
	local function remettreInterface(client: any, renaissance: boolean)
		local gui = enfantDeClasse(client.joueur[1], "PlayerGui")
		for _, ecran in if renaissance then table.clone(gui.enfants) else {} do
			if ecran.classe.est.LayerCollector and lire(ecran, "ResetOnSpawn") then
				detruire(ecran)
			end
		end
		for _, modele in service(client, "StarterGui").enfants do
			if not enfant(gui, modele.props.Name) then
				modele.p:Clone().Parent = gui.p
			end
		end
	end

	function sim.arriver(nom: string, o: any): any
		o = o or {}
		local connues = { "mouvementReduit", "sansAnimations", "fantome", "id", "ecran", "materiel", "micro", "amis", "pass" }
		for cle in o do
			if not table.find(connues, cle) then
				erreur(`sim.arriver ne connaît pas l'option « {cle} »`)
			end
		end
		if serveur.parCle["joueur:" .. nom] then
			erreur(`{nom} est déjà là`)
		end
		local voix = service(serveur, "VoiceChatService")
		local audio = lire(voix, "UseAudioApi").Name == "Enabled"
		if o.micro and not audio then
			erreur("micro : Roblox ne crée ces objets que si VoiceChatService.UseAudioApi vaut Enabled (voir construire.luau)")
		end
		numeroJoueur += 1
		local id = o.id or numeroJoueur
		sim.amisDe[id], sim.passDe[id] = o.amis or {}, o.pass or {}
		local client = nil
		if not o.fantome then
			client = creerMonde(sim, nom)
			client.ecran = o.ecran or V2(1280, 720)
			for _, s in serveur.jeu[1].enfants do -- il voit l'état du moment
				if s.vu then
					montrer(s, client, client.jeu[1])
				end
			end
			client.env = creerEnv(client)
			table.insert(sim.clients, client)
			sim.clientDe[nom] = client
			for humanoid, siege in serveur.assisSur do
				asseoir(double(siege[1], client), double(humanoid[1], client))
			end
		end
		local joueur = nouveau(serveur, classe("Player"), nom, "joueur:" .. nom)
		joueur.props.UserId, joueur.props.DisplayName = id, nom
		for _, dossier in { "PlayerGui", "Backpack", "StarterGear" } do
			ajouter(joueur, dossier, dossier)
		end
		if o.micro then
			ajouter(joueur, "AudioDeviceInput", "AudioDeviceInput", { Player = joueur.p })
		end
		changerParent(joueur, players)
		if client then
			local moi = client.parCle["joueur:" .. nom]
			client.joueur = moi
			service(client, "Players").props.LocalPlayer = moi
			ajouter(moi[1], "PlayerScripts", "PlayerScripts")
			service(client, "GuiService").props.ReducedMotionEnabled = o.mouvementReduit == true
			materiel(client, o.materiel or "KeyboardAndMouse")
			local monde = service(client, "Workspace")
			local camera = ajouter(monde, "Camera", "Camera", { CameraType = E.CameraType.Custom, Focus = CF(0, 5, 36) })
			client.camera, monde.props.CurrentCamera = camera.p, camera.p
			if audio and lire(voix, "EnableDefaultVoice") then
				local oreille = ajouter(camera, "AudioListener", "AudioListener")
				local sortie = ajouter(service(client, "SoundService"), "AudioDeviceOutput", "AudioDeviceOutput", { Player = moi })
				ajouter(oreille, "Wire", "Wire", { SourceInstance = oreille.p, TargetInstance = sortie.p })
			end
		end
		lancer(sim, function()
			for _, monde in mondes(sim) do
				if monde ~= client then
					tirer(service(monde, "Players"), "PlayerAdded", monde.parCle["joueur:" .. nom])
				end
			end
		end)
		if client and not o.sansAnimations then
			for _, script in service(client, "StarterPlayer").p.StarterPlayerScripts:GetChildren() do
				client.lancer(script)
			end
		end
		if serveur.parCle["joueur:" .. nom] and players.p.CharacterAutoLoads then
			sim.reapparaitre(nom)
		end
		relancerAchats(sim, nom) -- « A user joins the server »
		return client
	end
	function sim.reapparaitre(nom: string)
		local joueur = chezServeur("joueur:", nom) or erreur(`{nom} n'est pas là`)
		local client = sim.clientDe[nom]
		lancer(sim, function()
			local renaissance = joueur.props.Character ~= nil
			supprimerPersonnage(nom)
			for _, objet in table.clone(enfant(joueur, "Backpack").enfants) do
				detruire(objet)
			end
			if client then
				remettreInterface(client, renaissance)
			end
			creerPersonnage(nom)
		end)
	end
	function sim.mort(humanoid: any) -- Roblox rend un corps au bout de RespawnTime
		local nom = type(humanoid.cle) == "string" and humanoid.cle:sub(10)
		if nom and players.p.CharacterAutoLoads then
			plusTard(serveur, players.p.RespawnTime, coroutine.create(function()
				if serveur.parCle["humanoid:" .. nom] == humanoid.p then
					sim.reapparaitre(nom)
				end
			end))
		end
	end
	function sim.partir(nom: string)
		local joueur = chezServeur("joueur:", nom) or erreur(`{nom} n'est pas là`)
		local client = sim.clientDe[nom]
		lancer(sim, function()
			if client then
				table.remove(sim.clients, table.find(sim.clients, client))
				sim.clientDe[nom], client.parti = nil, true
			end
			sim.voix[nom] = nil
			for _, monde in mondes(sim) do
				tirer(service(monde, "Players"), "PlayerRemoving", monde.parCle["joueur:" .. nom])
			end
			supprimerPersonnage(nom)
			detruire(joueur)
		end)
	end
	function sim.sauter(nom: string, latence: number?, retardSoudure: number?)
		local client = sim.clientDe[nom]
		if client then
			lever(client.parCle["humanoid:" .. nom][1], retardSoudure)
		end
		plusTard(serveur, latence or 0.1, coroutine.create(function()
			for _, monde in mondes(sim) do
				local humanoid = monde.parCle["humanoid:" .. nom]
				if monde ~= client and humanoid then
					lever(humanoid[1])
				end
			end
		end))
	end
	function sim.appuyer(nom: string, invite: any)
		local o = interne(invite) or erreur("sim.appuyer attend une invite")
		local client = sim.clientDe[nom]
		local surServeur = if o.monde.estServeur then o else double(o, serveur)
		local chezLui = if o.monde.estServeur then client and double(o, client) else o
		if client and not chezLui then
			erreur(`{nom} ne voit pas l'invite « {chemin(o)} »`)
		end
		for _, x in { chezLui or surServeur } do
			if not lire(x, "Enabled") or not lire(service(x.monde, "ProximityPromptService"), "Enabled") then
				erreur(`{nom} ne voit pas l'invite « {chemin(o)} » : elle est coupée`)
			end
		end
		lancer(sim, function()
			for _, x in { surServeur or chezLui, if surServeur then chezLui else nil } do
				local joueur = x.monde.parCle["joueur:" .. nom]
				for _, evenement in { "Triggered", "TriggerEnded" } do
					tirer(x, evenement, joueur)
					tirer(service(x.monde, "ProximityPromptService"), "Prompt" .. evenement, x.p, joueur)
				end
			end
		end)
	end
	function sim.entree(nom: string, e: any): any
		return entrer(appareil(sim, nom), e)
	end
	function sim.survoler(nom: string, bouton: any) -- la souris passe sur un bouton sans appuyer ; nil : elle s'en va
		local client = appareil(sim, nom)
		if client.materiel ~= "KeyboardAndMouse" then
			erreur(`{nom} n'a pas de souris`)
		end
		local o = bouton and interne(bouton)
		client.souris = if o then lire(o, "AbsolutePosition") + lire(o, "AbsoluteSize") * 0.5 else client.souris or rbx.Vector2.zero
		lancer(sim, survoler, client, o)
	end
	function sim.toucher(nom: string, bouton: any, etatVoulu: string?)
		lancer(sim, toucher, appareil(sim, nom), bouton, etatVoulu)
	end
	function sim.materiel(nom: string, genre: string)
		lancer(sim, materiel, appareil(sim, nom), genre)
	end
	function sim.parler(nom: string, volume: number)
		local joueur = chezServeur("joueur:", nom) or erreur(`{nom} n'est pas là`)
		if not enfantDeClasse(joueur, "AudioDeviceInput") then
			erreur(`{nom} n'a pas de micro : sim.arriver("{nom}", \{ micro = true })`)
		end
		sim.voix[nom] = volume
	end
	function sim.acheter(nom: string, idProduit: number): any
		local joueur = chezServeur("joueur:", nom) or erreur(`{nom} n'est pas là`)
		RECUS[sim.magasin] = RECUS[sim.magasin] or {}
		sim.numero += 1
		local achat = { PurchaseId = `achat-{sim.numeroServeur}-{sim.numero}`, PlayerId = joueur.props.UserId, ProductId = idProduit, essais = 0, reponse = nil }
		table.insert(RECUS[sim.magasin], achat)
		relancerAchats(sim, nom)
		return achat
	end
	function sim.relancerAchats(nom: string)
		relancerAchats(sim, nom)
	end
	function sim.fermer()
		attendreIci(sim, function()
			local restantes, limite = #sim.fermetures, sim.heure + 30
			for _, f in sim.fermetures do
				lancer(sim, function()
					f(E.CloseReason.DeveloperShutdown)
					restantes -= 1
				end)
			end
			while restantes > 0 and sim.heure < limite do
				patienter(serveur, 0)
			end
		end)
	end

	-- Un joueur debout est là où son appareil le dit, sauf si le serveur a ancré son HumanoidRootPart.
	local function accorder()
		for nom, client in sim.clientDe do
			local racine, humanoid = "racine:" .. nom, "humanoid:" .. nom
			local officielle, sienne = serveur.parCle[racine], client.parCle[racine]
			if officielle and sienne then
				local maitre = if lire(officielle[1], "Anchored") then serveur else client
				local modele = maitre.parCle[racine][1]
				if not maitre.assisSur[maitre.parCle[humanoid]] and racineDe(modele) == modele then
					local cadre = cadreDe(modele)
					for _, monde in mondes(sim) do
						local autre = monde.parCle[racine]
						if monde ~= maitre and autre and not monde.assisSur[monde.parCle[humanoid]] and cadreDe(autre[1]) ~= cadre then
							poserCadre(autre[1], cadre)
						end
					end
				end
			end
		end
	end
	function sim.avancer(duree: number, chaqueImage: (() -> ())?)
		if sim.profondeur > 0 then
			erreur("sim.avancer ne s'appelle que depuis l'essai")
		end
		for _ = 1, math.round(duree / sim.pas) do
			sim.profondeur = 1
			sim.heure += sim.pas
			local dus, restent = {}, {}
			for _, a in sim.attente do
				if a.quand > sim.heure then
					table.insert(restent, a)
				elseif not a.monde.parti then
					table.insert(dus, a)
				end
			end
			sim.attente = restent
			table.sort(dus, function(a, b)
				return if a.quand == b.quand then a.n < b.n else a.quand < b.quand
			end)
			for _, d in dus do
				reprendre(sim, d.fil, table.unpack(d.args, 1, d.args.n))
			end
			marcher(sim)
			for _, monde in mondes(sim) do
				simulerImage(monde)
				finirSons(monde)
			end
			for _, client in table.clone(sim.clients) do
				dessinerImage(client)
			end
			accorder()
			sim.profondeur = 0
			finir(sim)
			if chaqueImage then
				chaqueImage()
			end
		end
	end
	function sim.demarrer()
		serveur.lancer(serveur.jeu:GetService("ServerScriptService").Serveur)
	end
	return sim
end

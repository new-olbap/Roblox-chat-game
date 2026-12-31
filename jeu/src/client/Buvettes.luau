-- Buvettes côté joueur : le décor qui bouge, la commande, le mini-jeu, et la gourmandise en main.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Buvettes = require(ReplicatedStorage.Commun.Buvettes)
local Anim = require(script.Parent.Anim)
local Demande = require(script.Parent.Demande)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Poste = require(script.Parent.Poste)
local Sons = require(script.Parent.Sons)
local Voisin = require(script.Parent.Voisin)
local creer = Interface.creer
local player = Players.LocalPlayer
local decor = Workspace.Carte.Decor
local PLATS = Buvettes.PLATS :: any
local TOUR = Anim.TOUR

-- 1. Les appareils, les auvents et les enseignes. Ils réagissent aux gestes de celui qui cuisine.
local PRES = 70 -- studs : plus loin, tout est au repos
local REACTION = 0.9 -- s
local gestes: { [Instance]: { quand: number, reussi: boolean, faces: number } } = {} -- « faces » : combien de fois la crêpe s'est retournée

local function reagir(place: Instance, reussi: boolean)
	local faces = if gestes[place] then gestes[place].faces else 0
	gestes[place] = { quand = Workspace:GetServerTimeNow(), reussi = reussi, faces = faces + (if reussi then 1 else 0) }
end
-- Où en est la réaction au dernier geste, de 0 à 1. Rien quand elle est finie.
local function reaction(place: Instance, heure: number): (number?, boolean)
	local geste = gestes[place]
	local u = if geste then (heure - geste.quand) / REACTION else 1
	return if u < 1 then u else nil, geste ~= nil and geste.reussi
end

-- f(heure, true) remet tout au repos : une seule fois quand le joueur s'éloigne ou réduit les animations.
local function animer(point: Vector3, f: (number, boolean) -> ())
	local repos = false
	Anim.ajouter(point, function(heure, simple)
		if not (simple and repos) then
			repos = simple
			f(heure, simple)
		end
	end, { deLoin = true, portee = PRES })
end

local APPAREILS: { [string]: (any, Anim.Groupe) -> (number, boolean) -> () } = {}

-- Elle tourne sur son bâton, et grossit pendant qu'on l'enroule.
function APPAREILS.Barbapapa(place, bouge)
	return function(heure, simple)
		local debut = if simple then nil else place:GetAttribute("Debut")
		local u, reussi = reaction(place, heure)
		local grosseur = if debut then 0.4 + 0.6 * math.clamp((heure - debut) / Buvettes.DUREE, 0, 1) else 1
		local penche = 0
		if u and reussi then
			grosseur += 0.25 * math.sin(u * math.pi)
		elseif u then
			penche = 0.3 * math.sin(u * 2 * TOUR) * (1 - u)
		end
		local tour = if simple then 0 else Anim.cycle(heure, if debut then 1.5 else 4) * TOUR
		Anim.placer(bouge, bouge.pivot * CFrame.Angles(penche, tour, 0), grosseur)
	end
end

function APPAREILS.Popcorn(place, bouge)
	local grains: { Anim.Groupe } = {}
	for i = 1, 6 do
		local grain = place["Grain" .. i]
		grains[i] = Anim.groupe(grain, grain.Pivot.CFrame)
	end
	return function(heure, simple)
		local u, reussi = reaction(place, heure)
		local secousse = if u and not simple then 0.22 * math.sin(u * 3 * TOUR) * (1 - u) else 0
		local hauteur = if simple then 0 elseif place:GetAttribute("Debut") then 1.3 else 0.9
		if u and reussi then
			hauteur += 1.6 * math.sin(u * math.pi)
		end
		Anim.placer(bouge, bouge.pivot * CFrame.new(secousse, 0, 0))
		for i, grain in grains do
			local v = Anim.cycle(heure + i * 0.37, 1 + i * 0.13)
			Anim.placer(grain, grain.pivot * CFrame.new(secousse, hauteur * 4 * v * (1 - v), 0) * CFrame.Angles(v * TOUR, 0, 0))
		end
	end
end

-- La crêpe saute et se retourne ; ratée, elle retombe du même côté.
function APPAREILS.Crepe(place, bouge)
	local galette = Anim.groupe(place.Galette, place.Galette.Pivot.CFrame)
	return function(heure, simple)
		local u, reussi = reaction(place, heure)
		local faces = if gestes[place] then gestes[place].faces else 0
		if not place:GetAttribute("Debut") then -- personne ne cuisine : elle se retourne toute seule, toutes les 5 secondes
			faces, reussi, u = heure // 5, true, heure % 5 / REACTION
		end
		if simple or not u or u >= 1 then
			u = 1
		end
		local v = u :: number
		local saut = 4 * v * (1 - v) * (if reussi then 1.5 else 0.5)
		local angle = if reussi then (faces - 1 + v) * math.pi else faces * math.pi + 0.5 * math.sin(v * math.pi)
		Anim.placer(galette, galette.pivot * CFrame.new(0, saut, 0) * CFrame.Angles(angle, 0, 0))
		Anim.placer(bouge, bouge.pivot * CFrame.Angles(0.16 * math.sin(math.min(1, v * 3) * math.pi), 0, 0)) -- le coup de poignet
	end
end

-- Le couvercle s'ouvre ; trois petits nuages de vapeur montent sans arrêt.
function APPAREILS.Gaufre(place, bouge)
	local nuages: { Part } = {}
	for i = 1, 3 do
		nuages[i] = creer("Part", Workspace, {
			Shape = Enum.PartType.Ball,
			Color = Color3.new(1, 1, 1),
			Material = Enum.Material.SmoothPlastic,
			Transparency = 1,
			Anchored = true,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			CastShadow = false,
		})
	end
	return function(heure, simple)
		local u, reussi = reaction(place, heure)
		local ouvert = if u and not simple then math.sin(u * math.pi) * (if reussi then 1.1 else 0.25) else 0
		Anim.placer(bouge, bouge.pivot * CFrame.Angles(0, 0, ouvert))
		for i, nuage in nuages do
			local v = Anim.cycle(heure / 2.6 + i / 3, 1)
			nuage.Transparency = if simple then 1 else 0.5 + 0.5 * v
			nuage.Size = Vector3.one * (0.3 + 0.6 * v)
			Anim.poser(nuage, bouge.pivot * CFrame.new(1.05 + 0.3 * math.sin(v * 5 + i * 2), 0.4 + 1.5 * v, 0))
		end
	end
end

for i = 1, Buvettes.STANDS do
	local plat, buvette = PLATS[i], decor["Buvette" .. i]
	local auvent = Anim.groupe(buvette.Auvent, buvette.Auvent.Pivot.CFrame)
	local enseigne = Anim.groupe(buvette.Enseigne, buvette.Enseigne.Pivot.CFrame)
	animer(buvette.Comptoir.Position, function(heure, simple)
		local vent = if simple then 0 else 0.02 -- un degré
		Anim.placer(auvent, auvent.pivot * CFrame.Angles(vent * math.sin(heure * 1.1 + i), 0, 0))
		Anim.placer(enseigne, enseigne.pivot * CFrame.Angles(0, 0, vent * math.sin(heure * 0.8 + i)))
	end)
	for _, nom in { "Place1", "Place2" } do
		local place = buvette[nom]
		animer(place.Centre.Position, APPAREILS[plat.cle](place, Anim.groupe(place.Bouge, place.Bouge.Pivot.CFrame)))
	end
end

Liaison.ecouter("BuvetteGeste", function(place, reussi, qui)
	if place and qui ~= player then -- le mien a déjà réagi, sans attendre le serveur
		reagir(place, reussi)
	end
end)

-- 2. La gourmandise rebondit sur le comptoir, puis file dans la main. Une copie fait le trajet ; la vraie, déjà en main, est cachée.
local VOL = 0.45 -- s
local function rebond(t: number): number
	local v = t / 0.5
	if v < 1 then
		return 1.2 * 4 * v * (1 - v)
	end
	v = math.min(1, (t - 0.5) / 0.35)
	return 0.45 * 4 * v * (1 - v)
end
local function arriver(objet: Instance)
	local servi, depuis = objet:GetAttribute("Servi") :: number, objet:GetAttribute("Depuis") :: Vector3
	local poignee = objet:WaitForChild("Handle", 2) :: BasePart?
	while objet.Parent and #objet:GetChildren() < objet:GetAttribute("Morceaux") :: number do
		task.wait() -- Roblox montre un objet neuf avant que toutes ses pièces soient arrivées
	end
	if not poignee or Anim.reduites() or Anim.loin(depuis, PRES) or Workspace:GetServerTimeNow() - servi > Buvettes.REBOND + VOL then
		return
	end
	local copie, vraies = Instance.new("Model"), {}
	for _, piece in objet:GetChildren() do
		if piece:IsA("BasePart") and piece ~= poignee then
			local double = piece:Clone()
			double:ClearAllChildren()
			double.Anchored = true
			double.Parent = copie
			table.insert(vraies, piece)
			piece.Transparency = 1
		end
	end
	copie.Parent = Workspace
	local groupe, depart = Anim.groupe(copie, poignee.CFrame), CFrame.new(depuis)
	Sons.jouer("plop", vraies[1])
	while poignee:IsDescendantOf(Workspace) and objet:GetAttribute("Servi") == servi do
		local t = Workspace:GetServerTimeNow() - servi
		local u = (t - Buvettes.REBOND) / VOL
		if u >= 1 then
			break
		elseif u < 0 then
			Anim.placer(groupe, depart * CFrame.new(0, rebond(t), 0) * CFrame.Angles(0, t * 4, 0), math.clamp(t / 0.15, 0.05, 1))
		else
			Anim.placer(groupe, depart:Lerp(poignee.CFrame, u) + Vector3.new(0, 6 * u * (1 - u), 0), 1)
		end
		RunService.PreRender:Wait()
	end
	copie:Destroy()
	for _, piece in vraies do
		piece.Transparency = 0
	end
end
CollectionService:GetInstanceAddedSignal("Gourmandise"):Connect(function(objet)
	objet:GetAttributeChangedSignal("Servi"):Connect(function() -- offerte : elle vient d'une autre main
		arriver(objet)
	end)
	arriver(objet)
end)

-- 3. Commander : les deux boutons de Roblox au comptoir. Avec une gourmandise en main, on la perdrait : il faut le tenir appuyé.
for i = 1, Buvettes.STANDS do
	local comptoir = decor["Buvette" .. i].Comptoir
	comptoir.Acheter.ActionText = `Acheter ({Buvettes.PRIX} pièces)`
	for nom, message in { Acheter = "BuvetteAcheter", Preparer = "BuvettePreparer" } do
		local invite = comptoir[nom] :: ProximityPrompt
		local ou = invite.ObjectText
		player:GetAttributeChangedSignal("BuvettePlat"):Connect(function()
			local enMain = player:GetAttribute("BuvettePlat")
			invite.HoldDuration = if enMain then 0.8 else 0
			invite.ObjectText = if enMain then `À la place de {PLATS[enMain].ta}` else ou
		end)
		invite.Triggered:Connect(function()
			Liaison.envoyer(message, i, player:GetAttribute("BuvettePlat") ~= nil)
		end)
	end
end

-- 4. Le mini-jeu : un trait va et vient dans une barre, on appuie quand il est dans le jaune.
local ecran = creer("Frame", Interface.bas, {
	LayoutOrder = 10,
	AutomaticSize = Enum.AutomaticSize.XY,
	Size = UDim2.new(),
	BackgroundTransparency = 1,
	Visible = false,
})
Interface.liste(ecran, false)
local consigne = Interface.bandeau(10)

local ligne = creer("Frame", ecran, { LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), BackgroundTransparency = 1 })
Interface.liste(ligne, true)
local pastilles: { Frame } = {}
for i in Buvettes.ZONES do
	pastilles[i] = creer("Frame", ligne, { LayoutOrder = i, Size = UDim2.fromOffset(18, 18), BorderSizePixel = 0 })
	Interface.entourer(pastilles[i], { bord = "papier", trait = 2 })
end

local barre = creer("Frame", ecran, { LayoutOrder = 2, Size = UDim2.fromOffset(330, 36), BackgroundColor3 = Interface.couleur("encre"), BorderSizePixel = 0 })
Interface.entourer(barre, { bord = "papier", trait = 2 })
local zone = creer("Frame", barre, { BackgroundColor3 = Interface.couleur("vif"), BorderSizePixel = 0 })
local repere = creer("Frame", barre, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.new(0, 10, 1, 14),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ZIndex = 2,
})
Interface.entourer(repere, { bord = "encre", trait = 2 })

local debut, dernier = 0, 0 -- l'heure du début de la partie, et celle du dernier appui
local maPlace: Instance? = nil
local faits: { [number]: boolean } = {}

local function appuyer()
	local heure = Workspace:GetServerTimeNow()
	local geste, reussi = Buvettes.juger(debut, heure)
	if not ecran.Visible or not maPlace or not geste or faits[geste] ~= nil or heure - dernier < 0.4 then
		return -- 0,4 s : un doigt et un clic arrivent parfois ensemble
	end
	faits[geste], dernier = reussi, heure
	Liaison.envoyer("BuvetteGeste", heure)
	reagir(maPlace, reussi)
	Sons.jouer(if reussi then "plop" else "refus")
	consigne.Text = if reussi then "Réussi !" else "Raté !"
end
local DOIGTS = { [Enum.UserInputType.Touch] = true, [Enum.UserInputType.MouseButton1] = true }
-- Le gros bouton du pouce droit, un par buvette, avec son dessin. On juge le doigt qui se pose, pas celui qui se relève.
local gestes: { TextButton } = {}
for i, dessin in { "barbeapapa", "popcorn", "crepe", "gaufre" } do
	gestes[i] = Interface.autocollant(Interface.gui, dessin, PLATS[i].geste, function() end, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -24),
		Visible = false,
	})
	gestes[i]:SetAttribute("Taille", 1.7)
	gestes[i].InputBegan:Connect(function(entree)
		if DOIGTS[entree.UserInputType] then
			appuyer()
		end
	end)
end

-- N'importe où sur l'écran, ou avec Espace, A ou la gâchette.
local TOUCHES = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonR2] = true }
Interface.ecouter(function(entree, prise)
	-- Espace et A sont toujours « prises » : ce sont aussi les touches du saut.
	if TOUCHES[entree.KeyCode] or (DOIGTS[entree.UserInputType] and not prise) then
		appuyer()
	end
end)

RunService.PreRender:Connect(function()
	if not ecran.Visible then
		return
	end
	local t = Workspace:GetServerTimeNow() - debut
	local fini = t >= Buvettes.DUREE
	local geste = Buvettes.geste(t) or (if fini then #pastilles else 1)
	local bas, largeur = Buvettes.zone(debut, geste)
	zone.Position, zone.Size = UDim2.fromScale(bas, 0), UDim2.fromScale(largeur, 1)
	local vu = if faits[geste] ~= nil then dernier - debut else math.clamp(t, Buvettes.ENTREE, Buvettes.DUREE - 0.01) -- le repère s'arrête où on a appuyé
	repere.Position = UDim2.fromScale(Buvettes.repere(vu), 0.5)
	for i, pastille in pastilles do
		local passe = faits[i] ~= nil or i < geste or fini
		pastille.BackgroundColor3 = Interface.couleur(if faits[i] then "vif" elseif passe then "papier" else "encre")
		pastille.BackgroundTransparency = if passe and not faits[i] then 0.5 else 0
	end
	consigne.Text = if fini then "C'est prêt !"
		elseif t < Buvettes.ENTREE then `Réussis {Buvettes.REUSSITES} gestes sur {#Buvettes.ZONES} !`
		elseif faits[geste] == nil then "Appuie quand le trait est dans le jaune !"
		elseif faits[geste] then "Réussi !"
		else "Raté !"
end)

Poste.quand("Cuisine", function()
	local numero = player:GetAttribute("BuvetteStand")
	local place = decor["Buvette" .. numero][player:GetAttribute("BuvettePlace")]
	maPlace, debut, faits = place, player:GetAttribute("BuvetteDebut"), {}
	local gros = gestes[numero]
	Interface.touche(gros, if Interface.manette() then "ButtonA" else nil)
	GuiService.TouchControlsEnabled = false
	Poste.camera(place.Vue.CFrame, 55)
	ecran.Visible, consigne.Visible, gros.Visible = true, true, true
	return function()
		ecran.Visible, consigne.Visible, gros.Visible = false, false, false
	end
end)

-- 5. En main : manger. Au joueur d'à côté, le bouton de Roblox propose d'offrir ce qu'on a, ou de trinquer s'il a aussi quelque chose.
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) -- sinon Roblox affiche sa barre d'outils
local rangee = Interface.rangee(20)
Interface.autocollant(rangee, "manger", "Manger", function()
	Liaison.envoyer("BuvetteManger")
end)
for _, attribut in { "BuvettePlat", "Activite", "FeuGrille" } do -- FeuGrille : elle est encore au-dessus du feu de camp
	player:GetAttributeChangedSignal(attribut):Connect(function()
		rangee.Visible = player:GetAttribute("BuvettePlat") ~= nil and player:GetAttribute("Activite") == nil and player:GetAttribute("FeuGrille") == nil
	end)
end

Voisin.proposer(Buvettes.PROCHE, function(joueur)
	local plat = player:GetAttribute("BuvettePlat")
	if not plat or player:GetAttribute("FeuGrille") or joueur:GetAttribute("FeuGrille") or joueur:GetAttribute("Activite") then
		return nil, nil
	elseif joueur:GetAttribute("BuvettePlat") then
		return "Trinquer", function()
			Liaison.envoyer("BuvetteTrinquer")
		end
	end
	return `Offrir {PLATS[plat].ta}`, function()
		Liaison.envoyer("BuvetteOffrir", joueur)
	end
end)

local function corpsDe(joueur: Player): BasePart?
	return joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

Liaison.ecouter("BuvetteOffre", function(texte)
	Sons.jouer("message")
	Demande.poser(texte, {
		{ texte = "Accepter", action = function()
			Liaison.envoyer("BuvetteReponse", true)
		end },
		{ texte = "Refuser", action = function()
			Liaison.envoyer("BuvetteReponse", false)
		end },
	}, Buvettes.REPONSE)
end)

-- 6. Ce que tout le monde voit autour : miettes, étincelles, « Tchin ! »
local function emettre(joueur: Player, gerbe: string, nombre: number)
	local objet = joueur.Character and joueur.Character:FindFirstChildOfClass("Tool")
	local emetteur = objet and objet:FindFirstChild(gerbe, true)
	if emetteur then
		(emetteur :: ParticleEmitter):Emit(nombre)
	end
end

Liaison.ecouter("BuvetteBouchee", function(joueur)
	local corps = joueur and corpsDe(joueur)
	if corps then
		emettre(joueur, "Miettes", 8)
		Sons.jouer("croquer", corps)
	end
end)

Liaison.ecouter("BuvetteTchin", function(a, b)
	local ca, cb = a and corpsDe(a), b and corpsDe(b)
	if not ca or not cb or Anim.loin(ca.Position, PRES) then
		return
	end
	-- On se tourne l'un vers l'autre, sauf si on marche ou si on est assis.
	local moi, lui = if a == player then ca else cb, if a == player then cb else ca
	local humanoid = (a == player or b == player) and moi.Parent:FindFirstChildOfClass("Humanoid")
	local vers = Vector3.new(lui.Position.X, moi.Position.Y, lui.Position.Z)
	if humanoid and not humanoid.Sit and humanoid.MoveDirection.Magnitude == 0 and (vers - moi.Position).Magnitude > 1 then
		moi.CFrame = CFrame.lookAt(moi.Position, vers)
	end
	task.wait(0.5) -- les deux bras se rejoignent
	emettre(a, "Etincelles", 8)
	emettre(b, "Etincelles", 8)
	Sons.jouer("trinquer", ca)
	local point = creer("Part", Workspace, {
		Position = (ca.Position + cb.Position) / 2 + Vector3.new(0, 4, 0),
		Size = Vector3.one,
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	})
	local bulle = creer("BillboardGui", point, { Size = UDim2.fromOffset(200, 60), MaxDistance = PRES, AlwaysOnTop = true })
	Interface.titre(bulle, "Tchin !", { Size = UDim2.fromScale(1, 1), TextSize = 34 })
	task.wait(1.5)
	point:Destroy()
end)

return nil

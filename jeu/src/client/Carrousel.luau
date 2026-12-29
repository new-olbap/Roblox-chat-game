-- Carrousel : chacun choisit son cheval, les chevaux galopent, et on attrape des anneaux avec les autres.
-- Rythme, noms et réglages : commun/Carrousel.luau. Le serveur juge chaque anneau (src/serveur/Carrousel.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Regles = require(ReplicatedStorage.Commun.Carrousel)
local Anim = require(script.Parent.Anim)
local Demande = require(script.Parent.Demande)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Maneges = require(script.Parent.Maneges)
local Sons = require(script.Parent.Sons)

local player = Players.LocalPlayer
local carrousel = Workspace.Carte.Attractions.Carrousel
local centre = carrousel.Centre :: BasePart
local OR = Color3.fromRGB(255, 190, 80)

-- 1. Qui monte quel cheval, et qui joue aux anneaux. Relu à chaque image : ce ne sont que quelques attributs.
local cavaliers: { [number]: Player } = {}
local joueurs = 0
local function relire()
	table.clear(cavaliers)
	joueurs = 0
	for _, autre in Players:GetPlayers() do
		local cheval = autre:GetAttribute("CarrouselCheval") :: number?
		if cheval then
			cavaliers[cheval] = autre
			joueurs += if autre:GetAttribute("CarrouselJeu") then 1 else 0
		end
	end
end

-- Force de l'illumination, de 0 à 1.
local function chaleur(maintenant: number): number
	return Regles.eclat(maintenant - (carrousel:GetAttribute("Lumiere") or 0) :: number)
end

-- 2. Un anneau par cheval : il arrive de loin, se resserre, et le museau passe dedans juste au bon moment.
local MUSEAU = Vector3.new(0, 1.9, -4.6) -- vu du siège
type Anneau = {
	modele: Model,
	groupe: Anim.Groupe,
	gerbe: ParticleEmitter,
	fini: number, -- le dernier numéro auquel ce cavalier a répondu
	prisA: number, -- quand il a attrapé le dernier
	bons: number?,
}
local anneaux: { Anneau } = {}
local numeros: { [Instance]: number } = {}
local modele = carrousel.AnneauCarrousel
for i in Regles.CHEVAUX do
	local cheval = carrousel.Cabines["Cheval" .. i]
	local copie = modele:Clone()
	local point = Interface.creer("Attachment", cheval:FindFirstChildOfClass("Seat"), { Position = MUSEAU })
	numeros[cheval] = i
	anneaux[i] = {
		modele = copie,
		groupe = Anim.groupe(copie, copie.Pivot.CFrame),
		gerbe = Interface.creer("ParticleEmitter", point, {
			Enabled = false,
			Color = ColorSequence.new(OR),
			LightEmission = 1,
			Brightness = 2,
			Size = NumberSequence.new(1.2, 0),
			Lifetime = NumberRange.new(0.5, 0.9),
			Speed = NumberRange.new(7, 12),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 3,
			Acceleration = Vector3.new(0, -8, 0),
		}),
		fini = 0,
		prisA = 0,
	}
end
modele.Parent = nil -- ses copies suffisent, et elles ne sont dans la fête que le temps d'arriver

local function eclater(a: Anneau, maintenant: number)
	a.prisA = maintenant
	if not Anim.reduites() then
		a.gerbe:Emit(16)
	end
end

local function placerAnneau(i: number, assise: CFrame, maintenant: number, simple: boolean)
	local a, cavalier = anneaux[i], cavaliers[i]
	local numero, ecart = Regles.anneau(maintenant)
	local bons = cavalier and cavalier:GetAttribute("CarrouselAnneaux") :: number?
	if bons and a.bons and bons > a.bons and cavalier ~= player then -- un voisin vient d'en attraper un
		a.fini = numero
		eclater(a, maintenant)
	end
	a.bons = bons

	local pris = maintenant - a.prisA
	local vu = cavalier ~= nil
		and cavalier:GetAttribute("CarrouselJeu") == true
		and (pris < 0.25 or a.fini ~= numero and ecart >= -Regles.APPROCHE and ecart <= Regles.REUSSI)
	local chaud = chaleur(maintenant)
	a.modele.Parent = if vu or chaud > 0 then carrousel else nil
	if vu then
		local loin = math.clamp(-ecart / Regles.APPROCHE, 0, 1)
		local avant = Vector3.new(0, 0, if simple then 0 else -8 * loin)
		Anim.placer(a.groupe, assise * CFrame.new(MUSEAU + avant), if pris < 0.25 then 1 + pris * 4 else 1 + 0.8 * loin)
	elseif chaud > 0 then -- tout s'illumine : chaque cheval, même sans cavalier, traverse des anneaux de lumière
		local part = if simple then 0.5 else Anim.cycle(maintenant + i / 6, 2)
		local avant = Vector3.new(0, 0, 8 * part)
		Anim.placer(a.groupe, assise * CFrame.new(MUSEAU + avant), math.max(1.4 * chaud * math.sin(part * math.pi), 0.05))
	end
end

-- 3. Le manège : la même vague de galop pour tout le monde, calculée sur l'heure du serveur.
Maneges.ajouter(carrousel, function(maintenant)
	relire()
	return Regles.angle(maintenant)
end, function(cabine, tour, maintenant, simple)
	local i = numeros[cabine.modele]
	local cadre = if simple then tour else CFrame.new(0, Regles.hauteur(i, maintenant), 0) * tour
	placerAnneau(i, cadre * cabine.sieges[1].cf, maintenant, simple)
	return cadre
end)

-- 4. Les lumières tournent autour du toit. Quand assez de cavaliers réussissent ensemble, elles deviennent chaudes et dorées.
local ampoules: { { part: BasePart, rang: number, couleur: Color3, eteinte: Color3, allumee: Color3 } } = {}
for _, objet in carrousel.Tourne:GetDescendants() do
	if objet:IsA("BasePart") and objet.Name:match("^Ampoule") then
		local p = centre.CFrame:PointToObjectSpace(objet.Position)
		table.insert(ampoules, {
			part = objet,
			rang = math.atan2(p.X, p.Z) / Anim.TOUR * 2, -- deux crêtes de lumière, face à face
			couleur = objet.Color,
			eteinte = objet.Color:Lerp(Color3.new(0, 0, 0), 0.75),
			allumee = objet.Color:Lerp(Color3.new(1, 1, 1), 0.35),
		})
	end
end
local lampe = carrousel:FindFirstChildWhichIsA("PointLight", true) :: PointLight
local couleurLampe, forceLampe = lampe.Color, lampe.Brightness

-- Chaque ampoule monte et descend en douceur en 3 s : bien moins d'un éclat par seconde.
Anim.ajouter(centre.Position, function(maintenant, simple)
	local chaud = chaleur(maintenant)
	for _, a in ampoules do
		local vague = (1 + math.cos((Anim.cycle(maintenant, 3) - a.rang) * Anim.TOUR)) / 2
		local couleur = if simple then a.couleur else a.eteinte:Lerp(a.allumee, vague * vague)
		a.part.Color = couleur:Lerp(OR, chaud * (if simple then 1 else 0.5 + 0.5 * vague))
	end
	lampe.Color = couleurLampe:Lerp(OR, chaud)
	lampe.Brightness = forceLampe * (1 + 1.5 * chaud)
end, { lente = true, deLoin = true })

carrousel:GetAttributeChangedSignal("Lumiere"):Connect(function()
	if Anim.loin(centre.Position) then
		return
	end
	Sons.jouer("fanfare", centre)
	for _, a in if Anim.reduites() then {} else anneaux do
		a.gerbe:Emit(16)
	end
end)

-- 5. Choisir son cheval. Le serveur a le dernier mot ; la fenêtre ne se ferme qu'une fois assis.
local fenetre = Interface.fenetre("Choisis ton cheval")
local hasard = Interface.bouton(fenetre.corps, "", true, function()
	Liaison.envoyer("CarrouselMonter", 0)
end, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 56) })
local grille = Interface.creer("Frame", fenetre.corps, {
	LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
})
Interface.creer("UIGridLayout", grille, {
	CellSize = UDim2.new(0.5, -5, 0, 60),
	CellPadding = UDim2.fromOffset(10, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
})
local cases: { TextButton } = {}
for i, fiche in Regles.CHEVAUX do
	local case = Interface.bouton(grille, "", false, function()
		Liaison.envoyer("CarrouselMonter", i)
	end, {
		LayoutOrder = i,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local marge = case:FindFirstChildOfClass("UIPadding") :: UIPadding
	marge.PaddingLeft = UDim.new(0, 44)
	local pastille = Interface.creer("Frame", case, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, -22, 0.5, 0),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = Color3.fromHex(fiche.robe),
		BorderSizePixel = 0,
	})
	Interface.creer("UICorner", pastille, { CornerRadius = UDim.new(0.5, 0) })
	cases[i] = case
end

local function ecrireChevaux()
	hasard.Text = if next(cavaliers) then "Un cheval au hasard à côté de quelqu'un" else "Un cheval au hasard"
	for i, case in cases do
		local cavalier = cavaliers[i]
		case.Text = `{Regles.CHEVAUX[i].nom}\n{if cavalier then cavalier.DisplayName else "Libre"}`
		case.BackgroundTransparency = if cavalier then 0.7 else 0
	end
end
Anim.ajouter(centre.Position, function()
	if fenetre.ouverte() then
		ecrireChevaux()
	end
end, { lente = true })
Liaison.ecouter("CarrouselChoix", function()
	ecrireChevaux()
	fenetre.ouvrir()
end)

-- 6. L'écran du cavalier : jouer s'il veut, attraper, et compter ensemble.
local MOTS = { parfait = "Parfait !", reussi = "Réussi !", tot = "Trop tôt !", tard = "Trop tard !" }
local bandeau = Interface.bandeau(10)
local verdict = Interface.titre(Interface.bas, "", {
	LayoutOrder = 9,
	TextSize = 38,
	AutomaticSize = Enum.AutomaticSize.XY,
	Visible = false,
})
local grossir = Interface.creer("UIScale", verdict)
local verdictA = 0

local function monCheval(): number?
	return player:GetAttribute("CarrouselCheval") :: number?
end

local function attraper()
	local cheval, maintenant = monCheval(), Workspace:GetServerTimeNow()
	local numero, ecart = Regles.anneau(maintenant)
	local note = Regles.juger(ecart)
	if not cheval or not player:GetAttribute("CarrouselJeu") or not note or anneaux[cheval].fini == numero then
		return
	end
	Liaison.envoyer("CarrouselAnneau", maintenant)
	anneaux[cheval].fini = numero
	local gagne = math.abs(ecart) <= Regles.REUSSI
	if gagne then
		eclater(anneaux[cheval], maintenant)
	end
	Sons.jouer(if gagne then "anneau" else "refus")
	verdict.Text = (MOTS :: any)[note]
	verdict.TextTransparency = if gagne then 0 else 0.3
	verdictA = maintenant
end

local rangee = Interface.rangee(10)
local jouer = Interface.bouton(rangee, "Jouer aux anneaux", true, function()
	Liaison.envoyer("CarrouselJouer", true)
	Interface.afficher("Appuie quand le cercle\ntouche le bouton !", true)
end, { LayoutOrder = 1, Size = UDim2.fromOffset(190, 52) })
-- Un bouton agit quand on le relâche : trop tard pour viser juste. On écoute donc l'appui, et la croix de la manette, elle, agit tout de suite.
local gros = Interface.bouton(rangee, "", true, function()
	if Interface.manette() then
		attraper()
	end
end, { LayoutOrder = 2, Size = UDim2.fromOffset(190, 64), TextSize = 20 })
local arreter = Interface.bouton(rangee, "Arrêter", false, function()
	Liaison.envoyer("CarrouselJouer", false)
end, { LayoutOrder = 3, Size = UDim2.fromOffset(96, 64) })
gros.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		attraper()
	end
end)
-- N'importe où sur l'écran, ou E, ou X. Pas Espace ni A : ce sont les touches du saut, et sauter fait descendre.
UserInputService.InputBegan:Connect(function(input, pris)
	if
		not pris
		and (
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.E
			or input.KeyCode == Enum.KeyCode.ButtonX
		)
	then
		attraper()
	end
end)

-- Le cercle se resserre avec l'anneau et touche le bouton au bon moment.
local cercle = Interface.creer("Frame", gros, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1,
	ZIndex = 3,
})
local coin = Interface.creer("UICorner", cercle)
local trait = Interface.creer("UIStroke", cercle, { Thickness = 5 })

-- Le tour finit : on demande sans presser. Sans réponse, on reste.
local retirer: (() -> ())? = nil
local function finQuestion()
	if retirer then
		retirer()
		retirer = nil
	end
end
local function demander(duree: number)
	retirer = Demande.poser("Encore un tour ?", {
		{ texte = "Encore un tour", action = finQuestion },
		{
			texte = "Descendre",
			action = function()
				local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					humanoid:ChangeState(Enum.HumanoidStateType.Jumping) -- comme un saut : le siège lâche, puis le quai
				end
			end,
		},
	}, duree)
end

local roulait: boolean? = nil -- le manège roulait-il à l'image d'avant ? Rien : on vient de monter
Anim.ajouter(centre.Position, function(maintenant, simple)
	local cheval = monCheval()
	if not cheval then
		return
	end
	local depuis = Regles.depuis(maintenant)
	local roule = depuis < Regles.TOUR
	if roulait and not roule then
		demander(Regles.DUREE - depuis)
	elseif roulait == false and roule then
		finQuestion()
		Sons.jouer("depart")
	end
	roulait = roule

	local joue = player:GetAttribute("CarrouselJeu") == true
	local numero, ecart = Regles.anneau(maintenant)
	local arrive = ecart >= -Regles.APPROCHE and ecart <= Regles.REUSSI and anneaux[cheval].fini ~= numero
	rangee.Visible = retirer == nil
	jouer.Visible, gros.Visible, arreter.Visible = not joue, joue, joue
	gros.BackgroundColor3 = Interface.couleur(if arrive then "fort" else "doux")
	if ecart >= -Regles.APPROCHE and ecart < 1 then
		gros.Text = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then "Attraper ! (E)" else "Attraper !"
	else
		gros.Text = `Anneau dans {math.ceil(Regles.prochain(maintenant))} s`
	end
	cercle.Visible = arrive
	if arrive then
		local loin = 60 * math.max(-ecart / Regles.APPROCHE, 0) -- pixels entre le cercle et le bouton
		cercle.Size = UDim2.new(1, 2 * loin, 1, 2 * loin)
		coin.CornerRadius = UDim.new(0, 24 + loin)
		trait.Color = Interface.couleur(if math.abs(ecart) <= Regles.REUSSI then "texte" else "jaune")
	end

	local t = maintenant - verdictA
	verdict.Visible = t < 1
	grossir.Scale = if simple then 1 else 1 + 2 * math.max(0.2 - t, 0)

	local texte = ""
	if chaleur(maintenant) > 0 then
		texte = "Bravo, tout s'illumine !"
	elseif not roule then
		texte = `Départ dans {math.ceil(Regles.DUREE - depuis)} s`
	elseif joue and joueurs == 1 then
		texte = "À deux, vous pouvez\nilluminer le carrousel !" -- coupé ici : sinon le « ! » passe seul à la ligne
	elseif joueurs > 0 then
		texte = `Ensemble : {math.min(carrousel:GetAttribute("Ensemble") or 0, Regles.ENSEMBLE)} / {Regles.ENSEMBLE}`
		if joue then
			texte ..= `\nToi : {math.min(player:GetAttribute("CarrouselAnneaux") or 0, Regles.MINIMUM)} / {Regles.MINIMUM}`
		end
	end
	bandeau.Text = texte
	bandeau.Visible = texte ~= ""
end)

-- Monter ou descendre, de n'importe quelle façon : sauter, mourir, réapparaître.
local invite = carrousel.Quai:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
player:GetAttributeChangedSignal("CarrouselCheval"):Connect(function()
	local assis = monCheval() ~= nil
	invite.Enabled = not assis -- les chevaux passent tout près du quai : l'invite clignoterait à chaque tour
	roulait = nil
	finQuestion()
	if assis then
		fenetre.fermer()
	else
		rangee.Visible, verdict.Visible, bandeau.Visible = false, false, false
	end
end)

return nil

-- Stand de tir. Pour tous ceux qui sont près : les cibles, les carabines, les bouchons, la fête. Pour le tireur : la visée et son écran.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Tir = require(ReplicatedStorage.Commun.Tir)
local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Poste = require(script.Parent.Poste)
local Sons = require(script.Parent.Sons)
local player = Players.LocalPlayer
local stand = Workspace.Carte.StandTir

local CHAMP = 34 -- degrés : assez étroit pour que les cibles soient grandes sur un téléphone
local COUCHEE = math.rad(88)
local VOL = 0.12 -- s de vol du bouchon
local CADENCE = 0.22 -- s entre deux tirs, un peu plus que ce que le serveur exige
local EPAULE = Vector3.new(-0.55, -0.6, 1.25) -- de la tête du tireur à sa carabine
local JAMAIS = math.huge

-- 1. Ce que tout le monde voit. Tout se mesure depuis le milieu de la ligne : le tireur est vers -Z, les cibles vers +Z.
type Cible = { groupe: Anim.Groupe, heure: number, duree: number, place: number, glisse: number, tombee: number, couchee: boolean }
type Ligne = {
	modele: any,
	rang: number,
	centre: CFrame,
	cibles: { Cible },
	carabine: Anim.Groupe,
	repos: CFrame, -- posée sur le comptoir
	epaule: Vector3, -- où elle va quand on la prend
	tenue: number, -- 0 : posée, 1 : à l'épaule
	but: Vector3, -- ce qu'on vise
	visee: Vector3, -- pareil, en douceur
	bouchon: Part,
	tir: number, -- l'heure du dernier tir, d'où il part et où il va
	depuis: Vector3,
	vers: Vector3,
	cloche: Anim.Groupe,
	confettis: { ParticleEmitter },
	fete: number,
	vue: number,
}
local lignes: { [string]: Ligne } = {}
local moi: Ligne? = nil -- la ligne où je tire

local function preparer(modele: any, rang: number): Ligne
	local centre = modele.Centre.CFrame
	local l: Ligne = {
		modele = modele,
		rang = rang,
		centre = centre,
		cibles = {},
		carabine = Anim.groupe(modele.Carabine, modele.Carabine.Pivot.CFrame),
		repos = centre:ToObjectSpace(modele.Carabine.Pivot.CFrame),
		epaule = Vector3.zero,
		tenue = 0,
		but = Vector3.new(0, 7, Tir.FOND),
		visee = Vector3.new(0, 7, Tir.FOND),
		bouchon = Interface.creer("Part", modele, {
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.55, 0.4, 0.4),
			Color = Color3.fromRGB(255, 233, 199),
			Transparency = 1,
		}),
		tir = -JAMAIS,
		depuis = Vector3.zero,
		vers = Vector3.zero,
		cloche = Anim.groupe(modele.Cloche, modele.Cloche.Pivot.CFrame),
		confettis = {},
		fete = -JAMAIS,
		vue = 0,
	}
	for k in Tir.CIBLES do
		local x, y = Tir.place(k)
		local groupe = Anim.groupe(modele.Cibles["Cible" .. k], centre * CFrame.new(x, y, Tir.FOND))
		l.cibles[k] = { groupe = groupe, heure = 0, duree = 1, place = k, glisse = 0, tombee = JAMAIS, couchee = false }
	end
	for i, nom in { "rose", "jaune", "cyan", "violet" } do -- 60 confettis en tout, devant le tireur
		local point = Interface.creer("Attachment", modele.Centre, { Position = Vector3.new(i * 2 - 5, 11, 4) })
		l.confettis[i] = Interface.creer("ParticleEmitter", point, {
			Enabled = false,
			Color = ColorSequence.new(Interface.couleur(nom)),
			LightEmission = 0.4,
			Size = NumberSequence.new(0.35),
			Lifetime = NumberRange.new(2, 3),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -7, 0),
			Drag = 1,
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-240, 240),
		})
	end
	return l
end

-- Où est le milieu de la cible quand elle est debout. Touchée, elle ne glisse plus.
local function milieu(c: Cible, t: number): Vector3
	local x, y = Tir.place(c.place)
	local k = math.clamp((math.min(t, c.tombee) - c.heure) / c.duree, 0, 1)
	return Vector3.new(x + c.glisse * k * k * (3 - 2 * k), y + Tir.CENTRE, Tir.FOND)
end

-- 0 : debout. Elle se lève avec un rebond, et bascule avec un rebond si on la touche ; sinon elle se recouche sagement.
local function pencher(c: Cible, t: number, simple: boolean): number
	local chute, e = t - c.tombee, t - c.heure
	if chute > 1 then
		return COUCHEE
	elseif chute > 0 then
		local k = math.min(chute / 0.13, 1)
		local rebond = if simple or k < 1 then 0 else 0.35 * math.abs(math.sin((chute - 0.13) * 14)) * math.exp(-7 * (chute - 0.13))
		return COUCHEE * (k * k - rebond)
	elseif e < 0 then
		return COUCHEE
	elseif e > c.duree then
		return COUCHEE * math.min((e - c.duree) / 0.18, 1)
	end
	return COUCHEE * (if simple then math.max(1 - e / 0.12, 0) else math.exp(-13 * e) * math.cos(20 * e))
end

local function animer(l: Ligne, t: number, simple: boolean)
	local pas = math.min(t - l.vue, 0.1)
	l.vue = t
	local debut = l.modele:GetAttribute("Depart") or 0
	local tireur = Players:GetPlayerByUserId(l.modele:GetAttribute("Tireur") or 0)

	-- Les cibles. Hors d'une manche, elles se montrent : toutes ensemble à celui qui attend le départ, sinon chacune son tour.
	local attend = tireur ~= nil and t < debut - 1
	local joue = tireur ~= nil and not attend and t < debut + Tir.DUREE + 1
	for k, c in l.cibles do
		if not joue then
			c.place, c.glisse, c.tombee = k, 0, JAMAIS
			if attend or simple then
				c.heure, c.duree = if attend then debut - 101 else t - 50, 100
			else
				local decalage = k * 1.3 + l.rang * 0.7
				c.heure, c.duree = math.floor((t - decalage) / 7.8) * 7.8 + decalage, 2.4
			end
		end
		-- Celui qui tire ne voit debout que ses cibles : sinon, il viserait celles d'à côté.
		local angle = if moi and moi ~= l then COUCHEE else pencher(c, t, simple)
		if angle ~= COUCHEE or not c.couchee then
			c.couchee = angle == COUCHEE
			Anim.placer(c.groupe, l.centre * CFrame.new(milieu(c, t) - Vector3.new(0, Tir.CENTRE, 0)) * CFrame.Angles(angle, 0, 0))
		end
	end

	-- La carabine monte à l'épaule du tireur, suit ce qu'il vise et recule un instant à chaque tir.
	local tete = tireur and tireur.Character and tireur.Character:FindFirstChild("Head") :: BasePart?
	if tete then
		l.epaule = l.centre:PointToObjectSpace(tete.Position) + EPAULE
	end
	if tete or l.tenue > 0 then
		l.tenue = math.clamp(l.tenue + (if tete then pas else -pas) / 0.3, 0, 1)
		l.visee = l.visee:Lerp(l.but, 1 - math.exp(-25 * pas))
		local recul = if simple then 0 else math.clamp(1 - (t - l.tir) / 0.1, 0, 1)
		local prise = CFrame.lookAt(l.epaule, l.visee) * CFrame.new(0, 0.05 * recul, 0.35 * recul) * CFrame.Angles(0.12 * recul, 0, 0)
		Anim.placer(l.carabine, l.centre * l.repos:Lerp(prise, l.tenue))
	end
	local vol = (t - l.tir) / VOL
	l.bouchon.Transparency = if vol < 1 then 0 else 1
	if vol < 1 then
		Anim.poser(l.bouchon, CFrame.lookAt(l.depuis:Lerp(l.vers, vol), l.vers + (l.vers - l.depuis)) * CFrame.Angles(0, math.pi / 2, 0))
	end

	local e = t - l.fete
	if e < 5 then
		local angle = if simple then 0 else 0.7 * math.exp(-0.8 * e) * math.sin(e * 8)
		Anim.placer(l.cloche, l.cloche.pivot * CFrame.Angles(0, 0, angle))
	end
end

for rang, modele in stand.Lignes:GetChildren() do
	local l = preparer(modele, rang)
	lignes[modele.Name] = l
	Anim.ajouter(l.centre * Vector3.new(0, 7, 6), function(t, simple)
		animer(l, t, simple)
	end)
end

Liaison.ecouter("TirLever", function(noms, cible, place, heure, duree, glisse)
	for _, nom in noms do
		local c = lignes[nom].cibles[cible]
		c.place, c.heure, c.duree, c.glisse, c.tombee = place, heure, duree, glisse, JAMAIS
	end
end)

-- Le bouchon part ; la cible touchée bascule quand il arrive. « piece » : d'où vient le son, rien si c'est mon tir.
local function tirer(l: Ligne, cible: number, but: Vector3, piece: BasePart?)
	local t = Workspace:GetServerTimeNow()
	l.tir, l.but, l.depuis, l.vers = t, but, l.modele.Carabine.Pivot.Bouche.WorldPosition, l.centre * but
	Sons.jouer("bouchon", piece)
	if cible ~= 0 then
		l.cibles[cible].tombee = t + VOL
		task.delay(VOL, Sons.jouer, if Tir.CIBLES[cible].points > 0 then "touche" else "piege", piece)
	end
end

-- Quelqu'un a gagné : sa cloche sonne, et l'enseigne bat une fois par seconde pendant 4 s.
local neons: { [BasePart]: Color3 } = {}
for _, objet in stand.Enseigne:GetDescendants() do
	if objet:IsA("BasePart") and objet.Material == Enum.Material.Neon then
		neons[objet] = objet.Color
	end
end
local fete = -JAMAIS
Anim.ajouter(stand.Ecran.Position, function(t, simple)
	local e = t - fete
	if e < 4.2 then
		for piece, couleur in neons do
			piece.Color = if e < 4 and not simple then couleur:Lerp(Color3.new(), 0.4 - 0.4 * math.cos(e * Anim.TOUR)) else couleur
		end
	end
end, { lente = true })

Liaison.ecouter("TirFete", function(nom)
	local l = lignes[nom]
	fete = Workspace:GetServerTimeNow()
	l.fete = fete
	Sons.jouer("cloche", l.modele.Cloche.Pivot)
	Sons.jouer("confettis", l.modele.Cloche.Pivot)
	if not Anim.reduites() and not Anim.loin(l.centre.Position) then
		for _, gerbe in l.confettis do
			gerbe:Emit(15)
		end
	end
end)

-- 2. L'écran du tireur. Les places à l'écran sont en pixels sous la barre du haut, comme AbsolutePosition et InputObject.Position.
local depart = 0 -- quand part ma manche
local viseur = Vector2.zero
local dernier = 0 -- mon dernier tir

local bandeau = Interface.bandeau(10)
local attente = Interface.rangee(10)
Interface.bouton(attente, "Commencer", true, function()
	Liaison.envoyer("TirCommencer")
end)
local gros = Interface.titre(Interface.gui, "", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromOffset(400, 100),
	TextSize = 80,
	Visible = false,
})

local function rond(parent: Instance, taille: number, trait: number, couleur: string): Frame
	local cadre = Interface.creer("Frame", parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(taille, taille),
		BackgroundTransparency = 1,
	})
	Interface.creer("UICorner", cadre, { CornerRadius = UDim.new(0.5, 0) })
	Interface.creer("UIStroke", cadre, { Color = Interface.couleur(couleur), Thickness = trait })
	return cadre
end
-- Un anneau clair sur un anneau sombre : le réticule se voit sur toutes les couleurs. Il jaunit quand une cible est dessous.
local reticule = rond(Interface.gui, 40, 7, "nuit")
reticule.ZIndex = 4
reticule.Visible = false
local anneau = rond(reticule, 36, 3, "texte")
rond(reticule, 2, 3, "nuit")

-- Le gros bouton du pouce droit. Il tire dès l'appui, pas au relâchement : c'est un jeu de vitesse.
local gachette = Interface.creer("TextButton", Interface.gui, {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -24),
	Size = UDim2.fromOffset(116, 116),
	BackgroundColor3 = Interface.couleur("fort"),
	Text = "",
	TextSize = 18,
	Visible = false,
})
Interface.creer("UISizeConstraint", gachette, { MinSize = Vector2.new(96, 96) })
Interface.entourer(gachette, { coin = 58, bord = "texte", trait = 5, ombres = {} })
Interface.titre(gachette, "TIR", { Size = UDim2.fromScale(1, 1), TextSize = 34 })

-- Une étiquette par cible : ce qu'elle vaut pendant l'attente, puis ce qu'elle vient de rapporter.
local etiquettes: { { texte: TextLabel, depuis: number, point: Vector3 } } = {}
for k in Tir.CIBLES do
	local texte = Interface.titre(Interface.gui, "", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(120, 40),
		TextSize = 30,
		Visible = false,
		ZIndex = 3,
	})
	etiquettes[k] = { texte = texte, depuis = -JAMAIS, point = Vector3.zero }
end
local function signe(points: number): string
	return if points > 0 then `+{points}` else tostring(points)
end

-- La fin : trois nombres, une phrase, et rejouer. Plus étroite que les autres fenêtres : « Quitter » reste libre à côté.
local fin = Interface.fenetre("Fin de la partie", nil, Poste.quitter)
;(fin.cadre:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint).MaxSize = Vector2.new(420, 300)
local cases = Interface.creer("Frame", fin.corps, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 78), BackgroundTransparency = 1 })
local nombres: { [string]: TextLabel } = {}
for i, nom in { "Score", "Record", "Tickets" } do
	local case = Interface.creer("Frame", cases, {
		Position = UDim2.fromScale((i - 1) / 3, 0),
		Size = UDim2.fromScale(1 / 3, 1),
		BackgroundTransparency = 1,
	})
	Interface.texte(case, nom, { Size = UDim2.new(1, 0, 0, 24) })
	nombres[nom] = Interface.titre(case, "", { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 52), TextSize = 38 })
end
local phrase = Interface.texte(fin.corps, "", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 46) }) -- tout tient sans défiler sur le plus petit téléphone
Interface.bouton(fin.pied, `Rejouer ({Tir.PRIX} pièces)`, true, function()
	Liaison.envoyer("TirRejouer")
end, { LayoutOrder = 1, Size = UDim2.fromOffset(210, 48) })
Interface.bouton(fin.pied, "Quitter", false, Poste.quitter, { LayoutOrder = 2, Size = UDim2.fromOffset(120, 48) })

Liaison.ecouter("TirFin", function(score, tickets, record, duel)
	local manche = depart
	nombres.Score.Text, nombres.Record.Text, nombres.Tickets.Text = tostring(score), tostring(math.max(score, record)), `+{tickets}`
	phrase.Text = (duel or if score > record then "Nouveau record !" else "Plus tu tires vite, plus ça rapporte.")
		.. `\nTa place est gardée {Tir.GARDE} secondes.`
	task.delay(0.9, function() -- le temps de voir les confettis, et qu'un tir de trop n'appuie pas sur « Rejouer »
		if moi and depart == manche then
			fin.ouvrir()
		end
	end)
end)

-- 3. Viser et tirer
local function enJeu(t: number): boolean
	return moi ~= nil and t >= depart and t <= depart + Tir.DUREE
end

local function ecran(point: Vector3): Vector2
	local p = (Workspace.CurrentCamera :: Camera):WorldToScreenPoint(point)
	return Vector2.new(p.X, p.Y)
end

-- La cible sous ce point de l'écran (0 : aucune), et où ira le bouchon. L'aide élargit les bonnes cibles, jamais le piège.
local function sous(l: Ligne, p: Vector2, aide: number, t: number): (number, Vector3)
	local camera = Workspace.CurrentCamera :: Camera
	local cible, ecart, but = 0, 1, Vector3.zero
	for k, c in l.cibles do
		if t >= c.heure + 0.1 and t <= c.heure + c.duree and t < c.tombee then
			local ici = milieu(c, t)
			local centre = ecran(l.centre * ici)
			local rayon = (ecran(l.centre * ici + camera.CFrame.RightVector * Tir.CIBLES[k].rayon) - centre).Magnitude
			local e = (p - centre).Magnitude / (rayon * (if Tir.CIBLES[k].points > 0 then aide else 1))
			if e < ecart then
				cible, ecart, but = k, e, ici
			end
		end
	end
	if cible == 0 then
		local regard = camera:ScreenPointToRay(p.X, p.Y)
		local oeil, sens = l.centre:PointToObjectSpace(regard.Origin), l.centre:VectorToObjectSpace(regard.Direction)
		but = oeil + sens * ((Tir.FOND - oeil.Z) / sens.Z)
	end
	return cible, but
end

local function appuyer(aide: number)
	local l, t = moi, Workspace:GetServerTimeNow()
	if not l or not enJeu(t) or t < dernier + CADENCE then
		return
	end
	dernier = t
	local cible, but = sous(l, viseur, aide, t)
	tirer(l, cible, but)
	Liaison.envoyer("TirTirer", cible, t, but.X, but.Y)
end
gachette.InputBegan:Connect(function(entree)
	if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
		appuyer(Tir.AIDE)
	end
end)

local function deplacer(vers: Vector2)
	local taille = Interface.gui.AbsoluteSize
	viseur = Vector2.new(math.clamp(vers.X, 0, taille.X), math.clamp(vers.Y, 0, taille.Y))
end

local doigt: InputObject? = nil -- le doigt qui fait glisser le réticule
local origine, glisse = Vector2.zero, false
local sticks: { [Enum.KeyCode]: Vector2 } = {}

Interface.ecouter(function(entree, prise)
	local l, t = moi, Workspace:GetServerTimeNow()
	local place, touche = Vector2.new(entree.Position.X, entree.Position.Y), entree.KeyCode
	local saut = touche == Enum.KeyCode.ButtonA or touche == Enum.KeyCode.Space -- toujours « prises » : ce sont aussi les touches du saut
	if not l or (prise and not saut) or not enJeu(t) then
		return
	end
	if entree.UserInputType == Enum.UserInputType.MouseButton1 then
		deplacer(place)
		appuyer(1)
	elseif entree.UserInputType == Enum.UserInputType.Touch then
		if sous(l, place, Tir.AIDE, t) ~= 0 then
			deplacer(place)
			appuyer(Tir.AIDE)
		else -- dans le vide : on ne sait pas encore si le doigt va glisser ou se relever
			doigt, origine, glisse = entree, place, false
		end
	elseif touche == Enum.KeyCode.ButtonR2 or touche == Enum.KeyCode.ButtonA then
		appuyer(Tir.AIDE)
	elseif touche == Enum.KeyCode.Space then
		appuyer(1)
	end
end)
UserInputService.InputChanged:Connect(function(entree)
	local place = Vector2.new(entree.Position.X, entree.Position.Y)
	if entree.UserInputType == Enum.UserInputType.MouseMovement then
		deplacer(place)
	elseif entree == doigt and (glisse or (place - origine).Magnitude > 14) then
		deplacer(viseur + place - origine)
		origine, glisse = place, true
	elseif entree.KeyCode == Enum.KeyCode.Thumbstick1 or entree.KeyCode == Enum.KeyCode.Thumbstick2 then
		sticks[entree.KeyCode] = Vector2.new(place.X, -place.Y)
	end
end)
UserInputService.InputEnded:Connect(function(entree)
	if entree == doigt then
		doigt = nil
		if not glisse then -- un simple appui : il a tiré à côté
			deplacer(origine)
			appuyer(Tir.AIDE)
		end
	end
end)

-- 4. Chaque image, pour le tireur
-- Le meilleur des autres joueurs de ma manche.
local function rival(l: Ligne): (string?, number)
	local nom, score = nil, -1
	for _, autre in lignes do
		local m = autre.modele
		local joueur = autre ~= l and m:GetAttribute("Depart") == depart and Players:GetPlayerByUserId(m:GetAttribute("Tireur") or 0)
		if joueur and (m:GetAttribute("Score") or 0) > score then
			nom, score = joueur.DisplayName, m:GetAttribute("Score") or 0
		end
	end
	return nom, score
end

-- Quelqu'un debout devant la caméra cacherait les cibles : son corps ne se voit plus, sur cet appareil seulement.
local caches: { [Instance]: boolean } = {}
local function montrer(perso: Instance, visible: boolean)
	caches[perso] = if visible then nil else true
	for _, objet in perso:GetDescendants() do
		if objet:IsA("BasePart") or objet:IsA("Decal") then
			(objet :: any).LocalTransparencyModifier = if visible then 0 else 1
		end
	end
end
local function degager(l: Ligne)
	for _, objet in if player.Character then player.Character:GetChildren() else {} do
		if objet:IsA("Accessory") and objet.AccessoryType == Enum.AccessoryType.Back and not caches[objet] then
			montrer(objet, false) -- de grandes ailes cacheraient les cibles à celui qui les porte
		end
	end
	for _, autre in Players:GetPlayers() do
		local perso = autre ~= player and autre.Character
		local corps = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if perso and corps then
			local p = l.modele.Vue.CFrame:PointToObjectSpace(corps.Position)
			local gene = p.Z < 1 and p.Z > -10 and math.abs(p.X) < 1.5 - p.Z * 0.3
			if gene ~= (caches[perso] == true) then
				montrer(perso, not gene)
			end
		end
	end
end

local function dessiner(l: Ligne, pas: number)
	local t = Workspace:GetServerTimeNow()
	local prevu = l.modele:GetAttribute("Depart")
	if not prevu then
		return -- pas encore arrivé
	elseif prevu ~= depart then -- on vient de s'installer, de rejouer, ou quelqu'un a touché « Commencer »
		depart = prevu
		fin.fermer()
	end
	local e, jeu = t - depart, enJeu(t)
	local genre = UserInputService.PreferredInput

	attente.Visible = e < -Tir.REBOURS
	local texte = if e < -Tir.REBOURS
		then ""
		elseif e < 0 then tostring(math.ceil(-e))
		elseif e < 0.7 then "Tire !"
		elseif e > Tir.DUREE and not fin.ouverte() then "Fini !"
		else ""
	if texte ~= gros.Text then
		gros.Text, gros.Visible = texte, texte ~= ""
		if texte ~= "" then
			Sons.jouer(if e < 0 then "rebours" else "depart")
		end
	end

	local nom, score = rival(l)
	local consigne = if Interface.manette()
		then "Vise au stick, tire avec la gâchette droite. Évite le piège !"
		elseif genre == Enum.PreferredInput.Touch then "Touche les cibles, évite le piège !"
		else "Clique sur les cibles, évite le piège !"
	local suite = if nom
		then `Duel contre {nom} !`
		elseif attente.Visible then "Un adversaire peut encore arriver…"
		else "Prépare-toi…"
	bandeau.Text = if e < 0
		then consigne .. "\n" .. suite
		else `{l.modele:GetAttribute("Score")} pts · x{Tir.multiplicateur(l.modele:GetAttribute("Serie"))} · {math.ceil(Tir.DUREE - e)} s`
			.. (if nom then `\n{nom} : {score} pts` else "")
	bandeau.Visible = e <= Tir.DUREE

	reticule.Visible, gachette.Visible = jeu, jeu and genre == Enum.PreferredInput.Touch
	UserInputService.MouseIconEnabled = not jeu
	if jeu then
		local stick = (sticks[Enum.KeyCode.Thumbstick1] or Vector2.zero) + (sticks[Enum.KeyCode.Thumbstick2] or Vector2.zero)
		if stick.Magnitude > 0.15 then -- en dessous, le stick n'est pas vraiment poussé
			local frein = if sous(l, viseur, 1.8, t) ~= 0 then 0.4 else 1
			deplacer(viseur + stick * (stick.Magnitude * Interface.gui.AbsoluteSize.Y * 1.3 * frein * pas))
		end
		local cible, but = sous(l, viseur, if genre == Enum.PreferredInput.KeyboardAndMouse then 1 else Tir.AIDE, t)
		l.but = but
		reticule.Position = UDim2.fromOffset(viseur.X, viseur.Y)
		;(anneau:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = Interface.couleur(if cible ~= 0 then "jaune" else "texte")
	end

	local attend = e < -Tir.REBOURS -- ensuite, le compte à rebours passe devant
	for k, etiquette in etiquettes do
		if attend then
			etiquette.texte.Text = signe(Tir.CIBLES[k].points)
			etiquette.point = l.centre * milieu(l.cibles[k], t)
		end
		local age = t - etiquette.depuis
		etiquette.texte.Visible = attend or age < 0.8
		if etiquette.texte.Visible then
			local p = ecran(etiquette.point)
			etiquette.texte.Position = UDim2.fromOffset(p.X, p.Y - (if attend then 0 else 32 + 12 * age))
		end
	end
end

-- Les tirs de tous, jugés par le serveur. Le mien est déjà parti à l'écran : il ne manque que ses points.
Liaison.ecouter("TirCoup", function(nom, cible, x, y, points)
	local l = lignes[nom]
	if l ~= moi then
		tirer(l, cible, Vector3.new(x, y, Tir.FOND), l.modele.Carabine.Pivot)
	elseif cible ~= 0 then
		local etiquette = etiquettes[cible]
		etiquette.texte.Text = signe(points)
		etiquette.depuis, etiquette.point = Workspace:GetServerTimeNow(), l.centre * Vector3.new(x, y, Tir.FOND)
	end
end)

Poste.quand("Tir", function()
	viseur = Interface.gui.AbsoluteSize / 2
	GuiService.TouchControlsEnabled = false
	GuiService.SelectedObject = nil -- sinon R2 appuierait aussi sur le bouton choisi
	local prochain = 0
	local lien = RunService.PreRender:Connect(function(pas)
		for _, l in if moi then {} else lignes do -- le nom du tireur peut arriver un instant après « Activite »
			if l.modele:GetAttribute("Tireur") == player.UserId then
				moi = l
				Poste.camera(l.modele.Vue.CFrame, CHAMP)
			end
		end
		if moi then
			dessiner(moi, pas)
			if os.clock() > prochain then
				prochain = os.clock() + 0.2
				degager(moi)
			end
		end
	end)
	return function()
		lien:Disconnect()
		moi, depart, doigt = nil, 0, nil
		for _, objet in { bandeau, attente, gros, reticule, gachette } :: { GuiObject } do
			objet.Visible = false
		end
		gros.Text = ""
		for _, etiquette in etiquettes do
			etiquette.texte.Visible, etiquette.depuis = false, -JAMAIS
		end
		for perso in table.clone(caches) do
			montrer(perso, true)
		end
		UserInputService.MouseIconEnabled = true
	end
end)

return nil

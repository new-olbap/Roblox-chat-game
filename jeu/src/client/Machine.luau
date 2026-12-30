-- Machine à pince, côté joueur : le décor qui bouge pour tous, puis l'écran de celui qui joue.
-- Rien n'est décidé ici : la pince attrape toujours une boule, et le serveur a déjà tiré le lot.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Regles = require(ReplicatedStorage.Commun.Machine)
local Anim = require(script.Parent.Anim)
local Demande = require(script.Parent.Demande)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Poste = require(script.Parent.Poste)
local Sons = require(script.Parent.Sons)
local creer, player = Interface.creer, Players.LocalPlayer
local machine = Workspace.Carte.Machine
local FILM, TOUR = Regles.FILM, Anim.TOUR

local function place(p: { number }): Vector3
	return Vector3.new(p[1], p[2], p[3])
end
local REPOS, TRAPPE, PORTE, SORTIE = place(Regles.REPOS), place(Regles.TRAPPE), place(Regles.PORTE), place(Regles.SORTIE)
local OUVERTE, SERREE = math.rad(14), 0 -- les doigts de la pince
local LEVE = 0.38 -- la boule gagnée lève son « ? » vers la caméra
local ARGENT = Color3.fromHex("C9CEDF")

-- 1. Le décor : la pince, la boule, le manche et le bouton de chaque côté, pour tous ceux qui regardent.
type Cote = {
	modele: Model,
	centre: CFrame,
	ici: Vector3, -- où est la pince
	appuye: boolean, -- le joueur de cet appareil a appuyé : le serveur va répondre
	pas: (Cote, number, boolean) -> (),
}
local cotes: { Cote } = {}
local moi: Cote? = nil -- le côté où joue le joueur de cet appareil

local function douceur(t: number): number -- de 0 à 1, sans à-coup
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function groupe(objet: Instance): Anim.Groupe
	return Anim.groupe(objet, (objet :: any).Pivot.CFrame)
end

local function preparer(modele: any): Cote
	local centre: CFrame = modele.Centre.CFrame
	local manche, rouge, chariot, cable = groupe(modele.Levier), groupe(modele.Rouge), groupe(modele.Chariot), modele.Cable :: BasePart
	local tete, boule = groupe(modele.Pince), groupe(modele.Boule)
	local doigts = {}
	for k = 1, 3 do
		local g = groupe(modele["Doigt" .. k])
		table.insert(doigts, { groupe = g, attache = tete.pivot:ToObjectSpace(g.pivot) })
	end
	local coque, etoiles = modele.Boule.Coque:GetChildren(), modele.Boule.Etoiles:GetChildren()

	-- Le nom du lot, au-dessus de la boule ouverte : lisible par tous.
	local affiche = creer("BillboardGui", modele, {
		Name = "Lot",
		Adornee = modele.Boule.Pivot,
		Size = UDim2.fromScale(6, 1.9), -- en studs : il grandit quand on approche
		StudsOffset = Vector3.new(0, 1.8, 0),
		LightInfluence = 0,
		MaxDistance = 60,
		Enabled = false,
	})
	local rarete = Interface.titre(affiche, "", { Size = UDim2.fromScale(1, 0.5), TextScaled = true })
	local nom = Interface.titre(affiche, "", { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5), TextScaled = true })

	local c: Cote
	local pousse, vuA, vuePhase, repos = Vector3.zero, 0, "?", false
	local function montrerBoule(visible: boolean, mythique: boolean)
		for _, p in boule.pieces do
			local seVoit = visible and p.part.Name ~= "Pivot" and (mythique or not table.find(etoiles, p.part))
			p.part.Transparency = if seVoit then 0 else 1
		end
	end

	c = {
		modele = modele,
		centre = centre,
		ici = REPOS,
		appuye = false,
		pas = function(_, maintenant, simple)
			local phase = modele:GetAttribute("Phase")
			if not phase and repos then
				return -- personne : rien ne bouge
			end
			local age = maintenant - (modele:GetAttribute("Appui") or maintenant)
			local joue = phase == "film" or phase == "lot"

			-- La pince glisse vers sa place. Celle du joueur de cet appareil est déjà au bon endroit : voir « viser ».
			local temps, avant = math.clamp(maintenant - vuA, 0.001, 0.1), c.ici
			vuA = maintenant
			if modele:GetAttribute("Joueur") ~= player.UserId or phase ~= "vise" then
				c.ici = avant:Lerp(modele:GetAttribute("Pince") or REPOS, 1 - math.exp(-10 * temps))
			end
			pousse = pousse:Lerp((c.ici - avant) / (temps * Regles.VITESSE), 1 - math.exp(-15 * temps))
			local ici, y, ouverture = c.ici, Regles.HAUT, OUVERTE * 0.4
			if joue then
				ici = c.ici:Lerp(TRAPPE, douceur((age - FILM.haut) / (FILM.trou - FILM.haut)))
				y = Regles.HAUT + (Regles.BAS - Regles.HAUT) * (douceur(age / FILM.bas) - douceur((age - FILM.serre) / (FILM.haut - FILM.serre)))
				ouverture = if age < FILM.bas or age > FILM.trou
					then OUVERTE
					else OUVERTE + (SERREE - OUVERTE) * douceur((age - FILM.bas) / (FILM.serre - FILM.bas))
			end
			local balance = if simple then 0 else math.sin(maintenant * 2.2) * 0.03
			local pince = centre * CFrame.new(ici.X, y, ici.Z) * CFrame.Angles(balance - pousse.Z * 0.1, 0, balance + pousse.X * 0.1)
			Anim.placer(tete, pince)
			for _, d in doigts do
				Anim.placer(d.groupe, pince * d.attache * CFrame.Angles(ouverture, 0, 0))
			end
			Anim.placer(chariot, centre * CFrame.new(ici.X, Regles.PLAFOND, ici.Z))
			cable.Size = Vector3.new(cable.Size.X, Regles.PLAFOND - y, cable.Size.Z)
			Anim.poser(cable, centre * CFrame.new(ici.X, (Regles.PLAFOND + y) / 2, ici.Z))

			-- Le manche penche là où va la pince ; le bouton s'enfonce.
			Anim.placer(manche, manche.pivot * CFrame.Angles(math.clamp(pousse.Z, -1, 1) * 0.35, 0, math.clamp(-pousse.X, -1, 1) * 0.35))
			Anim.placer(rouge, rouge.pivot * CFrame.new(0, if c.appuye or (joue and age < 0.5) then -0.14 else 0, 0))

			-- La boule : dans la pince, puis dans le trou, puis par la porte jusque devant le joueur.
			local tenue = joue and age >= FILM.bas
			local cadre, echelle = centre * CFrame.new(SORTIE), 1
			if age < FILM.trou then
				cadre = pince * CFrame.new(0, -0.9, 0)
			elseif age < FILM.sort then
				cadre = centre * CFrame.new(TRAPPE.X, math.max(y - 0.9 - 22 * (age - FILM.trou) ^ 2, 3), TRAPPE.Z)
			else
				local t = douceur((age - FILM.sort) / (FILM.ouvre - FILM.sort))
				local chemin = PORTE:Lerp(SORTIE, t) + Vector3.new(0, 0, -math.sin(t * math.pi) * 0.8)
				local flotte = if simple or t < 1 then 0 else math.sin(maintenant * 1.8) * 0.12
				echelle = 1 + 0.35 * t
				if phase == "lot" and not simple then
					echelle += 0.5 * math.exp(-6 * math.max(age - FILM.ouvre, 0)) -- elle rebondit en s'ouvrant
				end
				-- Son « ? » regarde toujours le joueur.
				cadre = centre * CFrame.new(chemin + Vector3.new(0, flotte, 0)) * CFrame.Angles(LEVE * t, if simple then 0 else (1 - t) * TOUR, 0)
			end
			if tenue then
				Anim.placer(boule, cadre, echelle)
			end
			affiche.Enabled = phase == "lot" and (not moi or moi == c) -- pendant qu'on joue, les noms des voisins gêneraient

			local etat = `{phase} {tenue}`
			if etat ~= vuePhase then
				vuePhase = etat
				local mythique = phase == "lot" and modele:GetAttribute("Rarete") == "Mythique"
				montrerBoule(tenue, mythique)
				local couleur = if phase == "lot" then Color3.fromHex(modele:GetAttribute("Couleur") or "C9CEDF") else ARGENT
				for _, p in coque do
					(p :: BasePart).Color = couleur
				end
				rarete.Text, nom.Text = modele:GetAttribute("Rarete") or "", modele:GetAttribute("Lot") or ""
				rarete.TextColor3 = if mythique then Interface.couleur("jaune") else couleur -- noir, il ne se lirait pas la nuit
				if phase == "lot" then
					Sons.jouer("gagne", modele.Centre)
				elseif tenue then
					Sons.jouer("plop", modele.Centre)
				end
				if not phase then
					c.ici = REPOS
				end
			end
			repos = not phase and (c.ici - REPOS).Magnitude < 0.01
		end,
	}
	return c
end
for _, modele in machine.Cotes:GetChildren() do
	local c = preparer(modele)
	table.insert(cotes, c)
	c:pas(Workspace:GetServerTimeNow(), true) -- même de loin : la boule gagnée est cachée au départ
	Anim.ajouter(c.centre.Position, function(maintenant, simple)
		c:pas(maintenant, simple)
	end, { portee = 90 })
end

-- 2. Ses deux soldes, au-dessus de la machine : chacun ne voit que les siens.
local ESSAI = Config.ESSAI
local function solde(avec: "Tickets" | "Pieces"): string
	local prix, mot = if avec == "Tickets" then ESSAI.tickets else ESSAI.pieces, if avec == "Tickets" then "tickets" else "pièces"
	return `{player:GetAttribute(avec) or 0} / {prix} {mot}`
end
local tableau = creer("BillboardGui", machine, {
	Name = "Soldes",
	Adornee = machine.Centre,
	Size = UDim2.fromScale(9, 3),
	StudsOffsetWorldSpace = Vector3.new(0, 9.2, 0),
	LightInfluence = 0,
	MaxDistance = 70,
})
local soldes = Interface.titre(tableau, "", { Size = UDim2.fromScale(1, 1), TextScaled = true })

-- 3. L'écran du joueur : choisir, viser, puis le lot
local vue = ""
local change = 0 -- quand les boutons du bas ont changé
local function envoyer(message: string): () -> ()
	return function()
		if os.clock() - change > 0.6 then -- sinon, un double appui : ce bouton vient d'apparaître sous le doigt
			Liaison.envoyer(message)
		end
	end
end
local choix: string? = nil
local fenetre = Interface.fenetre("Attrape-surprise", nil, Poste.quitter)
fenetre.cadre.Size = UDim2.fromScale(0.92, 0.96) -- plus haute que les autres, pour les six chances

local cartes: { [string]: { bord: UIStroke, solde: TextLabel } } = {}
local rangee = creer("Frame", fenetre.corps, { LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 94), BackgroundTransparency = 1 })
Interface.liste(rangee, true, { VerticalAlignment = Enum.VerticalAlignment.Bottom })
local confirmer: TextButton
local function ecrire()
	soldes.Text = solde("Tickets") .. "\n" .. solde("Pieces")
	for avec, carte in cartes do
		carte.solde.Text = solde(if avec == "tickets" then "Tickets" else "Pieces")
		carte.bord.Color = Interface.couleur(if choix == avec then "jaune" else "doux")
		carte.bord.Thickness = if choix == avec then 5 else 2
	end
	confirmer.Visible = choix ~= nil
	confirmer.Text = if choix == "tickets" then `Confirmer : {ESSAI.tickets} tickets` else `Confirmer : {ESSAI.pieces} pièces`
end
local function payer(ordre: number, avec: string, titre: string)
	local fort = avec == "tickets"
	local bouton = Interface.bouton(rangee, "", fort, function()
		choix = avec
		ecrire()
	end, { LayoutOrder = ordre, Size = UDim2.new(0.5, -6, 0, if fort then 82 else 74) })
	Interface.titre(bouton, titre, { Position = UDim2.new(0, 0, 1, -56), Size = UDim2.new(1, 0, 0, 28), TextSize = 25 })
	if fort then
		Interface.pancarte(bouton, "Meilleur prix", {
			TextWrapped = false,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, -18), -- à cheval sur le bord
		})
	end
	cartes[avec] = {
		bord = bouton:FindFirstChildOfClass("UIStroke") :: UIStroke,
		solde = Interface.texte(bouton, "", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -7), Size = UDim2.new(1, 0, 0, 20), TextSize = 16 }),
	}
end
payer(1, "tickets", `{ESSAI.tickets} tickets`)
payer(2, "pieces", `{ESSAI.pieces} pièces`)
Interface.texte(fenetre.corps, "Mêmes lots et mêmes chances dans les deux cas.\n" .. Regles.REGLE, {
	LayoutOrder = 3,
	Size = UDim2.new(1, -10, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	TextSize = 16,
})
-- Les chances, sur deux colonnes : toutes visibles sur un téléphone, sans faire défiler.
local chances = creer("Frame", fenetre.corps, { LayoutOrder = 2, Size = UDim2.new(1, -10, 0, 66), BackgroundTransparency = 1 })
for _, s in Config.SORTES do
	if s.chance == 0 then
		continue -- pas dans la machine
	end
	local rang = #chances:GetChildren()
	local case = creer("Frame", chances, {
		Position = UDim2.new(rang // 3 / 2, 0, rang % 3 / 3, 0),
		Size = UDim2.new(0.5, -8, 1 / 3, 0),
		BackgroundTransparency = 1,
	})
	local point = creer("Frame", case, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.fromHex(s.couleur),
	})
	creer("UICorner", point, { CornerRadius = UDim.new(0.5, 0) })
	creer("UIStroke", point, { Color = Interface.couleur("texte"), Thickness = 1.5 })
	local place = { Position = UDim2.fromOffset(23, 0), Size = UDim2.new(1, -23, 1, 0), TextSize = 16, TextWrapped = false }
	place.TextXAlignment = Enum.TextXAlignment.Left
	Interface.texte(case, `{s.nom:match("^%S+")} · {s.rarete}`, place)
	place.TextXAlignment = Enum.TextXAlignment.Right
	Interface.texte(case, Regles.pourcent(s.chance), place)
end
Interface.bouton(fenetre.pied, "Quitter", false, envoyer("Quitter"), { LayoutOrder = 1, Size = UDim2.fromOffset(110, 48) })
confirmer = Interface.bouton(fenetre.pied, "", true, function()
	if choix then
		Liaison.envoyer("MachinePayer", choix) -- le serveur vérifie, prend le prix et tire le lot
	end
end, { LayoutOrder = 2, Size = UDim2.fromOffset(250, 48) })
for _, avec in { "Tickets", "Pieces" } do
	player:GetAttributeChangedSignal(avec):Connect(ecrire)
end
ecrire()

-- Viser : un manche rond à gauche, un gros bouton rouge à droite. Au clavier, les flèches et Espace ; à la manette, le stick et A.
local bandeau = Interface.bandeau(20)
local gagne = Interface.pancarte(Interface.bas, "", { LayoutOrder = -2, Visible = false }) -- ce qu'on a gagné, au-dessus des boutons
local passer = Interface.rangee(20)
Interface.bouton(passer, "Passer", false, envoyer("MachinePasser"))
local apres = Interface.rangee(21)
Interface.bouton(apres, "Encore un essai", true, envoyer("MachineEncore"), { Size = UDim2.fromOffset(180, 48) })

local function rond(ancre: Vector2, position: UDim2, taille: number, couleur: Color3): TextButton
	local bouton = creer("TextButton", Interface.gui, {
		AnchorPoint = ancre,
		Position = position,
		Size = UDim2.fromOffset(taille, taille),
		BackgroundColor3 = couleur,
		Text = "",
		Visible = false,
	})
	Interface.entourer(bouton, { coin = taille // 2, bord = "texte", trait = 5, ombres = {} })
	creer("UISizeConstraint", bouton, { MinSize = Vector2.new(48, 48) })
	return bouton
end
local ROUGE, RAYON = Color3.fromHex("E0344B"), 46
local socle = rond(Vector2.new(0, 1), UDim2.new(0, 28, 1, -28), 140, Interface.couleur("nuit"))
local boutonRouge = rond(Vector2.new(1, 1), UDim2.new(1, -24, 1, -24), 124, ROUGE)
Interface.titre(boutonRouge, "ATTRAPE", { Size = UDim2.fromScale(1, 1), TextSize = 21 })
local pommeau = creer("Frame", socle, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(62, 62),
	BackgroundColor3 = ROUGE,
})
creer("UICorner", pommeau, { CornerRadius = UDim.new(0.5, 0) })

local doigt: InputObject? = nil -- le doigt, ou la souris, qui tient le manche
local tire, stick = Vector2.zero, Vector2.zero -- vers la droite et vers le haut, de -1 à 1
local function tirer(vers: Vector3?)
	local milieu = socle.AbsolutePosition + socle.AbsoluteSize / 2
	local v = if vers then Vector2.new(vers.X - milieu.X, milieu.Y - vers.Y) / RAYON else Vector2.zero
	tire = if v.Magnitude > 1 then v.Unit else v
	pommeau.Position = UDim2.new(0.5, tire.X * RAYON, 0.5, -tire.Y * RAYON)
end
socle.InputBegan:Connect(function(entree)
	if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
		doigt = entree
		tirer(entree.Position)
	end
end)
UserInputService.InputChanged:Connect(function(entree)
	local tenu = doigt
	if tenu and (entree == tenu or (tenu.UserInputType == Enum.UserInputType.MouseButton1 and entree.UserInputType == Enum.UserInputType.MouseMovement)) then
		tirer(entree.Position)
	elseif entree.KeyCode == Enum.KeyCode.Thumbstick1 then
		stick = Vector2.new(entree.Position.X, entree.Position.Y)
	end
end)
UserInputService.InputEnded:Connect(function(entree)
	if entree == doigt then
		doigt = nil
		tirer(nil)
	end
end)
local TOUCHES = {
	{ Vector2.new(0, 1), "W", "Up" }, -- la place des touches : sur un clavier français, ce sont Z, Q, S et D
	{ Vector2.new(0, -1), "S", "Down" },
	{ Vector2.new(-1, 0), "A", "Left" },
	{ Vector2.new(1, 0), "D", "Right" },
} :: { { any } }
local function direction(): Vector2
	local v = tire + (if stick.Magnitude > 0.15 then stick else Vector2.zero) -- en dessous, le stick n'est pas vraiment poussé
	for _, t in TOUCHES do
		if UserInputService:IsKeyDown(Enum.KeyCode[t[2]]) or UserInputService:IsKeyDown(Enum.KeyCode[t[3]]) then
			v += t[1]
		end
	end
	return if v.Magnitude > 1 then v.Unit else v
end

local function attraper()
	local c = moi
	if c and vue == "vise" and not c.appuye then
		c.appuye = true
		Sons.jouer("bouton")
		Liaison.envoyer("MachineAttraper", c.ici.X, c.ici.Z)
	end
end
boutonRouge.InputBegan:Connect(function(entree) -- dès l'appui
	if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
		attraper()
	end
end)
Interface.ecouter(function(entree)
	if entree.KeyCode == Enum.KeyCode.Space or entree.KeyCode == Enum.KeyCode.ButtonA then
		attraper()
	end
end)

local envoi = 0
local function viser(c: Cote, pas: number)
	local reste = (c.modele:GetAttribute("Fin") or 0) - Workspace:GetServerTimeNow()
	bandeau.Text = `Place la pince, puis appuie. {math.max(math.ceil(reste), 0)} s`
	if c.appuye then
		return
	end
	local v = direction() * Regles.VITESSE * pas
	local x, z = Regles.borner(c.ici.X - v.X, c.ici.Z + v.Y) -- vu par le joueur, la droite de l'écran est vers -X
	c.ici = Vector3.new(x, 0, z)
	if os.clock() - envoi >= 0.25 then
		envoi = os.clock()
		if (c.ici - (c.modele:GetAttribute("Pince") or REPOS)).Magnitude > 0.05 then
			Liaison.envoyer("MachinePince", c.ici.X, c.ici.Z)
		end
	end
end

-- La boule est ouverte : ce qu'on a gagné, et de quoi recommencer. La phrase peut arriver un peu avant ou un peu après la phase « lot ».
local question = false -- on demande au gagnant du lot le plus rare s'il veut bien être annoncé
local function montrerLot()
	change = os.clock()
	gagne.Visible = vue == "lot" and gagne.Text ~= ""
	apres.Visible = vue == "lot" and not question -- la fenêtre du choix cacherait la question
end

-- Change d'écran quand le serveur change de phase.
local function montrer(c: Cote, phase: string)
	vue = phase
	c.appuye = false
	local vise = phase == "vise"
	socle.Visible, boutonRouge.Visible = vise, vise
	Interface.touche(boutonRouge, if Interface.manette() then "ButtonA" else nil)
	passer.Visible = vise or phase == "film"
	bandeau.Visible = vise
	Poste.sortie.Visible = phase ~= "choix" -- la fenêtre du choix a la sienne
	if phase ~= "lot" then
		gagne.Text = ""
	end
	montrerLot()
	if phase == "choix" then
		choix = nil
		ecrire()
		fenetre.ouvrir()
	else
		fenetre.fermer()
	end
	if vise then
		c.ici = REPOS
	end
end

Liaison.ecouter("MachineLot", function(phrase, secret)
	gagne.Text, question = phrase, secret
	montrerLot()
	if secret then -- la question ne dépend pas de l'écran de la machine : on peut la quitter et répondre ensuite
		local duree = Regles.ANNONCE - 1 -- la réponse doit arriver avant l'annonce
		local function repondu()
			question = false
			montrerLot()
		end
		Demande.poser(`Dans {Regles.ANNONCE} s, on annonce à tous que tu as le lot le plus rare, sans dire lequel.`, {
			{ texte = "D'accord", action = repondu },
			{
				texte = "Ne pas annoncer",
				action = function()
					Liaison.envoyer("MachineTaire")
					repondu()
				end,
			},
		}, duree)
		task.delay(duree, repondu)
	end
end)

Poste.quand("Machine", function()
	GuiService.TouchControlsEnabled = false -- notre manche remplace celui de Roblox
	GuiService.SelectedObject = nil
	local lien = RunService.PreRender:Connect(function(pas)
		for _, c in if moi then {} else cotes do -- le nom du joueur peut arriver un instant après « Activite »
			if c.modele:GetAttribute("Joueur") == player.UserId then
				moi = c
				Poste.camera((c.modele :: any).Vue.CFrame, 52)
			end
		end
		local c = moi
		local phase = c and c.modele:GetAttribute("Phase")
		if c and phase then
			if phase ~= vue then
				montrer(c, phase)
			end
			if phase == "vise" then
				viser(c, pas)
			end
		end
	end)
	return function()
		lien:Disconnect()
		moi, vue, doigt = nil, "", nil
		tirer(nil)
		for _, objet in { bandeau, passer, socle, boutonRouge } :: { GuiObject } do
			objet.Visible = false
		end
		montrerLot()
	end
end)

return nil

-- Machine à pince, côté joueur : le décor qui bouge pour tous, puis l'écran de celui qui joue.
-- Rien n'est décidé ici : on paye avec le bouton de Roblox, la pince attrape toujours une boule, et le serveur a déjà tiré le lot.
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
				affiche.StudsOffset = Vector3.new(0, if mythique then -1.8 else 1.8, 0) -- dessous : en haut, la question de l'annonce le couvrirait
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

-- 2. Ses deux soldes, au-dessus de la machine, et sur les boutons de Roblox ce qui lui manque : chacun ne voit que les siens.
local PRIX = { { "Tickets", Config.ESSAI.tickets, "ticket" }, { "Pieces", Config.ESSAI.pieces, "pièce" } }
local TEXTES = Regles.textes(Config)
local tableau = creer("BillboardGui", machine, {
	Name = "Soldes",
	Adornee = machine.Centre,
	Size = UDim2.fromScale(9, 3),
	StudsOffsetWorldSpace = Vector3.new(0, 9.2, 0),
	LightInfluence = 0,
	MaxDistance = 70,
})
local soldes = Interface.titre(tableau, "", { Size = UDim2.fromScale(1, 1), TextScaled = true })
local function ecrire()
	local lignes = {}
	for _, p in PRIX do
		local cle, prix, mot = p[1], p[2], p[3]
		local a = player:GetAttribute(cle) or 0
		local manque = prix - a
		table.insert(lignes, `{a} / {prix} {mot}s`)
		for _, c in cotes do
			(c.modele :: any).Sol[cle].ActionText = if manque > 0 then `Il te manque {manque} {mot}{if manque > 1 then "s" else ""}` else TEXTES[cle]
		end
	end
	soldes.Text = table.concat(lignes, "\n")
end
for _, p in PRIX do
	player:GetAttributeChangedSignal(p[1]):Connect(ecrire)
end
ecrire()

-- Les chances, en haut de l'écran tant que les boutons d'un côté se voient : on les lit avant de payer.
local chances = Interface.bandeau(21, { TextSize = 16 })
;(chances:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint).MaxSize = Vector2.new(340, 110)
local mots = {}
for _, s in Config.SORTES do
	if s.chance > 0 then -- sinon, pas dans la machine
		table.insert(mots, `{s.nom:match("^%S+")} {Regles.pourcent(s.chance)}`)
	end
end
chances.Text = `{table.concat(mots, " · ", 1, 3)}\n{table.concat(mots, " · ", 4)}\n{Regles.REGLE:gsub("%. ", ".\n")}`
local vus: { [ProximityPrompt]: boolean } = {}
for _, c in cotes do
	for _, p in PRIX do
		local invite = (c.modele :: any).Sol[p[1]] :: ProximityPrompt
		local function voir(oui: boolean?)
			vus[invite] = oui
			chances.Visible = next(vus) ~= nil
		end
		invite.PromptShown:Connect(function()
			voir(true)
		end)
		invite.PromptHidden:Connect(function()
			voir(nil)
		end)
	end
end

-- 3. L'écran du joueur : un manche à gauche, un gros bouton à droite. Au clavier, les flèches et Espace ; à la manette, le stick et A.
local vue = ""
local change = 0 -- quand l'écran a changé
local bandeau = Interface.bandeau(20)
local gagne = Interface.pancarte(Interface.bas, "", { LayoutOrder = -2, Visible = false }) -- ce qu'on a gagné, au-dessus des boutons
local passer = Interface.rangee(20)
Interface.autocollant(passer, "passer", "Passer", function()
	if os.clock() - change > 0.6 then -- sinon, un double appui : ce bouton vient d'apparaître sous le doigt
		Liaison.envoyer("MachinePasser")
	end
end)

local RAYON = 46
local socle = creer("TextButton", Interface.gui, {
	Name = "Manche",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 28, 1, -28),
	Size = UDim2.fromOffset(140, 140),
	BackgroundColor3 = Interface.couleur("encre"),
	AutoButtonColor = false,
	Text = "",
	Visible = false,
})
Interface.entourer(socle, { bord = "papier", trait = 4 })
creer("UISizeConstraint", socle, { MinSize = Vector2.new(48, 48) })
local pommeau = creer("Frame", socle, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(56, 56),
	BackgroundColor3 = Interface.couleur("vif"),
})
Interface.entourer(pommeau, { bord = "papier", trait = 3 })
local prise = Interface.autocollant(Interface.gui, "pince", "Attrape !", function() end, {
	Name = "Prise",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -24),
	Visible = false,
})
prise:SetAttribute("Taille", 1.7)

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
prise.InputBegan:Connect(function(entree) -- dès l'appui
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

-- La boule est ouverte : ce qu'on a gagné. La phrase peut arriver un peu avant ou un peu après la phase « lot ».
local function montrerLot()
	gagne.Visible = vue == "lot" and gagne.Text ~= ""
end

-- Change d'écran quand le serveur change de phase.
local function montrer(c: Cote, phase: string)
	vue, change = phase, os.clock()
	c.appuye = false
	local vise = phase == "vise"
	socle.Visible, prise.Visible, bandeau.Visible = vise, vise, vise
	Interface.touche(prise, if Interface.manette() then "ButtonA" else nil)
	passer.Visible = vise or phase == "film"
	if vise then
		c.ici = REPOS
	end
	if phase ~= "lot" then
		gagne.Text = ""
	end
	montrerLot()
end

Liaison.ecouter("MachineLot", function(phrase, secret)
	gagne.Text = phrase
	montrerLot()
	if secret then -- la question ne dépend pas de l'écran de la machine : on peut la quitter et répondre ensuite
		Demande.poser(`Dans {Regles.ANNONCE} s, on annonce à tous que tu as le lot le plus rare, sans dire lequel.`, {
			{ texte = "D'accord" },
			{
				texte = "Ne pas annoncer",
				icone = "masque",
				action = function()
					Liaison.envoyer("MachineTaire")
				end,
			},
		}, Regles.ANNONCE - 1) -- la réponse doit arriver avant l'annonce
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
		for _, objet in { bandeau, passer, socle, prise } :: { GuiObject } do
			objet.Visible = false
		end
		montrerLot()
	end
end)

return nil

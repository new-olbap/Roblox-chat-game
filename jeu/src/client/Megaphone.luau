-- Mégaphone, côté joueur : la file, le tour au micro, les boutons du public, les écrans de la scène et le porte-voix qui s'anime.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Megaphone = require(ReplicatedStorage.Commun.Megaphone)
local Anim = require(script.Parent.Anim)
local Demande = require(script.Parent.Demande)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Poste = require(script.Parent.Poste)
local Sons = require(script.Parent.Sons)
local Voix = require(script.Parent.Voix)
local couleur, creer = Interface.couleur, Interface.creer

local player = Players.LocalPlayer
local scene = Workspace.Carte.Megaphone -- ses attributs disent où on en est : voir serveur/Megaphone.luau
local centre = scene.Centre :: BasePart

local function joueurDe(attribut: string): Player?
	local id = scene:GetAttribute(attribut)
	return if id then Players:GetPlayerByUserId(id) else nil
end
local function border(bouton: TextButton, nom: string)
	(bouton:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = couleur(nom)
end

-- 1. Choisir un thème, c'est entrer dans la file.
local LIGNE = UDim2.new(1, -10, 0, 48)
local themes = Interface.fenetre("Choisis ton thème")
local maPlace = Interface.texte(themes.corps, "", { LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 24), Visible = false })
local grille = creer("Frame", themes.corps, { LayoutOrder = 2, Size = UDim2.new(1, -10, 0, 186), BackgroundTransparency = 1 })
creer("UIGridLayout", grille, {
	CellSize = UDim2.new(0.5, -5, 0, 88),
	CellPadding = UDim2.fromOffset(10, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
})
for i, theme in Megaphone.THEMES do
	border(
		Interface.bouton(grille, `{theme.nom}\n<font size="16">{theme.aide}</font>`, false, function()
			themes.fermer()
			Liaison.envoyer("MegaphoneFile", i)
		end, { LayoutOrder = i, RichText = true, TextSize = 20 }),
		theme.couleur
	)
end
local sortir = Interface.bouton(themes.pied, "Sortir de la file", false, function()
	themes.fermer()
	Liaison.envoyer("MegaphoneFile")
end, { Size = UDim2.fromOffset(200, 48), Visible = false })
for _, borne in scene.Bornes:GetChildren() do
	borne.Prendre.Triggered:Connect(themes.ouvrir)
end

-- 2. « C'est à toi ! »
local retirer: (() -> ())? = nil -- tant que la question est posée
local function demander(reste: number)
	Interface.fermer()
	Sons.jouer("depart")
	retirer = Demande.poser(`C'est à toi ! Tu as {math.ceil(reste)} secondes.`, {
		{
			texte = "Monter",
			action = function()
				Liaison.envoyer("MegaphoneReponse", true)
				task.wait(1)
				retirer = nil -- toujours pas sur scène ? Il était assis : la question revient
			end,
		},
		{
			texte = "Passer mon tour",
			action = function()
				Liaison.envoyer("MegaphoneReponse", false)
			end,
		},
	}, reste)
end

-- 3. Au micro : le temps, une idée de phrase, et la vue dégagée.
local bandeau = Interface.bandeau(30, { RichText = true })
local idee = Interface.pancarte(Interface.bas, "", { LayoutOrder = 9, TextSize = 16, Visible = false })
local autre = Interface.rangee(10)
local numero = 1
Interface.bouton(autre, "Autre idée", false, function()
	numero += 1
end)

local dessus: { BasePart } = {} -- les écrans et leur toit : ils passent devant la caméra de celui qui est sur scène
local ecrans: { any } = {}
for _, objet in scene.Ecrans:GetDescendants() do
	if objet:IsA("BasePart") and objet.Transparency < 1 then
		table.insert(dessus, objet)
	elseif objet:IsA("SurfaceGui") then
		(objet :: any).Milieu.RichText = true -- dans un message, Roblox écrit exprès « &lt; » pour « < »
		table.insert(ecrans, objet)
	end
end
local function surScene(oui: boolean)
	bandeau.Visible, idee.Visible, autre.Visible = oui, oui, oui
	for _, part in dessus do
		part.Transparency = if oui then 1 else 0
	end
	for _, gui in ecrans do
		gui.Enabled = not oui
	end
end
Poste.quand("Megaphone", function()
	GuiService.TouchControlsEnabled = false -- on ne marche pas sur scène : tout le bas de l'écran est pour l'idée
	numero = math.random(8)
	surScene(true)
	-- Face au public pour commencer ; ensuite, il regarde où il veut.
	local camera = Workspace.CurrentCamera :: Camera
	local oeil = camera.CFrame.Position
	camera.CFrame = CFrame.lookAt(oeil, oeil + centre.CFrame.LookVector - Vector3.new(0, 0.25, 0))
	return function()
		surScene(false)
	end
end)

-- 4. Le public : réagir, couper le mégaphone pour soi, signaler.
local rangee = Interface.rangee(30)
for i, r in Megaphone.REACTIONS do
	border(
		Interface.bouton(rangee, r.nom, false, function()
			Liaison.envoyer("MegaphoneReaction", i)
		end, { LayoutOrder = i, Size = UDim2.fromOffset(95, 48), TextSize = 16 }),
		r.couleur
	)
end
local options = Interface.fenetre("Mégaphone")
local couper = Interface.bouton(options.corps, "", false, function()
	local valeur = not player:GetAttribute("SansMegaphone")
	player:SetAttribute("SansMegaphone", valeur)
	Liaison.envoyer("Reglage", "SansMegaphone", valeur)
end, { LayoutOrder = 1, Size = LIGNE })
Interface.bouton(options.corps, "Signaler ce tour", false, function()
	Liaison.envoyer("MegaphoneSignaler", scene:GetAttribute("Fin"))
end, { LayoutOrder = 2, Size = LIGNE })
Interface.texte(options.corps, "Pour un problème grave, utilise aussi Signaler dans le menu Roblox.", {
	LayoutOrder = 3,
	Size = UDim2.new(1, -10, 0, 46),
	TextSize = 16,
})
-- À la place de « Quitter », qui n'est là que pendant une activité. À la manette : la croix vers le bas.
local boutonOptions = Interface.bouton(Interface.gui, "Options", false, options.ouvrir, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.fromOffset(96, 48),
	TextSize = 16,
	Visible = false,
})
UserInputService.InputBegan:Connect(function(entree)
	local croix = entree.KeyCode == Enum.KeyCode.DPadDown and not GuiService.SelectedObject
	if croix and boutonOptions.Visible then
		options.ouvrir()
	end
end)

-- Dans la roue, le carrousel ou une activité, l'écran du joueur n'est pas à nous.
local function occupe(): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local siege = humanoid and humanoid.SeatPart
	return player:GetAttribute("Activite") ~= nil or (siege ~= nil and siege:IsDescendantOf(Workspace.Carte.Attractions))
end

-- 5. Les écrans de la scène. Sans micro, on parle par écrit : chaque appareil affiche le texte que Roblox a filtré pour lui,
-- qui ne passe jamais par notre serveur.
-- shortcut: en mai 2027 Roblox videra ce texte pour tous les jeux (« platform-integrated chat ») ; le thème restera affiché. Mettre alors un TextChannelWindow.
local ecrit = ""
scene:GetAttributeChangedSignal("Parleur"):Connect(function()
	ecrit = ""
end)
TextChatService.MessageReceived:Connect(function(message)
	local auteur, canal = message.TextSource, message.TextChannel
	if auteur and auteur.UserId == scene:GetAttribute("Parleur") and canal and canal.Name == "RBXGeneral" and message.Text ~= "" then
		ecrit = message.Text
	end
end)

local voix, elan = 0, 0 -- 0 à 1 : volume de la voix, et porte-voix en marche ; adoucis, pour que rien ne clignote
local vus = {} -- les totaux de réactions déjà montrés
local neons: { { part: BasePart, couleur: Color3 } } = {}

Anim.ajouter(centre.Position, function(maintenant)
	local parleur, appele = joueurDe("Parleur"), joueurDe("Appel")
	local reste = (scene:GetAttribute("Fin") or 0) - maintenant
	local temps = Megaphone.temps(reste)
	local theme = Megaphone.THEMES[scene:GetAttribute("Theme") or 1]

	-- La file : les prochains, et ma place.
	local ids = string.split(scene:GetAttribute("File") or "", ",")
	local noms: { string }, rang = {}, table.find(ids, tostring(player.UserId))
	for _, id in ids do
		local joueur = Players:GetPlayerByUserId(tonumber(id) or 0)
		if joueur and joueur ~= appele then
			table.insert(noms, joueur.DisplayName)
		end
	end
	local ensuite = if #noms == 0 then "" else "Ensuite : " .. table.concat(noms, ", ", 1, math.min(#noms, 2))
	if #noms > 2 then
		ensuite ..= `, +{#noms - 2}`
	end
	maPlace.Visible, sortir.Visible = rang ~= nil, rang ~= nil
	maPlace.Text = `Tu es numéro {rang or 0} dans la file.`

	local haut, heure, milieu, compte, teinte = "MÉGAPHONE", "", "Parle à toute la fête !", "", "jaune"
	if parleur and reste > 0 then
		haut, heure, compte = `AU MICRO : {parleur.DisplayName}`, temps, Megaphone.bilan(vus)
		milieu, teinte = theme.nom, theme.couleur
		if ecrit ~= "" and not player:GetAttribute("SansMegaphone") then
			milieu, teinte = ecrit, "texte"
		end
	elseif parleur then
		haut, milieu, compte = `MERCI {parleur.DisplayName} !`, "On applaudit !", Megaphone.bilan(vus)
	elseif appele then
		haut, heure, milieu = "AU SUIVANT", temps, `{appele.DisplayName}, à toi !`
	elseif ensuite == "" then
		ensuite = "La scène est libre : à toi ?"
	end
	for _, gui in ecrans do
		gui.Haut.Text, gui.Temps.Text, gui.Milieu.Text, gui.Compte.Text, gui.Suite.Text = haut, heure, milieu, compte, ensuite
		gui.Milieu.TextColor3 = couleur(teinte)
	end

	-- « C'est à toi ! »
	if appele == player and not parleur then
		if not retirer and reste > 0 then
			demander(reste)
		end
	elseif retirer then
		retirer()
		retirer = nil
	end

	-- Au micro
	if bandeau.Visible then
		local micro = player:FindFirstChildWhichIsA("AudioDeviceInput")
		local conseil = "On t'entend sur toute la place !"
		if not micro then
			conseil = "Écris dans la discussion : tout le monde te lira sur la scène !"
		elseif micro.Muted or not micro.Active then
			conseil = "Ton micro est coupé. Allume-le, ou écris dans la discussion !"
		end
		bandeau.Text = `<font size="28">{temps}</font>\n{conseil}`
		idee.Text = "Idée : " .. theme.idees[numero % #theme.idees + 1]
	end

	-- Dans le public
	local public = parleur ~= nil and parleur ~= player and not occupe() and not Anim.loin(centre.Position, Megaphone.PUBLIC)
	local boutons = public and not Interface.occupee() -- une fenêtre ouverte les couvrirait à moitié
	if boutons ~= boutonOptions.Visible then
		boutonOptions.Visible = boutons
		Interface.touche(boutonOptions, if Interface.manette() then "DPadDown" else nil)
	end
	if not public then
		options.fermer()
	end
	rangee.Visible = boutons and not player:GetAttribute("SansMegaphone")
	couper.Text = if player:GetAttribute("SansMegaphone") then "Remettre le mégaphone" else "Couper le mégaphone pour moi"

	-- Le néon du porte-voix respire en 4 secondes ; quand on parle, il s'éclaire avec la voix.
	local souffle = 0.5 + 0.5 * math.cos(Anim.cycle(maintenant, 4) * Anim.TOUR)
	for _, n in neons do
		n.part.Color = n.couleur:Lerp(Color3.new(), 0.5 * (1 - math.max(souffle, elan))):Lerp(Color3.new(1, 1, 1), 0.4 * voix)
	end
end, { lente = true, deLoin = true })

-- 6. Le porte-voix. Au repos, il se balance de 2 degrés. Quelqu'un parle : il gonfle, vibre et lance des anneaux au rythme de la voix.
-- Pas de micro, ou silence : un anneau par seconde.
local VOIX_FORTE = 0.06 -- RmsLevel d'une voix qui parle fort
local VIE = 1.6 -- secondes de voyage d'un anneau
local pivot = (scene.Tete.Pivot :: BasePart).CFrame
local tete = Anim.groupe(scene.Tete, pivot)
for _, p in tete.pieces do
	if p.part.Material == Enum.Material.Neon then
		table.insert(neons, { part = p.part, couleur = p.part.Color })
	end
end
local ondes: { { groupe: Anim.Groupe, depart: number } } = {}
for _, modele in scene.Ondes:GetChildren() do
	table.insert(ondes, { groupe = Anim.groupe(modele, pivot), depart = -math.huge })
end

-- 7. Les réactions : des mots qui montent de la foule, et des confettis. Tout est créé d'avance et resservi.
local mots: { any } = {}
for i = 1, 8 do
	local point = creer("Attachment", centre)
	local carte = creer("BillboardGui", point, { LightInfluence = 0, Enabled = false })
	local texte = Interface.titre(carte, "", { Size = UDim2.fromScale(1, 1), TextScaled = true })
	mots[i] = { point = point, carte = carte, texte = texte, depart = -math.huge }
end
local confettis: { ParticleEmitter } = {}
for _, nom in { "rose", "jaune", "cyan", "violet" } do
	local point = creer("Attachment", centre)
	table.insert(confettis, creer("ParticleEmitter", point, {
		Enabled = false,
		Color = ColorSequence.new(couleur(nom)),
		LightEmission = 0.6,
		Size = NumberSequence.new(1.3),
		Lifetime = NumberRange.new(1.6, 2.4),
		Speed = NumberRange.new(9, 15),
		SpreadAngle = Vector2.new(50, 50),
		Drag = 1.5,
		Acceleration = Vector3.new(0, -9, 0),
		RotSpeed = NumberRange.new(-300, 300),
	}))
end

-- Au-dessus de chaque autre spectateur à son tour : la réaction sort de la foule, sans dire de qui, et deux mots ne se couvrent pas.
-- Pas au-dessus de moi : elle me cacherait l'écran de la scène.
local suivant = 0
local function dansLaFoule(): Vector3
	local tetes = {}
	for _, joueur in Players:GetPlayers() do
		local corps = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if corps and joueur ~= player and joueur.UserId ~= scene:GetAttribute("Parleur") and (corps.Position - centre.Position).Magnitude < Megaphone.PUBLIC then
			table.insert(tetes, corps.Position + Vector3.new(0, 4, 0))
		end
	end
	suivant += 1
	return tetes[suivant % math.max(1, #tetes) + 1] or centre.Position + Vector3.new(0, 6, 0)
end

-- Le serveur donne des totaux deux fois par seconde : on montre ce qui s'est ajouté. Au plus 40 confettis par seconde.
for i, r in Megaphone.REACTIONS do
	vus[i] = scene:GetAttribute(r.nom) or 0
	scene:GetAttributeChangedSignal(r.nom):Connect(function()
		local total = scene:GetAttribute(r.nom)
		local nouveaux = total - vus[i]
		vus[i] = total
		if nouveaux <= 0 or Anim.loin(centre.Position) then
			return
		end
		if not player:GetAttribute("SansMegaphone") then
			Sons.jouer(r.son, centre)
		end
		if r.nom ~= "Confettis" then
			for _ = 1, math.min(nouveaux, 3) do
				local mot = table.remove(mots, 1)
				table.insert(mots, mot)
				mot.point.WorldPosition = dansLaFoule()
				mot.texte.Text, mot.texte.TextColor3 = r.nom .. " !", couleur(r.couleur)
				mot.depart = Workspace:GetServerTimeNow()
			end
		elseif not Anim.reduites() then
			local ici = dansLaFoule() -- les quatre couleurs partent ensemble
			for _, gerbe in confettis do
				(gerbe.Parent :: Attachment).WorldPosition = ici
				gerbe:Emit(math.min(nouveaux * 3, 5))
			end
		end
	end)
end

-- 8. Tout ce qui bouge, à chaque image.
local avant, coup, phase, taille = 0, 0, 1, 1
Anim.ajouter(centre.Position, function(maintenant, simple)
	local dt = math.min(maintenant - avant, 0.1)
	avant = maintenant
	local parleur = joueurDe("Parleur")
	local parle = parleur ~= nil and (scene:GetAttribute("Fin") or 0) > maintenant
	voix += ((if parle then math.min(1, Voix.niveau(parleur :: Player) / VOIX_FORTE) else 0) - voix) * dt / 0.35
	elan += ((if parle then 1 else 0) - elan) * dt / 0.35
	elan = if elan < 0.01 then 0 else elan

	-- Un nouvel anneau donne un petit coup au porte-voix.
	coup *= math.exp(-5 * dt)
	phase = if parle and not simple then phase + Megaphone.cadence(voix) * dt else 1
	if phase >= 1 and parle and not simple then
		phase, coup = phase - 1, 1
		local onde = table.remove(ondes, 1) :: any
		table.insert(ondes, onde)
		onde.depart = maintenant
		for _, p in onde.groupe.pieces do
			p.part.Color = couleur(Megaphone.THEMES[scene:GetAttribute("Theme") or 1].couleur)
		end
	end
	for _, onde in ondes do
		local age = (maintenant - onde.depart) / VIE
		local vue = age < 1 and not simple
		for _, p in onde.groupe.pieces do
			p.part.Transparency = if vue then 0.2 + 0.8 * age else 1
		end
		if vue then
			Anim.placer(onde.groupe, pivot, 1 + 1.4 * age)
		end
	end

	if simple then
		Anim.placer(tete, pivot, if taille ~= 1 then 1 else nil)
		taille = 1
	else
		local penche = math.rad(2) * math.sin(Anim.cycle(maintenant, 8) * Anim.TOUR)
		local vibre = math.rad(0.8) * elan * (0.3 + 0.7 * voix) * math.sin(Anim.cycle(maintenant, 0.1) * Anim.TOUR)
		local echelle = 1 + 0.08 * elan * (0.3 + 0.4 * voix + 0.3 * coup)
		Anim.placer(tete, pivot * CFrame.Angles(vibre, 0, penche), if echelle ~= 1 or taille ~= 1 then echelle else nil)
		taille = echelle
	end

	for _, mot in mots do
		local age = maintenant - mot.depart
		mot.carte.Enabled = age < 1.4
		if age < 1.4 then
			local grand = if simple then 1 else math.min(1, age / 0.15, (1.4 - age) / 0.15)
			mot.carte.Size = UDim2.fromScale(6 * grand, 1.8 * grand)
			mot.carte.StudsOffsetWorldSpace = Vector3.new(0, if simple then 0 else 2 * age, 0)
		end
	end
end, { deLoin = true })

return nil

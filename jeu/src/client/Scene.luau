-- Une scène où l'on passe chacun son tour, côté joueur : la file, le passage, les boutons du public, l'écran et les réactions.
-- Deux lieux s'en servent, chacun avec ses réglages et ses textes : Megaphone.luau (la place) et Talents.luau.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local Commun = require(ReplicatedStorage.Commun.Megaphone) -- les réactions, et la façon d'écrire le temps : les mêmes partout
local Anim = require(script.Parent.Anim)
local Demande = require(script.Parent.Demande)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Poste = require(script.Parent.Poste)
local Sons = require(script.Parent.Sons)
local couleur, creer = Interface.couleur, Interface.creer
local player = Players.LocalPlayer

local Scene = {}

export type Options = {
	choisir: string, -- titre de la fenêtre où l'on entre dans la file
	titre: string, -- titre de la fenêtre « Options » du public
	couper: string,
	remettre: string,
	enseigne: string, -- en haut de l'écran, quand personne ne passe
	parleur: string, -- « AU MICRO » : devant le nom de celui qui passe
	entendu: string, -- à celui qui passe, s'il a un micro
	ecrire: string, -- et s'il n'en a pas
	repos: () -> (string, string), -- personne ne passe : la grande ligne de l'écran, et la petite
	apres: (string) -> (string, string, string), -- un passage vient de finir : l'heure, la grande ligne et la petite ; reçoit le bilan des réactions
	monter: ((any) -> () -> ())?, -- c'est moi qui passe : reçoit le thème, rend de quoi ranger
}
export type Place = {
	scene: any, -- ses attributs disent où on en est : voir serveur/Scene.luau
	centre: BasePart,
	joueurDe: (string) -> Player?,
	enCours: (number) -> Player?, -- qui passe à cette heure ; personne pendant les applaudissements
	rangee: Frame, -- les boutons de celui qui passe
	boutonIdee: TextButton,
	autreIdee: () -> (),
	reactions: boolean, -- mettre « false » pour cacher les boutons Bravo, Haha et Confettis
}

-- Le temps et l'idée de phrase de celui qui passe : on n'est jamais sur deux scènes à la fois, elles se les partagent.
local bandeau = Interface.bandeau(30, { RichText = true })
local idee = Interface.pancarte(Interface.bas, "", { LayoutOrder = 9, TextSize = 16, Visible = false })

local function border(bouton: TextButton, nom: string)
	(bouton:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = couleur(nom)
end

-- « nom » : celui du lieu, de l'activité et des messages. « muet » : le réglage qui coupe cette scène pour soi. « reglages » : commun/<nom>.luau.
function Scene.ouvrir(nom: string, muet: string, reglages: any, o: Options): Place
	local scene = Workspace.Carte[nom]
	local centre = scene.Centre :: BasePart
	local place = { scene = scene, centre = centre, reactions = true } :: Place

	function place.joueurDe(attribut: string): Player?
		local id = scene:GetAttribute(attribut)
		return if id then Players:GetPlayerByUserId(id) else nil
	end
	function place.enCours(maintenant: number): Player?
		return if (scene:GetAttribute("Fin") or 0) > maintenant then place.joueurDe("Parleur") else nil
	end

	-- 1. Choisir un thème, c'est entrer dans la file.
	local LIGNE = UDim2.new(1, -10, 0, 48)
	local themes = Interface.fenetre(o.choisir)
	local maPlace = Interface.texte(themes.corps, "", { LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 24), Visible = false })
	local grille = creer("Frame", themes.corps, { LayoutOrder = 2, Size = UDim2.new(1, -10, 0, 186), BackgroundTransparency = 1 })
	creer("UIGridLayout", grille, {
		CellSize = UDim2.new(0.5, -5, 0, 196 // math.ceil(#reglages.THEMES / 2) - 10), -- tous visibles d'un coup, même sur un petit téléphone
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	for i, theme in reglages.THEMES do
		border(
			Interface.bouton(grille, `{theme.nom}\n<font size="16">{theme.aide}</font>`, false, function()
				themes.fermer()
				Liaison.envoyer(nom .. "File", i)
			end, { LayoutOrder = i, RichText = true, TextSize = 20 }),
			theme.couleur
		)
	end
	local sortir = Interface.bouton(themes.pied, "Sortir de la file", false, function()
		themes.fermer()
		Liaison.envoyer(nom .. "File")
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
					Liaison.envoyer(nom .. "Reponse", true)
					task.wait(1)
					retirer = nil -- toujours pas sur scène ? Il était assis : la question revient
				end,
			},
			{
				texte = "Passer mon tour",
				action = function()
					Liaison.envoyer(nom .. "Reponse", false)
				end,
			},
		}, reste)
	end

	-- 3. Sur scène : le temps, une idée de phrase, et la vue dégagée.
	place.rangee = Interface.rangee(10)
	local numero = 1
	function place.autreIdee()
		numero += 1
	end
	place.boutonIdee = Interface.bouton(place.rangee, "Autre idée", false, place.autreIdee)

	local dessus: { BasePart } = {} -- les écrans et ce qui les entoure : ils passent devant la caméra de celui qui est sur scène
	local ecrans: { any } = {}
	for _, objet in scene.Ecrans:GetDescendants() do
		if objet:IsA("BasePart") and objet.Transparency < 1 then
			table.insert(dessus, objet)
		elseif objet:IsA("SurfaceGui") and objet:FindFirstChild("Milieu") then -- pas le texte d'une enseigne
			(objet :: any).Milieu.RichText = true -- dans un message, Roblox écrit exprès « &lt; » pour « < »
			table.insert(ecrans, objet)
		end
	end
	local function surScene(oui: boolean)
		bandeau.Visible, idee.Visible, place.rangee.Visible = oui, oui, oui
		for _, part in dessus do
			part.Transparency = if oui then 1 else 0
		end
		for _, gui in ecrans do
			gui.Enabled = not oui
		end
	end
	Poste.quand(nom, function()
		GuiService.TouchControlsEnabled = false -- on ne marche pas sur scène : tout le bas de l'écran est pour l'idée
		numero = math.random(8)
		surScene(true)
		-- Face au public pour commencer ; ensuite, il regarde où il veut.
		local camera = Workspace.CurrentCamera :: Camera
		local oeil, regard = camera.CFrame.Position, camera.CFrame.LookVector
		camera.CFrame = CFrame.lookAt(oeil, oeil + centre.CFrame.LookVector - Vector3.new(0, 0.25, 0))
		local ranger = o.monter and o.monter(reglages.THEMES[scene:GetAttribute("Theme")])
		return function()
			surScene(false)
			camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + regard) -- ce qu'il regardait avant de monter
			if ranger then
				ranger()
			end
		end
	end)

	-- 4. Le public : réagir, couper la scène pour soi, signaler.
	local rangee = Interface.rangee(30)
	for i, r in Commun.REACTIONS do
		border(
			Interface.bouton(rangee, r.nom, false, function()
				Liaison.envoyer(nom .. "Reaction", i)
			end, { LayoutOrder = i, Size = UDim2.fromOffset(95, 48), TextSize = 16 }),
			r.couleur
		)
	end
	local options = Interface.fenetre(o.titre)
	local couper = Interface.bouton(options.corps, "", false, function()
		local valeur = not player:GetAttribute(muet)
		player:SetAttribute(muet, valeur)
		Liaison.envoyer("Reglage", muet, valeur)
	end, { LayoutOrder = 1, Size = LIGNE })
	Interface.bouton(options.corps, "Signaler ce tour", false, function()
		Liaison.envoyer(nom .. "Signaler", scene:GetAttribute("Fin"))
	end, { LayoutOrder = 2, Size = LIGNE })
	Interface.texte(options.corps, "Pour un problème grave, utilise aussi Signaler dans le menu Roblox.", {
		LayoutOrder = 3,
		Size = UDim2.new(1, -10, 0, 46),
		TextSize = 16,
	})
	-- Au téléphone, à la place de « Quitter », qui n'est là que pendant une activité. Sur un grand écran, Roblox y met la liste
	-- des joueurs : le bouton va sous les réactions. À la manette : Y.
	local boutonOptions = Interface.bouton(Interface.gui, "Options", false, options.ouvrir, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(96, 48),
		LayoutOrder = 31,
		TextSize = 16,
		Visible = false,
	})
	Interface.ecouter(function(entree)
		if entree.KeyCode == Enum.KeyCode.ButtonY and boutonOptions.Visible then
			options.ouvrir()
		end
	end)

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

	local vus = {} -- les totaux de réactions déjà montrés

	Anim.ajouter(centre.Position, function(maintenant)
		local parleur, appele = place.joueurDe("Parleur"), place.joueurDe("Appel")
		local reste = (scene:GetAttribute("Fin") or 0) - maintenant
		local temps = Commun.temps(reste)
		local theme = reglages.THEMES[scene:GetAttribute("Theme") or 1]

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

		local haut, heure, milieu, compte, teinte = o.enseigne, "", "", "", "jaune"
		if parleur and reste > 0 then
			haut, heure, compte = `{o.parleur} : {parleur.DisplayName}`, temps, Commun.bilan(vus)
			milieu, teinte = theme.nom, theme.couleur
			if ecrit ~= "" and not player:GetAttribute(muet) then
				milieu, teinte = ecrit, "texte"
			end
		elseif parleur then
			haut = `MERCI {parleur.DisplayName} !`
			heure, milieu, compte = o.apres(Commun.bilan(vus))
		elseif appele then
			haut, heure, milieu = "AU SUIVANT", temps, `{appele.DisplayName}, à toi !`
		else
			milieu, compte = o.repos()
			if ensuite == "" then
				ensuite = "La scène est libre : à toi ?"
			end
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

		-- Sur scène
		if place.rangee.Visible then
			local micro = player:FindFirstChildWhichIsA("AudioDeviceInput")
			local conseil = o.entendu
			if theme.conseil then -- la danse se passe de voix
				conseil = theme.conseil
			elseif not micro then
				conseil = o.ecrire
			elseif micro.Muted or not micro.Active then
				conseil = "Ton micro est coupé. Allume-le, ou écris dans la discussion !"
			end
			bandeau.Text = `<font size="28">{temps}</font>\n{conseil}`
			idee.Text = "Idée : " .. theme.idees[numero % #theme.idees + 1]
		end

		-- Dans le public
		local public = parleur ~= nil and parleur ~= player and not Poste.occupe() and not Anim.loin(centre.Position, reglages.PUBLIC)
		local boutons = public and not Interface.occupee() -- une fenêtre ouverte les couvrirait à moitié
		if boutons ~= boutonOptions.Visible then
			boutonOptions.Visible = boutons
			boutonOptions.Parent = if (Workspace.CurrentCamera :: Camera).ViewportSize.Y > 500 then Interface.bas else Interface.gui
			Interface.touche(boutonOptions, if Interface.manette() then "ButtonY" else nil)
		end
		if not public then
			options.fermer()
		end
		rangee.Visible = boutons and place.reactions and not player:GetAttribute(muet)
		couper.Text = if player:GetAttribute(muet) then o.remettre else o.couper
	end, { lente = true, deLoin = true })

	-- 6. Les réactions : des mots qui montent de la foule, et des confettis. Tout est créé d'avance et resservi.
	local mots: { any } = {}
	for i = 1, 8 do
		local point = creer("Attachment", centre)
		local carte = creer("BillboardGui", point, { LightInfluence = 0, Enabled = false })
		local texte = Interface.titre(carte, "", { Size = UDim2.fromScale(1, 1), TextScaled = true })
		mots[i] = { point = point, carte = carte, texte = texte, depart = -math.huge }
	end
	local confettis: { ParticleEmitter } = {}
	for _, teinte in { "rose", "jaune", "cyan", "violet" } do
		local point = creer("Attachment", centre)
		table.insert(confettis, creer("ParticleEmitter", point, {
			Enabled = false,
			Color = ColorSequence.new(couleur(teinte)),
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
	-- Pas au-dessus de moi ni juste devant ma caméra : elle me cacherait la scène.
	local suivant = 0
	local function dansLaFoule(): Vector3
		local tetes, oeil = {}, (Workspace.CurrentCamera :: Camera).CFrame.Position
		for _, joueur in Players:GetPlayers() do
			local corps = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if
				corps
				and joueur ~= player
				and joueur.UserId ~= scene:GetAttribute("Parleur")
				and (corps.Position - centre.Position).Magnitude < reglages.PUBLIC
				and (corps.Position - oeil).Magnitude > 11
			then
				table.insert(tetes, corps.Position + Vector3.new(0, 4, 0))
			end
		end
		suivant += 1
		return tetes[suivant % math.max(1, #tetes) + 1] or centre.Position + Vector3.new(0, 6, 0)
	end

	-- Le serveur donne des totaux deux fois par seconde : on montre ce qui s'est ajouté. Au plus 40 confettis par seconde.
	for i, r in Commun.REACTIONS do
		vus[i] = scene:GetAttribute(r.nom) or 0
		scene:GetAttributeChangedSignal(r.nom):Connect(function()
			local total = scene:GetAttribute(r.nom)
			local nouveaux = total - vus[i]
			vus[i] = total
			if nouveaux <= 0 or Anim.loin(centre.Position) or player:GetAttribute(muet) then
				return
			end
			Sons.jouer(r.son, centre)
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

	Anim.ajouter(centre.Position, function(maintenant, simple)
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

	return place
end

return Scene

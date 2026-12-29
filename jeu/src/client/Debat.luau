-- Écran de débat : dessine ce que publie serveur/Debat.luau et fait vivre les dalles. Rien ne se décide ici.
-- Tout est relu dans les attributs à chaque passage : qui arrive au milieu d'un débat voit tout de suite le bon écran.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Regles = require(ReplicatedStorage.Commun.Debat)
local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Sons = require(script.Parent.Sons)
local creer, couleur = Interface.creer, Interface.couleur
local player = Players.LocalPlayer
local debat = Workspace.Carte.Debat
local ecran = debat.Ecran
local gui = ecran.Gui
local centre: Vector3 = (debat.DalleA.Position + debat.DalleB.Position) / 2
local AU_SOL = Vector3.new(1, 0, 1)

local CONSIGNES = {
	Attente = "LE DÉBAT : place-toi sur une dalle !",
	Choix = "Choisis ton camp !",
	Discussion = "Convaincs les autres !",
	Vote = "Dernier vote !",
	Resultat = "Question suivante dans",
}
local SEUL = "Il faut être deux pour débattre : appelle quelqu'un !"
local SONS = { Choix = "depart", Discussion = "vote", Vote = "depart" }

local function nombre(attribut: string): number
	return debat:GetAttribute(attribut) or 0
end
local function gagnant(): string?
	return if debat:GetAttribute("Phase") == "Resultat" then Regles.gagnant(nombre("ConvaincusA"), nombre("ConvaincusB")) else nil
end

-- 1. L'écran : « OU » dans une pastille, entre deux cartes dont le fond se remplit avec les votes. Chaque camp a aussi un panneau et une dalle.
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local nuit = couleur("nuit")
local pastille = creer("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.295),
	Size = UDim2.fromOffset(124, 124),
	BackgroundColor3 = nuit,
	ZIndex = 2,
})
Interface.entourer(pastille, { coin = 62, bord = "jaune", trait = 8, ombres = {} })
gui.Ou.ZIndex = 3

local camps = {}
for nom, c in { A = { couleur = "rose", cote = 0 }, B = { couleur = "cyan", cote = 1 } } do
	local teinte = couleur(c.couleur)
	local carte = creer("Frame", gui, {
		Position = UDim2.fromScale(0.012 + c.cote * 0.506, 0.025),
		Size = UDim2.fromScale(0.47, 0.54),
		BackgroundColor3 = nuit,
		ZIndex = 0,
	})
	Interface.entourer(carte, { coin = 36, bord = c.couleur, trait = 8, ombres = {} })
	local barre = creer("Frame", carte, { -- part du bord : les deux camps se poussent l'un contre l'autre
		AnchorPoint = Vector2.new(c.cote, 0),
		Position = UDim2.fromScale(c.cote, 0),
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = teinte:Lerp(nuit, 0.4), -- assombrie : le texte blanc reste lisible dessus
	})
	creer("UICorner", barre, { CornerRadius = UDim.new(0, 36) })

	local dalle = debat["Dalle" .. nom]
	local carreaux = {}
	for _, objet in debat["Camp" .. nom]:GetChildren() do
		if objet.Name:match("^Carreau") then
			table.insert(carreaux, {
				part = objet,
				place = objet.Position * AU_SOL,
				rayon = (objet.Position - dalle.Position).Magnitude,
				eteint = objet.Color:Lerp(Color3.new(), 0.85),
				allume = objet.Color:Lerp(Color3.new(1, 1, 1), 0.1),
				eclat = 0,
			})
		end
	end
	camps[nom] = {
		barre = barre,
		part = 0,
		reponse = gui["Reponse" .. nom],
		pourcent = gui["Part" .. nom],
		votes = gui["Votes" .. nom],
		convaincus = gui["Convaincus" .. nom],
		panneau = debat["Camp" .. nom].Ecran.Gui.Reponse,
		colonne = 2 + c.cote, -- dans Regles.QUESTIONS
		carreaux = carreaux,
		lumiere = dalle.PointLight,
		teinte = teinte,
	}
end

-- Coupe un long texte en deux lignes égales. Laissé à lui-même, Roblox met parfois le « ? » tout seul sur la deuxième.
local function couper(texte: string): string
	local milieu, coupe = #texte / 2, 0
	local i = texte:find(" [^?!:]")
	while i do
		coupe = if math.abs(i - milieu) < math.abs(coupe - milieu) then i else coupe
		i = texte:find(" [^?!:]", i + 1)
	end
	return if #texte > 26 then texte:sub(1, coupe - 1) .. "\n" .. texte:sub(coupe + 1) else texte
end
local function compte(n: number, mot: string): string
	return `{n} {mot}{if n > 1 then "s" else ""}`
end
local function verdict(question: { string }): string
	local camp, a, b = gagnant(), nombre("ConvaincusA"), nombre("ConvaincusB")
	if camp then
		return `Le camp {question[camps[camp].colonne]}\na convaincu {compte(math.max(a, b), "personne")} !`
	end
	return "Égalité !\n" .. if a == 0 then "Personne n'a changé d'avis." else `{a} partout.`
end

-- 2. En haut de l'écran du joueur, s'il participe : la consigne, le temps, et son camp ou la question.
local bandeau = Interface.bandeau(40, { AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromOffset(320, 0) })
local CONSIGNE = ecran.CFrame * Vector3.new(0, -7, -0.7) -- la dernière ligne de l'écran de débat
local function siege(): BasePart?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.SeatPart
end
local function participe(): boolean
	return player:GetAttribute("Activite") == nil and siege() == nil and not Anim.loin(centre, Regles.PRES)
end
-- Quand on regarde l'écran de débat, il dit déjà tout, et le bandeau le cacherait.
local function regarde(): boolean
	local _, visible = (Workspace.CurrentCamera :: Camera):WorldToViewportPoint(CONSIGNE)
	return visible
end
local function annoncer(question: { string })
	local assis = siege()
	local manege = assis and assis:IsDescendantOf(Workspace.Carte.Attractions)
	if player:GetAttribute("Activite") == nil and not manege and not participe() and not Anim.loin(centre, Regles.ANNONCE) then
		Interface.afficher("Un débat commence ! " .. question[1], true)
	end
end
player:GetAttributeChangedSignal("DebatCamp"):Connect(function()
	if player:GetAttribute("DebatCamp") then
		Sons.jouer("vote") -- ton vote est compté
	end
end)

-- 3. L'écran, le bandeau et les dalles, 15 fois par seconde, même de loin : le bandeau doit s'effacer, et l'écran se voit du haut de la grande roue.
local vuA, phaseVue, resteVu = 0, nil, 0
Anim.ajouter(centre, function(heure, simple)
	local phase = debat:GetAttribute("Phase") or "Attente"
	local question = Regles.QUESTIONS[debat:GetAttribute("Question") or 1]
	local fin, total = nombre("Fin"), nombre("A") + nombre("B")
	local reste = math.max(0, math.ceil(fin - heure))
	local vainqueur = gagnant()

	-- Ce qui ne dure qu'un instant. Qui arrive en cours d'étape n'entend pas son signal en retard.
	if phaseVue and phase ~= phaseVue and fin - heure > (Regles.DUREES[phase] or math.huge) - 2 then
		if phaseVue == "Attente" then
			annoncer(question)
		end
		if phase == "Resultat" then
			Sons.jouer(if vainqueur then "gagne" else "applaudir", ecran)
		else
			Sons.jouer(SONS[phase], ecran)
		end
	elseif reste ~= resteVu and reste > 0 and reste <= 3 and SONS[phase] then
		Sons.jouer("rebours", ecran)
	end
	phaseVue, resteVu = phase, reste

	-- L'écran
	local attente = phase == "Attente"
	local consigne = CONSIGNES[phase]
	if phase == "Choix" and debat:GetAttribute("Seul") and total < 2 then
		consigne = SEUL
	end
	consigne = if attente then consigne else `{consigne} {reste} s`
	local titre = if phase == "Resultat" then verdict(question) else couper(question[1])
	gui.Consigne.Text = consigne
	gui.Question.Text = titre

	local pieds = {}
	for _, autre in if simple then {} else Players:GetPlayers() do
		local corps = autre.Character and autre.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if corps then
			table.insert(pieds, corps.Position * AU_SOL)
		end
	end
	local vite = if simple then 1 else 1 - math.exp(-6 * (heure - vuA)) -- tout glisse vers sa nouvelle valeur en une demi-seconde
	vuA = heure
	local partA = if total > 0 then math.round(100 * nombre("A") / total) else 0
	for nom, camp in camps do
		local n, convaincus = nombre(nom), nombre("Convaincus" .. nom)
		local pourcent = if nom == "A" or total == 0 then partA else 100 - partA
		camp.part += (pourcent / 100 - camp.part) * vite
		camp.barre.Size = UDim2.fromScale(camp.part, 1)
		camp.reponse.Text = question[camp.colonne]
		camp.reponse.Size = UDim2.fromScale(0.385, if attente then 0.49 else 0.3) -- pas encore de votes : elle prend toute la carte
		camp.panneau.Text = question[camp.colonne]
		camp.pourcent.Text = if attente then "" else `{pourcent} %`
		camp.votes.Text = if attente then "" else compte(n, "vote")
		camp.convaincus.Text = if convaincus > 0 then "+" .. compte(convaincus, "convaincu") else ""
		local efface = if vainqueur and vainqueur ~= nom then 0.5 else 0 -- le camp perdant s'éteint
		for _, objet in { camp.reponse, camp.pourcent, camp.votes, camp.convaincus } do
			objet.TextTransparency = efface
		end
		camp.barre.BackgroundTransparency = efface

		-- La dalle éclaire plus fort à chaque votant. En attente et pour le camp gagnant, une vague part du milieu.
		local fond, vague = 0.15 + 0.5 * (1 - 0.85 ^ n), 0
		if attente then
			fond, vague = 0.3, 0.2
		elseif vainqueur then
			fond, vague = if vainqueur == nom then 0.6 else 0.05, if vainqueur == nom then 0.4 else 0
		end
		camp.lumiere.Brightness = 3 * fond
		for _, c in camp.carreaux do
			local cible = fond
			if not simple then
				cible += vague * math.cos((heure * 0.6 - c.rayon / 10) * Anim.TOUR)
				for _, p in pieds do
					if (p - c.place).Magnitude < 2.35 then
						cible = 1 -- quelqu'un marche dessus
					end
				end
			end
			c.eclat += (cible - c.eclat) * vite
			c.part.Color = c.eteint:Lerp(c.allume, c.eclat)
		end
	end

	-- Le bandeau
	bandeau.Visible = not attente and participe() and not regarde()
	local camp = camps[vainqueur or player:GetAttribute("DebatCamp")]
	bandeau.UIStroke.Color = if camp then camp.teinte else couleur("jaune")
	bandeau.Text = if phase == "Resultat"
		then titre
		else `{consigne}\n{if camp then "Ton camp : " .. question[camp.colonne] else titre}`
end, { lente = true, deLoin = true })

-- 4. Les confettis du camp gagnant. De vraies petites pièces : Roblox ne fournit pas d'image de confetti pour ses particules.
local DUREE, FREIN, CHUTE = 4, 1.5, 7 -- secondes, freinage de l'air, studs par seconde en retombant
local confettis = {}
for i = 1, 60 do
	local cote = if i % 2 == 0 then 1 else -1 -- la moitié à chaque bout du panneau
	confettis[i] = {
		part = creer("Part", nil, {
			Name = "Confetti",
			Size = Vector3.new(0.45, 0.06, 0.75),
			Material = Enum.Material.Neon,
			Anchored = true,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			CastShadow = false,
		}),
		depart = Vector3.new(cote * 6, 6.5, 7),
		elan = Vector3.new(-cote * 14 * math.random(), 14 + 16 * math.random(), -4 - 16 * math.random()),
		tour = 2 + 4 * math.random(),
	}
end
local enLair = false
Anim.ajouter(centre, function(heure, simple)
	local camp, t = gagnant(), heure - (nombre("Fin") - Regles.DUREES.Resultat)
	local vole = camp ~= nil and t < DUREE and not simple
	if vole ~= enLair then
		enLair = vole
		for i, c in confettis do
			c.part.Color = if vole then camps[camp].teinte:Lerp(Color3.new(1, 1, 1), i % 3 * 0.3) else c.part.Color
			c.part.Parent = if vole then debat else nil
		end
		if vole then
			Sons.jouer("confettis", ecran)
		end
	end
	if vole then
		local dalle = debat["Dalle" .. camp].CFrame
		local freine = (1 - math.exp(-FREIN * t)) / FREIN
		for _, c in confettis do
			local p = c.depart + c.elan * freine + Vector3.new(0, CHUTE * (freine - t), 0)
			Anim.poser(c.part, dalle * CFrame.new(p) * CFrame.Angles(c.tour * t, c.tour, c.tour * t / 2))
		end
	end
end)

return nil

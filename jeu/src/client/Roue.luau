-- Grande roue : vague de lumière, feu d'artifice, rotation, choix au quai, et l'écran de ceux qui sont à bord.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Anim = require(script.Parent.Anim)
local Demande = require(script.Parent.Demande)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Maneges = require(script.Parent.Maneges)
local Roue = require(ReplicatedStorage.Commun.Roue)
local Sons = require(script.Parent.Sons)
local player = Players.LocalPlayer
local roue = Workspace.Carte.Attractions.GrandeRoue
local centre = roue.Centre :: BasePart
local TOUR = Anim.TOUR

-- 1. Une vague de lumière fait le tour des ampoules.
local ampoules: { { part: BasePart, rang: number, couleur: Color3, eteinte: Color3, allumee: Color3 } } = {}
for _, objet in roue.Tourne:GetDescendants() do
	if objet:IsA("BasePart") and objet.Name:match("^Ampoule") then
		local p = centre.CFrame:PointToObjectSpace(objet.Position)
		table.insert(ampoules, {
			part = objet,
			rang = math.atan2(p.Y, p.X) / TOUR * 2, -- deux crêtes de lumière, face à face
			couleur = objet.Color,
			eteinte = objet.Color:Lerp(Color3.new(0, 0, 0), 0.75),
			allumee = objet.Color:Lerp(Color3.new(1, 1, 1), 0.15),
		})
	end
end

-- Chaque ampoule monte et descend en douceur en 3 s, très loin des 3 éclats par seconde interdits.
Anim.ajouter(centre.Position, function(maintenant, simple)
	for _, a in ampoules do
		if simple then
			a.part.Color = a.couleur
		else
			local eclat = (1 + math.cos((Anim.cycle(maintenant, 3) - a.rang) * TOUR)) / 2
			a.part.Color = a.eteinte:Lerp(a.allumee, eclat * eclat)
		end
	end
end, { lente = true, deLoin = true })

-- 2. Petit feu d'artifice au sommet, une gerbe toutes les 0,6 s : trois au-dessus de la fête, là où regardent
-- les passagers, et deux derrière la roue. Vues d'en bas, elles sont toutes dans le ciel, autour de la roue.
local gerbes: { ParticleEmitter } = {}
for _, g in {
	{ Vector3.new(-9, 32, 32), Color3.fromRGB(33, 212, 253) },
	{ Vector3.new(26, 39, -12), Color3.fromRGB(33, 212, 253) },
	{ Vector3.new(9, 34, 32), Color3.fromRGB(255, 47, 146) },
	{ Vector3.new(-26, 39, -12), Color3.fromRGB(255, 47, 146) },
	{ Vector3.new(0, 37, 34), Color3.fromRGB(255, 225, 77) },
} do
	local point = Instance.new("Attachment")
	point.Position = g[1]
	point.Parent = centre
	local gerbe = Instance.new("ParticleEmitter")
	gerbe.Enabled = false
	gerbe.Color = ColorSequence.new(g[2])
	gerbe.LightEmission = 1
	gerbe.Brightness = 2
	gerbe.Size = NumberSequence.new(6, 0)
	gerbe.Lifetime = NumberRange.new(0.9, 1.4)
	gerbe.Speed = NumberRange.new(26, 34)
	gerbe.SpreadAngle = Vector2.new(180, 180)
	gerbe.Drag = 3
	gerbe.Acceleration = Vector3.new(0, -8, 0)
	gerbe.Parent = point
	table.insert(gerbes, gerbe)
end

local function feuArtifice()
	for i, gerbe in gerbes do
		task.delay((i - 1) * 0.6, function()
			gerbe:Emit(36)
			Sons.jouer("feuArtifice", centre)
		end)
	end
end

-- 3. La roue suit l'horaire du serveur. Ses cabines restent droites, avec un léger balancement autour de leur accroche.
-- 8 s par aller-retour : entre 2,5 et 5 s, ça donne plus facilement mal au cœur.
local BALANCEMENT = math.rad(3)
local horaire = Roue.lire(roue:GetAttribute("Horaire"))
roue:GetAttributeChangedSignal("Horaire"):Connect(function()
	horaire = Roue.lire(roue:GetAttribute("Horaire"))
end)

Maneges.ajouter(roue, function(maintenant)
	return math.rad(Roue.angle(horaire, maintenant))
end, function(cabine, tour, maintenant, simple)
	local penche = if simple then 0 else BALANCEMENT * math.sin((Anim.cycle(maintenant, 8) + (cabine.rang + 1) * 0.38) * TOUR)
	return CFrame.new(tour * cabine.pivot) * CFrame.Angles(0, 0, penche) * CFrame.new(-cabine.pivot)
end)

-- Le feu d'artifice part quand la roue s'immobilise, si la cabine du haut a deux passagers ou plus.
local vuA = 0 -- l'image d'avant. Si elle est vieille, on vient d'arriver : le moment est passé
Anim.ajouter(centre.Position, function(maintenant, simple)
	local arrive = Roue.arrive(horaire)
	if vuA < arrive and arrive <= maintenant and maintenant - vuA < 1 and not simple then
		for n = 1, Roue.CABINES do
			local passagers = roue.Cabines["Cabine" .. n]:GetAttribute("Passagers") or 0
			if passagers >= 2 and Roue.hauteur(n, horaire.arret) > 0.99 then
				feuArtifice()
			end
		end
	end
	vuA = maintenant
end)

-- 4. Au quai : avec qui monter ?
local fenetre = Interface.fenetre("Grande roue")
for i, choix in {
	{ mode = "amis", nom = "Avec mes amis", detail = "Une cabine rien que pour toi et tes amis Roblox." },
	{ mode = "rencontre", nom = "Rencontrer quelqu'un", detail = "Une cabine avec un joueur qui a aussi envie de parler." },
} do
	local bouton = Interface.bouton(fenetre.corps, "", choix.mode == "rencontre", function()
		fenetre.fermer()
		Liaison.envoyer("RoueChoix", choix.mode)
	end, { LayoutOrder = i, Size = UDim2.new(1, -10, 0, 84), TextSize = 22, RichText = true })
	-- L'explication est dans le bouton : à part, il faudrait faire défiler la fenêtre sur un téléphone. 0,73 : 16 pixels à côté de 22.
	bouton.Text = `{choix.nom}\n<font size="{math.round(bouton.TextSize * 0.73)}">{choix.detail}</font>`
end
Liaison.ecouter("RoueChoisir", fenetre.ouvrir)

-- 5. À bord : la question en haut, deux boutons en bas.
local cabine: Instance? = nil -- celle où l'on est assis
local suivi: RBXScriptConnection? = nil
local vuEnHaut = false
local function ranger() end -- retire « Encore un tour ? »
-- Pour se parler, il faut voir les visages : une lumière entre les passagers, à hauteur des yeux.
-- Seulement dans sa cabine à soi : douze qui bougent coûteraient cher.
local lampe = Interface.creer("Attachment", nil, { Position = Vector3.new(0, -2, 0) })
Interface.creer("PointLight", lampe, { Color = Color3.fromRGB(255, 224, 178), Range = 10, Brightness = 1.5 })

local bandeau = Interface.bandeau(10)
local loupe = Interface.creer("UIScale", bandeau)
local rangee = Interface.rangee(10)
local attente = false -- la question vient de changer : le serveur en refuserait déjà une autre
local autre = Interface.bouton(rangee, "Autre question", true, function()
	if not attente then
		Liaison.envoyer("RoueQuestion")
	end
end, { LayoutOrder = 1 })
local function descendre()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping) -- comme le bouton de saut ; Maneges repose ensuite sur le quai
	end
end
Interface.bouton(rangee, "Descendre", false, descendre, { LayoutOrder = 2, Size = UDim2.fromOffset(140, 48) }) -- 140 : à 150, elle toucherait le saut sur un petit téléphone

-- Une longue question est coupée près de son milieu : sinon, son dernier mot finit tout seul sur la deuxième ligne.
local function enDeuxLignes(question: string): string
	local milieu, coupe = #question / 2, nil
	for espace in question:gmatch("() ") do
		if not coupe or math.abs(espace - milieu) < math.abs(coupe - milieu) then
			coupe = espace
		end
	end
	return if #question > 40 then question:sub(1, coupe - 1) .. "\n" .. question:sub(coupe + 1) else question
end

local numero = 0
local function montrerQuestion()
	numero += 1
	local n = numero
	local question = Roue.QUESTIONS[(cabine :: Instance):GetAttribute("Question")]
	bandeau.Text = if question then enDeuxLignes(question) else ""
	bandeau.Visible = question ~= nil
	if not Anim.reduites() then
		loupe.Scale = 1.1
		TweenService:Create(loupe, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	attente = true
	autre.TextTransparency = 0.6
	task.delay(Roue.DELAI_QUESTION, function()
		if numero == n then
			attente = false
			autre.TextTransparency = 0
		end
	end)
end

local function monter(dans: Instance?)
	if cabine == dans then
		return
	end
	if suivi then
		suivi:Disconnect()
		suivi = nil
	end
	ranger()
	cabine, vuEnHaut = dans, false
	bandeau.Visible = false
	rangee.Visible = dans ~= nil
	lampe.Parent = if dans then (dans :: any).Pivot else nil
	if dans then
		suivi = dans:GetAttributeChangedSignal("Question"):Connect(montrerQuestion)
		montrerQuestion()
	end
end
local function surPersonnage(perso: Model)
	monter(nil)
	local humanoid = perso:WaitForChild("Humanoid") :: Humanoid
	humanoid.Seated:Connect(function(assis, siege)
		monter(if assis and siege and siege:IsDescendantOf(roue.Cabines) then siege.Parent else nil)
	end)
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function() -- « Seated » arrive parfois avant que le siège soit connu (défaut de Roblox)
		local siege = humanoid.SeatPart
		if humanoid.Sit and siege and siege:IsDescendantOf(roue.Cabines) then
			monter(siege.Parent)
		end
	end)
	humanoid.Died:Connect(function()
		monter(nil)
	end)
end
player.CharacterAdded:Connect(surPersonnage)
if player.Character then
	surPersonnage(player.Character)
end

-- De retour en bas après être passé en haut, on propose de descendre. Sans réponse, le voyage continue.
Anim.ajouter(centre.Position, function(maintenant)
	local n = cabine and tonumber(cabine.Name:match("%d+"))
	if not n then
		return
	end
	local hauteur = Roue.hauteur(n, Roue.angle(horaire, maintenant))
	if hauteur > 0.9 then
		vuEnHaut = true
	elseif hauteur < -0.9 and vuEnHaut then
		vuEnHaut = false
		rangee.Visible = false -- sinon, deux boutons « Descendre »
		local function continuer()
			rangee.Visible = cabine ~= nil
		end
		ranger = Demande.poser("Encore un tour ?", {
			{ texte = "Encore un tour", action = continuer },
			{ texte = "Descendre", action = descendre },
		}, 10)
		task.delay(10, continuer)
	end
end, { lente = true })

return nil

-- Feu de camp côté joueur : les flammes, la lumière et le crépitement ; la question au-dessus du feu ; les boutons de ceux
-- qui sont assis ; et la guimauve qui dore, que tout le monde voit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Feu = require(ReplicatedStorage.Commun.Feu)
local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Sons = require(script.Parent.Sons)
local creer = Interface.creer
local player = Players.LocalPlayer
local foyer = Workspace.Carte.Coins.Feu
local TOUR = Anim.TOUR
local PRES = 70 -- studs : plus loin, les flammes sont au repos

-- 1. La question, au-dessus du feu. Sa taille est en studs, plus quelques pixels : encore lisible sur un petit téléphone.
-- Elle est posée plus haut que les flammes et que les visages d'en face, même quand le feu est au plus grand.
local affiche = creer("BillboardGui", foyer.Lueur, {
	Enabled = false, -- on arrive loin du feu : « estomper » l'allume quand on s'approche
	Size = UDim2.new(8, 130, 3, 62),
	SizeOffset = Vector2.new(0, 0.5),
	StudsOffsetWorldSpace = Vector3.new(0, 4, 0),
	LightInfluence = 0,
	ClipsDescendants = false, -- le contour est dessiné juste autour du fond : coupé, il ne se verrait pas
})
local fond = creer("Frame", affiche, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Interface.couleur("nuit"), BorderSizePixel = 0 })
Interface.entourer(fond, { coin = 14, bord = "FFB066", trait = 2, ombres = {} })
local question = Interface.texte(fond, "", { Position = UDim2.new(0.04, 0, 0.06, 0), Size = UDim2.fromScale(0.92, 0.66), TextScaled = true })
local suite = Interface.texte(fond, "", {
	Position = UDim2.fromScale(0.04, 0.74),
	Size = UDim2.fromScale(0.92, 0.2),
	TextScaled = true,
	TextColor3 = Interface.couleur("FFD9A8"),
})
local FONDU = { -- ce qui s'efface quand on s'éloigne, et sa transparence de près
	{ fond, "BackgroundTransparency", 0.15 },
	{ fond:FindFirstChildOfClass("UIStroke"), "Transparency", 0.2 },
	{ question, "TextTransparency", 0 },
	{ suite, "TextTransparency", 0 },
}
local LOIN, FIN = 45, 50 -- studs
local efface = -1
local function estomper()
	local distance = ((Workspace.CurrentCamera :: Camera).CFrame.Position - foyer.Lueur.Position).Magnitude
	local voulu = math.clamp((distance - LOIN) / (FIN - LOIN), 0, 1)
	if voulu ~= efface then
		efface = voulu
		affiche.Enabled = voulu < 1
		for _, f in FONDU do
			f[1][f[2]] = f[3] + (1 - f[3]) * voulu
		end
	end
end

local function ecrire()
	local numero = foyer:GetAttribute("FeuQuestion")
	if not numero then
		return -- le serveur n'a pas encore posé la première
	end
	question.Text = Feu.QUESTIONS[numero]
	local pour, voulu = foyer:GetAttribute("FeuPour"), Feu.majorite(foyer:GetAttribute("FeuAssis"))
	local reste = math.max(0, foyer:GetAttribute("FeuFin") - Workspace:GetServerTimeNow())
	suite.Text = if pour >= voulu then "Nouvelle question dans un instant…"
		elseif pour > 0 then `{pour} voix sur {voulu} pour changer`
		elseif reste > 60 then `Nouvelle question dans {math.ceil(reste / 60)} min`
		else `Nouvelle question dans {math.ceil(reste)} s`
end
for _, attribut in { "FeuQuestion", "FeuPour", "FeuAssis", "FeuFin" } do
	foyer:GetAttributeChangedSignal(attribut):Connect(ecrire)
end
task.spawn(function()
	while true do
		ecrire()
		task.wait(1)
	end
end)

-- 2. Le feu grandit et rapetisse en douceur avec le nombre de joueurs assis. Animations réduites : flammes et lumière fixes.
local centre = foyer.Flammes.Flamme1.Pivot.CFrame -- le pied des flammes, au milieu
local flammes: { Anim.Groupe } = {}
for _, flamme in foyer.Flammes:GetChildren() do
	table.insert(flammes, Anim.groupe(flamme, flamme.Pivot.CFrame))
end
local braises, cendres = foyer.Braises:GetChildren(), {}
for i, braise in braises do
	cendres[i] = braise.CFrame
end
local lumiere = foyer.Lueur.PointLight :: PointLight
local FORCE = lumiere.Brightness
local TAILLE = Feu.taille(0) -- celle des flammes de la carte
local taille, vu, repos = TAILLE, 0, false

Anim.ajouter(centre.Position, function(heure, simple)
	estomper()
	local voulue = Feu.taille(foyer:GetAttribute("FeuAssis") or 0)
	if simple and repos and taille == voulue then
		return
	end
	repos = simple
	taille = if simple then voulue else voulue + (taille - voulue) * 0.2 ^ (heure - vu) -- 80 % du chemin en une seconde
	vu = heure
	lumiere.Range = Feu.portee(taille)
	lumiere.Brightness = FORCE * (if simple then 1 else Feu.lueur(heure))
	for i, flamme in flammes do
		local place = centre:ToObjectSpace(flamme.pivot)
		local cadre, gonfle = centre * CFrame.new(place.Position * taille / TAILLE) * place.Rotation, taille / TAILLE
		if not simple then
			local t = Anim.cycle(heure + i * 0.7, 1.1 + i * 0.13) * TOUR
			cadre *= CFrame.Angles(0.09 * math.sin(t), 0.16 * math.sin(t + i), 0.07 * math.cos(t))
			gonfle *= 1 + 0.07 * math.sin(t + 2)
		end
		Anim.placer(flamme, cadre, gonfle)
	end
	for i, braise in braises do -- de la cendre jusqu'au-dessus des flammes, en tournant un peu
		local v = if simple then 0 else Anim.cycle(heure + i * 0.41, 3.2)
		local place = centre:ToObjectSpace(cendres[i])
		braise.Transparency = math.max(0, 2 * v - 1)
		Anim.poser(braise, centre * CFrame.Angles(0, 1.5 * v, 0) * place * CFrame.new(0, 6 * v * taille, 0))
	end
end, { deLoin = true, portee = PRES })

Sons.musique("crepitement", foyer.Lueur, "Sons")

-- 3. La guimauve de chacun dore petit à petit, puis prend feu. Retirée, le serveur lui donne sa couleur pour de bon.
local EN_FEU = Feu.CUISSONS[3].fin
Anim.ajouter(centre.Position, function(heure)
	for _, joueur in Players:GetPlayers() do
		local objet = joueur.Character and joueur.Character:FindFirstChildOfClass("Tool")
		local debut = objet and objet:GetAttribute("FeuGrille")
		local guimauve, flamme = objet and objet:FindFirstChild("Guimauve__Var"), objet and objet:FindFirstChild("Guimauve__BraiseN")
		if debut and guimauve and flamme then
			guimauve.Color = Feu.couleur(heure - debut)
			flamme.Transparency = if heure - debut < EN_FEU then 1 else 0
		end
	end
end, { lente = true, portee = PRES })

Liaison.ecouter("FeuGuimauve", function(joueur, cuisson)
	local objet = joueur and joueur.Character and joueur.Character:FindFirstChildOfClass("Tool")
	local poignee = objet and objet:FindFirstChild("Handle")
	if poignee and not Anim.loin(centre.Position, PRES) then
		Sons.jouer(if cuisson == "brulee" then "pouf" else "plop", poignee)
		if cuisson == "doree" then
			poignee.Etincelles:Emit(8)
		end
	end
end)

-- 4. Assis au feu : changer de question, et griller une guimauve.
local rangee = Interface.rangee(15)
local dernier = 0
local autre = Interface.bouton(rangee, "Autre question", false, function()
	local maintenant = os.clock()
	if maintenant - dernier > 0.5 then -- un doigt qui tremble voterait, puis retirerait son vote
		dernier = maintenant
		Liaison.envoyer("FeuAutre", foyer:GetAttribute("FeuQuestion"), player:GetAttribute("FeuVote") == nil)
	end
end, { LayoutOrder = 1, Size = UDim2.fromOffset(140, 48), TextSize = 16 })
local griller = Interface.bouton(rangee, "Griller une guimauve", true, function()
	Liaison.envoyer("FeuGriller")
end, { LayoutOrder = 2, TextSize = 16 })

-- Pendant la cuisson : une barre aux couleurs de la guimauve, un trait qui avance, et le bon moment encadré.
local cuisine = creer("Frame", Interface.bas, {
	LayoutOrder = 15,
	AutomaticSize = Enum.AutomaticSize.XY,
	Size = UDim2.new(),
	BackgroundTransparency = 1,
	Visible = false,
})
Interface.liste(cuisine, false)
local consigne = Interface.pancarte(cuisine, "", { LayoutOrder = 0 }) -- pas en haut de l'écran : elle y cacherait la question
local barre = creer("Frame", cuisine, { LayoutOrder = 1, Size = UDim2.fromOffset(300, 30), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 })
Interface.entourer(barre, { coin = 12, bord = "texte", trait = 2, ombres = {} })
local teintes = {}
for i, c in Feu.COULEURS do
	teintes[i] = ColorSequenceKeypoint.new(c[1] / Feu.CUISSON, Color3.fromHex(c[2]))
end
creer("UIGradient", barre, { Color = ColorSequence.new(teintes) })
local tot, tard = Feu.CUISSONS[1].fin / Feu.CUISSON, Feu.CUISSONS[2].fin / Feu.CUISSON
local zone = creer("Frame", barre, { Position = UDim2.new(tot, 0, 0, -4), Size = UDim2.new(tard - tot, 0, 1, 8), BackgroundTransparency = 1 })
Interface.entourer(zone, { coin = 8, bord = "3DDC84", trait = 4, ombres = {} })
local repere = creer("Frame", barre, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.new(0, 10, 1, 18),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ZIndex = 2,
})
Interface.entourer(repere, { coin = 5, bord = "nuit", trait = 2, ombres = {} })
local commandes = Interface.rangee(2, cuisine)
commandes.Visible = true
Interface.bouton(commandes, "Retirer", true, function()
	local heure, debut = Workspace:GetServerTimeNow(), player:GetAttribute("FeuGrille")
	if debut and heure - debut > 1 then -- plus tôt, c'est le deuxième appui d'un doigt pressé sur « Griller »
		Liaison.envoyer("FeuRetirer", heure)
	end
end, { Size = UDim2.fromOffset(240, 56) })

local CONSIGNES = { blanche = "Attends qu'elle soit dorée…", doree = "Elle est dorée : retire-la !", brune = "Elle brunit, vite !", brulee = "Elle a pris feu !" }
RunService.PreRender:Connect(function()
	local debut = player:GetAttribute("FeuGrille")
	if debut then
		local t = math.clamp(Workspace:GetServerTimeNow() - debut, 0, Feu.CUISSON)
		repere.Position = UDim2.fromScale(t / Feu.CUISSON, 0.5)
		consigne.Text = CONSIGNES[Feu.cuisson(t).nom]
	end
end)

local function montrer()
	local grille = player:GetAttribute("FeuGrille") ~= nil
	rangee.Visible = player:GetAttribute("FeuPlace") == true and not grille
	griller.Visible = player:GetAttribute("BuvettePlat") == nil -- d'abord manger ou offrir celle qu'on a
	autre.Text = if player:GetAttribute("FeuVote") then "Annuler mon vote" else "Autre question"
	cuisine.Visible = grille
end
for _, attribut in { "FeuPlace", "FeuVote", "FeuGrille", "BuvettePlat" } do
	player:GetAttributeChangedSignal(attribut):Connect(montrer)
end
montrer()

return nil

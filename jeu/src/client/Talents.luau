-- Scène de talents, côté joueur : les danses, la musique, les étoiles, le rideau et le projecteur. Le reste est dans Scene.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Megaphone = require(ReplicatedStorage.Commun.Megaphone)
local Talents = require(ReplicatedStorage.Commun.Talents)
local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Poste = require(script.Parent.Poste)
local Scene = require(script.Parent.Scene)
local Sons = require(script.Parent.Sons)
local couleur, creer = Interface.couleur, Interface.creer
local player = Players.LocalPlayer
local MUET = "SansTalents"

local place: Scene.Place

-- 1. Les danses. Roblox range les siennes dans le script « Animate » qu'il met dans chaque corps : aucun numéro à coller ici.
-- Jouées par l'appareil de celui qui danse, elles se voient chez tout le monde.
local DANSES = { "dance", "dance2", "dance3" }
local boutonsDanse: { TextButton } = {}
local danse, piste = 0, nil :: AnimationTrack?
-- Une piste par danse, pour ce corps-là : chaque chargement en ajoute une, et un corps n'en accepte que 256.
local danseur, pistes = nil :: Model?, {} :: { [string]: AnimationTrack }
-- Le repos du corps, arrêté tant qu'on danse : notre « Priority » n'arrive pas toujours chez les autres, qui verraient les deux mélangés.
local debout: AnimationTrack? = nil

local function charger(nom: string): AnimationTrack?
	local perso = player.Character
	if perso ~= danseur then
		danseur, pistes = perso, {}
	end
	local animate = perso and perso:FindFirstChild("Animate") :: any
	local animator = perso and perso:FindFirstChildWhichIsA("Animator", true) :: Animator?
	local dossier = animate and animate:FindFirstChild(nom)
	local animation = dossier and dossier:FindFirstChildWhichIsA("Animation")
	if animator and animation then
		local p = pistes[nom] or animator:LoadAnimation(animation)
		pistes[nom] = p
		p.Looped = true
		p.Priority = Enum.AnimationPriority.Action
		for _, autre in animator:GetPlayingAnimationTracks() do
			local a = autre.Animation
			if autre.IsPlaying and a and a.Parent == animate:FindFirstChild("idle") then
				autre:Stop()
				debout = autre
			end
		end
		p:Play()
		return p
	elseif animate and animate:FindFirstChild("PlayEmote") then
		local _, p = animate.PlayEmote:Invoke(nom) -- la même danse, lancée par le script de Roblox
		return p
	end
	return nil
end

-- 0 : on s'arrête.
local function danser(n: number)
	if piste then
		piste:Stop()
		piste = nil
	end
	if n == 0 and debout then
		if danseur and danseur.Parent then
			debout:Play()
		end
		debout = nil
	end
	danse = n
	for i, bouton in boutonsDanse do
		bouton.Text = if i == n then "Arrêter" else `Danse {i}`
	end
	if n > 0 then
		local p = charger(DANSES[n])
		if danse ~= n then -- il a déjà changé d'avis, ou quitté la scène
			if p then
				p:Stop()
			end
		elseif p then
			piste = p
		else
			danser(0)
			Interface.afficher("Ton avatar ne connaît pas cette danse. Fais la tienne en paroles !")
		end
	end
end

-- 2. La file, le passage, le public et l'écran : voir Scene.luau.
local boutonMusique: TextButton
place = Scene.ouvrir("Talents", MUET, Talents, {
	choisir = "Choisis ton numéro",
	titre = "Scène de talents",
	couper = "Couper la scène pour moi",
	remettre = "Remettre la scène",
	enseigne = "TALENTS",
	parleur = "EN SCÈNE",
	entendu = "On t'entend jusqu'au dernier banc !",
	ecrire = "Écris dans la discussion : le public te lira sur l'écran !",
	repos = function()
		local meilleur = place.scene:GetAttribute("Meilleur")
		return "Montre ton talent !", if meilleur then "Meilleur du moment : " .. meilleur else ""
	end,
	apres = function(bilan)
		local note, moyenne = place.scene:GetAttribute("Note"), place.scene:GetAttribute("Moyenne")
		if note then
			return Megaphone.temps(note - Workspace:GetServerTimeNow()), "Donnez vos étoiles !", bilan
		end
		return "", if moyenne then Talents.sur5(moyenne) else "Merci pour ce passage !", place.scene:GetAttribute("Mot") or bilan
	end,
	monter = function(theme)
		for _, bouton in boutonsDanse do
			bouton.Visible = theme.danse == true
		end
		place.boutonIdee.Visible = not theme.danse -- trois boutons au plus : chaque danse apporte sa nouvelle idée
		boutonMusique.Visible = theme.musique == true
		if theme.danse then
			-- Une demi-seconde : sa marche s'arrête, le repos du corps commence, et la danse peut prendre sa place.
			task.delay(0.5, function()
				if danse == 0 and player:GetAttribute("Activite") == "Talents" then
					danser(1)
				end
			end)
		end
		return function()
			danser(0)
		end
	end,
})
local scene, centre = place.scene, place.centre
for i in DANSES do
	table.insert(boutonsDanse, Interface.bouton(place.rangee, `Danse {i}`, false, function()
		place.autreIdee()
		danser(if danse == i then 0 else i)
	end, { LayoutOrder = i, Size = UDim2.fromOffset(130, 56) }))
end
boutonMusique = Interface.bouton(place.rangee, "", false, function()
	Liaison.envoyer("TalentsMusique", not scene:GetAttribute("Musique"))
end, { LayoutOrder = 4 })

-- 3. Les étoiles : cinq gros boutons. À la manette, la croix : moins et plus.
-- Dessinées, car aucune police du jeu n'a ce caractère : dix bâtons ronds suivent le contour, un disque remplit le milieu.
-- Tout en parts du bouton, qui est carré : en pixels, Roblox arrondirait, et les bâtons ne se toucheraient plus.
local function etoile(parent: Instance, rayon: number): (Color3) -> ()
	local pieces: { Frame } = {}
	local function piece(a: Vector2, b: Vector2, epaisseur: number)
		local milieu, trait = (a + b) / 2, b - a
		local p = creer("Frame", parent, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + milieu.X, 0.5 + milieu.Y),
			Size = UDim2.fromScale(trait.Magnitude + epaisseur, epaisseur),
			Rotation = math.deg(math.atan2(trait.Y, trait.X)),
			BorderSizePixel = 0,
		})
		creer("UICorner", p, { CornerRadius = UDim.new(0.5, 0) })
		table.insert(pieces, p)
	end
	local function pointe(i: number): Vector2
		local angle, r = i * math.pi / 5 - math.pi / 2, if i % 2 == 0 then rayon * 0.85 else rayon * 0.4
		return Vector2.new(math.cos(angle), math.sin(angle)) * r
	end
	piece(Vector2.zero, Vector2.zero, rayon * 1.04)
	for i = 0, 9 do
		piece(pointe(i), pointe(i + 1), rayon * 0.3)
	end
	return function(teinte)
		for _, p in pieces do
			p.BackgroundColor3 = teinte
		end
	end
end

local vote: { fin: number, nom: string, note: number? }? = nil
local carte = creer("Frame", Interface.bas, {
	LayoutOrder = 29,
	Size = UDim2.new(),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundTransparency = 1,
	Visible = false,
})
Interface.liste(carte, false, { Padding = UDim.new(0, 8) })
local question = Interface.pancarte(carte, "", { LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromOffset(304, 44), TextSize = 16 })
local rang = creer("Frame", carte, { LayoutOrder = 2, Size = UDim2.fromOffset(304, 56), BackgroundTransparency = 1 })
local etoiles: { any } = {}

local function noter(note: number)
	local v = vote
	if v then
		v.note = note
		Liaison.envoyer("TalentsNote", v.fin, note)
	end
end
for n = 1, 5 do
	local bouton = Interface.bouton(rang, "", false, function()
		noter(n)
	end, { Name = "Etoile" .. n, Position = UDim2.fromOffset((n - 1) * 62, 0), Size = UDim2.fromOffset(56, 56) })
	local peindre = etoile(bouton, 0.45)
	etoiles[n] = { peindre = peindre, chiffre = Interface.texte(bouton, tostring(n), { Size = UDim2.fromScale(1, 1), TextSize = 16 }) }
end
local croix = Interface.rangee(3, carte)
for i, texte in { "Moins", "Plus" } do
	Interface.bouton(croix, texte, false, function()
		local note = vote and vote.note
		noter(if note then math.clamp(note + (if i == 1 then -1 else 1), 1, 5) else 3)
	end, { LayoutOrder = i, Size = UDim2.fromOffset(120, 48) })
end
Liaison.ecouter("TalentsNoter", function(fin, nom)
	vote = { fin = fin, nom = nom }
end)

-- 4. Ce qui change de temps en temps : la musique, le micro et les étoiles.
local musique: Sound? = nil
local joue, micro = false, true
local piedDeMicro: { { part: BasePart, transparence: number } } = {}
for _, objet in scene.Micro:GetDescendants() do
	if objet:IsA("BasePart") then
		table.insert(piedDeMicro, { part = objet, transparence = objet.Transparency })
	end
end

Anim.ajouter(centre.Position, function(maintenant)
	local enScene = place.enCours(maintenant) ~= nil
	local enMusique = enScene and scene:GetAttribute("Musique") == true and not player:GetAttribute(MUET)
	if enMusique ~= joue then
		joue = enMusique
		local son = musique
		musique = if joue then Sons.musique("talents", centre) else nil
		if son and not joue then
			TweenService:Create(son, TweenInfo.new(0.8), { Volume = 0 }):Play()
			task.delay(1, son.Destroy, son)
		end
	end
	boutonMusique.Text = `Musique : {if scene:GetAttribute("Musique") then "oui" else "non"}`

	-- On danse sans pied de micro.
	local avecMicro = not (enScene and Talents.THEMES[scene:GetAttribute("Theme")].danse)
	if avecMicro ~= micro then
		micro = avecMicro
		for _, p in piedDeMicro do
			p.part.Transparency = if micro then p.transparence else 1
		end
	end

	local v = vote
	if v and maintenant >= v.fin then
		vote, v = nil, nil
	end
	local note = v and v.note
	carte.Visible = v ~= nil and not player:GetAttribute(MUET) and not Poste.occupe() and not Anim.loin(centre.Position, Talents.PUBLIC)
	place.reactions = not carte.Visible -- d'abord les étoiles : les deux à la fois couvriraient la scène
	if v and carte.Visible then
		local reste = math.ceil(v.fin - maintenant)
		question.Text = if note then `Merci ! Tu peux changer d'avis : {reste} s` else `Tes étoiles pour {v.nom} ? {reste} s`
		croix.Visible = Interface.manette()
		for n, e in etoiles do
			local allumee = n <= (note or 0)
			e.peindre(couleur(if allumee then "jaune" else "8A7FC4"))
			e.chiffre.TextColor3 = couleur("nuit")
		end
	end
end, { lente = true, deLoin = true })

-- 5. Ce qui bouge : le rideau et le projecteur.
local FERME, REPOS, OUVERT = 1, 0.5, 0.16 -- largeur de chaque pan, en part de sa largeur entière
local largeur = 0
local pans = {}
for _, pan in scene.Rideau:GetChildren() do
	table.insert(pans, Anim.groupe(pan, pan.Pivot.CFrame))
end
local tete = scene.Projecteur.Tete
local axe = tete.Pivot.CFrame :: CFrame
local repos = axe.Position + axe.LookVector * 20 - Vector3.new(0, 4, 0)
local groupeTete, faisceau = Anim.groupe(tete, axe), Anim.groupe(scene.Projecteur.Faisceau, axe)
for _, p in faisceau.pieces do
	p.part.Transparency = 0.93
end
local avant, cible, eclat = 0, repos, 0

Anim.ajouter(centre.Position, function(maintenant, simple)
	local dt = math.min(maintenant - avant, 0.1)
	avant = maintenant
	local vedette = place.enCours(maintenant)
	local function vers(secondes: number): number -- la part du chemin à faire pendant cette image
		return if simple then 1 else 1 - math.exp(-dt / secondes)
	end

	-- Fermé quand on appelle quelqu'un et quand on note, ouvert pendant le passage.
	local but = if vedette then OUVERT elseif scene:GetAttribute("Parleur") or scene:GetAttribute("Appel") then FERME else REPOS
	if math.abs(but - largeur) > 0.001 then
		largeur += (but - largeur) * vers(0.5)
		for _, pan in pans do
			for _, p in pan.pieces do
				p.part.Size = p.taille * Vector3.new(largeur, 1, 1)
				Anim.poser(p.part, pan.pivot * CFrame.new(p.cf.X * largeur, p.cf.Y, p.cf.Z) * p.cf.Rotation)
			end
		end
	end

	-- Le projecteur glisse vers celui qui passe, et s'allume en douceur.
	local corps = vedette and vedette.Character and vedette.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local vise, force = if corps then corps.Position else repos, if corps then 1 else 0
	if (vise - cible).Magnitude > 0.02 or math.abs(force - eclat) > 0.005 then
		cible = cible:Lerp(vise, vers(0.7))
		eclat += (force - eclat) * vers(0.6)
		local cadre = CFrame.lookAt(axe.Position, cible)
		Anim.placer(groupeTete, cadre)
		Anim.placer(faisceau, cadre, math.max(1, 20 * eclat)) -- vingt fois trop petit dans la carte : caché dans la lampe
		tete.Lampe.SpotLight.Brightness = 3 * eclat
	end
end)

return nil

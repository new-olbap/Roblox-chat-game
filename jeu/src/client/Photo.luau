-- Photomaton côté joueur : les choix, le 3-2-1, l'éclair doux, la bande et l'album. Tout se décide sur le serveur (serveur/Photo.luau).
local CaptureService = game:GetService("CaptureService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Photo = require(ReplicatedStorage.Commun.Photo)
local Anim = require(script.Parent.Anim)
local Bande = require(script.Parent.Bande)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Poste = require(script.Parent.Poste)
local Sons = require(script.Parent.Sons)

local player = Players.LocalPlayer
local cabine = Workspace.Carte.Photomaton
local centre = cabine.Centre :: BasePart
local creer = Interface.creer
local MILIEU = Vector2.new(0.5, 0.5)

-- 1. Le mur du fond de la cabine : tout le monde voit le fond choisi.
local mur = cabine.Ecran:FindFirstChildOfClass("SurfaceGui")
local function peindre()
	mur:ClearAllChildren()
	Bande.fond(mur, cabine:GetAttribute("Fond") or 1)
end
cabine:GetAttributeChangedSignal("Fond"):Connect(peindre)
peindre()

-- 2. Le viseur, sous les boutons : le cadre choisi autour de l'écran, le voile blanc, le 3-2-1.
local viseur = creer("ScreenGui", Interface.gui.Parent, {
	Name = "Viseur",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.None,
	DisplayOrder = 5,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
})
local voile = creer("Frame", viseur, {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 2,
})
local gros = Interface.titre(viseur, "", {
	AnchorPoint = MILIEU,
	Position = UDim2.fromScale(0.5, 0.63), -- devant les corps plutôt que devant les visages
	Size = UDim2.fromOffset(200, 130),
	TextSize = 110,
	ZIndex = 3,
})
local grossir = creer("UIScale", gros)

-- 3. En bas : fond et cadre pour tous, pose pour soi. Chaque appui passe au choix suivant.
local consigne = Interface.bandeau(10, { TextSize = 16 });
(consigne:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint).MaxSize = Vector2.new(400, 110)
local choix, accord = Interface.rangee(10), Interface.rangee(11)
local CHOIX = {
	Fond = { liste = Photo.FONDS, source = cabine, attribut = "Fond", ordre = 1 },
	Cadre = { liste = Photo.CADRES, source = cabine, attribut = "Cadre", ordre = 2 },
	Pose = { liste = Photo.POSES, source = player, attribut = "PhotoPose", ordre = 3 },
} :: { [string]: any }
for nom, c in CHOIX do
	c.bouton = Interface.bouton(choix, "", false, function()
		Liaison.envoyer("Photo" .. nom, (c.source:GetAttribute(c.attribut) or 0) % #c.liste + 1)
	end, { LayoutOrder = c.ordre, Size = UDim2.fromOffset(150, 56), TextSize = 16 })
end
local accepter = Interface.bouton(accord, "D'accord", true, function()
	Liaison.envoyer("PhotoAccord", true)
end, { Size = UDim2.fromOffset(200, 52), TextSize = 20 })
local attendre = Interface.bouton(accord, "Attendez-moi !", false, function()
	Liaison.envoyer("PhotoAccord", false)
end)

-- Ceux qui sont dans la cabine, de gauche à droite.
local function presents(): { Player }
	local qui = {}
	for id in string.gmatch(cabine:GetAttribute("Qui") or "", "[^,]+") do
		local p = Players:GetPlayerByUserId(tonumber(id) :: number)
		if p then
			table.insert(qui, p)
		end
	end
	return qui
end
local prises = 0 -- photos déjà faites dans cette séance
local function ecrire(qui: { Player })
	local etat, pret = cabine:GetAttribute("Etat"), player:GetAttribute("PhotoAccord") == true
	for nom, c in CHOIX do
		c.bouton.Text = `{nom}\n{c.liste[c.source:GetAttribute(c.attribut)] or ""}`
		c.bouton.Visible = etat == "choix" or (nom == "Pose" and etat == "photos")
	end
	choix.Visible, accord.Visible = true, etat == "choix"
	accepter.Visible, attendre.Visible = not pret, pret
	consigne.Visible = etat == "choix" or etat == "photos"
	if etat == "photos" then
		consigne.Text = if prises == 0 then "Souriez !" else `Photo {prises} sur {Photo.PHOTOS}`
	elseif not pret then
		consigne.Text = if #qui > 1
			then "Prêt ? Tes voisins pourront garder ton personnage et ton pseudo sur leur bande."
			else "Prêt pour la photo ? Ton personnage et ton pseudo seront sur la bande."
	else
		local attendus = {}
		for _, p in qui do
			if not p:GetAttribute("PhotoAccord") then
				table.insert(attendus, { nom = p.DisplayName })
			end
		end
		consigne.Text = if #attendus > 0 then `On attend {Photo.noms(attendus)}.` else "C'est parti !"
	end
end

-- 4. Le 3-2-1, l'éclair et la lampe suivent l'heure du serveur : tous les voient ensemble. Une photo toutes les 2,5 s, un éclair par photo.
local lampe = cabine.Lampe:FindFirstChildOfClass("PointLight") :: PointLight
local LUMIERE = lampe.Brightness
local dernier = 0 -- le dernier chiffre ou la dernière photo entendus
Anim.ajouter(centre.Position, function(heure, simple)
	local depart = if cabine:GetAttribute("Etat") == "photos" then cabine:GetAttribute("Depart") else math.huge
	prises = Photo.prises(depart, heure)
	local age = heure - depart - math.max(0, prises - 1) * Photo.ECART -- depuis la dernière photo ; négatif pendant le rebours
	local moment = if prises > 0 then prises elseif age > -Photo.REBOURS then math.floor(age) else 0
	if moment ~= dernier then
		dernier = moment
		if moment ~= 0 and (moment < 0 or age < 0.5) then
			Sons.jouer(if moment < 0 then "rebours" else "declic", if viseur.Enabled then nil else centre)
		end
	end
	gros.Text = if moment < 0 then tostring(-moment) else ""
	grossir.Scale = if moment < 0 and not simple then 1 + 0.3 * math.max(0, 1 - 4 * (age % 1)) else 1
	voile.BackgroundTransparency = 1 - (if simple then 0 else Photo.voile(age))
	lampe.Brightness = LUMIERE * (if simple or prises == 0 then 1 else 1 + 0.6 * math.max(0, 1 - age))
end, { portee = 100 })

-- 5. La bande en grand. Dans la cabine : garder, enregistrer, encore. Depuis l'album : supprimer, enregistrer, retour.
local bande: Frame? = nil
local vue: Photo.Fiche? = nil
local encore, gardee, sure = false, false, false
local fenetre = Interface.fenetre("Bande de photos", function()
	if bande then
		bande:Destroy()
		bande = nil
	end
	GuiService.TouchControlsEnabled = not viseur.Enabled
	if not encore and viseur.Enabled then -- encore éteint quand on entre avec une bande de l'album ouverte : là, on reste
		Poste.quitter() -- « Fermer » : on a fini, la cabine se libère
	end
end)
fenetre.cadre.Size = UDim2.fromScale(0.98, 0.98);
(fenetre.cadre:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint).MaxSize = Vector2.new(1400, 700)
fenetre.corps.Visible = false
local place = creer("Frame", fenetre.cadre, { -- entre le titre (58 pixels) et les boutons (70)
	AnchorPoint = MILIEU,
	Position = UDim2.new(0.5, 0, 0.5, -6),
	Size = UDim2.new(1, -24, 1, -132),
	BackgroundTransparency = 1,
})
creer("UIAspectRatioConstraint", place, { AspectRatio = Bande.RAPPORT })

-- Un jeu ne peut rien écrire lui-même sur l'appareil. Il prend une capture d'écran, puis Roblox ouvre le partage de l'appareil, où se trouve
-- « Enregistrer l'image ». Si le compte n'a pas droit au partage : la galerie de captures du menu de Roblox.
local grand = creer("ScreenGui", Interface.gui.Parent, {
	Name = "Capture",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.None,
	DisplayOrder = 100, -- devant toute l'interface du jeu
	Enabled = false,
})
local feuille = creer("Frame", creer("Frame", grand, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Interface.couleur("nuit"), BorderSizePixel = 0 }), {
	AnchorPoint = MILIEU,
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.96, 0.9),
	BackgroundTransparency = 1,
})
creer("UIAspectRatioConstraint", feuille, { AspectRatio = Bande.RAPPORT })

local function capturer(): any
	local fini, prise = false, nil :: any
	local ok = pcall(function()
		CaptureService:TakeScreenshotCaptureAsync(function(resultat, capture) -- rien de plus ici : une erreur y ferait planter Roblox
			prise = if resultat == Enum.ScreenshotCaptureResult.Success then capture else nil
			fini = true
		end, { UICaptureMode = Enum.UICaptureMode.All })
	end)
	local limite = os.clock() + 5
	while ok and not fini and os.clock() < limite do
		task.wait()
	end
	return prise
end
-- La capture prend aussi ce que Roblox dessine : sa discussion et son menu couvriraient un coin de la bande.
local function roblox(visible: boolean)
	pcall(StarterGui.SetCore, StarterGui, "TopbarEnabled", visible)
end
local function enregistrer()
	local b = bande
	if not b or grand.Enabled then
		return
	end
	b.Parent = feuille
	grand.Enabled = true
	roblox(false)
	task.wait(0.3) -- le temps que la bande soit redessinée en grand
	local prise = capturer()
	roblox(true)
	grand.Enabled = false
	if bande == b then
		b.Parent = place
	end
	local ok = prise ~= nil
		and pcall(function()
			local sait, regles = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
			if sait and regles.IsContentSharingAllowed then
				CaptureService:PromptShareCapture(Content.fromObject(prise), "", function() end, function() end)
			else
				CaptureService:PromptSaveCapturesToGallery({ prise }, function() end)
			end
		end)
	if not ok then
		Interface.afficher("Roblox n'a pas pu enregistrer l'image. Fais une capture d'écran de la bande !")
	end
end

local ouvrirAlbum: () -> ()
local function bouton(ordre: number, texte: string, fort: boolean, action: () -> ()): TextButton
	return Interface.bouton(fenetre.pied, texte, fort, action, { LayoutOrder = ordre, Size = UDim2.new(1 / 3, -7, 0, 48), TextSize = 16 })
end
local garder = bouton(1, "", true, function()
	if not gardee then
		Liaison.envoyer("PhotoGarder")
	end
end)
local prendre = bouton(2, "Enregistrer l'image", false, enregistrer)
local refaire = bouton(3, "Encore", false, function()
	encore = true
	fenetre.fermer()
	encore = false
	if cabine:GetAttribute("Etat") == "bande" then -- sinon un ami l'a déjà demandé : on le rejoint
		Liaison.envoyer("PhotoEncore")
	end
end)
local supprimer, retour, oui, non
local function ranger(deLAlbum: boolean)
	garder.Text = if gardee then "Gardée !" else "Garder dans mon album"
	garder.Visible, refaire.Visible = not deLAlbum, not deLAlbum
	supprimer.Visible, retour.Visible = deLAlbum and not sure, deLAlbum and not sure
	oui.Visible, non.Visible = sure, sure
	prendre.Visible = not sure
	if Interface.manette() then
		GuiService:Select(fenetre.cadre) -- le bouton choisi vient peut-être de se cacher
	end
end
supprimer = bouton(3, "Supprimer", false, function()
	sure = true
	ranger(true)
end)
retour = bouton(4, "Retour à l'album", false, function()
	ouvrirAlbum()
end)
non = bouton(5, "Non, la garder", false, function()
	sure = false
	ranger(true)
end)
oui = bouton(6, "Oui, la supprimer", false, function()
	Liaison.envoyer("PhotoSupprimer", (vue :: Photo.Fiche).t)
	ouvrirAlbum()
end)
oui.SelectionOrder = 1 -- à la manette, on tombe d'abord sur « Non, la garder »
local function montrer(fiche: Photo.Fiche, deLAlbum: boolean)
	fenetre.ouvrir()
	GuiService.TouchControlsEnabled = false -- cette fenêtre prend tout l'écran : le manche et le saut seraient sous ses boutons
	if bande then
		bande:Destroy()
	end
	vue, sure = fiche, false
	bande = Bande.montrer(place, fiche)
	ranger(deLAlbum)
end
Liaison.ecouter("PhotoBande", function(fiche)
	gardee = false
	montrer(fiche, false)
end)

-- 6. L'album, ouvert depuis la cabine ou depuis les réglages.
local album = Interface.fenetre("Mon album photo")
local compte = Interface.texte(album.corps, "", { Size = UDim2.new(1, -10, 0, 48), TextSize = 16 })
local derniere = Interface.bouton(album.pied, "Garder ma dernière bande", true, function()
	Liaison.envoyer("PhotoGarder")
end, { Size = UDim2.new(1, 0, 0, 48) })
local lignes: { TextButton } = {}
local attendu = false
function ouvrirAlbum()
	attendu = true
	Liaison.envoyer("PhotoAlbum")
end
Liaison.ecouter("PhotoAlbum", function(bandes, neuve)
	gardee = neuve == nil
	if fenetre.ouverte() then
		garder.Text = if gardee then "Gardée !" else "Garder dans mon album"
	end
	for _, ligne in lignes do
		ligne:Destroy()
	end
	table.clear(lignes)
	compte.Text = if #bandes == 0
		then "Ton album est vide. Va faire des photos dans la cabine, près de l'entrée !"
		else `{#bandes} bande{if #bandes > 1 then "s" else ""} sur {Photo.ALBUM}`
	for i, fiche in bandes do
		lignes[i] = Interface.bouton(album.corps, `{Photo.date(fiche.t)}\n{Photo.noms(fiche.qui)}`, false, function()
			montrer(fiche, true)
		end, { LayoutOrder = 100 - i, Size = UDim2.new(1, -10, 0, 80), TextSize = 16 }) -- la plus récente en premier
	end
	derniere.Visible = neuve ~= nil
	if attendu and player:GetAttribute("Activite") == nil then -- une réponse en retard ne couvre pas une activité, et ne fait pas sortir de la cabine
		album.ouvrir()
	end
	attendu = false
	if album.ouverte() and Interface.manette() then
		GuiService:Select(album.cadre) -- les lignes viennent d'être refaites
	end
end)
cabine.Album.Voir.Triggered:Connect(function()
	ouvrirAlbum()
end)

-- 7. Dans la cabine : la caméra en face, un peu haute pour laisser le bandeau au-dessus des visages, le champ plus large quand on est nombreux.
local CHAMPS = { 32, 34, 36, 38 } -- degrés, selon le nombre
Poste.quand("Photo", function()
	local dedans, combien, dessin = true, 0, nil :: Frame?
	viseur.Enabled = true
	GuiService.TouchControlsEnabled = false -- on ne marche pas ici : tout le bas de l'écran est aux boutons
	local cadre = 0
	task.spawn(function()
		while dedans do
			local qui = presents()
			if #qui > 0 and #qui ~= combien then
				combien = #qui
				Poste.camera(centre.CFrame * CFrame.new(0, 5.1, -13) * CFrame.Angles(0, math.pi, 0), CHAMPS[combien])
			end
			local ecran = viseur.AbsoluteSize
			if cabine:GetAttribute("Cadre") ~= cadre and ecran.Y > 0 then -- le viseur vient de s'allumer : sans sa taille, le cadre couvrirait tout
				cadre = cabine:GetAttribute("Cadre")
				if dessin then
					dessin:Destroy()
				end
				dessin = Bande.cadre(viseur, cadre, ecran.X / ecran.Y)
			end
			ecrire(qui)
			task.wait(0.1)
		end
	end)
	return function()
		dedans = false
		viseur.Enabled, consigne.Visible, choix.Visible, accord.Visible = false, false, false, false
		if dessin then
			dessin:Destroy()
		end
	end
end)

return {
	album = function()
		ouvrirAlbum()
	end,
}

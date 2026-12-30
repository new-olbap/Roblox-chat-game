-- Photomaton : une séance à la fois, de 1 à 4 joueurs. Le serveur tient l'accord de chacun, l'heure des photos et la fiche de la bande ;
-- les appareils dessinent (client/Photo.luau, client/Bande.luau). Rien d'autre que des numéros n'entre ici.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Photo = require(ReplicatedStorage.Commun.Photo)
local Noyau = require(script.Parent.Noyau)
local Poses = require(script.Parent.Poses)

-- Où on en est se lit dans les attributs de la cabine : Etat (« libre », « choix », « photos » ou « bande »), Qui (« 12,45 », de gauche
-- à droite), Fond, Cadre, et Depart, l'heure de la première photo. Sur chaque client : PhotoAccord et PhotoPose.
local cabine = Workspace.Carte.Photomaton
local centre = cabine.Centre :: BasePart
local invite = cabine.Entree.Prendre :: ProximityPrompt
local CHANGER = 0.35 -- s entre deux changements de fond : à quatre qui appuient vite, le mur de la cabine clignoterait

type Client = {
	joueur: Player,
	poste: Noyau.Poste,
	accord: boolean,
	limite: number, -- jusqu'à quand il peut répondre
	pose: number,
	poses: { number }, -- celle de chaque photo déjà prise
	mains: { [string]: Attachment },
	relacher: () -> (),
}
type Seance = { clients: { Client }, etat: string, fin: number, photo: number, changes: { [string]: number } }
local seance: Seance? = nil
local dernieres: { [Player]: Photo.Fiche } = {} -- la dernière bande de chacun : il peut encore la garder après être sorti
Players.PlayerRemoving:Connect(function(player)
	dernieres[player] = nil
end)

local function publier()
	local s, ids = seance, {}
	for i, c in if s then s.clients else {} do
		ids[i] = c.joueur.UserId
	end
	cabine:SetAttribute("Qui", table.concat(ids, ","))
	cabine:SetAttribute("Etat", if s then s.etat else "libre")
	invite.ActionText = if s then "Rejoindre" else "Prendre une photo"
	invite.Enabled = not s or (s.etat == "choix" and #ids < Photo.PLACES)
end

-- Le client de la séance en cours qui est ce joueur.
local function trouver(player: Player): (Seance?, Client?)
	for _, c in if seance then seance.clients else {} do
		if c.joueur == player then
			return seance, c
		end
	end
	return nil, nil
end

-- Met chacun à sa place, les mains à sa pose. « saute » : ceux qui ont choisi « Saut » décollent.
local function placer(s: Seance, saute: boolean)
	local places = Photo.places(#s.clients)
	for i, c in s.clients do
		local perso, racine = c.joueur.Character, Noyau.racine(c.joueur)
		if perso and racine then
			local corps = Photo.poser(perso, c.pose, s.photo, i)
			for main, repere in c.mains do
				local piece = perso:FindFirstChild(main) :: BasePart?
				if piece then
					repere.CFrame = corps[racine]:ToObjectSpace(corps[piece])
				end
			end
			local haut = if saute and c.pose == Photo.SAUT then Photo.BOND else 0
			perso:PivotTo(Noyau.debout(c.joueur, centre.CFrame * places[i] * CFrame.new(0, haut, 0)))
		end
	end
end

-- La fin est la même pour tous : bouton Quitter, mort, déconnexion, trop attendu, bande regardée.
local function sortir(s: Seance, c: Client)
	c.relacher()
	for _, repere in c.mains do
		repere:Destroy()
	end
	c.joueur:SetAttribute("PhotoAccord", nil)
	c.joueur:SetAttribute("PhotoPose", nil)
	table.remove(s.clients, table.find(s.clients, c))
	if #s.clients == 0 then
		seance = nil
	else
		placer(s, false)
	end
	publier()
end

local function vider(s: Seance, texte: string)
	for _, c in table.clone(s.clients) do
		Noyau.notifier(c.joueur, texte)
		c.poste.quitter()
	end
end

local function accorder(c: Client, oui: boolean)
	c.accord, c.limite = oui, os.clock() + Photo.ACCORD
	c.joueur:SetAttribute("PhotoAccord", oui)
end

-- On choisit, et chacun donne son accord : rien ne part avant le dernier « D'accord ».
local function choisir(s: Seance)
	s.etat, s.fin, s.photo = "choix", os.clock() + Photo.SEANCE, 1
	for _, c in s.clients do
		c.poses = {}
		accorder(c, false)
	end
	publier()
	local attendu = true
	while seance == s and attendu do
		task.wait(0.1)
		attendu = false
		for _, c in table.clone(s.clients) do
			if not c.accord and os.clock() >= c.limite then
				Noyau.notifier(c.joueur, "Tu n'as pas répondu : ta place se libère. Reviens quand tu veux !")
				c.poste.quitter()
			elseif not c.accord then
				attendu = true
			end
		end
		if attendu and os.clock() >= s.fin then
			vider(s, "La cabine se libère pour les autres. Revenez quand vous voulez !")
		end
	end
end

local function photographier(s: Seance)
	local depart = Workspace:GetServerTimeNow() + Photo.REBOURS
	cabine:SetAttribute("Depart", depart)
	s.etat = "photos"
	publier()
	for k = 1, Photo.PHOTOS do
		task.wait(math.max(0, depart + (k - 1) * Photo.ECART - Workspace:GetServerTimeNow()))
		if seance ~= s then
			return
		end
		s.photo = k
		for _, c in s.clients do
			c.poses[k] = c.pose
		end
		placer(s, true)
		task.wait(0.6)
		if seance ~= s then
			return
		end
		s.photo = math.min(k + 1, Photo.PHOTOS) -- chacun prépare la suivante
		placer(s, false)
	end
end

-- La même fiche pour tous : quelqu'un est parti pendant les photos ? Il n'est sur aucune.
local function montrer(s: Seance)
	local qui = {}
	for i, c in s.clients do
		qui[i] = { id = c.joueur.UserId, nom = c.joueur.DisplayName, poses = c.poses }
	end
	local fiche: Photo.Fiche = { t = os.time(), fond = cabine:GetAttribute("Fond"), cadre = cabine:GetAttribute("Cadre"), qui = qui }
	s.etat, s.fin = "bande", os.clock() + Photo.REGARDER
	for _, c in s.clients do
		dernieres[c.joueur] = fiche
		Noyau.dire(c.joueur, "PhotoBande", fiche)
	end
	publier()
	local prevenus = false
	while seance == s and s.etat == "bande" do
		task.wait(0.1)
		if not prevenus and os.clock() >= s.fin - 10 then
			prevenus = true
			for _, c in s.clients do
				Noyau.notifier(c.joueur, "Plus que 10 secondes dans la cabine !")
			end
		elseif os.clock() >= s.fin then
			vider(s, "La cabine se libère pour les autres. Pas encore gardé ta bande ? Elle t'attend dans « Mon album ».")
		end
	end
end

local function derouler(s: Seance)
	while seance == s do
		choisir(s)
		if seance == s then
			photographier(s)
		end
		if seance == s then
			montrer(s)
		end
	end
end

cabine:SetAttribute("Fond", 1)
cabine:SetAttribute("Cadre", 1)
publier()

invite.Triggered:Connect(function(player)
	local s = seance
	if s and (s.etat ~= "choix" or #s.clients >= Photo.PLACES) then
		Noyau.notifier(player, if s.etat == "choix" then "La cabine est pleine. Reviens juste après !" else "La cabine est prise. Encore un petit instant !")
		return
	elseif not Noyau.pres(player, centre.Position, 18) or not Noyau.pret(player) then
		return
	end
	local nouvelle: Seance = s or { clients = {}, etat = "choix", fin = 0, photo = 1, changes = {} }
	local n = #nouvelle.clients + 1
	local c = { joueur = player, pose = (n - 1) % #Photo.POSES + 1, poses = {}, mains = {} } :: Client
	local poste = Noyau.installer(player, "Photo", Noyau.debout(player, centre.CFrame * Photo.places(n)[n]), function()
		sortir(nouvelle, c)
	end)
	if not poste then
		return
	end
	c.poste = poste
	for _, main in { "RightHand", "LeftHand" } do
		local repere = Instance.new("Attachment")
		repere.Name = "Photo" .. main
		repere.Parent = Noyau.racine(player)
		c.mains[main] = repere
	end
	c.relacher = Poses.prendre(player, c.mains)
	table.insert(nouvelle.clients, c)
	accorder(c, false)
	player:SetAttribute("PhotoPose", c.pose)
	seance = nouvelle
	publier()
	placer(nouvelle, false)
	task.delay(0.5, function() -- Noyau vient de reposer le nouveau là où il est entré : on se resserre pour de bon
		if seance == nouvelle and nouvelle.etat == "choix" then
			placer(nouvelle, false)
		end
	end)
	if not s then
		task.spawn(derouler, nouvelle)
	end
end)

-- Avant le rebours, on peut encore changer d'avis. Après, il reste « Quitter » : on disparaît alors de toute la bande.
Noyau.ecouter("PhotoAccord", function(player, oui)
	local s, c = trouver(player)
	if s and c and s.etat == "choix" and type(oui) == "boolean" and oui ~= c.accord then
		accorder(c, oui)
	end
end)

-- Le fond et le cadre sont à tout le groupe.
for attribut, liste in { Fond = Photo.FONDS, Cadre = Photo.CADRES } do
	Noyau.ecouter("Photo" .. attribut, function(player, n)
		local s = trouver(player)
		if s and s.etat == "choix" and Photo.valide(liste, n) and os.clock() - (s.changes[attribut] or 0) >= CHANGER then
			s.changes[attribut] = os.clock()
			cabine:SetAttribute(attribut, n)
		end
	end)
end

-- La pose est à soi, et se change encore entre deux photos.
Noyau.ecouter("PhotoPose", function(player, n)
	local s, c = trouver(player)
	if s and c and s.etat ~= "bande" and Photo.valide(Photo.POSES, n) and c.pose ~= n then
		c.pose = n
		player:SetAttribute("PhotoPose", n)
		placer(s, false)
	end
end)

Noyau.ecouter("PhotoEncore", function(player)
	local s = trouver(player)
	if s and s.etat == "bande" then
		s.etat = "choix"
		for _, c in s.clients do
			if c.joueur ~= player then
				Noyau.notifier(c.joueur, `{player.DisplayName} veut refaire des photos. Appuie sur « Encore » pour en être !`)
			end
		end
	end
end)

-- L'album : des fiches seulement, dans la sauvegarde de chacun.
local function album(player: Player): { Photo.Fiche }?
	local d = Noyau.donnees[player]
	if not d then
		Noyau.notifier(player, "Ta partie se charge encore, réessaie dans un instant.")
	end
	return d and d.album
end
-- « neuve » : sa dernière bande, s'il ne l'a pas encore gardée.
local function donner(player: Player, bandes: { Photo.Fiche })
	local neuve = dernieres[player]
	Noyau.dire(player, "PhotoAlbum", bandes, if neuve and not table.find(bandes, neuve) then neuve else nil)
end

Noyau.ecouter("PhotoAlbum", function(player)
	local bandes = not Noyau.tropVite(player, "PhotoAlbum", 0.3) and album(player)
	if bandes then
		donner(player, bandes)
	end
end)

Noyau.ecouter("PhotoGarder", function(player)
	local fiche, bandes = dernieres[player], album(player)
	if not fiche or not bandes or table.find(bandes, fiche) then
		return
	elseif #bandes >= Photo.ALBUM then
		Noyau.notifier(player, `Ton album est plein : {Photo.ALBUM} bandes. Ouvre « Mon album », supprimes-en une, puis garde celle-ci.`)
		return
	end
	table.insert(bandes, fiche)
	Noyau.notifier(player, "Bande gardée dans ton album !")
	donner(player, bandes)
end)

-- « t » : l'heure de la bande, son seul nom. Un numéro d'ordre pourrait viser la voisine si l'on appuie deux fois.
Noyau.ecouter("PhotoSupprimer", function(player, t)
	local bandes = album(player)
	for i, fiche in bandes or {} do
		if fiche.t == t then
			table.remove(bandes, i)
			if dernieres[player] == fiche then
				dernieres[player] = nil -- sinon l'album proposerait aussitôt de la garder
			end
			Noyau.notifier(player, "Bande supprimée.")
			donner(player, bandes :: { Photo.Fiche })
			break
		end
	end
end)

return nil

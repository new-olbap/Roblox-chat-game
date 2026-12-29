-- Mégaphone de la place : la file, les tours de 30 secondes, les réactions du public et les signalements.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Megaphone = require(ReplicatedStorage.Commun.Megaphone)
local Noyau = require(script.Parent.Noyau)
local Poses = require(script.Parent.Poses)

-- Où on en est se lit dans les attributs de la scène, même pour ceux qui arrivent au milieu : File (« 12,45 »),
-- Appel (à qui de monter), Parleur, Theme, Fin (heure du serveur), et les totaux Bravo, Haha, Confettis.
local scene = Workspace.Carte.Megaphone
local centre = scene.Centre :: BasePart
local DEBUT = os.clock()

type Place = { joueur: Player, theme: number }
type Tour = { joueur: Player, debut: number, fini: boolean, arrete: boolean, votes: { [number]: boolean }, quitter: () -> () }
local file: { Place } = {}
local tour: Tour? = nil -- jusqu'à la fin des applaudissements
local totaux = { 0, 0, 0 }

-- Par UserId : se déconnecter et revenir n'efface rien.
type Dossier = { dates: { number }, seuls: number, attente: number }
local dossiers: { [number]: Dossier } = {} -- ce que chacun a signalé
local exclus: { [number]: number } = {} -- jusqu'à quand, après un tour arrêté

local arrivees: { [Player]: number } = {}
Players.PlayerAdded:Connect(function(player)
	arrivees[player] = os.clock()
end)
Players.PlayerRemoving:Connect(function(player)
	arrivees[player] = nil
end)

local function pres(player: Player, distance: number): boolean
	return Noyau.pres(player, centre.Position, distance)
end
local function minutes(jusqua: number): number
	return math.ceil((jusqua - os.clock()) / 60)
end

-- 1. La file
local function publier()
	local ids = {}
	for _, place in file do
		table.insert(ids, place.joueur.UserId)
	end
	scene:SetAttribute("File", table.concat(ids, ","))
end

local function rang(player: Player): number?
	for i, place in file do
		if place.joueur == player then
			return i
		end
	end
	return nil
end

local function sortir(player: Player, raison: string)
	local i = rang(player)
	if i then
		table.remove(file, i)
		publier()
		if player.Parent then
			Noyau.notifier(player, raison)
		end
	end
end

-- Avec un thème : entrer dans la file, ou changer d'avis. Sans thème : en sortir.
Noyau.ecouter("MegaphoneFile", function(player, theme)
	if Noyau.tropVite(player, "MegaphoneFile", 0.5) then
		return
	end
	local i, attente = rang(player), minutes(exclus[player.UserId] or 0)
	if theme == nil then
		sortir(player, "Tu as quitté la file.")
	elseif type(theme) ~= "number" or not Megaphone.THEMES[theme] or (tour and not tour.fini and tour.joueur == player) then
		return
	elseif i then
		file[i].theme = theme
		Noyau.notifier(player, `Nouveau thème : {Megaphone.THEMES[theme].nom}.`)
	elseif attente > 0 then
		Noyau.notifier(player, `Le public a arrêté ton dernier tour. Reviens dans {attente} min.`)
	elseif #file >= Megaphone.FILE_MAX then
		Noyau.notifier(player, "La file est complète. Réessaie dans un instant !")
	elseif not pres(player, Megaphone.PUBLIC) then
		Noyau.notifier(player, "Approche-toi de la scène.")
	else
		table.insert(file, { joueur = player, theme = theme })
		publier()
		if tour or #file > 1 then -- sinon, « C'est à toi ! » arrive tout de suite
			Noyau.notifier(player, `Tu es numéro {#file} dans la file. Reste près de la scène !`)
		end
	end
end)

-- 2. Un tour
local function monter(place: Place)
	local player = place.joueur
	if not Noyau.pret(player) or not Noyau.racine(player) then
		return -- il garde son tour jusqu'à la fin des 12 secondes
	end
	local t = { joueur = player, debut = os.clock(), fini = false, arrete = false, votes = {} } :: Tour
	local relacher: () -> ()
	-- La fin est la même pour tous : temps écoulé, bouton Quitter, mort, déconnexion, tour arrêté.
	local poste = Noyau.installer(player, "Megaphone", Noyau.debout(player, centre.CFrame), function()
		relacher()
		player:SetAttribute("Megaphone", nil)
		scene:SetAttribute("Fin", Workspace:GetServerTimeNow())
		t.fini = true
	end) :: Noyau.Poste
	relacher = Poses.prendre(player, { RightHand = scene.Micro.Prise })
	t.quitter = poste.quitter
	tour = t
	table.remove(file, 1)
	publier()

	local fin = Workspace:GetServerTimeNow() + Megaphone.DUREE
	player:SetAttribute("Megaphone", fin) -- client/Voix.luau fait alors porter sa voix sur toute la fête
	scene:SetAttribute("Appel", nil)
	scene:SetAttribute("Theme", place.theme)
	scene:SetAttribute("Fin", fin)
	scene:SetAttribute("Parleur", player.UserId)
	task.delay(Megaphone.DUREE, poste.quitter)
end

Noyau.ecouter("MegaphoneReponse", function(player, oui)
	local place = file[1]
	if not place or place.joueur ~= player or scene:GetAttribute("Appel") ~= player.UserId then
		return -- trop tard
	elseif oui == true then
		monter(place)
	else
		sortir(player, "Tu as passé ton tour.")
	end
end)

-- Propose la scène au premier de la file, puis attend qu'il monte, qu'il passe, qu'il parte, qu'il joue ailleurs, ou que les 12 secondes filent.
local function appeler(place: Place)
	scene:SetAttribute("Fin", Workspace:GetServerTimeNow() + Megaphone.REPONSE)
	scene:SetAttribute("Appel", place.joueur.UserId)
	local limite = os.clock() + Megaphone.REPONSE
	while file[1] == place and os.clock() < limite and not place.joueur:GetAttribute("Activite") do
		task.wait(0.1)
	end
	scene:SetAttribute("Appel", nil)
	if file[1] == place and os.clock() >= limite then
		sortir(place.joueur, "Tu n'as pas répondu : tu as perdu ta place dans la file.")
	end
end

-- Un signalement que personne d'autre n'a suivi compte contre son auteur : au deuxième, il attend 10 minutes.
local function juger(votes: { [number]: boolean })
	local n = 0
	for _ in votes do
		n += 1
	end
	for id in votes do
		local d = dossiers[id]
		d.seuls = if n == 1 then d.seuls + 1 else 0
		if d.seuls >= Megaphone.SEULS_MAX then
			d.seuls, d.attente = 0, os.clock() + Megaphone.ATTENTE
		end
	end
end

task.spawn(function()
	while true do
		task.wait(0.2)
		-- Celui qui joue ailleurs garde sa place, et le suivant passe devant : l'appel couvrirait sa partie, et il ne pourrait pas monter.
		for i, place in file do
			if not place.joueur:GetAttribute("Activite") then
				table.insert(file, 1, table.remove(file, i) :: Place)
				publier()
				appeler(place)
				break
			end
		end
		local t = tour
		if t then
			while not t.fini do
				task.wait(0.1)
			end
			juger(t.votes)
			if not t.arrete and t.joueur.Parent then
				task.wait(Megaphone.PAUSE)
			end
			if not t.arrete and t.joueur.Parent then
				local bilan = Megaphone.bilan(totaux)
				Noyau.notifier(t.joueur, if bilan == "" then "Merci pour ton passage au mégaphone !" else `Le public t'a envoyé {bilan} !`)
			end
			scene:SetAttribute("Parleur", nil)
			tour, totaux = nil, { 0, 0, 0 }
		end
	end
end)

-- 3. Le public. Les réactions sont regroupées : deux envois par seconde pour toute la place, même à 40.
Noyau.ecouter("MegaphoneReaction", function(player, i)
	if
		tour
		and player ~= tour.joueur
		and type(i) == "number"
		and totaux[i]
		and pres(player, Megaphone.PUBLIC)
		and not Noyau.tropVite(player, "MegaphoneReaction", 1)
	then
		totaux[i] += 1
	end
end)

task.spawn(function()
	while true do
		for i, r in Megaphone.REACTIONS do
			scene:SetAttribute(r.nom, totaux[i])
		end
		for i = #file, 1, -1 do
			local player = file[i].joueur
			-- Sans corps, il est en train de réapparaître : il garde sa place.
			if not player.Parent or (Noyau.racine(player) and not pres(player, Megaphone.LOIN)) then
				sortir(player, "Tu es trop loin de la scène : tu as perdu ta place dans la file.")
			end
		end
		task.wait(0.5)
	end
end)

-- 4. Les signalements. Une bande qui débarque pour faire taire quelqu'un ne compte pas ; ceux qui n'entendent pas non plus.
local function compte(player: Player, t: Tour): boolean
	return player ~= t.joueur
		and os.clock() - (arrivees[player] or DEBUT) >= Megaphone.ANCIENNETE
		and pres(player, Megaphone.PUBLIC)
end

-- « fin » dit de quel tour on parle : un message en retard ne doit pas toucher le parleur suivant.
Noyau.ecouter("MegaphoneSignaler", function(player, fin)
	local t = tour
	if not t or t.fini or fin ~= scene:GetAttribute("Fin") then
		Noyau.notifier(player, "Ce tour est déjà fini.")
		return
	end
	local maintenant = os.clock()
	local d = dossiers[player.UserId] or { dates = {}, seuls = 0, attente = 0 }
	dossiers[player.UserId] = d
	while d.dates[1] and maintenant - d.dates[1] >= Megaphone.ATTENTE do
		table.remove(d.dates, 1)
	end
	local complet = #d.dates >= Megaphone.SIGNALEMENTS_MAX

	if t.votes[player.UserId] then
		Noyau.notifier(player, "Tu as déjà signalé ce tour.")
	elseif maintenant - t.debut < Megaphone.CALME then
		Noyau.notifier(player, "Laisse-lui quelques secondes pour commencer.")
	elseif not compte(player, t) then
		Noyau.notifier(player, "Ton signalement ne compte pas : il faut être près de la scène, et là depuis 3 minutes.")
	elseif complet or maintenant < d.attente then
		local jusqua = math.max(d.attente, if complet then d.dates[1] + Megaphone.ATTENTE else 0)
		Noyau.notifier(player, `Tu as beaucoup signalé. Réessaie dans {minutes(jusqua)} min.`)
	else
		t.votes[player.UserId] = true
		table.insert(d.dates, maintenant)
		Noyau.notifier(player, "C'est noté, merci. Personne ne saura que c'est toi.")
		local votes, auditeurs = 0, 0
		for _ in t.votes do
			votes += 1
		end
		for _, autre in Players:GetPlayers() do
			auditeurs += if compte(autre, t) then 1 else 0
		end
		if votes >= Megaphone.seuil(auditeurs) then
			t.arrete = true
			exclus[t.joueur.UserId] = maintenant + Megaphone.ATTENTE
			t.quitter()
			Noyau.notifier(t.joueur, `Le public a arrêté ton tour. Tu pourras revenir dans {minutes(exclus[t.joueur.UserId])} min.`)
		end
	end
end)

return nil

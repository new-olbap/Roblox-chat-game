-- Stand de tir : une manche part avec ceux qui sont installés, et montre à tous les mêmes cibles au même moment.
-- Le serveur tire les cibles au sort, juge chaque tir et compte les points ; les appareils ne font que montrer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Tir = require(ReplicatedStorage.Commun.Tir)
local Noyau = require(script.Parent.Noyau)
local Poses = require(script.Parent.Poses)
local stand = Workspace.Carte.StandTir

local PRIX = Config.TIR.prix
local ANNONCE = 0.4 -- s : une cible est annoncée avant de se lever, le temps que le message arrive partout
local CADENCE = 0.2 -- s entre deux tirs
local REACTION = 0.1 -- s : personne ne tire plus vite que ça après un lever
local TOLERANCE = 0.1 -- s : les horloges ne sont jamais tout à fait d'accord
local RETARD = 0.7 -- s : à la fin, on attend les derniers tirs encore en route

type Manche = { depart: number, lignes: { Ligne }, levers: { Tir.Lever } }
type Ligne = {
	modele: any,
	invite: ProximityPrompt,
	etat: string, -- « libre », « attente » (payée, pas encore partie), « jeu » ou « finie »
	joueur: Player?,
	poste: Noyau.Poste?,
	donnees: Noyau.Donnees?, -- gardées ici : à la déconnexion, Joueurs peut les lâcher avant nous
	manche: Manche?,
	score: number,
	serie: number,
	dernier: number, -- l'heure de son dernier tir
	touchees: { [Tir.Lever]: boolean },
	offerte: boolean?, -- rien payé : la première partie d'un compte
	relacher: (() -> ())?,
}
local parJoueur: { [Player]: Ligne } = {}
local ouverte: Manche? = nil -- la manche où l'on peut encore entrer

local function maintenant(): number
	return Workspace:GetServerTimeNow()
end
local function attendre(heure: number)
	task.wait(math.max(0, heure - maintenant()))
end

local panneau = stand.Ecran.Gui.Texte :: TextLabel
local REPOS = panneau.Text

-- L'écran de la ligne, et les mêmes nombres en attributs pour l'écran du tireur.
local function afficher(l: Ligne)
	local gui, joueur = l.modele.Ecran.Gui, l.joueur
	gui.Nom.Text = if joueur then joueur.DisplayName else "Place libre"
	gui.Score.Text = if joueur then `{l.score} pts` else `{PRIX} pièces`
	gui.Serie.Text = if joueur then `x{Tir.multiplicateur(l.serie)}` else ""
	l.modele:SetAttribute("Score", l.score)
	l.modele:SetAttribute("Serie", l.serie)
end

-- La toute première partie d'un compte est offerte.
local function payer(l: Ligne): boolean
	local d = l.donnees
	l.offerte = d ~= nil and not d.tirOffert
	if d and l.offerte then
		d.tirOffert = true
		Noyau.publier(l.joueur :: Player)
		return true
	end
	return Noyau.payer(l.joueur :: Player, PRIX)
end

local function mot(tickets: number): string
	return `+{tickets} ticket{if tickets > 1 then "s" else ""}`
end

-- Donne les tickets du score et garde le record. Vaut aussi pour une partie coupée au milieu.
local function encaisser(l: Ligne, duel: boolean): number
	local d, tickets = l.donnees :: Noyau.Donnees, Tir.tickets(Config.TIR, l.score, duel)
	d.tickets += tickets
	d.records.Tir = math.max(d.records.Tir or 0, l.score)
	Noyau.publier(l.joueur :: Player)
	return tickets
end

local function terminer(m: Manche, duel: boolean)
	local meilleur, gagnants = 1, {} -- à 0 point, personne ne gagne
	for _, l in if duel then m.lignes else {} do
		if l.score > meilleur then
			meilleur, gagnants = l.score, { l }
		elseif l.score == meilleur then
			table.insert(gagnants, l)
		end
	end
	local seul = if #gagnants == 1 then (gagnants[1].joueur :: Player).DisplayName else nil
	if duel then
		local texte = if seul then `{seul} gagne !` elseif #gagnants > 1 then "Égalité !" else REPOS
		panneau.Text = texte
		task.delay(10, function()
			if panneau.Text == texte then
				panneau.Text = REPOS
			end
		end)
	end
	for _, l in m.lignes do
		local joueur, poste = l.joueur :: Player, l.poste :: Noyau.Poste
		local ancien = (l.donnees :: Noyau.Donnees).records.Tir or 0
		local tickets = encaisser(l, duel)
		local gagne = table.find(gagnants, l) ~= nil
		l.etat = "finie"
		local duelFini = if gagne and seul
			then "Tu gagnes le duel !"
			elseif seul then `{seul} gagne le duel.`
			elseif gagne then "Égalité : beau duel !"
			else nil
		Noyau.dire(joueur, "TirFin", l.score, tickets, ancien, duelFini)
		if gagne or l.score > ancien or tickets >= Tir.TICKETS_FETE then
			Noyau.dire(nil, "TirFete", l.modele.Name)
		end
		task.delay(Tir.GARDE, function()
			if l.poste == poste and l.manche == m then -- toujours là, et n'a pas rejoué
				poste.quitter()
			end
		end)
	end
	table.clear(m.lignes)
end

local function derouler(m: Manche)
	while ouverte == m and maintenant() < m.depart - Tir.REBOURS do
		task.wait()
	end
	if ouverte == m then
		ouverte = nil
	end
	attendre(m.depart)
	for _, l in m.lignes do
		l.etat = "jeu"
	end
	local duel = #m.lignes > 1
	if duel then
		panneau.Text = "DUEL"
	end
	for _, lever in Tir.programme(Random.new()) do
		attendre(m.depart + lever.heure - ANNONCE)
		if #m.lignes == 0 then
			break
		end
		table.insert(m.levers, lever)
		local noms = {}
		for i, l in m.lignes do
			noms[i] = l.modele.Name
		end
		Noyau.dire(nil, "TirLever", noms, lever.cible, lever.place, m.depart + lever.heure, lever.duree, lever.glisse)
	end
	if #m.lignes > 0 then
		attendre(m.depart + Tir.DUREE + RETARD)
	end
	terminer(m, duel)
end

-- La ligne a payé : elle entre dans la manche ouverte, ou en ouvre une.
local function entrer(l: Ligne)
	local m = ouverte
	if not m then
		m = { depart = maintenant() + Tir.ATTENTE + Tir.REBOURS, lignes = {}, levers = {} }
		ouverte = m
		task.defer(derouler, m)
	end
	table.insert((m :: Manche).lignes, l)
	l.etat, l.manche, l.score, l.serie, l.dernier, l.touchees = "attente", m, 0, 0, 0, {}
	afficher(l)
	l.modele:SetAttribute("Depart", (m :: Manche).depart)
end

local function sortir(l: Ligne)
	local joueur, m = l.joueur :: Player, l.manche
	if l.etat == "attente" then
		local d = l.donnees :: Noyau.Donnees
		if l.offerte then
			d.tirOffert = nil
		else
			d.pieces += PRIX
		end
		Noyau.publier(joueur)
		Noyau.notifier(joueur, if l.offerte then "Partie annulée : ta partie offerte t'attend." else `Partie annulée : tes {PRIX} pièces sont rendues.`)
	elseif l.etat == "jeu" then
		Noyau.notifier(joueur, `Partie arrêtée : {mot(encaisser(l, false))}.`)
	end
	local rang = m and table.find(m.lignes, l)
	if m and rang then
		table.remove(m.lignes, rang)
		if m == ouverte and #m.lignes == 0 then
			ouverte = nil
		end
	end
	if l.relacher then
		l.relacher()
	end
	parJoueur[joueur] = nil
	l.etat, l.joueur, l.poste, l.donnees, l.manche, l.relacher, l.score, l.serie = "libre", nil, nil, nil, nil, nil, 0, 0
	afficher(l)
	l.modele:SetAttribute("Tireur", nil)
	l.modele:SetAttribute("Depart", nil)
	l.invite.Enabled = true
end

for _, modele in stand.Lignes:GetChildren() do
	local sol = modele.Sol :: BasePart
	local invite = sol:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
	invite.ActionText = `Jouer ({PRIX} pièces)` -- la carte a gardé le prix du jour où elle a été fabriquée
	local l: Ligne = { modele = modele, invite = invite, etat = "libre", score = 0, serie = 0, dernier = 0, touchees = {} }
	invite.Triggered:Connect(function(player)
		if l.joueur then
			Noyau.notifier(player, "Cette place vient d'être prise. Essaie à côté !")
			return
		elseif not Noyau.pres(player, sol.Position, 16) or not Noyau.pret(player) then
			return
		end
		l.joueur = player
		local poste = Noyau.installer(player, "Tir", Noyau.debout(player, modele.Centre.Place.WorldCFrame), function()
			sortir(l)
		end)
		if not poste then
			l.joueur = nil
			return
		end
		parJoueur[player], l.poste, l.donnees = l, poste, Noyau.donnees[player]
		if not payer(l) then
			poste.quitter()
			return
		end
		invite.Enabled = false
		modele:SetAttribute("Tireur", player.UserId)
		local pivot = modele.Carabine.Pivot
		l.relacher = Poses.prendre(player, { RightHand = pivot.PriseDroite, LeftHand = pivot.PriseGauche })
		entrer(l)
	end)
end

Noyau.ecouter("TirCommencer", function(player)
	local l = parJoueur[player]
	local m = l and l.manche
	if m and m == ouverte then
		ouverte = nil
		m.depart = maintenant() + Tir.REBOURS
		for _, autre in m.lignes do
			autre.modele:SetAttribute("Depart", m.depart)
		end
	end
end)

Noyau.ecouter("TirRejouer", function(player)
	local l = parJoueur[player]
	if l and l.etat == "finie" and payer(l) then
		entrer(l) -- l'état change tout de suite : un deuxième appui ne paie pas
	end
end)

-- « cible » : celle que le joueur dit avoir touchée, 0 pour un tir dans le vide. « x, y » : où va le bouchon, pour le montrer aux autres.
-- shortcut: on croit le joueur quand il dit « touché », la visée n'est pas rejugée ; à revoir si des tricheurs raflent les lots.
Noyau.ecouter("TirTirer", function(player, cible, t, x, y)
	local l = parJoueur[player]
	local heure = Noyau.heure(t)
	local m = l and l.manche
	if not l or not m or l.etat ~= "jeu" or not heure or type(x) ~= "number" or type(y) ~= "number" or x ~= x or y ~= y then
		return
	elseif heure < m.depart or heure > m.depart + Tir.DUREE or heure < l.dernier + CADENCE then
		return
	end
	local points = 0
	if cible ~= 0 then
		local touchee: Tir.Lever? = nil
		for _, lever in m.levers do
			local debut = m.depart + lever.heure
			if lever.cible == cible and heure >= debut + REACTION and heure <= debut + lever.duree + TOLERANCE then
				touchee = lever
			end
		end
		if not touchee or l.touchees[touchee] then
			return -- couchée, inconnue ou déjà tombée
		end
		l.touchees[touchee] = true
		local base = Tir.CIBLES[touchee.cible].points
		l.serie = if base > 0 then l.serie + 1 else 0
		points = Tir.points(base, heure - m.depart - touchee.heure, l.serie)
	else
		l.serie = 0
	end
	l.dernier = heure
	l.score = math.max(0, l.score + points)
	afficher(l)
	Noyau.dire(nil, "TirCoup", l.modele.Name, cible, math.clamp(x, -6, 6), math.clamp(y, 0, 14), points)
end)

return nil

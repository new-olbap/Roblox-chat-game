-- Scène de talents : ce qui s'ajoute à Scene.luau, c'est-à-dire la musique, les étoiles du public, le meilleur du moment et les tickets.
-- Dans les attributs de la scène, en plus : Musique, Note (heure où l'on arrête de noter), Moyenne, Mot, Meilleur (« Ana, 4,2 sur 5 »).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Talents = require(ReplicatedStorage.Commun.Talents)
local Noyau = require(script.Parent.Noyau)
local Scene = require(script.Parent.Scene)

local scene = Workspace.Carte.Talents
local centre: Vector3 = scene.Centre.Position

-- 1. Les étoiles. Personne ne voit qui a mis quoi : seule la moyenne sort d'ici.
local vote: { fin: number, public: { [Player]: boolean }, notes: { [Player]: number } }? = nil

-- « fin » dit de quel passage on parle : un message en retard ne note pas le suivant.
local function noter(player: Player, fin: any, note: any)
	local v = vote
	if v and fin == v.fin and v.public[player] and type(note) == "number" and note % 1 == 0 and note >= 1 and note <= 5 then
		if Noyau.pres(player, centre, Talents.PUBLIC) then
			v.notes[player] = note -- la dernière compte
		end
	end
end

-- Demande son avis à ceux qui ont vraiment vu le passage, attend, et rend leurs notes.
local function faireNoter(t: Scene.Tour): { number }
	local public = {}
	for player, secondes in t.vu do
		if secondes >= Talents.VU and Noyau.pres(player, centre, Talents.PUBLIC) then
			public[player] = true
		end
	end
	if not next(public) then
		return {}
	end
	local v = { fin = Workspace:GetServerTimeNow() + Talents.NOTER, public = public, notes = {} }
	vote = v
	scene:SetAttribute("Note", v.fin)
	for player in public do
		Noyau.dire(player, "TalentsNoter", v.fin, t.joueur.DisplayName)
	end
	task.wait(Talents.NOTER + 0.4) -- un peu plus : une étoile touchée à la dernière seconde est encore en route
	vote = nil
	local notes = {}
	for _, note in v.notes do
		table.insert(notes, note)
	end
	return notes
end

-- 2. Le meilleur du moment
local passages: { { nom: string, moyenne: number, quand: number } } = {}

local function meilleur()
	local mieux = nil
	for i = #passages, 1, -1 do -- du plus récent au plus ancien : à égalité, le premier arrivé garde sa place
		local p = passages[i]
		if os.clock() - p.quand >= Talents.MOMENT then
			table.remove(passages, i)
		elseif not mieux or p.moyenne >= mieux.moyenne then
			mieux = p
		end
	end
	return mieux
end
local function afficherMeilleur()
	local p = meilleur()
	scene:SetAttribute("Meilleur", if p then `{p.nom}, {Talents.sur5(p.moyenne)}` else nil)
end

-- 3. Après un passage : les notes, puis les tickets et un mot gentil.
local function apres(t: Scene.Tour)
	local dure, vu = os.clock() - t.debut, false
	for _, secondes in t.vu do
		vu = vu or secondes >= Talents.VU
	end
	local compte = vu and dure >= Talents.TICKETS_APRES
	-- Avant le vote : celui qui quitte le jeu pendant ce temps garde ses tickets.
	local donnes = Noyau.gagnerDuJour(t.joueur, "Talents", if compte then Config.TALENTS.tickets else 0, Config.TALENTS.parJour)

	local notes = faireNoter(t)
	local moyenne = Talents.moyenne(notes)
	local dit, mot = "Merci pour ce passage !", nil
	if moyenne then
		dit = `Le public te donne {Talents.sur5(moyenne)}.`
		if moyenne < Talents.BAS then
			mot = Talents.ENCOURAGEMENTS[math.random(#Talents.ENCOURAGEMENTS)]
		elseif compte and #notes >= Talents.BONUS_VOTES then
			local avant = meilleur()
			if not avant or moyenne > avant.moyenne then
				mot = "Meilleur du moment !"
				donnes += Noyau.gagnerDuJour(t.joueur, "Talents", Config.TALENTS.bonus, Config.TALENTS.parJour)
			end
			table.insert(passages, { nom = t.joueur.DisplayName, moyenne = moyenne, quand = os.clock() })
			afficherMeilleur()
			task.delay(Talents.MOMENT, afficherMeilleur)
		end
	end
	scene:SetAttribute("Moyenne", moyenne)
	scene:SetAttribute("Mot", mot)
	scene:SetAttribute("Note", nil)

	local player = t.joueur
	if player.Parent then
		if mot then
			dit ..= " " .. mot
		end
		if donnes > 0 then
			dit ..= ` Tu gagnes {donnes} ticket{if donnes > 1 then "s" else ""}.`
		elseif compte then
			dit ..= ` Tes {Config.TALENTS.parJour} tickets du jour sont déjà gagnés.`
		elseif dure < Talents.TICKETS_APRES then
			dit ..= ` Pour les tickets, reste au moins {Talents.TICKETS_APRES} s.`
		else
			dit ..= " Pour gagner des tickets, il faut du public."
		end
		Noyau.notifier(player, dit)
	end
	task.wait(Talents.RESULTAT)
	scene:SetAttribute("Moyenne", nil)
	scene:SetAttribute("Mot", nil)
end

local place = Scene.ouvrir("Talents", Talents, {
	ou = "à la scène de talents",
	repos = Talents.REPOS,
	debut = function(theme)
		scene:SetAttribute("Musique", Talents.THEMES[theme].danse == true)
	end,
	reperes = function(theme): { [string]: Attachment }
		return if Talents.THEMES[theme].danse then {} else { RightHand = scene.Micro.Pied.Prise }
	end,
	apres = apres,
})
Noyau.ecouter("TalentsFile", place.file)
Noyau.ecouter("TalentsReponse", place.reponse)
Noyau.ecouter("TalentsReaction", place.reaction)
Noyau.ecouter("TalentsSignaler", place.signaler)
Noyau.ecouter("TalentsNote", noter)

-- Celui qui chante met la musique, ou l'enlève.
Noyau.ecouter("TalentsMusique", function(player, oui)
	if
		player:GetAttribute("Talents")
		and Talents.THEMES[scene:GetAttribute("Theme")].musique
		and type(oui) == "boolean"
		and not Noyau.tropVite(player, "TalentsMusique", 0.4) -- elle repart du début chez tout le monde
	then
		scene:SetAttribute("Musique", oui)
	end
end)

return nil

-- Stand de tir : ses réglages et ses calculs, les mêmes pour le serveur, les appareils et la carte.
-- Seulement des mots et des nombres : carte/StandTir.luau s'en sert aussi, hors de Roblox.
local Tir = {}

-- Tout ce que tu peux changer. Les durées sont en secondes, les tailles en studs.
Tir.DUREE = 45
Tir.PRES = 40 -- si un autre joueur est à moins de 40 studs…
Tir.ATTENTE = 5 -- … on lui laisse ce temps pour venir jouer aussi. Sinon, on n'attend personne
Tir.REBOURS = 3 -- « 3, 2, 1 »
Tir.GARDE = 5 -- à la fin, le temps de lire son score. Puis on est libre, et le bouton de Roblox propose « Rejouer »
Tir.SCORE_PARFAIT = 2200 -- le score qui donne tous les tickets (prix et tickets : voir Config.TIR)
Tir.TICKETS_FETE = 15 -- confettis et cloche à partir de là, ou pour un record, ou pour un duel gagné
Tir.SERIES = { 6, 12 } -- points x2 à partir de 6 touches de suite, x3 à partir de 12
Tir.AIDE = 1.35 -- au doigt et à la manette, une cible compte un peu plus large que son dessin (1 : aucune aide)
Tir.DEBOUT = { 1.8, 0.9 } -- combien de temps une cible reste debout, au début puis à la fin
Tir.RYTHME = { 1.9, 0.55 } -- le temps entre deux cibles, au début puis à la fin
-- Les cibles de chaque ligne, de Cible1 à Cible6 : trois normales, la petite, la dorée, le piège.
Tir.CIBLES = {
	{ points = 10, rayon = 1.45 },
	{ points = 10, rayon = 1.45 },
	{ points = 10, rayon = 1.45 },
	{ points = 25, rayon = 0.95 },
	{ points = 50, rayon = 1.35 },
	{ points = -10, rayon = 1.3 },
}
local SAC = { 1, 1, 1, 1, 1, 1, 4, 4, 5, 6 } -- sur dix cibles : six normales, deux petites, une dorée, un piège

-- Où est le pied d'une cible, depuis le milieu de sa ligne au sol : trois places de large, deux de haut.
-- Le tireur est du côté -Z.
Tir.ECART = 3.2 -- entre deux places
Tir.FOND = 14 -- à quelle profondeur se dressent les cibles
Tir.CENTRE = 1.9 -- du pied d'une cible à son milieu
function Tir.place(n: number): (number, number)
	return ((n - 1) % 3 - 1) * Tir.ECART, if n <= 3 then 4.9 else 8.7
end

function Tir.multiplicateur(serie: number): number
	return if serie >= Tir.SERIES[2] then 3 elseif serie >= Tir.SERIES[1] then 2 else 1
end

-- Une touche rapporte la moitié en plus si elle vient en moins de 0,3 s, puis de moins en moins jusqu'à 1,3 s.
-- « serie » compte cette touche. Un piège enlève toujours pareil.
function Tir.points(base: number, reaction: number, serie: number): number
	if base < 0 then
		return base
	end
	return math.round(base * (1.5 - 0.5 * math.clamp(reaction - 0.3, 0, 1)) * Tir.multiplicateur(serie))
end

-- « gains » : Config.TIR. Les premiers points comptent plus que les derniers : un débutant repart avec environ 9 tickets, un joueur moyen 12, un bon 16.
-- Même sans toucher une cible, on repart avec le minimum : à 20 pièces la partie, ça ne vaut pas la peine de tricher avec.
function Tir.tickets(gains: { minimum: number, maximum: number, duel: number }, score: number, duel: boolean): number
	local part = math.clamp(score / Tir.SCORE_PARFAIT, 0, 1) ^ 0.62
	return math.floor(gains.minimum + (gains.maximum - gains.minimum) * part) + (if duel then gains.duel else 0)
end

-- Toutes les cibles d'une manche, tirées au sort d'avance. « heure » : depuis le départ. « glisse » : de combien elle se déplace.
-- Le serveur n'annonce chacune qu'au dernier moment : personne ne connaît la suite.
export type Lever = { heure: number, cible: number, place: number, duree: number, glisse: number }
function Tir.programme(hasard: Random): { Lever }
	local levers: { Lever } = {}
	local sac: { number } = {}
	local cibles, places = table.create(6, 0), table.create(6, 0) -- l'heure où chacune sera de nouveau libre
	local heure, precedente = 0.5, 0
	while true do
		local avancee = heure / Tir.DUREE
		local duree = Tir.DEBOUT[1] + (Tir.DEBOUT[2] - Tir.DEBOUT[1]) * avancee
		if heure + duree > Tir.DUREE then
			return levers
		end
		if #sac == 0 then
			sac = table.clone(SAC)
			hasard:Shuffle(sac)
		end
		local libres = {}
		for place, libre in places do
			if libre <= heure and place ~= precedente then
				table.insert(libres, place)
			end
		end
		-- La première du sac qui est recouchée. Pas de piège au tout début : on apprend d'abord à tirer.
		local cible: number? = nil
		for rang, genre in if #libres > 0 then sac else {} do
			for c = genre, if genre == 1 then 3 else genre do
				if not cible and cibles[c] <= heure and (c ~= 6 or #levers >= 3) then
					cible = c
				end
			end
			if cible then
				table.remove(sac, rang)
				break
			end
		end
		if not cible then
			heure += 0.1
			continue
		end
		local place = libres[hasard:NextInteger(1, #libres)]
		local glisse = 0
		cibles[cible] = heure + duree + 0.6
		places[place] = heure + duree + 0.3
		-- Glisse d'une place à la voisine, si toute la rangée est vide.
		local rangee = if place <= 3 then 0 else 3
		local vide = true
		for i = rangee + 1, rangee + 3 do
			vide = vide and (i == place or places[i] <= heure)
		end
		if vide and avancee > 0.2 and hasard:NextNumber() < 0.4 then
			local colonne = place - rangee
			glisse = if colonne == 1 or (colonne == 2 and hasard:NextNumber() < 0.5) then Tir.ECART else -Tir.ECART
			for i = rangee + 1, rangee + 3 do
				places[i] = heure + duree + 0.3
			end
		end
		table.insert(levers, { heure = heure, cible = cible, place = place, duree = duree, glisse = glisse })
		precedente = place
		heure += Tir.RYTHME[1] + (Tir.RYTHME[2] - Tir.RYTHME[1]) * avancee
	end
end

return Tir

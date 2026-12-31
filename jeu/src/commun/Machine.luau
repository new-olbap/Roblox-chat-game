-- Machine à pince : ce que la carte, le serveur et les appareils partagent. Le prix, les chances et le temps pour viser sont dans Config.
-- Seulement des mots et des nombres : la carte s'en sert aussi, hors de Roblox.
-- Tout se mesure depuis le milieu de la machine, au sol : le joueur d'un côté est vers -Z, et sa droite vers -X.
local Machine = {}

Machine.REGLE = "La pince attrape toujours une boule. Le lot est tiré au hasard."
Machine.GARDE = 5 -- s pour lire son lot, puis la place est rendue : le bouton de Roblox revient, et on recommence si on veut
Machine.ANNONCE = 15 -- s pour refuser que son lot mythique soit annoncé

-- Où va la pince de chaque côté : de près de la vitre à près du milieu, dans sa part de la machine.
-- « MARGE » : à cette distance de la part voisine, deux pinces ouvertes ne se touchent jamais.
Machine.PRES, Machine.LOIN, Machine.LARGE, Machine.MARGE = 3.6, 1.4, 1.7, 1.25
Machine.VITESSE = 2.8 -- studs par seconde
Machine.PLAFOND, Machine.HAUT, Machine.BAS = 10.8, 8.3, 6.1 -- hauteurs du chariot, puis de la pince en haut et en bas
-- Des places : x, y, z
Machine.REPOS = { 0, 0, -2.5 }
Machine.TRAPPE = { -2.35, 0, -3.6 } -- le trou où la pince lâche la boule, à droite du joueur
Machine.PORTE = { -2.35, 1.5, -5.2 } -- où elle ressort
Machine.SORTIE = { 0, 7.9, -6.4 } -- où elle s'ouvre, au-dessus de sa tête

-- Le film d'une prise, en secondes depuis l'appui : la pince est en bas, elle a serré, elle est en haut, au-dessus du trou,
-- la boule sort par la porte, puis elle s'ouvre devant le joueur.
Machine.FILM = { bas = 1, serre = 1.3, haut = 2.2, trou = 3, sort = 3.6, ouvre = 4.4 }

-- La place permise la plus proche. Vide si ce ne sont pas des nombres : un tricheur peut envoyer n'importe quoi.
function Machine.borner(x: any, z: any): (number?, number?)
	if type(x) ~= "number" or type(z) ~= "number" or x ~= x or z ~= z then
		return nil, nil
	end
	local profondeur = math.clamp(-z, Machine.LOIN, Machine.PRES)
	local large = math.min(profondeur - Machine.MARGE, Machine.LARGE)
	return math.clamp(x, -large, large), -profondeur
end

-- 17.49 → « 17,49 % »
function Machine.pourcent(chance: number): string
	return tostring(chance):gsub("%.", ",") .. " %"
end

-- Les textes des deux panneaux et des boutons de Roblox, par nom. La carte les pose. Le serveur les réécrit en démarrant : elle a gardé ceux du jour où elle a été fabriquée.
function Machine.textes(Config: any): { [string]: string }
	local tir, essai = Config.TIR, Config.ESSAI
	local t = {
		Regle = Machine.REGLE,
		Tir = `Tir à la carabine : {tir.minimum} à {tir.maximum} par partie, {tir.duel} de plus en duel`,
		Carrousel = `Carrousel : {Config.CARROUSEL.tickets} si le groupe réussit`,
		Talents = `Scène de talents : {Config.TALENTS.tickets} par passage`,
		Essai = `Un essai : {essai.tickets} tickets ou {essai.pieces} pièces. Les chances sont les mêmes.`,
		Tickets = `Un essai : {essai.tickets} tickets`,
		Pieces = `Un essai : {essai.pieces} pièces`,
	}
	for _, s in Config.SORTES do
		t["Nom" .. s.cle], t["Rarete" .. s.cle], t["Chance" .. s.cle] = s.nom, s.rarete, Machine.pourcent(s.chance)
	end
	return t
end

return Machine

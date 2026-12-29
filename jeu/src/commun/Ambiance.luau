-- Quand a lieu le spectacle de lumières. Tout se calcule d'après l'heure du serveur : il n'y a rien à envoyer,
-- chacun voit la même chose au même moment, et qui arrive au milieu le voit là où il en est.
local Ambiance = {
	TOUTES_LES = 600, -- secondes entre deux débuts : à 14 h 00, 14 h 10, 14 h 20… Écris 60 pour en voir un par minute
	DUREE = 30, -- secondes ; la musique du spectacle dure autant
	ANNONCE = 20, -- prévient tant de secondes avant
	FINAL = 5, -- les dernières secondes : lumières dorées, et tous les faisceaux se croisent au-dessus de la roue
	-- Feu d'artifice, en secondes après le début : trois salves, puis deux bouquets pendant le final.
	-- Garde 1,2 seconde entre deux : avec ceux de la grande roue, il n'y a jamais plus de 3 éclats par seconde.
	FEUX = { 5, 6.2, 7.4, 12, 13.2, 14.4, 19, 20.2, 21.4, 26.5, 28 },
	FAISCEAU = 200, -- taille des faisceaux allumés ; éteints, ils attendent à la taille 1 dans les lampadaires
}

-- Où en est-on ? De 0 à DUREE pendant le spectacle, négatif avant : -20 veut dire « dans 20 secondes ».
function Ambiance.moment(heure: number): number
	local t = heure % Ambiance.TOUTES_LES
	return if t < Ambiance.DUREE then t else t - Ambiance.TOUTES_LES
end

return Ambiance

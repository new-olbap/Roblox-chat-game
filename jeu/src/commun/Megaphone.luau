-- Mégaphone de la place : tous ses réglages et ses textes sont ici. Les durées sont en secondes, les distances en studs.
local Megaphone = {}

-- La file et le tour
Megaphone.DUREE = 30 -- temps au micro
Megaphone.REPONSE = 12 -- temps pour répondre à « C'est à toi ! », puis on passe au suivant
Megaphone.PAUSE = 4 -- applaudissements entre deux tours
Megaphone.FILE_MAX = 10 -- joueurs dans la file
Megaphone.PUBLIC = 60 -- plus près que ça, on peut entrer dans la file, réagir et signaler
Megaphone.LOIN = 120 -- plus loin que ça, on perd sa place dans la file. On peut jouer au tir ou au carrousel en attendant.

-- Les signalements qui arrêtent un tour
Megaphone.VOTES_MIN = 3 -- il en faut toujours au moins autant
Megaphone.VOTES_POURCENT = 30 -- et au moins cette part du public
Megaphone.ANCIENNETE = 180 -- il faut être dans la partie depuis ce temps-là pour compter
Megaphone.CALME = 3 -- on ne signale pas pendant les premières secondes d'un tour
Megaphone.SIGNALEMENTS_MAX = 3 -- par joueur, pendant ATTENTE
Megaphone.SEULS_MAX = 2 -- signalements que personne d'autre n'a suivis, avant de devoir attendre
Megaphone.ATTENTE = 600 -- pour celui dont le tour a été arrêté, et pour celui qui signale trop

-- « couleur » : un nom de commun/Style.luau. « idees » : ce qu'on propose à celui qui ne sait pas quoi dire, 85 lettres au plus.
Megaphone.THEMES = {
	{
		nom = "Blague",
		aide = "Fais rire toute la place.",
		couleur = "rouge",
		idees = {
			"Que dit un escargot sur le dos d'une tortue ? Pas si vite !",
			"Pourquoi les plongeurs plongent en arrière ? Sinon, ils tombent dans le bateau !",
			"Que dit un zéro à un huit ? Jolie, ta ceinture !",
			"Quel est le comble pour un électricien ? Ne pas être au courant !",
			"Pourquoi le livre de maths est triste ? Il a trop de problèmes !",
			"Que fait une vache quand elle ferme les yeux ? Du lait concentré !",
			"Qu'est-ce qui est jaune et qui attend ? Jonathan !",
			"Que dit une imprimante dans la piscine ? J'ai papier !",
		},
	},
	{
		nom = "Question au public",
		aide = "Tu demandes, la place répond.",
		couleur = "canard",
		idees = {
			"Si ton frigo pouvait parler, il dirait quoi ?",
			"Quel bruit fait votre réveil ? Tous ensemble, à trois !",
			"Ton animal parle pendant une journée : tu lui demandes quoi ?",
			"Quel serait le pire parfum de glace du monde ?",
			"Qui sait dire « chaussette » dans une autre langue ?",
			"Quel objet inutile emporterais-tu sur la Lune ?",
			"Des bras en spaghetti ou des pieds en mousse : tu choisis quoi ?",
			"Quel super-pouvoir complètement nul aimerais-tu avoir ?",
		},
	},
	{
		nom = "Imitation",
		aide = "Fais deviner qui tu imites.",
		couleur = "jaune",
		idees = {
			"Un GPS perdu, qui fait semblant de connaître la route.",
			"Un pigeon qui passe un entretien d'embauche.",
			"Un commentateur de foot pendant une partie d'échecs.",
			"Un robot qui goûte de la purée pour la première fois.",
			"Une mouette qui vient de voir une frite.",
			"Un aspirateur qui a peur du noir.",
			"Un fantôme qui a le hoquet.",
			"Un dinosaure à la caisse d'un magasin.",
		},
	},
	{
		nom = "Annonce",
		aide = "Une nouvelle vraie ou folle.",
		couleur = "grenat",
		idees = {
			"On a retrouvé une chaussette toute seule. Elle est très triste.",
			"Les chevaux du carrousel réclament des carottes.",
			"On cherche trois personnes courageuses pour la grande roue !",
			"Attention, le pop-corn saute de joie : gardez vos distances.",
			"Un canard s'est échappé du stand de tir. Restez calmes.",
			"Météo de la fête : pluie de confettis toute la soirée.",
			"Grand concours du rire le plus bizarre. Ça commence maintenant !",
			"Super-pouvoir trouvé par terre. Il marche une fois sur dix.",
		},
	},
}

-- Les trois boutons du public. « son » : un nom de commun/Sons.luau. « unite » : pour compter, « 12 bravos ».
Megaphone.REACTIONS = {
	{ nom = "Bravo", son = "applaudir", unite = "bravo", couleur = "jaune" },
	{ nom = "Haha", son = "rire", unite = "rire", couleur = "canard" },
	{ nom = "Confettis", son = "confettis", unite = "confetti", couleur = "rouge" },
}

-- Combien de signalements arrêtent le tour.
function Megaphone.seuil(auditeurs: number): number
	return math.max(Megaphone.VOTES_MIN, math.ceil(auditeurs * Megaphone.VOTES_POURCENT / 100))
end

-- Anneaux de néon par seconde, selon la voix (0 : silence ou pas de micro, 1 : fort). Toujours moins de 3 : au-delà, ça clignote.
function Megaphone.cadence(voix: number): number
	return 1 + 1.9 * voix
end

-- « 0:23 »
function Megaphone.temps(secondes: number): string
	local s = math.max(0, math.ceil(secondes))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- « 12 bravos, 5 rires », vide si personne n'a réagi.
function Megaphone.bilan(totaux: { number }): string
	local morceaux = {}
	for i, r in Megaphone.REACTIONS do
		local n = totaux[i]
		if n > 0 then
			table.insert(morceaux, `{n} {r.unite}{if n > 1 then "s" else ""}`)
		end
	end
	return table.concat(morceaux, ", ")
end

return Megaphone

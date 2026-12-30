-- Feu de camp : tous les réglages, les règles et les questions. Le serveur et l'appareil font le même calcul.
local Feu = {}

-- 1. La question au-dessus du feu
Feu.DUREE = 300 -- s : elle change toute seule toutes les 5 minutes
Feu.PAUSE = 5 -- s entre deux changements : le temps de la lire
Feu.ECART = 20 -- une question ne revient jamais avant tant d'autres

-- Les voix qu'il faut pour en changer : plus de la moitié des joueurs assis. 1 sur 1, 2 sur 2, 2 sur 3, 3 sur 4, 5 sur 8.
function Feu.majorite(assis: number): number
	return assis // 2 + 1
end

-- 2. Le feu grandit à chaque joueur assis, jusqu'à huit.
Feu.PLACES = 8
local PETIT, GRAND = 0.7, 1.35 -- sa taille quand il est seul, et quand tous les coussins sont pris
local PRES, LOIN = 24, 32 -- studs : la portée de sa lumière, petit et grand

function Feu.taille(assis: number): number
	return PETIT + (GRAND - PETIT) * math.clamp(assis / Feu.PLACES, 0, 1)
end
function Feu.portee(taille: number): number
	return PRES + (LOIN - PRES) * (taille - PETIT) / (GRAND - PETIT)
end
-- La force de la lumière monte et descend de 10 % au plus : deux vagues de plus de deux secondes, jamais un éclat.
function Feu.lueur(heure: number): number
	return 1 + 0.06 * math.sin(heure * 2 * math.pi / 2.3) + 0.04 * math.sin(heure * 2 * math.pi / 3.7)
end

-- 3. La guimauve
Feu.ENTRE_GUIMAUVES = 8 -- s d'une guimauve à la suivante
Feu.CUISSON = 12 -- s : oubliée jusque-là, elle est retirée toute seule
Feu.CUISSONS = { -- « fin » : jusqu'à combien de secondes sur le feu. Aucune n'est punie.
	{ nom = "blanche", fin = 5, texte = "Encore toute blanche ! Elle est très douce." },
	{ nom = "doree", fin = 7.5, texte = "Parfaite ! Dorée dehors, fondante dedans." },
	{ nom = "brune", fin = 10, texte = "Bien grillée ! Elle va croustiller." },
	{ nom = "brulee", fin = math.huge, texte = "Un vrai petit charbon ! Certains adorent ça." },
}
function Feu.cuisson(t: number): any
	for _, cuisson in Feu.CUISSONS do
		if t < cuisson.fin then
			return cuisson
		end
	end
end

-- Sa couleur, seconde par seconde. La barre du joueur montre exactement les mêmes.
Feu.COULEURS = { { 0, "FFF8EE" }, { 4.4, "FDEBCF" }, { 5, "F8D08A" }, { 6.2, "EDA63F" }, { 7.5, "D07F2E" }, { 8.3, "8A4E27" }, { 10, "4B2C22" }, { 12, "231B1E" } }
function Feu.couleur(t: number): Color3
	local avant = Feu.COULEURS[1]
	for _, c in Feu.COULEURS do
		if t < c[1] then
			return Color3.fromHex(avant[2]):Lerp(Color3.fromHex(c[2]), math.max(0, (t - avant[1]) / (c[1] - avant[1])))
		end
		avant = c
	end
	return Color3.fromHex(avant[2])
end

-- 4. Les questions : à raconter ou à discuter, 85 lettres au plus. Rien qui divise pour de vrai (politique, religion, physique,
-- vie amoureuse), et rien qui fasse dire qui on est (âge, école, ville, vrai nom, réseaux).
Feu.QUESTIONS = {
	"Quel est le plus gros fou rire de ta vie ?",
	"Quelle histoire qui fait peur finit toujours par te faire rire ?",
	"Quelle vieille bêtise te fait encore rire aujourd'hui ?",
	"Si ce feu pouvait parler, quel secret raconterait-il ?",
	"Ta guimauve, tu la préfères dorée, brune ou charbon ?",
	"Quel bruit dans la nuit te fait sursauter à tous les coups ?",
	"Tu peux inviter un personnage à ce feu de camp : lequel, et pourquoi ?",
	"Quel est le meilleur goûter du monde ?",
	"Quel est le cadeau le plus raté que tu aies vu ?",
	"Un hibou vient te confier un message : que dit-il ?",
	"Une étoile filante passe : quel vœu complètement fou fais-tu ?",
	"Quel animal serait le meilleur professeur de sieste ?",
	"Tu trouves une carte au trésor : quel équipage emmènes-tu ?",
	"Quel plat rates-tu à chaque fois ?",
	"Quelle chose très drôle as-tu crue pendant longtemps ?",
	"Quel nom donnerais-tu à l'arbre le plus proche ?",
	"Quelle petite chose te met de bonne humeur à chaque fois ?",
	"Quelle est la plus belle surprise qu'on t'ait faite ?",
	"Quel jeu de récré mériterait d'être aux Jeux olympiques ?",
	"Quelle musique mettrais-tu pour l'entrée d'un escargot champion ?",
	"Tu construis une cabane dans les arbres : il y a quoi dedans ?",
	"Qui raconte les meilleures histoires : un pirate ou une mamie ?",
	"Quel objet as-tu perdu sans jamais comprendre comment ?",
	"Un ours s'assoit à côté de toi : tu lui parles de quoi ?",
	"Quelle est la plus longue attente de ta vie, et c'était pour quoi ?",
	"Quel conte changerais-tu, et comment finirait-il ?",
	"Quelle odeur te rappelle les vacances ?",
	"Tu gardes un zoo la nuit : quel animal fait le plus de bêtises ?",
	"Quel serait le pire endroit pour planter une tente ?",
	"Quelle expression n'as-tu jamais vraiment comprise ?",
	"Une guimauve devient magique : que se passe-t-il quand tu la manges ?",
	"Un lutin range tes affaires la nuit : que lui laisses-tu pour dire merci ?",
	"Quelle chose toute simple as-tu mis longtemps à apprendre ?",
	"Quelle est ta meilleure technique pour ne pas avoir froid ?",
	"Quel film regarderais-tu ce soir, sur un écran grand comme la lune ?",
	"Et s'il pleuvait autre chose que de l'eau : tu choisirais quoi ?",
	"Quel animal monterait le mieux la garde cette nuit ?",
	"Quelle fête inventerais-tu, et que mangerait-on ce jour-là ?",
	"Quelle est la chose la plus gentille qu'on ait faite pour toi ?",
	"Quel est le rêve le plus étrange dont tu te souviens ?",
}

return Feu

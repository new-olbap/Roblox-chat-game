-- Scène de talents : tous ses réglages et ses textes sont ici. Les durées sont en secondes, les distances en studs.
-- Les réactions du public et les règles des signalements sont celles du mégaphone : voir Megaphone.luau.
local Talents = {}

-- La file et le passage
Talents.DUREE = 60 -- temps sur scène
Talents.REPONSE = 12 -- temps pour répondre à « C'est à toi ! », puis on passe au suivant
Talents.REPOS = 120 -- celui qui vient de passer laisse sa place aux autres pendant ce temps-là, s'il y en a dans la file
Talents.FILE_MAX = 10 -- joueurs dans la file
Talents.PUBLIC = 45 -- plus près que ça, on peut entrer dans la file, réagir, noter et signaler ; la voix y est pleine
Talents.LOIN = 150 -- plus loin que ça, on perd sa place dans la file. On peut aller jusqu'à la place en attendant.

-- Les étoiles
Talents.NOTER = 10 -- temps pour noter, à la fin du passage
Talents.RESULTAT = 5 -- temps où la moyenne reste affichée
Talents.VU = 10 -- il faut avoir vu au moins autant du passage pour le noter
Talents.VOTES_MIN = 2 -- avant, pas de moyenne : on saurait qui a mis quoi
Talents.BAS = 3 -- en dessous, un encouragement

-- Les tickets : combien, c'est dans Config.TALENTS
Talents.TICKETS_APRES = 20 -- un passage plus court ne rapporte rien
Talents.BONUS_VOTES = 3 -- il faut au moins autant de votes pour devenir le meilleur du moment
Talents.MOMENT = 1800 -- on se compare aux passages de cette durée-là

-- « couleur » : un nom de commun/Style.luau, ou un code. « idees » : 85 lettres au plus, jamais les paroles ni le titre d'une vraie chanson.
-- « danse » : trois boutons de danse, et la musique. « musique » : le joueur la met s'il veut. « conseil » : au lieu de parler de son micro.
Talents.THEMES = {
	{
		nom = "Blague",
		aide = "Fais rire les bancs.",
		couleur = "rouge",
		idees = {
			"Pourquoi les fantômes ratent leurs blagues ? On voit tout de suite au travers !",
			"Que dit la lune au soleil ? Dis donc, on ne fait que se croiser !",
			"Pourquoi la gaufre est forte en maths ? Elle a des cases !",
			"Pourquoi la grande roue perd toutes les courses ? Elle tourne en rond !",
			"Pourquoi le canard arrive toujours à l'heure ? Il habite dans le coin !",
			"Que dit un micro timide ? Un, deux… un, deux… je préfère m'arrêter là !",
			"Pourquoi les chevaux du carrousel ne se perdent jamais ? Ils ont fait le tour !",
			"Pourquoi le rideau est tout rouge ? Parce qu'il y a du monde !",
		},
	},
	{
		nom = "Imitation",
		aide = "On devine qui c'est.",
		couleur = "jaune",
		idees = {
			"Un présentateur météo qui a oublié son parapluie.",
			"Une porte qui grince et qui rêve d'être chanteuse.",
			"Un chat qui fait semblant de ne pas avoir faim.",
			"Un escargot qui raconte sa course comme un pilote.",
			"Un grille-pain qui a peur des tartines.",
			"Une statue qui a le nez qui gratte.",
			"Un pirate qui a le mal de mer.",
			"Une marmotte réveillée en plein milieu de l'hiver.",
		},
	},
	{
		nom = "Chant",
		aide = "Avec ou sans musique.",
		couleur = "canard",
		musique = true,
		idees = {
			"Chante ta liste de courses comme un grand opéra.",
			"Invente une berceuse pour un dragon qui refuse de dormir.",
			"Chante la météo de demain comme une histoire très triste.",
			"Chante le mode d'emploi d'une machine à laver.",
			"Fais une chanson avec un seul mot : pamplemousse.",
			"Chante comme si tu étais sous l'eau, bulles comprises.",
			"Invente l'hymne officiel des chaussettes perdues.",
			"Chante ce que pense un poisson rouge dans son bocal.",
		},
	},
	{
		nom = "Danse",
		aide = "Trois danses au choix.",
		couleur = "grenat",
		danse = true,
		conseil = "Choisis ta danse : tout le public te regarde !",
		idees = {
			"Donne un nom ridicule à chaque danse avant de la lancer.",
			"Commente ta danse comme un film sur les animaux sauvages.",
			"Danse pour réveiller un ours qui dort au premier rang.",
			"Fais le professeur : le public doit danser avec toi.",
			"Présente ta danse comme si elle venait d'une autre planète.",
			"Danse comme si le sol était en guimauve.",
			"Change de danse chaque fois que le public crie ton nom.",
			"Arrête-toi d'un coup, et fais deviner quand tu repars.",
		},
	},
	{
		nom = "Histoire",
		aide = "Raconte, on t'écoute.",
		couleur = "FFB25C",
		idees = {
			"La chaussette qui est partie faire le tour du monde.",
			"Le nuage qui avait le vertige.",
			"Le pire pique-nique de tout l'univers.",
			"Un matin, la grande roue s'est mise à parler. Elle a dit…",
			"Comment tu as apprivoisé une toute petite tornade.",
			"Le chevalier qui avait peur de son cheval.",
			"Le secret du dernier bonbon au fond du paquet.",
			"Ta journée d'hier, mais racontée par ton sac.",
		},
	},
}

Talents.ENCOURAGEMENTS = {
	"Il fallait oser. Reviens quand tu veux !",
	"Monter sur scène, c'est déjà un exploit !",
	"Les plus grands ont commencé comme ça !",
	"Beau courage ! La prochaine sera la bonne.",
	"Le public attend déjà ton prochain numéro !",
	"Tu as fait le plus dur : monter. Bravo !",
}

-- La moyenne, à un chiffre après la virgule, ou rien s'il n'y a pas assez de votes.
function Talents.moyenne(notes: { number }): number?
	local somme = 0
	for _, note in notes do
		somme += note
	end
	return if #notes >= Talents.VOTES_MIN then math.floor(somme / #notes * 10 + 0.5) / 10 else nil
end

-- « 4,2 sur 5 »
function Talents.sur5(moyenne: number): string
	return (string.format("%.1f", moyenne):gsub("%.", ",")) .. " sur 5"
end

return Talents

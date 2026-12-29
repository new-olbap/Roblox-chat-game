-- Grande roue : ses réglages, le calcul de son angle et les questions de ses cabines.
-- Le serveur et chaque appareil font ce même calcul : la roue est au même endroit pour tout le monde.
local Roue = {}

-- Réglages
Roue.CABINES = 12
Roue.RAYON = 34 -- studs
Roue.TOUR = 70 -- secondes pour un tour, sans compter les arrêts
Roue.PAUSE = 5 -- secondes d'arrêt quand une cabine occupée arrive en haut
Roue.DOUCEUR = 1.5 -- secondes pour ralentir, puis pour repartir
Roue.DISTANCE_QUAI = 20 -- studs : plus loin du quai, on ne peut pas monter
Roue.DELAI_QUESTION = 3 -- secondes au moins entre deux questions dans une cabine
local AVANCE = 1 -- seconde : un arrêt est annoncé au moins aussi tôt, pour que tous les appareils le sachent avant de ralentir
local VITESSE = 360 / Roue.TOUR -- degrés par seconde

-- 1. L'horaire. La roue tourne à vitesse constante depuis « depart », où elle était à « angle » (en degrés).
-- Avec un « arret », elle ralentit, reste PAUSE secondes pile à cet angle, puis repart.
export type Horaire = { depart: number, angle: number, arret: number? }

function Roue.ecrire(h: Horaire): string
	return `{h.depart};{h.angle};{h.arret or ""}` -- Luau écrit tous les chiffres utiles : relu, c'est exactement le même horaire
end
function Roue.lire(texte: any): Horaire
	local t = string.split(if type(texte) == "string" then texte else "", ";")
	return { depart = tonumber(t[1]) or 0, angle = tonumber(t[2]) or 0, arret = tonumber(t[3]) }
end

-- L'heure à laquelle la roue s'immobilise.
function Roue.arrive(h: Horaire): number
	return if h.arret then h.depart + (h.arret - h.angle) / VITESSE + Roue.DOUCEUR / 2 else math.huge
end

-- L'angle de la roue à cette heure, en degrés.
function Roue.angle(h: Horaire, heure: number): number
	if not h.arret then
		return h.angle + (heure - h.depart) * VITESSE
	end
	-- Compté depuis le milieu de l'arrêt, car le ralentissement et la reprise sont le même mouvement à l'envers.
	local t = heure - Roue.arrive(h) - Roue.PAUSE / 2
	local ecart = math.max(0, math.abs(t) - Roue.PAUSE / 2)
	local u = math.min(ecart / Roue.DOUCEUR, 1)
	-- La vitesse suit 3u² - 2u³ : ni le ralentissement ni la reprise ne commencent d'un coup. Voici le chemin fait.
	local chemin = Roue.DOUCEUR * (u ^ 3 - u ^ 4 / 2) + math.max(0, ecart - Roue.DOUCEUR)
	return h.arret + math.sign(t) * VITESSE * chemin
end

-- 2. Les cabines, de 1 à CABINES. À 90 degrés, on est tout en haut.
function Roue.place(n: number): number -- où est la cabine quand la roue est à l'angle 0
	return (n - 0.5) * 360 / Roue.CABINES
end
function Roue.hauteur(n: number, angle: number): number -- de -1 (tout en bas) à 1 (tout en haut)
	return math.sin(math.rad(Roue.place(n) + angle))
end

-- 3. L'horaire qui doit remplacer « h », ou rien s'il convient encore. La roue s'arrête pour les cabines occupées.
function Roue.suivant(h: Horaire, maintenant: number, occupees: { [number]: boolean }): Horaire?
	local arrive, prevu = Roue.arrive(h), h.arret
	if maintenant >= arrive + Roue.PAUSE + Roue.DOUCEUR then
		prevu = nil -- cet arrêt est fini
	elseif maintenant > arrive - Roue.DOUCEUR - AVANCE then
		return nil -- trop tard pour changer : des appareils ralentissent peut-être déjà
	end
	local angle = Roue.angle(h, maintenant)
	local trop = VITESSE * (AVANCE + Roue.DOUCEUR / 2) -- plus près du haut que ça, une cabine passe sans s'arrêter
	local reste = math.huge
	for n = 1, Roue.CABINES do
		if occupees[n] then
			reste = math.min(reste, (90 - Roue.place(n) - angle - trop) % 360 + trop)
		end
	end
	local voulu = if reste < math.huge then angle + reste else nil
	if voulu == prevu or (voulu and prevu and math.abs(voulu - prevu) < 0.001) then
		return nil
	end
	local depuis = angle % 360
	return { depart = maintenant, angle = depuis, arret = if voulu then depuis + reste else nil }
end

-- 4. Les questions. Elles se suivent dans cet ordre dans chaque cabine, à partir d'une question au hasard.
-- Pour des inconnus de 13 ans et plus : rien de personnel (âge, ville, école, réseaux), ni amour, ni argent, ni physique.
Roue.QUESTIONS = {
	"Quel super-pouvoir complètement nul aimerais-tu avoir ?",
	"Quel animal ferait le pire chauffeur de bus ?",
	"Tu préfères éternuer des paillettes ou pleurer du sirop ?",
	"Quel objet de la maison gagnerait une bagarre générale ?",
	"Quelle garniture de crêpe bizarre oserais-tu goûter ?",
	"Si les chats parlaient, de quoi se plaindraient-ils en premier ?",
	"Où vont les chaussettes qui disparaissent au lavage ?",
	"Quel est ton talent le plus inutile ?",
	"Pizza ou frites : tu gardes quoi pour toute la vie ?",
	"Si notre cabine décollait, on irait où en premier ?",
	"Quel serait ton cri de guerre ?",
	"Tu préfères affronter un canard géant ou cent mini-chevaux ?",
	"Quelle chanson te reste dans la tête en ce moment ?",
	"Quel dessin animé voudrais-tu habiter pendant une semaine ?",
	"Quel parfum de glace ne devrait jamais exister ?",
	"Un zombie arrive : quel objet près de toi te sert de bouclier ?",
	"Qui rit a perdu : quelle est ta blague la plus nulle ?",
	"Quel métier serait le plus drôle fait par un pingouin ?",
	"Tu préfères vivre sous l'eau ou dans les nuages ?",
	"Quelle règle absurde inventerais-tu pour cette fête foraine ?",
	"Quel légume a l'air le plus sympa ?",
	"Que dirais-tu à ton réveil s'il pouvait t'entendre ?",
	"Tu trouves un dinosaure dans le jardin : tu l'appelles comment ?",
	"Quel film sais-tu faire deviner en trois mots ?",
	"Quel est le meilleur goût de chips, une bonne fois pour toutes ?",
	"Si tu devenais une attraction, tu serais laquelle ?",
	"Quel sport serait plus drôle avec des canards ?",
	"Tu regardes en bas sans trembler, ou tu fermes les yeux ?",
	"Quel mot te fait rire sans raison ?",
	"Quelle question poserais-tu à un extraterrestre ?",
	"Barbe à papa ou pop-corn : qui gagne le grand combat ?",
	"Quel serait ton nom de super-héros raté ?",
	"Si tu rapetissais comme une souris, où te cacherais-tu ?",
	"Quel bruit d'animal imites-tu le mieux ?",
	"Quel jeu vidéo voudrais-tu vivre en vrai ?",
	"Que mettrais-tu dans un sandwich pour faire fuir tout le monde ?",
	"Tu préfères marcher en dansant ou parler en chantant, pour toujours ?",
	"Quelle excuse géniale donnerais-tu pour arriver en retard ?",
	"Quel monstre est bien trop mignon pour faire peur ?",
	"Quelle corvée donnerais-tu en premier à ton robot ?",
	"Si tu étais un bruit, lequel serais-tu ?",
	"Quelle odeur transformerais-tu en parfum ?",
	"Quel animal voudrais-tu comme voisin de cabine ?",
	"Quelle serait la première chose que tu ferais sur la Lune ?",
	"Combien de crêpes avant de rouler par terre ?",
	"Quel personnage ferait le pire colocataire ?",
	"Tu préfères voler très lentement ou courir très vite en arrière ?",
	"Quel objet emporterais-tu sur une île déserte, sauf un téléphone ?",
	"Si on ajoutait une couleur à l'arc-en-ciel, tu l'appellerais comment ?",
	"Quelle est la chose la plus étrange que tu aies mangée ?",
	"Tu deviens un fantôme gentil : quelle farce fais-tu en premier ?",
	"Un chien qui parle ou un chat qui fait le ménage : tu choisis qui ?",
	"Quel pouvoir aurait une épée magique en mousse ?",
	"Quelle danse fais-tu quand personne ne regarde ?",
	"Quelle invention manque vraiment à l'humanité ?",
	"Des mains en spaghettis ou des pieds en guimauve : tu prends quoi ?",
	"Quel serait le titre du film de ta journée ?",
	"Quel animal aurait les meilleurs ragots à raconter ?",
	"Que cache la porte la plus secrète de cette fête ?",
	"Si tu changeais de voix pendant une heure, tu prendrais laquelle ?",
}

return Roue

-- Écran de débat : les durées, la règle de victoire et les 50 questions. Tout ce qui se change est ici.
local Debat = {}

-- Secondes de chaque étape
Debat.DUREES = {
	Choix = 20, -- on se place sur une dalle ; 20 de plus tant qu'il n'y a qu'une seule personne
	Discussion = 60,
	Vote = 10, -- le dernier vote : on peut encore changer de dalle
	Resultat = 10,
}
-- Distances en studs, depuis le milieu des deux dalles
Debat.PRES = 24 -- debout plus près que ça, on lit la consigne et le temps en haut de son écran
Debat.ANNONCE = 85 -- plus près que ça, un message prévient qu'un débat commence : l'arrivée est à 80

-- « avant » et « apres » : le camp (« A » ou « B ») de chaque votant, au premier puis au dernier vote.
-- Rend combien de personnes chaque camp a prises à l'autre. Il faut avoir voté les deux fois pour compter.
function Debat.convaincus(avant: { [any]: string }, apres: { [any]: string }): { [string]: number }
	local n = { A = 0, B = 0 }
	for joueur, camp in apres do
		if avant[joueur] and avant[joueur] ~= camp then
			n[camp] += 1
		end
	end
	return n
end

-- Le camp qui a convaincu le plus de monde. Rien : égalité.
function Debat.gagnant(a: number, b: number): string?
	return if a > b then "A" elseif b > a then "B" else nil
end

-- { question, réponse de la dalle rose, réponse de la dalle cyan }
-- 60 signes au plus pour une question, 22 pour une réponse : au-delà, ça s'écrit trop petit sur l'écran.
Debat.QUESTIONS = {
	{ "Pain au chocolat ou chocolatine ?", "Pain au chocolat", "Chocolatine" },
	{ "Qui commande vraiment à la maison ?", "Mon chat", "Ma console" },
	{ "Tu préfères voler ou être invisible ?", "Voler", "Invisible" },
	{ "Un nuage, ça a quel goût ?", "Barbe à papa", "Chou-fleur" },
	{ "Les frites, avec quoi ?", "Ketchup", "Mayo" },
	{ "Les pigeons : agents secrets ou simples pigeons ?", "Agents secrets", "Simples pigeons" },
	{ "Les céréales : lait avant ou après ?", "Avant", "Après" },
	{ "Le monstre sous ton lit a peur de quoi ?", "De l'aspirateur", "De mes chaussettes" },
	{ "Ananas sur la pizza ?", "Oui", "Jamais" },
	{ "Affronter 1 canard géant ou 100 mini-chevaux ?", "Canard géant", "100 mini-chevaux" },
	{ "Plutôt mer ou montagne ?", "Mer, sable partout", "Montagne, ça grimpe" },
	{ "Coincé dans un ascenseur : avec qui ?", "Un mime bavard", "Un clown timide" },
	{ "Le dernier morceau de gâteau, il est à qui ?", "Au plus rapide", "On partage" },
	{ "Un hot-dog, c'est un sandwich ?", "Bien sûr", "Jamais de la vie" },
	{ "Vivre sans musique ou sans vidéos ?", "Sans musique", "Sans vidéos" },
	{ "Ton super-pouvoir un peu nul ?", "Voler à 2 cm du sol", "Ronfler en musique" },
	{ "Le meilleur bruit du monde ?", "Papier bulle", "Paquet de chips" },
	{ "Un poisson rouge, ça pense à quoi ?", "À rien du tout", "Dominer le monde" },
	{ "Les fantômes, tu y crois ?", "Oui, le mien ronfle", "Non, et eux non plus" },
	{ "Où vont les chaussettes perdues ?", "Dans la machine", "En vacances" },
	{ "Pizza froide au petit déjeuner ?", "Un délice", "Un crime" },
	{ "Un dinosaure sonne chez toi. Tu dis quoi ?", "Entre, y a du gâteau", "Il n'y a personne" },
	{ "Voir des dinosaures ou des voitures volantes ?", "Dinosaures", "Voitures volantes" },
	{ "À la fête, on mange avant ou après les manèges ?", "Avant", "Après, c'est plus sûr" },
	{ "Compter les moutons, ça endort qui ?", "Moi", "Les moutons" },
	{ "Voyager en tapis volant ou en baignoire à moteur ?", "Tapis volant", "Baignoire à moteur" },
	{ "Parler aux chats ou comprendre les bébés ?", "Parler aux chats", "Comprendre les bébés" },
	{ "Barbe à papa ou pop-corn ?", "Barbe à papa", "Pop-corn" },
	{ "Le lundi, on en fait quoi ?", "On le supprime", "On le colle à mardi" },
	{ "Qui va sauver le monde ?", "Mamie en trottinette", "Hamster ninja" },
	{ "Raclette en plein été ?", "Évidemment", "Faut arrêter" },
	{ "Rire comme un canard ou éternuer des paillettes ?", "Rire de canard", "Paillettes" },
	{ "Le plus dur : se taire ou rester sérieux ?", "Se taire", "Rester sérieux" },
	{ "Le réveil sonne : debout ou encore 5 minutes ?", "Debout", "Encore 5 minutes" },
	{ "Montagnes russes ou maison hantée ?", "Montagnes russes", "Maison hantée" },
	{ "Ton ami imaginaire, c'est lequel ?", "Licorne grognon", "Pingouin DJ" },
	{ "La sieste, une matière à l'école ?", "Oui, avec des notes", "Non, trop de pression" },
	{ "Couper les spaghettis, c'est permis ?", "Permis", "Interdit" },
	{ "Les extraterrestres nous regardent. Ils font quoi ?", "Ils rigolent", "Ils prennent des notes" },
	{ "Dormir les pieds sous la couette ou dehors ?", "Dessous, à l'abri", "Dehors, même pas peur" },
	{ "Chat ou chien : qui est le plus malin ?", "Chat", "Chien" },
	{ "Un dragon comme taxi ou un kangourou comme sac ?", "Dragon taxi", "Kangourou sac" },
	{ "Le chocolat : tu croques ou tu laisses fondre ?", "Je croque", "Je laisse fondre" },
	{ "L'école commence à 14 h ou finit à 14 h ?", "Commence à 14 h", "Finit à 14 h" },
	{ "Marcher à reculons ou tout dire en chantant ?", "À reculons", "En chantant" },
	{ "Escargot motivé contre tortue endormie : qui gagne ?", "Escargot", "Tortue" },
	{ "Tu deviens un objet : lequel ?", "Grille-pain", "Parapluie" },
	{ "La soupe, ça se boit ou ça se mange ?", "Ça se boit", "Ça se mange" },
	{ "Et si on vivait dans un jeu vidéo ?", "C'est sûr, ça bugue", "Non, trop de devoirs" },
	{ "Le bout de la baguette, tu le manges en chemin ?", "C'est la loi", "J'attends la table" },
}

return Debat

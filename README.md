# Fête foraine (nom provisoire)

Un jeu Roblox français où l'on vient parler avec des inconnus au chat vocal de proximité, dans une fête foraine de nuit. 40 joueurs par serveur, sur téléphone, tablette, PC et manette.

![La fête vue d'en haut](apercus/ensemble.jpg)

## Voir la fête en vidéo

![Une visite de la fête](apercus/visite.webp)

[La même visite, avec la musique](apercus/visite.mp4)

Une vidéo par attraction : [Grande roue](apercus/roue.mp4) · [Tir à la carabine](apercus/tir.mp4) · [Carrousel](apercus/carrousel.mp4) · [Mégaphone](apercus/megaphone.mp4) · [Débat](apercus/debat.mp4) · [Buvettes](apercus/buvettes.mp4) · [Coins détente](apercus/coins.mp4) · [Spectacle](apercus/spectacle.mp4)

En images : [le feu de camp](apercus/feu.jpg) · [le photomaton](apercus/photomaton.jpg) · [la scène de talents](apercus/talents.jpg) · [l'Attrape-surprise](apercus/machine.jpg) · [les pseudos](apercus/pseudos.jpg) · [les lots portés](apercus/parures.jpg)

Ces vidéos sont faites dans Blender avec les vrais scripts du jeu : ce ne sont pas des captures de Roblox. Vidéos et images montrent encore l'ancienne carte, les anciennes couleurs et les anciens boutons : elles seront refaites à la fin.

## La carte

![Le plan de la fête, vu du dessus](apercus/plan.jpg)

Une place ronde au milieu, une grande boucle qui passe devant les attractions, et une promenade tout autour, avec une colline, un étang, un labyrinthe et de petits bois : 94 arbres taillés en blocs, de 13 modèles différents. Trois terrains gardent la place des prochaines attractions. Couleurs : rouge, crème, or et bleu canard, sous un ciel bleu nuit.

Ces images sont faites dans Blender : dans Roblox, la nuit peut être un peu plus claire ou plus sombre. Pour la changer dans Studio : **Lighting > ExposureCompensation** (0,25 au départ ; plus grand = plus clair).

## Installer dans Roblox Studio

Pour la première fois, suis plutôt [la marche à suivre, étape par étape](SAMEDI.md) : elle renvoie ici quand il faut.

Les menus sont écrits ici en anglais. Si ton Studio est en français : **Alt+S**, cherche « Language » (ou « Langue »), choisis **English**, puis redémarre Studio.

1. En haut à gauche de cette page, vérifie que la branche est `claude/happy-meitner-2wq2ya`. Clique sur **Code > Download ZIP**, puis décompresse le fichier. Ouvre `jeu/FeteForaine.rbxl` : le jeu fonctionne déjà, avec des formes simples.
2. **File > Import**, choisis `blender/FeteForaine_modeles.fbx`, garde les réglages proposés (« Scale Unit » reste sur **Studs**) et importe. Il y a 566 morceaux : laisse-lui quelques minutes.
3. Ouvre la fenêtre **Window > Output** : c'est là que Studio écrit ses messages. Puis ouvre **Window > Script > Command Bar** (raccourci : **Ctrl+9**), colle cette ligne et appuie sur **Entrée**, ou sur **Run** si ta barre a ce bouton :

   ```lua
   require(game.ServerStorage.InstallerModeles)()
   ```

4. La fenêtre Output écrit « Terminé : 3034 pièces posées » : les modèles Blender ont pris leur place. Un message rouge dit ce qui manque. S'il reste un modèle importé vide, supprime-le. Enregistre avec **Ctrl+S**.
5. **File > Publish** : donne un nom, un genre et une description au jeu, puis clique sur **Save**. Le jeu est en ligne, mais toi seul peux y entrer.
6. Fais les réglages ci-dessous, puis refais **File > Publish**. N'appuie sur **Continue** que le jour où tu veux ouvrir le jeu à tout le monde.

### Réglages à faire une seule fois, à la main

Roblox ne permet pas de les écrire dans le fichier.

| Où | Quoi |
|---|---|
| Site Roblox : **Settings > Account Info** | Fais vérifier ton âge : c'est obligatoire pour ouvrir le jeu au public et pour parler au micro. Ton compte doit avoir au moins 2 jours |
| Studio : **File > Experience Settings > Communication** | Allume **Enable Voice Chat** |
| Studio : **File > Experience Settings > Security** | Allume **Allow Mesh / Image APIs** : le jeu fabrique lui-même les dessins de ses boutons. Sans ce réglage, les boutons n'ont que leurs mots |
| Studio : **File > Avatar Settings**, menu **⋯** | Choisis **R15 Only** : un corps en 15 morceaux, pour les poses du tir, du cheval et du micro |
| Creator Dashboard : ton jeu > **Configurations > Places** > ta place > **Access** | **Maximum Visitor Count** : 40, puis **Save Changes** |
| Creator Dashboard : ton jeu > **Publish settings > Content ratings** | Remplis tout le questionnaire (15 minutes à 1 heure). Type **Game** ; « social hangout » : oui ; espaces privés : non. Vend des objets numériques (« digital goods ») : oui. Vend des objets au hasard (« random items ») : non, la machine à pince ne prend que des tickets et des pièces gagnés en jouant. « Media sharing » : oui aux deux questions, car le photomaton ouvre le partage de l'appareil et respecte `IsContentSharingAllowed`. Pour le reste, réponds selon ce qu'il y a dans le jeu |

**Âge des joueurs.** Roblox range un jeu où l'on vient surtout discuter dans les « social hangouts » : il est réservé aux **16 ans et plus**, âge vérifié. Un jeu où l'on vient surtout jouer aux attractions peut s'ouvrir aux 9-15 ans, donc dès 13 ans. Il faut d'abord payer 1 000 Robux (remboursables) ou avoir Roblox Plus ou Premium depuis 2 mois, puis réussir une [évaluation de Roblox](https://create.roblox.com/docs/production/publishing/kids-and-select) : le jeu ouvre aux 16 ans et plus, et doit attirer 100 joueurs très actifs en 60 jours. De plus, deux joueurs d'âges trop éloignés ne peuvent pas s'entendre au micro.

### Envoyer les sons

La musique et les sons sont dans `jeu/sons`. Roblox oblige à les envoyer avec ton compte :

1. Dans Studio : **Window > Asset Manager**, bouton d'import, choisis tous les fichiers `.ogg` de `jeu/sons`.
2. Attends que Roblox les accepte (souvent moins d'une heure, parfois plus).
3. Clic droit sur un son > **Copy Asset ID**. Puis, dans la fenêtre **Explorer** (sinon : **Window > Explorer**), ouvre `ReplicatedStorage`, `Commun`, et double-clique sur `Sons`. Colle le numéro sur la ligne du même nom, à la place du 0.
4. Refais **File > Publish** : sans ça, le jeu en ligne reste sans musique.

En attendant, le jeu utilise de petits sons fournis par Roblox, et il n'y a pas de musique. [Écouter les sons](apercus/sons.mp3)

### Mettre les articles en vente

Quand tu veux, une fois le jeu publié. En attendant, la boutique écrit « Bientôt ».

1. Dans le Creator Dashboard, ouvre ton jeu, puis **Monetization**. Dans **Passes**, crée Fly et VIP. Dans **Developer Products**, crée Titre, Traînée de pas et Aura.
2. Ne crée pas les six autres : ils ne sont pas encore construits, et quelqu'un pourrait payer pour rien. Laisse leur numéro à 0.
3. Donne à chacun son prix, celui qui est écrit dans `Config` : le joueur paie le prix du site. Pour une passe, c'est dans sa page **Sales** : mets-la aussi en vente.
4. Dans **Monetization > Shop > Item catalog**, pour Titre, Traînée de pas et Aura : **⋮ > Hide from Shop**, puis **Save** en haut à droite. Dans la boutique de Roblox, on ne pourrait pas choisir son modèle.
5. Sur chaque article : **⋯ > Copy Asset ID**. Colle le numéro dans `Commun > Config`, à la ligne du même nom, à la place du 0. Puis refais **File > Publish**.

### Mettre à jour

- Garde d'abord une copie de ta version.
- Refais les étapes 1 à 4 avec le nouveau `.rbxl` **et** le nouveau `.fbx`, toujours ensemble.
- Recopie dans la nouvelle version ce que tu avais rempli : numéros des articles (`Commun > Config`), numéros des sons (`Commun > Sons`), réglages.
- Jeu déjà en ligne : **File > Publish As**, choisis ton jeu, puis sa place, et clique sur **Overwrite**. Puis, dans le Creator Dashboard : ton jeu > **Configurations > Server management > Restart Servers**, coche **Restart only servers with outdated versions**. Les joueurs gardent leurs pièces et leurs tickets.

## Ce qu'il y a dans la fête

| Lieu | Ce qu'on y fait |
|---|---|
| **Grande roue** (gratuite) | Au quai : **E** pour « Rencontrer quelqu'un », **F** pour « Avec mes amis ». Une question drôle s'affiche dans la cabine de 4 places, avec un bouton « Autre question ». Arrêt de 5 secondes tout en haut, avec un feu d'artifice si vous êtes au moins deux. |
| **Tir à la carabine** (20 pièces) | 4 places. Un appui sur **E** et ça commence : 3, 2, 1, puis 45 secondes de cibles de plus en plus rapides. Série jusqu'à x3, duel si plusieurs places sont prises. 5 à 20 tickets selon l'adresse, 3 de plus en duel. La toute première partie est offerte. |
| **Mégaphone** | Entre dans la file, choisis un thème, puis monte sur scène : 30 secondes, et ta voix porte sur toute la fête. Le public envoie des bravos, des rires et des confettis. Chacun peut le couper pour lui, ou signaler un tour. |
| **Écran de débat** | Une question légère, deux dalles. 20 secondes pour choisir, 60 pour convaincre les autres à la voix, puis un dernier vote. Le camp qui a fait changer d'avis le plus de monde gagne. |
| **Carrousel** (gratuit) | 12 chevaux : appuie sur **E** quand celui que tu veux passe devant toi, son nom est écrit sur le bouton. Avec **F**, tu montes à côté de quelqu'un. Tour de 60 secondes, avec un mini-jeu d'anneaux si tu veux. Quatre anneaux réussis ensemble : tout s'illumine et chaque joueur qui en a attrapé au moins un gagne 3 tickets. |
| **Buvettes** | Barbe à papa, pop-corn, crêpes, gaufres : **E** pour acheter (10 pièces), **F** pour préparer soi-même en 10 secondes. Deux gestes réussis sur trois donnent une grande version décorée. On peut manger, puis trinquer ou offrir sa part au joueur juste à côté. |
| **Feu de camp** | Au bout du sentier de gauche, au calme : 8 coussins autour d'un feu qui grandit quand on s'assoit. Une question drôle s'affiche au-dessus, nouvelle toutes les 5 minutes ou par vote. On fait griller une guimauve, puis on la mange ou on l'offre à son voisin, qui accepte ou refuse. |
| **Photomaton** | À droite de l'arche, pour 1 à 4 joueurs. Chacun dit « D'accord » et choisit sa pose. 3, 2, 1, quatre photos, puis la bande avec les pseudos et la date. Chacun peut la garder dans son album (12 au plus), la supprimer, ou l'enregistrer avec la fenêtre de partage de Roblox. |
| **Scène de talents** | Au bout du sentier de droite. Entre dans la file, choisis blague, imitation, chant, danse ou histoire : 60 secondes sur scène, et ta voix porte jusqu'aux bancs. Le public réagit, puis donne de 1 à 5 étoiles ; seule la moyenne s'affiche. 5 tickets par passage, 3 de plus pour le meilleur du moment, 30 par jour au plus. |
| **Attrape-surprise** (200 tickets ou 600 pièces) | Une grande machine à pince, 4 joueurs à la fois. On tient **E** appuyé pour payer en tickets, **F** en pièces : les chances s'affichent avant. On place la pince, on appuie : elle attrape toujours une boule. Titre, traînée de pas, aura, Fly ou lot secret : c'est tiré au hasard, et les chances sont écrites sur le panneau. Un lot qu'on a déjà, gagné ou acheté, rend 100 tickets. Le VIP n'est pas dans la machine : il se trouve seulement dans la boutique. |
| **Les lots portés** | Les traînées suivent les pas, les auras tournent autour des pieds. Le Fly (bouton aux ailes, **V** au clavier, L2 à la manette) fait voler doucement, sous un plafond et entre les murs de la fête ; il se coupe pendant les activités. On choisit ce qu'on porte dans « Mes récompenses ». |
| **La grande promenade** | Un chemin fait tout le tour de la fête, avec des petits bois et des bancs tournés vers les lumières. Des poteaux à flèches disent où mène chaque chemin. Trois panneaux « Bientôt » gardent la place des montagnes russes, de la maison hantée et des autos tamponneuses. |
| **Colline** | À gauche. On monte les terrasses, et deux bancs en haut regardent toute la fête. |
| **Étang** | À droite. Un ponton avec deux bancs face à face, des lanternes sur l'eau et quatre petits canards. |
| **Labyrinthe** | À côté de l'étang. Passer l'arche lance le chronomètre : trouve la cloche et sonne-la. Le jeu garde ton record, et le meilleur temps s'affiche à l'entrée. |
| **Coins détente** | 5 coins d'herbe et 18 coussins, loin les uns des autres pour que les conversations ne se mélangent pas. L'un d'eux est caché dans le petit bois. |
| **Mon pseudo** | Dans le menu : 12 polices, 12 couleurs, une couleur libre ou un dégradé. Ton nom change au-dessus de ta tête, et tout le monde le voit quand tu enregistres. Le titre gagné s'affiche dessous, et « AFK » au-dessus quand tu es absent. |
| **Spectacle de lumières** | Toutes les 10 minutes, 30 secondes de faisceaux et de feux d'artifice sur toute la fête. |

On gagne 10 pièces par minute, 15 près d'un autre joueur, et 4 quand on est absent (5 minutes sans bouger ni parler). Chacun reçoit 100 tickets à sa première visite. Après 20 minutes de jeu, la course rapide et le super saut sont à lui pour toujours. Les pièces, les tickets et les essais ne se vendent pas en Robux. Les pièces, les tickets et les réglages sont gardés d'une visite à l'autre. Les joueurs se traversent : personne ne peut bloquer un passage ni pousser les autres.

Dans **Réglages**, chaque joueur peut réduire les animations, couper la musique, les sons, le mégaphone ou la scène de talents. Quand quelqu'un parle à côté, la musique et les sons baissent tout seuls. Aucune lumière ne clignote plus de 3 fois par seconde.

## Tester

Dans Studio, lance une partie seul avec **F5** (**Maj+F5** pour l'arrêter). Pour les activités à plusieurs : en haut à gauche, dans la liste à côté du bouton **Play**, choisis **Server & Clients**, mets 2 joueurs, puis clique sur **Play**. À la fin, clique sur **End Session**. Pour voir le jeu comme sur un téléphone : **Test > Device Emulator** (« Device Simulator » dans les versions récentes).

| Quoi | Ce que tu dois voir |
|---|---|
| Arrivée | Tu apparais devant l'arche. À gauche : tes pièces, tes tickets, « Mes récompenses », « Pseudo », « Réglages » et « Boutique ». |
| Carte et lumières | Fais le tour de la grande boucle : le chemin se voit partout, chaque stand s'ouvre vers lui, et rien n'éblouit. Regarde aussi un visage de près, au tir et dans un coin détente. Trop sombre ou trop clair : dis-le-moi. |
| Grande roue, à 2 | Au quai, appuyez tous les deux sur **E** (« Rencontrer quelqu'un ») : même cabine, même question. Arrêt de 5 secondes en haut, puis « Encore un tour ? ». Descends aussi en plein vol : tu es reposé sur le quai. |
| Tir, seul puis à 2 | Arrive en courant et appuie sur **E** : ton personnage s'arrête net, sans courir sur place. 20 pièces en moins, la caméra passe derrière ton épaule, 3-2-1. À deux, le même départ et les scores au-dessus du stand. « Quitter » avant le départ rend les 20 pièces. À la fin, le bouton de Roblox revient avec « Rejouer ». |
| Mégaphone, à 2 | L'un entre dans la file et monte. L'autre lui envoie des bravos, puis coupe le mégaphone pour lui dans « Options ». |
| Débat, à 2 | Un joueur sur chaque dalle. L'un change de camp pendant le « Dernier vote ! » : l'autre camp gagne, avec des confettis. |
| Carrousel, à 2 | Au quai, regarde le nom du cheval changer sur le bouton, puis monte. L'autre monte à côté avec **F**. Touchez « Jouer aux anneaux » et attrapez-en quatre ensemble dans le même tour. |
| Buvettes, à 2 | Achète une crêpe avec **E** : elle arrive dans ta main. Prépare avec **F** pendant que l'autre reste collé au comptoir : tu vois quand même ta crêpe. Mange. Côte à côte, un bouton de Roblox apparaît sur l'autre joueur : « Trinquer » s'il tient quelque chose, « Offrir » s'il n'a rien. Il accepte ou refuse. |
| Feu de camp, seul puis à 3 | Assieds-toi : le feu grandit, et deux boutons de Roblox arrivent sur les flammes. Fais griller une guimauve et retire-la quand elle est dorée, vers 6 secondes ; à 10, elle brûle. À 3 : « Autre question » attend la majorité. Offre ta guimauve : l'autre accepte ou refuse. Lève-toi pendant la cuisson : tout se range. |
| Photomaton, seul puis à 2 | Entre dans la cabine avec **E**, choisis le fond, le cadre et ta pose, puis « D'accord ». Garde la bande dans ton album et retrouve-la avec **F** devant la cabine, ou dans Réglages. À 2 : rien ne part sans l'accord des deux. « Quitter » pendant le 3-2-1 : tu ressors devant la cabine. |
| Scène de talents, à 2 | L'un entre dans la file, choisit un thème et monte. L'autre s'approche des bancs, envoie des bravos, puis met ses étoiles à la fin. Avec un seul vote, la moyenne reste cachée : c'est voulu. Essaie aussi « Danse », et « Options » pour couper le son. |
| Mon pseudo, à 2 | Dans le menu, touche « Mon pseudo », choisis une police et deux couleurs. Ton nom change tout de suite au-dessus de ta tête ; l'autre le voit après « Enregistrer ». Écris dans la discussion : la bulle reste au-dessus du nom. Regarde bien la 6e police, la gothique en pixels. |
| Attrape-surprise | Pour essayer tout de suite : dans `ReplicatedStorage > Commun > Config`, mets `TICKETS_BIENVENUE` à 2000, et remets 100 après. Devant la machine, les chances s'affichent en haut de l'écran. Tiens **E** appuyé (200 tickets) ou **F** (600 pièces), place la pince et appuie. La boule s'ouvre devant toi, avec sa couleur et son nom. Essaie aussi « Passer » et « Quitter » en plein essai : le lot est quand même à toi. À 2, chacun de son côté. |
| Mes récompenses, boutique | Mets puis range un lot. Dans la boutique, tout est marqué « Bientôt » tant que les numéros des articles sont à 0 : c'est normal. |
| Traînées, auras, Fly | Dans la boutique, « Essayer 10 s » marche sans rien payer. Traînée : marche, elle te suit et s'efface. Aura : elle tourne à tes pieds et disparaît quand tu t'assois. Fly : tu décolles tout seul ; garde le saut appuyé pour monter, avance en regardant vers le bas pour descendre, cogne-toi à un toit et à un mur ; à la fin, tu reviens d'où tu es parti. |
| Lot secret | Dans `Config`, mets `TICKETS_BIENVENUE` à 2000. À la ligne du lot `Secret`, mets `chance = 100`, et 0 à tous les autres. Gagne-le, puis « Mes récompenses », « Lancer » : lève la tête, 30 secondes. Relance : on te dit d'attendre. Remets ensuite 100 tickets et les vraies chances. |
| Absence | Dans `Config`, à la ligne `ABSENT`, remplace 300 par 10. Ne touche à rien, même pas la souris, pendant deux minutes, puis bouge : un message dit ce que tu as gagné. Remets 300. |
| Colline, étang, labyrinthe | Monte les terrasses en marchant, sans sauter. Assieds-toi en haut, puis sur le ponton. Passe l'arche du labyrinthe, cherche la cloche et sonne : ton temps s'affiche, puis ton record. Essaie aussi de sauter par-dessus une haie, avec le super saut, puis avec le Fly : on ne doit pas pouvoir. |
| Coussins | Marche dessus : tu t'assois et le coussin s'écrase. Saute : il reprend sa forme. |
| Spectacle | Dans `ReplicatedStorage > Commun > Ambiance`, à la ligne `TOUTES_LES`, remplace 600 par 60 pour en voir un par minute. Puis remets 600. |
| À tout moment | Pendant chaque activité, réapparais (**Échap**, **R**, puis confirme) ou quitte : tu retrouves ta caméra, tes commandes et tes pièces. |

« Sauvegarde indisponible » est normal dans Studio.

**À tester seulement dans le jeu publié**, avec deux vrais comptes : le vocal, la voix au mégaphone, « Avec mes amis », la sauvegarde et les achats en Robux. Tant que le jeu est privé, invite d'abord l'autre compte avec **File > Invite early testers**. Il doit être ton ami sur Roblox et avoir un âge proche du tien. Pour parler au micro, vos deux âges doivent être vérifiés.

**Ce qui n'a jamais été testé** : le jeu a été joué par des essais automatiques qui imitent Roblox, jamais dans Roblox Studio ni sur un vrai téléphone. Regarde surtout la pose des mains (carabine, cheval, micro, gourmandise), la force des lumières, le volume des sons et la fluidité.

## Changer un réglage

Tout est dans `ReplicatedStorage > Commun` (fenêtre **Explorer**), un fichier par attraction. Arrête d'abord la partie (**Maj+F5**) : ce que tu changes pendant une partie est effacé. Change le nombre, puis relance. Si le jeu est déjà en ligne, refais **File > Publish**.

| Je veux changer… | Fichier | Ligne |
|---|---|---|
| Les trois couleurs et les deux polices des menus et des boutons | `Style` | `papier`, `encre`, `vif`, `policeTitre`, `policeTexte` |
| Les pièces au départ et par minute, le cadeau de bienvenue, l'absence | `Config` | `PIECES_DEPART`, `PIECES_PAR_MINUTE`, `TICKETS_BIENVENUE`, `ABSENT` |
| La machine à pince : le prix, les chances (leur total doit faire 100, et 17,99 s'écrit `17.99`) et la part de chaque modèle | `Config` | `ESSAI`, `SORTES`, `MODELES` |
| La course rapide et le super saut : après combien de minutes, et leur force | `Config` | `MINUTES_AVANTAGES`, `VITESSE`, `SAUT` |
| Le Fly : vitesse, montée, plafond ; le lot secret : sa durée et l'attente entre deux (en secondes) | `Config` | `VOL`, `SECRET` |
| Les numéros des articles de la boutique : voir [Mettre les articles en vente](#mettre-les-articles-en-vente) | `Config` | `PASS`, `PRODUITS` |
| Les numéros et le volume des sons | `Sons` | `id`, `volume` |
| Le prix et les tickets du tir ; sa durée | `Config` ; `Tir` | `TIR` ; `DUREE` |
| La vitesse de la roue et ses 60 questions | `Roue` | `TOUR`, `QUESTIONS` |
| Le temps au micro, les thèmes et les signalements | `Megaphone` | `DUREE`, `THEMES`, `VOTES_MIN` |
| Les 50 questions et les durées du débat | `Debat` | `QUESTIONS`, `DUREES` |
| Les noms des 12 chevaux, la durée du tour et les anneaux (le dernier doit passer avant la fin du tour) | `Carrousel` | `CHEVAUX`, `TOUR`, `ANNEAUX` |
| Le prix des gourmandises et la difficulté du mini-jeu | `Buvettes` | `PRIX`, `ZONES` |
| Les questions du feu de camp, leur durée et la cuisson des guimauves (en secondes) | `Feu` | `QUESTIONS`, `DUREE`, `CUISSONS` |
| Le photomaton : le temps entre deux photos, la force de l'éclair, les bandes gardées | `Photo` | `ECART`, `CLARTE`, `ALBUM` |
| La scène de talents : le temps, les thèmes et leurs idées ; les tickets | `Talents` ; `Config` | `DUREE`, `THEMES` ; `TALENTS` |
| Les 12 polices, les 12 couleurs et le style de départ des pseudos | `Pseudo` | `POLICES`, `COULEURS`, `DEFAUT` |
| Le temps entre deux spectacles, et leur durée (en secondes) | `Ambiance` | `TOUTES_LES`, `DUREE` |

## Dossiers

| Dossier | Contenu |
|---|---|
| `jeu/FeteForaine.rbxl` | Le jeu, à ouvrir dans Roblox Studio |
| `blender/FeteForaine_modeles.fbx`, `blender/FeteForaine.blend` | Les modèles : à importer dans Studio, ou à modifier dans Blender |
| `jeu/src` | Les scripts : `commun` (réglages et règles), `serveur`, `client` ; un fichier par attraction |
| `jeu/carte` | La carte : un fichier par lieu |
| `jeu/sons` | La musique et les sons, et le programme qui les fabrique |
| `jeu/icones` | Les 72 dessins des boutons, et le programme qui en fait les planches : `node jeu/icones/planches.mjs` |
| `jeu/essais` | Les essais : ils jouent les vrais scripts sans Studio, grâce à `jeu/simulateur.luau` |
| `jeu/scenes` | Les scènes des aperçus |
| `blender/pieces` | Le code qui modélise chaque élément |
| `apercus` | Images et vidéos |
| `modeles` | Première série de modèles, non utilisée par le jeu |
| `IDEES.md` | Idées pour la suite, et ce qui reste du premier plan |

## Tout refabriquer

Facultatif : inutile pour jouer, ou pour changer un réglage dans Studio.

Il faut [Lune](https://github.com/lune-org/lune) 0.10, Python 3.13 avec `pip install bpy`, et pour les aperçus Node.js avec Playwright, et ffmpeg.

```sh
cd jeu
lune run construire.luau            # la carte et FeteForaine.rbxl
cd ../blender
python3 modeles.py                  # les modèles (.blend et .fbx)
cd ../jeu
lune run tester_installateur.luau   # pose les modèles dans une copie du jeu
lune run tester_jeu.luau            # tous les essais
```

Sous Windows, écris `python` à la place de `python3`.

Un aperçu (depuis `jeu`) : `lune run filmer.luau <scène>`, `node ecran.mjs <scène> surfaces`, `python3 ../blender/modeles.py film <scène>`, `node ecran.mjs <scène>`, `node ecran.mjs <scène> video`. Les scènes sont dans `jeu/scenes`. Les images de la carte : `python3 modeles.py apercus hd`, dans `blender`.

Polices : Bangers et Roboto Condensed pour les menus et les enseignes ; Fredoka pour les lettres des modèles ; pour les pseudos, Source Sans Pro, Montserrat, Fredoka One, Denk One, Comic Neue Angular, Blaka, Press Start 2P, Merriweather, Nunito, Sarpanch, Grenze Gotisch et Kalam. Toutes sous licence OFL (dans `blender`, `blender/polices` et `jeu/polices`).

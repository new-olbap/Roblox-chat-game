# Fête foraine (nom provisoire)

Un jeu Roblox français où l'on vient parler avec des inconnus au chat vocal de proximité, dans une fête foraine de nuit aux néons. 40 joueurs par serveur, sur téléphone, tablette, PC et manette.

![La fête vue d'en haut](apercus/ensemble.jpg)

## Voir la fête en vidéo

![Une visite de la fête](apercus/visite.webp)

[La même visite, avec la musique](apercus/visite.mp4)

Une vidéo par attraction : [Tir à la carabine](apercus/tir.mp4) · [Grande roue](apercus/roue.mp4) · [Mégaphone](apercus/megaphone.mp4) · [Buvettes](apercus/buvettes.mp4) · [Carrousel](apercus/carrousel.mp4) · [Débat](apercus/debat.mp4) · [Spectacle](apercus/spectacle.mp4) · [Coins détente](apercus/coins.mp4) · [Lots](apercus/lots.mp4)

Ces vidéos sont faites dans Blender avec les vrais scripts du jeu : ce ne sont pas des captures de Roblox.

## La nouvelle carte

Des lumières plus douces, de l'herbe et des chemins clairs, des arbres, des stands plus espacés et tournés vers un chemin.

[Avant et après, du même angle](apercus/avant_apres.jpg) · Avant et après, zone par zone : [1](apercus/avant_apres_1.jpg), [2](apercus/avant_apres_2.jpg), [3](apercus/avant_apres_3.jpg)

Ces images sont faites dans Blender : dans Roblox, la nuit peut être un peu plus claire ou plus sombre. Pour la changer dans Studio : **Lighting > ExposureCompensation** (0,25 au départ ; plus grand = plus clair).

Encore en préparation : le feu de camp, le photomaton et la scène de talents ([le plan](apercus/plan_propose.jpg), `blender/maquette`). Leurs deux sentiers sont déjà posés. Les vidéos ci-dessus montrent encore l'ancienne carte.

## Installer dans Roblox Studio

Les menus sont écrits ici en anglais. Si ton Studio est en français : **Alt+S**, cherche « Language » (ou « Langue »), choisis **English**, puis redémarre Studio.

1. En haut à gauche de cette page, vérifie que la branche est `claude/happy-meitner-2wq2ya`. Clique sur **Code > Download ZIP**, puis décompresse le fichier. Ouvre `jeu/FeteForaine.rbxl` : le jeu fonctionne déjà, avec des formes simples.
2. **File > Import**, choisis `blender/FeteForaine_modeles.fbx`, garde les réglages proposés (« Scale Unit » reste sur **Studs**) et importe. Il y a 323 morceaux : laisse-lui quelques minutes.
3. Ouvre la fenêtre **Window > Output** : c'est là que Studio écrit ses messages. Puis ouvre **Window > Script > Command Bar** (raccourci : **Ctrl+9**), colle cette ligne et appuie sur **Entrée**, ou sur **Run** si ta barre a ce bouton :

   ```lua
   require(game.ServerStorage.InstallerModeles)()
   ```

4. La fenêtre Output écrit « Terminé : 1985 pièces posées » : les modèles Blender ont pris leur place. Un message rouge dit ce qui manque. S'il reste un modèle importé vide, supprime-le. Enregistre avec **Ctrl+S**.
5. **File > Publish** : donne un nom, un genre et une description au jeu, puis clique sur **Save**. Le jeu est en ligne, mais toi seul peux y entrer.
6. Fais les réglages ci-dessous, puis refais **File > Publish**. N'appuie sur **Continue** que le jour où tu veux ouvrir le jeu à tout le monde.

### Réglages à faire une seule fois, à la main

Roblox ne permet pas de les écrire dans le fichier.

| Où | Quoi |
|---|---|
| Site Roblox : **Settings > Account Info** | Fais vérifier ton âge : c'est obligatoire pour ouvrir le jeu au public et pour parler au micro. Ton compte doit avoir au moins 2 jours |
| Studio : **File > Experience Settings > Communication** | Allume **Enable Voice Chat** |
| Studio : **File > Avatar Settings**, menu **⋯** | Choisis **R15 Only** : un corps en 15 morceaux, pour les poses du tir, du cheval et du micro |
| Creator Dashboard : ton jeu > **Configurations > Places** > ta place > **Access** | **Maximum Visitor Count** : 40, puis **Save Changes** |
| Creator Dashboard : ton jeu > **Publish settings > Content ratings** | Remplis tout le questionnaire (15 minutes à 1 heure). Type **Game** ; « social hangout » : oui ; espaces privés : non. Pour le reste, réponds selon ce qu'il y a dans le jeu |

**Âge des joueurs.** Roblox range un jeu où l'on vient surtout discuter dans les « social hangouts » : il est réservé aux **16 ans et plus**, âge vérifié. Un jeu où l'on vient surtout jouer aux attractions peut s'ouvrir aux 9-15 ans, donc dès 13 ans. Il faut d'abord payer 1 000 Robux (remboursables) ou avoir Roblox Plus ou Premium depuis 2 mois, puis réussir une [évaluation de Roblox](https://create.roblox.com/docs/production/publishing/kids-and-select) : le jeu ouvre aux 16 ans et plus, et doit attirer 100 joueurs très actifs en 60 jours. De plus, deux joueurs d'âges trop éloignés ne peuvent pas s'entendre au micro.

### Envoyer les sons

La musique et les sons sont dans `jeu/sons`. Roblox oblige à les envoyer avec ton compte :

1. Dans Studio : **Window > Asset Manager**, bouton d'import, choisis tous les fichiers `.ogg` de `jeu/sons`.
2. Attends que Roblox les accepte (souvent moins d'une heure, parfois plus).
3. Clic droit sur un son > **Copy Asset ID**. Puis, dans la fenêtre **Explorer** (sinon : **Window > Explorer**), ouvre `ReplicatedStorage`, `Commun`, et double-clique sur `Sons`. Colle le numéro sur la ligne du même nom, à la place du 0.
4. Refais **File > Publish** : sans ça, le jeu en ligne reste sans musique.

En attendant, le jeu utilise de petits sons fournis par Roblox, et il n'y a pas de musique. [Écouter les sons](apercus/sons.mp3)

### Mettre à jour

- Garde d'abord une copie de ta version.
- Refais les étapes 1 à 4 avec le nouveau `.rbxl` **et** le nouveau `.fbx`, toujours ensemble.
- Recopie dans la nouvelle version ce que tu avais rempli : numéros des passes (`Commun > Config`), numéros des sons (`Commun > Sons`), réglages.
- Jeu déjà en ligne : **File > Publish As**, choisis ton jeu, puis sa place, et clique sur **Overwrite**. Puis, dans le Creator Dashboard : ton jeu > **Configurations > Server management > Restart Servers**, coche **Restart only servers with outdated versions**. Les joueurs gardent leurs pièces et leurs tickets.

## Ce qu'il y a dans la fête

| Lieu | Ce qu'on y fait |
|---|---|
| **Grande roue** (gratuite) | Choisis « Avec mes amis » ou « Rencontrer quelqu'un ». Une question drôle s'affiche dans la cabine de 4 places, avec un bouton « Autre question ». Arrêt de 5 secondes tout en haut, avec un feu d'artifice si vous êtes au moins deux. |
| **Tir à la carabine** (20 pièces) | 4 places. 3, 2, 1, puis 45 secondes de cibles de plus en plus rapides. Série jusqu'à x3, duel si plusieurs places sont prises, tickets selon l'adresse. |
| **Mégaphone** | Entre dans la file, choisis un thème, puis monte sur scène : 30 secondes, et ta voix porte sur toute la fête. Le public envoie des bravos, des rires et des confettis. Chacun peut le couper pour lui, ou signaler un tour. |
| **Écran de débat** | Une question légère, deux dalles. 20 secondes pour choisir, 60 pour convaincre les autres à la voix, puis un dernier vote. Le camp qui a fait changer d'avis le plus de monde gagne. |
| **Carrousel** (gratuit) | Choisis ton cheval parmi 12. Tour de 60 secondes, avec un mini-jeu d'anneaux si tu veux. Quatre anneaux réussis ensemble : tout s'illumine et chaque joueur qui en a attrapé au moins un gagne 3 tickets. |
| **Buvettes** | Barbe à papa, pop-corn, crêpes, gaufres : 10 pièces, ou à préparer soi-même en 10 secondes. Deux gestes réussis sur trois donnent une grande version décorée. On peut manger, trinquer ou offrir sa part. |
| **Comptoir des lots** | On échange ses tickets contre des accessoires, des pièces ou des avantages. On choisit son lot : jamais de hasard. |
| **Coins détente** | 5 coins d'herbe et 18 coussins, assez loin les uns des autres pour que les conversations ne se mélangent pas. |
| **Spectacle de lumières** | Toutes les 10 minutes, 30 secondes de faisceaux et de feux d'artifice sur toute la fête. |

On gagne 10 pièces par minute, et 15 près d'un autre joueur. Les pièces, les tickets et les réglages sont gardés d'une visite à l'autre. Les joueurs se traversent : personne ne peut bloquer un passage ni pousser les autres.

Dans **Réglages**, chaque joueur peut réduire les animations, couper la musique, les sons ou le mégaphone. Quand quelqu'un parle à côté, la musique et les sons baissent tout seuls. Aucune lumière ne clignote plus de 3 fois par seconde.

## Tester

Dans Studio, lance une partie seul avec **F5** (**Maj+F5** pour l'arrêter). Pour les activités à plusieurs : en haut à gauche, dans la liste à côté du bouton **Play**, choisis **Server & Clients**, mets 2 joueurs, puis clique sur **Play**. À la fin, clique sur **End Session**. Pour voir le jeu comme sur un téléphone : **Test > Device Emulator** (« Device Simulator » dans les versions récentes).

| Quoi | Ce que tu dois voir |
|---|---|
| Arrivée | Tu apparais devant l'arche. À gauche : tes pièces, tes tickets, « Lots et boutique » et « Réglages ». |
| Carte et lumières | Fais le tour de la grande boucle : le chemin se voit partout, chaque stand s'ouvre vers lui, et rien n'éblouit. Regarde aussi un visage de près, au tir et dans un coin détente. Trop sombre ou trop clair : dis-le-moi. |
| Grande roue, à 2 | Vous choisissez « Rencontrer quelqu'un » : même cabine, même question. Arrêt de 5 secondes en haut, puis « Encore un tour ? ». Descends aussi en plein vol : tu es reposé sur le quai. |
| Tir, seul puis à 2 | Arrive en courant et appuie sur **E** : ton personnage s'arrête net, sans courir sur place. 20 pièces en moins, la caméra passe derrière ton épaule, 3-2-1. À deux, le même départ et les scores au-dessus du stand. « Quitter » avant le départ rend les 20 pièces. |
| Mégaphone, à 2 | L'un entre dans la file et monte. L'autre lui envoie des bravos, puis coupe le mégaphone pour lui dans « Options ». |
| Débat, à 2 | Un joueur sur chaque dalle. L'un change de camp pendant le « Dernier vote ! » : l'autre camp gagne, avec des confettis. |
| Carrousel, à 2 | Montez, touchez « Jouer aux anneaux » et attrapez-en quatre ensemble dans le même tour. |
| Buvettes, à 2 | Achète une crêpe : elle arrive dans ta main. Prépare pendant que l'autre reste collé au comptoir : tu vois quand même ta crêpe. Mange, trinque côte à côte. Puis offre ta part à l'autre quand il n'a plus rien en main : il accepte ou refuse. |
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
| Le style des menus et des boutons, de 1 à 5 ([les voir](apercus/styles.png)). Les enseignes et la plupart des panneaux de la carte gardent le leur | `Style` | `NUMERO` |
| Les pièces au départ et par minute, le prix des lots | `Config` | `PIECES_DEPART`, `PIECES_PAR_MINUTE`, `LOTS` |
| Les numéros des Game Pass et des packs de pièces. À créer une fois le jeu publié, dans le Creator Dashboard : ton jeu > **Monetization > Passes** et **Developer Products**, puis **⋯ > Copy Asset ID** | `Config` | `PASS`, `PRODUITS` |
| Les numéros et le volume des sons | `Sons` | `id`, `volume` |
| Le prix, la durée et les tickets du tir | `Tir` | `PRIX`, `DUREE`, `TICKETS_MAX` |
| La vitesse de la roue et ses 60 questions | `Roue` | `TOUR`, `QUESTIONS` |
| Le temps au micro, les thèmes et les signalements | `Megaphone` | `DUREE`, `THEMES`, `VOTES_MIN` |
| Les 50 questions et les durées du débat | `Debat` | `QUESTIONS`, `DUREES` |
| Les noms des 12 chevaux, la durée du tour et les anneaux (le dernier doit passer avant la fin du tour) | `Carrousel` | `CHEVAUX`, `TOUR`, `ANNEAUX` |
| Le prix des gourmandises et la difficulté du mini-jeu | `Buvettes` | `PRIX`, `ZONES` |
| Le temps entre deux spectacles, et leur durée (en secondes) | `Ambiance` | `TOUTES_LES`, `DUREE` |

## Dossiers

| Dossier | Contenu |
|---|---|
| `jeu/FeteForaine.rbxl` | Le jeu, à ouvrir dans Roblox Studio |
| `blender/FeteForaine_modeles.fbx`, `blender/FeteForaine.blend` | Les modèles : à importer dans Studio, ou à modifier dans Blender |
| `jeu/src` | Les scripts : `commun` (réglages et règles), `serveur`, `client` ; un fichier par attraction |
| `jeu/carte` | La carte : un fichier par lieu |
| `jeu/sons` | La musique et les sons, et le programme qui les fabrique |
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

Polices : Fredoka, Fredoka One et Nunito, licence OFL (dans `blender` et `blender/polices`).

# Fête foraine (nom provisoire)

Un jeu Roblox français où l'on vient parler avec des inconnus au chat vocal de proximité, dans une fête foraine de nuit aux néons. 40 joueurs par serveur, sur téléphone, tablette, PC et manette.

![La fête vue d'en haut](apercus/ensemble.jpg)

## Voir la fête en vidéo

![Une visite de la fête](apercus/visite.webp)

[La même visite, avec la musique](apercus/visite.mp4)

Une vidéo par attraction : [Tir à la carabine](apercus/tir.mp4) · [Grande roue](apercus/roue.mp4) · [Mégaphone](apercus/megaphone.mp4) · [Buvettes](apercus/buvettes.mp4) · [Carrousel](apercus/carrousel.mp4) · [Débat](apercus/debat.mp4) · [Spectacle](apercus/spectacle.mp4) · [Coins détente](apercus/coins.mp4) · [Lots](apercus/lots.mp4)

Ces vidéos sont faites dans Blender avec les vrais scripts du jeu : ce ne sont pas des captures de Roblox.

## Installer dans Roblox Studio

1. En haut de cette page, clique sur **Code > Download ZIP**, puis décompresse le fichier. Ouvre `jeu/FeteForaine.rbxl` : le jeu fonctionne déjà, avec des formes simples.
2. **File > Import**, choisis `blender/FeteForaine_modeles.fbx`, garde les réglages proposés (« Scale Unit » reste sur **Studs**) et importe. Il y a 344 morceaux : laisse-lui quelques minutes.
3. Dans la barre de commande (**Ctrl+9**, ou **Window > Script**), colle cette ligne, puis clique sur le **Run** de cette barre :

   ```lua
   require(game.ServerStorage.InstallerModeles)()
   ```

4. Les modèles Blender prennent leur place. Enregistre.
5. Fais les réglages ci-dessous, puis **File > Publish**. Le jeu reste privé tant que tu ne l'ouvres pas aux joueurs.

### Réglages à faire une seule fois, à la main

Roblox ne permet pas de les écrire dans le fichier.

| Où | Quoi |
|---|---|
| Ton compte Roblox | Âge vérifié (obligatoire pour publier un jeu avec le vocal) |
| Studio : **File > Experience Settings > Communication** | Allume **Enable Voice Chat** |
| Studio : fenêtre **Avatar Settings**, menu **⋯** | Choisis **R15 Only** (les poses du tir, du cheval et du micro en ont besoin) |
| Creator Dashboard : ton jeu > **Content ratings** | Type **Game** ; « social hangout » : oui ; espaces privés : non |

**Âge des joueurs.** Roblox range un jeu où l'on vient surtout discuter dans les « social hangouts » : il est réservé aux **16 ans et plus**, âge vérifié. On ne peut donc pas l'ouvrir dès 13 ans. De plus, deux joueurs d'âges trop éloignés ne s'entendent pas.

### Envoyer les sons

La musique et les sons sont dans `jeu/sons`. Roblox oblige à les envoyer avec ton compte :

1. Dans Studio : **Window > Asset Manager**, bouton d'import, choisis tous les fichiers `.ogg` de `jeu/sons`.
2. Attends que Roblox les accepte (souvent moins d'une heure, parfois plus).
3. Clic droit sur un son > **Copy Asset ID**, puis colle le numéro dans `ReplicatedStorage > Commun > Sons`, sur la ligne du même nom, à la place du 0.

En attendant, le jeu utilise de petits sons fournis par Roblox, et il n'y a pas de musique. [Écouter les sons](apercus/sons.mp3)

### Mettre à jour

- Garde d'abord une copie de ta version.
- Refais les étapes 1 à 4 avec le nouveau `.rbxl` **et** le nouveau `.fbx`, toujours ensemble.
- Recopie dans la nouvelle version ce que tu avais rempli : numéros des passes (`Commun > Config`), numéros des sons (`Commun > Sons`), réglages.
- Jeu déjà en ligne : **File > Publish As**, choisis ton jeu, puis sa place, et clique sur **Overwrite**. Puis, dans le Creator Dashboard, redémarre tous les serveurs. Les joueurs gardent leurs pièces et leurs tickets.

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
| **Coins détente** | 6 coins d'herbe et 23 coussins, assez loin les uns des autres pour que les conversations ne se mélangent pas. |
| **Spectacle de lumières** | Toutes les 10 minutes, 30 secondes de faisceaux et de feux d'artifice sur toute la fête. |

On gagne 10 pièces par minute, et 15 près d'un autre joueur. Les pièces, les tickets et les réglages sont gardés d'une visite à l'autre.

Dans **Réglages**, chaque joueur peut réduire les animations, couper la musique, les sons ou le mégaphone. Quand quelqu'un parle à côté, la musique et les sons baissent tout seuls. Aucune lumière ne clignote plus de 3 fois par seconde.

## Tester

Dans Studio, lance une partie seul avec **F5**. Pour les activités à plusieurs : onglet **Test**, choisis **Server & Clients** avec 2 joueurs, puis **Start**. Pour voir le jeu comme sur un téléphone : **Test > Device Simulator**.

| Quoi | Ce que tu dois voir |
|---|---|
| Arrivée | Tu apparais devant l'arche. À gauche : tes pièces, tes tickets, « Lots et boutique » et « Réglages ». |
| Grande roue, à 2 | Vous choisissez « Rencontrer quelqu'un » : même cabine, même question. Arrêt de 5 secondes en haut, puis « Encore un tour ? ». Descends aussi en plein vol : tu es reposé sur le quai. |
| Tir, seul puis à 2 | 20 pièces en moins, la caméra passe derrière ton épaule, 3-2-1. À deux, le même départ et les scores au-dessus du stand. « Quitter » avant le départ rend les 20 pièces. |
| Mégaphone, à 2 | L'un entre dans la file et monte. L'autre lui envoie des bravos, puis coupe le mégaphone pour lui dans « Options ». |
| Débat, à 2 | Un joueur sur chaque dalle. L'un change de camp pendant le « Dernier vote ! » : l'autre camp gagne, avec des confettis. |
| Carrousel, à 2 | Montez, touchez « Jouer aux anneaux » et attrapez-en quatre ensemble dans le même tour. |
| Buvettes, à 2 | Achète, prépare, mange, trinque côte à côte, puis offre ta part : l'autre accepte ou refuse. |
| Coussins | Marche dessus : tu t'assois et le coussin s'écrase. Saute : il reprend sa forme. |
| Spectacle | Dans `ReplicatedStorage > Commun > Ambiance`, écris `TOUTES_LES = 60` pour en voir un par minute, puis remets 600. |
| À tout moment | Pendant chaque activité, réapparais (**Échap**, puis **R**) ou quitte : tu retrouves ta caméra, tes commandes et tes pièces. |

« Sauvegarde indisponible » est normal dans Studio.

**À tester seulement dans le jeu publié**, avec deux vrais comptes : le vocal, la voix au mégaphone, « Avec mes amis », la sauvegarde et les achats en Robux.

**Ce qui n'a jamais été testé** : le jeu a été joué par des essais automatiques qui imitent Roblox, jamais dans Roblox Studio ni sur un vrai téléphone. Regarde surtout la pose des mains (carabine, cheval, micro, gourmandise), la force des lumières, le volume des sons et la fluidité.

## Changer un réglage

Tout est dans `ReplicatedStorage > Commun`, un fichier par attraction. Change le nombre, puis relance le jeu.

| Je veux changer… | Fichier | Ligne |
|---|---|---|
| Le style des écritures, de 1 à 5 ([les voir](apercus/styles.png)) | `Style` | `NUMERO` |
| Les pièces au départ et par minute, le prix des lots | `Config` | `PIECES_DEPART`, `PIECES_PAR_MINUTE`, `LOTS` |
| Les numéros des Game Pass et des packs de pièces | `Config` | `PASS`, `PRODUITS` |
| Les numéros et le volume des sons | `Sons` | `id`, `volume` |
| Le prix, la durée et les tickets du tir | `Tir` | `PRIX`, `DUREE`, `TICKETS_MAX` |
| La vitesse de la roue et ses 60 questions | `Roue` | `TOUR`, `QUESTIONS` |
| Le temps au micro, les thèmes et les signalements | `Megaphone` | `DUREE`, `THEMES`, `VOTES_MIN` |
| Les 50 questions et les durées du débat | `Debat` | `QUESTIONS`, `DUREES` |
| Les chevaux, la durée du tour et les anneaux | `Carrousel` | `CHEVAUX`, `TOUR`, `ANNEAUX` |
| Le prix des gourmandises et la difficulté du mini-jeu | `Buvettes` | `PRIX`, `ZONES` |
| L'heure et la durée du spectacle | `Ambiance` | `TOUTES_LES`, `DUREE` |

## Dossiers

| Dossier | Contenu |
|---|---|
| `jeu/FeteForaine.rbxl` | Le jeu, à ouvrir dans Roblox Studio |
| `blender/FeteForaine_modeles.fbx`, `.blend` | Les modèles : à importer dans Studio, ou à modifier dans Blender |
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

Il faut [Lune](https://github.com/lune-org/lune) 0.10, Python 3.13 avec `pip install bpy`, et pour les aperçus Node.js avec Playwright, et ffmpeg.

```sh
cd jeu && lune run construire.luau             # la carte et FeteForaine.rbxl
cd ../blender && python3 modeles.py            # les modèles (.blend et .fbx)
cd ../jeu && lune run tester_installateur.luau # pose les modèles dans une copie du jeu
lune run tester_jeu.luau                       # tous les essais
```

Un aperçu (depuis `jeu`) : `lune run filmer.luau <scène>`, `node ecran.mjs <scène> surfaces`, `python3 ../blender/modeles.py film <scène>`, `node ecran.mjs <scène> video`. Les scènes sont dans `jeu/scenes`. Les images de la carte : `python3 modeles.py apercus hd`, dans `blender`.

Polices : Fredoka, Fredoka One et Nunito, licence OFL (dans `blender` et `blender/polices`).

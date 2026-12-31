# Samedi : la marche à suivre

Fais les étapes dans l'ordre. Tu peux t'arrêter après chacune : rien ne se perd, et personne ne voit le jeu tant que tu ne l'ouvres pas.

Si ton Studio est en français : **Alt+S**, cherche « Langue », choisis **English**, puis redémarre Studio. Les boutons auront les mêmes noms qu'ici.

## 1. Ouvrir le jeu

- [ ] Sur [la page du projet](https://github.com/new-olbap/Roblox-chat-game/tree/claude/happy-meitner-2wq2ya) : **Code > Download ZIP**. Décompresse le fichier.
- [ ] Ouvre `jeu/FeteForaine.rbxl`. Appuie sur **F5** : tu marches dans la fête, avec des formes simples. **Maj+F5** pour arrêter.
- [ ] Mets les vrais modèles : [étapes 2, 3 et 4 du mode d'emploi](README.md#installer-dans-roblox-studio). À la fin, la fenêtre Output écrit « Terminé ».
- [ ] Appuie encore sur **F5** : cette fois, c'est la vraie fête.

Un message rouge ? Copie-le-moi tel quel.

## 2. Regarder ce que je n'ai pas pu voir

Je n'ai jamais pu lancer Roblox. Regarde surtout :

- [ ] La lumière : trop sombre, trop claire, ou juste bien ?
- [ ] Les mains : au tir, sur un cheval du carrousel, avec une crêpe.
- [ ] Les boutons sur un petit écran : **Test > Device Emulator**. Le vrai téléphone, c'est à l'étape 3.
- [ ] Au quai de la grande roue et devant une buvette, il y a deux boutons de Roblox (**E** et **F**) : sont-ils bien l'un au-dessus de l'autre, sans se cacher ?
- [ ] Est-ce que ça reste fluide quand tu fais le tour de la fête ?

Envoie-moi une photo d'écran de tout ce qui te semble bizarre. [La liste complète est ici](README.md#tester).

## 3. Mettre le jeu sur ton compte, sans l'ouvrir

- [ ] Choisis le nom : cherche-le d'abord dans Roblox. S'il existe déjà, prends-en un autre.
- [ ] Choisis la description avec soin : Roblox s'en sert pour décider de l'âge. Si elle parle de discuter ou de rencontrer des gens, le jeu sera réservé aux 16 ans et plus.
- [ ] **File > Publish** : écris ce nom et cette description, puis **Save**. N'appuie pas sur **Continue** : le jeu reste pour toi seul.
- [ ] Fais [les réglages à la main](README.md#réglages-à-faire-une-seule-fois-à-la-main), puis refais **File > Publish**. Si les boutons n'ont plus que leurs mots, sans dessin, il manque le réglage **Allow Mesh / Image APIs**.
- [ ] Envoie [les sons](README.md#envoyer-les-sons), puis refais **File > Publish**.
- [ ] Essaie sur un vrai téléphone. Sur le [Creator Dashboard](https://create.roblox.com/dashboard/creations), passe la souris sur l'image du jeu, puis **⋯ > Copy URL**. Ouvre ce lien sur ton téléphone, avec le même compte Roblox. Compte les secondes entre « Jouer » et ton premier pas. Puis fais le tour de la fête : est-ce que ça saccade ?

Ne choisis pas encore le genre (**Publish settings > Game Details**) : après, on ne peut le changer qu'une fois tous les 30 jours.

## 4. Les articles de la boutique

**Pourquoi c'est à toi de les créer ?** Les joueurs achètent dans le jeu, en touchant un bouton. Mais les Robux arrivent sur ton compte. Roblox veut donc que le propriétaire du jeu remplisse une petite fiche par article : un nom, une image, un prix. Roblox donne alors un numéro. Tu colles ce numéro dans le jeu, et c'est fini : tout le reste se passe en jeu, sans toi.

Sur le [Creator Dashboard](https://create.roblox.com/dashboard/creations), ouvre ton jeu, puis **Monetization**.

| Article | Où le créer | Prix | Où coller le numéro (`Commun > Config`) |
|---|---|---|---|
| Fly | Passes | 299 | `PASS`, ligne `Fly` |
| VIP | Passes | 499 | `PASS`, ligne `VIP` |
| Titre | Developer Products | 49 | `PRODUITS`, ligne `Titre` |
| Traînée de pas | Developer Products | 99 | `PRODUITS`, ligne `Trainee` |
| Aura | Developer Products | 129 | `PRODUITS`, ligne `Aura` |

- [ ] Crée ces cinq articles, et seulement ceux-là : les autres ne sont pas encore construits.
- [ ] Suis [les étapes 3, 4 et 5 du mode d'emploi](README.md#mettre-les-articles-en-vente) : le prix, cacher trois articles de la boutique de Roblox, coller les numéros.
- [ ] Refais **File > Publish**, entre dans le jeu, ouvre la boutique : les prix ont remplacé « Bientôt ».

Le prix que le joueur paie est celui du site, pas celui du jeu : écris bien le même.

## 5. Avant d'ouvrir à tout le monde

- [ ] Invite des amis avec **File > Invite early testers** : dix au plus, d'un âge proche du tien.
- [ ] D'abord une personne seule, pendant 10 minutes. Ne lui explique rien : note où elle va, et où elle s'arrête.
- [ ] Puis tout le monde en même temps : est-ce qu'on se parle ? Quel stand est plein, quel stand est vide ?
- [ ] Raconte-moi ce que tu as vu. On corrige, puis on ouvre.

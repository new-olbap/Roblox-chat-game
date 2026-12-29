# Roblox-chat-game

Jeu Roblox français de chat vocal de proximité, dans une fête foraine de nuit aux néons.

![La place centrale](apercus/place.jpg)

## Installer dans Roblox Studio

1. En haut de cette page, clique sur **Code > Download ZIP**, puis décompresse le fichier. Ouvre `jeu/FeteForaine.rbxl` : le jeu fonctionne déjà, avec des formes simples.
2. **File > Import**, choisis `blender/FeteForaine_modeles.fbx`, garde les réglages proposés et importe.
3. Dans la barre de commande (**Ctrl+9**, ou **Window > Script**), colle cette ligne, puis clique sur le **Run** de cette barre :

   ```lua
   require(game.ServerStorage.InstallerModeles)()
   ```

4. Les modèles Blender prennent leur place. Enregistre.
5. Pour mettre le jeu en ligne : **File > Publish**. Il reste privé tant que tu ne l'ouvres pas aux joueurs. **Attends avant de l'ouvrir** : la sauvegarde, le stand de tir et le comptoir des lots ont encore des défauts à corriger.

### Mettre à jour

- Garde d'abord une copie de ta version.
- Refais les étapes 1 à 4 avec le nouveau `.rbxl` **et** le nouveau `.fbx`, toujours ensemble.
- Si tu avais rempli `Config` (identifiants des passes, réglages), recopie tes valeurs une par une dans le nouveau `Config`.
- Jeu déjà en ligne : **File > Publish As**, choisis ton jeu, puis sa place, et clique sur **Overwrite**. Les joueurs gardent leurs pièces et leurs tickets.

## Animations

![La grande roue](apercus/roue.gif)

Aperçu Blender ([vidéo plus nette](apercus/roue.mp4)) : la roue, les cabines et les ampoules suivent le vrai script du jeu, mais ce n'est pas une capture de Roblox.

- Le décor bouge sur l'appareil de chaque joueur, à la même heure pour tous. Le serveur gère les places, les gains, les cibles du tir et l'écran de débat.
- Le bouton « Animations » du jeu passe de « toutes » à « réduites ». Au départ, il suit le réglage de Roblox.
- Loin d'une attraction, seule la rotation continue. La distance se règle dans `Config` (`DISTANCE_ANIMATIONS`).

## Dossiers

| Dossier | Contenu |
|---|---|
| `jeu/src` | Scripts : `Config` (tous les réglages), `Serveur`, `Client` (menu), `Animations` (décor), `InstallerModeles` |
| `jeu/construire.luau` | Fabrique la carte et `FeteForaine.rbxl` |
| `jeu/tester_jeu.luau` | Fait jouer les vrais scripts sans Studio (`simulateur.luau`) et vérifie les règles |
| `jeu/filmer.luau` | Enregistre le mouvement pour l'aperçu animé |
| `blender/FeteForaine.blend` | Tous les modèles, modifiables dans Blender |
| `blender/modeles.py` | Code qui modélise chaque élément |
| `apercus` | Rendus Blender |
| `modeles` | Deuxième série de modèles, non utilisée par le jeu |
| `IDEES-UI.md` | Idées pour les interfaces |

## Tout refabriquer

Il faut [Lune](https://github.com/lune-org/lune) et Python 3.13 avec `pip install bpy`.

```sh
cd jeu && lune run construire.luau
cd ../blender && python3 modeles.py            # ajouter « apercus hd » pour les images
cd ../jeu && lune run tester_installateur.luau
lune run tester_jeu.luau
```

Aperçu animé (après les commandes ci-dessus, dans `jeu`) :

```sh
lune run filmer.luau
cd ../blender                                  # environ 8 secondes par image
python3 modeles.py film roue; python3 modeles.py film vague $(seq 0 59); python3 modeles.py film cabine $(seq 0 109)
cat ../jeu/sortie/film_{roue,vague,cabine}/*.jpg | ffmpeg -framerate 20 -f image2pipe -c:v mjpeg -i - -c:v libx264 -crf 24 -pix_fmt yuv420p ../apercus/roue.mp4
ffmpeg -i ../apercus/roue.mp4 -vf "fps=10,scale=400:-1,split[a][b];[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=bayer" ../apercus/roue.gif
```

Police des enseignes : Fredoka, licence OFL (`blender/Fredoka-OFL.txt`).

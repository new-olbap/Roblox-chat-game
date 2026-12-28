# Roblox-chat-game

Jeu Roblox français de chat vocal de proximité, dans une fête foraine de nuit aux néons.

![La place centrale](apercus/place.jpg)

## Installer dans Roblox Studio

1. Ouvre `jeu/FeteForaine.rbxl`. Le jeu fonctionne déjà, avec des formes simples.
2. **File > Import 3D**, choisis `blender/FeteForaine_modeles.fbx`, garde les réglages proposés et importe.
3. Dans la barre de commande (**View > Command Bar**), colle :

   ```lua
   require(game.ServerStorage.InstallerModeles)()
   ```

4. Les modèles Blender prennent leur place. Supprime le modèle importé s'il reste, puis enregistre.

## Dossiers

| Dossier | Contenu |
|---|---|
| `jeu/src` | Scripts : `Config` (tous les réglages), `Serveur`, `Client`, `InstallerModeles` |
| `jeu/construire.luau` | Fabrique la carte et `FeteForaine.rbxl` |
| `blender/FeteForaine.blend` | Tous les modèles, modifiables dans Blender |
| `blender/modeles.py` | Code qui modélise chaque élément |
| `apercus` | Rendus Blender |
| `modeles` | Deuxième série de modèles, non utilisée par le jeu |
| `IDEES-UI.md` | Idées pour les interfaces |

## Tout refabriquer

Il faut [Lune](https://github.com/lune-org/lune) et Python avec `pip install bpy`.

```sh
cd jeu && lune run construire.luau
cd ../blender && python3 modeles.py            # ajouter « apercus hd » pour les images
cd ../jeu && lune run tester_installateur.luau
```

Police des enseignes : Fredoka, licence OFL (`blender/Fredoka-OFL.txt`).

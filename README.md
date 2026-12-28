# Fête foraine (nom provisoire)

Jeu Roblox français : on parle avec des inconnus au vocal de proximité, dans une fête foraine de nuit aux néons.

![La fête vue par un joueur](modeles/ensemble_joueur.png)

## Avancement

1. **Modèles 3D : à valider**
2. Test dans Studio
3. Interfaces
4. Sons
5. Game Pass
6. Sortie

Plus tard : autos tamponneuses, maison hantée, montagnes russes.

## Les pièces

Chaque dossier de `modeles/` contient le `.blend`, le `.fbx` et une image. Le bonhomme gris des images mesure
5 studs, comme un joueur ; il n'est pas dans les fichiers. Limite : moins de 20 000 triangles par pièce.

| Pièce | Triangles | Maillages | Taille (studs) | Parties mobiles |
|---|---|---|---|---|
| [Sol de la place](modeles/sol_place/sol_place.png) | 3 984 | 3 | 81 x 81 x 1 | – |
| [Banc (6 en cercle)](modeles/banc/banc.png) | 1 836 | 2 | 10 x 4 x 5 | – |
| [Table et 4 tabourets](modeles/table/table.png) | 2 756 | 3 | 8 x 8 x 5 | – |
| [Porte-voix](modeles/porte_voix/porte_voix.png) | 3 604 | 4 | 10 x 10 x 12 | – |
| [Guirlande (1 mât + fil)](modeles/guirlande/guirlande.png) | 2 766 | 5 | 27 x 3 x 17 | – |
| [Grande roue](modeles/grande_roue/grande_roue.png) | 19 768 | 29 | 53 x 23 x 59 | roue, 10 cabines |
| [Carrousel](modeles/carrousel/carrousel.png) | 18 992 | 11 | 29 x 29 x 22 | plateau, 6 montures à 2 places |
| [Stand de tir](modeles/stand_tir/stand_tir.png) | 15 568 | 37 | 31 x 17 x 21 | 24 cibles, 4 blasters |
| [Comptoir des lots](modeles/comptoir_lots/comptoir_lots.png) | 14 312 | 4 | 23 x 13 x 19 | – |
| [Écran de débat](modeles/ecran_debat/ecran_debat.png) | 5 528 | 10 | 41 x 26 x 28 | surface d'écran, dalles A et B |
| [Buvette barbe à papa](modeles/buvette_barbe_a_papa/buvette_barbe_a_papa.png) | 13 244 | 3 | 13 x 13 x 24 | – |
| [Buvette pop-corn](modeles/buvette_popcorn/buvette_popcorn.png) | 10 840 | 2 | 13 x 13 x 20 | – |
| [Buvette crêpes](modeles/buvette_crepes/buvette_crepes.png) | 8 628 | 3 | 13 x 12 x 21 | – |
| [Buvette gaufres](modeles/buvette_gaufres/buvette_gaufres.png) | 9 500 | 3 | 13 x 12 x 22 | – |

`modeles/fete_foraine.blend` contient toute la carte assemblée.

## Importer dans Roblox Studio

1. Ouvrir **Importer** (menu Fichier), puis choisir le `.fbx`.
2. Vérifier la taille affichée avec le tableau : 1 unité = 1 stud.
3. Les maillages dont le nom finit par `_Neon_Rose`, `_Neon_Jaune`, `_Neon_Cyan` ou `_Neon_Violet` prendront
   la matière Néon. Ce sera automatisé à l'étape 2.

Les parties mobiles ont leur point de rotation déjà placé dans Blender (axe de la roue, haut des cabines, pied des cibles).

## Modifier les modèles

Tout est généré par `modeles/generer.py` (Python 3.13). Les `.blend` sont réécrits à chaque lancement :
une retouche faite à la main dans Blender doit être enregistrée sous un autre nom.

```
pip install bpy
python modeles/generer.py            # tout
python modeles/generer.py banc       # une seule pièce
python modeles/generer.py --rapide   # images brouillon
```

Le script s'arrête si une pièce dépasse 20 000 triangles, si un volume est à l'envers
ou si le `.fbx` relu ne correspond pas au modèle.

Police des enseignes : Lilita One, licence libre OFL (`modeles/police/OFL.txt`).

"""Fabrique les modèles Blender de la fête, et les images qui les montrent.

    python modeles.py                            FeteForaine.blend, FeteForaine_modeles.fbx et ../jeu/sortie/boites.json
    python modeles.py apercus [hd] [vue…]        aussi des images dans ../apercus (sans nom de vue : toutes)
    python modeles.py film <nom> [rapide] [image…]   images d'un film dans ../jeu/sortie/film_<nom> (voir film.py)

À lancer après « lune run construire.luau », qui écrit poses.json : quel modèle va où.
Les modèles sont dans pieces/, un fichier par lieu. Pour en ajouter un, lis le début de outils.py.
"""

import importlib
import json
import sys
from collections import Counter

from outils import *

for fichier in sorted(os.listdir(f"{ICI}/pieces")):
    if fichier.endswith(".py"):
        importlib.import_module("pieces." + fichier[:-3])

commande, *choix = sys.argv[1:] or [""]
permis = {"": [], "apercus": ["hd", *VUES], "film": ["rapide"]}
assert commande in permis, f"commande inconnue : {commande}"
if commande == "film":
    assert choix, "il manque le nom du film"
    film, *choix = choix
    images = [int(a) for a in choix if a.isdigit()]
    choix = [a for a in choix if not a.isdigit()]
inconnus = [a for a in choix if a not in permis[commande]]
assert not inconnus, f"inconnu : {', '.join(inconnus)}. Possible : {', '.join(permis[commande])}"

poses = json.load(open(f"{ICI}/poses.json", encoding="utf8"))
essai_tourner()
gabarits = fabriquer(poses)
if commande != "film":
    exporter()
    os.makedirs(SORTIE, exist_ok=True)  # git ignore ce dossier : il manque dans une copie neuve
    json.dump(boites(), open(f"{SORTIE}/boites.json", "w", encoding="utf8"))
    triangles = {nom: sum(len(me.polygons) for _, me in pieces) for nom, pieces in gabarits.items()}
    sur_la_carte = Counter(p[0] for p in poses["poses"] if p[1])
    total = {nom: triangles[nom] * sur_la_carte[nom] for nom in triangles}
    print(sum(map(len, gabarits.values())), "maillages,", sum(triangles.values()), "triangles,", sum(total.values()), "dans la carte. Les plus lourds :")
    for nom in sorted(total, key=total.get, reverse=True)[:12]:
        print(f"  {total[nom]:6} {nom} ({sur_la_carte[nom]} x {triangles[nom]})")

if commande == "apercus":
    from scene import CAMERA, S, monter, photo

    monter(poses, gabarits)
    S.render.resolution_x, S.render.resolution_y = (1600, 900) if "hd" in choix else (800, 450)
    S.render.image_settings.file_format = "JPEG"
    S.render.image_settings.quality = 90
    for nom in [v for v in choix if v in VUES] or VUES:
        oeil, cible, CAMERA.data.lens = VUES[nom]
        CAMERA.location = CC @ V(oeil)
        CAMERA.rotation_euler = (CC @ V(cible) - CC @ V(oeil)).to_track_quat("-Z", "Y").to_euler()
        photo(f"{ICI}/../apercus/{nom}.jpg")
if commande == "film":
    from film import filmer

    filmer(film, images, "rapide" in choix, poses, gabarits)

"""Rend un film image par image, d'après ce que jeu/filmer.luau a vu en jouant les vrais scripts.

    python modeles.py film <nom> [rapide] [image…]

Lit    ../jeu/sortie/film_<nom>.json, et ../jeu/sortie/surfaces_<nom>/<id>.png pour les écrans du décor.
Écrit  ../jeu/sortie/film_<nom>/001.png… La première image est la 1. Sans numéro : toutes.
Le décor est calculé en petit puis agrandi : à 75 %, ou à 40 % avec « rapide », flou mais bon pour vérifier. L'interface
posée dessus par ecran.mjs reste nette.

Le JSON est dans le repère Roblox. Un cadre = les 12 nombres de CFrame:GetComponents().
« par image » = une liste d'une valeur par image, ou { "n°": valeur } si l'objet n'est pas toujours là.
  largeur, hauteur, images, ips
  cameras   par image : c = cadre, f = champ vertical en degrés
  pieces    pièces posées par la carte : nom, repos = centre au départ ; par image : cadres = déplacement
            (cadre * repos^-1), couleurs, tailles (1 = taille de départ), trans
  neuves    formes simples visibles, sans attribut Modele : créées par les scripts, ou restées de la carte (dalles du
            débat, lignes de tir, arrivée) : forme, neon, couleur ; images = par image : c, s = taille, t = transparence,
            k = couleur
  copies    modèles Blender : modele, couleur ; images = par image : c = point posé (comme O.pose), e = échelle,
            v = ses pièces visibles, k = la couleur de « Var »
  joueurs   couleur du haut ; images = par image : le cadre de chaque membre R15
  gerbes    particules : quand = secondes après la première image, position, couleur, nombre, vitesse, duree, taille,
            trainee, chute
  surfaces  écrans : cadre et taille de la pièce, face, id ; ids = par image, si l'écran change pendant le film (0 : éteint)
  vues      les scènes 3D posées dans l'interface (ViewportFrame) : images, cameras (rapport = largeur / hauteur), joueurs et
            neuves comme ci-dessus, une « image » par scène. Rendues sans fond dans ../jeu/sortie/vues_<nom>/001.png…
"""

import json

from outils import *
from scene import CAMERA, INV, S, ajouter, cadre, decor, gabarits, monter, photo, poser

ALLURES = (  # peau, cheveux, pantalon : un joueur sur quatre
    ("F2C9A0", "5B3A29", "3D4F8F"),
    ("8D5A3B", "17122E", "4A7A78"),
    ("FFE0C2", "E9B44C", "7A4A6E"),
    ("C68A5E", "8A3B2A", "4B4F63"),
)
# Droite et haut d'une image, vue de face. Dessus et dessous : devforum.roblox.com/t/2949276
FACES = {
    "Front": ((-1, 0, 0), (0, 1, 0)),
    "Back": ((1, 0, 0), (0, 1, 0)),
    "Left": ((0, 0, 1), (0, 1, 0)),
    "Right": ((0, 0, -1), (0, 1, 0)),
    "Top": ((0, 0, -1), (-1, 0, 0)),
    "Bottom": ((0, 0, -1), (1, 0, 0)),
}


def en(suite, n):
    """Valeur « par image » à l'image n, ou None."""
    if isinstance(suite, dict):
        return suite.get(str(n))
    return suite[n - 1] if suite and n <= len(suite) else None


def matiere_propre(o):
    """Donne à un objet sa matière à lui : la recolorer ne change pas les autres."""
    fente = o.material_slots[0]
    x = fente.material.copy()
    fente.link = "OBJECT"
    fente.material = x
    return x


def teindre(x, couleur, neon, transparence):
    p = x.node_tree.nodes["Principled BSDF"].inputs
    p["Base Color"].default_value = p["Emission Color"].default_value = lineaire(couleur)
    p["Emission Strength"].default_value = ECLAT if neon else 0
    p["Alpha"].default_value = 1 - transparence


# Chaque fonction ci-dessous prépare un objet et rend « bouger(n) », qui le met comme il est à l'image n.
def piece(p, decor_par_nom):
    def centre(o):
        return INV @ (o.matrix_world @ (sum((V(c) for c in o.bound_box), V()) / 8))

    repos = V(p["repos"])
    o = min(decor_par_nom.get(p["nom"], []), key=lambda o: (centre(o) - repos).length, default=None)
    assert o and (centre(o) - repos).length < 0.05, f"{p['nom']} n'est pas posé en {p['repos']} : relance construire.luau, puis filmer.luau"
    pose = INV @ o.matrix_world @ CC
    milieu = pose.inverted() @ centre(o)
    matiere = o.data.materials[0].name  # « FF2F92 » ou « FF2F92_neon »
    x = matiere_propre(o) if p.get("couleurs") or p.get("trans") else None

    def bouger(n):
        taille = en(p.get("tailles"), n) or (1, 1, 1)
        o.matrix_world = CC @ cadre(en(p["cadres"], n)) @ pose @ T(*milieu) @ E(*taille) @ T(*-milieu) @ INV
        if x:
            t = en(p.get("trans"), n) or 0
            couleur = (en(p.get("couleurs"), n) or matiere[:6]).upper()
            o.hide_render = t >= 1
            # shortcut: une pièce recolorée brille, comme les cibles allumées ; à préciser dans le JSON si une autre doit rester mate
            teindre(x, couleur, "_neon" in matiere or couleur != matiere[:6], t)

    return bouger


def formes_simples():
    """{ forme: maillage } de taille 1, comme les Part de Roblox."""
    formes = defaultdict(Modele)
    formes["Block"].boite("Blanc", 1, 1, 1, r=0)
    formes["Ball"].boule("Blanc", 0.5, u=24, v=14)
    formes["Cylinder"].cyl("Blanc", 0.5, 1, RZ(pi / 2), 28, c=0)
    return {nom: next(mailler(nom, m))[1] for nom, m in formes.items()}


def neuve(g, formes):
    o = ajouter(formes[g["forme"]])
    x = matiere_propre(o)

    def bouger(n):
        v = en(g["images"], n)
        t = (v.get("t") or 0) if v else 1
        o.hide_render = t >= 1
        if t < 1:
            a, b, c = v["s"]
            if g["forme"] == "Ball":  # comme Roblox : une boule reste ronde, un cylindre aussi
                a = b = c = min(a, b, c)
            elif g["forme"] == "Cylinder":
                b = c = min(b, c)
            o.matrix_world = CC @ cadre(v["c"]) @ E(a, b, c) @ INV
            teindre(x, v.get("k") or g["couleur"], g["neon"], t)

    return bouger


def copie(g):
    assert g["modele"] in gabarits, f"copie d'un modèle inconnu : {g['modele']}"
    objets = [(o, o.data.name.split(".")[0].partition("__")[2]) for o in poser(g["modele"], I, (g.get("couleur") or "FFFFFF").upper())]
    change = len({v.get("k") for v in g["images"].values()}) > 1
    transparentes = {k for v in g["images"].values() for k, t in v["t"].items() if t}
    matieres = {o: matiere_propre(o) for o, cle in objets if cle in transparentes or change and cle == "Var"}

    def bouger(n):
        v = en(g["images"], n)
        for o, cle in objets:
            o.hide_render = not v or cle not in v["v"] and cle not in ("Disque", "Coeur")  # ces deux-là perdent leur nom
            if v:
                o.matrix_world = CC @ cadre(v["c"]) @ E(v["e"]) @ INV
                if o in matieres and change and cle == "Var" and v.get("k"):
                    teindre(matieres[o], v["k"].upper(), False, v["t"].get(cle, 0))
                elif o in matieres:
                    matieres[o].node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 1 - v["t"].get(cle, 0)

    return bouger


def mannequin(rang, couleur):
    """{ membre: Modele } : un corps R15 tout rond, chaque membre à sa taille de base, autour de son centre."""
    COUL.update(zip(("Peau", "Cheveux", "Pantalon"), ALLURES[rang % 4]), Haut=couleur, Joue="FF8FA8")
    corps = defaultdict(Modele)
    for cote in ("Left", "Right"):
        for nom, k, h, r in (
            ("UpperArm", "Haut", 1.169, 0.42),
            ("LowerArm", "Peau", 1.052, 0.42),
            ("UpperLeg", "Pantalon", 1.217, 0.36),
            ("LowerLeg", "Pantalon", 1.193, 0.36),
        ):
            corps[cote + nom].boite(k, 0.98, h, 0.98, r=r, seg=4)
        corps[cote + "Hand"].boite("Peau", 1, 0.6, 1, T(0, 0.13, 0), 0.27, 4)
        corps[cote + "Foot"].boite("Blanc", 1.04, 0.5, 1.24, T(0, 0.1, -0.1), 0.2, 4)
    corps["LowerTorso"].boite("Pantalon", 1.96, 0.8, 0.96, T(0, 0.16, 0), 0.3, 4)
    corps["UpperTorso"].boite("Haut", 2, 1.6, 1, r=0.36, seg=4)
    corps["UpperTorso"].etoile("Blanc", 0.36, 0.09, T(0, 0.2, -0.5))
    t = corps["Head"]
    t.cyl("Peau", 0.34, 0.3, T(0, -0.6, 0))
    t.boite("Peau", 1.2, 1.2, 1.2, r=0.42, seg=5)
    for s in (-1, 1):
        t.boule("Noir", 0.1, T(s * 0.23, 0.02, -0.57) @ E(0.85, 1.35, 0.6))
        t.boule("Blanc", 0.035, T(s * 0.23 + 0.03, 0.09, -0.63), 8, 6)
        t.boule("Joue", 0.11, T(s * 0.36, -0.17, -0.53) @ E(1, 0.7, 0.4))
    t.tube("Noir", [(0.15 * cos(a * pi / 8), -0.18 - 0.1 * sin(a * pi / 8), -0.6) for a in range(9)], 0.028)
    t.boite("Cheveux", 1.32, 0.58, 1.3, T(0, 0.46, 0.05), 0.27, 4)
    if rang % 4 == 0:  # court, avec une mèche
        t.boule("Cheveux", 0.3, T(0.16, 0.62, -0.42) @ E(1.5, 0.85, 1))
        t.boite("Cheveux", 1.3, 0.8, 0.5, T(0, 0.25, 0.42), 0.22, 4)
    elif rang % 4 == 1:  # bouclé
        for _, x, z in cercle(8, 0.5):
            t.boule("Cheveux", 0.3, T(x, 0.52, z + 0.05))
            t.boule("Cheveux", 0.3, T(x * 0.6, 0.78, z * 0.6 + 0.05))
    elif rang % 4 == 2:  # long
        t.boite("Cheveux", 1.36, 1.5, 0.5, T(0, -0.1, 0.44), 0.24, 4)
        for s in (-1, 1):
            t.boite("Cheveux", 0.24, 1.1, 0.8, T(s * 0.6, 0, 0.2), 0.11, 4)
    else:  # deux chignons
        t.boite("Cheveux", 1.3, 0.8, 0.5, T(0, 0.25, 0.42), 0.22, 4)
        for s in (-1, 1):
            t.boule("Cheveux", 0.32, T(s * 0.52, 0.82, 0.1))
    return corps


def joueur(rang, j):
    membres = {nom: [ajouter(me) for _, me in mailler(f"Joueur{rang}{nom}", m)] for nom, m in mannequin(rang, j["couleur"].upper()).items()}

    def bouger(n):
        cadres = en(j["images"], n) or {}
        for nom, objets in membres.items():
            for o in objets:
                o.hide_render = nom not in cadres
                if nom in cadres:
                    o.matrix_world = CC @ cadre(cadres[nom]) @ INV

    return bouger


def gerbe(rang, g, ips):
    tirage = random.Random(rang)  # toujours le même : les images peuvent être rendues en plusieurs fois
    m = Modele()
    m.boule("VarN", 0.2, u=8, v=6)
    grain = next(mailler("Grain", m))[1]
    grain.materials[0] = materiau(g["couleur"].upper(), True)
    frein = max(g["trainee"], 0.001) * math.log(2)
    grains = []
    for _ in range(g["nombre"]):
        sens = V([tirage.gauss(0, 1) for _ in range(3)]).normalized()
        grains.append((ajouter(grain), sens * tirage.uniform(*g["vitesse"]), tirage.uniform(*g["duree"])))

    def bouger(n):
        t = (n - 1) / ips - g["quand"]
        for o, vitesse, vie in grains:
            o.hide_render = not 0 <= t < vie
            if not o.hide_render:
                trajet = (1 - math.exp(-frein * t)) / frein
                p = V(g["position"]) + vitesse * trajet + V(g["chute"]) * (t - trajet) / frein  # le frein ralentit aussi la chute
                o.matrix_world = CC @ T(*p) @ E(g["taille"] * (1 - t / vie))

    return bouger


def surface(s, dossier):
    """Colle l'image d'un écran devant sa pièce. Elle éclaire toute seule, comme un SurfaceGui."""
    ids, vues = s.get("ids"), {}
    for i in {s["id"], *(ids or [])} - {0}:
        fichier = f"{dossier}/{i}.png"
        if os.path.exists(fichier):
            vues[i] = bpy.data.images.load(os.path.abspath(fichier))
            vues[i].colorspace_settings.name = "AgX Base sRGB"  # annule le traitement des couleurs du rendu : l'écran garde les siennes
        else:
            print(f"écran {i} sans image : lance d'abord ecran.mjs … surfaces")
    demi = V(s["taille"]) / 2
    droite, haut = V(FACES[s["face"]][0]), V(FACES[s["face"]][1])
    devant = droite.cross(haut)
    w, h, d = (a * abs(a.dot(demi)) for a in (droite, haut, devant))
    centre = d + devant * 0.02
    me = bpy.data.meshes.new("Ecran")
    me.from_pydata([CC @ (centre + a * w + b * h) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [], [(0, 1, 2, 3)])
    for coin, uv in zip(me.uv_layers.new().data, ((0, 0), (1, 0), (1, 1), (0, 1))):
        coin.uv = uv
    x = bpy.data.materials.new("Ecran")
    x.use_nodes = True
    noeuds, liens = x.node_tree.nodes, x.node_tree.links
    image = noeuds.new("ShaderNodeTexImage")
    p = noeuds["Principled BSDF"].inputs
    p["Base Color"].default_value = (0, 0, 0, 1)
    p["Specular IOR Level"].default_value = 0
    p["Emission Strength"].default_value = 1.2  # mesuré : les couleurs les plus proches de l'image
    plafond = noeuds.new("ShaderNodeVectorMath")  # sans lui, le blanc pur est si fort que le bord des lettres devient dentelé
    plafond.operation = "MINIMUM"
    plafond.inputs[1].default_value = (4, 4, 4)
    liens.new(image.outputs["Color"], plafond.inputs[0])
    liens.new(plafond.outputs[0], p["Emission Color"])
    liens.new(image.outputs["Alpha"], p["Alpha"])
    me.materials.append(x)
    o = ajouter(me, cadre(s["cadre"]))
    o.visible_diffuse = o.visible_glossy = False  # un SurfaceGui n'éclaire pas autour de lui

    def bouger(n):
        image.image = vues.get(en(ids, n) if ids else s["id"])
        o.hide_render = not image.image

    return bouger


def rendre_vues(vues, dossier, formes):
    """Les scènes 3D de l'interface : sans décor ni fond, éclairées de face comme par Roblox, pour que ecran.mjs les pose à leur place."""
    avant = set(decor.objects)
    acteurs = [neuve(g, formes) for g in vues["neuves"]] + [joueur(j["rang"], j) for j in vues["joueurs"]]
    scene = S.copy()
    for c in list(scene.collection.children):
        scene.collection.children.unlink(c)
    for o in list(scene.collection.objects):
        scene.collection.objects.unlink(o)
    for o in set(decor.objects) - avant:
        scene.collection.objects.link(o)
        decor.objects.unlink(o)
    scene.world = bpy.data.worlds.new("Vues")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.8, 0.77, 0.86, 1)
    soleil = bpy.data.objects.new("Face", bpy.data.lights.new("Face", "SUN"))
    soleil.data.energy = 2.2
    soleil.data.use_shadow = False
    soleil.matrix_world = V(CC @ V((0.4, -0.7, 1))).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    oeil = bpy.data.objects.new("Oeil", bpy.data.cameras.new("Oeil"))
    for o in (soleil, oeil):
        scene.collection.objects.link(o)
    scene.camera = oeil
    scene.compositing_node_group = None
    scene.render.film_transparent = True
    scene.render.resolution_percentage = 100
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.resolution_y = 480
    scene.cycles.samples = 16
    for n in range(1, vues["images"] + 1):
        for bouger in acteurs:
            bouger(n)
        vue = vues["cameras"][n - 1]
        oeil.matrix_world = CC @ cadre(vue["c"])
        oeil.data.sensor_fit = "VERTICAL"
        oeil.data.angle = math.radians(vue["f"])
        scene.render.resolution_x = round(480 * vue["rapport"])
        scene.render.filepath = f"{dossier}/{n:03d}.png"
        bpy.ops.render.render(write_still=True, scene=scene.name)


def filmer(nom, images, rapide, poses, modeles):
    film = json.load(open(f"{SORTIE}/film_{nom}.json", encoding="utf8"))
    hors = [n for n in images if not 1 <= n <= film["images"]]
    assert not hors, f"images inconnues : {hors}. Le film va de 1 à {film['images']}"
    monter(poses, modeles)
    decor_par_nom = defaultdict(list)
    for o in decor.objects:
        modele, _, cle = o.data.name.split(".")[0].partition("__")
        decor_par_nom[f"{modele}__{cle}"].append(o)
        decor_par_nom[cle].append(o)  # l'installateur appelle « Disque » et « Coeur » tout court les pièces des cibles

    def liste(cle):
        return film.get(cle) or []

    formes = formes_simples()
    acteurs = [piece(p, decor_par_nom) for p in liste("pieces")]
    acteurs += [neuve(g, formes) for g in liste("neuves")]
    acteurs += [copie(g) for g in liste("copies")]
    acteurs += [joueur(i, j) for i, j in enumerate(liste("joueurs"))]
    acteurs += [gerbe(i, g, film["ips"]) for i, g in enumerate(liste("gerbes"))]
    acteurs += [surface(s, f"{SORTIE}/surfaces_{nom}") for s in liste("surfaces")]

    taille = film["largeur"], film["hauteur"]
    S.render.resolution_x, S.render.resolution_y = taille
    S.render.resolution_percentage = 40 if rapide else 75
    S.render.image_settings.file_format = "PNG"
    S.render.image_settings.color_mode = "RGB"
    S.render.use_persistent_data = True
    S.cycles.samples = 4
    S.cycles.max_bounces = 3
    CAMERA.data.sensor_fit = "VERTICAL"
    if (film.get("vues") or {}).get("images"):
        rendre_vues(film["vues"], f"{SORTIE}/vues_{nom}", formes)
    for n in images or range(1, film["images"] + 1):
        for bouger in acteurs:
            bouger(n)
        vue = en(film["cameras"], n)
        CAMERA.matrix_world = CC @ cadre(vue["c"])
        CAMERA.data.angle = math.radians(vue["f"])
        fichier = f"{SORTIE}/film_{nom}/{n:03d}.png"
        photo(fichier)
        image = bpy.data.images.load(fichier)
        image.scale(*taille)
        image.save()
        bpy.data.images.remove(image)

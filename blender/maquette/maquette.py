"""Images du plan, dans `sortie` : `python3 maquette.py <avant|apres> <dessus|angle> <échantillons> <largeur>`. Ne change rien dans le jeu."""
import sys, json, math, os, random
version, point_de_vue, nb, largeur = sys.argv[1:5]
APRES = version == "apres"
sys.argv = ["modeles.py"]; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import importlib
from outils import *
import outils
from mathutils.geometry import tessellate_polygon
for f in sorted(os.listdir(f"{ICI}/pieces")):
    if f.endswith(".py"): importlib.import_module("pieces." + f[:-3])
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union
from plan import *
poses = json.load(open(f"{ICI}/poses.json", encoding="utf8"))
gab = fabriquer(poses)
import scene
from scene import CAMERA, S, cadre, ajouter, monter, photo
def nombres(M): return [M[0][3], M[1][3], M[2][3]] + [M[i][j] for i in range(3) for j in range(3)]
def face(a, v): return T(a[0], 0, a[1]) @ (RY(math.atan2(-(v[0] - a[0]), -(v[1] - a[1]))) if v else I)
plus = []  # (modèle, matrice, couleur, échelle)
def modele_de_plus(nom, dessin):
    m = Modele(); dessin(m); gab[nom] = list(mailler(nom, m))

if APRES:
    COUL.update(Feuille="35A877", Feuille2="4CC389", Feuille3="2A8F6B", Herbe="2B8A68", HerbeC="329872", HerbeR="4DB389", Allee="DDD2F7", Bord="9C8BD0", Pave="CBBCEE", Terre="B8937A", Pierre="8F86B5", Buche="8A5230", Braise="FF7A2F", Rideau="C22765", Rideau2="9C1C54", Planche="C98A55", Rayure="F3E6CF")
    # 1. Les attractions, chacune d'un bloc
    vus = {("Coins/" + c): v for c, v in COINS.items()}
    regards = {"Balcon": ((0, -86), (0, -94)), "Lucioles": ((0, 0), (0, -94)), "Lanterne": ((90, 8), (100, 6))}
    neuf = []
    for nom, chemin, c, couleur, e in poses["poses"]:
        M = cadre(c)
        g = next((g for g in DEPLACES if chemin and chemin.startswith(g)), None)
        k = next((k for k in vus if chemin and chemin.startswith(k)), None)
        if chemin.startswith("Ambiance"):
            x = M[0][3]
            M = (T(20, 0, 2) if x > 30 else T(-15, 0, -21) if x < -30 else I) @ M
        if g:
            a0, v0, a1, v1 = DEPLACES[g]
            M = face(a1, v1) @ face(a0, v0).inverted() @ M
        if k:
            a0, a1 = vus[k]
            if not a1: continue
            v0, v1 = regards.get(k[6:], (None, None))
            M = face(a1, v1) @ face(a0, v0).inverted() @ M
            if nom.startswith("Herbe"): continue  # fondue dans la grande herbe : une nappe plus claire et plus large, dessinée plus bas
            if "/Flore" in chemin: M = T((M[0][3] - a1[0]) * 0.45, 0.3, (M[2][3] - a1[1]) * 0.45) @ M
            else: M = T(0, 0.3, 0) @ M
        neuf.append([nom, chemin, nombres(M), couleur, e])
    for i, (x, y, z, *r) in enumerate(LAMPES):
        for a0, v0, a1, v1 in list(DEPLACES.values()) + [(a, None, b, None) for a, b in COINS.values()]:
            if math.dist((x, z), a0) < 26 and math.hypot(x, z) > 45:
                p = (face(a1, v1) @ face(a0, v0).inverted() @ V((x, y, z))) if a1 else V((x, -60, z))
                LAMPES[i] = (*p, *r); break
    # 2. Éclairage adouci (approché) : trois fenêtres sur dix, fil et bagues mats, une ampoule de clôture sur trois
    for nom in ("ImmeubleA", "ImmeubleB", "ImmeubleC"):
        gab[nom] = [("Nuit" if k == "VarN" else k, me) for k, me in gab[nom]]
        for k, me in gab[nom]:
            if k == "Nuit": me.materials[0] = materiau("352C68", False)
            if k in ("CyanN", "RoseN"): me.materials[0] = materiau(COUL["Nuit"], False)
            if k == "JauneN": me.materials[0] = materiau("F2BE84", True)
    for k, me in gab["Cloture"]:
        if k == "RoseN": me.materials[0] = materiau("B5487F", False)
        if k == "VarN": cloture = me.name
    # 3. Le neuf
    def arbre(m):
        m.cyl("Buche", 0.8, 5, T(0, 2.5, 0), 9, 0.55)
        for k, r, x, y, z in (("Feuille", 3.6, 0, 8, 0), ("Feuille", 2.6, 2.2, 6.6, 0.9), ("Feuille", 2.7, -2, 6.8, 1), ("Feuille2", 2.5, 0.2, 10.2, -0.6), ("Feuille3", 2.5, 0.2, 6.4, -2.2)): m.boule(k, r, T(x, y, z), 16, 11)
    def buisson(m):
        for k, r, x, y, z in (("Feuille", 1.5, 0, 1.1, 0), ("Feuille2", 1.15, 1.1, 0.8, 0.4), ("Feuille3", 1.2, -1.1, 0.8, 0.2)): m.boule(k, r, T(x, y, z), 12, 8)
        for i in range(5): m.boule(("Rose", "Jaune", "Blanc")[i % 3], 0.2, T(1.4 * sin(i * 1.3), 1.9 - 0.2 * (i % 2), 1.2 * cos(i * 1.3)), 6, 4)
    def feu(m):
        m.tour("Terre", [(12.6, 0.34), (12.2, 0.44), (0, 0.44)], seg=40)
        for i in range(12): m.boule("Pierre", 0.75, T(2.9 * sin(i * pi / 6), 0.6, 2.9 * cos(i * pi / 6)) @ E(1.1, 0.8, 1), 8, 6)
        for i in range(4): m.cyl("Buche", 0.42, 4.4, T(0, 0.9, 0) @ RY(i * pi / 4) @ RX(1.35), 8)
        for k, r, h in (("BraiseN", 1.8, 5), ("JauneN", 1.15, 3.6)): m.tour(k, [(0, 0.5), (r * 0.8, 0.8), (r, 1.7), (r * 0.62, h * 0.6), (r * 0.2, h * 0.88), (0, h)], seg=10)
    def scene_talents(m):  # avant = -Z
        m.boite("Violet", 22, 1.6, 13, T(0, 0.8, 0), 0.4); m.boite("Planche", 21, 0.3, 12, T(0, 1.7, 0), 0.1)
        m.etoile("Dore", 2.6, 0.12, T(0, 1.9, -1.5) @ RX(pi / 2))
        for i in range(17): m.cyl("Rideau" if i % 2 else "Rideau2", 0.75, 11, T(-10 + i * 1.25, 7.2, 5.6), 8)
        for c in (-1, 1):
            for i in range(5): m.cyl("Rideau" if i % 2 else "Rideau2", 0.7, 11, T(c * 10.6, 7.2, 5 - i * 1.15), 8)
            m.cyl("Dore", 0.5, 13, T(c * 10.8, 6.6, -5.6), 10); m.boule("CremeN", 0.9, T(c * 10.8, 13.6, -5.6), 12, 8)
        for i in range(9): m.boite("Rideau" if i % 2 else "Rayure", 22 / 9, 0.4, 8.5, T(-11 + (i + 0.5) * 22 / 9, 13.2, 2.2) @ RX(-0.12), 0.1)
        m.enseigne("TALENTS", 15, 3.6, "RoseN", "Dore", T(0, 15.8, -2.2))
        m.cyl("Metal", 0.3, 9, T(16, 4.5, -15), 8); m.cyl("Dore", 1, 2, T(16, 9.4, -14.6) @ RX(1.2), 12, 1.4)
    def photomaton(m):  # avant = -Z
        m.boite("Cyan", 8.5, 9, 6.5, T(0, 4.7, 0), 0.9, 3); m.boite("Dore", 9, 0.7, 7, T(0, 0.5, 0), 0.2); m.boite("Violet", 9.2, 0.9, 7.2, T(0, 9.3, 0), 0.4)
        m.boite("Noir", 4.4, 6.6, 0.4, T(1.5, 4.4, -3.2), 0.3)
        for i in range(5): m.cyl("Rideau" if i % 2 else "Rideau2", 0.5, 6.2, T(0.2 + i * 0.75, 4.5, -3.5), 8)
        for i in range(4): m.boite("Blanc", 1.6, 1.4, 0.2, T(-2.8, 7 - i * 1.6, -3.3), 0.1); m.boite(("Rose", "Jaune", "Violet", "Cyan")[i], 1.2, 1, 0.2, T(-2.8, 7 - i * 1.6, -3.42), 0.1)
        m.enseigne("PHOTOS", 9, 2.8, "JauneN", "Rose", T(0, 11.4, -0.6)); m.enseigne("PHOTOS", 9, 2.8, "JauneN", "Rose", T(0, 11.4, 0.6) @ RY(pi))
    for nom, f in (("Arbre", arbre), ("Buisson", buisson), ("Feu", feu), ("Talents", scene_talents), ("Photomaton", photomaton)): modele_de_plus(nom, f)
    random.seed(7)
    for x, z in ARBRES + PROVISOIRES: plus.append(("Arbre", T(x, 0.3, z) @ RY(random.random() * 6), "", 0.85 + 0.35 * random.random()))
    for x, z in BUISSONS: plus.append(("Buisson", T(x, 0.3, z) @ RY(random.random() * 6), "", 1 + 0.4 * random.random()))
    for i, (x, z, a, b) in enumerate(BANCS): plus.append(("Banc", face((x, z), (a, b)) @ T(0, 0.3, 0), ("8B5CFF", "21D4FD", "FF2F92", "FFE14D")[i % 4], 1))
    for i, (x, z) in enumerate(PUBLIC): plus.append(("Banc", face((x, z), (SCENE[0], z)) @ T(0, 0.3, 0), ("FFE14D", "FF2F92")[i % 2], 1))
    plus += [("Feu", T(FEU[0], 0, FEU[1]), "", 1), ("Talents", face(SCENE, (0, SCENE[1])) @ T(0, 0.3, 0), "", 1), ("Photomaton", face(PHOTO, VERS_PHOTO) @ T(0, 0.3, 0), "", 1)]
    entree = math.atan2(-84 - FEU[0], 90 - FEU[1])
    for i in range(8):
        a = entree + 2 * pi * (i + 1) / 9
        x, z = FEU[0] + 8 * sin(a), FEU[1] + 8 * cos(a)
        plus.append(("Coussin", face((x, z), FEU) @ T(0, 0.4, 0), ("FF2F92", "FFE14D", "21D4FD", "8B5CFF")[i % 4], 1))
    LAMPES += [(FEU[0], 5, FEU[1], (1, 0.55, 0.22), 4200, 2), (SCENE[0] - 6, 14, SCENE[1], (1, 0.88, 0.7), 5200, 8), (PHOTO[0] - 4, 10, PHOTO[1] + 6, (1, 0.85, 0.65), 900, 4)]
    if point_de_vue == "angle":
        LAMPES[:] = [(x, y, z, c, p * (0.55 if y > 9 else 0.8) if (x, z) != FEU else p, t) for x, y, z, c, p, t in LAMPES]
    poses["poses"] = neuf + [[n, "Maquette", nombres(M), c, e] for n, M, c, e in plus]

monter(poses, gab)

def nappe(poly, y, k):
    """Un polygone à plat, trous compris."""
    m = Modele()
    for p in getattr(poly, "geoms", [poly]):
        an = [list(p.exterior.coords)[:-1]] + [list(h.coords)[:-1] for h in p.interiors]
        pts = [V((x, y, z)) for a in an for x, z in a]
        m.ajoute(k, pts, [t if (pts[t[1]] - pts[t[0]]).cross(pts[t[2]] - pts[t[0]]).y > 0 else t[::-1] for t in tessellate_polygon([[V((x, z, 0)) for x, z in a] for a in an])])
    for _, me in mailler("Nappe" + k, m):
        me.materials[0].node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
        me.materials[0].node_tree.nodes["Principled BSDF"].inputs["Specular IOR Level"].default_value = 0.05
        ajouter(me)

if APRES:
    random.seed(3)
    disque = Point(0, 0).buffer(42, 64)
    carre = Polygon([(-134, -134), (134, -134), (134, 134), (-134, 134)])
    nappe(carre.difference(disque), 0.3, "Herbe")
    taches = unary_union([Point(random.uniform(-126, 126), random.uniform(-126, 126)).buffer(random.uniform(3, 9)) for _ in range(75)]).buffer(-2).buffer(2)
    nappe(taches.intersection(carre).difference(disque), 0.33, "HerbeC")
    rondes = [Polygon([(x + r * (1 + 0.07 * sin(7 * a) + 0.04 * sin(3 * a)) * sin(a), z + r * (1 + 0.07 * sin(7 * a) + 0.04 * sin(3 * a)) * cos(a)) for a in (i * pi / 40 for i in range(80))]) for (x, z), r in [(COINS[c][1], n * AGRANDI) for c, n in NAPPES.items()] + [(FEU, 21)]]
    nappe(unary_union(rondes).intersection(Polygon([(-127, -127), (127, -127), (127, 127), (-127, 127)])), 0.35, "HerbeR")
    route = unary_union([LineString(BOUCLE + BOUCLE[:1]).buffer(LARGE / 2)] + [LineString(p).buffer(w / 2, cap_style=2) for p, w in CHEMINS] + [LineString(p).buffer(ETROIT / 2) for p in SENTIERS.values()])
    route = route.buffer(3.5).buffer(-3.5).difference(disque)
    nappe(route.buffer(0.9).difference(disque), 0.37, "Bord")
    nappe(route, 0.41, "Allee")
    dedans = route.buffer(-1.2)
    paves = [p for p in (Point(random.uniform(-126, 126), random.uniform(-126, 126)) for _ in range(5200)) if dedans.contains(p)]
    nappe(unary_union([p.buffer(random.uniform(0.6, 1.1), 3) for p in paves]), 0.44, "Pave")
    k = 0
    for o in scene.decor.objects:
        if o.name.startswith(cloture):
            k += 1; o.hide_render = k % 3 != 0
    # Ciel plus foncé, avec des étoiles
    bas, haut = next(n for n in S.world.node_tree.nodes if n.type == "VALTORGB").color_ramp.elements
    bas.color, haut.color = (0.075, 0.022, 0.15, 1), (0.01, 0.007, 0.045, 1)
    m = Modele()
    for i in range(420):
        a, h = random.uniform(0, 2 * pi), random.uniform(0.015, 0.95) ** 1.6 + 0.015
        m.boule("BlancN", random.uniform(0.7, 1.7), T(900 * sin(a) * math.sqrt(1 - h * h), 900 * h, 900 * cos(a) * math.sqrt(1 - h * h)), 5, 4)
    for _, me in mailler("Etoiles", m): ajouter(me)
    for (_, neon), x in outils.MATIERES.items():
        if neon: x.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.05
    outils.MATIERES["F2BE84", True].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.5
    for n in S.compositing_node_group.nodes:
        if n.type == "GLARE": n.inputs["Strength"].default_value = 0.16

S.cycles.samples = int(nb)
if point_de_vue == "dessus":
    CAMERA.data.type = "ORTHO"; CAMERA.data.ortho_scale = 268
    CAMERA.location = CC @ V((0, 190, 0)); CAMERA.rotation_euler = (0, 0, 0)
    S.render.resolution_x = S.render.resolution_y = int(largeur)
    S.view_settings.exposure = 0.55
    soleil = next(o for o in S.collection.objects if o.type == "LIGHT" and o.data.type == "SUN")
    soleil.rotation_euler = (0.22, 0.16, 0) if APRES else soleil.rotation_euler; soleil.data.energy = 3.2; soleil.data.color = (0.92, 0.9, 1)
else:
    if APRES:
        soleil = next(o for o in S.collection.objects if o.type == "LIGHT" and o.data.type == "SUN"); soleil.data.energy = 2.7
    oeil, cible, CAMERA.data.lens = (28, 128, 232), (0, 0, 4), 23
    CAMERA.location = CC @ V(oeil); CAMERA.rotation_euler = (CC @ V(cible) - CC @ V(oeil)).to_track_quat("-Z", "Y").to_euler()
    S.render.resolution_x, S.render.resolution_y = int(largeur), int(largeur) * 9 // 16
S.render.image_settings.file_format = "PNG"
os.makedirs(f"{ICI}/maquette/sortie", exist_ok=True)
photo(f"{ICI}/maquette/sortie/{version}_{point_de_vue}.png")
print("fait", version, point_de_vue, flush=True)

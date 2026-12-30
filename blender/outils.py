"""Boîte à outils des modèles Blender. Un lieu = un fichier dans blender/pieces, du même nom que dans jeu/carte.

Dessiner un modèle, dans pieces/<lieu>.py :
    from outils import *

    @modele
    def Borne(m):                              # la carte le pose avec O.pose("Borne", "Coins", cadre, couleur)
        m.boite("Var", 2, 4, 2, T(0, 2, 0))    # couleur, largeur, hauteur, profondeur, place du centre
        m.boule("RougeN", 0.6, T(0, 4.6, 0))

    vue("borne", (50, 6, 50), (60, 3, 60))     # python modeles.py apercus borne -> apercus/borne.jpg
    lampe(55, 12, 55, (1, 0.8, 0.9), 4000)     # éclaire les aperçus ; dans le jeu, c'est O.lumiere de la carte

Repère : celui de Roblox (Y en haut, -Z devant), en studs, autour du point posé.
Couleur : un nom de COUL, avec « N » à la fin pour un néon. « Var » (ou « VarN ») prend la couleur choisie à la pose.
Le néon est réservé aux enseignes et à quelques contours. Une ampoule est en « ChaudN », et n'en touche jamais une autre.
Chaque couleur fait une pièce de plus dans le jeu (Borne__Var, Borne__RoseN), de 19 500 triangles au plus.
Une nouvelle couleur s'ajoute ici et dans COULEURS de jeu/src/InstallerModeles.luau.
Du hasard : random.Random(3) dans la fonction. random.random() changerait les immeubles et le pop-corn.
"""

import bpy  # avant bmesh et mathutils : c'est lui qui les fournit
import bmesh
import math
import os
import random
from collections import defaultdict
from math import cos, pi, sin, tan

from mathutils import Matrix
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = f"{ICI}/../jeu/sortie"
COUL = {
    "Rouge": "D93A30", "Jaune": "F2B33D", "Canard": "2E8C93", "Grenat": "A8322C", "Blanc": "FFF3DC",
    "Sombre": "1A2450", "Nuit": "24336B", "Chemin": "9A5F49", "Dalle": "B4775C", "Metal": "5B6488",
    "Bois": "A8623A", "Dore": "E3A63A", "Creme": "FFE9C7", "Noir": "121833", "Disque": "5B6488", "Coeur": "FFFFFF",
    "Chaud": "FFD29A", "Fenetre": "C79A66", "Fil": "A8493F", "Herbe": "3E8557", "HerbeC": "48925F",
    "Allee": "F0DDB8", "Bord": "BE9560", "Pave": "E2C99B", "Feuille": "4E9C5C", "Feuille2": "66B06B", "Feuille3": "3F8650", "Buche": "7A4A2C",
    "Tronc": "5C3A28", "Sapin": "2F7A62", "SapinC": "42947A", "SapinF": "245F4D", "Tilleul": "86AE4E", "TilleulC": "A2C865", "TilleulF": "678F41",
    "Miel": "D9983A", "MielC": "EDB552", "MielF": "B0722C",
    "Terre": "B98A62", "Pierre": "9A9388", "Braise": "FF7A2F", "Rideau": "B32A2A", "Rideau2": "8A1F22", "Planche": "C98A55", "Rayure": "FFE9C7",
    "Eau": "2F7F9A", "EauC": "4C9DB3", "Argent": "C9CEDF", "Vitre": "DDEBFF", "Lune": "9CC4FF", "Givre": "E6F0FF",
    "PastelRose": "FFB3D1", "PastelJaune": "FFE3A3", "PastelVert": "B8F0C8", "PastelBleu": "A8D8FF", "PastelLilas": "D9C2FF",
}  # fmt: skip
ECLAT = 1.05  # force d'un néon
CC = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox -> Blender

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.unit_settings.system = "NONE"
POLICE = bpy.data.fonts.load(f"{ICI}/Fredoka-Bold.ttf")


# --- Placer une forme : « T(1, 0, 0) @ RY(pi / 2) » tourne sur place, puis déplace. ---
def T(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))


def RX(a):
    return Matrix.Rotation(a, 4, "X")


def RY(a):
    return Matrix.Rotation(a, 4, "Y")


def RZ(a):
    return Matrix.Rotation(a, 4, "Z")


def E(x, y=None, z=None):
    """Agrandit, ou aplatit avec trois nombres."""
    return Matrix.Diagonal((x, x if y is None else y, x if z is None else z, 1))


I = Matrix()


def cercle(n, r, dec=0):
    """n points en cercle, au sol : [(angle, x, z)…]. dec=.5 décale d'un demi-pas."""
    return [((i + dec) / n * 2 * pi, r * sin((i + dec) / n * 2 * pi), r * cos((i + dec) / n * 2 * pi)) for i in range(n)]


def courbe(p0, p1, p2, n=8):
    """n + 1 points de p0 à p2, attirés par p1."""
    return [tuple(V(p0) * (1 - t) ** 2 + V(p1) * 2 * t * (1 - t) + V(p2) * t * t) for t in [i / n for i in range(n + 1)]]


class Modele:
    """Un maillage par couleur. Partout : k = couleur, M = où poser la forme."""

    def __init__(s):
        s.b = {}
        s.facettes = False  # vrai : des volumes fermés, taillés à plat, dont les facettes peuvent avoir plusieurs couleurs (Nature.py)

    def bm(s, k):
        return s.b.setdefault(k, bmesh.new())

    def ajoute(s, k, verts, faces, M=I):
        b = s.bm(k)
        vs = [b.verts.new(M @ V(v)) for v in verts]
        for f in faces:
            try:
                b.faces.new([vs[i] for i in f])
            except ValueError:  # face déjà là, ou deux fois le même point
                pass

    def fusion(s, k, src, M=I):
        me = bpy.data.meshes.new("t")
        src.to_mesh(me)
        src.free()
        me.transform(M)
        if M.determinant() < 0:
            me.flip_normals()
        s.bm(k).from_mesh(me)
        bpy.data.meshes.remove(me)

    # Formes simples
    def boite(s, k, w, h, d, M=I, r=0.12, seg=2):
        """Boîte centrée, aux bords arrondis de r."""
        b = bmesh.new()
        bmesh.ops.create_cube(b, size=1)
        bmesh.ops.transform(b, matrix=E(w, h, d), verts=b.verts)
        r = min(r, min(w, h, d) * 0.45)
        if r > 0:
            bmesh.ops.bevel(b, geom=b.edges[:], offset=r, segments=seg, profile=0.5, affect="EDGES")
        s.fusion(k, b, M)

    def boule(s, k, r, M=I, u=14, v=9):
        """u, v : finesse. Une petite boule n'a pas besoin de plus de 8, 6."""
        b = bmesh.new()
        bmesh.ops.create_uvsphere(b, u_segments=u, v_segments=v, radius=r)
        s.fusion(k, b, M)

    def tour(s, k, prof, M=I, seg=24, a0=0, a1=2 * pi):
        """Révolution d'un profil [(rayon, y)] autour de Y. k peut être une liste de couleurs alternées."""
        ks = k if isinstance(k, list) else [k]
        for j in range(seg):
            a, b = a0 + (a1 - a0) * j / seg, a0 + (a1 - a0) * (j + 1) / seg
            vs = []
            fs = []
            for r, y in prof:
                vs += [(r * sin(a), y, r * cos(a)), (r * sin(b), y, r * cos(b))]
            for i in range(len(prof) - 1):
                q = [2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2]
                if prof[i][0] < 1e-5:
                    q = [2 * i, 2 * i + 3, 2 * i + 2]
                elif prof[i + 1][0] < 1e-5:
                    q = [2 * i, 2 * i + 1, 2 * i + 2]
                fs.append(q)
            s.ajoute(ks[j % len(ks)], vs, fs, M)

    def cyl(s, k, r, h, M=I, seg=20, r2=None, c=0.08):
        """Cylindre debout, centré. r2 : rayon du haut s'il est différent. c : bord arrondi."""
        r2 = r if r2 is None else r2
        c = min(c, h * 0.4, r * 0.4, max(r2, 0.01) * 0.4)
        s.tour(k, [(0, -h / 2), (r - c, -h / 2), (r, -h / 2 + c), (r2, h / 2 - c), (r2 - c, h / 2), (0, h / 2)], M, seg)

    def tube(s, k, pts, r, M=I, seg=8, ferme=False):
        """Boudin le long de points. r : un rayon, ou la liste des rayons à chaque point."""
        pts = [V(p) for p in pts]
        n = len(pts)
        vs = []
        fs = []
        rr = r if isinstance(r, list) else [r] * n
        haut = None
        for i, p in enumerate(pts):
            t = (pts[(i + 1) % n] - pts[i - 1]) if ferme else pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
            t.normalize()
            if haut is None:
                haut = t.orthogonal().normalized()
            haut = (haut - t * haut.dot(t)).normalized()
            w = t.cross(haut)
            vs += [p + (haut * cos(2 * pi * j / seg) + w * sin(2 * pi * j / seg)) * rr[i] for j in range(seg)]
        for i in range(n if ferme else n - 1):
            for j in range(seg):
                a, b = i * seg + j, i * seg + (j + 1) % seg
                c = ((i + 1) % n) * seg
                fs.append([a, b, c + (j + 1) % seg, c + j])
        if not ferme:
            fs += [list(range(seg))[::-1], [(n - 1) * seg + j for j in range(seg)]]
        s.ajoute(k, vs, fs, M)

    def anneau(s, k, R, r, M=I, n=48, seg=8):
        """Anneau debout, face à -Z : grand rayon R, épaisseur r."""
        s.tube(k, [(R * cos(2 * pi * i / n), R * sin(2 * pi * i / n), 0) for i in range(n)], r, M, seg, True)

    def extr(s, k, poly, d, M=I):
        """Contour [(x, y)] épaissi de d."""
        n = len(poly)
        vs = [(x, y, -d / 2) for x, y in poly] + [(x, y, d / 2) for x, y in poly]
        s.ajoute(k, vs, [list(range(n))[::-1], list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], M)

    def etoile(s, k, R, d, M=I, n=5, q=0.48):
        p = [((R if i % 2 == 0 else R * q) * sin(i * pi / n), (R if i % 2 == 0 else R * q) * cos(i * pi / n)) for i in range(2 * n)]
        c = [(0, 0, -d), (0, 0, d)]
        vs = [(x, y, 0) for x, y in p] + c
        m = 2 * n
        s.ajoute(k, vs, [[(i + 1) % m, i, m] for i in range(m)] + [[i, (i + 1) % m, m + 1] for i in range(m)], M)

    def argile(s, k, formes, M=I, grain=0.13, tris=2600):
        """Forme organique : boules (centre, rayon, échelle) et boudins (points, rayons) fondus ensemble."""
        m = Modele()
        for f in formes:
            if isinstance(f[0], list):
                m.tube("x", f[0], f[1], seg=12)
                for i in (0, -1):
                    m.boule("x", f[1][i], T(*f[0][i]))
            else:
                m.boule("x", f[1], T(*f[0]) @ E(*(f[2] if len(f) > 2 else (1, 1, 1))), 20, 14)
        me = bpy.data.meshes.new("a")
        m.b["x"].to_mesh(me)
        o = bpy.data.objects.new("a", me)
        bpy.context.collection.objects.link(o)
        r = o.modifiers.new("r", "REMESH")
        r.mode = "VOXEL"
        r.voxel_size = grain
        l = o.modifiers.new("l", "SMOOTH")
        l.iterations = 5
        l.factor = 0.5
        bpy.context.view_layer.update()
        e = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
        n = sum(len(p.vertices) - 2 for p in e.data.polygons)
        if n > tris:
            d = o.modifiers.new("d", "DECIMATE")
            d.ratio = tris / n
        bpy.context.view_layer.update()
        r2 = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        r2.transform(M)
        s.bm(k).from_mesh(r2)
        bpy.data.objects.remove(o)

    # Textes et décor de fête
    def texte(s, k, t, h, d, M=I, larg=None, gras=0):
        """Lettres en relief tournées vers -Z, de hauteur h et d'épaisseur d. larg : rétrécit si ça dépasse. gras : épaissit le trait."""
        cu = bpy.data.curves.new("t", "FONT")
        cu.body = t
        cu.font = POLICE
        cu.align_x = "CENTER"
        cu.align_y = "CENTER"
        cu.size = h
        cu.extrude = d / 2
        cu.fill_mode = "FRONT"  # le dos est contre le panneau : personne ne le voit
        cu.space_character = 1.16  # de la place pour le tube de couleur des enseignes
        cu.resolution_u = 2
        o = bpy.data.objects.new("t", cu)
        bpy.context.collection.objects.link(o)
        bpy.context.view_layer.update()
        w = o.dimensions.x  # sans le gras : deux textes l'un sur l'autre gardent la même taille
        cu.offset = gras
        bpy.context.view_layer.update()
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        f = min(1, larg / w) if larg else 1
        me.transform(M @ RY(pi) @ E(f))
        s.bm(k).from_mesh(me)
        bpy.data.objects.remove(o)
        bpy.data.curves.remove(cu)
        bpy.data.meshes.remove(me)

    def enseigne(s, t, w, h, k, cadre, M=I):
        """Panneau sombre, lettres blanches entourées d'un tube de couleur k, tour en couleur « cadre »."""
        s.boite("Sombre", w, h, 0.8, M, 0.4, 3)
        R = min(h * 0.32, 1.6)
        X, Y = w / 2, h / 2
        pts = []
        for cx, cy, a0 in ((X - R, Y - R, 0), (-X + R, Y - R, pi / 2), (-X + R, -Y + R, pi), (X - R, -Y + R, 1.5 * pi)):
            pts += [(cx + R * cos(a0 + i * pi / 10), cy + R * sin(a0 + i * pi / 10), -0.5) for i in range(6)]
        s.tube(cadre, pts, 0.2, M, 6, True)
        s.texte(k, t, h * 0.62, 0, M @ T(0, -h * 0.02, -0.46), w - 2.6, h * 0.05)
        s.texte("BlancN", t, h * 0.62, 0.35, M @ T(0, -h * 0.02, -0.6), w - 2.6)

    def ampoule(s, k, r, M=I):
        s.cyl("Sombre", r * 0.45, r * 0.7, M @ T(0, -r * 0.2, 0), 8)
        s.tour(k, [(0, -r * 2.5), (r * 0.6, -r * 2.3), (r, -r * 1.55), (r * 0.8, -r * 0.8), (r * 0.4, -r * 0.4)], M, 10)

    def guirlande(s, a, b, fl, n, r=0.36, fil="Sombre"):
        """n - 1 ampoules de a à b, sur un fil qui pend de fl."""
        a, b = V(a), V(b)

        def p(t):
            return a.lerp(b, t) - V((0, sin(t * pi) * fl, 0))

        s.tube(fil, [p(i / (n * 2)) for i in range(n * 2 + 1)], 0.07, seg=5)
        for i in range(1, n):
            s.ampoule("ChaudN", r, T(*p(i / n)))

    def auvent(s, w, y, z0, z1, k, M=I, chute=2.4):
        """Toile rayée bombée avec festons. z0 = devant."""
        n = max(4, round(w / 2.6))
        n += 1 - n % 2
        l = w / n
        m = 7

        def f(t):
            return z0 + (z1 - z0) * t, y - chute * (1 - t) ** 1.7

        for i in range(n):
            c = k if i % 2 == 0 else "Blanc"
            x0 = -w / 2 + i * l
            vs = []
            fs = []
            for j in range(m + 1):
                z, h = f(j / m)
                for x, e in ((x0, 0), (x0 + l / 2, 0.22), (x0 + l, 0)):
                    vs += [(x, h + e, z), (x, h + e - 0.22, z)]
            for j in range(m):
                a, b = j * 6, j * 6 + 6
                fs += [[a, a + 2, b + 2, b], [a + 2, a + 4, b + 4, b + 2]]
                fs += [[a + 3, a + 1, b + 1, b + 3], [a + 5, a + 3, b + 3, b + 5]]
                fs += [[a + 1, a, b, b + 1], [a + 4, a + 5, b + 5, b + 4]]
            fs += [[2, 0, 1, 3], [4, 2, 3, 5], [m * 6, m * 6 + 2, m * 6 + 3, m * 6 + 1], [m * 6 + 2, m * 6 + 4, m * 6 + 5, m * 6 + 3]]
            s.ajoute(c, vs, [q[::-1] for q in fs], M)
            z, h = f(0)
            feston = [(x0, 0.1), (x0 + l, 0.1)] + [(x0 + l / 2 + l / 2 * cos(a * pi / 8), -0.75 - l * 0.38 * sin(a * pi / 8)) for a in range(9)]
            s.extr(c, feston[::-1], 0.2, M @ T(0, h, z))
            if i % 2:
                s.ampoule("ChaudN", 0.27, M @ T(x0 + l / 2, h - 0.2, z + 0.9))


def touffe(m, M, k="Feuille2", t=1):
    """Quatre brins d'herbe pointus."""
    for a, x, h in ((0.3, -0.28, 0.75), (1.9, 0.05, 1.1), (3.6, 0.3, 0.85), (5.1, 0, 0.6)):
        R = M @ E(t) @ T(x, 0, 0.12 * cos(a * 3)) @ RY(a) @ RX(0.22)
        m.ajoute(k, [(-0.13, 0, 0.05), (0.13, 0, 0.05), (0, 0, -0.12), (0, h, 0)], [[0, 1, 3], [1, 2, 3], [2, 0, 3]], R)


def comptoir(m, w, k, y=3.4, d=2.4):
    """Comptoir à lattes, face à -Z : largeur, couleur, hauteur, profondeur."""
    m.boite(k, w, y - 0.3, d, T(0, (y - 0.3) / 2, 0), 0.2)
    n = round(w / 2.4)
    for i in range(n):
        m.boite("Blanc" if i % 2 else k, w / n - 0.2, y - 1, 0.3, T(-w / 2 + (i + 0.5) * w / n, (y - 0.3) / 2, -d / 2 - 0.05), 0.12)
    m.boite("Creme", w + 1.2, 0.45, d + 1.3, T(0, y + 0.12, 0), 0.2, 3)
    m.boite("Dore", w + 0.6, 0.2, 0.2, T(0, y - 0.3, -d / 2 - 0.3), 0.08, 1)
    m.boite("Dore", w + 0.4, 0.45, d + 0.5, T(0, 0.22, 0), 0.15)


# --- Ce que chaque lieu déclare ---
MODELES, VUES, LAMPES = {}, {}, []


def modele(f, nom=None):
    nom = nom or f.__name__
    assert nom not in MODELES, f"deux modèles s'appellent {nom}"
    MODELES[nom] = f
    return f


def vue(nom, oeil, cible, focale=24):
    """Une image d'aperçu. focale en mm : 24 = grand angle, 50 = portrait."""
    assert nom not in VUES, f"deux vues s'appellent {nom}"
    VUES[nom] = oeil, cible, focale


def lampe(x, y, z, couleur, puissance, taille=6):
    """Éclaire vers le bas, pour les aperçus. taille = 0 : de tous les côtés, comme un PointLight."""
    LAMPES.append((x, y, z, couleur, puissance, taille))


# --- Matières et maillages ---
MATIERES = {}
RAYONS = [  # 64 directions, réparties également tout autour
    V((math.sqrt(1 - y * y) * cos(a), y, math.sqrt(1 - y * y) * sin(a))) for a, y in [(i * 2.399963, 1 - (2 * i + 1) / 64) for i in range(64)]
]


def lineaire(hexa):
    return [((int(hexa[i : i + 2], 16) / 255 + 0.055) / 1.055) ** 2.4 if int(hexa[i : i + 2], 16) > 10 else 0 for i in (0, 2, 4)] + [1]


def materiau(hexa, neon):
    if (hexa, neon) in MATIERES:
        return MATIERES[hexa, neon]
    c = lineaire(hexa)
    x = bpy.data.materials.new(f"{hexa}{'_neon' if neon else ''}")
    x.use_nodes = True
    x.diffuse_color = c
    p = x.node_tree.nodes["Principled BSDF"].inputs
    p["Base Color"].default_value = c
    p["Roughness"].default_value = 0.45
    if hexa == COUL["Vitre"]:
        p["Alpha"].default_value = 0.14  # la seule matière qui laisse voir à travers : pareil dans InstallerModeles.luau
    if neon:
        p["Emission Color"].default_value = c
        p["Emission Strength"].default_value = ECLAT
    MATIERES[hexa, neon] = x
    return x


def style(k, var="FF7DBB"):
    neon = k.endswith("N")
    base = k[:-1] if neon else k
    return materiau(var if base == "Var" else COUL[base], neon)


def surfaces_ouvertes(b):
    """Les morceaux d'un maillage qui ont un bord (toit, herbe, rideau), en listes de faces. Une boîte n'en a pas."""
    vus = set()
    for depart in b.faces[:]:
        if depart not in vus:
            vus.add(depart)
            morceau = [depart]
            for f in morceau:  # la liste s'allonge pendant qu'on la lit
                for g in [g for e in f.edges for g in e.link_faces]:
                    if g not in vus:
                        vus.add(g)
                        morceau.append(g)
            if any(len(e.link_faces) == 1 for f in morceau for e in f.edges):
                yield morceau


def tourner(m):
    """Roblox ne dessine pas le dos des faces : une surface ouverte tournée du mauvais côté y serait un trou.
    On regarde d'où on la voit, sans le reste de la carte : de dos, on la retourne ; des deux côtés, elle reçoit un envers."""
    sommets, faces = [], []
    for b in m.b.values():
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-4)
        if not m.facettes:
            bmesh.ops.recalc_face_normals(b, faces=b.faces)
        bmesh.ops.triangulate(b, faces=b.faces)
        b.normal_update()
        b.verts.index_update()
        faces += [[len(sommets) + v.index for v in f.verts] for f in b.faces]
        sommets += [v.co.copy() for v in b.verts]
    if m.facettes:  # déjà tourné par la pièce : une couleur seule n'est qu'un bout du volume, elle paraîtrait ouverte
        return
    bas = min(v.y for v in sommets)
    if abs(bas) < 0.6:  # posé au sol : personne ne le verra par-dessous
        faces.append(range(len(sommets), len(sommets) + 4))
        sommets += [V((x, bas - 0.02, z)) for x, z in ((-99, -99), (-99, 99), (99, 99), (99, -99))]
    modele_entier = BVHTree.FromPolygons(sommets, faces)
    for b in m.b.values():
        plat = min(max(v.co[i] for v in b.verts) - min(v.co[i] for v in b.verts) for i in range(3)) < 0.01
        a_doubler, a_retourner = [], []
        for morceau in surfaces_ouvertes(b):
            libre, tout = [0, 0], [0, 0]  # rayons sans obstacle sur 3 studs (la place d'un œil), devant puis derrière
            hasard = random.Random(1)
            for f in hasard.choices(morceau, [f.calc_area() for f in morceau], k=24):
                u, w = sorted((hasard.random(), hasard.random()))
                point = f.verts[0].co * u + f.verts[1].co * (w - u) + f.verts[2].co * (1 - w)
                for rayon in RAYONS:
                    face = rayon.dot(f.normal)
                    dos = face < 0
                    tout[dos] += abs(face)
                    if modele_entier.ray_cast(point + f.normal * (-0.01 if dos else 0.01), rayon, 3)[0] is None:
                        libre[dos] += abs(face)
            devant, derriere = (libre[i] > 0.02 * tout[i] for i in (0, 1))
            if devant and derriere or plat:  # Roblox dessine mal un maillage sans épaisseur : l'envers lui en donne une
                a_doubler += morceau
            elif derriere:
                a_retourner += morceau
        bmesh.ops.reverse_faces(b, faces=a_retourner)
        envers = [f for f in bmesh.ops.duplicate(b, geom=a_doubler)["geom"] if isinstance(f, bmesh.types.BMFace)]
        bmesh.ops.reverse_faces(b, faces=envers)
        b.normal_update()
        for v in {v for f in envers for v in f.verts}:
            v.co += v.normal * 0.02


def essai_tourner():
    """Une soucoupe posée au sol se tourne vers le ciel ; un rideau, vu des deux côtés, reçoit un envers ; une boîte ne change pas."""
    soucoupe, rideau, boite = Modele(), Modele(), Modele()
    soucoupe.tour("x", [(0, 0), (2, 0.1)])
    rideau.ajoute("x", [(0, 2, 0), (1, 2, 0.3), (2, 2, 0), (0, 4, 0), (1, 4, 0.3), (2, 4, 0)], [(0, 1, 4, 3), (1, 2, 5, 4)])
    boite.boite("x", 1, 1, 1, T(0, 3, 0), 0)
    for dessin, attendu in ((soucoupe, 24), (rideau, 8), (boite, 12)):
        tourner(dessin)
        faces = dessin.b["x"].faces
        assert len(faces) == attendu, f"{len(faces)} triangles au lieu de {attendu}"
        assert dessin is not soucoupe or all(f.normal.y > 0 for f in faces), "la soucoupe regarde le sol"


def mailler(nom, m):
    """Change un Modele en maillages Blender : (couleur, maillage) pour chaque couleur."""
    tourner(m)
    for k, b in m.b.items():
        me = bpy.data.meshes.new(f"{nom}__{k}")
        b.to_mesh(me)
        b.free()
        me.transform(CC)
        me.polygons.foreach_set("use_smooth", [not m.facettes] * len(me.polygons))
        me.set_sharp_from_angle(angle=math.radians(38))
        me.materials.append(style(k))
        yield k, me


# --- Fabrication et export ---
def fabriquer(poses):
    """Dessine tous les modèles que la carte pose, chacun dans sa case. Rend { modèle: [(couleur, maillage)…] }."""
    absents = [nom for nom in poses["ordre"] if nom not in MODELES]
    assert not absents, f"posés par la carte, mais dessinés dans aucun fichier de blender/pieces : {absents}"
    random.seed(4)
    racine = bpy.context.scene.collection
    gabarits = {}
    for nom in poses["ordre"]:
        m = Modele()
        MODELES[nom](m)
        case = bpy.data.collections.new(nom)
        racine.children.link(case)
        gabarits[nom] = list(mailler(nom, m))
        for _, me in gabarits[nom]:
            assert len(me.polygons) <= 19500, f"{me.name} : {len(me.polygons)} triangles, Roblox en refuse plus de 20 000"
            o = bpy.data.objects.new(me.name, me)
            o.location = CC @ V(poses["origines"][nom])
            case.objects.link(o)
    # Trois cubes repères : l'installateur y lit l'échelle et l'orientation de l'import.
    for cle, place in (("A", (0, 0, 0)), ("B", (100, 0, 0)), ("C", (0, 0, 100))):
        b = bmesh.new()
        bmesh.ops.create_cube(b, size=2)
        me = bpy.data.meshes.new(f"Repere__{cle}")
        b.to_mesh(me)
        b.free()
        me.materials.append(materiau("FF0000", False))
        o = bpy.data.objects.new(me.name, me)
        o.location = CC @ V(place)
        racine.objects.link(o)
    return gabarits


def exporter():
    bpy.ops.export_scene.fbx(
        filepath=f"{ICI}/FeteForaine_modeles.fbx",
        object_types={"MESH"},
        apply_scale_options="FBX_SCALE_UNITS",  # 1 stud = 1 dans le fichier. Sinon tout arrive 100 fois trop grand dans Studio
        axis_forward="-Z",
        axis_up="Y",
        use_space_transform=True,
        bake_space_transform=True,
        mesh_smooth_type="OFF",
        add_leaf_bones=False,
        bake_anim=False,
    )
    bpy.ops.wm.save_as_mainfile(filepath=f"{ICI}/FeteForaine.blend", compress=True)


def boites():
    """Boîte de chaque pièce dans le repère Roblox, pour tester l'installateur."""
    r = {}
    for o in bpy.data.objects:
        if o.type == "MESH" and "__" in o.name:
            c = [CC.inverted() @ (o.matrix_world @ v.co) for v in o.data.vertices]
            r[o.name] = [[min(v[i] for v in c) for i in range(3)], [max(v[i] for v in c) for i in range(3)]]
    return r

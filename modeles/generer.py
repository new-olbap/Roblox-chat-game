"""Génère toutes les pièces 3D de la fête : .blend, .fbx et images.

    pip install bpy
    python modeles/generer.py                 # tout
    python modeles/generer.py banc table      # quelques pièces
    python modeles/generer.py --sans-image    # sans les rendus
    python modeles/generer.py --rapide        # images brouillon
    python modeles/generer.py ensemble        # seulement la vue d'ensemble

1 unité Blender = 1 stud. L'avant d'une pièce regarde vers -Y.
"""
import math
import random
import sys
from math import cos, pi, sin, tau
from pathlib import Path

import bpy  # avant bmesh : c'est lui qui le fournit
import bmesh
from mathutils import Matrix, Vector

ICI = Path(__file__).resolve().parent
MAX_TRIANGLES = 20_000

COULEURS = {
    "nuit": (46, 28, 92), "violet": (104, 62, 190), "lilas": (178, 142, 255), "rose": (255, 122, 190),
    "creme": (255, 238, 214), "jaune": (255, 202, 72), "cyan": (92, 214, 240), "blanc": (250, 246, 255),
    "bois": (196, 124, 88), "brun": (112, 62, 50), "gaufre": (236, 166, 82), "rouge": (240, 80, 104),
    "Rose": (255, 60, 172), "Jaune": (255, 214, 60), "Cyan": (40, 230, 255), "Violet": (160, 80, 255),
}
NEONS = ("Rose", "Jaune", "Cyan", "Violet")  # majuscule = néon, donc un maillage à part
NOMS = list(COULEURS)


# --- Formes de base -------------------------------------------------------

def pave(x, y, z, r=0.2, seg=2):
    """Boîte arrondie, posée sur z=0."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((0, 0, z / 2)) @ Matrix.Diagonal((x, y, z, 1)))
    if r:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(r, x * .49, y * .49, z * .49), segments=seg,
                        profile=.5, affect="EDGES")
    return bm


def tour(profil, seg=24, a0=0, a1=tau, ferme=False):
    """Fait tourner un profil [(rayon, z)] autour de Z. ferme=True relie la fin du profil au début.

    Sans ferme, la matière est du côté de l'axe : c'est ce qui décide du sens des faces."""
    bord = profil if ferme else [*profil, (0, profil[-1][1]), (0, profil[0][1])]
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(bord, bord[1:] + bord[:1])) < 0:
        profil = profil[::-1]
    bm = bmesh.new()
    complet = abs(a1 - a0 - tau) < 1e-6
    rangs = [[bm.verts.new((r * cos(a), r * sin(a), z)) for r, z in profil]
             for a in (a0 + (a1 - a0) * i / seg for i in range(seg if complet else seg + 1))]
    n = len(profil)
    for i in range(seg):
        A, B = rangs[i], rangs[(i + 1) % len(rangs)]
        for j in range(n if ferme else n - 1):
            k = (j + 1) % n
            bm.faces.new((A[j], B[j], B[k], A[k]))
    if ferme and not complet:
        bm.faces.new(rangs[0])
        bm.faces.new(rangs[-1][::-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    return bm


def cylindre(r, h, seg=20, b=0.12, r2=None):
    r2 = r if r2 is None else r2
    b = min(b, h * .45, r * .9, r2 * .9)
    return tour([(0, 0), (r - b, 0), (r, b), (r2, h - b), (r2 - b, h), (0, h)], seg)


def boule(rx, ry=None, rz=None, detail=2):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1,
                               matrix=Matrix.Diagonal((rx, ry or rx, rz or rx, 1)))
    return bm


def tube(pts, r, n=8, ferme=False):
    pts = [Vector(p) for p in pts]
    bm, rangs, N = bmesh.new(), [], len(pts)
    normale = None
    for i, p in enumerate(pts):
        suiv = pts[(i + 1) % N] if ferme or i < N - 1 else p
        prec = pts[i - 1] if ferme or i else p
        t = (suiv - prec).normalized()
        if normale is None:
            normale = t.orthogonal().normalized()
        normale = (normale - t * normale.dot(t)).normalized()
        cote = t.cross(normale)
        rangs.append([bm.verts.new(p + r * (cos(tau * k / n) * normale + sin(tau * k / n) * cote)) for k in range(n)])
    for i in range(N if ferme else N - 1):
        A, B = rangs[i], rangs[(i + 1) % N]
        for k in range(n):
            bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    if not ferme:
        bm.faces.new(rangs[0][::-1])
        bm.faces.new(rangs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm


def cercle(R, seg=32, plan="xy", z=0):
    return [(R * cos(tau * i / seg), R * sin(tau * i / seg), z) if plan == "xy"
            else (R * cos(tau * i / seg), z, R * sin(tau * i / seg)) for i in range(seg)]


def plaque(contour, ep, b=0.1):
    """Extrude un contour 2D (x, z), centré sur y=0, avec des bords adoucis."""
    bm = bmesh.new()
    face = bm.faces.new([bm.verts.new((x, -ep / 2, z)) for x, z in contour])
    bas = bmesh.ops.extrude_face_region(bm, geom=[face])
    bmesh.ops.translate(bm, vec=(0, ep, 0), verts=[v for v in bas["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if b:
        bords = [e for e in bm.edges if abs(e.verts[0].co.y - e.verts[1].co.y) < 1e-6]
        bmesh.ops.bevel(bm, geom=bords, offset=min(b, ep * .4), segments=1, affect="EDGES")
    return bm


def c_etoile(R, r=None, n=5):
    r = r or R * .55
    return [((R if i % 2 == 0 else r) * sin(pi * i / n), (R if i % 2 == 0 else r) * cos(pi * i / n)) for i in range(2 * n)]


def c_bulle(rx, rz, seg=28, queue=True):
    """Bulle de dialogue, la signature du jeu : ovale carré + pointe en bas à gauche."""
    pts = []
    for i in range(seg):
        a = -pi / 2 + tau * (i + .5) / seg
        c, s = cos(a), sin(a)
        pts.append((rx * math.copysign(abs(c) ** .75, c), rz * math.copysign(abs(s) ** .75, s)))
    if queue:
        garde = [p for p in pts if not (p[1] < 0 and -.62 * rx < p[0] < -.12 * rx)]
        # le contour tourne en sens direct depuis le bas : la pointe s'insère après le dernier point bas-gauche
        i = next(k for k, p in enumerate(garde) if p[0] < 0 and p[1] < 0 and p[0] <= -.62 * rx)
        fin = [(-.12 * rx, -rz * .99)]
        return garde[:i] + garde[i:] + [(-.58 * rx, -rz * .9), (-.72 * rx, -rz * 1.5)] + fin
    return pts


def c_rect(x, z, r, seg=4):
    pts = []
    for cx, cz, a0 in ((x / 2 - r, z / 2 - r, 0), (-x / 2 + r, z / 2 - r, pi / 2),
                       (-x / 2 + r, -z / 2 + r, pi), (x / 2 - r, -z / 2 + r, 1.5 * pi)):
        pts += [(cx + r * cos(a0 + pi / 2 * i / seg), cz + r * sin(a0 + pi / 2 * i / seg)) for i in range(seg + 1)]
    return pts


def texte(mot, taille, ep=0.3):
    """Texte centré sur l'origine, lisible depuis -Y."""
    cu = bpy.data.curves.new("t", "FONT")
    # le « l » minuscule est une barre simple ; le « I » de cette police se lit comme un Z de loin
    cu.body, cu.size, cu.extrude, cu.resolution_u = mot.replace("I", "l"), taille, ep / 2, 2
    cu.align_x, cu.align_y = "CENTER", "CENTER"
    cu.font = bpy.data.fonts.load(str(ICI / "police/LilitaOne-Regular.ttf"), check_existing=True)
    ob = bpy.data.objects.new("t", cu)
    bpy.context.scene.collection.objects.link(ob)
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bm = bmesh.new()
    bm.from_mesh(me)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    zs, xs = [v.co.y for v in bm.verts], [v.co.x for v in bm.verts]
    bmesh.ops.translate(bm, vec=(-(min(xs) + max(xs)) / 2, -(min(zs) + max(zs)) / 2, 0), verts=bm.verts[:])
    bm.transform(Matrix.Rotation(pi / 2, 4, "X"))
    return bm


# --- Assemblage d'une pièce -------------------------------------------------

def T(x=0, y=0, z=0, rx=0, ry=0, rz=0, e=1):
    """Position en studs, rotations en degrés, échelle."""
    R = Matrix.Rotation
    return (Matrix.Translation((x, y, z)) @ R(math.radians(rz), 4, "Z") @ R(math.radians(ry), 4, "Y")
            @ R(math.radians(rx), 4, "X") @ Matrix.Scale(e, 4))


class Piece:
    """Regroupe les formes par partie mobile, puis par néon : peu de maillages, donc fluide sur téléphone."""

    def __init__(self, nom):
        self.nom, self.maillages, self.pivots = nom, {}, {}

    def pivot(self, partie, x=0, y=0, z=0):
        self.pivots[partie] = Vector((x, y, z))

    def __call__(self, bm, couleur, M=Matrix(), partie="Corps"):
        bm.transform(M)
        if all(e.is_manifold for e in bm.edges):
            assert bm.calc_volume(signed=True) > 0, f"{self.nom} : faces à l'envers"
        for ancien in list(bm.loops.layers.uv):  # le texte arrive avec ses propres UV
            bm.loops.layers.uv.remove(ancien)
        uv = bm.loops.layers.uv.new("UVMap")
        i = NOMS.index(couleur)
        centre = ((i % 4 + .5) / 4, (i // 4 + .5) / 4)
        for f in bm.faces:
            f.smooth = True
            for l in f.loops:
                l[uv].uv = centre
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < math.radians(42)
        cle = (partie, couleur if couleur in NEONS else None)
        cible = self.maillages.setdefault(cle, bmesh.new())
        me = bpy.data.meshes.new("tmp")
        bm.to_mesh(me)
        cible.from_mesh(me)
        bpy.data.meshes.remove(me)
        bm.free()

    def finir(self):
        coll = bpy.data.collections.new(self.nom)
        total = 0
        for (partie, neon), bm in self.maillages.items():
            pivot = self.pivots.get(partie, Vector())
            bmesh.ops.translate(bm, vec=-pivot, verts=bm.verts[:])
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
            total += len(bm.faces)
            nom = f"{self.nom}_{partie}" + (f"_Neon_{neon}" if neon else "")
            me = bpy.data.meshes.new(nom)
            bm.to_mesh(me)
            bm.free()
            me.materials.append(materiau(neon))
            ob = bpy.data.objects.new(nom, me)
            ob.location = pivot
            coll.objects.link(ob)
        assert total < MAX_TRIANGLES, f"{self.nom} : {total} triangles"
        self.maillages = {}
        coll["triangles"] = total
        return coll


def palette():
    im = bpy.data.images.get("palette.png")
    if im:
        return im
    chemin, cote, case = ICI / "palette.png", 64, 16
    im = bpy.data.images.new("palette.png", cote, cote)
    px = []
    for y in range(cote):
        for x in range(cote):
            r, g, b = COULEURS[NOMS[y // case * 4 + x // case]]
            px += (r / 255, g / 255, b / 255, 1)
    im.pixels = px
    im.filepath_raw, im.file_format = str(chemin), "PNG"
    im.save()
    im.pack()
    return im


def materiau(neon):
    nom = f"Neon_{neon}" if neon else "Palette"
    if nom in bpy.data.materials:
        return bpy.data.materials[nom]
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    arbre = m.node_tree
    bsdf = next(n for n in arbre.nodes if n.type == "BSDF_PRINCIPLED")
    tex = arbre.nodes.new("ShaderNodeTexImage")
    tex.image, tex.interpolation = palette(), "Closest"
    arbre.links.new(tex.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = .55
    if neon:
        arbre.links.new(tex.outputs[0], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 2.2
    return m


# --- Éléments partagés ------------------------------------------------------

def auvent(p, largeur, y0, z0, y1, z1, c1, c2, n=9, partie="Corps"):
    """Toile rayée bombée, avec des festons ronds à l'avant (y1)."""
    l = largeur / n
    for i in range(n):
        x, c = -largeur / 2 + l * (i + .5), (c1, c2)[i % 2]
        prof = []
        for k in range(6):
            t = k / 5
            prof.append((y0 + (y1 - y0) * t, z0 + (z1 - z0) * t ** 1.8))
        contour = prof + [(y, z - .25) for y, z in prof[::-1]]
        p(plaque(contour, l, 0), c, T(x, 0, 0, rz=90), partie)
        feston = [(-l / 2, 0)] + [(l / 2 * cos(a), l * .55 * sin(a)) for a in (pi + pi * k / 6 for k in range(1, 6))] + [(l / 2, 0)]
        p(plaque(feston, .25, 0), c, T(x, y1 + .12, z1), partie)


def ampoules(p, pts, couleurs=("Jaune",), r=.28, partie="Corps", detail=2):
    for i, pt in enumerate(pts):
        p(boule(r, detail=detail), couleurs[i % len(couleurs)], T(*pt), partie)


def enseigne(p, mot, x, y, z, taille, fond="nuit", neon="Rose", lettres="Jaune", partie="Corps"):
    """Bulle de dialogue lumineuse qui porte le nom du lieu."""
    bm = texte(mot, taille, .35)
    demi = max(v.co.x for v in bm.verts) + taille * .55
    haut = taille * .8
    p(plaque(c_bulle(demi + .35, haut + .35), .5), neon, T(x, y + .3, z), partie)
    p(plaque(c_bulle(demi, haut), 1), fond, T(x, y + .2, z), partie)
    p(bm, lettres, T(x, y - .4, z), partie)


def mouton(p, laine, M=Matrix(), partie="Corps", selles=False):
    """Le « Bavard », petit mouton-nuage original : monture du carrousel et peluche."""
    def a(bm, c, m):
        p(bm, c, M @ m, partie)
    a(boule(2.7, 1.45, 1.4), laine, T(0, 0, 3))
    for x, y, z, r in ((-2.1, 0, 3.4, 1.15), (-1.5, .8, 2.7, 1.1), (-1.5, -.8, 2.7, 1.1), (0, .9, 2.5, 1.1),
                       (0, -.9, 2.5, 1.1), (1.5, .8, 2.7, 1.1), (1.5, -.8, 2.7, 1.1), (2, 0, 3.8, 1.1), (-3, 0, 3.5, .6)):
        a(boule(r), laine, T(x, y, z))
    a(boule(1.05, .95, 1.1, 3), "nuit", T(3.1, 0, 4.5))
    for x, y, z, r in ((2.7, 0, 5.5, .75), (2.5, .6, 5.2, .6), (2.5, -.6, 5.2, .6)):
        a(boule(r), laine, T(x, y, z))
    for s in (-1, 1):
        a(boule(.22, .75, .35), "nuit", T(2.75, s * 1.25, 4.8, rx=-s * 25))
        a(boule(.2, .27, .34, 1), "blanc", T(3.95, s * .42, 4.72))
        a(boule(.12, .14, .18, 1), "nuit", T(4.12, s * .4, 4.7))
        a(boule(.12, .2, .13, 1), "rose", T(3.98, s * .62, 4.25))
        for x in (-1.4, 1.4):
            a(cylindre(.42, 1.7, 8, r2=.36), "nuit", T(x, s * .75, .2))
    if selles:
        for x in (-1, .75):
            a(pave(1.55, 2.3, .4, .18, 1), "creme", T(x, 0, 4.15))
            a(pave(.35, 2.1, 1.1, .16, 1), "creme", T(x - .75, 0, 4.2, ry=-8))


# --- Pièces -----------------------------------------------------------------

def sol_place(p):
    p(tour([(0, 0), (40, 0), (40.4, .15), (40.4, .5), (40, .6), (39, .6), (39, .5), (0, .5)], 64), "nuit")
    rayons = (5.4, 11.2, 17, 22.8, 28.6, 34.4, 38.6)
    for k, (r0, r1) in enumerate(zip(rayons, rayons[1:])):
        n = 8 * (k + 2)
        for i in range(n):
            jeu = .18 / r0
            a0, a1 = tau * i / n + jeu, tau * (i + 1) / n - jeu
            c = ("violet", "lilas", "violet", "nuit")[(i + k) % 4]
            p(tour([(r0 + .18, .5), (r0 + .18, .62), (r1 - .18, .62), (r1 - .18, .5)], 2, a0, a1), c)
    p(tour([(38.75, .5), (38.75, .75), (39.2, .75), (39.2, .5)], 64), "Rose")
    p(tour([(5, .5), (5, .7), (5.35, .7), (5.35, .5)], 40), "Cyan")


def banc(p):
    """Un arc du cercle de discussion : rayon 14 studs, 3 places. Six bancs font le tour."""
    d = math.radians(19)
    a0, a1 = pi / 2 - d, pi / 2 + d
    centre = T(0, -14)  # le centre du cercle est devant le banc
    def arc(r0, r1, z0, z1, b=.2):
        return tour([(r0 + b, z0), (r1 - b, z0), (r1, z0 + b), (r1, z1 - b), (r1 - b, z1), (r0 + b, z1), (r0, z1 - b), (r0, z0 + b)],
                    12, a0, a1, True)
    p(arc(12.9, 15.3, 1.7, 2.2), "rose", centre)
    p(arc(15.1, 15.6, 2.7, 4.7), "rose", centre)
    p(arc(15.0, 15.7, 4.7, 5.1), "creme", centre)
    p(arc(13.3, 15.1, 1.35, 1.75, .1), "violet", centre)
    p(tube([(12.95 * cos(a), 12.95 * sin(a), 1.5) for a in (a0 + (a1 - a0) * i / 12 for i in range(13))], .13, 6), "Cyan", centre)
    for a in (-15, 0, 15):
        m = centre @ T(rz=a)
        p(pave(.7, 2, 1.5, .2), "violet", m @ T(0, 14.2, 0))
        p(pave(.45, .4, 3.2, .15), "violet", m @ T(0, 15.55, 1.2))
    for s in (-1, 1):
        m = centre @ T(rz=s * 19)
        p(boule(.62), "creme", m @ T(0, 13.2, 2.95))
        p(tube([(0, 13.2, 1.9), (0, 13.2, 2.9)], .28, 8), "creme", m)
        p(tube([(0, 13.2, 2.95), (0, 15.3, 3.1)], .28, 8), "creme", m)


def table(p):
    p(cylindre(1.7, .35, 24), "violet")
    p(cylindre(.45, 2.7, 14, r2=.35), "violet", T(z=.2))
    p(cylindre(2.9, .4, 32, .15), "creme", T(z=2.8))
    p(tube(cercle(2.9, 32, z=3), .13, 6, True), "Rose")
    for i, c in enumerate(("cyan", "rose", "jaune", "lilas")):
        m = T(rz=45 + 90 * i)
        p(cylindre(.85, .3, 18), "violet", m @ T(4.3))
        p(cylindre(.28, 1.6, 10), "violet", m @ T(4.3, 0, .2))
        p(tour([(0, 1.6), (1, 1.6), (1.15, 1.8), (1.1, 2.1), (.9, 2.25), (0, 2.3)], 20), c, m @ T(4.3))
    # lampe en forme de bulle, au centre
    p(cylindre(.55, .25, 14), "nuit", T(z=3.2))
    p(plaque(c_bulle(.95, .7, 20), .5, .15), "Jaune", T(0, 0, 4.5))


def porte_voix(p):
    """Petite scène du centre : on monte et on parle dans le mégaphone géant."""
    p(tour([(0, 0), (5, 0), (5, .7), (4.8, .9), (0, .9)], 40), "violet")
    p(tour([(0, .9), (3.7, .9), (3.7, 1.7), (3.5, 1.9), (0, 1.9)], 40), "lilas")
    p(tube(cercle(4.95, 40, z=.85), .14, 6, True), "Rose")
    p(tube(cercle(3.65, 40, z=1.85), .14, 6, True), "Cyan")
    p(plaque(c_etoile(2.2), .12, 0), "jaune", T(0, 0, 1.92, rx=90))
    p(cylindre(1, .3, 18), "nuit", T(0, 1.2, 1.9))
    p(cylindre(.32, 4.6, 12), "nuit", T(0, 1.2, 2))
    p(boule(.6), "jaune", T(0, 1.2, 6.6))
    m = T(0, 1.2, 7.4, rx=10) @ T(rx=90)  # l'axe du pavillon part vers l'avant
    m = m @ T(z=.7)
    p(tour([(0, -1.4), (.7, -1.4), (.85, -1.2), (.85, -.4), (.6, -.3), (.8, 0), (1, 1), (1.5, 2.2), (2.4, 3.2), (3.1, 3.7),
            (3.25, 3.75), (3.15, 3.9), (2.3, 3.4), (1.3, 2.4), (.6, .9), (0, .8)], 32), "rose", m)
    p(tube(cercle(3.2, 32, z=3.72), .22, 6, True), "Jaune", m)
    p(tour([(.86, -1.2), (1.02, -1.1), (1.02, -.6), (.86, -.5)], 24), "creme", m)
    for i, (r, c) in enumerate(((1.1, "Cyan"), (1.9, "Cyan"), (2.7, "Cyan"))):  # ondes sonores
        arc = [(r * cos(a), 0, r * sin(a)) for a in (pi * .22 + pi * .56 * k / 10 for k in range(11))]
        p(tube(arc, .16, 6), c, T(0, 1.4, 9.2 + i * .1))


def guirlande(p):
    """Un mât et le fil jusqu'au mât suivant (26 studs vers +X)."""
    p(cylindre(1.3, .6, 20), "violet")
    p(cylindre(.42, 15, 12, r2=.3), "lilas", T(z=.4))
    for z in (4, 8, 12):
        p(tour([(.3, z), (.5, z + .1), (.5, z + .5), (.3, z + .6)], 12), "creme")
    p(boule(.8, detail=3), "Jaune", T(z=15.9))
    L = 26
    fil = [(L * t, 0, 15 - 3.4 * 4 * t * (1 - t)) for t in (i / 24 for i in range(25))]
    p(tube(fil, .09, 5), "nuit")
    for i, (x, y, z) in enumerate(fil[1:-1:2]):
        c = NEONS[i % 4]
        p(cylindre(.18, .35, 8, .04), "nuit", T(x, y, z - .38))
        p(boule(.42, .42, .52), c, T(x, y, z - .8))


def grande_roue(p):
    H, R, n = 35, 24, 10
    p(pave(36, 20, .8, .35), "violet")
    p(tube([(x, y, .8) for x, y in ((-17.7, -9.7), (17.7, -9.7), (17.7, 9.7), (-17.7, 9.7))], .16, 6, True), "Rose")
    p(pave(10, 3, .4, .15), "lilas", T(0, -11.2))
    for s in (-1, 1):
        for x in (-1, 1):
            p(tube([(x * 14, s * 8, .6), (0, s * 6, H)], .75, 10), "lilas")
            p(cylindre(1.5, 1, 16, .25), "nuit", T(x * 14, s * 8, .7))
        p(tube([(-8.4, s * 7.2, 14.4), (8.4, s * 7.2, 14.4)], .4, 8), "lilas")
        ampoules(p, [(x * (14 - 14 * t), s * (8.75 - 2 * t), .6 + (H - .6) * t) for x in (-1, 1) for t in (.12, .24, .36, .48, .6, .72)],
                 ("Jaune", "Cyan"), .4, detail=1)
    p(cylindre(1.5, 13.4, 18, .3), "nuit", T(0, 6.7, H, rx=90))
    # Moyeu : la grande bulle « … » de quelqu'un qui est en train de parler
    p(plaque(c_bulle(7.1, 5.5, 36), .7, .2), "Rose", T(0, -7.1, H))
    p(plaque(c_bulle(6.4, 4.8, 36), .9, .25), "nuit", T(0, -7.4, H))
    for x, c in ((-3.1, "Cyan"), (0, "Jaune"), (3.1, "Cyan")):
        p(boule(1.05, .5, 1.05, 3), c, T(x, -7.9, H))

    p.pivot("Roue", 0, 0, H)
    for s in (-1, 1):
        y = s * 4.5
        p(tube([(x, yy, z + H) for x, yy, z in cercle(R, 60, "xz", y)], .42, 6, True), "creme", partie="Roue")
        p(tube([(x, yy, z + H) for x, yy, z in cercle(R - 3, 50, "xz", y)], .22, 5, True), "Violet", partie="Roue")
        p(tube([(x, yy, z + H) for x, yy, z in cercle(R + .1, 60, "xz", y + s * .45)], .2, 5, True), "Cyan", partie="Roue")
        p(cylindre(2.3, .8, 20, .2), "jaune", T(0, y + .4, H, rx=90), "Roue")
        for i in range(n):
            a = tau * i / n
            p(tube([(1.6 * cos(a), y, H + 1.6 * sin(a)), (R * cos(a), y, H + R * sin(a))], .28, 6), "creme", partie="Roue")
            b = a + pi / n
            ampoules(p, [(r * cos(b), y + s * .1, H + r * sin(b)) for r in (R - 1.5,)], (("Rose", "Jaune")[i % 2],), .6, "Roue", 2)

    for i in range(n):
        a, nom, c = tau * i / n + pi / 2, f"Cabine{i + 1:02}", ("rose", "cyan", "jaune", "lilas", "blanc")[i % 5]
        x, z = R * cos(a), H + R * sin(a)
        p.pivot(nom, x, 0, z)
        m = T(x, 0, z)
        p(tube([(0, -4.4, 0), (0, 4.4, 0)], .3, 8), "nuit", m, nom)
        p(tour([(0, -.3), (1.2, -.45), (2.6, -.95), (3.5, -1.7), (3.6, -2), (3.3, -2), (0, -1.5)], 20), c, m, nom)
        p(tour([(0, -8.3), (1.6, -8.15), (2.7, -7.5), (3.3, -6.5), (3.4, -5.3), (3.5, -5.1), (3.2, -5), (3.05, -5.3), (2.9, -6.6), (2.6, -7.2), (0, -7.4)], 20), c, m, nom)
        p(tour([(3, -5.9), (1.7, -5.9), (1.6, -6.05), (1.6, -7.35)], 20, ferme=True), "creme", m, nom)
        p(tube(cercle(3.42, 20, z=-5), .15, 5, True), NEONS[i % 4], m, nom)
        for k in range(4):
            b = tau * (k + .5) / 4
            p(tube([(3.2 * cos(b), 3.2 * sin(b), -5.1), (3.2 * cos(b), 3.2 * sin(b), -1.8)], .14, 6), "blanc", m, nom)
        # pointe de bulle sous la cabine
        p(tour([(0, 0), (.95, 0), (.5, -.9), (0, -1.7)], 10), c, m @ T(-1.5, 0, -7.7, ry=22), nom)


def carrousel(p):
    p(tour([(0, 0), (14.2, 0), (14.2, .5), (14, .7), (0, .7)], 48), "nuit")
    p(tube(cercle(14.1, 48, z=.68), .16, 6, True), "Cyan")
    q = "Plateau"
    p.pivot(q, 0, 0, .7)
    for i in range(12):
        p(tour([(0, .72), (0, 1.3), (12.9, 1.3), (13.1, 1.2), (13.1, .72)], 4, tau * i / 12, tau * (i + 1) / 12), ("violet", "lilas")[i % 2], partie=q)
    p(tour([(3.4, 1.3), (3.4, 1.9), (2.8, 2.3), (2.8, 11.6), (3.5, 12.4)], 24), "creme", partie=q)
    for i in range(8):
        a = 45 * i
        p(plaque(c_rect(1.5, 6, .7), .3), ("rose", "cyan")[i % 2], T(rz=a) @ T(0, -2.8, 6.8), q)
        p(plaque(c_etoile(.55), .2, 0), "Jaune", T(rz=a) @ T(0, -3, 7.6), q)
    for i in range(16):
        toit = [(0, 18.4), (2.5, 17), (6.5, 15.2), (11, 14), (14.2, 13.4), (14.2, 12.9), (6, 13.6), (0, 13.6)]
        p(tour(toit, 2, tau * i / 16, tau * (i + 1) / 16), ("rose", "creme")[i % 2], partie=q)
        a = tau * (i + .5) / 16
        l = 2 * 14.2 * sin(pi / 16)
        feston = [(-l / 2, 0)] + [(l / 2 * cos(b), 1.5 * sin(b)) for b in (pi + pi * k / 6 for k in range(1, 6))] + [(l / 2, 0)]
        p(plaque(feston, .25, 0), ("creme", "rose")[i % 2], T(rz=math.degrees(a) + 90) @ T(0, -13.95, 13), q)
    p(tube(cercle(14.25, 48, z=13.3), .18, 6, True), "Rose", partie=q)
    ampoules(p, [(14.35 * cos(tau * i / 16), 14.35 * sin(tau * i / 16), 13.3) for i in range(16)], ("Jaune",), .38, q)
    p(plaque(c_bulle(2.3, 1.75), .8, .15), "Rose", T(0, 0, 20.6), q)
    p(plaque(c_bulle(1.9, 1.35), 1, .15), "nuit", T(0, 0, 20.6), q)
    for x in (-.9, 0, .9):
        for s in (-1, 1):
            p(boule(.3), "Jaune", T(x, s * .55, 20.6), q)
    for i, c in enumerate(("rose", "cyan", "jaune", "blanc", "lilas", "creme")):
        nom, h = f"Monture{i + 1}", (1.9, 3.1)[i % 2]
        m = T(rz=60 * i) @ T(0, -9.2, h)
        x, y, z = m.translation
        p.pivot(nom, x, y, z)
        mouton(p, c, m, nom, selles=True)
        # la barre va du sol au toit ; elle coulisse avec la monture
        p(tube([(-.15, 0, 1.25 - h), (-.15, 0, 14 - h)], .17, 8), "jaune", m, nom)


def stand_tir(p):
    L = 30
    p(pave(L, 15, .6, .25), "violet", T(0, 1))
    p(pave(L, .8, 13, .3), "nuit", T(0, 8, .4))
    for s in (-1, 1):
        p(pave(.8, 10, 13, .3), "violet", T(s * (L / 2 - .4), 3.4, .4))
        p(pave(1, 1, 13, .35), "creme", T(s * (L / 2 - .5), -5.6, .4))
    p(pave(L - 1, 2.4, 3, .4), "rose", T(0, -3.2, .5))
    p(pave(L - .4, 3, .45, .2), "creme", T(0, -3.2, 3.4))
    p(tube([(-L / 2 + .6, -4.75, 3.55), (L / 2 - .6, -4.75, 3.55)], .15, 6), "Cyan")
    auvent(p, L + 1, 8.5, 15.2, -7.4, 12.4, "rose", "creme", 13)
    ampoules(p, [(x, -7.7, 12.6) for x in range(-14, 15, 4)], ("Jaune", "Cyan"), .34)
    for i in range(4):
        x, c = -10.5 + 7 * i, NEONS[i]
        p(plaque(c_rect(2.2, 1.7, .5), .25), "nuit", T(x, -4.5, 2))
        p(texte(str(i + 1), 1.7, .3), c, T(x, -4.65, 2))
        p(tour([(0, .6), (1.7, .6), (1.7, .72), (0, .72)], 24), "lilas", T(x, -5.3 + .4))
        if i:
            p(pave(.4, 2.6, 1.5, .18), "violet", T(x - 3.5, -3.2, 3.7))
        blaster(p, T(x, -3.1, 4.15, rz=90, ry=0), c, f"Blaster{i + 1}")
    for r, (z, y) in enumerate(((4.2, 4.2), (7, 5.6), (9.8, 7))):
        p(pave(L - 2, 1, .4, .15), "lilas", T(0, y + .2, z - .5))
        for k in range(8):
            x = -12.25 + 3.5 * k
            nom = f"Cible{r * 8 + k + 1:02}"
            p.pivot(nom, x, y, z - .1)
            m = T(x, y, z + .9)
            if (k + r) % 2:
                p(plaque(c_bulle(1.15, .8, 20), .3, .08), ("cyan", "rose", "jaune")[r], m, nom)
                for dx in (-.5, 0, .5):
                    p(boule(.17, .12, .17, 1), "nuit", m @ T(dx, -.18, 0), nom)
            else:
                for q, (ray, c) in enumerate(((1.05, "blanc"), (.75, "rouge"), (.4, "blanc"))):
                    p(cylindre(ray, .24, 18, .05), c, m @ T(0, .12 - q * .09, 0, rx=90), nom)
    enseigne(p, "TIR", 0, -6.6, 17.6, 3.4, neon="Cyan")
    for s in (-1, 1):
        p(plaque(c_etoile(1.5), .5), "Rose", T(s * 9, -6.4, 16.4, ry=s * 12))
        p(tube([(s * 2.5, -5.8, 13), (s * 2.5, -6, 15.6)], .25, 6), "violet")
        p(tube([(s * 9, -5.8, 12.9), (s * 9, -6.3, 15.6)], .2, 6), "violet")


def blaster(p, m, neon, partie):
    """Pistolet à bouchon de foire, tout rond : clairement un jouet."""
    x, y, z = m.translation
    p.pivot(partie, x, y, z)
    a = m @ T(z=1.1)
    p(boule(1.15, .5, .55), "cyan", a, partie)
    p(cylindre(.33, 1.6, 12, .08), "jaune", a @ T(.6, 0, .1, ry=90), partie)
    p(tour([(.3, 0), (.62, .5), (.55, .6), (.2, .45)], 14), neon, a @ T(1.9, 0, .1, ry=90), partie)
    p(boule(.27), "rouge", a @ T(2.3, 0, .1), partie)
    p(pave(.55, .45, 1.2, .2), "rose", a @ T(-.75, 0, -1.15, ry=15), partie)
    p(boule(.3, .22, .3), neon, a @ T(-.1, 0, .6), partie)


def comptoir_lots(p):
    L = 22
    p(pave(L, 12, .6, .25), "violet", T(0, 1))
    p(pave(L, .8, 12, .3), "nuit", T(0, 6.4, .4))
    for s in (-1, 1):
        p(pave(.9, 8.5, 12, .35), "violet", T(s * (L / 2 - .45), 2.2, .4))
    # comptoir bombé vers le client
    p(tour([(0, .5), (9.4, .5), (9.6, .8), (9.4, 3.3), (0, 3.3)], 24, pi, tau), "cyan", Matrix.Translation((0, -1.4, 0)) @ Matrix.Diagonal((1, .42, 1, 1)))
    p(tour([(0, 3.3), (10, 3.3), (10.2, 3.5), (10, 3.75), (0, 3.75)], 24, pi, tau), "creme", Matrix.Translation((0, -1.4, 0)) @ Matrix.Diagonal((1, .42, 1, 1)))
    p(pave(19.4, 1, 3.2, .2), "cyan", T(0, -1.1, .5))
    p(pave(20.2, 1.2, .45, .2), "creme", T(0, -1, 3.3))
    p(tube([(10.2 * cos(a), -1.4 + 4.3 * sin(a), 3.5) for a in (pi + pi * i / 24 for i in range(25))], .14, 6), "Rose")
    auvent(p, L + 1, 6.8, 13.8, -5.4, 11.3, "violet", "jaune", 11)
    ampoules(p, [(x, -5.7, 11.5) for x in range(-10, 11, 4)], ("Rose", "Jaune"), .34)
    for z in (4.4, 7.8):
        p(pave(L - 2, 2.4, .4, .15), "bois", T(0, 5, z))
        p(tube([(-9.8, 3.75, z + .2), (9.8, 3.75, z + .2)], .1, 5), "Cyan")
    for x, c in ((-7.6, "rose"), (-3.8, "cyan"), (3.8, "jaune"), (7.6, "blanc")):
        mouton(p, c, T(x, 4.7, 8.1, rz=-90, e=.36))
    p(plaque(c_etoile(1.25), .5, .15), "jaune", T(0, 4.6, 9.3))
    p(texte("VIP", .8, .2), "nuit", T(0, 4.25, 9.25))
    for x, c, r in ((-7.8, "rouge", "jaune"), (-4.6, "lilas", "rose"), (4.6, "jaune", "violet"), (7.8, "cyan", "rose")):
        p(pave(1.8, 1.6, 1.7, .15), c, T(x, 4.7, 4.8))
        p(pave(.4, 1.68, 1.76, .05), r, T(x, 4.7, 4.78))
        for s in (-1, 1):
            p(boule(.42, .2, .26), r, T(x + s * .36, 4.7, 6.7, ry=-s * 25))
    # chapeau, lunettes-étoiles et couronne : les accessoires à gagner
    p(cylindre(1.2, .2, 20, .08), "nuit", T(-1.5, 4.7, 4.8))
    p(cylindre(.75, 1.3, 18, .1, .85), "nuit", T(-1.5, 4.7, 4.9))
    p(tour([(.75, 5.05), (.8, 5.1), (.82, 5.4), (.76, 5.45)], 18), "rose", T(-1.5, 4.7))
    p(cylindre(.85, .5, 16, .08), "jaune", T(1.6, 4.7, 4.8))
    for i in range(6):
        p(tour([(0, 0), (.3, 0), (0, .8)], 6), "jaune", T(1.6, 4.7, 5.2, rz=60 * i) @ T(.62))
        p(boule(.13, detail=1), "rouge", T(1.6, 4.7, 6, rz=60 * i) @ T(.62))
    # ticket géant sur le comptoir
    p(plaque(c_rect(2.6, 1.4, .3), .18, .05), "jaune", T(6, -2.4, 4.45, rx=-12, rz=8))
    p(plaque(c_etoile(.45), .1, 0), "rouge", T(6, -2.55, 4.45, rx=-12, rz=8))
    p(cylindre(.9, .25, 16), "nuit", T(-6, -2.5, 3.75))  # sonnette
    p(tour([(.75, 4), (.7, 4.35), (.4, 4.65), (0, 4.75)], 16), "jaune", T(-6, -2.5))
    p(boule(.16, detail=1), "rouge", T(-6, -2.5, 4.82))
    enseigne(p, "LOTS", 0, -4.8, 15.9, 3, neon="Rose", lettres="Cyan")
    for s in (-1, 1):
        p(tube([(s * 3, -4, 12), (s * 3, -4.2, 14.2)], .25, 6), "violet")


def ecran_debat(p):
    p(pave(41, 6, .8, .3), "violet", T(0, 2))
    for s in (-1, 1):
        p(cylindre(1, 9, 16, .2, .7), "lilas", T(s * 10, 2.4, .6))
        p(cylindre(1.7, .8, 18, .2), "nuit", T(s * 10, 2.4, .7))
    p(plaque(c_rect(29.4, 16.4, 2.4, 5), .8, .2), "Violet", T(0, 1.9, 14))
    p(plaque(c_rect(28.6, 15.6, 2, 5), 1.4, .25), "nuit", T(0, 1.7, 14))
    # face plate toute simple : la SurfaceGui (question + votes) ira dessus
    p.pivot("Surface", 0, .85, 14)
    p(pave(26, .2, 13, 0), "violet", T(0, .85, 7.5), "Surface")
    enseigne(p, "DÉBAT", 0, 1.4, 25.2, 3, neon="Jaune", lettres="Rose")
    for s in (-1, 1):
        # haut-parleurs ronds
        p(pave(4, 3, 7, .8), "violet", T(s * 18.2, 2, 10.5))
        p(cylindre(.6, 10.2, 12), "lilas", T(s * 18.2, 2, .6))
        for z, r in ((12.4, 1.35), (15.4, .9)):
            p(tour([(r, 0), (r + .15, .2), (r - .1, .3), (r * .5, .05), (0, .15)], 20), "nuit", T(s * 18.2, .55, z, rx=90))
            p(tube(cercle(r + .1, 20), .1, 5, True), "Cyan", T(s * 18.2, .4, z, rx=90))
    for s, lettre, corps, neon in ((-1, "A", "rose", "Rose"), (1, "B", "cyan", "Cyan")):
        nom, x, y = f"Dalle{lettre}", s * 9.2, -12
        p.pivot(nom, x, y)
        def dalle(c):
            return [(vx, vz) for vx, vz in c]
        p(plaque(dalle(c_rect(17, 17, 3, 6)), .5, .15), "nuit", T(x, y, .25, rx=90), nom)
        p(plaque(dalle(c_rect(15.8, 15.8, 2.6, 6)), .3, .1), neon, T(x, y, .5, rx=90), nom)
        p(plaque(dalle(c_rect(15, 15, 2.3, 6)), .4, .1), corps, T(x, y, .55, rx=90), nom)
        p(texte(lettre, 10, .12), "blanc", T(x, y, .78, rx=-90), nom)


def kiosque(p, mot, c1, c2, neon):
    L, W = 12, 9
    p(pave(L, W, .6, .25), "violet")
    p(pave(L - .8, 1.6, 3, .4), c1, T(0, -3.4, .5))
    for s in (-1, 1):
        p(pave(1.4, W - 1, 3, .4), c1, T(s * (L / 2 - 1.1), 0, .5))
        p(pave(1.8, W - .6, .4, .18), "creme", T(s * (L / 2 - 1.1), 0, 3.4))
        for y in (-3.6, 3.6):
            p(cylindre(.35, 7, 12), "creme", T(s * (L / 2 - 1), y, 3.4))
    p(pave(L - .2, 2.2, .4, .18), "creme", T(0, -3.4, 3.41))
    p(pave(L - 1, .6, 9.6, .25), "nuit", T(0, 3.9, .5))
    p(tube([(-L / 2 + .4, -4.55, 3.6), (L / 2 - .4, -4.55, 3.6)], .14, 6), neon)
    p(pave(L, W, .7, .3), "violet", T(0, 0, 10.2))
    auvent(p, L + .6, -3.8, 10.9, -7, 9.2, c1, "creme", 9)
    ampoules(p, [(x, -7.3, 9.35) for x in (-5.5, -2.75, 0, 2.75, 5.5)], ("Jaune",), .3)
    enseigne(p, mot, 0, -4.4, 12.6, 1.55, neon=neon, lettres="Jaune")


def buvette_barbe_a_papa(p):
    kiosque(p, "BARBE À PAPA", "rose", "creme", "Rose")
    p(tour([(0, 0), (.35, 0), (1.1, 5), (0, 5)], 14), "creme", T(0, 1.2, 10.8))
    alea = random.Random(3)
    for k, (z, r, n) in enumerate(((16, 1.7, 6), (17.8, 2.3, 8), (19.8, 2, 7), (21.4, 1.1, 5))):
        for i in range(n):
            a = tau * (i + k * .5) / n
            p(boule(1.35 + alea.random() * .4, detail=3), "rose", T(r * cos(a), 1.2 + r * sin(a), z))
    p(boule(2.4, 2.4, 3.4), "rose", T(0, 1.2, 18.6))
    p(boule(1.1), "rose", T(0, 1.2, 23))
    for x, c in ((-3.4, "rose"), (-1.8, "cyan"), (3.2, "lilas")):
        p(cylindre(.1, 1.2, 6, .02, .22), "creme", T(x, -3.4, 3.8))
        p(boule(.75, .75, .85), c, T(x, -3.4, 5.5))
    p(cylindre(1.6, .9, 20, .2, 1.8), "lilas", T(.9, 1, .5))


def buvette_popcorn(p):
    kiosque(p, "POP-CORN", "jaune", "creme", "Jaune")
    def pot(m, n=10):
        for i in range(n):
            q = [(2 * cos(a), 2 * sin(a)) for a in (tau * i / n, tau * (i + 1) / n)]
            bm = bmesh.new()
            v = [bm.verts.new((x * e, y * e, z)) for (x, y), e, z in ((q[0], 1, 0), (q[1], 1, 0), (q[1], 1.4, 5.2), (q[0], 1.4, 5.2))]
            bm.faces.new(v)
            p(bm, ("rouge", "blanc")[i % 2], m)
        p(cylindre(2.7, .3, 20, .05), "jaune", m @ T(z=4.7))
        alea = random.Random(5)
        for k, (r, nb, z) in enumerate(((2.2, 10, 5.4), (1.3, 7, 6.1), (0, 1, 6.8))):
            for i in range(nb):
                a = tau * (i + k * .4) / nb
                x, y = r * cos(a), r * sin(a)
                for _ in range(3):
                    p(boule(.55 + alea.random() * .2, detail=2 if m.to_scale().x > .5 else 1), ("creme", "blanc", "jaune")[alea.choice((0, 0, 1, 1, 2))],
                      m @ T(x + alea.uniform(-.4, .4), y + alea.uniform(-.4, .4), z + alea.uniform(-.2, .4)))
    pot(T(0, 1.2, 10.8, e=1.25))
    for x in (-3.3, 3.3):
        pot(T(x, -3.4, 3.8, e=.24), 8)


def buvette_crepes(p):
    kiosque(p, "CRÊPES", "cyan", "creme", "Cyan")
    def crepe(m):
        p(tour([(0, 0), (1.95, 5.6), (1.75, 5.6), (0, .6)], 20), "gaufre", m)
        p(tour([(0, -.25), (1.35, 3.4), (1.2, 3.42), (0, .3)], 20), "blanc", m)
        p(tour([(.82, 1.9), (.95, 2.25), (.9, 2.25)], 20), "rose", m)
        for i in range(7):  # bord ondulé de la crêpe
            a = tau * i / 7
            p(boule(.62, .62, .42), "gaufre", m @ T(1.6 * cos(a), 1.6 * sin(a), 5.6))
        p(boule(1.35, 1.35, .9), "brun", m @ T(z=5.6))
        for x, y in ((-.7, -.5), (.75, -.35), (0, .7)):
            p(tour([(0, 1.1), (.24, 1.05), (.45, .9), (.6, .65), (.6, .4), (.45, .12), (.24, -.05), (0, -.1)], 14), "rouge", m @ T(x, y, 6.1))
        p(boule(.62, .62, .5), "blanc", m @ T(0, -.1, 6.7))
    crepe(T(0, .6, 10.7, e=1.45))
    for x in (-3.2, 3.2):
        crepe(T(x, -3.4, 3.9, e=.24))
    p(cylindre(1.5, .35, 24), "nuit", T(0, -3.3, 3.8))  # la plaque et sa crêpe
    p(cylindre(1.25, .12, 24, .04), "gaufre", T(0, -3.3, 4.14))


def buvette_gaufres(p):
    kiosque(p, "GAUFRES", "lilas", "creme", "Violet")
    def gaufre(m):
        p(plaque(c_rect(6.4, 6.4, 1.2), .7, .15), "gaufre", m)
        for k in range(5):
            d = -2.4 + 1.2 * k
            for s in (-1, 1):
                p(pave(.42, .4, 6, .12, 1), "bois", m @ T(d, s * .4, -3))
                p(pave(6, .4, .42, .12, 1), "bois", m @ T(0, s * .4, d - .21))
        for x, z, r in ((-1.6, 1.9, 1), (0, 2.2, 1.25), (1.6, 1.9, 1), (0, 3.1, .9)):
            p(boule(r, r * .8, r), "blanc", m @ T(x, -.4, z))
        for x in (-2.1, -1, .4, 1.7):  # coulures de chocolat
            p(boule(.32, .3, 1.1), "brun", m @ T(x, -.55, .7 - abs(x) * .15))
        p(tour([(0, -.7), (.22, -.6), (.45, -.25), (.6, .1), (.6, .32), (.45, .52), (.22, .63), (0, .65)], 14), "rouge", m @ T(0, -.5, 4.3))
    gaufre(T(0, .8, 17.2, ry=6, rx=-4))
    p(cylindre(1.3, 3.4, 16, .2, .7), "violet", T(0, .8, 10.8))
    for x in (-3.2, 3.2):
        gaufre(T(x, -3.3, 4.75, e=.27, rx=-8))


PIECES = (sol_place, banc, table, porte_voix, guirlande, grande_roue, carrousel, stand_tir, comptoir_lots,
          ecran_debat, buvette_barbe_a_papa, buvette_popcorn, buvette_crepes, buvette_gaufres)


def construire(f):
    p = Piece("".join(m.capitalize() for m in f.__name__.split("_")))
    f(p)
    return p.finir()


# --- Fichiers et images -----------------------------------------------------

def exporter(coll, dossier):
    bpy.ops.object.select_all(action="DESELECT")
    for o in coll.objects:
        o.select_set(True)
    fbx = dossier / f"{dossier.name}.fbx"
    # Réglages demandés par la doc Roblox (create.roblox.com/docs/art/modeling/export-requirements)
    bpy.ops.export_scene.fbx(filepath=str(fbx), use_selection=True, apply_scale_options="FBX_SCALE_UNITS",
                             path_mode="COPY", embed_textures=True, add_leaf_bones=False, bake_anim=False)
    return fbx


def verifier(fbx, coll):
    """Relit le .fbx : mêmes maillages, mêmes triangles, mêmes dimensions."""
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(fbx))
    relus = [o for o in bpy.data.objects if o not in avant]
    bpy.context.view_layer.update()
    a, b = boite(coll.objects), boite(relus)
    assert len(relus) == len(coll.objects), fbx.name
    assert sum(len(o.data.polygons) for o in relus) == coll["triangles"], fbx.name
    assert all((u - v).length < .02 for u, v in zip(a, b)), (fbx.name, a, b)
    for o in relus:
        bpy.data.objects.remove(o)


def boite(objets):
    pts = [o.matrix_world @ Vector(c) for o in objets for c in o.bound_box]
    return (Vector(map(min, *pts)), Vector(map(max, *pts)))


def preparer_rendu(l, h):
    sc = bpy.context.scene
    rapide = "--rapide" in sys.argv
    sc.render.engine, sc.cycles.samples, sc.cycles.use_denoising = "CYCLES", 10 if rapide else 48, True
    sc.render.resolution_percentage = 45 if rapide else 100
    sc.render.compositor_device = "CPU"
    sc.cycles.transparent_max_bounces = 16
    sc.render.resolution_x, sc.render.resolution_y = l, h
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("Nuit")
    sc.world = w
    w.use_nodes = True
    fond = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    fond.inputs[0].default_value, fond.inputs[1].default_value = (*CIEL, 1), 1
    # Roblox n'affiche pas l'envers des faces : on fait pareil pour voir les trous éventuels
    for m in bpy.data.materials:
        if m.name != "Palette" and not m.name.startswith("Neon_"):
            continue
        a = m.node_tree
        sortie = next(n for n in a.nodes if n.type == "OUTPUT_MATERIAL")
        shader = sortie.inputs[0].links[0].from_socket
        mix, geo, vide = (a.nodes.new(t) for t in ("ShaderNodeMixShader", "ShaderNodeNewGeometry", "ShaderNodeBsdfTransparent"))
        a.links.new(geo.outputs["Backfacing"], mix.inputs[0])
        a.links.new(shader, mix.inputs[1])
        a.links.new(vide.outputs[0], mix.inputs[2])
        a.links.new(mix.outputs[0], sortie.inputs[0])
    # halo des néons (équivalent du BloomEffect de Roblox)
    arbre = bpy.data.node_groups.new("Halo", "CompositorNodeTree")
    arbre.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    rl, gl, out = (arbre.nodes.new(t) for t in ("CompositorNodeRLayers", "CompositorNodeGlare", "NodeGroupOutput"))
    gl.inputs["Type"].default_value = "Bloom"
    gl.inputs["Threshold"].default_value = 1.0
    gl.inputs["Strength"].default_value = .35
    gl.inputs["Size"].default_value = .5
    arbre.links.new(rl.outputs[0], gl.inputs["Image"])
    arbre.links.new(gl.outputs[0], out.inputs[0])
    sc.compositing_node_group = arbre


def lampe(pos, cible, energie, couleur, taille):
    l = bpy.data.lights.new("Lampe", "AREA")
    l.energy, l.color, l.size = energie, couleur, taille
    o = bpy.data.objects.new("Lampe", l)
    o.location = pos
    o.rotation_euler = (Vector(cible) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)


def viser(pos, cible, focale=45):
    cam = bpy.data.cameras.new("Cam")
    cam.lens, cam.clip_end = focale, 2000
    o = bpy.data.objects.new("Cam", cam)
    o.location = pos
    o.rotation_euler = (Vector(cible) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)
    bpy.context.scene.camera = o


CIEL = (.03, .012, .09)


def uni(nom, couleur, lueur=(0, 0, 0)):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    n = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    n.inputs["Base Color"].default_value, n.inputs["Roughness"].default_value = (*couleur, 1), .8
    n.inputs["Emission Color"].default_value, n.inputs["Emission Strength"].default_value = (*lueur, 1), 1
    return m


def ajouter(bm, mat, M=Matrix()):
    me = bpy.data.meshes.new("decor")
    bm.transform(M)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    o = bpy.data.objects.new("decor", me)
    bpy.context.scene.collection.objects.link(o)


def joueur(x, y, z=0, mat=None, rz=0):
    """Silhouette de 5 studs, seulement sur les images, pour juger la taille."""
    mat = mat or uni("Joueur", (.45, .45, .5))
    m = T(x, y, z, rz=rz)
    for dx, sx, sy, sz, z0 in ((-.5, .95, 1, 2, 0), (.5, .95, 1, 2, 0), (0, 2, 1, 2, 2), (-1.5, .9, 1, 2, 2), (1.5, .9, 1, 2, 2)):
        ajouter(pave(sx, sy, sz, .12), mat, m @ T(dx, 0, z0))
    ajouter(pave(1.2, 1.2, 1.2, .35, 3), mat, m @ T(0, 0, 4))


def rendre(chemin):
    bpy.context.scene.render.filepath = str(chemin)
    bpy.context.scene.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)


def image(coll, dossier):
    preparer_rendu(1280, 960)
    a, b = boite(coll.objects)
    if dossier.name != "sol_place":
        joueur(b.x + 2.5, a.y + 1)
        b.x += 4.5
    c, R = (a + b) / 2, (b - a).length / 2
    ajouter(tour([(R * 30, -.02), (0, -.02)], 32), uni("Sol", (.05, .025, .12), CIEL), T(c.x, c.y))
    k = R * R
    lampe(c + Vector((-1.2, -1.6, 1.8)) * R, c, 42 * k, (1, .93, .98), R)
    lampe(c + Vector((1.8, -.6, .9)) * R, c, 16 * k, (1, .4, .8), R)
    lampe(c + Vector((-.6, 1.8, 1.4)) * R, c, 20 * k, (.4, .7, 1), R)
    d = Vector((.4, -1, .24 if dossier.name != "sol_place" else 1)).normalized()
    viser(c + d * R * 3.1, c)
    rendre(dossier / f"{dossier.name}.png")


# Position de chaque lieu sur la carte : (pièce, x, y, rotation, z)
S = .5  # hauteur du sol de la place
PLAN = ([("SolPlace", 0, 0, 0, 0), ("PorteVoix", 0, 0, 0, S)]
        + [("Banc", 14 * -sin(math.radians(a)), 14 * cos(math.radians(a)), a, S) for a in range(30, 390, 60)]
        + [("Table", 27 * cos(math.radians(a)), 27 * sin(math.radians(a)), a, S) for a in (15, 60, 120, 165, 215, 325)]
        + [("Guirlande", 34 * cos(math.radians(a)), 34 * sin(math.radians(a)), a + 112.5, S) for a in range(22, 382, 45)]
        + [("GrandeRoue", 0, 78, 0, 0), ("Carrousel", -58, 48, 0, 0), ("StandTir", 60, 46, -45, 0),
           ("ComptoirLots", 63, 10, -80, 0), ("EcranDebat", -64, 4, 80, 0),
           ("BuvetteBarbeAPapa", -52, -30, 118, 0), ("BuvettePopcorn", -40, -46, 138, 0),
           ("BuvetteCrepes", 40, -46, -138, 0), ("BuvetteGaufres", 52, -30, -118, 0)])


def ensemble(images):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    colls = {c.name: c for c in map(construire, PIECES)}
    for nom, x, y, rz, z in PLAN:
        o = bpy.data.objects.new(nom, None)
        o.instance_type, o.instance_collection = "COLLECTION", colls[nom]
        o.location, o.rotation_euler = (x, y, z), (0, 0, math.radians(rz))
        bpy.context.scene.collection.objects.link(o)
    bpy.ops.wm.save_as_mainfile(filepath=str(ICI / "fete_foraine.blend"), compress=True)
    if not images:
        return
    preparer_rendu(1920, 1080)
    ajouter(tour([(1500, -.02), (0, -.02)], 48), uni("Sol", (.045, .02, .12), CIEL))
    etoile = bpy.data.materials.new("Etoile")
    etoile.use_nodes = True
    n = next(n for n in etoile.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    n.inputs["Emission Color"].default_value, n.inputs["Emission Strength"].default_value = (.85, .8, 1, 1), 1
    alea = random.Random(1)
    for _ in range(140):
        a, h = alea.uniform(.05, pi - .05), alea.uniform(.06, .75)
        ajouter(boule(alea.uniform(.6, 1.6), detail=1), etoile, T(900 * cos(a) * cos(h), 900 * sin(a) * cos(h), 900 * sin(h)))
    lampe((-60, -110, 120), (0, 10, 0), 420000, (.9, .8, 1), 80)
    lampe((120, 30, 70), (0, 30, 0), 150000, (1, .35, .8), 60)
    lampe((-120, 60, 80), (0, 30, 0), 150000, (.3, .7, 1), 60)
    mats = [uni(f"J{i}", c) for i, c in enumerate(((.8, .2, .3), (.2, .5, .8), (.9, .7, .2), (.5, .5, .55), (.3, .7, .4)))]
    for i in range(18):
        a, r = alea.uniform(0, tau), alea.choice((8.5, 9.5, 20, 21, 32))
        joueur(r * cos(a), r * sin(a), S + .1, mats[i % 5], math.degrees(a) - 90)
    viser((0, -100, 27), (0, 22, 16), 28)
    rendre(ICI / "ensemble_face.png")
    viser((-100, -115, 105), (0, 16, 11), 31)
    rendre(ICI / "ensemble_dessus.png")
    viser((2, -37, 7), (0, 30, 17), 22)
    rendre(ICI / "ensemble_joueur.png")


def main(args):
    images = "--sans-image" not in args
    voulus = [a for a in args if not a.startswith("--")]
    inconnus = set(voulus) - {f.__name__ for f in PIECES} - {"ensemble"}
    if inconnus:
        sys.exit(f"Pièces inconnues : {', '.join(sorted(inconnus))}")
    for f in PIECES:
        if voulus and f.__name__ not in voulus:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        coll = construire(f)
        bpy.context.scene.collection.children.link(coll)
        bpy.context.view_layer.update()
        dossier = ICI / f.__name__
        dossier.mkdir(exist_ok=True)
        verifier(exporter(coll, dossier), coll)
        bpy.ops.wm.save_as_mainfile(filepath=str(dossier / f"{f.__name__}.blend"), compress=True)
        a, b = boite(coll.objects)
        t = b - a
        print(f"PIECE | {f.__name__} | {coll['triangles']} | {len(coll.objects)} | {t.x:.0f} x {t.y:.0f} x {t.z:.0f}", flush=True)
        if images:
            image(coll, dossier)
    if not voulus or "ensemble" in voulus:
        ensemble(images)


if __name__ == "__main__":
    main(sys.argv[1:])

"""Les arbres et les buissons de la fête : taillés en gros blocs, à facettes plates. jeu/carte/Nature.luau dit lequel va où.

Chaque dessin sert à plusieurs arbres : la graine change les coupes, ks change le feuillage (dessous, côtés, dessus).
"""

from outils import *

VERT, SAPIN, TILLEUL, MIEL = ("Feuille3", "Feuille", "Feuille2"), ("SapinF", "Sapin", "SapinC"), ("TilleulF", "Tilleul", "TilleulC"), ("MielF", "Miel", "MielC")


def plante(nom, dessin, *choix, graine=1):
    """Range un arbre dans les modèles : dessin(m, hasard, *choix)."""

    def f(m):
        m.facettes = True
        dessin(m, random.Random(f"{nom}{graine}"), *choix)

    modele(f, nom)


# --- Les coupes ---
def facettes(m, ks, b, M, h):
    """Un volume fermé, une teinte par facette : sombre dessous, claire dessus, un peu de hasard sur les côtés."""
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    R = M.to_3x3()
    for f in b.faces:
        y = (R @ f.normal).normalized().y + h.uniform(-0.2, 0.2)
        m.ajoute(ks[(y > -0.2) + (y > 0.45)], [v.co for v in f.verts], [range(len(f.verts))], M)
    b.free()


def bloc(m, ks, h, w, haut, d, M=I, coupe=0.25, tremble=0.07):
    """Une grosse boîte de feuillage, aux coins coupés de travers."""
    b, taille = bmesh.new(), bmesh.new()
    bmesh.ops.create_cube(b, size=1)
    bmesh.ops.bevel(b, geom=b.edges[:], offset=coupe, segments=1, affect="EDGES")
    for v in b.verts:
        taille.verts.new([c * t * h.uniform(1 - tremble, 1 + tremble) for c, t in zip(v.co, (w, haut, d))])
    b.free()
    restes = bmesh.ops.convex_hull(taille, input=taille.verts)["geom_interior"]
    bmesh.ops.delete(taille, geom=[v for v in restes if isinstance(v, bmesh.types.BMVert)], context="VERTS")
    bmesh.ops.dissolve_limit(taille, angle_limit=math.radians(11), verts=taille.verts, edges=taille.edges)
    facettes(m, ks, taille, M, h)


def pointe(m, ks, h, rayon, y0, y1, M=I, cotes=4, dents=False):
    """Une pyramide pleine, de y0 à y1. dents : le bord est découpé en dents de scie, comme un étage de sapin."""
    b, tour, n = bmesh.new(), [], cotes * (2 if dents else 1)
    for j in range(n):
        creux = dents and j % 2 == 1
        a, r = 2 * pi * j / n, rayon * h.uniform(0.92, 1.08) * (0.68 if creux else 1)
        tour.append(b.verts.new((r * sin(a), y0 + (0.16 * (y1 - y0) if creux else 0), r * cos(a))))
    sommet, dessous = b.verts.new((0, y1, 0)), b.verts.new((0, y0 + 0.22 * (y1 - y0), 0))
    for u, w in zip(tour, tour[1:] + tour[:1]):
        b.faces.new((u, w, sommet))
        b.faces.new((w, u, dessous))
    facettes(m, ks, b, M, h)


def branche(m, k, h, points, r0, r1, seg=4):
    """Un tronc ou une branche à cassures franches, de plus en plus mince."""
    n = len(points) - 1
    m.tube(k, points, [r0 + (r1 - r0) * i / n for i in range(n + 1)], seg=seg)


# --- Les arbres ---
def fourchu(m, h, ks):
    """Le grand arbre : le tronc fourche sous un large feuillage en gros blocs."""
    branche(m, "Tronc", h, [(0, -0.3, 0), (0.25, 3.2, 0.1), (-0.05, 6.4, 0)], 1.35, 0.85, 5)
    for bout, coude in (((3.9, 10.4, 0.9), (1.9, 7.6, 0.3)), ((-3.7, 10.6, 1.1), (-2.1, 7.9, 0.4)), ((0.5, 11, -2.8), (0.3, 8.2, -1.5))):
        branche(m, "Tronc", h, [(0, 5.7, 0), coude, bout], 0.68, 0.36)
    branche(m, "Tronc", h, [(0.2, 3.9, 0), (1.5, 5, -0.9), (2.1, 6.5, -1.1)], 0.34, 0.16)
    for x, y, z, w, haut, d in ((0, 12.4, 0, 7.6, 5, 7.2), (-4.3, 11.2, 1.3, 5.2, 4, 5.2), (4.4, 11, 1, 5.4, 4.2, 5.4), (0.6, 11.4, -3.8, 5.4, 4, 4.8), (0.5, 15.2, 0, 5, 3.4, 4.8)):
        bloc(m, ks, h, w, haut, d, T(x, y, z) @ RY(h.uniform(-0.5, 0.5)) @ RZ(h.uniform(-0.12, 0.12)))


def parasol(m, h, ks):
    """Un Y : deux grandes branches qui portent des plateaux."""
    branche(m, "Tronc", h, [(0, -0.3, 0), (0.5, 2.6, 0), (0.1, 4.6, 0)], 1.15, 0.8, 5)
    branche(m, "Tronc", h, [(0.1, 4, 0), (-1.9, 6.6, 0.4), (-3, 9.6, 0.6)], 0.7, 0.42)
    branche(m, "Tronc", h, [(0.1, 4.2, 0), (2.2, 7.4, -0.3), (3, 11.4, -0.5)], 0.7, 0.42)
    branche(m, "Tronc", h, [(1.9, 7, -0.3), (3.5, 8.2, 1), (4.3, 9.8, 1.4)], 0.32, 0.18)
    for x, y, z, w, haut, d in ((-3.1, 10.4, 0.6, 7.2, 2.6, 6.6), (3, 12.4, -0.5, 7.8, 2.8, 7), (4.5, 10.2, 1.6, 3.6, 1.8, 3.6), (-2.6, 12.4, 0.2, 4, 1.8, 3.8), (2.6, 14.4, -0.4, 4.4, 1.9, 4.2)):
        bloc(m, ks, h, w, haut, d, T(x, y, z) @ RY(h.uniform(-0.6, 0.6)) @ RZ(h.uniform(-0.07, 0.07)), 0.22)


def bouleau(m, h, ks):
    """Haut et étroit : un tronc clair, des blocs empilés de travers."""
    branche(m, "Creme", h, [(0, -0.3, 0), (0.2, 5, 0), (0, 13, 0)], 0.72, 0.42, 5)
    for y, a, w in ((1.3, 0.4, 0.8), (2.6, 2.6, 0.6), (3.7, 4.6, 0.75), (5, 1.4, 0.55)):  # les marques de l'écorce
        m.boite("Tronc", w, 0.22, 0.3, T(0.04 * y, y, 0) @ RY(a) @ T(0, 0, 0.55 - 0.012 * y), 0)
    branche(m, "Creme", h, [(0.15, 5.2, 0), (1.3, 6.6, 0.5), (1.9, 8.2, 0.7)], 0.28, 0.16)
    for i, (y, w, haut) in enumerate(((8, 5, 3.4), (11, 5.6, 3.6), (14.1, 4.4, 3.3), (16.8, 2.8, 2.6))):
        bloc(m, ks, h, w, haut, w * 0.92, T(h.uniform(-0.5, 0.5), y, h.uniform(-0.5, 0.5)) @ RY(i * 0.8) @ RZ(h.uniform(-0.1, 0.1)), 0.24)


def sapin(m, h, ks, etages, rayon, bas, haut, cotes):
    """Des étages en dents de scie, de plus en plus petits."""
    branche(m, "Tronc", h, [(0, -0.3, 0), (0, bas + 1.5, 0)], 0.95, 0.75, 5)
    pas = (haut - bas) / (etages + 0.9)
    for i in range(etages):
        y = bas + i * pas
        pointe(m, ks, h, rayon * (1 - i / (etages + 0.4)), y, y + 1.9 * pas, RY(i * pi / cotes + h.uniform(-0.15, 0.15)), cotes, True)


def sapin_carre(m, h, ks):
    """Un sapin taillé à la règle : des étages carrés, posés de travers les uns sur les autres."""
    branche(m, "Tronc", h, [(0, -0.3, 0), (0, 4, 0)], 1, 0.8, 4)
    y = 2.6
    for i, (w, haut) in enumerate(((8.4, 3.4), (6.9, 3.2), (5.4, 3), (3.9, 2.8), (2.4, 3.2))):
        b = bmesh.new()
        bmesh.ops.create_cube(b, size=1)
        for v in b.verts:
            r = w * (0.5 if v.co.y > 0 and i < 4 else 0.12 if v.co.y > 0 else 1)
            v.co = (v.co.x * r, y + (v.co.y + 0.5) * haut, v.co.z * r)
        bmesh.ops.bevel(b, geom=b.edges[:], offset=0.22, segments=1, affect="EDGES")
        facettes(m, ks, b, RY(i * 0.35 + h.uniform(-0.08, 0.08)), h)
        y += haut * 0.78


def nu(m, h):
    """Un vieil arbre sans feuilles : rien que des branches cassées à angles vifs."""

    def pousser(p, d, long, r, reste):
        coude = p + d * long * 0.55
        bout = coude + (d + V((h.uniform(-0.5, 0.5), h.uniform(0, 0.4), h.uniform(-0.5, 0.5)))).normalized() * long * 0.55
        branche(m, "Tronc", h, [p, coude, bout], r, r * 0.55)
        for i in range(2 if reste else 0):
            a = h.uniform(0, 2 * pi)
            pousser((coude, bout)[i], (d * 0.7 + V((sin(a), 0.45, cos(a))) * 0.8).normalized(), long * 0.68, r * 0.52, reste - 1)

    branche(m, "Tronc", h, [(0, -0.3, 0), (-0.4, 3, 0.2), (0.2, 6, 0)], 1.35, 0.85, 5)
    for a, y, montee in ((0.4, 5.6, 0.9), (2.5, 5.8, 1.1), (4.5, 5.4, 0.8), (1.5, 3.8, 0.5)):
        pousser(V((0, y, 0)), V((sin(a), montee, cos(a))).normalized(), 4.2 if y > 4 else 2.4, 0.6 if y > 4 else 0.34, 2 if y > 4 else 0)


def taille_en_cubes(m, h, ks):
    """L'arbre du jardinier : des cubes empilés, dans un bac en bois."""
    for a in (0, pi / 2, pi, -pi / 2):
        m.boite("Planche", 3.4, 1.9, 0.25, RY(a) @ T(0, 1.05, 1.6), 0)
        m.boite("Bois", 0.5, 2.3, 0.5, RY(a) @ T(1.6, 1.15, 1.6), 0)
    m.boite("Buche", 3.1, 0.2, 3.1, T(0, 1.8, 0), 0)
    branche(m, "Tronc", h, [(0, 1.8, 0), (0, 12, 0)], 0.42, 0.3, 4)
    for y, w, a in ((5.4, 4.6, 0.1), (9.3, 3.4, 0.45), (12.2, 2.2, 0.1)):
        bloc(m, ks, h, w, w, w, T(0, y, 0) @ RY(a), 0.07, 0.015)


def saule(m, h, ks):
    """Au bord de l'eau : penché, avec de longues mèches qui pendent."""
    branche(m, "Tronc", h, [(0, -0.3, 0), (0.9, 3.4, 0), (0.7, 7, 0)], 1.4, 0.8, 5)
    branche(m, "Tronc", h, [(0.8, 5.6, 0), (2.9, 8.2, 0.6), (4.4, 10, 0.8)], 0.6, 0.34)
    branche(m, "Tronc", h, [(0.8, 5.9, 0), (-1.2, 8.4, -0.5), (-2.4, 10, -0.8)], 0.6, 0.34)
    for x, y, z, w, haut, d in ((0.9, 11.6, 0, 7, 3.6, 6.6), (4.6, 10.8, 0.9, 4.6, 3, 4.6), (-2.6, 10.9, -0.8, 4.6, 3, 4.8)):
        bloc(m, ks, h, w, haut, d, T(x, y, z) @ RY(h.uniform(-0.4, 0.4)))
    for i in range(13):
        a = i / 13 * 2 * pi
        pointe(m, ks, h, h.uniform(0.75, 1.05), 0, h.uniform(5, 7.4), T(1 + 5.2 * sin(a), 10.8, 3.4 * cos(a)) @ RX(pi))


plante("Fourchu", fourchu, VERT)
plante("FourchuTilleul", fourchu, TILLEUL, graine=2)
plante("FourchuMiel", fourchu, MIEL, graine=3)
plante("Parasol", parasol, VERT)
plante("ParasolMiel", parasol, MIEL, graine=2)
plante("Bouleau", bouleau, TILLEUL)
plante("BouleauVert", bouleau, VERT, graine=2)
plante("Sapin", sapin, SAPIN, 5, 5.2, 2.8, 18, 6)
plante("SapinFin", sapin, SAPIN, 7, 3.3, 2.4, 23, 4)
plante("SapinCarre", sapin_carre, VERT)
plante("ArbreNu", nu)
plante("ArbreCubes", taille_en_cubes, VERT)
plante("Saule", saule, TILLEUL)


# --- Les buissons ---
def fleurs(m, h, places):
    for i, (x, y, z) in enumerate(places):
        m.boite(("Rouge", "Jaune", "Blanc")[i % 3], 0.5, 0.5, 0.5, T(x, y, z) @ RY(h.random() * 3) @ RX(0.7), 0)


def buisson(m, h, ks):
    for x, y, z, w, haut, d in ((0, 1.3, 0, 3.4, 2.8, 3.2), (1.7, 0.9, 0.6, 2.4, 2, 2.4), (-1.6, 0.8, 0.5, 2.2, 1.8, 2.2)):
        bloc(m, ks, h, w, haut, d, T(x, y, z) @ RY(h.uniform(-0.6, 0.6)))
    fleurs(m, h, ((0.5, 2.7, 0.6), (-0.7, 2.6, -0.4), (1.9, 1.9, 0.9), (-1.8, 1.7, 0.8), (0.3, 1.6, 1.65)))


def buisson_carre(m, h, ks):
    bloc(m, ks, h, 4.4, 2.2, 2.3, T(0, 1.1, 0), 0.08, 0.015)
    bloc(m, ks, h, 1.7, 1.7, 1.7, T(-1, 2.9, 0) @ RY(0.3), 0.08, 0.015)
    fleurs(m, h, ((0.9, 2.3, 0.4), (1.6, 2.2, -0.5), (0.2, 1.4, 1.15), (-1.4, 0.9, 1.15), (1.5, 0.8, 1.15)))


def buisson_pointu(m, h, ks):
    for i in range(7):
        a, dehors = i * 2.4, 0 if i == 0 else 0.55
        pointe(m, ks, h, 1 if i else 1.25, 0, 3.6 if i == 0 else h.uniform(2.3, 3.1), RY(a) @ T(0, 0, 0.8 if i else 0) @ RX(dehors), 4)


plante("Buisson", buisson, VERT)
plante("BuissonCarre", buisson_carre, VERT)
plante("BuissonPointu", buisson_pointu, SAPIN)

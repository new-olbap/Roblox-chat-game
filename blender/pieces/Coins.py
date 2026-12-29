"""Coins détente : herbe, coussins, touffes et fleurs, lanternes, guirlandes et lucioles."""

from outils import *

OR = 2.39996  # l'angle d'or : semer sans jamais faire de paquet


# --- L'herbe : 10 studs de rayon, 0,2 d'épaisseur. La carte l'agrandit pour chaque coin. ---
def bord(a):
    """Rayon du bord dans la direction a : des bosses rondes et inégales, comme un nuage."""
    r = 8.9
    for i in range(11):
        bosse = 2.75 + 0.45 * sin(i * 1.9)
        d = 9.8 - bosse + 0.2 * sin(i * 4.1)
        x = d * cos(a - (i + 0.22 * sin(i * 2.7)) / 11 * 2 * pi)
        reste = bosse * bosse - d * d + x * x
        if x > 0 and reste > 0:
            r = max(r, x + reste**0.5)
    return r


def bande(m, k, colonnes):
    """Referme en anneau des colonnes de points."""
    n, h = len(colonnes), len(colonnes[0])
    faces = [[(i + di) % n * h + j + dj for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1))] for i in range(n) for j in range(h - 1)]
    m.ajoute(k, [p for c in colonnes for p in c], faces)


def brins(m, n, dec, r0, r1):
    """n petites touffes de trois brins, dessinées dans la nappe : elles ne bougent pas."""
    for i in range(n):
        a, r = (i + dec) * OR, r0 + (r1 - r0) * ((i + dec) * 0.7549 % 1)
        for j in (-1, 0, 1):
            h = 0.3 if j else 0.42
            M = T(r * sin(a), 0.18, r * cos(a)) @ RY(a * 3 + j * 0.4) @ T(j * 0.15, 0, 0) @ RZ(-j * 0.4)
            m.ajoute("Var", [(-0.08, 0, 0.05), (0.08, 0, 0.05), (0, 0, -0.09), (0, h, 0)], [[0, 1, 3], [1, 2, 3], [2, 0, 3]], M)


N = 66
TOUR = [i / N * 2 * pi for i in range(N)]


@modele
def Herbe(m):
    m.ajoute("Var", [((bord(a) - 0.7) * sin(a), 0.2, (bord(a) - 0.7) * cos(a)) for a in TOUR], [list(range(N))])
    brins(m, 12, 0, 1.5, 8.4)


@modele
def HerbeClaire(m):
    profil = [(0, 0), (0.25, 0.25), (1, 0.18)]  # recul depuis le bord, hauteur
    bande(m, "Var", [[((bord(a) - r) * sin(a), y, (bord(a) - r) * cos(a)) for r, y in profil] for a in TOUR])
    brins(m, 14, 0.5, 2, 8.8)


@modele
def HerbeTaches(m):
    for i in range(7):  # bombées, et le bord enfoui dans l'herbe : à plat, elles clignoteraient de loin
        a, r = i * OR + 0.4, 1.5 + 5.4 * (i * 0.7549 % 1)
        R = [1.9 + 0.6 * sin(i * 3) + 0.28 * sin(3 * b + i) for b, _, _ in cercle(16, 1)]
        tache = [(0, 0.3, 0)] + [(q * x, 0.17, q * 0.7 * z) for q, (_, x, z) in zip(R, cercle(16, 1))]
        m.ajoute("Var", tache, [[0, j + 1, (j + 1) % 16 + 1] for j in range(16)], T(r * sin(a), 0, r * cos(a)) @ RY(a))


# --- Un gros coussin rond : cinq bourrelets, un passepoil et un bouton. ---
@modele
def Coussin(m):
    def couture(i, r, y):
        """Un creux tous les quatre points, entre deux bourrelets."""
        creux = (1, 0.3, 0, 0.3)[i % 4]
        y -= 0.05 * creux * r * y * y
        r *= 1 - 0.055 * creux
        return r * sin(i / 10 * pi), y, r * cos(i / 10 * pi)

    profil = [(1.52, 0), (1.76, 0.52), (1.69, 0.95), (1.36, 1.3), (0.65, 1.47), (0, 1.26)]  # moins de points : des arêtes se verraient
    bande(m, "Var", [[couture(i, r, y) for r, y in profil] for i in range(20)])
    bande(m, "Blanc", [[couture(i, r, y) for r, y in ((1.74, 0.6), (1.86, 0.69), (1.74, 0.78))] for i in range(20)])
    m.tour("Blanc", [(0.3, 1.34), (0, 1.48)], seg=8)


# --- Ce qui se penche au vent. Le pied est en (0, 0, 0). ---
def brin(m, a, h, ouvre, r):
    """Un brin rebondi, courbé vers la direction a."""
    x, z = sin(a), cos(a)
    vs = []
    for d, y, q in ((0.08, 0, r), (0.12 + ouvre * 0.3, 0.6, r * 0.8)):
        vs += [(d * x + q * sin(a + b), y * h, d * z + q * cos(a + b)) for b in (0, 2.1, 4.2)]
    vs.append(((0.12 + ouvre) * x, h, (0.12 + ouvre) * z))
    m.ajoute("Var", vs, [[j, (j + 1) % 3, (j + 1) % 3 + 3, j + 3] for j in range(3)] + [[j + 3, (j + 1) % 3 + 3, 6] for j in range(3)])


@modele
def Touffe(m):
    brin(m, 0.4, 1.45, 0.1, 0.17)
    for i in range(5):
        brin(m, i / 5 * 2 * pi, 1.1 - 0.22 * (i % 2), 0.5 + 0.12 * (i % 3), 0.16)


FLEURS = [(0.05, 1.5, 0), (-0.62, 1.05, 0.3), (0.55, 0.85, 0.45)]  # x, hauteur, z


@modele
def Tiges(m):
    for x, h, z in FLEURS:
        m.tube("Var", [(x * 0.2, 0, z * 0.2), (x, h, z)], 0.07, seg=3)
    for i in range(3):
        brin(m, i * 2.1 + 0.8, 0.6, 0.45, 0.13)


@modele
def Petales(m):
    n = 15
    for i, (x, h, z) in enumerate(FLEURS):
        M = T(x, h, z) @ RY(i * 1.3) @ RX(-0.4) @ RZ(0.35 * x) @ E(1.1 - 0.1 * i)
        tour = [(j / n * 2 * pi, (0.24, 0.56, 0.56)[j % 3]) for j in range(n)]
        vs = [(0, 0.05, 0)] + [(r * sin(a), 0.15, r * cos(a)) for a, r in tour] + [(0, -0.12, 0)]
        m.ajoute("Var", vs, [[0, j + 1, (j + 1) % n + 1] for j in range(n)] + [[n + 1, (j + 1) % n + 1, j + 1] for j in range(n)], M)
        m.tour("JauneN", [(0.2, 0.08), (0, 0.27)], M, 6)


# --- Lumières ---
@modele
def Luciole(m):
    m.boule("JauneN", 0.17, u=6, v=3)


@modele
def Poteau(m):
    m.tour("Violet", [(0.62, 0), (0.62, 0.2), (0.3, 0.55), (0.17, 1.2), (0.15, 8.3)], seg=8)
    m.boule("VarN", 0.38, T(0, 8.62, 0), 8, 5)


def fil(z):
    """Le fil pend de 1,2 stud entre deux poteaux, de z = 0 à z = -12."""
    return 0, -1.2 * sin(-z / 12 * pi), z


def suspendre(m, pas):
    """Dessine le fil et rend la place de chaque lumière, tous les « pas » studs."""
    m.tube("Sombre", [fil(-2 * i) for i in range(7)], 0.06, seg=3)
    places = [T(*fil(-i * pas)) for i in range(1, round(12 / pas))]
    for M in places:
        m.tour("Sombre", [(0.15, -0.3), (0.1, 0)], M, 5)
    return places


@modele
def GuirlandeCoin(m):
    for i, M in enumerate(suspendre(m, 1.5)):
        m.boule(NEONS[i % 4], 0.32, M @ T(0, -0.5, 0), 8, 4)


@modele
def Lampions(m):
    for i, M in enumerate(suspendre(m, 2)):
        m.tour(NEONS[i % 4], [(0.24, -1.42), (0.56, -1.18), (0.68, -0.85), (0.56, -0.52), (0.24, -0.28)], M, 10)
        m.tour("Sombre", [(0, -1.55), (0.27, -1.5), (0.27, -1.38)], M, 6)
        m.tour("Sombre", [(0.27, -0.32), (0.27, -0.2), (0, -0.15)], M, 6)


@modele
def Lune(m):
    m.tour("Violet", [(0.9, 0), (0.9, 0.25), (0.45, 0.7), (0.28, 1.6), (0.22, 8)], seg=10)
    m.tube("Violet", [(0, 7.9, 0)] + courbe((0, 9, 0), (0, 13.4, -0.4), (0, 11.6, -3.4), 8), 0.2, seg=6)
    m.tube("Dore", [(0, 11.7, -3.4), (0, 10.5, -3.4)], 0.06, seg=5)
    m.tour("Dore", [(0.5, 10.4), (0.42, 10.62), (0, 10.75)], T(0, 0, -3.4), 10)
    m.boule("CremeN", 1.8, T(0, 8.7, -3.4), 14, 9)
    for a, y, r in ((0.5, 0.5, 0.5), (-0.5, 0.1, 0.36), (0.15, -0.55, 0.3), (2.6, 0.3, 0.5), (3.6, -0.2, 0.4)):  # des cratères
        m.tour("JauneN", [(r, 0), (0, 0.05)], T(0, 8.7, -3.4) @ RY(a) @ RX(-y) @ T(0, 0, -1.76) @ RX(-pi / 2), 9)


@modele
def Lanterne(m):
    m.tour("Violet", [(0.85, 0), (0.85, 0.14), (0.6, 0.26), (0.6, 0.32)], seg=12)
    m.tour("CremeN", [(0.42, 0.3), (0.52, 0.55), (0.52, 1.05), (0.42, 1.28)], seg=12)
    for a, x, z in cercle(4, 0.58, 0.5):
        m.tube("Dore", [(x, 0.28, z), (x, 1.32, z)], 0.06, seg=5)
    m.tour("Violet", [(0.74, 1.28), (0.72, 1.38), (0.3, 1.62), (0, 1.66)], seg=12)
    m.anneau("Dore", 0.2, 0.045, T(0, 1.84, 0), 12, 5)


vue("coins_ronde", (17, 9, 84), (0, 1.5, 107), 30)
vue("coins_ronde_haut", (3, 26, 84), (0, 0, 107), 30)
vue("coins_balcon", (-62.5, 5.2, 104.5), (-20, 14, -20), 30)
vue("coins_lune", (-94, 9, 22), (-110, 3.5, 41), 32)
vue("coins_lanterne", (102, 7, -17), (113.5, 1.2, -30.5), 32)
vue("coins_lampions", (103, 6, 19), (113.5, 3, 32.5), 32)
vue("coins_lucioles", (-104, 6, 103), (-115, 1, 115), 32)
vue("coins_coussin", (3, 5, 100), (-3.5, 0.8, 108.5), 45)
for x, z, r in ((0, 107, 15), (-58, 90, 11), (-109, 40, 12), (113, -30, 8), (113, 32, 8), (-115, 115, 7)):
    lampe(x, 9, z, (1, 0.82, 0.6), 110 * r, 9)

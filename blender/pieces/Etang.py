"""L'étang : l'eau, son bord de pierre, le ponton, des nénuphars, des lanternes qui flottent et les petits canards."""

from outils import *

BORD = [(-8, -34), (8, -34), (17, -25), (17, 25), (8, 34), (-8, 34), (-17, 25), (-17, -25)]


@modele
def Etang(m):
    h = random.Random(12)
    m.ajoute("Eau", [(x, 0.6, z) for x, z in BORD], [list(range(8))[::-1]])
    # Une bande plus claire au bord, et quelques rides : l'eau n'est pas un aplat.
    n = [(x * 0.93, z * 0.965) for x, z in BORD]
    m.ajoute("EauC", [(x, 0.63, z) for x, z in BORD] + [(x, 0.63, z) for x, z in n], [[i, 8 + i, 8 + (i + 1) % 8, (i + 1) % 8] for i in range(8)])
    for i in range(16):
        x, z, l = h.uniform(-12, 12), h.choice((-1, 1)) * h.uniform(12, 30), h.uniform(1.2, 3)
        m.ajoute("EauC", [(x - l, 0.64, z), (x, 0.64, z - 0.22), (x + l, 0.64, z), (x, 0.64, z + 0.22)], [[3, 2, 1, 0]])
    for a, b in zip(BORD, BORD[1:] + BORD[:1]):  # des pierres de taille, à angles vifs
        long = math.dist(a, b)
        n, sens = round(long / 2.6), math.atan2(b[0] - a[0], b[1] - a[1])
        for i in range(n):
            t = (i + 0.5) / n
            if a[0] == b[0] == -17 and abs(a[1] + (b[1] - a[1]) * t) < 5:
                continue  # le ponton passe là
            haut = h.uniform(0.95, 1.25)
            m.boite("Pierre", h.uniform(1.3, 1.6), haut, long / n - 0.12, T(a[0] + (b[0] - a[0]) * t, haut / 2, a[1] + (b[1] - a[1]) * t) @ RY(sens), 0.12, 1)
    # Le ponton : des planches en travers, sur des pilotis
    for x0, x1, demi, y in ((-19, -17, 4, 0.6), (-17, -3.5, 4, 1.2), (-3.5, 13.5, 9.5, 1.2)):
        n = round((x1 - x0) / 1.05)
        for i in range(n):
            pas = (x1 - x0) / n
            m.boite("Planche" if h.random() < 0.7 else "Bois", pas - 0.1, 0.24, 2 * demi + h.uniform(-0.2, 0.3), T(x0 + (i + 0.5) * pas, y - 0.12, 0), 0)
        for z in (-demi + 0.3, demi - 0.3):
            m.boite("Buche", x1 - x0, 0.5, 0.4, T((x0 + x1) / 2, y - 0.45, z), 0)
    for x, z in ((-3, -9.4), (13, -9.4), (13, 9.4), (-3, 9.4)):
        m.boite("Buche", 0.8, 2.3, 0.8, T(x, 1.15, z), 0.1, 1)
    # Nénuphars
    for i in range(14):
        x, z, r = h.uniform(-13, 13), h.choice((-1, 1)) * h.uniform(13, 31), h.uniform(0.7, 1.2)
        if abs(x) + abs(z) < 37:
            a0 = h.uniform(0, 6)
            m.ajoute("Feuille2", [(0, 0.68, 0)] + [(r * sin(a0 + j * 0.8), 0.67, r * cos(a0 + j * 0.8)) for j in range(8)], [[0, j + 1, j + 2] for j in range(7)], T(x, 0, z))
            for j in range(6) if i % 3 == 0 else ():
                m.ajoute("PastelRose", [(0, 0, 0), (0.18, 0.2, 0.3), (0, 0.34, 0.62), (-0.18, 0.2, 0.3)], [[0, 1, 2, 3]], T(x, 0.7, z) @ RY(j * pi / 3))
    # Des lanternes de papier posées sur l'eau
    for x, z in ((-11, -16), (9, -28), (11, -14), (-10, 28), (-12, 17), (12, 22)):
        M = T(x, 0.6, z) @ RY(x)
        m.boite("Buche", 1.5, 0.16, 1.5, M @ T(0, 0.1, 0), 0)
        m.boite("ChaudN", 0.95, 1.1, 0.95, M @ T(0, 0.75, 0), 0)
        for sx in (-0.52, 0.52):
            for sz in (-0.52, 0.52):
                m.boite("Rouge", 0.12, 1.3, 0.12, M @ T(sx, 0.8, sz), 0)


@modele
def LanternePonton(m):
    """Un poteau et sa lanterne, qui pend du côté -X."""
    m.boite("Grenat", 0.5, 6.4, 0.5, T(0, 3.2, 0), 0.06, 1)
    m.boite("Grenat", 1.9, 0.3, 0.3, T(-0.75, 6.4, 0), 0.05, 1)
    m.boite("Dore", 0.1, 0.4, 0.1, T(-1.4, 6.1, 0), 0)
    m.boite("Dore", 1.1, 0.2, 1.1, T(-1.4, 5.85, 0), 0)
    m.boite("ChaudN", 0.8, 1, 0.8, T(-1.4, 5.25, 0), 0)
    m.boite("Dore", 1.1, 0.2, 1.1, T(-1.4, 4.65, 0), 0)


@modele
def PetitCanard(m):
    """Un canard de bain. Il avance vers -Z ; l'eau est à y = 0."""
    m.boule("Jaune", 0.95, T(0, 0.45, 0.1) @ E(0.95, 0.72, 1.25), 9, 6)
    m.boule("Jaune", 0.62, T(0, 1.35, -0.65), 9, 6)
    m.tour("Jaune", [(0.34, 0), (0, 0.8)], T(0, 0.75, 1.05) @ RX(0.7), 5)
    m.boite("Braise", 0.44, 0.16, 0.46, T(0, 1.28, -1.3), 0.05, 1)
    for s in (-1, 1):
        m.boule("Noir", 0.1, T(s * 0.3, 1.5, -1.16), 6, 4)
        m.boule("Jaune", 0.5, T(s * 0.85, 0.6, 0.25) @ E(0.4, 0.62, 1), 7, 5)


vue("etang", (118, 15, 30), (158, 1, 2), 26)
lampe(168.5, 6.4, 6, (1, 0.82, 0.6), 900)

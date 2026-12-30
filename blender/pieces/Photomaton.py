"""Photomaton : une cabine ronde et ouverte, son rideau tiré, et une bande de photos géante en guise de vitrine."""

from outils import *


def _tete(m, M, peau="Jaune"):
    """Un petit bonhomme en relief, sans visage : tête et épaules."""
    m.boule(peau, 0.44, M @ E(1, 1, 0.45), 16, 7)


def _yeux(m, M, x=0.16, y=0.08, r=0.055):
    for s in (-1, 1):
        m.boule("Noir", r, M @ T(s * x, y, -0.2) @ E(1, 1.3, 0.5), 8, 6)


def _sourire(m, M, l=0.2, y=-0.13, creux=0.1):
    m.tube("Noir", [(l * cos(pi * i / 8), y - creux * sin(pi * i / 8), -0.2) for i in range(0, 9, 2)], 0.03, M, 5)


@modele
def Photomaton(m):
    # La caisse : quatre murs, et l'ouverture devant, de x = -3,2 à x = 5,8
    m.boite("Dore", 12.9, 0.3, 6.9, T(0, 0.15, 0.1), 0.12)
    m.boite("Canard", 12.4, 9, 0.35, T(0, 4.8, 3.2), 0.16)
    for s in (-1, 1):
        m.boite("Canard", 0.5, 9, 6.3, T(s * 6, 4.8, 0.1), 0.2)
        for z in (-3, 3.25):
            m.cyl("Blanc", 0.42, 9, T(s * 6.05, 4.8, z), 12)
            m.cyl("Dore", 0.55, 0.5, T(s * 6.05, 0.55, z), 12)
        for i, (y, r) in enumerate(((2.6, 0.7), (4.9, 1), (7.2, 0.7))):  # trois étoiles sur chaque côté
            m.etoile("Blanc" if i != 1 else "Jaune", r, 0.14, T(s * 6.27, y, 0.1) @ RY(pi / 2) @ RZ(0.2 * (i - 1)))
    m.boite("Canard", 3, 9, 0.4, T(-4.75, 4.8, -2.95), 0.18)
    m.boite("Canard", 9.4, 1.5, 0.4, T(1.5, 8.55, -2.95), 0.18)
    m.boite("Grenat", 11.5, 2, 2.4, T(0, 1.3, 1.8), 0.16)
    for y in (0.75, 2.24):
        m.boite("Dore", 11.5, 0.14, 0.14, T(0, y, 0.6), 0.05, 1)

    # Le toit, deux gros coussins, et l'enseigne des deux côtés
    m.boite("Grenat", 13.8, 1, 7.8, T(0, 9.8, 0.1), 0.45, 3)
    m.boite("Grenat", 10.4, 0.7, 5, T(0, 10.5, 0.1), 0.32)
    m.boite("Blanc", 13.3, 0.16, 7.3, T(0, 9.28, 0.1), 0.06, 1)
    for M in (T(0, 12, -0.6), T(0, 12, 0.6) @ RY(pi)):
        m.enseigne("PHOTOS", 9, 2.8, "JauneN", "Rouge", M)
    for s in (-1, 1):
        m.boule("ChaudN", 0.3, T(s * 6, 10.65, -2.6), 10, 6)

    # Le rideau : une tringle, une frise de festons, et les plis tirés sur le côté par une cordelière
    m.tube("Dore", [(-3.3, 7.95, -2.55), (5.8, 7.95, -2.55)], 0.1)
    n, l = 9, 9.1 / 9
    for i in range(n):
        x = -3.25 + l * (i + 0.5)
        feston = [(x - l / 2, 0.35), (x + l / 2, 0.35)] + [(x + l / 2 * cos(a * pi / 8), -0.12 - 0.42 * sin(a * pi / 8)) for a in range(9)]
        m.extr("Rideau" if i % 2 else "Blanc", feston[::-1], 0.14, T(0, 7.85, -2.75))
    for i in range(6):
        haut, serre = 4.15 + 0.29 * i, 5.12 + 0.075 * i
        pts = courbe((haut, 7.8, -2.5), (haut + 0.1, 5, -2.5), (serre, 3.5, -2.5), 5) + courbe((serre, 3.4, -2.5), (serre - 0.05, 2, -2.5), (haut + 0.45, 0.35, -2.5), 4)
        m.tube("Rideau" if i % 2 else "Rideau2", pts, [0.17, 0.18, 0.18, 0.17, 0.14, 0.1, 0.1, 0.13, 0.16, 0.18, 0.2], seg=6)
    m.anneau("Dore", 0.34, 0.07, T(5.3, 3.45, -2.5) @ RX(pi / 2) @ E(1, 0.75, 1), 12, 5)
    m.boule("Dore", 0.14, T(4.95, 3.3, -2.72), 8, 6)

    # Sur la façade : quatre photos géantes, une par pose
    m.boite("Creme", 2.4, 7.9, 0.18, T(-4.75, 4.75, -3.2), 0.07)
    fonds = ("Rouge", "Grenat", "Jaune", "Canard")
    for k in range(4):
        M = T(-4.75, 7.6 - 1.9 * k, -3.3)
        m.boite(fonds[k], 2.05, 1.68, 0.1, M, 0.04)
        if k == 0:  # drôle : les oreilles, un clin d'œil et la langue
            _tete(m, M @ T(0, -0.16, 0) @ RZ(0.15))
            for s in (-1, 1):
                m.tube("Creme", [(s * 0.2, 0.16, -0.05), (s * 0.27, 0.42, -0.08), (s * 0.32, 0.66, -0.05)], [0.09, 0.11, 0.07], M, 8)
            m.boule("Noir", 0.06, M @ T(-0.19, -0.05, -0.2) @ E(1, 1.3, 0.5), 8, 6)
            m.tube("Noir", [(0.08, -0.05, -0.2), (0.16, 0, -0.21), (0.25, -0.05, -0.19)], 0.028, M, 5)
            _sourire(m, M @ T(0, -0.12, 0))
            m.boule("Rouge", 0.09, M @ T(0.03, -0.42, -0.2) @ E(0.9, 1.2, 0.5), 10, 6)
        elif k == 1:  # cool : les lunettes de soleil et le sourire en coin
            _tete(m, M @ T(0, -0.08, 0) @ RZ(-0.12))
            for s in (-1, 1):
                m.boite("Noir", 0.32, 0.22, 0.08, M @ T(s * 0.19, 0.03, -0.22), 0.07)
            m.boite("Noir", 0.76, 0.05, 0.06, M @ T(0, 0.12, -0.21), 0.02, 1)
            m.tube("Noir", [(-0.15, -0.24, -0.19), (0, -0.28, -0.2), (0.17, -0.19, -0.19)], 0.03, M, 5)
        elif k == 2:  # surpris : de grands yeux, la bouche en O, les mains sur les joues
            _tete(m, M @ T(0, -0.08, 0) @ E(0.95, 1.08, 1), "Creme")
            for s in (-1, 1):
                m.boule("Blanc", 0.13, M @ T(s * 0.17, 0.08, -0.17) @ E(1, 1.2, 0.5), 10, 7)
                m.boule("Noir", 0.055, M @ T(s * 0.17, 0.08, -0.24) @ E(1, 1.2, 0.5), 8, 6)
                m.boule("Grenat", 0.15, M @ T(s * 0.45, -0.22, -0.14) @ E(0.8, 1.2, 0.6), 10, 7)
            m.boule("Noir", 0.1, M @ T(0, -0.26, -0.18) @ E(0.8, 1.2, 0.4), 10, 7)
        else:  # saut : les bras en l'air, les yeux plissés, une étoile
            m.boite("Rouge", 0.5, 0.5, 0.2, M @ T(0, -0.52, -0.06), 0.12)
            _tete(m, M @ T(0, 0, 0) @ E(0.85, 0.85, 1))
            for s in (-1, 1):
                m.tube("Rouge", [(s * 0.2, -0.42, -0.06), (s * 0.5, -0.14, -0.08), (s * 0.66, 0.24, -0.06)], [0.09, 0.09, 0.08], M, 8)
                m.boule("Jaune", 0.11, M @ T(s * 0.69, 0.33, -0.07) @ E(1, 1, 0.7), 8, 6)
                m.tube("Noir", [(s * 0.08, 0.05, -0.19), (s * 0.15, 0.11, -0.2), (s * 0.22, 0.05, -0.18)], 0.026, M, 5)
            _sourire(m, M @ T(0, 0.02, 0), 0.16)
            for s in (-1, 1):
                m.etoile("Blanc", 0.14, 0.05, M @ T(s * 0.82, -0.5, -0.07))

    # Derrière, un gros appareil photo : on sait ce que c'est, même en venant de la fête
    M = T(0, 4.9, 3.45) @ RY(pi)
    m.boite("Creme", 5, 3.3, 0.5, M, 0.24)
    m.boite("Rouge", 5, 0.8, 0.54, M @ T(0, 0.55, 0), 0.12)
    m.boite("Creme", 1.7, 0.7, 0.46, M @ T(0, 1.85, 0), 0.2)
    m.boite("Dore", 0.8, 0.35, 0.4, M @ T(-1.7, 1.8, 0), 0.14)
    m.boule("Jaune", 0.3, M @ T(1.75, 1.05, -0.26) @ E(1.2, 0.8, 0.5), 12, 8)
    m.cyl("Sombre", 1.25, 0.34, M @ T(0, -0.1, -0.35) @ RX(pi / 2), 24)
    m.anneau("Blanc", 1.2, 0.12, M @ T(0, -0.1, -0.5), 24, 6)
    m.cyl("Canard", 0.78, 0.3, M @ T(0, -0.1, -0.45) @ RX(pi / 2), 20)
    m.boule("Blanc", 0.16, M @ T(-0.3, 0.22, -0.6) @ E(1, 1, 0.4), 8, 6)

    # Dedans : la lampe du plafond
    m.cyl("Dore", 0.5, 0.2, T(1.1, 9.15, -1.6), 16)
    m.boule("ChaudN", 0.42, T(1.1, 8.8, -1.6), 12, 7)


vue("photomaton", (23.6, 6, 82), (29, 6, 62.5), 28)
vue("photomaton_dos", (40, 6, 43), (29.5, 6, 63), 28)
lampe(27.4, 8.2, 63.6, (1, 0.83, 0.65), 260, 0)
lampe(26.4, 13, 70, (1, 0.86, 0.72), 900, 5)

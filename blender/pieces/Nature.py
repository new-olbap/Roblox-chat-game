"""Arbres ronds et buissons."""

from outils import *


@modele
def Arbre(m):
    m.cyl("Buche", 0.8, 5, T(0, 2.5, 0), 9, 0.55)
    for k, r, x, y, z in (
        ("Feuille", 3.6, 0, 8, 0), ("Feuille", 2.6, 2.2, 6.6, 0.9), ("Feuille", 2.7, -2, 6.8, 1),
        ("Feuille2", 2.5, 0.2, 10.2, -0.6), ("Feuille3", 2.5, 0.2, 6.4, -2.2),
    ):  # fmt: skip
        m.boule(k, r, T(x, y, z), 12, 8)


@modele
def Buisson(m):
    for k, r, x, y, z in (("Feuille", 1.5, 0, 1.1, 0), ("Feuille2", 1.15, 1.1, 0.8, 0.4), ("Feuille3", 1.2, -1.1, 0.8, 0.2)):
        m.boule(k, r, T(x, y, z), 10, 7)
    for i in range(5):
        m.boule(("Rouge", "Jaune", "Blanc")[i % 3], 0.2, T(1.4 * sin(i * 1.3), 1.9 - 0.2 * (i % 2), 1.2 * cos(i * 1.3)), 6, 4)

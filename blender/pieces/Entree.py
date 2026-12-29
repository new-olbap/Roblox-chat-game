"""Arche de l'entrée."""

from outils import *


@modele
def Arche(m):
    for s in (-1, 1):
        M = T(s * 15, 0, 0)
        m.tour(["Violet", "Rose"], [(3.1, 0), (3.1, 1.6), (2.7, 2)], M, 16)
        m.tour("Dore", [(3.2, 1.7), (3.3, 1.95), (2.4, 2.4), (1.7, 2.8)], M, 24)
        m.tour("Blanc", [(1.5, 2.6), (1.35, 20.5)], M, 24)
        for p in (0, pi):
            m.tube("RoseN", [(1.56 * sin(p + i * 0.32), 3 + i * 0.24, 1.56 * cos(p + i * 0.32)) for i in range(73)], 0.2, M, 6)
        m.tour("Dore", [(1.4, 20), (2.2, 20.7), (2.4, 21.2), (1.6, 21.7)], M, 24)
        m.boule("JauneN", 1.9, T(s * 15, 23.4, 0), 20, 14)
        m.tour("Dore", [(0.6, 25), (0.8, 25.3), (0.2, 25.8), (0, 26.6)], M, 12)
    for R, k, r in ((15.6, "Violet", 0.7), (17.2, "CyanN", 0.28), (14.2, "RoseN", 0.28)):
        m.tube(k, [(R * cos(a * pi / 28), 20.6 + R * 0.5 * sin(a * pi / 28), 0) for a in range(29)], r)
    for i in range(1, 18):
        a = i * pi / 18
        m.boule(NEONS[i % 3], 0.42, T(15.6 * cos(a), 20.6 + 7.8 * sin(a), -0.8), 8, 6)
        m.boule(NEONS[i % 3], 0.42, T(15.6 * cos(a), 20.6 + 7.8 * sin(a), 0.8), 8, 6)
    m.etoile("JauneN", 3.2, 0.9, T(0, 30.6, 0))
    m.boite("Sombre", 27, 6, 1.6, T(0, 21, 0), 0.7, 3)
    for r in (0, pi):
        m.enseigne("FÊTE FORAINE", 27, 6, "JauneN", "RoseN", RY(r) @ T(0, 21, -0.6))


vue("entree", (3, 6, 30), (0, 18, 62), 20)

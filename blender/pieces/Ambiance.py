"""Ballons au vent et faisceaux du spectacle de lumières. Le ciel est réglé dans jeu/carte/Ambiance.luau."""

from outils import *


@modele
def Ballon(m):
    """Tenu en (0, 0, 0) par le bas de sa ficelle."""
    m.tour("Var", [(0, 5.52), (0.26, 5.5), (0.1, 5.78), (0.52, 6.12), (0.92, 6.72), (1.08, 7.4), (0.96, 8.04), (0.67, 8.5), (0.32, 8.74), (0, 8.8)], seg=18)
    m.tube("Blanc", courbe((0, 0, 0), (0.16, 2.8, 0), (0, 5.6, 0), 4), 0.045, seg=4)
    m.boule("Blanc", 0.2, T(-0.52, 8.02, -0.66) @ RZ(0.5) @ E(0.7, 1.3, 0.4), 6, 4)  # le reflet qui fait « ballon »


@modele
def Poids(m):
    m.tour("Dore", [(0, 0), (0.66, 0), (0.72, 0.2), (0.22, 0.8), (0, 0.96)], seg=12)


@modele
def Faisceau(m):
    """Cône de lumière de 260 studs, ouvert en haut. La carte le pose 200 fois plus petit : client/Spectacle.luau l'agrandit."""
    for r in (4, 8):  # deux cônes l'un dans l'autre : le milieu paraît plus lumineux que les bords
        m.tour("VarN", [(0.4, 0), (r, 260)], seg=12)


vue("ballons", (4, 5.5, 46), (-10, 8, 31), 26)

"""Écran des débats."""

from outils import *


@modele
def EcranDebat(m):
    for s in (-1, 1):
        m.tour("Violet", [(2.4, 0), (2.4, 0.7), (1.2, 1.3), (0.9, 8)], T(s * 17, 0, 0.4), 18)
        m.tour("Dore", [(2.45, 0.6), (2.55, 0.8), (2.2, 1)], T(s * 17, 0, 0.4), 18)
        m.boule("JauneN", 1.3, T(s * 20.4, 25.4, 0))
        m.tour("Rose", [(1, 6.6), (1, 25)], T(s * 20.4, 0, 0.2), 16)
        m.tour("Dore", [(1, 6.4), (1.4, 6), (0, 5.2)][::-1], T(s * 20.4, 0, 0.2), 16)
    m.boite("Nuit", 41, 18, 1, T(0, 16, 0.9), 0.4)
    m.tube("RoseN", [(-20, 7.2, -0.6), (20, 7.2, -0.6)], 0.3)
    m.tube("Rose", [(-20, 7, 0), (20, 7, 0)], 0.8)
    m.tube("Rose", [(20 * cos(a * pi / 24), 24.7 + 3.4 * sin(a * pi / 24), 0) for a in range(25)], 0.8)
    m.tube("CyanN", [(20 * cos(a * pi / 24), 25.4 + 3.8 * sin(a * pi / 24), -0.6) for a in range(25)], 0.24, seg=6)
    for i in range(1, 16):
        a = i * pi / 16
        m.boule("JauneN", 0.42, T(20 * cos(a), 24.7 + 3.4 * sin(a), -0.85), 8, 6)
    m.extr("Violet", [(-19, 24.4)] + [(20 * cos(a * pi / 24), 24.7 + 3.4 * sin(a * pi / 24)) for a in range(23, 0, -1)] + [(19, 24.4)], 0.7, T(0, 0, 0.2))
    for s, k in ((1, "RoseN"), (-1, "CyanN")):
        bulle = [(2.1 * cos(t), 1.5 * sin(t)) for t in [i * 2 * pi / 20 for i in range(20)]]
        m.extr(k, bulle, 0.5, T(s * 2.4, 26.3, -1))
        m.extr(k, [(s * 0.3, -1.2), (s * 1.3, -1), (s * 1.4, -2.2)][:: -1 if s > 0 else 1], 0.5, T(s * 2.4, 26.3, -1))
        for j in (-1, 0, 1):
            m.boule("Sombre", 0.24, T(s * 2.4 + j * 0.8, 26.3, -1.3), 8, 6)


vue("debat", (-37, 9, 20), (-66, 14.5, 36), 20)
lampe(-50, 22, 22, (0.8, 0.8, 1), 9000, 12)

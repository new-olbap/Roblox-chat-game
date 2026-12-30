"""Grande roue : ce qui tourne, ce qui ne tourne pas, une cabine."""

from outils import *


@modele
def RoueTourne(m):
    for d in (-5, 5):
        m.anneau("Rouge", 34, 0.55, T(0, 0, d), 72)
        m.anneau("RougeN", 34.7, 0.24, T(0, 0, d * 1.06), 72, 6)
        m.anneau("Grenat", 24, 0.34, T(0, 0, d), 60, 6)
        m.anneau("Blanc", 36, 0.24, T(0, 0, d), 60, 6)
        for i in range(24):  # aucun rayon ni croisillon à hauteur des yeux d'une cabine arrêtée en haut : la vue reste libre
            a = (i + 0.5) * pi / 12
            u = lambda r, b=a: (r * cos(b), r * sin(b), d)
            m.tube("Blanc" if i % 2 else "Canard", [u(2.4), u(34)], 0.26, seg=6)
            m.tube("Blanc", [u(34), u(36, a + pi / 24)], 0.16, seg=5)
            m.tube("Blanc", [u(36, a + pi / 24), u(34, a + pi / 12)], 0.16, seg=5)
        s = 1 if d > 0 else -1
        M = T(0, 0, d) @ RX(s * pi / 2)
        m.tour(["Rouge", "Blanc"], [(6.4, -0.1), (6.2, 0.5), (3.2, 1.1)], M, 24)
        m.tour("Dore", [(6.5, -0.2), (6.7, 0.1), (6.4, 0.4)], M, 32)
        m.tour("Dore", [(3.3, 1), (3.1, 1.4), (1.6, 1.9), (0, 2)], M, 24)
        for a, x, y in cercle(6, 5):
            m.boule("ChaudN", 0.34, T(x, y, d + s * 0.75), 8, 6)
    for i in range(12):  # relient les deux cercles grenat, plus bas que le fond des cabines
        a = i * pi / 6
        m.tube("Grenat", [(24 * cos(a), 24 * sin(a), -5), (24 * cos(a), 24 * sin(a), 5)], 0.22, seg=6)
    m.cyl("Dore", 1.7, 16, RX(pi / 2), 20)


@modele
def AmpoulesRoue(m):
    """Un rayon d'ampoules, posé 12 fois : le jeu les allume en vague."""
    for d in (-5, 5):
        for r, t, z, u, v in ((34, 1.1, 1.16, 10, 7), (24, 0.7, 1.1, 8, 6), (14, 0.55, 1.06, 8, 6)):
            m.boule("VarN", t, T(r, 0, d * z), u, v)


@modele
def RoueSupport(m):
    for d in (-1, 1):
        for s in (-1, 1):
            a, b = V((0, 43, d * 8.2)), V((s * 20, 0, d * 11))
            m.tube("Canard", [a, a.lerp(b, 0.5), b], [0.95, 1.15, 1.4], seg=12)
            m.tube("CanardN", [a + V((0, 0, d * 1.1)), b + V((0, 1, d * 1.5))], 0.18, seg=6)
            m.tour("Grenat", [(3, 0), (3, 1), (2.2, 1.6), (1.4, 2.2)], T(*b), 18)
            m.tour("Dore", [(3.05, 0.9), (3.15, 1.1), (2.9, 1.3)], T(*b), 18)
            for t in (0.4, 0.75):
                p = a.lerp(b, t)
                m.boule("ChaudN", 0.45, T(p.x, p.y, p.z + d * 1.25), 8, 6)
        for t in (0.45, 0.78):
            m.tube("Canard", [tuple(V((0, 43, d * 8.2)).lerp(V((s * 20, 0, d * 11)), t)) for s in (-1, 1)], 0.6)
        m.tour("Dore", [(2.6, -1.2), (2.8, 0), (2.4, 1.2), (0, 1.5)], T(0, 43, d * 8.4) @ RX(d * pi / 2), 24)
    m.boite("Grenat", 26, 1, 12, T(0, 0.52, 22), 0.3, 3)
    m.boite("Dalle", 24.8, 0.2, 10.8, T(0, 1.02, 22), 0.08)
    m.boite("Canard", 26.2, 0.24, 0.24, T(0, 0.75, 28), 0.08, 1)
    m.boite("Grenat", 12, 0.34, 1.2, T(0, 0.17, 28.7), 0.1)
    for s in (-1, 1):
        for z in (17, 22, 27):
            m.tour("Blanc", [(0.3, 1), (0.24, 4.3)], T(s * 12.4, 0, z), 10)
            m.boule("ChaudN", 0.42, T(s * 12.4, 4.6, z), 10, 7)
        m.tube("Dore", [(s * 12.4, 4, 17), (s * 12.4, 3.6, 19.5), (s * 12.4, 4, 22), (s * 12.4, 3.6, 24.5), (s * 12.4, 4, 27)], 0.15)


@modele
def Cabine(m):
    m.tube("Dore", [(0, 0, -5.4), (0, 0, 5.4)], 0.34, seg=10)
    for z in (-3.7, 3.7):
        m.tube("Dore", [(0, 0, z), (0, 1.5, z * 0.95)], 0.24, seg=8)
        for s in (-1, 1):
            m.tube("Blanc", courbe((s * 3.5, 0.75, z * 0.8), (s * 4.7, -2, z * 0.86), (s * 3.7, -5, z * 0.72), 8), 0.18, seg=6)
    m.tour(["Var", "Var", "Blanc"], [(3.2, -7), (4, -6.4), (4.55, -5.2), (4.75, -4), (4.8, -3.4)], seg=24)
    m.tour("Var", [(4.5, -3.5), (4.2, -5), (3.7, -6.1), (0, -6.15)][::-1], E(1, 1, 1), 24)
    m.tour("Dore", [(4.55, -3.6), (4.95, -3.55), (5, -3.3), (4.8, -3.15), (4.5, -3.2)], seg=28)
    m.tour("Var", [(4.62, -5.1), (4.76, -4.95), (4.72, -4.75)], seg=28)
    m.tour("Dore", [(0, -7.8), (0.5, -7.5), (0.8, -7.1), (3.25, -6.95)], seg=20)
    toit = T(0, 1.4, 0)  # assis, on a les yeux à -1,5 : le bord du toit et ses ampoules restent au-dessus de l'horizon
    m.tour(["Var", "Blanc"], [(5.3, -0.9), (4.6, -0.1), (3, 0.7), (1.2, 1.25), (0, 1.45)], toit, 24)
    m.tour(["Var", "Blanc"], [(0, 1.2), (3, 0.45), (5.2, -1.05), (5.3, -0.9)], toit, 24)
    m.tour("Dore", [(5.25, -1.1), (5.45, -0.95), (5.25, -0.75)], toit, 24)
    m.boule("ChaudN", 0.5, toit @ T(0, 1.85, 0))
    for a, x, z in cercle(6, 5.3):
        m.boule("ChaudN", 0.24, toit @ T(x, -1.3, z), 8, 6)
    for s in (-1, 1):
        m.boite("Creme", 1.9, 0.55, 5.4, T(s * 2.55, -5.25, 0), 0.22, 3)
        m.boite("Creme", 0.5, 1.7, 5.2, T(s * 3.6, -4.2, 0) @ RZ(-s * 0.12), 0.2, 3)


vue("roue", (26, 14, -42), (0, 34, -94), 22)
lampe(0, 30, -74, (1, 0.72, 0.55), 12000, 20)
lampe(0, 75, -94, (1, 0.88, 0.7), 230, 0)  # la cabine du haut : dans le jeu, chaque passager a sa lumière

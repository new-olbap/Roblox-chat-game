"""Carrousel : ce qui tourne, ce qui ne tourne pas, les lumières du toit, un cheval, un anneau à attraper."""

from outils import *

TOIT = [(21, 18), (17, 19.8), (12.5, 22.2), (8, 25.2), (4, 28.2), (1.4, 29.6)]  # (rayon, hauteur), du bord au sommet


@modele
def CarrouselBase(m):
    m.tour(["Rose", "Rose", "Blanc"], [(22, 0), (22, 0.9), (21.4, 1.35)], seg=48)
    m.tour("Dore", [(21.4, 1.3), (21.7, 1.5), (21.2, 1.68), (0, 1.62)], seg=64)
    m.tour("CyanN", [(22, 0.42), (22.2, 0.56), (22, 0.7)], seg=64)
    m.boite("Violet", 10, 1, 16, T(26.2, 0.52, 0), 0.3, 3)
    m.boite("Dalle", 9, 0.2, 14.8, T(26.2, 1.02, 0), 0.08)
    for s in (-1, 1):
        m.tour("Dore", [(0.4, 1), (0.3, 4.4)], T(25.5, 0, s * 7.2), 10)
        m.boule("JauneN", 0.5, T(25.5, 4.8, s * 7.2), 10, 7)


@modele
def CarrouselTourne(m):
    m.tour(["Bois", "Creme"], [(20.6, 1.7), (20.6, 2.1), (0, 2.1)], seg=48)
    m.tour("Dore", [(20.6, 1.75), (20.9, 1.95), (20.6, 2.15)], seg=64)
    m.tour(["Violet", "Cyan"], [(4.4, 2), (4.4, 16.8)], seg=16)
    m.tour("Dore", [(4.4, 2), (5.1, 2.2), (5.1, 2.9), (4.4, 3.3)], seg=32)
    m.tour("Dore", [(4.4, 15), (5.2, 15.6), (5.6, 16.6), (4.4, 17)], seg=32)
    for a, x, z in cercle(8, 4.55, 0.5):
        M = T(x, 0, z) @ RY(a)
        m.boite("Dore", 2.1, 6.6, 0.3, M @ T(0, 9, 0), 0.14)
        m.boite("Blanc", 1.5, 6, 0.36, M @ T(0, 9, 0.05), 0.12)
        m.etoile("JauneN", 0.8, 0.3, M @ T(0, 13.6, 0.1))
    m.tour(["Rose", "Blanc"], TOIT, seg=32)
    m.tour("Creme", [(1.4, 29), (4, 27.8), (12.5, 21.8), (21, 17.6)], seg=32)
    m.tour("Dore", [(20.9, 17.7), (21.4, 18), (21.2, 18.4), (20.7, 18.3)], seg=64)
    m.tour("Dore", [(1.7, 29.3), (2.1, 29.8), (1, 30.4), (0.6, 31.6), (1.2, 32.2), (0.5, 33)], seg=20)
    m.boule("JauneN", 1.1, T(0, 33.8, 0))
    m.tube("Dore", [(0, 34.8, 0), (0, 38, 0)], 0.12, seg=6)
    m.extr("Rose", [(0, 0), (3, -0.9), (0, -1.8)][::-1], 0.12, T(0, 38, 0))
    n = 32
    for i in range(n):
        a = (i + 0.5) / n * 2 * pi
        l = 2 * 21 * tan(pi / n)
        M = RY(a) @ T(0, 17.9, 21.05)
        feston = [(l / 2, 0.1), (-l / 2, 0.1)] + [(-l / 2 + l * k / 8, -1.4 - 1.1 * sin(pi * k / 8)) for k in range(9)]
        m.extr("Cyan" if i % 2 else "Jaune", feston, 0.25, M)
        m.boule("Dore", 0.22, M @ T(0, -2.6, 0), 6, 4)
    for i in range(12):  # la barre de chaque cheval monte et descend dans ce fourreau
        r, haut = (11, 22.9) if i % 2 else (16.5, 19.9)
        m.tour("Dore", [(0.4, 17.7), (0.58, 17.85), (0.42, 18.2), (0.42, haut)], RY(i * pi / 6) @ T(-0.9, 0, -r), 8)


@modele
def AmpoulesCarrousel(m):
    """Un seizième des lumières, posé 16 fois : le jeu les allume en vague."""
    for a in (-pi / 32, pi / 32):
        m.boule("VarN", 0.34, RY(a) @ T(0, 18.2, 21.5), 8, 6)  # autour du toit, pour ceux qui regardent
        m.boule("VarN", 0.42, RY(a) @ T(0, 17.2, 19.9), 6, 5)  # dessous, pour les cavaliers
    m.tube("VarN", [(0, y + 0.28, r) for r, y in TOIT[:-1]], 0.18, seg=4)
    m.tube("VarN", [(0, 26.1, 6), (0, 21.5, 12.5), (0, 17.6, 20.4)], 0.32, seg=4)  # la même sous le toit
    for v in range(6):  # au bord des miroirs
        m.boule("VarN", 0.17, T(0, 6.2 + v * 1.1, 4.78), 5, 4)
    m.tube("VarN", [(20.75 * sin(a), 2.16, 20.75 * cos(a)) for a in [(k - 2) * pi / 32 for k in range(5)]], 0.18, seg=4)


@modele
def Cheval(m):
    m.argile(
        "Var",
        [
            ([(0, 0.1, 1.5), (0, 0.05, 0.2), (0, 0.25, -1.2)], [1.08, 0.92, 1.02]),
            ([(0, 0.6, -1.5), (0, 1.9, -2.1), (0, 3, -2.5)], [0.85, 0.62, 0.52]),
            ([(0, 3.1, -2.5), (0, 2.75, -3.3), (0, 2.35, -4)], [0.6, 0.46, 0.36]),
            ([(0.55, -0.3, -1.5), (0.62, -1.3, -2.5), (0.62, -2.1, -1.9)], [0.45, 0.3, 0.25]),
            ([(-0.55, -0.3, -1.5), (-0.62, -1.5, -1.9), (-0.62, -2.6, -1.6)], [0.45, 0.3, 0.25]),
            ([(0.6, -0.3, 1.7), (0.66, -1.2, 2.3), (0.66, -2.2, 2.9)], [0.55, 0.33, 0.26]),
            ([(-0.6, -0.3, 1.7), (-0.66, -1.4, 1.7), (-0.66, -2.5, 2.2)], [0.55, 0.33, 0.26]),
            ([(0.32, 3.5, -2.35), (0.38, 3.95, -2.4)], [0.2, 0.1]),
            ([(-0.32, 3.5, -2.35), (-0.38, 3.95, -2.4)], [0.2, 0.1]),
        ],
        grain=0.11,
        tris=1600,
    )
    for x, y, z in ((0.62, -2.35, -1.85), (-0.62, -2.85, -1.55), (0.66, -2.4, 3.0), (-0.66, -2.75, 2.3)):
        m.cyl("Dore", 0.34, 0.45, T(x, y, z), 10, 0.28)
    for i in range(8):
        t = i / 7
        m.argile("Creme", [((0, 3.75 - t * 2.7, -2.15 + t * 0.95 + 0.25 * sin(t * 3)), 0.42 - 0.06 * t, (0.55, 1, 1))], grain=0.12, tris=60)
    m.tube("Creme", [(0, 0.7, 2.3), (0, 1, 3), (0.1, 0.4, 3.6), (0.15, -0.7, 3.7), (0.1, -1.6, 3.4)], [0.22, 0.42, 0.48, 0.36, 0.08], seg=8)
    m.tour("Violet", [(1.12, -0.75), (1.2, 0), (1.12, 0.75)], T(0, 0.1, 0.35) @ RX(pi / 2), 20)
    m.argile(
        "Rose",
        [((0, 1.12, 0.45), 0.72, (1.05, 0.42, 1.15)), ((0, 1.5, 1.25), 0.5, (1.2, 0.8, 0.4)), ((0, 1.4, -0.35), 0.32, (1, 0.8, 0.5))],
        grain=0.1,
        tris=500,
    )
    m.tube(
        "Dore",
        [(0.5, 2.55, -3.25), (0.55, 3.1, -2.7), (0.55, 3.6, -2.4), (0, 3.85, -2.3), (-0.55, 3.6, -2.4), (-0.55, 3.1, -2.7), (-0.5, 2.55, -3.25)],
        0.08,
        seg=5,
    )
    m.tube("Dore", [(0.42, 2.4, -3.7), (0.62, 1.9, -2), (0.4, 1.7, -0.6)], 0.06, seg=5)
    m.tube("Dore", [(-0.42, 2.4, -3.7), (-0.62, 1.9, -2), (-0.4, 1.7, -0.6)], 0.06, seg=5)
    for s in (-1, 1):
        m.boule("Noir", 0.13, T(s * 0.45, 3.12, -2.95), 8, 6)
        m.etoile("JauneN", 0.42, 0.16, T(s * 1.02, 0.35, 1.75) @ RY(pi / 2))
        # Étriers : la carte y pose les pieds du cavalier (jeu/carte/Carrousel.luau)
        m.tube("Violet", [(s * 0.95, 1.1, 0.3), (s * 1.3, 0.75, 0.15), (s * 1.38, 0.5, 0.05)], 0.09, seg=4)
        m.tube("Dore", [(s * 1.38, y, z) for y, z in ((0.5, 0.05), (0.15, -0.4), (-0.24, -0.45), (-0.24, 0.55), (0.15, 0.5))], 0.08, seg=4, ferme=True)
    # La barre va du dessous du plancher jusque dans son fourreau : ses bouts ne se voient jamais.
    m.tour("Dore", [(0.17, -5.1), (0.17, 12.7)], T(0, 0, -0.9), 8)
    m.tube("Dore", [(0.24 * sin(i * 1.4), 1.9 + i * 0.38, -0.9 + 0.24 * cos(i * 1.4)) for i in range(29)], 0.13, seg=4)


@modele
def AnneauCarrousel(m):
    """Assez grand pour qu'on le voie tout autour du cavalier, qui a la caméra dans le dos."""
    m.anneau("VarN", 2.5, 0.2, n=24, seg=4)
    m.anneau("BlancN", 2.15, 0.07, n=24, seg=3)


vue("carrousel", (-42, 11, 8), (-84, 13, -24), 24)
vue("cheval", (-60, 7.5, -10), (-70, 6, -17), 30)
lampe(-84, 15, -6, (1, 0.75, 0.5), 14000, 14)
lampe(-66, 16, -22, (1, 0.7, 0.6), 9000, 10)

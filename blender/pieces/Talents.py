"""Scène de talents : l'estrade, le décor de théâtre, les deux pans du rideau, le micro, le projecteur et les bornes. Le public est vers -Z."""

from outils import *

AVANT, FOND, TOILE, CHUTE = -7.2, 6.4, 17, 2  # l'auvent : du bord avant au fond, sa hauteur au fond, et de combien il descend


def sous_la_toile(z):
    return TOILE - CHUTE * max(0, (FOND - z) / (FOND - AVANT)) ** 1.7 - 0.1


def rideau(m, a, b, bas, haut, plis, creux=0.4, k="Rideau", ombre="Rideau2"):
    """Un tissu à plis de a à b, deux points (x, z) du sol. haut : une hauteur, ou une fonction de z. ombre : la couleur du fond des plis."""
    a, b = V((a[0], 0, a[1])), V((b[0], 0, b[1]))
    dehors = V((0, 1, 0)).cross(b - a).normalized()
    n = 6 * plis
    points = []
    for i in range(n + 1):
        p, vague = a.lerp(b, i / n), cos(i * pi / 3)
        y = haut(p.z) if callable(haut) else haut
        points.append((p + dehors * creux * vague + V((0, bas, 0)), p + dehors * creux * 0.6 * vague + V((0, y, 0)), vague))
    for (p, q, u), (r, s, v) in zip(points, points[1:]):
        m.ajoute(ombre if u + v < -0.8 else k, [p, q, s, r], [[0, 1, 2, 3]])


@modele
def TalentsScene(m):
    m.boite("Grenat", 22, 1.5, 13, T(0, 0.75, 0), 0.2)
    for i in range(10):
        m.boite("Planche", 21.4, 0.2, 1.2, T(0, 1.5, -5.62 + 1.25 * i), 0.05, 1)
    m.etoile("Dore", 2.3, 0.03, T(0, 1.6, -1.2) @ RX(pi / 2) @ RZ(pi))
    m.boite("Dore", 22.3, 0.22, 0.3, T(0, 1.42, -6.5), 0.08, 1)
    m.boite("Dore", 22.3, 0.22, 0.3, T(0, 0.14, -6.5), 0.08, 1)
    for i in range(5):  # devant, une draperie en festons
        x = 4.4 * (i - 2)
        m.extr("Rideau", [(x + 2.1 * cos(a * pi / 12), 1.3 - 0.95 * sin(a * pi / 12)) for a in range(13)][::-1], 0.24, T(0, 0, -6.52))
    for i in range(4):
        m.etoile("Dore", 0.42, 0.14, T(4.4 * (i - 1.5), 1.05, -6.66))
    # La rampe : huit petites lampes tournées vers celui qui passe. Le public n'en voit que la coquille.
    for i in range(8):
        M = T(2.6 * (i - 3.5), 1.6, -6.1)
        m.tour("Dore", [(0.36, 0), (0.38, 0.3), (0.26, 0.52)], M, 8, pi / 2, 3 * pi / 2)
        m.boule("ChaudN", 0.2, M @ T(0, 0.24, 0.06), 8, 5)
    for s in (-1, 1):
        M = T(s * 11.3, 0, -6.2)
        m.tour("Dore", [(0.85, 0), (0.85, 0.5), (0.6, 0.8), (0.42, 1.1), (0.42, 12.9), (0.62, 13.2), (0.75, 13.5), (0.4, 13.8), (0, 13.8)], M, 16)
        m.boule("ChaudN", 0.62, M @ T(0, 14.3, 0), 14, 9)


@modele
def TalentsDecor(m):
    """Tout ce que la caméra de celui qui passe traverserait : son appareil le cache pendant son tour."""
    # Plus sombre que le rideau de devant : on voit d'un coup d'oeil s'il est ouvert.
    rideau(m, (-10.5, 5.6), (10.5, 5.6), 1.55, sous_la_toile(5.6), 16, k="Rideau2", ombre="Sombre")
    for s in (-1, 1):
        rideau(m, (s * 10.4, 5.4), (s * 10.4, -0.6), 1.55, sous_la_toile, 5, k="Rideau2", ombre="Sombre")
    toile = Modele()  # l'auvent des stands, en rouge et crème
    toile.auvent(21.2, TOILE, AVANT, FOND, "Rideau", chute=CHUTE)
    toile.b["Rayure"] = toile.b.pop("Blanc")
    for k, b in toile.b.items():
        m.fusion(k, b)
    # Le fronton porte l'écran.
    m.boite("Grenat", 22.4, 4.8, 0.5, T(0, 11.1, -6.1), 0.2)
    m.boite("Sombre", 13.6, 4.4, 0.3, T(0, 11.1, -6.35), 0.1, 1)
    X, Y, r = 6.75, 2.2, 0.5
    coins = ((X, Y, 0), (-X, Y, 1), (-X, -Y, 2), (X, -Y, 3))
    m.tube("Dore", [(x - r * (1 if x > 0 else -1) + r * cos(b), 11.1 + y - r * (1 if y > 0 else -1) + r * sin(b), -6.6) for x, y, a in coins for b in [(a + j / 3) * pi / 2 for j in range(4)]], 0.2, seg=6, ferme=True)
    for s in (-1, 1):
        m.etoile("Dore", 1.2, 0.3, T(s * 9, 11.1, -6.4))
        m.etoile("Dore", 1.5, 0.4, T(s * 9.3, 17.4, -6.4))
        m.cyl("Dore", 0.16, 2.2, T(s * 5, 15.4, -6.1), 8)
    m.cyl("Dore", 0.16, 21, T(0, 9.1, -5.3) @ RZ(pi / 2), 8)  # la tringle
    m.enseigne("TALENTS", 15, 3.6, "RougeN", "Dore", T(0, 17.4, -6.4))
    m.ampoule("ChaudN", 0.45, T(0, 10.6, -4.4))


@modele
def TalentsRideau(m):
    """Un pan : son bord fixe est à l'origine, il s'étend vers les -X. L'appareil du joueur l'élargit et le serre."""
    rideau(m, (0, 0), (-10.4, 0), 0.4, 7.5, 8, 0.36)
    ourlet = Modele()
    rideau(ourlet, (0, 0), (-10.4, 0), 0.04, 0.46, 8, 0.38)
    for b in ourlet.b.values():
        m.fusion("Dore", b)


@modele
def TalentsMicro(m):
    m.tour("Dore", [(0.62, 0), (0.62, 0.08), (0.14, 0.2), (0.07, 0.4), (0.07, 3.9)], seg=12)
    m.tour("Grenat", [(0, 3.76), (0.13, 3.8), (0.2, 4.2), (0.2, 4.26)], seg=12)
    m.boule("Dore", 0.27, T(0, 4.4, 0), 12, 8)


@modele
def TalentsPied(m):
    m.tour("Metal", [(1.1, 0), (1.1, 0.16), (0.3, 0.45), (0.22, 0.7), (0.22, 8.1), (0.34, 8.2), (0.34, 8.5), (0, 8.5)], seg=14)
    m.tour("Dore", [(0.24, 4.3), (0.36, 4.4), (0.36, 4.75), (0.24, 4.85)], seg=12)
    # La fourche tient la tête par les côtés : elle bascule entre les deux branches.
    m.tube("Metal", [(-1.32, 9.6, 0), (-1.32, 8.7, 0), (-1.05, 8.4, 0), (1.05, 8.4, 0), (1.32, 8.7, 0), (1.32, 9.6, 0)], 0.13, seg=6)


@modele
def TalentsProjecteur(m):
    """Autour de son pivot, tournée vers -Z."""
    M = RX(-pi / 2)  # le profil monte vers -Z
    m.tour("Dore", [(0, -1.35), (0.6, -1.3), (0.95, -0.9), (1.02, 0.7), (1.1, 0.9), (1.1, 1.3), (0.94, 1.3)], M, 20)
    m.tour("Sombre", [(0.94, 1.32), (0.86, 1.05)], M, 20)
    m.tour("Creme", [(0.88, 1.06), (0.5, 1.16), (0, 1.2)], M, 20)
    for i in range(3):
        m.anneau("Sombre", 1.02, 0.07, T(0, 0, 0.5 - 0.35 * i), 20, 4)
    for s in (-1, 1):
        m.cyl("Sombre", 0.24, 0.36, T(s * 1.16, 0, 0) @ RZ(pi / 2), 10)
        m.boite("Sombre", 1.5, 0.06, 0.85, T(0, s * 1.28, -1.55) @ RX(s * 0.35), 0.02, 1)  # les volets
        m.boite("Sombre", 0.06, 1.5, 0.85, T(s * 1.28, 0, -1.55) @ RY(-s * 0.35), 0.02, 1)


@modele
def TalentsFaisceau(m):
    m.tour("ChaudN", [(0.85, 1.6), (2.4, 20.5)], RX(-pi / 2), 20)


@modele
def TalentsBorne(m):
    m.tour("Rideau", [(0.62, 0), (0.62, 0.14), (0.3, 0.36), (0.22, 1.5), (0.5, 1.72)], seg=20)
    m.tour("Dore", [(0.5, 1.7), (0.6, 1.8), (0.52, 1.92), (0.12, 2), (0.12, 2.2)], seg=20)
    m.etoile("Dore", 0.72, 0.2, T(0, 2.75, 0))


@modele
def TalentsBanc(m):
    """Le banc de la place, six fois plus léger : ici, on en voit six d'un coup."""
    for z in (-0.72, 0.28):
        m.boite("Var", 9, 0.32, 0.94, T(0, 1.95, z), 0.12, 1)
    for i in range(2):
        m.boite("Var", 9, 0.95, 0.28, T(0, 2.95 + 1.1 * i, 1.35 + 0.19 * i) @ RX(0.17), 0.12, 1)
    for x in (-3.9, 3.9):
        m.tube("Dore", [(x, 0, -1.1), (x, 1.75, -1.1), (x, 3, -0.9), (x, 3, 1.4)], 0.17, seg=5)
        m.tube("Dore", [(x, 0, 1.5), (x, 1.7, 1.15), (x, 4.5, 1.75)], 0.17, seg=5)
        m.boule("Dore", 0.26, T(x, 4.65, 1.77), 8, 5)


vue("talents", (76, 6.5, 82), (110, 9, 90.5), 24)
vue("talents_scene", (92, 7, 101), (108, 7.5, 89), 26)
lampe(107.6, 9.6, 90, (1, 0.9, 0.75), 1300, 3)
lampe(97, 15, 90, (1, 0.8, 0.62), 1500, 8)

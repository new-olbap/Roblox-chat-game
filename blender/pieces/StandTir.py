"""Stand de tir : le bâtiment, son enseigne, les cibles, une carabine à bouchon, une cloche, une peluche."""

from outils import *


def vagues(w, h, n):
    """Planche de w sur h, au bord du haut festonné : elle cache les cibles couchées."""
    haut = [(-w / 2 + (i + k / 6) * w / n, h - 0.32 + 0.32 * sin(k * pi / 6)) for i in range(n) for k in range(6)]
    return [(-w / 2, 0), *haut, (w / 2, h - 0.32), (w / 2, 0)][::-1]


def contour(m, k, w, h, M, r=0.1):
    """Tube autour d'un panneau de w sur h."""
    pts = [(sx * (w / 2 - a), sy * (h / 2 - b), 0) for sx, sy, a, b in ((1, 1, 0, 0.4), (1, 1, 0.4, 0), (-1, 1, 0.4, 0), (-1, 1, 0, 0.4), (-1, -1, 0, 0.4), (-1, -1, 0.4, 0), (1, -1, 0.4, 0), (1, -1, 0, 0.4))]
    m.tube(k, pts, r, M, 5, True)


@modele
def StandTir(m):
    w = 44
    m.boite("Bois", w, 0.9, 20, T(0, 0.45, 8), 0.2)
    for i in range(8):
        m.boite("Creme" if i % 2 else "Bois", w - 1, 0.12, 1.8, T(0, 0.92, 1.5 + i * 1.9), 0.05, 1)
    for i in range(22):
        m.boite("Grenat" if i % 2 else "Nuit", 1.96, 17.2, 0.8, T(-w / 2 + 1 + i * 2, 9, 18), 0.14)
    for s in (-1, 1):
        for i in range(9):
            m.boite("Rouge" if i % 2 else "Blanc", 0.8, 17, 2, T(s * w / 2, 8.8, 0.6 + i * 2.05), 0.14)
        m.tour("Dore", [(1, 0), (1, 1), (0.6, 1.5)], T(s * w / 2, 0, -5), 16)
        m.tour("Blanc", [(0.55, 1.2), (0.5, 16.6)], T(s * w / 2, 0, -5), 16)
        m.tube("Rouge", [(s * w / 2 + 0.6 * sin(i * 0.42), 1.6 + i * 0.2, -5 + 0.6 * cos(i * 0.42)) for i in range(74)], 0.12, seg=5)
        m.boule("ChaudN", 0.8, T(s * w / 2, 16.65, -5))  # juste sous la toile
    comptoir(m, w, "Rouge")
    m.auvent(w + 3, 20.6, -7.4, 18, "Rouge", chute=3.6)
    for x in (-11, 11):
        m.tube("Dore", [(x, 17.4, -4.8), (x, 22, -5.6)], 0.3)
        m.tube("Dore", [(x * 0.55, 20.4, -5.8), (x * 0.55, 19.6, -8)], 0.16)
    for s in (-1, 1):
        m.tube("Dore", [(s * 18.4, 17.3, -5), (s * 18.4, 23.9, -6)], 0.24)
    # Le grand écran, devant l'auvent
    m.boite("Nuit", 15.8, 3.4, 0.5, T(0, 18.9, -8), 0.3)
    contour(m, "Dore", 15.9, 3.5, T(0, 18.9, -8.25), 0.14)
    for i in range(4):
        x = (i - 1.5) * 11
        k = ("Rouge", "Jaune", "Canard", "Grenat")[i]
        # L'écran de la ligne, pendu sous l'auvent
        E0 = T(x, 14.9, -5.6) @ RX(-0.12)
        m.boite("Nuit", 8.7, 3, 0.5, E0 @ T(0, 0, 0.32), 0.3)
        contour(m, k, 8.8, 3.1, E0 @ T(0, 0, 0.05))
        for s in (-1, 1):
            m.tube("Dore", [(x + s * 3.4, 16.3, -5.2), (x + s * 3.4, 18.2, -4.6)], 0.12, seg=6)
        # Les étagères : la planche du devant cache les cibles couchées
        for y in (4.9, 8.7):
            m.boite("Bois", 9.8, 0.4, 3.9, T(x, y - 0.2, 15.6), 0.12)
            m.extr(k, vagues(9.8, 1.15, 5), 0.3, T(x, y - 0.4, 13.3))
            m.boite("Dore", 9.8, 0.16, 0.16, T(x, y - 0.42, 13.1), 0.05, 1)
        # Le mât de la cloche
        m.tour("Dore", [(0.5, 0), (0.5, 0.15), (0.2, 0.4)], T(x - 4.4, 3.72, 0.5), 12)
        m.tube("Dore", [(x - 4.4, 3.8, 0.5), (x - 4.4, 7.7, 0.5), (x - 4.4, 8.15, 0.3), (x - 4.4, 8.2, -0.1), (x - 4.4, 7.9, -0.4)], 0.14)
        if i < 3:
            cloison = [(-3, 0.9), (11, 0.9), (11, 7.6), (4, 6.4), (-1, 4.2), (-3, 3.6)]  # (z, y)
            m.extr("Nuit", cloison, 0.5, T(x + 5.5, 0, 0) @ Matrix(((0, 0, 1, 0), (0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 0, 1))))
            m.tube("Rouge", [(x + 5.5, 3.8, -3), (x + 5.5, 4.4, -1), (x + 5.5, 6.6, 4), (x + 5.5, 7.8, 11)], 0.13, seg=5)
    m.boite("Dore", 42, 0.24, 0.24, T(0, 16.9, 16.4), 0.08, 1)


@modele
def EnseigneTir(m):
    """À part : ses néons battent quand quelqu'un gagne."""
    m.enseigne("STAND DE TIR", 30, 6.4, "RougeN", "JauneN")
    for s in (-1, 1):
        m.etoile("Jaune", 2.6, 0.7, T(s * 18.4, -0.2, 0))


# Les cibles : le pied est en 0, leur milieu à 1,9 (Tir.CENTRE), et elles regardent le tireur. Une forme par genre, le bord en néon.
FACE = T(0, 1.9, 0) @ RX(-pi / 2)


def pied(m, k):
    m.boite(k, 0.9, 0.25, 0.6, T(0, 0.12, 0.1), 0.08, 1)
    m.boite(k, 0.3, 1.7, 0.24, T(0, 0.95, 0.2), 0.08, 1)


def ronde(m, k, dos, r):
    pied(m, dos)
    m.tour(dos, [(0, -0.28), (r * 0.9, -0.28), (r, -0.16), (r, 0.04), (0, 0.04)], FACE, 24)
    m.tour(k + "N", [(0.66 * r, 0.05), (0.7 * r, 0.16), (0.9 * r, 0.16), (0.96 * r, 0.05)], FACE, 24)
    m.tour("Blanc", [(0.36 * r, 0.05), (0.36 * r, 0.12), (0.68 * r, 0.12)], FACE, 24)
    m.tour(k, [(0.38 * r, 0.05), (0.34 * r, 0.2), (0, 0.28)], FACE, 18)


@modele
def Cible(m):
    ronde(m, "Rouge", "Disque", 1.45)


@modele
def CiblePetite(m):
    ronde(m, "Canard", "Nuit", 0.95)


@modele
def CibleDoree(m):
    pied(m, "Nuit")
    m.etoile("JauneN", 1.62, 0.3, T(0, 1.86, 0.1), q=0.56)
    m.etoile("Dore", 1.36, 0.42, T(0, 1.88, -0.02), q=0.56)


@modele
def CiblePiege(m):
    pied(m, "Nuit")
    m.etoile("GrenatN", 1.5, 0.2, T(0, 1.9, 0.1), n=9, q=0.66)
    m.tour("Sombre", [(1, 0), (0.98, 0.16), (0.8, 0.3), (0, 0.36)], FACE, 20)
    for s in (-1, 1):
        m.boite("Blanc", 0.26, 1.3, 0.2, T(0, 1.9, -0.36) @ RZ(s * pi / 4), 0.08, 1)


@modele
def Carabine(m):
    """Un jouet tout rond : crosse en bois, tromblon de couleur, gros bouchon."""
    m.boite("Bois", 0.5, 0.95, 1, T(0, -0.22, 1) @ RX(0.2), 0.24, 3)
    m.boite("Rouge", 0.54, 1, 0.24, T(0, -0.32, 1.5) @ RX(0.2), 0.12, 2)
    m.boite("Blanc", 0.72, 0.78, 1.6, T(0, 0.08, 0.05), 0.3, 3)
    m.boite("Bois", 0.4, 0.85, 0.46, T(0, -0.55, 0.42) @ RX(-0.4), 0.18, 2)
    m.boite("Bois", 0.58, 0.42, 1.2, T(0, -0.14, -1.35), 0.2, 2)
    m.cyl("Var", 0.32, 2, T(0, 0.14, -1.5) @ RX(pi / 2), 14)
    m.tour("Var", [(0.3, 0), (0.42, 0.25), (0.64, 0.5), (0.62, 0.6), (0.36, 0.5)], T(0, 0.14, -2.3) @ RX(-pi / 2), 16)
    m.cyl("Creme", 0.3, 0.6, T(0, 0.14, -2.82) @ RX(-pi / 2), 12, 0.36)
    for z in (-0.82, -2.2):
        m.anneau("Dore", 0.37, 0.09, T(0, 0.14, z), 16, 5)
    m.anneau("Dore", 0.26, 0.06, T(0, -0.4, 0) @ RY(pi / 2), 12, 5)
    m.boule("Jaune", 0.12, T(0, 0.6, -2.2), 8, 6)
    for s in (-1, 1):
        m.etoile("Jaune", 0.3, 0.08, T(s * 0.36, 0.1, 0.05) @ RY(pi / 2))
    for b in m.b.values():
        bmesh.ops.scale(b, vec=(0.82, 0.82, 0.82), verts=b.verts)


@modele
def Cloche(m):
    """Accrochée par le haut, en 0."""
    m.anneau("Dore", 0.16, 0.05, T(0, -0.12, 0), 10, 5)
    m.tour("Dore", [(0, -0.24), (0.22, -0.26), (0.4, -0.46), (0.48, -0.95), (0.66, -1.3), (0.7, -1.44), (0.6, -1.46), (0.4, -1.1), (0, -0.9)], seg=18)
    m.anneau("Jaune", 0.62, 0.05, T(0, -1.22, 0) @ RX(pi / 2), 18, 4)
    m.boule("Rouge", 0.2, T(0, -1.5, 0), 8, 6)


@modele
def Peluche(m):
    m.argile(
        "Var",
        [
            ((0, -0.1, 0), 1.02, (1, 1.05, 0.9)),
            ((0, 1.45, -0.05), 0.86, (1.06, 0.95, 0.95)),
            ((0.66, 2.1, 0), 0.32),
            ((-0.66, 2.1, 0), 0.32),
            ([(0.8, 0.4, -0.2), (1.2, -0.15, -0.7)], [0.34, 0.32]),
            ([(-0.8, 0.4, -0.2), (-1.2, -0.15, -0.7)], [0.34, 0.32]),
            ([(0.5, -0.8, -0.4), (0.66, -0.95, -1.1)], [0.42, 0.42]),
            ([(-0.5, -0.8, -0.4), (-0.66, -0.95, -1.1)], [0.42, 0.42]),
        ],
        grain=0.09,
        tris=1700,
    )
    m.boule("Creme", 0.62, T(0, -0.1, -0.5) @ E(1, 1.1, 0.75))
    m.boule("Creme", 0.36, T(0, 1.25, -0.74) @ E(1.1, 0.8, 0.75))
    m.boule("Noir", 0.13, T(0, 1.4, -1.02), 8, 6)
    for s in (-1, 1):
        m.boule("Noir", 0.12, T(s * 0.32, 1.66, -0.8), 8, 6)
        m.boule("Creme", 0.19, T(s * 0.67, 2.12, -0.24), 8, 6)
        m.boule("Creme", 0.26, T(s * 0.68, -0.95, -1.46) @ E(1, 1, 0.4), 10, 6)
    m.argile(
        "Rouge", [((0.36, 0.75, -0.72), 0.26, (1.2, 0.8, 0.5)), ((-0.36, 0.75, -0.72), 0.26, (1.2, 0.8, 0.5)), ((0, 0.75, -0.78), 0.14)], grain=0.07, tris=200
    )


vue("stand", (45, 11, -24), (104, 14.5, -22), 22)
lampe(88, 16, -22, (1, 0.83, 0.65), 3300, 16)
lampe(98, 16, -22, (1, 0.83, 0.65), 2750, 12)

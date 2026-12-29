"""Scène ouverte du mégaphone : la scène et ses bornes, les quatre écrans et leur toit, le porte-voix qui bouge, ses anneaux."""

from outils import *

DIAGONALES = [i * pi / 2 + pi / 4 for i in range(4)]
PENTE = 0.1  # les pavillons visent un peu vers le haut


@modele
def MegaphoneScene(m):
    # La marche, puis la scène
    m.tour("Violet", [(8.5, 0), (8.5, 0.42), (8.35, 0.6), (6.9, 0.6)], seg=48)
    m.anneau("CyanN", 8.5, 0.09, T(0, 0.3, 0) @ RX(pi / 2), 48, 4)
    m.tour(["Rose", "Blanc"], [(6.95, 0.6), (6.95, 1)], seg=40)
    m.tour("Dore", [(6.95, 0.95), (7.1, 1.02), (7.1, 1.14), (6.95, 1.2), (6.3, 1.2)], seg=40)
    m.tour("Nuit", [(6.3, 1.2), (0, 1.2)], seg=40)
    m.anneau("JauneN", 6.3, 0.07, T(0, 1.2, 0) @ RX(pi / 2), 40, 4)
    for a, x, z in cercle(20, 7.02, 0.5):
        m.boule("JauneN", 0.17, T(x, 0.8, z), 6, 4)
    m.etoile("Dore", 2.9, 0.03, T(0, 1.2, 0) @ RX(pi / 2) @ RZ(pi))
    # Les deux mâts, en sucre d'orge
    for s in (-1, 1):
        bas, haut = V((s * 6, 1.2, 0)), V((s * 5.2, 8.6, 0))
        M = Matrix.Translation(bas) @ V((0, 1, 0)).rotation_difference(haut - bas).to_matrix().to_4x4()
        h = (haut - bas).length
        m.tour("Blanc", [(0.3, 0), (0.3, h)], M, 12)
        m.tour("Dore", [(0.75, 0), (0.75, 0.2), (0.42, 0.5), (0.3, 0.6)], M, 14)
        m.tour("Dore", [(0.3, h - 0.7), (0.5, h - 0.5), (0.8, h)], M, 14)
        m.tube("RoseN", [(0.33 * sin(i * 0.7), 0.7 + i * (h - 1.5) / 40, 0.33 * cos(i * 0.7)) for i in range(41)], 0.09, M, 4)
    # Les quatre bornes où l'on prend sa place
    for a in DIAGONALES:
        M = RY(a) @ T(0, 0.6, -7.75)
        m.tour("Violet", [(0.62, 0), (0.62, 0.14), (0.3, 0.36), (0.22, 1.5), (0.5, 1.72)], M, 20)
        m.tour("Dore", [(0.5, 1.7), (0.6, 1.8), (0.52, 1.92), (0, 1.94)], M, 20)
        m.tour("RoseN", [(0.42, 1.92), (0.42, 2.02), (0.36, 2.18), (0.2, 2.29), (0, 2.32)], M, 20)
    # Le micro sur pied
    M = T(0, 1.2, 1.2)
    m.tour("Dore", [(0.62, 0), (0.62, 0.08), (0.14, 0.2), (0.07, 0.4), (0.07, 4)], M, 12)
    m.tour("Violet", [(0, 3.86), (0.13, 3.9), (0.2, 4.3), (0.2, 4.36)], M, 12)
    m.boule("Dore", 0.27, M @ T(0, 4.5, 0), 12, 8)


COTE = 6.1  # du centre au cadre des écrans


@modele
def MegaphoneEcrans(m):
    def carre(r, y):
        """Un carré aux coins ronds, posé à plat."""
        return [((r - 0.35) * x + 0.35 * cos(b), y, (r - 0.35) * z + 0.35 * sin(b)) for x, z, a in ((1, 1, 0), (-1, 1, 1), (-1, -1, 2), (1, -1, 3)) for b in [(a + j / 3) * pi / 2 for j in range(4)]]

    m.boite("Sombre", 11.9, 0.4, 11.9, T(0, 8.5, 0), 0.1, 1)
    m.boite("Sombre", 11.9, 0.4, 11.9, T(0, 13.5, 0), 0.1, 1)
    m.tube("RoseN", carre(COTE + 0.1, 8.5), 0.17, seg=6, ferme=True)
    m.tube("CyanN", carre(COTE + 0.1, 13.5), 0.17, seg=6, ferme=True)
    for i in range(4):  # un fond derrière chaque écran, sinon on lit celui d'en face au travers
        m.boite("Sombre", 11.4, 4.8, 0.2, RY(i * pi / 2) @ T(0, 11, -5.8), 0.02, 1)
    for x in (-COTE + 0.15, COTE - 0.15):
        for z in (-COTE + 0.15, COTE - 0.15):
            m.tour("Dore", [(0.3, 8.3), (0.34, 8.8), (0.22, 9), (0.22, 13), (0.34, 13.2), (0.3, 13.8)], T(x, 0, z), 10)
            m.boule("JauneN", 0.3, T(x, 14.1, z), 10, 6)
    # Le toit de chapiteau, creux : il laisse la place aux pavillons
    pente = [(6.1, 13.72), (4.6, 13.9), (3.1, 14.3), (1.9, 15), (1.1, 16.1)]
    n = 6
    for i in range(4):
        for j in range(n):
            u0, u1 = -1 + 2 * j / n, -1 + 2 * (j + 1) / n
            vs = [(u * w, y, -w) for w, y in pente for u in (u0, u1)]
            m.ajoute("Rose" if (i * n + j) % 2 else "Blanc", vs, [[2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1] for k in range(len(pente) - 1)], RY(i * pi / 2))
    m.tour("Dore", [(1.4, 15.7), (1.5, 15.9), (0.8, 16.2), (0.6, 16.6)], seg=20)
    # Dessous : un cercle de lumière au-dessus de celui qui parle
    m.anneau("JauneN", 3.4, 0.14, T(0, 8.25, 0) @ RX(pi / 2), 32, 4)
    for a, x, z in cercle(8, 4.9, 0.5):
        m.boule("JauneN", 0.2, T(x, 8.2, z), 8, 5)


@modele
def PorteVoix(m):
    """Autour de son moyeu : c'est lui que l'appareil du joueur balance et gonfle."""
    m.tour("Violet", [(0.5, -1.5), (1.25, -1.1), (1.5, 0), (1.25, 1.1), (0.5, 1.6)], seg=20)
    m.tour("Dore", [(1.44, -0.2), (1.58, 0), (1.44, 0.2)], seg=20)
    for i, a in enumerate(DIAGONALES):
        M = RY(a) @ RX(PENTE - pi / 2)
        k = "Rose" if i % 2 else "Violet"
        m.tour(k, [(0.5, 1), (0.6, 2.2), (0.95, 3.4), (1.6, 4.4), (2.55, 5.1), (2.5, 5.16)], M, 24)
        m.tour("Sombre", [(2.5, 5.12), (1.5, 4.36), (0.85, 3.3), (0, 3.1)], M, 24)
        m.tour("Dore", [(0.6, 2), (0.74, 2.15), (0.68, 2.4)], M, 16)
        m.tour("JauneN", [(2.5, 4.96), (2.72, 5.1), (2.6, 5.28), (2.42, 5.14)], M, 24)
        m.boule("Dore", 0.5, M @ T(0, 3.7, 0), 10, 7)
    m.etoile("JauneN", 1.7, 0.5, T(0, 3.1, 0))


@modele
def MegaphoneOnde(m):
    """Un départ d'anneaux : un par pavillon, d'un seul morceau."""
    for a in DIAGONALES:
        m.anneau("VarN", 2.55, 0.11, RY(a) @ RX(PENTE) @ T(0, 0, -5.5), 24, 3)


vue("megaphone", (4.5, 6, 24), (0, 9.8, 0), 24)
vue("megaphone_scene", (9, 5.5, 14), (0, 3.4, 0), 30)
lampe(0, 7.6, 0, (1, 0.85, 0.65), 900, 3)

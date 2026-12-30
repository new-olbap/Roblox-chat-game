"""Écran des débats, dalles où l'on vote et panneaux des réponses. Rouge = réponse A, à gauche vu de face ; bleu canard = réponse B."""

from outils import *


@modele
def EcranDebat(m):
    arc = [(20 * cos(a * pi / 24), sin(a * pi / 24)) for a in range(25)]
    for s, k in ((1, "Rouge"), (-1, "Canard")):
        m.tour("Grenat", [(2.4, 0), (2.4, 0.7), (1.2, 1.3), (0.9, 8)], T(s * 17, 0, 0.4), 18)
        m.tour("Dore", [(2.45, 0.6), (2.55, 0.8), (2.2, 1)], T(s * 17, 0, 0.4), 18)
        m.boule("ChaudN", 1.3, T(s * 20.4, 25.4, 0))
        m.tour(k, [(1, 6.6), (1, 25)], T(s * 20.4, 0, 0.2), 16)
        m.tour("Dore", [(1, 6.4), (1.4, 6), (0, 5.2)][::-1], T(s * 20.4, 0, 0.2), 16)
        m.tube("Dore", [(0, 7.2, -0.6), (s * 20, 7.2, -0.6)], 0.3)
        m.tube(k, [(0, 7, 0), (s * 20, 7, 0)], 0.8)
        moitie = arc[:13] if s > 0 else arc[12:]
        m.tube(k, [(x, 24.7 + 3.4 * h, 0) for x, h in moitie], 0.8)
        m.tube("Dore", [(x, 25.4 + 3.8 * h, -0.6) for x, h in moitie], 0.24, seg=6)
    m.boite("Nuit", 41, 18, 1, T(0, 16, 0.9), 0.4)
    for i in range(1, 8):
        a = i * pi / 8
        m.boule("ChaudN", 0.42, T(20 * cos(a), 24.7 + 3.4 * sin(a), -0.85), 8, 6)
    m.extr("Grenat", [(-19, 24.4)] + [(x, 24.7 + 3.4 * h) for x, h in arc[23:0:-1]] + [(19, 24.4)], 0.7, T(0, 0, 0.2))
    for s, k in ((1, "Rouge"), (-1, "Canard")):
        bulle = [(2.1 * cos(t), 1.5 * sin(t)) for t in [i * 2 * pi / 20 for i in range(20)]]
        m.extr(k, bulle, 0.5, T(s * 2.4, 26.3, -1))
        m.extr(k, [(s * 0.3, -1.2), (s * 1.3, -1), (s * 1.4, -2.2)][:: -1 if s > 0 else 1], 0.5, T(s * 2.4, 26.3, -1))
        for j in (-1, 0, 1):
            m.boule("Sombre", 0.24, T(s * 2.4 + j * 0.8, 26.3, -1.3), 8, 6)


def rectangle(w, h, r, n):
    """Contour [(x, y)] d'un rectangle centré, aux coins ronds : r, leur rayon ; n, leur finesse."""
    coins = ((1, 1), (-1, 1), (-1, -1), (1, -1))
    return [
        (x * (w / 2 - r) + r * cos((i + j / n) * pi / 2), y * (h / 2 - r) + r * sin((i + j / n) * pi / 2))
        for i, (x, y) in enumerate(coins)
        for j in range(n + 1)
    ]


def plaque(m, k, contour, haut):
    """Posée au sol. Sans dessous : personne ne le voit."""
    n = len(contour)
    points = [(x, y, z) for y in (haut, 0) for x, z in contour]
    m.ajoute(k, points, [list(range(n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)])


@modele
def DalleDebat(m):
    plaque(m, "Sombre", rectangle(17.8, 14.8, 1.1, 4), 0.41)
    m.tube("VarN", [(x, 0.4, z) for x, z in rectangle(17.5, 14.5, 1, 4)], 0.16, seg=4, ferme=True)


@modele
def Carreau(m):  # la carte en pose vingt par dalle : chacun s'allume tout seul
    plaque(m, "Var", rectangle(3, 3, 0.4, 2), 0.05)


@modele
def PanneauDebat(m):  # une bulle de bande dessinée, tenue par deux poteaux
    bulle = rectangle(13.9, 3.5, 1.1, 4)
    m.extr("Sombre", bulle, 0.5, T(0, 5, 0.1))
    m.tube("Var", [(x, 5 + y, -0.2) for x, y in bulle], 0.17, seg=6, ferme=True)
    m.extr("Var", [(-0.9, 3.2), (0.9, 3.2), (0, 1.9)], 0.35, T(0, 0, -0.1))
    for x in (-5, 5):
        m.tour("Grenat", [(0.75, 0), (0.75, 0.3), (0.3, 0.7), (0.3, 3.4)], T(x, 0, 0.1), 10)
        m.tour("Dore", [(0.32, 2.9), (0.45, 3), (0.45, 3.2), (0.32, 3.3)], T(x, 0, 0.1), 10)


vue("debat", (-58.4, 9, 42.6), (-91, 14.5, 37), 20)
vue("dalles", (-55.9, 12, 45.9), (-84.6, 7, 38.6), 20)
lampe(-69.7, 22, 36.1, (0.9, 0.88, 1), 5000, 12)

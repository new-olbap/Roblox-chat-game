"""Feu de camp : la clairière, le foyer, le tas de bois, les flammes et les braises qui s'envolent."""

from outils import *
from pieces.Coins import bande


def galet(m, r, M, h):
    """Une pierre ronde un peu cabossée."""
    m.boule("Pierre", r, M @ RY(h.uniform(0, pi)) @ E(h.uniform(0.95, 1.25), h.uniform(0.7, 0.9), h.uniform(0.85, 1.05)), 9, 6)


def buche(m, long, r, M):
    """Une bûche couchée le long de Z : écorce, deux bouts clairs et leur cœur."""
    m.tour("Buche", [(r * 0.86, -long / 2), (r, -long / 2 + 0.1), (r * 0.94, 0), (r, long / 2 - 0.1), (r * 0.86, long / 2)], M @ RX(pi / 2), 9)
    for s in (-1, 1):
        bout = M @ T(0, 0, s * long / 2) @ RX(s * pi / 2)
        m.tour("Planche", [(r * 0.86, 0), (0, 0.03)], bout, 9)
        m.tour("Bois", [(r * 0.42, 0.03), (0, 0.06)], bout, 7)


@modele
def Clairiere(m):
    """De la terre battue, au bord inégal. Le dessus est à 0,44 : le haut du sentier est à 0,18."""
    h = random.Random(8)
    n = 48
    colonnes = []
    for i in range(n):
        a = i / n * 2 * pi
        r = 12.25 + 0.3 * sin(3 * a + 1) + 0.18 * sin(7 * a)
        colonnes.append([(q * sin(a), y, q * cos(a)) for q, y in ((r + 0.35, 0), (r + 0.1, 0.24), (r - 0.4, 0.4), (3.9, 0.44), (3.4, 0.4), (0, 0.4))])
    bande(m, "Terre", colonnes)
    m.tour("Buche", [(3.5, 0.41), (3.1, 0.47), (0, 0.5)], seg=20)  # la cendre, sous le foyer
    for i in range(13):  # des cailloux enfoncés dans le bord, sauf devant l'entrée
        a = (i + h.uniform(-0.3, 0.3)) / 13 * 2 * pi
        if cos(a) > -0.85:
            galet(m, h.uniform(0.28, 0.5), T(12.1 * sin(a), 0.34, 12.1 * cos(a)), h)


@modele
def Foyer(m):
    h = random.Random(2)
    for a, x, z in cercle(12, 2.9):
        galet(m, h.uniform(0.68, 0.84), T(x, 0.28, z) @ RY(a), h)
    for i in range(4):  # croisées, un bout dans la cendre
        buche(m, 4, 0.38, T(0, 0.55 + 0.1 * i, 0) @ RY(i * pi / 4 + 0.3) @ RX(0.2))


@modele
def TasDeBois(m):
    for x, y, r in ((-0.95, 0.42, 0.42), (0, 0.4, 0.4), (0.92, 0.42, 0.42), (-0.46, 1.1, 0.4), (0.48, 1.12, 0.42)):
        buche(m, 2.9 + 0.3 * sin(x * 9), r, RY(pi / 2) @ T(x, y, 0.2 * sin(x * 7)))


def flamme(m, k, r, h, penche, tourne, n=14, M=I):
    """Une langue de feu : une goutte à trois côtes qui se tord en montant, et dont la pointe part de côté."""
    colonnes = []
    for i in range(n):
        points = []
        for q, y in ((0.7, 0), (0.95, 0.1), (1, 0.2), (0.88, 0.34), (0.64, 0.5), (0.4, 0.66), (0.2, 0.82), (0.08, 0.94), (0, 1)):
            a = i / n * 2 * pi + tourne * y
            d = r * q * (1 + 0.16 * cos(3 * i / n * 2 * pi))
            vague = penche * h * y * y * sin(1.5 + 2.2 * y)
            points.append((d * sin(a) + vague, h * y, d * cos(a) + 0.5 * vague))
        colonnes.append(points)
    bande(m, k, [[M @ V(p) for p in c] for c in colonnes])


@modele
def FlammeHaute(m):
    flamme(m, "BraiseN", 1.2, 4.8, 0.2, 1.7)


@modele
def FlammeCoeur(m):
    flamme(m, "DoreN", 1.45, 3.2, 0.1, -1.2)


@modele
def FlammeLangue(m):
    flamme(m, "BraiseN", 0.8, 3.1, 0.22, 1.4, 11)


@modele
def BraiseVole(m):
    m.boule("BraiseN", 0.12, u=6, v=4)


@modele
def Guimauve(m):
    """L'origine est là où la main serre une fois la guimauve retirée. Au-dessus du feu, le bâton est couché : le haut est alors vers +Z."""
    m.tube("Bois", [(0, -2.2, 0), (0.04, -0.6, 0), (0, 1.3, 0)], 0.08, seg=6)
    m.tour("Var", [(0, 1), (0.33, 1), (0.44, 1.1), (0.46, 1.5), (0.44, 1.9), (0.33, 2), (0, 2)], seg=14)
    flamme(m, "BraiseN", 0.62, 1.9, 0.15, 1.2, 9, T(0, 1.5, -0.35) @ RX(pi / 2))


vue("feu", (-80, 9.5, 84), (-94.5, 2.6, 99), 30)
vue("feu_assis", (-103.5, 6.5, 112.5), (-93, 4.2, 97), 38)
lampe(-94, 7.5, 98.5, (1, 0.6, 0.27), 2600, 2)
for k in ("BraiseN", "DoreN"):  # dans Roblox, une lumière n'éclaire pas un néon : ici non plus, sinon les flammes sont délavées
    style(k).node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0, 0, 0, 1)

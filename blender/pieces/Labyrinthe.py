"""Le labyrinthe de haies, son arche et sa cloche. Le plan vient de jeu/carte/labyrinthe_plan.luau."""

import json

from outils import *

HAUT = 4.8  # la tête dépasse : la caméra de Roblox reste derrière une haie, et un personnage caché ne se retrouve plus


@modele
def Haies(m):
    h, plan = random.Random(21), json.load(open(f"{ICI}/poses.json", encoding="utf8"))["labyrinthe"]
    demi = plan["epaisseur"] / 2
    for x0, z0, x1, z1 in plan["murs"]:
        long = math.dist((x0, z0), (x1, z1))
        M = T(x0, 0, z0) @ RY(0 if x0 == x1 else pi / 2)  # la haie part du coin et suit +Z
        n = max(2, round(long / 3.1))
        coupes = []  # taillée à la main : des pans droits, un dessus un peu inégal
        for i in range(n + 1):
            z = -demi + (long + 2 * demi) * i / n
            e, y = demi + (h.uniform(-0.12, 0.14) if 0 < i < n else 0), HAUT + h.uniform(-0.25, 0.25)
            coupes.append([(-e, 0, z), (-e, y - 0.35, z), (-e + 0.4, y, z), (e - 0.4, y, z), (e, y - 0.35, z), (e, 0, z)])
        for i, (a, b) in enumerate(zip(coupes, coupes[1:])):
            for j in range(5):
                k = "Feuille2" if j in (1, 2, 3) else "Feuille3" if (i + j) % 4 == 0 else "Feuille"
                m.ajoute(k, [a[j], b[j], b[j + 1], a[j + 1]], [[0, 1, 2, 3]], M)
        for c, sens in ((coupes[0], 1), (coupes[-1], -1)):
            m.ajoute("Feuille", c, [list(range(6))[::sens]], M)
        for _ in range(round(long / 5)):  # quelques fleurs, à hauteur des yeux
            s, z, y = h.choice((-1, 1)), h.uniform(0.5, long - 0.5), h.uniform(1.6, 4.2)
            m.boite(h.choice(("Blanc", "PastelRose", "Jaune")), 0.12, 0.42, 0.42, M @ T(s * (demi + 0.1), y, z) @ RX(0.78), 0)


@modele
def PorteLabyrinthe(m):
    """Deux poteaux de bois et une enseigne. On entre vers -Z."""
    for x in (-2.9, 2.9):
        m.boite("Bois", 0.8, 9.6, 0.9, T(x, 4.8, 0), 0.08, 1)
        m.boite("Dore", 1.1, 0.4, 1.2, T(x, 9.7, 0), 0.08, 1)
    m.enseigne("LABYRINTHE", 10.4, 2.3, "JauneN", "Dore", T(0, 9.2, 0.6) @ RY(pi))
    m.enseigne("SORTIE", 5.2, 1.5, "JauneN", "Dore", T(0, 8.9, -0.5))
    m.boite("Bois", 8.4, 3.6, 0.3, T(8.5, 4.2, 0.95), 0.06, 1)  # le cadre du meilleur temps, contre la haie


@modele
def ClocheLabyrinthe(m):
    for x in (-2, 2):
        m.boite("Bois", 0.6, 7.4, 0.6, T(x, 3.7, 0), 0.06, 1)
        for z in (-0.9, 0.9):
            m.boite("Planche", 0.35, 2.4, 0.35, T(x, 1, z) @ RX(-0.75 if z > 0 else 0.75), 0)
    m.boite("Bois", 5.2, 0.6, 0.7, T(0, 7.2, 0), 0.06, 1)
    for s in (-1, 1):
        m.boite("Rouge", 5.8, 0.3, 1.9, T(0, 7.75, s * 0.6) @ RX(-s * 0.5), 0)
    m.boite("Dalle", 6.4, 0.3, 6.4, T(0, 0.15, 0), 0.05, 1)


@modele
def ClocheDoree(m):
    """Pendue en (0, 0, 0)."""
    m.tour("Dore", [(0, -0.3), (0.35, -0.35), (0.75, -0.7), (0.9, -1.5), (1.25, -2.05), (1.25, -2.25), (1.05, -2.2)], seg=8)
    m.boule("Grenat", 0.28, T(0, -2.35, 0), 6, 4)
    m.boite("Dore", 0.25, 0.5, 0.25, T(0, -0.1, 0), 0)


lampe(142, 7.3, 63.3, (1, 0.82, 0.6), 800)
vue("labyrinthe", (118, 24, 48), (156, 2, 88), 25)
vue("cloche", (160.6, 6, 100), (160.6, 4.5, 91.2), 22)
lampe(160.6, 8.4, 91.2, (1, 0.82, 0.6), 800)

"""La colline : des terrasses d'un stud, retenues par des planches."""

from outils import *


@modele
def Colline(m):
    h = random.Random(8)
    for k in range(7):  # mêmes tailles dans jeu/carte/Colline.luau
        w, d = 35 - 4 * k, 58 - 4 * k
        X, Z = w / 2, d / 2
        m.ajoute("HerbeC" if k % 2 else "Feuille", [(-X, k + 1, -Z), (-X, k + 1, Z), (X, k + 1, Z), (X, k + 1, -Z)], [[0, 1, 2, 3]])
        for cote, long, recul in ((0, w, Z), (pi / 2, d, X), (pi, w, Z), (-pi / 2, d, X)):
            n = round(long / 5)
            for i in range(n):  # les planches, un peu inégales
                haut = 1.02 + h.uniform(0, 0.14)
                m.boite("Bois" if h.random() < 0.3 else "Planche", long / n - 0.12, haut, 0.3, RY(cote) @ T(-long / 2 + (i + 0.5) * long / n, k + haut / 2, recul), 0)
    for i in range(60):  # des touffes au pied des marches
        k = h.randrange(7)
        w, d = 35 - 4 * k, 58 - 4 * k
        a, q = h.choice((0, pi / 2, pi, -pi / 2)), h.uniform(-0.42, 0.42)
        x, z = (q * w, d / 2 - 1.3) if a in (0, pi) else (q * d, w / 2 - 1.3)
        touffe(m, RY(a) @ T(x, k + 1, z) @ RY(h.random() * 6))


vue("colline", (-104, 13, 30), (-158, 5, 4), 28)
lampe(-159, 19, 4, (1, 0.82, 0.6), 1100)

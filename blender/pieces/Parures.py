"""Ce qu'on gagne à la machine à pince : les traînées de pas, les auras autour des pieds, et le ciel de l'Éclipse."""

from outils import *

PASTELS = ("PastelRose", "PastelJaune", "PastelVert", "PastelBleu", "PastelLilas")


# --- Les traînées : une petite forme, que l'appareil copie derrière les pas. Sa couleur est choisie à ce moment-là. ---
@modele
def TraineeEtoiles(m):
    m.etoile("Var", 0.34, 0.1)


@modele
def TraineeBulles(m):
    m.boule("Var", 0.27, u=14, v=9)
    m.boule("Blanc", 0.055, T(-0.12, 0.15, -0.2), 6, 5)


@modele
def TraineePetales(m):
    m.boule("Var", 0.28, RX(0.3) @ E(0.62, 0.2, 1), 10, 6)


@modele
def TraineeConfettis(m):
    m.boite("Var", 0.3, 0.05, 0.2, r=0.02, seg=1)


@modele
def TraineeLucioles(m):
    m.boule("VarN", 0.1, u=8, v=6)


@modele
def TraineeNuages(m):
    for x, y, r in ((0, 0.06, 0.26), (-0.25, 0, 0.19), (0.26, -0.01, 0.17)):
        m.boule("Var", r, T(x, y, 0), 10, 7)


# --- Les auras : une ronde posée autour des pieds, qui tourne lentement. Elle ne cache ni le visage ni le pseudo. ---
def rond(m, k, R, r, y=0):
    m.anneau(k, R, r, T(0, y, 0) @ RX(pi / 2), 40, 6)


def tour_de(n, R):
    """n places en rond, tournées vers dehors et un peu vers le haut."""
    return [RY(i / n * 2 * pi) @ T(0, 0, R) for i in range(n)]


@modele
def AuraDoree(m):
    rond(m, "Dore", 2.1, 0.08)
    rond(m, "PastelJaune", 1.78, 0.04)
    for i, M in enumerate(tour_de(12, 2.1)):
        m.boule("PastelJaune" if i % 2 else "Dore", 0.12 if i % 2 else 0.17, M @ T(0, 0.08, 0), 8, 6)


@modele
def AuraLune(m):
    rond(m, "Lune", 2.05, 0.05)
    # Un croissant : un grand arc dehors, un arc plus plat dedans, qui se rejoignent aux deux pointes
    dehors = [(0.42 * cos(t), 0.42 * sin(t)) for t in (math.radians(70 + 220 * i / 12) for i in range(13))]
    pointe = dehors[0]
    dedans = [(pointe[0] - 0.36 * (1 - (y / pointe[1]) ** 2), y) for y in (pointe[1] * (i / 5 - 1) for i in range(1, 10))]
    for i, M in enumerate(tour_de(6, 2.05)):
        m.extr("Givre", dehors + dedans, 0.12, M @ T(0, 0.42, 0) @ RZ(0.35))
        m.etoile("Lune", 0.15, 0.05, M @ RY(pi / 6) @ T(0, 0.3, 0))


@modele
def AuraArcEnCiel(m):
    for i, k in enumerate(PASTELS):
        rond(m, k, 2.25 - i * 0.17, 0.075, 0.03 * i)


@modele
def AuraFleurs(m):
    rond(m, "Feuille2", 2.05, 0.06)
    for i, M in enumerate(tour_de(9, 2.05)):
        F = M @ T(0, 0.12, 0.02) @ RX(-0.9)  # la fleur regarde dehors et vers le haut
        for j in range(5):
            m.boule(("PastelRose", "Blanc", "PastelJaune")[i % 3], 0.17, F @ RZ(j * 2 * pi / 5) @ T(0, 0.17, 0) @ E(0.8, 1, 0.4), 6, 4)
        m.boule("PastelJaune" if i % 3 < 2 else "PastelRose", 0.1, F @ T(0, 0, 0.05), 6, 4)
        m.boule("Feuille2", 0.2, M @ RY(0.35) @ T(0, 0.04, 0) @ E(1.1, 0.3, 0.5), 6, 4)


@modele
def AuraConstellation(m):
    h = random.Random(8)
    pts = [(r * sin(a), y, r * cos(a)) for a, r, y in ((i / 9 * 2 * pi + h.uniform(-0.12, 0.12), h.uniform(1.75, 2.3), h.uniform(0, 0.55)) for i in range(9))]
    for i, p in enumerate(pts):
        m.tube("Lune", [p, pts[(i + 1) % 9]], 0.025, seg=4)
        m.etoile("Givre", 0.27 if i % 3 == 0 else 0.18, 0.07, T(*p) @ RY(math.atan2(p[0], p[2])))


# --- L'Éclipse, dans le ciel. ---
@modele
def EclipseLune(m):
    """Une lune noire devant le soleil : seul son bord brille."""
    m.tour("Noir", [(0, 0.6), (15.4, 0.2), (15.4, -0.2), (0, -0.6)], RX(pi / 2), 48)
    m.anneau("ChaudN", 15.7, 0.42, n=64, seg=8)
    m.tour("PastelJauneN", [(16, 0), (20.5, 0)], RX(pi / 2), 48)  # la couronne : l'appareil la rend presque transparente


@modele
def EclipseVoile(m):
    """Un voile d'aurore, effilé aux deux bouts, en quatre bandes que l'appareil rend de plus en plus pâles vers le haut."""
    n, coupes = 60, (0, 0.18, 0.4, 0.68, 1)
    for rang, k in enumerate(("PastelVertN", "PastelBleuN", "LuneN", "PastelLilasN")):
        vs = []
        for i in range(n + 1):
            x, gonfle = (i / n - 0.5) * 170, max(sin(pi * i / n), 0.001) ** 0.7
            z = 9 * sin(x * 0.055) + 4 * sin(x * 0.13 + 1)
            bas = -20 + 5 * sin(x * 0.07 + 2) + 14 * (1 - gonfle)
            haut = (36 + 6 * sin(x * 0.12) + 3 * sin(x * 0.31 + 2)) * gonfle
            vs += [(x, bas + haut * h, z + 6 * h) for h in coupes[rang : rang + 2]]
        m.ajoute(k, vs, [[2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1] for i in range(n)])


@modele
def EclipseEtoile(m):
    """Une étoile filante, la tête vers -Z."""
    m.tube("GivreN", [(0, 0, -7), (0, 0, -6.5), (0, 0, -4), (0, 0, 7)], [0.08, 0.42, 0.3, 0.02], seg=6)

"""Buvettes : le stand et son auvent, les quatre appareils, et chaque gourmandise en deux versions."""

from outils import *


# --- Le stand ---
@modele
def Buvette(m):
    w = 14
    comptoir(m, w, "Var", 3.6, 2.4)
    for i in range(7):
        m.boite("Var" if i % 2 else "Blanc", 1.96, 10.6, 0.6, T(-6 + i * 2, 5.4, 8), 0.12)
    for s in (-1, 1):
        m.boite("Var", 0.7, 5, 7.4, T(s * 7, 2.5, 4.2), 0.2)
        m.tour("Dore", [(0.5, 0), (0.5, 0.6), (0.32, 1)], T(s * 7, 0, -1.4), 12)
        m.tour("Blanc", [(0.3, 0.8), (0.26, 10.6)], T(s * 7, 0, -1.4), 12)
        m.tour("Blanc", [(0.3, 5), (0.26, 11)], T(s * 7, 0, 7.6), 12)
        m.boule("VarN", 0.5, T(s * 7, 11.2, -1.4), 10, 7)
        m.boite("Bois", 2.8, 1, 1.8, T(s * 3.3, 0.9, 2.9), 0.15)  # la marche du cuisinier
    m.boite("Bois", w, 0.4, 8, T(0, 0.2, 4), 0.1)
    m.boite("Bois", 11, 0.3, 1.6, T(0, 6.4, 7), 0.12)
    for x in (-4.5, 4.5):
        m.tube("Dore", [(x, 11.4, -1.6), (x, 13.4, -2.8)], 0.18)
    for i in range(6):
        m.tour("VarN" if i % 2 else "JauneN", [(0.44, 6.55), (0.44, 7.5), (0.54, 7.5), (0.5, 7.8)], T(-4.4 + i * 1.75, 0, 7), 10)  # des bocaux de bonbons, pas des bouteilles
    for x in (-6.1, 0, 6.1):  # les présentoirs de la vitrine
        m.tour("Dore", [(0.6, 3.94), (0.6, 4.02), (0.26, 4.1), (0.3, 4.34), (0.4, 4.38), (0.3, 4.4), (0.2, 4.12), (0, 4.1)], T(x, 0, 0), 12)


@modele
def BuvetteAuvent(m):  # à part, autour de son bord haut : le vent le fait bouger
    m.auvent(16.4, 0, -12, 0, "Var", chute=2.2)


# --- Les appareils, posés sur le comptoir ; le cuisinier est du côté +Z ---
@modele
def CuveBarbapapa(m):
    m.boite("Violet", 2.3, 0.42, 2, T(0, 0.21, 0), 0.14)
    m.etoile("JauneN", 0.17, 0.05, T(0, 0.22, -1.02))
    m.tour("Blanc", [(0.75, 0.4), (1.16, 0.55), (1.28, 1), (1.18, 1), (1.05, 0.62), (0, 0.55)], seg=20)
    m.tour("RoseN", [(1.28, 0.96), (1.34, 1.02), (1.23, 1.08), (1.15, 1.02), (1.28, 0.96)], seg=20)
    m.tour("Dore", [(0.34, 0.55), (0.34, 0.72), (0, 0.8)], seg=10)
    m.tour("Rose", [(1.08, 0.64), (0.9, 0.72), (1.02, 0.84), (1.17, 0.94)], seg=14)  # le sucre filé, contre la paroi


@modele
def Rechaud(m):
    m.boite("Sombre", 2.2, 0.3, 1.9, T(0, 0.15, 0), 0.1)
    for x in (-0.6, 0, 0.6):
        m.cyl("Dore", 0.12, 0.08, T(x, 0.16, -0.98) @ RX(pi / 2), 8, c=0.02)
    for a, x, z in cercle(9, 0.72):  # les flammes
        m.tour("CyanN", [(0.1, 0.28), (0.07, 0.4), (0, 0.52)], T(x, 0, z), 5)


def grain(m, k, r, M):
    """Un grain de pop-corn. 10 tranches au moins : en dessous, une boule n'est plus lisse."""
    m.boule(k, r, M @ E(1, 0.85, 1), 10, 5)


def tas(m, n, r, M, couleurs=("Creme", "Creme", "Jaune"), graine=3):
    """Pop-corn en dôme de rayon r."""
    h = random.Random(graine)
    m.tour("Creme", [(r, 0), (r * 0.6, r * 0.3), (0, r * 0.42)], M, 10)
    for i in range(n):
        a, d = i * 2.4, (i / n) ** 0.5 * r * 0.95  # en tournesol : réparti sans trou
        grain(m, couleurs[i % len(couleurs)], r * (0.3 + h.random() * 0.08), M @ T(d * cos(a), (1 - (d / r) ** 2) * r * 0.42 + r * 0.08, d * sin(a)))


@modele
def MarmitePopcorn(m):
    m.tour(["Rose", "Blanc"], [(0, 0.46), (0.8, 0.46), (1.02, 0.7), (1.08, 1.2)], seg=20)
    m.tour("Dore", [(1.06, 1.16), (1.16, 1.2), (1.12, 1.28), (1, 1.24)], seg=20)
    for s in (-1, 1):
        m.tube("Sombre", [(s * x, y, z) for x, y, z in ((1.02, 0.95, -0.25), (1.38, 1, -0.2), (1.42, 1, 0.35), (1.02, 0.95, 0.5))], 0.09, seg=6)
    tas(m, 11, 1, T(0, 1.18, 0))


@modele
def GrainPopcorn(m):
    for x, y, r in ((0, 0, 0.19), (0.16, 0.1, 0.15)):
        m.boule("Creme", r, T(x, y, 0), 10, 5)


@modele
def PoeleCrepe(m):
    m.tour("Noir", [(0, 0.5), (1.02, 0.5), (1.26, 0.78), (1.18, 0.78), (1, 0.62), (0, 0.62)], seg=24)
    m.tour("Metal", [(1.24, 0.75), (1.3, 0.8), (1.18, 0.82)], seg=24)
    m.tube("Noir", [(0.42, 0.66, 1.05), (0.6, 0.78, 1.4)], 0.11, seg=6)
    m.tube("Rose", [(0.57, 0.76, 1.34), (0.75, 0.86, 1.75), (0.9, 0.94, 2.1)], [0.15, 0.17, 0.14], seg=8)


def taches(m, k, places, M):
    """Les marques de la poêle : (x, z, rayon), à plat sur le dessus."""
    for x, z, r in places:
        m.tour(k, [(r, 0), (0, 0.012)], M @ T(x, 0, z), 8)


@modele
def CrepeRonde(m):  # un côté pâle, un côté doré : on la voit se retourner
    bord = [(0.95 * (1 + 0.035 * sin(a * 3)) * sin(a), 0.95 * (1 + 0.035 * sin(a * 3)) * cos(a)) for a in [i / 20 * 2 * pi for i in range(20)]]
    for k, y, tache, tourne in (("Creme", 0.03, "Dore", 0), ("Dore", -0.03, "Bois", pi)):
        m.extr(k, bord, 0.06, T(0, y, 0) @ RX(pi / 2))
        taches(m, tache, ((0.3, 0.35, 0.16), (-0.4, 0.2, 0.2), (0.05, -0.45, 0.18), (-0.3, -0.5, 0.1), (0.6, -0.15, 0.12), (-0.1, 0.65, 0.11)), RX(tourne) @ T(0, 0.061, 0))


@modele
def Gaufrier(m):
    m.boite("Violet", 2.3, 0.46, 2, T(0, 0.25, 0), 0.16)
    for x in (-0.85, 0.85):
        m.boite("Dore", 0.3, 0.14, 1.7, T(x, 0.06, 0), 0.05, 1)
    m.boule("JauneN", 0.11, T(0.8, 0.28, -1), 8, 5)
    m.boule("RoseN", 0.11, T(0.45, 0.28, -1), 8, 5)
    m.boite("Sombre", 1.95, 0.08, 1.7, T(0, 0.5, 0), 0.03, 1)
    gaufre(m, 1.5, 1.4, 4, 4, T(0, 0.54, 0) @ RX(pi / 2), 0.2)


@modele
def GaufrierCouvercle(m):  # autour de la charnière ; +X vers la poignée
    m.boite("Violet", 2.2, 0.36, 1.95, T(1.05, 0.24, 0), 0.16)
    m.boite("Sombre", 1.9, 0.1, 1.65, T(1.05, 0.05, 0), 0.03, 1)
    m.etoile("JauneN", 0.42, 0.08, T(1.05, 0.44, 0) @ RX(pi / 2))
    m.tube("Dore", [(0, 0.05, -0.8), (0, 0.05, 0.8)], 0.12, seg=6)
    m.tube("Rose", [(2.1, 0.2, 0.05), (2.42, 0.2, 0.1), (2.42, 0.2, 0.9), (2.1, 0.2, 0.95)], 0.11, seg=6)


# --- Les gourmandises. L'origine est là où la main serre ; elles se montrent vers -Z et +Z. ---
def nuage(m, k, y, r, n, tourne):
    """Un étage de barbe à papa : des boules serrées en rond, comme un nuage."""
    for i, (_, x, z) in enumerate(cercle(n, r * 0.62, tourne)):
        m.boule(k, r * (0.48 if i % 2 else 0.56), T(x, y + r * (0.2 if i % 2 else -0.12), z), 10, 5)


def chantilly(m, r, h, M=I):
    """Une spirale de crème qui finit en pointe."""
    pas = [i / 20 for i in range(21)]
    m.tube("Blanc", [(r * 0.6 * (1 - t) * cos(t * 5 * pi), h * t, r * 0.6 * (1 - t) * sin(t * 5 * pi)) for t in pas], [r * (0.46 - 0.4 * t) for t in pas], M, 7)


def cerise(m, r, M=I):
    m.boule("Rose", r, M, 10, 5)
    m.tube("Bois", [(0, r * 0.8, 0), (r * 0.3, r * 1.9, 0), (r * 1.1, r * 2.6, 0)], r * 0.14, M, 4)


def sucre(m, r, *places):
    """Des étoiles en sucre, qui brillent. Une place : (x, y, z), puis de combien elle penche."""
    for x, y, z, a in places:
        m.etoile("JauneN", r, r * 0.35, T(x, y, z) @ RZ(a))


@modele
def Barbapapa(m):
    m.tour("Blanc", [(0, -0.62), (0.07, -0.6), (0.26, 1)], seg=10)
    nuage(m, "Rose", 1.25, 0.8, 5, 0)
    nuage(m, "Rose", 1.8, 0.62, 3, 0.5)


@modele
def BarbapapaMaison(m):
    m.tour(["Blanc", "Rose"], [(0, -0.58), (0.09, -0.56), (0.36, 1.1)], seg=12)
    nuage(m, "Rose", 1.45, 0.95, 5, 0)
    nuage(m, "Violet", 2.15, 0.98, 5, 0.5)
    nuage(m, "Cyan", 2.85, 0.72, 4, 0)
    sucre(m, 0.3, (0.55, 1.35, -1.02, 0.3), (-0.55, 2.15, -1.02, -0.3), (0.3, 2.9, -0.8, 0.1), (-0.55, 1.35, 1.02, 0.3), (0.55, 2.15, 1.02, -0.3))
    m.etoile("JauneN", 0.42, 0.14, T(0, 3.62, 0))


def pot(m, r0, r1, y0, y1, M):
    """Un pot en carton rayé, son bord roulé."""
    m.tour(["Rose", "Blanc"], [(0, y0), (r0, y0), (r1, y1)], M, 16)
    m.tour("Dore", [(r1 - 0.02, y1 - 0.06), (r1 + 0.07, y1), (r1 - 0.05, y1 + 0.05)], M, 16)


@modele
def Popcorn(m):
    M = T(0, 0, -0.75)  # la main est derrière
    pot(m, 0.46, 0.68, -0.62, 0.7, M)
    tas(m, 9, 0.66, M @ T(0, 0.7, 0))


@modele
def PopcornMaison(m):
    M = T(0, 0, -0.95)
    pot(m, 0.6, 0.9, -0.58, 1, M)
    tas(m, 11, 0.9, M @ T(0, 1, 0), ("Creme", "Dore", "Creme", "Rose", "Jaune"))
    m.tube("Bois", [(-0.62, 1.42, -0.25), (-0.3, 1.66, 0.25), (0, 1.72, -0.3), (0.3, 1.66, 0.25), (0.6, 1.42, -0.25)], 0.09, M, 6)  # le caramel
    for s in (-1, 1):
        m.etoile("JauneN", 0.4, 0.12, M @ T(0, 0.28, s * 0.79) @ RX(s * -0.19))
    sucre(m, 0.27, (-0.45, 1.85, -1.1, 0.4), (0.5, 1.85, -0.85, -0.4))
    cerise(m, 0.24, M @ T(0, 1.92, 0))


def part(m, k, R, e, a, M=I):
    """Une part d'éventail debout, pointe en bas : rayon, épaisseur, demi-angle."""
    prof = [(0, e / 2), (R - e / 3, e / 2), (R, 0), (R - e / 3, -e / 2), (0, -e / 2)]
    Q = M @ RX(-pi / 2)
    m.tour(k, prof, Q, 7, -a, a)
    for b in (-a, a):
        m.ajoute(k[0] if isinstance(k, list) else k, [(r * sin(b), y, r * cos(b)) for r, y in prof], [range(5)], Q)


def pliee(m, R, a, y0):
    """Une crêpe pliée dans son cornet de papier : trois épaisseurs, le chocolat entre deux."""
    for i, k in enumerate(("Creme", "Bois", "Dore", "Creme")):
        part(m, k, R * (1.02 if k == "Bois" else 1), 0.13, a, T(0, y0, -0.19 + i * 0.13) @ RZ(0.1 - i * 0.07))
    for s in (-1, 1):  # les marques de la poêle, des deux côtés
        places = [(x * R * a, -y * R, r * R) for x, y, r in ((-0.55, 0.8, 0.05), (0.02, 0.66, 0.04), (0.5, 0.82, 0.055), (0.15, 0.9, 0.035), (-0.3, 0.92, 0.03))]
        taches(m, "Dore", places, T(0, y0, 0.005 + s * 0.262) @ RX(s * pi / 2) @ E(1, 1, s))
    part(m, ["Cyan", "Blanc"], R * 0.56, 0.64, a * 1.16, T(0, y0 - 0.06, 0))


def chocolat(m, w, y, h, z, r):
    """Un zigzag de chocolat, devant."""
    m.tube("Bois", [(w * (i / 6 - 0.5), y + h * (i % 2), z) for i in range(7)], r, seg=5)


@modele
def Crepe(m):
    pliee(m, 2.35, 0.36, -0.62)
    chocolat(m, 1.05, 1.02, 0.3, -0.27, 0.075)


@modele
def CrepeMaison(m):
    pliee(m, 2.9, 0.4, -0.55)
    chocolat(m, 1.5, 1.4, 0.4, -0.29, 0.08)
    chantilly(m, 0.85, 1.15, T(0, 2.3, 0))
    cerise(m, 0.24, T(-0.62, 2.42, -0.2))
    cerise(m, 0.24, T(0.62, 2.42, -0.2))
    m.etoile("JauneN", 0.4, 0.13, T(0, 3.6, 0))
    sucre(m, 0.28, (-0.3, 2.3, -0.62, 0.3), (0.35, 2.55, -0.5, -0.3))


def gaufre(m, w, h, n, p, M=I, e=0.34):
    """Plaque et quadrillage des deux côtés, debout : largeur, hauteur, barres en long, barres en travers, épaisseur."""
    m.boite("Bois", w, h, e / 2, M, 0.05, 1)
    for i in range(n):
        m.boite("Dore", 0.15, h + 0.06, e, M @ T((w - 0.14) * (i / (n - 1) - 0.5), 0, 0), 0.05, 1)
    for i in range(p):
        m.boite("Dore", w + 0.06, 0.15, e, M @ T(0, (h - 0.14) * (i / (p - 1) - 0.5), 0), 0.05, 1)


def sachet(m, w, e, y0, y1):
    """Un sachet en papier rayé, le haut coupé en dents."""
    l = w / 5
    for i in range(5):
        m.extr("Blanc" if i % 2 else "Violet", [(-l / 2, y0), (l / 2, y0), (l / 2, y1), (0, y1 + 0.14), (-l / 2, y1)], e, T((i - 2) * l, 0, 0))


@modele
def Gaufre(m):
    gaufre(m, 1.35, 1.9, 4, 5, T(0, 0.75, 0))
    sachet(m, 1.5, 0.46, -0.64, 0.4)


@modele
def GaufreMaison(m):
    gaufre(m, 1.75, 2.3, 4, 5, T(0, 0.95, 0), 0.42)
    sachet(m, 1.95, 0.56, -0.58, 0.5)
    chocolat(m, 1.5, 1.35, 0.42, -0.24, 0.08)
    chantilly(m, 0.85, 1.15, T(0, 2.25, 0))
    cerise(m, 0.24, T(-0.62, 2.36, -0.12))
    cerise(m, 0.24, T(0.62, 2.36, -0.12))
    m.etoile("JauneN", 0.4, 0.13, T(0, 3.55, 0))
    sucre(m, 0.28, (-0.3, 2.3, -0.62, 0.3), (0.35, 2.55, -0.5, -0.3))


modele(lambda m: m.enseigne("BARBE À PAPA", 14, 3.2, "RoseN", "JauneN"), "Enseigne1")
modele(lambda m: m.enseigne("POP-CORN", 14, 3.2, "JauneN", "RoseN"), "Enseigne2")
modele(lambda m: m.enseigne("CRÊPES", 14, 3.2, "CyanN", "JauneN"), "Enseigne3")
modele(lambda m: m.enseigne("GAUFRES", 14, 3.2, "VioletN", "JauneN"), "Enseigne4")

for x, z, couleur in ((-38, -60, (1, 0.7, 0.9)), (40, -62, (1, 0.9, 0.5)), (-34, 72, (0.7, 0.95, 1)), (36, 72, (0.85, 0.75, 1))):
    lampe(x, 10, z, couleur, 900, 6)

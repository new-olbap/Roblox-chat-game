"""Machine à pince « Attrape-surprise » : la machine, ses boules, sa vitre, ses commandes, la pince et les panneaux.

Quatre côtés pareils : on dessine celui de devant (-Z), puis on le tourne. La droite du joueur est vers -X.
"""

from outils import *

COTES = [RY(i * pi / 2) for i in range(4)]
TROU = (-2.35, -3.6)  # x, z : là où la pince lâche la boule (TRAPPE dans jeu/src/commun/Machine.luau)


def carre(d, r, n=5):
    """Contour d'un carré aux coins ronds, au sol : demi-côté d, rayon des coins r."""
    return [(sx * (d - r) + r * sin(a), sz * (d - r) + r * cos(a)) for q, (sx, sz) in enumerate(((1, 1), (1, -1), (-1, -1), (-1, 1))) for a in [(q + k / n) * pi / 2 for k in range(n + 1)]]


def manchon(m, k, etages, n=5):
    """Une boîte creuse aux coins ronds. etages : [(hauteur, demi-côté, rayon des coins)] de bas en haut."""
    c = 4 * (n + 1)
    vs = [(x, y, z) for y, d, r in etages for x, z in carre(d, r, n)]
    m.ajoute(k, vs, [[e * c + i, e * c + (i + 1) % c, (e + 1) * c + (i + 1) % c, (e + 1) * c + i] for e in range(len(etages) - 1) for i in range(c)])


def signe(m, k, r, M=I, h=0.78):
    """Un « ? » collé sur une boule de rayon r, tourné vers -Z."""
    plat = Modele()
    plat.texte("x", "?", h, 0)
    b = plat.b["x"]
    b.verts.index_update()
    m.ajoute(k, [(v.co.x, v.co.y, -math.sqrt(r * r - v.co.x**2 - v.co.y**2)) for v in b.verts], [[v.index for v in f.verts] for f in b.faces], M)
    b.free()


@modele
def MachineSol(m):
    """Une petite place ronde, reliée au chemin. Un peu plus haute que lui : elle passe par-dessus."""
    m.tour("Pave", [(0, 0.24), (12.2, 0.24)], seg=48)
    m.tour("Bord", [(12.2, 0.245), (12.6, 0.22), (13, 0)], seg=48)


@modele
def MachinePince(m):
    # Le socle, entre deux bandes dorées, et le plancher sous les boules
    manchon(m, "Grenat", [(0.7, 4.7, 1.25), (3.4, 4.7, 1.25)])
    manchon(m, "Dore", [(0.2, 5.05, 1.4), (0.62, 5.05, 1.4), (0.82, 4.7, 1.25)])
    manchon(m, "Dore", [(3.3, 4.7, 1.25), (3.42, 4.95, 1.4), (3.78, 4.95, 1.4), (3.9, 4.55, 1.6)])
    m.ajoute("Nuit", [(x, 3.86, z) for x, z in carre(4.6, 1.6)], [list(range(24))])
    for M in COTES:
        # Les commandes : une tablette arrondie, bordée d'or
        m.boite("Grenat", 4.2, 0.9, 1.2, M @ T(0, 2.95, -5), 0.35, 3)
        m.boite("Dore", 5.6, 0.3, 1.9, M @ T(0, 3.42, -5.4), 0.14)
        m.boite("Nuit", 5.2, 0.36, 1.6, M @ T(0, 3.64, -5.4), 0.16)
        m.etoile("Dore", 0.95, 0.16, M @ T(1.1, 1.75, -4.72))
        # La porte d'où sort la boule, avec son petit plateau
        m.boite("Noir", 1.7, 1.5, 0.3, M @ T(TROU[0], 1.62, -4.66), 0.14)
        m.tube("Dore", [(TROU[0] + 0.92 * sx, 1.62 + 0.82 * sy, 0) for sx, sy in ((1, 0.6), (0.6, 1), (-0.6, 1), (-1, 0.6), (-1, -0.6), (-0.6, -1), (0.6, -1), (1, -0.6))], 0.12, M @ T(0, 0, -4.78), 6, True)
        m.boite("Dore", 1.9, 0.18, 0.8, M @ T(TROU[0], 0.86, -5.05), 0.08)
        # Le trou, dans le plancher
        m.tour("Dore", [(0.72, 3.88), (0.74, 4.3), (0.84, 4.3), (0.86, 3.88)], M @ T(TROU[0], 0, TROU[1]), 14)
        m.tour("Noir", [(0, 3.92), (0.72, 3.92)], M @ T(TROU[0], 0, TROU[1]), 14)
        # Un montant doré à chaque coin
        m.tube("Dore", [(4.06, 3.8, -4.06), (4.06, 11, -4.06)], 0.2, M, 8)
    # Le toit de chapiteau, rayé grenat et or, et ses festons
    m.tour("Nuit", [(0, 10.95), (5.9, 10.95)], seg=32)
    raies = ["Grenat", "Grenat", "Dore", "Dore"]
    m.tour(raies, [(5.7, 10.95), (6.2, 11), (6.35, 11.3), (5.9, 11.9), (4.5, 12.75), (2.8, 13.6), (1.3, 14.4), (0.5, 15)], seg=32)
    demi = [(cos(k * pi / 6) * 1.2, -0.72 * sin(k * pi / 6)) for k in range(7)]
    for i in range(16):
        m.extr("Dore" if i % 2 else "Grenat", demi, 0.14, RY((i + 0.5) * pi / 8) @ T(0, 11.05, 6.14))
        if i % 2 == 0:
            m.ampoule("ChaudN", 0.3, RY(i * pi / 8) @ T(0, 11.1, 6.42))
    m.boule("Grenat", 0.55, T(0, 15.2, 0))
    m.etoile("Dore", 0.95, 0.24, T(0, 16.2, 0) @ RY(pi / 2))


@modele
def MachineVitre(m):
    """Une vitre d'un seul tenant, aux coins ronds."""
    manchon(m, "Vitre", [(3.85, 4.5, 1.6), (10.95, 4.5, 1.6)])


@modele
def MachineBoules(m):
    """Le tas de boules argentées, toutes pareilles, avec un « ? ». Deux couches, et rien au-dessus des quatre trous."""
    h = random.Random(3)
    trous = [M @ V((TROU[0], 0, TROU[1])) for M in COTES]
    dessous = [(-3.6 + 1.2 * i, 4.4, -3.6 + 1.2 * j) for i in range(7) for j in range(7)]
    dessus = [(-3 + 1.2 * i, 5.1, -3 + 1.2 * j) for i in range(6) for j in range(6)]
    h.shuffle(dessus)
    libres = [[p for p in couche if all(math.hypot(p[0] - t.x, p[2] - t.z) > 1.35 for t in trous)] for couche in (dessous, dessus)]
    for x, y, z in libres[0] + libres[1][:26]:
        M = T(x + h.uniform(-0.05, 0.05), y + h.uniform(-0.05, 0.05), z + h.uniform(-0.05, 0.05))
        m.boule("Argent", 0.55, M, 12, 8)
        # Le « ? » regarde dehors et un peu en l'air
        signe(m, "Sombre", 0.565, M @ RY(math.atan2(-x, -z) + h.uniform(-0.7, 0.7)) @ RX(h.uniform(0.15, 0.9)) @ RZ(h.uniform(-0.4, 0.4)))


@modele
def EnseigneMachine(m):
    m.enseigne("ATTRAPE-SURPRISE", 11, 2.2, "GrenatN", "Dore")
    for s in (-1, 1):
        m.tube("Dore", [(s * 3.4, -0.9, 0.3), (s * 3, -1.3, 1)], 0.14, seg=6)


# --- Les commandes. Leur pied est en 0, sur la tablette. ---
@modele
def Levier(m):
    m.tour("Dore", [(0.55, -0.05), (0.52, 0.1), (0.25, 0.24), (0, 0.26)], seg=14)
    m.tube("Argent", [(0, 0.1, 0), (0, 0.95, 0)], 0.1)
    m.boule("Rouge", 0.34, T(0, 1.15, 0))


@modele
def BoutonRouge(m):
    m.tour("Dore", [(0.85, -0.05), (0.82, 0.12), (0.62, 0.16)], seg=20)
    m.tour("Rouge", [(0.64, 0.05), (0.64, 0.3), (0.5, 0.44), (0, 0.5)], seg=20)


# --- La pince. Fermée, elle tient une boule dont le milieu est 0,9 plus bas. ---
@modele
def Chariot(m):
    m.boite("Dore", 1.2, 0.3, 1.2, T(0, -0.2, 0), 0.1)
    m.cyl("Grenat", 0.3, 0.3, T(0, -0.45, 0), 12)


@modele
def PinceTete(m):
    m.tour("Dore", [(0, 0.5), (0.16, 0.46), (0.42, 0.2), (0.46, 0), (0.4, -0.2), (0, -0.26)], seg=16)
    m.anneau("Grenat", 0.46, 0.07, T(0, 0.02, 0) @ RX(pi / 2), 16, 6)


@modele
def PinceDoigt(m):
    m.boule("Dore", 0.13, u=8, v=6)
    m.tube("Dore", [(0, 0, 0), (0, -0.3, -0.33), (0, -0.75, -0.42), (0, -1.15, -0.28), (0, -1.36, -0.1)], [0.1, 0.1, 0.09, 0.08, 0.06], seg=7)


# --- La boule gagnée : la coque prend la couleur du lot. Les étoiles ne se voient que sur la mythique. ---
@modele
def BouleLot(m):
    m.boule("Var", 0.55, u=20, v=13)


@modele
def BouleSigne(m):
    for M in (I, RY(pi)):
        signe(m, "Sombre", 0.56, M)


@modele
def BouleEtoiles(m):
    h = random.Random(5)
    for i in range(14):
        a, y = i * 2.4, 0.9 - 1.8 * (i + 0.5) / 14
        n = V((math.sqrt(1 - y * y) * sin(a), y, math.sqrt(1 - y * y) * cos(a)))
        M = T(*(n * 0.55)) @ n.to_track_quat("Z", "Y").to_matrix().to_4x4()
        m.etoile("Jaune" if i % 3 else "Blanc", h.uniform(0.09, 0.17), 0.03, M)


@modele
def PanneauMachine(m):
    """Le cadre des panneaux : l'écran de 8,4 studs est au milieu, à 5,6 du sol."""
    m.boite("Nuit", 9.1, 9.1, 0.4, T(0, 0, 0.32), 0.35, 3)
    coin = [(sx * (4.5 - a), sy * (4.5 - b), 0) for sx, sy, a, b in ((1, 1, 0, 0.6), (1, 1, 0.6, 0), (-1, 1, 0.6, 0), (-1, 1, 0, 0.6), (-1, -1, 0, 0.6), (-1, -1, 0.6, 0), (1, -1, 0.6, 0), (1, -1, 0, 0.6))]
    m.tube("Grenat", coin, 0.24, T(0, 0, 0.1), 7, True)
    for s in (-1, 1):
        m.cyl("Dore", 0.28, 1.6, T(s * 3.2, -5, 0.35), 10)
        m.cyl("Dore", 0.7, 0.3, T(s * 3.2, -5.45, 0.35), 14)
    m.etoile("Dore", 0.95, 0.25, T(0, 5, 0.1))


lampe(88, 9.5, 30, (1, 0.8, 0.58), 900, 0)
vue("machine", (58, 11, 44), (88, 7.6, 30), 30)
vue("machine_jeu", (73, 10.6, 30), (86.4, 6, 30), 26)

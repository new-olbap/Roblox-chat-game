"""Buvettes : le stand, les quatre enseignes, une gourmandise pour chacune."""

from outils import *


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
    m.boite("Bois", w, 0.4, 8, T(0, 0.2, 4), 0.1)
    m.boite("Bois", 11, 0.3, 1.6, T(0, 6.4, 7), 0.12)
    m.auvent(w + 2.4, 13, -3.4, 8.6, "Var", chute=2.2)
    for x in (-4.5, 4.5):
        m.tube("Dore", [(x, 11.4, -1.6), (x, 13.4, -2.8)], 0.18)
    for i in range(6):
        m.tour("VarN" if i % 2 else "JauneN", [(0.4, 6.55), (0.42, 7.7), (0.18, 8.1), (0.18, 8.5)], T(-4.4 + i * 1.75, 0, 7), 10)


@modele
def Barbapapa(m):
    m.tour("Creme", [(0.08, -0.1), (0.3, 1.5)], seg=10)
    m.argile(
        "Var",
        [
            ((0, 2.1, 0), 0.72),
            ((0.42, 2.45, 0.1), 0.52),
            ((-0.42, 2.4, -0.1), 0.55),
            ((0.05, 2.85, 0.1), 0.55),
            ((0.2, 2, -0.42), 0.5),
            ((-0.2, 2.1, 0.42), 0.5),
        ],
        grain=0.1,
        tris=700,
    )


@modele
def Popcorn(m):
    m.tour(["Rose", "Blanc"], [(0.6, 0), (0.85, 1.7)], seg=16)
    m.tour("Creme", [(0.85, 1.55), (0, 1.7)], seg=12)
    for i in range(26):
        a, r = random.random() * 6.3, random.random() ** 0.5 * 0.75
        m.boule("Creme" if i % 3 else "Jaune", 0.2 + random.random() * 0.09, T(r * cos(a), 1.75 + (0.75 - r) * 0.8 + random.random() * 0.12, r * sin(a)), 6, 5)


@modele
def Crepe(m):
    m.cyl("Blanc", 1.05, 0.14, T(0, 0.07, 0), 20)
    quart = [(0, 0)] + [(1.7 * sin(t), 1.7 * cos(t)) for t in [-0.45 + j * 0.15 for j in range(7)]]
    for i in range(3):
        m.extr("Creme" if i % 2 else "Dore", quart, 0.09, T(-0.1 + i * 0.05, 0.2 + i * 0.09, 0.75) @ RX(-pi / 2) @ RZ((i - 1) * 0.3))
    m.tube("Bois", [(-0.5 + 0.25 * i, 0.5, (-0.2 if i % 2 else -0.7)) for i in range(5)], 0.06, seg=5)
    m.boule("Rose", 0.2, T(0.1, 0.6, 0.1), 8, 6)


@modele
def Gaufre(m):
    m.cyl("Blanc", 1.1, 0.14, T(0, 0.07, 0), 20)
    M = T(0, 0.35, 0)
    m.boite("Bois", 1.6, 0.22, 1.3, M, 0.08)
    for i in range(5):
        m.boite("Dore", 0.13, 0.34, 1.36, M @ T(-0.72 + i * 0.36, 0.04, 0), 0.05, 1)
    for i in range(4):
        m.boite("Dore", 1.66, 0.34, 0.13, M @ T(0, 0.04, -0.57 + i * 0.38), 0.05, 1)
    m.tour("Blanc", [(0.5, 0.5), (0.58, 0.7), (0.35, 0.95), (0.12, 1.2), (0, 1.4)], seg=12)
    m.boule("Rose", 0.17, T(0, 1.42, 0), 8, 6)


modele(lambda m: m.enseigne("BARBE À PAPA", 14, 3.2, "RoseN", "JauneN"), "Enseigne1")
modele(lambda m: m.enseigne("POP-CORN", 14, 3.2, "JauneN", "RoseN"), "Enseigne2")
modele(lambda m: m.enseigne("CRÊPES", 14, 3.2, "CyanN", "JauneN"), "Enseigne3")
modele(lambda m: m.enseigne("GAUFRES", 14, 3.2, "VioletN", "JauneN"), "Enseigne4")

lampe(-38, 10, -60, (1, 0.7, 0.9), 2500, 6)
lampe(40, 10, -62, (1, 0.9, 0.5), 2500, 6)

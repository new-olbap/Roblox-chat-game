"""Parterres carrés, poteaux à flèches et panneaux des attractions à venir. Les lampadaires et les bancs de la promenade sont ceux de la place."""

from outils import *


@modele
def Parterre(m):
    h = random.Random(5)
    for a in (0, pi / 2, pi, -pi / 2):
        m.boite("Planche", 7, 1.1, 0.4, RY(a) @ T(0, 0.55, 3.5), 0.05, 1)
        m.boite("Bois", 0.7, 1.4, 0.7, RY(a) @ T(3.5, 0.7, 3.5), 0.05, 1)
    m.boite("Buche", 6.8, 0.2, 6.8, T(0, 0.85, 0), 0)
    for i in range(16):
        x, z = -2.55 + 1.7 * (i % 4) + h.uniform(-0.3, 0.3), -2.55 + 1.7 * (i // 4) + h.uniform(-0.3, 0.3)
        touffe(m, T(x, 0.9, z) @ RY(h.random() * 6), "Feuille", 1.1)
        k, y = ("Var", "Blanc", "Var", "Jaune")[(i + i // 4) % 4], h.uniform(1.7, 2.3)
        m.boite("Feuille3", 0.12, y - 0.9, 0.12, T(x, (y + 0.9) / 2, z), 0)
        for j in range(3):  # une fleur en papier plié : trois carrés qui se croisent
            m.boite(k, 0.85, 0.85, 0.1, T(x, y, z) @ RY(j * pi / 3) @ RZ(pi / 4), 0)


def chantier(m, texte):
    """Une barrière rayée, un panneau et trois caisses. Le devant est du côté -Z."""
    for y in (1.5, 2.9):
        for i in range(12):
            m.boite("Rouge" if i % 2 else "Blanc", 2, 0.75, 0.3, T(-11 + 2 * i, y, 0), 0)
    for x in (-11.6, -7.7, 7.7, 11.6):
        m.boite("Bois", 0.6, 3.7, 0.6, T(x, 1.85, 0.35), 0.05, 1)
    for x in (-6.6, 6.6):
        m.boite("Bois", 0.7, 9.6, 0.7, T(x, 4.8, 0.4), 0.05, 1)
    for M in (I, T(0, 0, 0.8) @ RY(pi)):  # le même texte au dos, pour ceux qui sont dans la fête
        m.enseigne(texte, 15, 3.1, "JauneN", "Dore", M @ T(0, 7.6, 0))
        m.enseigne("BIENTÔT", 7.6, 2, "RougeN", "Dore", M @ T(0, 4.85, 0))
    for x, y, z, c, a in ((9.4, 1.3, 3.6, 2.6, 0.3), (12.6, 1.1, 3.2, 2.2, -0.2), (10.4, 3.5, 3.5, 1.8, 0.7)):
        M = T(x, y, z) @ RY(a)
        m.boite("Planche", c, c, c, M, 0)
        for s in (-1, 1):
            m.boite("Bois", c + 0.16, 0.35, c + 0.16, M @ T(0, s * (c / 2 - 0.15), 0), 0)
            m.boite("Bois", 0.35, c, c + 0.16, M @ T(s * (c / 2 - 0.15), 0, 0), 0)


modele(lambda m: chantier(m, "MONTAGNES RUSSES"), "ChantierMontagnes")
modele(lambda m: chantier(m, "MAISON HANTÉE"), "ChantierMaison")
modele(lambda m: chantier(m, "AUTOS TAMPONNEUSES"), "ChantierAutos")


@modele
def PoteauFleches(m):
    m.boite("Bois", 0.7, 10.2, 0.7, T(0, 4.9, 0), 0.06, 1)
    m.boite("Bois", 1.5, 0.7, 1.5, T(0, 0.35, 0), 0.06, 1)
    m.boite("Rouge", 1.1, 0.35, 1.1, T(0, 10.1, 0), 0.05, 1)


def fleche(m, texte, couleur, lettres):
    """Une planche taillée en flèche : elle pointe vers +X et se lit des deux côtés. Son milieu est à l'origine."""
    m.extr(couleur, [(-3.2, -0.6), (2.3, -0.6), (3.2, 0), (2.3, 0.6), (-3.2, 0.6), (-2.8, 0)], 0.3, T(0, 0, -0.5))
    for M in (T(0.15, 0, -0.66), T(0.15, 0, -0.34) @ RY(pi)):
        m.texte(lettres, texte, 0.8, 0.06, M, 4.2)


modele(lambda m: fleche(m, "COLLINE", "Canard", "Blanc"), "FlecheColline")
modele(lambda m: fleche(m, "ÉTANG", "Blanc", "Grenat"), "FlecheEtang")
modele(lambda m: fleche(m, "LABYRINTHE", "Rouge", "Blanc"), "FlecheLabyrinthe")
modele(lambda m: fleche(m, "PROMENADE", "Jaune", "Grenat"), "FlechePromenade")

vue("promenade", (-128, 9, 128), (-141, 5, 60), 24)
for cote in (-140.5, 140.5):
    for z in (-88, -46, 44, 92 if cote < 0 else 127):
        lampe(cote, 13, z, (1, 0.82, 0.6), 900)
for x in (-84, -27, 27, 84):
    for z in (-132.5, 148.5):
        lampe(x, 13, z, (1, 0.82, 0.6), 900)

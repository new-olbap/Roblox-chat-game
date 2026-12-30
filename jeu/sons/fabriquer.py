"""Fabrique tous les sons du jeu par calcul. Rien n'est téléchargé : timbres et mélodies sont écrits ici.

    python fabriquer.py            refait tous les .ogg de ce dossier, puis ../../apercus/sons.mp3, et contrôle le tout
    python fabriquer.py cloche     refait seulement ceux-là

Il faut numpy et ffmpeg. Les petits sons sont accordés sur la gamme de la musique (fa sol la do ré), pour se marier avec elle.
"""
import re
import subprocess
import sys
import zlib
from pathlib import Path

import numpy as np

ICI = Path(__file__).resolve().parent
F = 48000  # échantillons par seconde
TAU = 2 * np.pi
alea = np.random.default_rng(0)  # remis à zéro avant chaque son : même hasard à chaque fabrication


# 1. Outils
def hz(note):
    """« A4 » = 440 Hz. Lettres anglaises, b = bémol."""
    nom, bemol, octave = re.fullmatch(r"([A-G])(b?)(\d)", note).groups()
    return 440 * 2 ** (("C D EF G A B".index(nom) - len(bemol) - 9) / 12 + int(octave) - 4)


def temps(duree):
    return np.arange(round(duree * F)) / F


def bords(x, debut, fin):
    """Entrée et sortie en douceur : aucun clic."""
    a, z = max(2, round(debut * F)), max(2, round(fin * F))
    x = x.copy()
    x[:a] = (x[:a].T * (0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a))).T
    x[-z:] = (x[-z:].T * (0.5 + 0.5 * np.cos(np.pi * np.arange(1, z + 1) / z))).T
    return x


def filtrer(x, bas=0, haut=F, pente=3):
    """Garde ce qui est entre « bas » et « haut » (en Hz), sans bord dur."""
    n = 2 * len(x)
    f = np.fft.rfftfreq(n, 1 / F)
    g = 1 / np.sqrt(1 + (f / haut) ** (2 * pente))
    if bas:
        g[1:] /= np.sqrt(1 + (bas / f[1:]) ** (2 * pente))
        g[0] = 0
    return np.fft.irfft((np.fft.rfft(x, n, axis=0).T * g).T, n, axis=0)[: len(x)]


def bruit(duree, bas, haut):
    """Souffle coloré, d'intensité 1, différent à gauche et à droite."""
    x = filtrer(alea.standard_normal((round(duree * F), 2)), bas, haut)
    return x / np.sqrt(np.mean(x**2))


def tourner(frequence, n=None):
    """Sinus dont la hauteur peut glisser (tableau de fréquences)."""
    if n:
        frequence = np.full(n, frequence)
    return np.sin(TAU * np.cumsum(frequence) / F)


def glisse(debut, fin, duree, vitesse):
    """De « debut » à « fin » Hz ; « vitesse » : secondes pour faire les deux tiers du chemin."""
    return fin + (debut - fin) * np.exp(-temps(duree) / vitesse)


def cote(x, place=0.0):
    """Mono vers stéréo, ou déplace un son : -1 à gauche, 1 à droite."""
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    a = (place + 1) * np.pi / 4
    return x * np.array([np.cos(a), np.sin(a)]) * np.sqrt(2)


class Piste:
    def __init__(self, duree):
        self.x = np.zeros((round(duree * F), 2))

    def poser(self, son, quand, force=1.0, place=0.0):
        i = round(quand * F)
        son = cote(son, place)[: len(self.x) - i]
        self.x[i : i + len(son)] += son * force


def salle(duree, clair=5500):
    """Réponse d'une petite salle, inventée : un nuage d'échos qui s'éteint, plus vite dans l'aigu."""
    x = 0
    for bas, haut, part in ((200, 900, 1), (900, 2800, 0.8), (2800, clair, 0.45)):
        x = x + bruit(duree, bas, haut) * 10 ** (-3 * temps(duree) / (part * duree))[:, None]
    x = bords(x, 0.012, 0.02)
    return x / np.sqrt(np.sum(x**2, axis=0))


def resonner(x, reponse, part, boucle=False):
    """Ajoute la salle. En boucle, la fin résonne dans le début : la reprise ne s'entend pas."""
    n = len(x) if boucle else len(x) + len(reponse)
    y = np.fft.irfft(np.fft.rfft(x, n, axis=0) * np.fft.rfft(reponse, n, axis=0), n, axis=0)
    return x + part * y[: len(x)]


# Filtre « K » de la norme UIT-R BS.1770 : l'oreille entend peu les graves et beaucoup les médiums aigus.
K = (
    ((1.53512485958697, -2.69169618940638, 1.19839281085285), (1, -1.69065929318241, 0.73248077421585)),
    ((1, -2, 1), (1, -1.99004745483398, 0.99007225036621)),
)


def intensite(x, fenetre=0.2):
    """Force ressentie, en dB : la fenêtre de 0,2 s la plus forte (à peu près la mémoire de l'oreille)."""
    n = len(x) + F
    z = np.exp(-1j * TAU * np.arange(n // 2 + 1) / n)
    g = np.prod([np.polyval(b[::-1], z) / np.polyval(a[::-1], z) for b, a in K], axis=0)
    y = np.fft.irfft((np.fft.rfft(x, n, axis=0).T * g).T, n, axis=0)
    cumul = np.concatenate([[0], np.cumsum(np.sum(y**2, axis=1))])
    m = round(fenetre * F)
    return -0.691 + 10 * np.log10((cumul[m:] - cumul[:-m]).max() / m + 1e-12)


def doser(x, niveau, fenetre=3.0):
    return x * 10 ** ((niveau - intensite(x, fenetre)) / 20)


# 2. Instruments
def frapper(f, duree, partiels, attaque=0.002, flou=0.0011):
    """Lame ou corde frappée. partiels : (rapport à la note, force, secondes pour s'éteindre aux deux tiers).
    Une copie à peine désaccordée, différente à gauche et à droite, lui donne de l'air."""
    t = temps(duree)
    x = np.zeros((len(t), 2))
    for rapport, force, chute in partiels:
        w = TAU * rapport * f * t
        corps = force / (1 + (rapport * f / 6000) ** 4) * np.exp(-t / chute)  # rien de piquant au-dessus de 6000 Hz
        for c, sens in enumerate((-1, 1)):
            x[:, c] += corps * (np.sin(w) + 0.3 * np.sin(w * (1 + sens * flou)))
    return bords(x, attaque, min(0.05, duree / 4))


def boite(f, duree=2.2):
    """Boîte à musique : une lame d'acier. Le partiel à 6,27 est celui d'une vraie lame tenue par un bout."""
    c = 0.55 * (1000 / f) ** 0.5
    return frapper(f, duree, ((1, 0.62, 0.45 * c), (1, 0.38, 1.7 * c), (2, 0.13, 0.6 * c), (3, 0.09, 0.35 * c), (6.27, 0.17, 0.05)))


def marimba(f, duree=0.6):
    """Lame de bois : ronde, courte."""
    c = 0.17 * (520 / f) ** 0.5
    return frapper(f, duree, ((1, 1, c), (3.93, 0.16, 0.28 * c), (9.2, 0.04, 0.08 * c)), attaque=0.0025)


def cloche(f, duree, chute):
    """Clochette tenue à la main : la note et sa douzième."""
    return frapper(f, duree, ((1, 1, chute), (2.01, 0.14, 0.5 * chute), (3, 0.34, 0.45 * chute), (5.42, 0.08, 0.12 * chute)))


def harpe(f, duree=0.9):
    return frapper(f, duree, ((1, 1, 0.3), (2, 0.6, 0.22), (3, 0.36, 0.15), (4, 0.17, 0.09), (5, 0.07, 0.05)), attaque=0.005)


def basse(f, duree):
    """Ronde au casque. Les harmoniques 3 à 6 la font deviner sur un téléphone, qui ne rend rien sous 400 Hz."""
    partiels = ((1, 1, 0.95), (2, 0.55, 0.5), (3, 0.3, 0.3), (4, 0.18, 0.2), (5, 0.11, 0.14), (6, 0.07, 0.1))
    return bords(frapper(f, duree + 0.12, partiels, attaque=0.012, flou=0), 0, 0.12)


def tenir(f, duree, jeu, attaque, relache, feutre, vibrato=0.0, copies=((0, 0, 1),)):
    """Son tenu. jeu : force de chaque harmonique. feutre : au-dessus de cette fréquence, il s'assombrit.
    copies : (désaccord, côté, force). Le vibrato n'arrive qu'après l'attaque, comme chez un vrai joueur."""
    t = temps(duree + relache)
    x = np.zeros((len(t), 2))
    arrivee = np.clip((t - 0.25) / 0.5, 0, 1)
    for i, (desaccord, place, force) in enumerate(copies):
        onde = np.sin(TAU * 5.3 * t + 1.7 * i) * arrivee
        phase = TAU * np.cumsum(f * (1 + desaccord + vibrato * onde)) / F + 1.3 * i
        voix = sum(a / (1 + (h * f / feutre) ** 3) * np.sin(h * phase) for h, a in enumerate(jeu, 1) if a and h * f < 9000)
        x += cote(force * voix * (1 + 18 * vibrato * onde), place)
    return bords(x, attaque, relache)


def orgue(f, duree):
    """Petit orgue de manège, feutré : deux rangs de flûtes presque accordés, et un peu de souffle à l'attaque."""
    x = tenir(f, duree, (1, 0.32, 0.2, 0.1, 0.07, 0.04), 0.045, 0.13, 3200, 0.003, ((0, 0, 1), (0.0024, -0.8, 0.28), (-0.002, 0.8, 0.22)))
    souffle = bruit(0.12, 1.6 * f, 4 * f) * np.exp(-temps(0.12) / 0.03)[:, None]
    x[: len(souffle)] += 0.035 * bords(souffle, 0.008, 0.03)
    return x


def nappe(f, duree):
    """Fond très doux : trois copies qui flottent l'une contre l'autre."""
    return tenir(f, duree, (1, 0.4, 0.2, 0.1, 0.06), 0.5, 0.9, 1400, 0.0012, ((0, 0, 0.8), (0.0032, -0.9, 0.6), (-0.0029, 0.9, 0.6)))


def cuivre(f, duree):
    """Cuivre doux : il s'éclaire en montant, puis s'arrondit."""
    t = temps(duree + 0.18)
    eclat = 0.75 + 0.9 * np.exp(-(((t - 0.09) / 0.09) ** 2))
    x = np.zeros((len(t), 2))
    for desaccord, place, force in ((0, 0, 1), (0.0021, -0.7, 0.35), (-0.0024, 0.7, 0.35)):
        phase = TAU * f * (1 + desaccord) * t
        x += cote(force * sum(np.exp(-0.8 * (h - 1) / eclat) / (1 + (h * f / 3200) ** 4) * np.sin(h * phase) for h in range(1, 10)), place)
    return bords(x, 0.03, 0.18)


# 3. Musiques
def lire(partition):
    """« E6:1.5 D6:.5 -:1 » : (temps, note, durée) l'un après l'autre. « - » est un silence, « | » ne sert qu'à lire."""
    t = 0
    for mot in partition.replace("|", " ").split():
        note, duree = mot.split(":")
        if note != "-":
            yield t, note, float(duree)
        t += float(duree)


# Accords : basse, notes légères des temps 2 et 3, notes tenues.
ACCORDS = {
    "F": ("F2", "A3 C4 F4", "F3 C4 G4 A4"),
    "Am": ("A2", "A3 C4 E4", "E3 C4 G4 A4"),
    "Bb": ("Bb2", "A3 D4 F4", "F3 D4 F4 A4"),
    "Bbm": ("Bb2", "G3 Db4 F4", "F3 Db4 F4 G4"),
    "F/C": ("C3", "G3 C4 F4", "F3 C4 F4 G4"),  # sans la : la mélodie passe par si bémol, ils frotteraient
    "F/A": ("A2", "A3 C4 F4", "F3 C4 F4 A4"),
    "Dm": ("D3", "A3 C4 F4", "F3 C4 D4 A4"),
    "Gm": ("G2", "Bb3 D4 F4", "G3 Bb3 D4 F4"),
    "C7": ("C3", "Bb3 C4 E4", "G3 Bb3 C4 G4"),
    "C/Bb": ("Bb2", "G3 C4 E4", "G3 C4 E4 G4"),
    "Db": ("Db3", "Ab3 C4 F4", "F3 C4 F4 Ab4"),
    "Eb": ("Eb3", "G3 Bb3 Eb4", "G3 Bb3 Eb4 G4"),
    "C/E": ("E3", "Bb3 C4 E4", "G3 Bb3 C4 E4"),
}

# Valse lente en fa : A A B A', puis quatre mesures où la mélodie respire avant de reprendre.
GRILLE = """F Am Bb Bbm F/C Dm Gm C7   F Am Bb Bbm F/C Dm Gm+C7 F
Bb C/Bb Am Dm Gm C7 Db C7   F Am Bb Bbm F/C Dm Gm+C7 F   Bb F/A Gm C7""".split()
MELODIE = {
    "boite": """E6:1.5 D6:.5 A5:1 | C6:2 G5:1 | D6:1.5 C6:.5 F5:1 | Db6:2 C6:1 |
        A5:1 Bb5:1 C6:1 | F6:2 E6:1 | D6:1.5 C6:.5 Bb5:1 | G5:2 C6:.5 D6:.5 |
        E6:1 -:2 | -:1 E6:.5 G6:.5 E6:1 | -:3 | -:1 Db6:.5 F6:.5 C6:1 |
        -:3 | -:1 A5:.5 D6:.5 F6:1 | -:3 | -:.5 F5:.5 A5:.5 C6:.5 F6:1 |
        -:3 | -:1 E6:.5 G6:.5 C6:1 | -:3 | -:1 F6:.5 D6:.5 A5:1 |
        -:3 | -:1 E6:.5 C6:.5 G5:1 | F5:1 Ab5:1 C6:1 | Bb5:1 G5:1 C6:.5 D6:.5 |
        E6:1.5 D6:.5 A5:.5 C6:.5 | C6:1 E6:.5 C6:.5 G5:1 | D6:1.5 C6:.5 F5:.5 A5:.5 | Db6:1 F6:.5 Db6:.5 C6:1 |
        A5:.5 C6:.5 Bb5:.5 D6:.5 C6:.5 E6:.5 | F6:2 E6:.5 D6:.5 | D6:1 Bb5:.5 C6:.5 G5:1 | F5:3 |
        A5:2 D6:1 | C6:3 | Bb5:2 D6:1 | G5:1 Bb5:1 C6:.5 D6:.5""",
    "orgue": """-:24 |
        E5:1.5 D5:.5 A4:1 | C5:2 G4:1 | D5:1.5 C5:.5 F4:1 | Db5:2 C5:1 |
        A4:1 Bb4:1 C5:1 | F5:2 D5:1 | Bb4:1.5 A4:.5 G4:1 | F4:2 -:1 |
        D5:1 F5:1 A5:1 | G5:2 E5:1 | C5:1 E5:1 G5:1 | F5:2 D5:1 |
        Bb4:1 D5:1 F5:1 | E5:2 C5:1 | F5:1 Ab5:1 C6:1 | Bb5:1 G5:1 E5:1 |
        E5:1.5 D5:.5 A4:1 | C5:2 G4:1 | D5:1.5 C5:.5 F4:1 | Db5:2 C5:1 |
        A4:1 Bb4:1 C5:1 | F5:2 D5:1 | Bb4:1.5 A4:.5 G4:1 | F4:2.5""",
}


def accompagner(pistes, grille, noire, bercer):
    """Basse au premier temps, deux touches légères ensuite, et la nappe. « bercer » : mesures jouées en arpège."""
    for m, mesure in enumerate(grille):
        debut = 3 * m * noire
        noms = mesure.split("+")
        accord, dernier = ACCORDS[noms[0]], ACCORDS[noms[-1]]
        pistes["basse"].poser(basse(hz(accord[0]), noire * (1.7 if accord is dernier else 1.6)), debut)
        if accord is not dernier:
            pistes["basse"].poser(basse(hz(dernier[0]), noire * 0.8), debut + 2 * noire, 0.8)
        for i, note in enumerate(accord[2].split()):
            pistes["nappe"].poser(nappe(hz(note), 3 * noire - 0.3), debut, 1, (-0.5, 0.4, -0.2, 0.5)[i])
        if m in bercer:
            b, m_, h = accord[1].split()
            for i, note in enumerate((b, m_, h, m_, h)):
                pistes["harpe"].poser(harpe(hz(note)), debut + (i + 1) * noire / 2, 0.75, 0.15 * i - 0.3)
            continue
        for temps_, voix, force in ((1, accord[1].split(), 1.0), (2, dernier[1].split()[1:], 0.8)):
            for i, note in enumerate(voix):
                # Le deuxième temps un rien en avance : c'est ce qui fait tourner une valse.
                quand = debut + temps_ * noire - (0.014 if temps_ == 1 else 0) + 0.011 * i
                pistes["harpe"].poser(harpe(hz(note)), quand, force, -0.35 if temps_ == 1 else 0.35)


def jouer(piste, instrument, partition, noire, place):
    for t, note, duree in lire(partition):
        phrase = 1 + 0.14 * np.sin(np.pi * (t % 24) / 24) + (0.07 if t % 3 == 0 else 0)  # la phrase enfle et retombe
        quand = max(0, t * noire + alea.normal(0, 0.004))
        son = boite(hz(note)) if instrument is boite else instrument(hz(note), duree * noire * 0.96)
        piste.poser(son, quand, phrase * (1 + alea.normal(0, 0.04)), place)


def musique():
    noire = 0.7
    duree = 3 * noire * len(GRILLE)
    pistes = {nom: Piste(duree + 4) for nom in ("boite", "orgue", "harpe", "basse", "nappe")}
    accompagner(pistes, GRILLE, noire, set(range(16, 24)) | set(range(32, 36)))
    jouer(pistes["boite"], boite, MELODIE["boite"], noire, 0.2)
    jouer(pistes["orgue"], orgue, MELODIE["orgue"], noire, -0.2)
    n = round(duree * F)
    niveaux = {"boite": -21, "orgue": -22, "harpe": -26, "basse": -26, "nappe": -31}
    reponse = salle(1.7)
    x = np.zeros((n, 2))
    for nom, piste in pistes.items():
        boucle = piste.x[:n].copy()
        boucle[: len(piste.x) - n] += piste.x[n:]  # ce qui dépasse la fin se pose sur le début
        part = {"boite": 0.34, "orgue": 0.26, "harpe": 0.24, "basse": 0.05, "nappe": 0.3}[nom]
        x += resonner(doser(boucle, niveaux[nom]), reponse, part, boucle=True)
    return x


# Spectacle : la même famille d'accords, en plus vif. 24 mesures d'une seconde et quart, final à 25 s, silence à 30 s.
ACCORDS["Bbm/F"] = ("F2", "Bb3 Db4 F4", "F3 Bb3 Db4 G4")
ACCORDS["Bb6"] = ("Bb2", "Bb3 D4 F4", "G3 Bb3 D4 F4")
GRILLE_SPECTACLE = """F F Bbm/F Bbm/F   F Am Bb Bbm F/C Dm Gm C7
Gm Am Bb6 C7 Db Db Eb C/E   F Bbm/F F F""".split()
MELODIE_SPECTACLE = {
    "boite": """-:1 E6:1 D6:1 | A5:3 | -:1 Db6:1 C6:1 | F5:1 G5:1 C6:.5 D6:.5 |
        E6:1.5 D6:.5 A5:1 | C6:2 G5:1 | D6:1.5 C6:.5 F5:1 | Db6:2 C6:1 |
        A5:1 Bb5:1 C6:1 | F6:2 E6:1 | D6:1.5 C6:.5 Bb5:1 | G5:1.5 A5:.5 C6:1 |
        D6:.5 Bb5:.5 D6:.5 F6:.5 D6:.5 Bb5:.5 | E6:.5 C6:.5 E6:.5 G6:.5 E6:.5 C6:.5 |
        F6:.5 D6:.5 F6:.5 A6:.5 F6:.5 D6:.5 | G6:.5 E6:.5 G6:.5 Bb6:.5 G6:.5 E6:.5 |
        F6:.5 C6:.5 F6:.5 Ab6:.5 F6:.5 C6:.5 | Ab6:.5 F6:.5 Ab6:.5 C7:.5 Ab6:.5 F6:.5 |
        G6:.5 Eb6:.5 G6:.5 Bb6:.5 G6:.5 Eb6:.5 | C6:.5 E6:.5 G6:.5 Bb6:.5 C7:1 |
        A5:1 C6:1 F6:1 | G6:1.5 F6:.5 Db6:1 | F6:6""",
    "orgue": """-:12 | E5:1.5 D5:.5 A4:1 | C5:2 G4:1 | D5:1.5 C5:.5 F4:1 | Db5:2 C5:1 |
        A4:1 Bb4:1 C5:1 | F5:2 E5:1 | D5:1.5 C5:.5 Bb4:1 | G4:1.5 A4:.5 Bb4:1 |
        Bb4:1 D5:1 F5:1 | C5:1 E5:1 G5:1 | D5:1 F5:1 A5:1 | E5:1 G5:1 Bb5:1 |
        F5:1 Ab5:1 C6:1 | Ab5:1 C6:1 F6:1 | G5:1 Bb5:1 Eb6:1 | E5:1 G5:1 Bb5:1 |
        A5:1 C6:1 F6:1 | G5:1.5 F5:.5 Db5:1 | F5:4""",
    "cuivre": """-:36 | D4:3 | E4:3 | F4:3 | G4:3 | Ab4:3 | Ab4:1.5 C5:1.5 | Bb4:3 | Bb4:1 C5:2 |
        C5:.5 C5:.5 C5:1 A4:1 | Db5:1.5 C5:.5 Bb4:1 | A4:4""",
    "cuivre grave": """-:36 | G3:3 | A3:3 | Bb3:3 | C4:3 | F3:3 | F3:3 | G3:3 | G3:3 |
        F3:.5 F3:.5 F3:2 | F3:3 | F3:4""",
}


def spectacle():
    noire = 1.25 / 3
    duree, final = 30, 25
    t = temps(duree)
    pistes = {nom: Piste(duree) for nom in ("boite", "orgue", "cuivre", "harpe", "basse", "nappe", "clochettes", "peaux", "vent")}
    accompagner(pistes, GRILLE_SPECTACLE, noire, set(range(4)) | set(range(12, 20)))
    jouer(pistes["boite"], boite, MELODIE_SPECTACLE["boite"], noire, 0.2)
    jouer(pistes["orgue"], orgue, MELODIE_SPECTACLE["orgue"], noire, -0.15)
    for voix, place in (("cuivre", 0.25), ("cuivre grave", -0.25)):
        jouer(pistes["cuivre"], cuivre, MELODIE_SPECTACLE[voix], noire, place)
    # Une glissade de harpe jusqu'au final, puis deux grands accords.
    for i, note in enumerate("F4 G4 A4 C5 D5 F5 G5 A5 C6 D6 F6 G6 A6 C7".split()):
        pistes["harpe"].poser(harpe(hz(note), 0.7), final - 0.05 * (14 - i), 0.8 + 0.04 * i, i / 7 - 1)
    for quand, force in ((final, 1), (final + 2.5, 0.9)):
        for i, note in enumerate("F4 A4 C5 F5 A5 C6".split()):
            pistes["clochettes"].poser(cloche(hz(note), 2.4, 0.7), quand + 0.008 * i, 0.3 * force, i / 3 - 0.8)
        pistes["peaux"].poser(timbale(hz("F2"), 1.8), quand, force)
    # Le roulement et le souffle montent jusqu'au final.
    for quand in np.arange(final - 5, final - 0.05, 1 / 13):
        monte = (quand - final + 5) / 5
        pistes["peaux"].poser(timbale(hz("C3"), 0.4), quand + alea.normal(0, 0.004), 0.05 + 0.38 * monte**2, alea.uniform(-0.3, 0.3))
    souffle = np.where(t < final, np.exp((t - final) / 0.9), np.exp(-(t - final) / 0.7)) * (t > final - 4)
    pistes["vent"].x += bruit(duree, 2200, 6500) * souffle[:, None]
    # Étincelles, de plus en plus rares
    for quand in final + 0.3 + 3.6 * np.sort(alea.random(26)) ** 1.4:
        pistes["clochettes"].poser(boite(hz(alea.choice("C6 D6 F6 G6 A6 C7".split())), 0.9), quand, 0.16, alea.uniform(-0.8, 0.8))
    niveaux = {"boite": -20, "orgue": -21, "cuivre": -21, "harpe": -25, "basse": -26, "nappe": -28, "clochettes": -21, "peaux": -24, "vent": -33}
    elan = 10 ** (np.interp(t, (0, 5, 15, final - 0.2, final), (-1, -4, -3, -1, 0)) / 20)
    x = sum(doser(piste.x, niveaux[nom]) for nom, piste in pistes.items())
    x = resonner(x * elan[:, None], salle(2.0), 0.3)
    return bords(x, 0.01, 1.6)


# Scène de talents : huit mesures à quatre temps, vives, qui tournent sans fin. La mélodie laisse des trous : on peut chanter par-dessus.
GRILLE_TALENTS = "F Dm Bb C7 F Am Bb C7".split()
MELODIE_TALENTS = """C5:.5 F5:.5 A5:1 G5:.5 F5:.5 D5:1 | -:1.5 F5:.5 A5:.5 C6:.5 A5:1 | D5:.5 F5:.5 Bb5:1 A5:.5 F5:.5 D5:1 | -:1.5 E5:.5 G5:.5 Bb5:.5 G5:1 |
    C5:.5 F5:.5 A5:1 C6:.5 A5:.5 F5:1 | -:1.5 E5:.5 A5:.5 C6:.5 E5:1 | D5:.5 F5:.5 D6:1 C6:.5 Bb5:.5 A5:1 | G5:1 Bb5:.5 A5:.5 G5:.5 E5:.5 -:1"""


def talents():
    noire = 0.48
    n = round(4 * noire * len(GRILLE_TALENTS) * F)
    pistes = {nom: Piste(n / F + 2) for nom in ("marimba", "harpe", "basse", "nappe", "peaux", "mains", "grelots")}
    for t, note, _ in lire(MELODIE_TALENTS):
        pistes["marimba"].poser(marimba(hz(note)), t * noire, 1 + 0.12 * (t % 2 == 0), 0.15)
    for m, nom in enumerate(GRILLE_TALENTS):
        grave, legeres, tenues = ACCORDS[nom]
        for note, place in zip(tenues.split(), (-0.5, 0.4, -0.2, 0.5)):
            pistes["nappe"].poser(nappe(hz(note), 4 * noire - 0.3), 4 * m * noire, 1, place)
        for t in range(4):
            quand = (4 * m + t) * noire
            pistes["peaux"].poser(timbale(hz("F2"), 0.22), quand, 1 if t % 2 == 0 else 0.55)
            pistes["basse"].poser(basse(hz(grave) * (2 if t == 3 else 1), noire * 0.45), quand + (noire / 2 if t % 2 else 0))
            for i, note in enumerate(legeres.split()):  # les accords tombent entre les temps : c'est ce qui donne envie de bouger
                pistes["harpe"].poser(harpe(hz(note), 0.4), quand + noire / 2 + 0.006 * i, 1, -0.35)
            if t % 2:  # on tape dans ses mains : trois claquements presque ensemble
                for i, retard in enumerate((0, 0.011, 0.019)):
                    clac = bruit(0.16, 700, 3800) * np.exp(-temps(0.16) / 0.022)[:, None]
                    pistes["mains"].poser(bords(clac, 0.001, 0.05), quand + retard, 1, 0.3 * i - 0.3)
            for k in (0, 0.5):
                grelot = bruit(0.09, 3500, 6500) * np.exp(-temps(0.09) / 0.02)[:, None]
                pistes["grelots"].poser(bords(grelot, 0.004, 0.03), quand + k * noire, 0.6 + 0.8 * k, 0.5)
    niveaux = {"marimba": -19, "harpe": -26, "basse": -23, "nappe": -33, "peaux": -24, "mains": -28, "grelots": -36}
    x, reponse = np.zeros((n, 2)), salle(0.9)
    for nom, piste in pistes.items():
        boucle = piste.x[:n].copy()
        boucle[: len(piste.x) - n] += piste.x[n:]  # ce qui dépasse la fin se pose sur le début
        x += resonner(doser(boucle, niveaux[nom]), reponse, 0.06 if nom in ("basse", "peaux") else 0.2, boucle=True)
    return x


# 4. Sons courts
def timbale(f, duree):
    return frapper(f, duree, ((1, 1, 0.4), (1.5, 0.5, 0.22), (1.98, 0.3, 0.16), (2.44, 0.16, 0.1), (3.9, 0.1, 0.03)), attaque=0.004)


def poser(duree, *notes):
    """Petite partition : (instant, son, force, côté)."""
    p = Piste(duree)
    for quand, son, force, place in notes:
        p.poser(son, quand, force, place)
    return p.x


def message():
    return poser(0.8, (0, boite(hz("A5"), 0.6), 0.75, -0.2), (0.09, boite(hz("C6"), 0.7), 1, 0.2))


def bouton():
    t = temps(0.13)
    x = tourner(glisse(760, 440, 0.13, 0.014)) * np.exp(-t / 0.022) + 0.2 * tourner(1700, len(t)) * np.exp(-t / 0.006)
    return cote(x) + 0.05 * bruit(0.13, 1200, 3500) * np.exp(-t / 0.004)[:, None]


def refus():
    def non(note, duree):
        return tenir(hz(note), duree, (1, 0.7, 0.6, 0.35, 0.2, 0.1), 0.014, 0.07, 1900)
    return poser(0.42, (0, non("F4", 0.09), 0.9, 0), (0.155, non("D4", 0.15), 1, 0))


def rebours():
    return poser(0.4, (0, marimba(hz("C5"), 0.4), 1, 0), (0, marimba(hz("C6"), 0.3), 0.25, 0))


def depart():
    notes = [(0.034 * i, boite(hz(n), 0.8) + marimba(hz(n), 0.8), 0.7 + 0.1 * i, 0.3 * i - 0.45) for i, n in enumerate("F5 A5 C6 F6".split())]
    return poser(0.95, *notes)


def gagne():
    notes = [(0.095 * i, boite(hz(n), 1), 0.8, 0.25 * i - 0.4) for i, n in enumerate("F5 A5 C6".split())]
    accord = [(0.285, orgue(hz(n), 0.55), 0.22, p) for n, p in (("A4", -0.4), ("C5", 0), ("F5", 0.4))]
    return poser(1.2, *notes, (0.285, cloche(hz("F6"), 0.9, 0.3), 1, 0.1), *accord,
                 (0.46, boite(hz("A6"), 0.7), 0.28, 0.6), (0.57, boite(hz("C7"), 0.6), 0.22, -0.6))


def bouchon():
    t = temps(0.24)
    pop = tourner(glisse(400, 760, 0.24, 0.012)) * np.exp(-t / 0.038)  # il monte : le tube s'ouvre
    recul = 0.45 * tourner(glisse(230, 110, 0.24, 0.03)) * np.exp(-t / 0.05)
    return cote(pop + recul) + 0.3 * bruit(0.24, 500, 2600) * np.exp(-t / 0.011)[:, None]


def touche():
    return poser(0.6, (0, marimba(hz("D5"), 0.3), 0.8, 0), (0.004, cloche(hz("D6"), 0.6, 0.17), 0.8, 0.1), (0.05, cloche(hz("A6"), 0.5, 0.1), 0.18, -0.4))


def piege():
    d = 0.55
    t = temps(d)
    f = glisse(430, 165, d, 0.2) * (1 + 0.09 * np.exp(-t / 0.35) * np.sin(TAU * 11 * t))
    phase = TAU * np.cumsum(f) / F
    bouche = 1500 * np.exp(-t / 0.28) + 350  # la bouche se referme : « bouououp »
    x = sum(np.sin(h * phase) / h**0.8 / (1 + (h * f / bouche) ** 4) for h in range(1, 9))
    return cote(x * np.exp(-t / 0.4))


def cloche_stand():
    pas = 238 / hz("A5")  # un nombre entier de vibrations : chaque coup renforce la cloche au lieu de l'éteindre
    return poser(1.2, *((pas * i, cloche(hz("A5"), 1.2, 0.3), force, 0.25 * (-1) ** i) for i, force in enumerate((1, 0.7, 0.85))))


def feu_artifice():
    d = 1.2
    t = temps(d)
    p = Piste(d)
    p.poser(tourner(glisse(190, 60, d, 0.07)) * np.exp(-t / 0.13), 0, 0.6)
    p.poser(bruit(d, 260, 1500) * np.exp(-t / 0.12)[:, None], 0, 0.42)
    for quand in 0.09 + 0.95 * alea.random(60) ** 1.5:
        etincelle = tourner(alea.uniform(1400, 4000), round(0.06 * F)) * np.exp(-temps(0.06) / alea.uniform(0.007, 0.016))
        p.poser(bords(etincelle, 0.001, 0.02), quand, alea.uniform(0.15, 0.5) * (1.25 - quand), alea.uniform(-0.9, 0.9))
    return resonner(p.x, salle(0.9, 3500), 0.35)


def anneau():
    notes = [(0.055 * i, cloche(hz(n), 0.6, 0.2), 0.8 + 0.1 * i, 0.4 * i - 0.4) for i, n in enumerate("C6 D6 F6".split())]
    return poser(0.8, *notes, (0.2, boite(hz("A6"), 0.5), 0.3, -0.7), (0.27, boite(hz("C7"), 0.5), 0.24, 0.7))


def fanfare():
    p = [(quand, cuivre(hz(n), 0.02), 1.1, place) for quand in (0, 0.14) for n, place in (("A4", 0.2), ("C5", -0.2))]
    p += [(0.28, cuivre(hz(n), 0.62), 0.75, place) for n, place in (("F4", 0), ("A4", 0.3), ("C5", -0.3), ("F5", 0.1))]
    p += [(0.28 + 0.03 * i, cloche(hz(n), 0.85, 0.3), 0.4, 0.5 * i - 0.5) for i, n in enumerate("F5 A5 C6".split())]
    return poser(1.2, *p, (0.28, basse(hz("F3"), 0.7), 0.5, 0))


def applaudir():
    d = 1.2
    p = Piste(d)
    for _ in range(20):  # vingt personnes, chacune à son rythme
        place, hauteur, rythme = alea.uniform(-0.9, 0.9), alea.uniform(700, 1500), alea.uniform(0.17, 0.25)
        for quand in np.arange(alea.uniform(0, rythme), d - 0.1, rythme):
            mains = bruit(0.07, 0.6 * hauteur, 2 * hauteur) * np.exp(-temps(0.07) / alea.uniform(0.009, 0.016))[:, None]
            p.poser(bords(mains, 0.002, 0.02), max(0, quand + alea.normal(0, 0.012)), alea.uniform(0.6, 1), place)
    foule = np.interp(temps(d), (0, 0.06, 0.75, d), (0.7, 1, 0.9, 0))
    return resonner(p.x, salle(0.5, 3500), 0.4) * foule[:, None]


def rire():
    """« Ha ha ha ! » de dessin animé : une gorge (les harmoniques) et une bouche (trois résonances) qui s'ouvre à chaque « ha »."""
    p = Piste(1.05)
    for note, decalage, force, place in ((430, 0, 1, -0.2), (290, 0.022, 0.4, 0.45)):
        for i in range(6):
            t = temps(0.15)
            f = note * alea.normal(1, 0.015) * 0.955**i * (1.08 - 0.16 * t / 0.15)
            phase = TAU * np.cumsum(f) / F
            voix = 0
            for h in range(1, int(4500 / note)):
                bouche = sum(g / (1 + ((h * f - c) / l) ** 2) for c, l, g in ((950, 180, 1), (1500, 220, 0.6), (2950, 350, 0.2)))
                voix = voix + (0.1 + bouche) / h**0.8 * np.sin(h * phase)
            x = cote(voix * np.exp(-(((t - 0.058) / 0.028) ** 2)))
            x += 0.05 * bruit(0.15, 900, 3200) * np.exp(-(((t - 0.018) / 0.014) ** 2))[:, None]  # le souffle du « h »
            p.poser(bords(x, 0.004, 0.02), max(0, decalage + 0.152 * i + alea.normal(0, 0.006)), force * 0.9**i, place)
    return p.x


def confettis():
    d = 1.0
    t = temps(d)
    p = Piste(d)
    p.poser(tourner(glisse(620, 180, d, 0.03)) * np.exp(-t / 0.045), 0, 0.8)
    p.poser(bruit(d, 400, 2400) * np.exp(-t / 0.02)[:, None], 0, 0.3)
    for quand in 0.05 + 0.75 * alea.random(60) ** 1.3:  # le papier qui volette
        p.poser(bords(bruit(0.03, 1800, 5000), 0.006, 0.02), quand, 0.1 * alea.uniform(0.3, 1) * (1 - quand), alea.uniform(-1, 1))
    for i, n in enumerate("C7 A6 F6 G6 D6 C6".split()):
        p.poser(boite(hz(n), 0.5), 0.08 + 0.085 * i, 0.2, 0.6 * (-1) ** i)
    return resonner(p.x, salle(0.4), 0.2)


def vote():
    return poser(0.42, (0, marimba(hz("D5"), 0.3), 0.9, -0.1), (0.07, marimba(hz("A5"), 0.35), 1, 0.1), (0.07, boite(hz("A5"), 0.35), 0.3, 0.1))


def plop():
    def bulle(bas, haut, duree):
        t = temps(duree)
        return tourner(haut - (haut - bas) * np.exp(-t / (0.35 * duree))) * np.sin(np.pi * np.minimum(1, t / duree) ** 0.6) ** 1.5
    return poser(0.26, (0, bulle(260, 900, 0.085), 1, -0.1), (0.1, bulle(420, 1250, 0.06), 0.45, 0.3))


def croquer():
    p = Piste(0.42)
    quand = 0.0
    for i in range(9):  # une croûte qui casse en petits morceaux
        miette = bruit(0.05, alea.uniform(500, 1100), alea.uniform(2400, 4200)) * np.exp(-temps(0.05) / alea.uniform(0.005, 0.011))[:, None]
        p.poser(bords(miette, 0.001, 0.015), quand, alea.uniform(0.6, 1) * 0.87**i, alea.uniform(-0.4, 0.4))
        quand += alea.uniform(0.016, 0.05)
    t = temps(0.42)
    p.poser(tourner(glisse(280, 150, 0.42, 0.03)) * np.exp(-t / 0.035), 0, 0.55)
    return resonner(p.x, salle(0.18, 3500), 0.2)


def trinquer():
    """Deux gourmandises qui se cognent : « toc-toc » de gaufrette, puis deux notes qui sourient. Jamais un bruit de verre."""
    toc = [(q, marimba(hz(n), 0.18), f, p) for q, n, f, p in ((0, "D5", 1, -0.35), (0.035, "F5", 0.9, 0.35))]
    return poser(0.7, *toc, (0.1, boite(hz("A5"), 0.5), 0.35, -0.2), (0.18, boite(hz("D6"), 0.5), 0.35, 0.2))


def pouf():
    t = temps(0.4)
    air = filtrer(bruit(0.4, 250, 2500) * np.exp(-t / 0.05)[:, None], 0, 1500) + 0.8 * bruit(0.4, 200, 750) * np.exp(-t / 0.1)[:, None]
    return bords(0.6 * air, 0.012, 0.1) + 0.6 * cote(tourner(glisse(260, 110, 0.4, 0.05)) * np.exp(-t / 0.07))


def crepitement():
    """Le feu de camp : un souffle grave qui enfle et retombe, des petits « tic », et de temps en temps une bûche qui claque. 8 s en boucle."""
    duree, n, reprise = 8, 8 * F, F
    souffle = filtrer(bruit(duree + 1, 90, 480), 60)
    entre = np.sin(np.pi / 2 * np.arange(reprise) / reprise)[:, None]
    souffle[:reprise] = souffle[:reprise] * entre + souffle[n:] * entre[::-1]  # la fin glisse dans le début
    t = temps(duree)
    enfle = 1 + 0.25 * np.sin(TAU * t / 4 + 1) + 0.2 * np.sin(TAU * 3 * t / 8)  # des vagues qui tombent juste sur 8 s
    p = Piste(duree + 1)
    for quand in np.sort(alea.uniform(0, duree, 58)):
        s = alea.uniform(0.004, 0.014)
        tic = bruit(0.08, alea.uniform(700, 1600), alea.uniform(2600, 5200)) * np.exp(-temps(0.08) / s)[:, None]
        p.poser(bords(tic, 0.0008, 0.02), quand, 0.12 + 0.6 * alea.random() ** 3, alea.uniform(-0.6, 0.6))
    for quand in (1.3, 3.9, 6.4):
        p.poser(frapper(alea.uniform(330, 470), 0.14, ((1, 1, 0.02), (2.7, 0.5, 0.012), (5.1, 0.25, 0.006))), quand, 0.4, alea.uniform(-0.4, 0.4))
    x = p.x[:n] + 0.08 * souffle[:n] * enfle[:, None]
    x[: len(p.x) - n] += p.x[n:]
    return resonner(filtrer(x, 0, 7000), salle(0.25, 3500), 0.12, boucle=True)


def declic():
    """L'appareil photo : le volet s'ouvre, puis se ferme, et une petite note sourit."""
    def volet(grave):
        t = temps(0.12)
        lame = bruit(0.12, 700, 3600) * np.exp(-t / 0.016)[:, None]
        return bords(0.5 * lame + cote(tourner(glisse(grave, 0.7 * grave, 0.12, 0.03)) * np.exp(-t / 0.035)), 0.003, 0.03)
    return poser(0.5, (0, volet(620), 1, -0.15), (0.09, volet(470), 0.9, 0.15), (0.1, boite(hz("C6"), 0.4), 0.3, 0))


# Dans l'ordre de src/commun/Sons.luau, qui est aussi celui de l'aperçu
TOUS = {
    "message": message, "bouton": bouton, "refus": refus, "rebours": rebours, "depart": depart, "gagne": gagne,
    "bouchon": bouchon, "touche": touche, "piege": piege, "cloche": cloche_stand,
    "feuArtifice": feu_artifice, "anneau": anneau, "fanfare": fanfare,
    "applaudir": applaudir, "rire": rire, "confettis": confettis, "vote": vote,
    "plop": plop, "croquer": croquer, "trinquer": trinquer, "pouf": pouf,
    "crepitement": crepitement, "declic": declic,
    "musique": musique, "spectacle": spectacle, "talents": talents,
}
MUSIQUES = ("musique", "spectacle", "talents")
BOUCLES = ("musique", "talents", "crepitement")


# 5. Fabrication et contrôle
def ffmpeg(*options, entree=None):
    return subprocess.run(["ffmpeg", "-v", "error", "-y", *map(str, options)], input=entree, capture_output=True, check=True).stdout


def ecrire(fichier, x, *codec):
    """« bitexact » : ni date ni version dans le fichier, donc le même fichier à chaque fabrication."""
    ffmpeg("-f", "f32le", "-ar", F, "-ac", 2, "-i", "-", *codec, "-map_metadata", -1, "-fflags", "+bitexact", "-flags:a", "+bitexact",
           fichier, entree=x.astype("<f4").tobytes())


def ecouter(nom):
    """Relit un .ogg tel qu'il est : ni la fréquence ni le nombre de voies ne sont convertis, le contrôle verrait l'erreur."""
    return np.frombuffer(ffmpeg("-i", ICI / f"{nom}.ogg", "-f", "f32le", "-"), "<f4").reshape(-1, 2).astype(float)


def finir(nom, x):
    """Même force pour tous, aucune crête, aucun clic, rien de piquant."""
    if nom in MUSIQUES:
        return doser(x, -16)
    if nom in BOUCLES:  # pas d'entrée en douceur : on entendrait un creux à chaque reprise
        x = doser(x, -17, 0.2)
        return x * min(1, 0.75 / np.abs(x).max())
    # Une pointe de petite salle pour que tous semblent venir du même endroit ; à peine pour « bouton », qui doit rester sec.
    x = resonner(filtrer(x, 40, 9000), salle(0.3, 4000), 0.04 if nom == "bouton" else 0.12)
    x = doser(bords(x, 0.0015, 0.04), -17, 0.2)
    return x * min(1, 0.75 / np.abs(x).max())


def decibels(energie):
    return 10 * np.log10(energie + 1e-15)


def couture(x):
    """Un clic à la reprise s'entendrait dans l'aigu : énergie au-dessus de 5000 Hz, 2 ms avant et après la jointure fin-début."""
    return decibels(np.mean(filtrer(np.concatenate([x[-F:], x[:F]]), 5000)[F - 96 : F + 96] ** 2))


def controler(nom, x):
    """Relit le fichier et refuse ce que l'oreille refuserait. x : le son calculé, avant codage."""
    y = ecouter(nom)
    secondes, poids, crete = len(y) / F, (ICI / f"{nom}.ogg").stat().st_size / 1024, np.abs(y).max()
    force = intensite(y, 3 if nom in MUSIQUES else 0.2)
    retard = np.argmax(np.abs(y).max(1) > crete / 100) / F
    spectre = np.sum(np.abs(np.fft.rfft(y, axis=0)) ** 2, axis=1)
    aigu = decibels(spectre[np.fft.rfftfreq(len(y), 1 / F) > 8000].sum() / spectre.sum())
    clic = couture(y) - couture(x) if nom in BOUCLES else decibels(max(np.abs(y[0]).max(), np.abs(y[-1]).max()) ** 2)
    duree = {"musique": 60 <= secondes <= 90 and len(y) == len(x), "spectacle": len(y) == 30 * F, "crepitement": len(y) == len(x),
             "talents": 8 <= secondes <= 16 and len(y) == len(x)}.get(nom, 0.1 <= secondes <= 1.2)
    refus = [quoi for quoi, bon in {
        "durée": duree,
        "crête au-dessus de -1 dB": crete <= 10 ** (-1 / 20),
        "force différente des autres": abs(force - (-16 if nom in MUSIQUES else -17)) < 1.6,
        "silence au début": retard < 0.02 or nom in MUSIQUES,
        "clic": clic < (1.5 if nom in BOUCLES else -34),
        "décalage continu": np.abs(y.mean(0)).max() < 0.001,
        "trop d'aigu": aigu < -20,
        "trop lourd": poids <= (1536 if nom in MUSIQUES else 160 if nom in BOUCLES else 40),
    }.items() if not bon]
    print(f"{nom:12s}{secondes:7.2f} s  crête {decibels(crete**2):5.1f}  force {force:5.1f}  début {1000 * retard:4.1f} ms"
          f"  aigu {aigu:6.1f}  clic {clic:6.1f}  {poids:6.1f} Ko  {'REFUSÉ : ' + ', '.join(refus) if refus else 'bon'}")
    return not refus


def apercu():
    """Tous les sons courts, un blanc entre eux, puis 25 s de musique, le spectacle et la boucle des talents."""
    fichier = ICI.parent.parent / "apercus" / "sons.mp3"
    morceaux, instant = [], 0
    for nom in TOUS:
        y = ecouter(nom)
        if nom == "musique":
            y = bords(y[: 25 * F], 0.01, 2)
        print(f"{int(instant // 60)}:{instant % 60:04.1f} {nom}", end="   ")
        morceaux += [y, np.zeros((round(0.45 * F), 2))]
        instant += len(y) / F + 0.45
    ecrire(fichier, np.concatenate(morceaux), "-c:a", "libmp3lame", "-b:a", "160k")
    print(f"\n{fichier.name} : {instant:.1f} s, {fichier.stat().st_size / 1024:.0f} Ko")


if __name__ == "__main__":
    bons = []
    for nom in sys.argv[1:] or TOUS:
        alea = np.random.default_rng(zlib.crc32(nom.encode()))
        x = finir(nom, TOUS[nom]())
        ecrire(ICI / f"{nom}.ogg", x, "-c:a", "libvorbis", "-q:a", 5)
        bons.append(controler(nom, x))
    if not sys.argv[1:]:
        apercu()
    sys.exit(0 if all(bons) else "Des sons sont refusés.")

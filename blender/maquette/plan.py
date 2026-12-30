"""Le plan proposé pour la carte (apercus/plan_propose.jpg), en studs : x vers la droite, z vers l'avant, l'arche en (0, 62).

shortcut: dossier provisoire, à retirer quand les vraies attractions auront bougé dans `pieces` et `jeu/carte`.
"""
import math

def lisse(p, n=14, ferme=True):
    """Courbe douce (Catmull-Rom) qui passe par tous les points."""
    r, k = [], len(p)
    for i in range(k if ferme else k - 1):
        a, b, c, d = (p[(i + j) % k] if ferme else p[min(max(i + j, 0), k - 1)] for j in (-1, 0, 1, 2))
        for t in (j / n for j in range(n)):
            r.append(tuple(0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t**3) for m in (0, 1)))
    return r if ferme else r + [p[-1]]

# --- Chemins clairs : (points, largeur) ---
BOUCLE = lisse([(0, -59), (34, -58), (56, -45), (70, -24), (73, 6), (71, 32), (60, 53), (43, 70), (22, 79), (0, 81), (-22, 79), (-43, 70), (-56, 52), (-60, 32), (-59.5, 6), (-59, -22), (-53, -44), (-34, -58)])
CHEMINS = [([(0, -38), (0, -60)], 14), ([(0, 38), (0, 82)], 14), ([(-38, -14), (-61, -18)], 12), ([(38, -14), (71, -18)], 12)]
SENTIERS = {
    "feu": lisse([(-50, 61), (-62, 72), (-74, 84), (-84, 90)], ferme=False), "scene": lisse([(56, 58), (66, 70), (72, 82), (76, 90)], ferme=False),
    "ronde": [(0, 82), (0, 104)],
    "lampions": lisse([(73, 9), (90, 9), (102, 14), (108, 24)], ferme=False), "lanterne": lisse([(98, 12), (110, 4), (115, -10), (116, -24)], ferme=False),
    "balcon": lisse([(-24, -60), (-26, -74), (-34, -85), (-44, -91)], ferme=False), "lucioles": lisse([(24, -60), (26, -74), (34, -85), (44, -91)], ferme=False),
}
LARGE, ETROIT = 11, 6

# --- Attractions déplacées : ancienne place et ancien point regardé -> nouvelle place et nouveau point regardé ---
DEPLACES = {
    "Attractions/GrandeRoue": ((0, -86), None, (0, -94), None), "Attractions/Carrousel": ((-84, -22), None, (-95.5, -31), None),
    "StandTir": ((74, -20), (0, -20), (88, -22), (0, -22)), "Lots": ((64, 34), (0, 8), (86, 30), (0, 30)), "Debat": ((-66, 36), (0, 6), (-91, 37), (0, 60)),
    "Decor/Buvette1": ((-38, -62), (0, 0), (-42, -73), (0, 0)), "Decor/Buvette2": ((40, -64), (0, 0), (42, -73), (0, 0)),
    "Decor/Buvette3": ((-34, 74), (0, 50), (-51, 83), (0, 4)), "Decor/Buvette4": ((36, 74), (0, 50), (51, 83), (0, 4)),
}
COINS = {"GrandeRonde": ((0, 107), (0, 112)), "Balcon": ((-58, 90), (-50, -94)), "Lucioles": ((-115, 115), (50, -94)), "Lanterne": ((113, -30), (117, -31)), "Lampions": ((113, 32), (113, 30)), "ClairDeLune": ((-109, 40), None)}
AGRANDI = 1.5  # les nappes d'herbe des coins
NAPPES = {"GrandeRonde": 15, "Balcon": 11, "Lucioles": 7, "Lanterne": 8, "Lampions": 8}  # rayon d'aujourd'hui

FEU, SCENE, PHOTO = (-94, 98.5), (112, 90), (34, 62)
VERS_PHOTO = (22, 80)  # le photomaton regarde la boucle, juste après l'arche
PUBLIC = [(x, z) for x in (94, 87, 80) for z in (84.5, 95.5)]
RESERVE = {"Maison hantée": (-124, -68, -107, -57), "Autos tamponneuses": (62, 124, -107, -50), "Montagnes russes": (-120, 120, -126, -112)}

ARBRES = [(38, -42), (-38, -42), (55, 0), (51, 24), (43, 40), (-28, 58), (-40, 42), (-116, 6), (-119, 28), (-112, 48), (-120, 66), (-119, 86), (-121, 106), (-110, 119), (-90, 121), (-70, 112),
          (-42, 112), (-26, 121), (27, 120), (43, 110), (64, 119), (88, 121), (108, 117), (122, 108), (121, 62), (103, 54), (121, 8)]
PROVISOIRES = [(-112, -92), (-84, -98), (-117, -68), (-90, -76), (80, -98), (110, -92), (118, -62), (90, -70)]  # sur les places gardées, en attendant
BUISSONS = [(45, -30), (-45, -30), (57, -7), (47, 30), (36, 45), (22, 55), (50, 47), (-34, 51), (-46, 34), (-49, 12), (-50, 2), (-110, 12), (-114, 36), (-104, 60), (-116, 76), (-104, 116), (-76, 118), (-62, 98), (-34, 104), (-18, 122),
            (19, 122), (35, 104), (66, 104), (76, 116), (98, 120), (122, 100), (118, 72), (107, 46), (100, 60), (122, 16), (-60, -102), (59, -102)]
# x, z, point regardé
BANCS = [(-47.5, -33, -94, -31), (50, -34, 88, -28), (-20, -49, 0, -94), (20, -49, 0, -94), (62, 14, 86, 24), (-50, 22, -90, 30), (-24, 68, -30, 90), (22, 88, 0, 81)]
ARRIVEE = (0, 36)

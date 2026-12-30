"""Rien ne se chevauche, les endroits où l'on parle sont assez loin, les trajets restent courts. Dessine aussi un croquis.

`python3 controle.py` (il faut `pip install shapely`). `emprises.json` : le contour au sol des modèles d'aujourd'hui.
"""
import json, math, os

os.chdir(os.path.dirname(os.path.abspath(__file__)))
from shapely.geometry import LineString, Point, MultiPoint, box
from shapely.ops import unary_union
from PIL import Image, ImageDraw
from plan import *
B = json.load(open("emprises.json"))  # { groupe: [[x, z]…] } : le contour au sol des vrais modèles, à leur ancienne place

def tourner(p, a0, v0, a1, v1):
    ang = lambda a, v: math.atan2(-(v[0] - a[0]), -(v[1] - a[1])) if v else 0
    t = ang(a1, v1) - ang(a0, v0)
    x, z = p[0] - a0[0], p[1] - a0[1]
    return a1[0] + x * math.cos(t) + z * math.sin(t), a1[1] - x * math.sin(t) + z * math.cos(t)

emprise = {}
for g, pts in B.items():
    d = DEPLACES.get(g)
    if d:
        emprise[g] = [tourner(p, *d) for p in pts]
    elif g == "Entree":
        emprise[g] = pts
nouveaux = {"Feu": Point(FEU).buffer(10), "Scene": box(105, 79, 119, 101), "Public": box(77, 79, 97, 101), "Photomaton": Point(PHOTO).buffer(5)}
for c, (_, n) in COINS.items():
    if n: nouveaux["Coin " + c] = Point(n).buffer({"GrandeRonde": 9, "Balcon": 7.5, "Lanterne": 7, "Lampions": 7.5, "Lucioles": 5.5}[c])
formes = {g: MultiPoint(p).convex_hull if g != "Entree" else unary_union([Point(-15, 62).buffer(2.6), Point(15, 62).buffer(2.6)]) for g, p in emprise.items()} | nouveaux
for n, (a, b, c, d) in RESERVE.items(): formes["Réservé " + n] = box(a, c, b, d)
route = unary_union([LineString(BOUCLE + BOUCLE[:1]).buffer(LARGE / 2)] + [LineString(p).buffer(w / 2, cap_style=2) for p, w in CHEMINS])
sentiers = {n: LineString(p).buffer(ETROIT / 2) for n, p in SENTIERS.items()}
place = Point(0, 0).buffer(44)
bug = []
noms = list(formes)
for i, a in enumerate(noms):
    f = formes[a]
    if not box(-125, -127, 125, 126).contains(f): bug.append(f"{a} sort de la clôture {[round(v) for v in f.bounds]}")
    if f.intersection(route).area > 1 and a != "Entree": bug.append(f"{a} mord sur la boucle de {f.intersection(route).area:.0f}")
    if f.intersects(place): bug.append(f"{a} mord sur la place")
    for b in noms[i + 1:]:
        e = f.distance(formes[b])
        if e < 3 and {a, b} != {"Scene", "Public"}: bug.append(f"{a} et {b} : {e:.1f} stud")
permis = {"feu": "Feu", "scene": "Public", "ronde": "Coin GrandeRonde", "lampions": "Coin Lampions", "lanterne": "Coin Lanterne", "balcon": "Coin Balcon", "lucioles": "Coin Lucioles"}
for n, s in sentiers.items():
    for a, f in formes.items():
        if f.distance(s) < 0.5 and permis.get(n) != a: bug.append(f"sentier {n} touche {a}")
tout = unary_union([route] + list(sentiers.values()))
for t, l, r in (("arbre", ARBRES, 4.2), ("buisson", BUISSONS, 1.8), ("banc", [(x, z) for x, z, *_ in BANCS], 4.5)):
    for p in l:
        d = Point(p).buffer(r)
        if d.distance(tout) < 0.8 and t != "banc" or t == "banc" and d.intersects(tout.buffer(-3)): bug.append(f"{t} {p} trop près d'un chemin")
        if d.intersects(place): bug.append(f"{t} {p} sur la place")
        for a, f in formes.items():
            if d.distance(f) < 0.8: bug.append(f"{t} {p} touche {a}")
        if max(map(abs, p)) + r > 127: bug.append(f"{t} {p} dans la clôture")
l = ARBRES
bug += [f'arbre provisoire {p} hors des places gardées' for p in PROVISOIRES if not any(formes['Réservé ' + n].contains(Point(p).buffer(4)) for n in RESERVE)]
bug += [f"arbres {a} et {b} collés" for i, a in enumerate(l) for b in l[i + 1:] if math.dist(a, b) < 9]
bug += [f"arbre {a} et buisson {b} collés" for a in ARBRES for b in BUISSONS if math.dist(a, b) < 6]
print("\n".join(bug) or "rien ne se chevauche")
dal = tourner((-66 + 11 * 66 / 72.5, 36 - 11 * 30 / 72.5), *DEPLACES["Debat"])
parole = {"Mégaphone": (0, 0), "Feu de camp": FEU, "Scène": SCENE, "Photomaton": PHOTO, "Dalles du débat": dal} | {c: n for c, (_, n) in COINS.items() if n}
print("Milieu à milieu, moins de 80 studs :", sorted((round(math.dist(p, q), 1), a, b) for i, (a, p) in enumerate(parole.items()) for b, q in list(parole.items())[i + 1:] if math.dist(p, q) < 80))
print("Public -> autres :", sorted((round(min(math.dist(s, q) for s in PUBLIC), 1), b) for b, q in parole.items() if b != "Scène")[:4])
print("Vers la musique (centre) : feu", round(math.dist(FEU, (0, 0))), "studs ; scène", round(math.dist(SCENE, (0, 0))))
buts = {"Roue": (0, -66), "Carrousel": (-64, -31), "Tir": (79, -22), "Lots": (77, 30), "Débat": dal, "Barbe à papa": (-36, -63), "Pop-corn": (36, -63), "Crêpes": (-46, 74), "Gaufres": (46, 74), "Feu": (-85, 90), "Scène": (80, 90), "Photomaton": PHOTO, "Grande Ronde": (0, 104), "Balcon": (-44, -91), "Lucioles": (44, -91), "Lanterne": (115, -24), "Lampions": (108, 24)}
print("Depuis l'arrivée, à 16 studs par seconde :", {k: round(math.dist(ARRIVEE, p) / 16, 1) for k, p in buts.items()})
# croquis
E = 4; im = Image.new("RGB", (268 * E, 268 * E), "#1d5b4c"); d = ImageDraw.Draw(im, "RGBA"); P = lambda p: ((p[0] + 134) * E, (p[1] + 134) * E)
def poly(g, c, o=None):
    for q in getattr(g, "geoms", [g]): d.polygon([P(p) for p in q.exterior.coords], fill=c, outline=o)
r = Image.new("L", im.size); dr = ImageDraw.Draw(r)
for q in getattr(tout, "geoms", [tout]):
    dr.polygon([P(p) for p in q.exterior.coords], fill=255)
    for h in q.interiors: dr.polygon([P(p) for p in h.coords], fill=0)
im.paste(Image.new("RGB", im.size, "#cbbcf0"), mask=r); d = ImageDraw.Draw(im, "RGBA")
poly(place, "#5a4a9a")
for a, f in formes.items(): poly(f, "#ff2f9280" if a in nouveaux else "#ffffff30" if a.startswith("Rés") else "#21d4fd90", "white"); d.text(P((f.centroid.x - 8, f.centroid.y)), a.split("/")[-1], fill="white")
for p in ARBRES: d.ellipse([P((p[0] - 4, p[1] - 4)), P((p[0] + 4, p[1] + 4))], fill="#3fd08a")
for p in BUISSONS: d.ellipse([P((p[0] - 1.8, p[1] - 1.8)), P((p[0] + 1.8, p[1] + 1.8))], fill="#8ff0b0")
for x, z, *_ in BANCS: d.ellipse([P((x - 2, z - 2)), P((x + 2, z + 2))], fill="#ffe14d")
for x, z in PUBLIC: d.rectangle([P((x - 1, z - 4.5)), P((x + 1, z + 4.5))], fill="#ffe14d")
d.rectangle([P((-128, -128)), P((128, 128))], outline="#8b5cff", width=3)
os.makedirs("sortie", exist_ok=True)
im.save("sortie/croquis.png")
assert not bug

"""La fête de nuit, modèles posés et éclairés. Sert aux aperçus (modeles.py) et aux films (film.py)."""

from outils import *

INV = CC.inverted()  # Blender -> Roblox
S = bpy.context.scene
CAMERA = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
CAMERA.data.clip_end = 2000
decor = bpy.data.collections.new("Carte")
gabarits = {}  # { modèle: [(couleur, maillage)…] }
teintes = {}


def cadre(c):
    """12 nombres de CFrame:GetComponents() -> matrice."""
    return Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))


def ajouter(maillage, M=I):
    """Un objet de plus dans le décor. M : sa place, dans le repère Roblox."""
    o = bpy.data.objects.new(maillage.name, maillage)
    o.matrix_world = CC @ M @ INV
    decor.objects.link(o)
    return o


def poser(nom, M, couleur):
    """Pose un modèle entier et rend ses objets. couleur : celle des pièces « Var »."""
    objets = []
    for k, me in gabarits[nom]:
        cle = nom, k, couleur if k.startswith("Var") else ""
        if cle not in teintes:
            teintes[cle] = me
            if cle[2]:
                teintes[cle] = me.copy()
                teintes[cle].materials[0] = style(k, couleur)
        objets.append(ajouter(teintes[cle], M))
    return objets


def monter(poses, modeles):
    """Installe toute la carte, le ciel et les lumières."""
    gabarits.update(modeles)
    for c in S.collection.children:  # les modèles rangés dans leurs cases ne se voient pas
        c.hide_render = True
    for o in S.collection.objects:
        o.hide_render = True
    S.collection.children.link(decor)
    for nom, chemin, c, couleur, echelle in poses["poses"]:
        if chemin:
            poser(nom, cadre(c) @ E(echelle), couleur.upper() or "FFFFFF")
    b = bmesh.new()
    bmesh.ops.create_cube(b, size=1)
    sol = bpy.data.meshes.new("Sol")
    b.to_mesh(sol)
    b.free()
    ville = sol.copy()
    sol.transform(CC @ T(0, -0.05, -20) @ E(372, 0.1, 372))
    sol.materials.append(materiau(COUL["Herbe"], False))
    ajouter(sol)
    ville.transform(CC @ T(0, -0.55, -20) @ E(1100, 0.1, 1100))
    ville.materials.append(materiau(COUL["Sombre"], False))
    ajouter(ville)
    for k in ("Herbe", "HerbeC", "Feuille", "Allee", "Bord", "Pave", "Sombre"):  # au sol, aucun reflet
        materiau(COUL[k], False).node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1

    # Ciel : bleu à l'horizon, presque noir au-dessus
    S.world = bpy.data.worlds.new("Nuit")
    S.world.use_nodes = True
    noeuds, liens = S.world.node_tree.nodes, S.world.node_tree.links
    direction, hauteur, degrade = noeuds.new("ShaderNodeTexCoord"), noeuds.new("ShaderNodeSeparateXYZ"), noeuds.new("ShaderNodeValToRGB")
    fond = noeuds["Background"]
    liens.new(direction.outputs["Generated"], hauteur.inputs[0])
    liens.new(hauteur.outputs[2], degrade.inputs[0])
    liens.new(degrade.outputs[0], fond.inputs[0])
    # Plus clair pour éclairer que pour la caméra : c'est l'« Ambient » du jeu, qui adoucit les ombres.
    camera, force = noeuds.new("ShaderNodeLightPath"), noeuds.new("ShaderNodeMix")
    force.inputs[2].default_value, force.inputs[3].default_value = 4.6, 0.85
    liens.new(camera.outputs["Is Camera Ray"], force.inputs[0])
    liens.new(force.outputs[0], fond.inputs[1])
    bas, haut = degrade.color_ramp.elements
    bas.color = (0.016, 0.036, 0.159, 1)
    haut.color = (0.003, 0.007, 0.034, 1)
    haut.position = 0.55
    etoiles, h = Modele(), random.Random(3)
    for _ in range(420):
        a, y = h.uniform(0, 2 * pi), h.uniform(0.015, 0.95) ** 1.6 + 0.015
        etoiles.boule("BlancN", h.uniform(0.7, 1.7), T(1000 * sin(a) * math.sqrt(1 - y * y), 1000 * y, 1000 * cos(a) * math.sqrt(1 - y * y)), 5, 4)
    for _, me in mailler("Etoiles", etoiles):
        ajouter(me)

    def eclairer(genre, puissance, couleur):
        o = bpy.data.objects.new(genre, bpy.data.lights.new(genre, genre))
        o.data.energy = puissance
        o.data.color = couleur
        S.collection.objects.link(o)
        return o

    lune = eclairer("SUN", 2.3, (1.0, 0.791, 0.631))
    lune.data.angle = 0.25
    lune.rotation_euler = (0.7, 0.25, 0.5)
    for x, y, z, couleur, puissance, taille in LAMPES:
        o = eclairer("AREA" if taille else "POINT", puissance, couleur)
        if taille:
            o.data.size = taille
        o.location = CC @ V((x, y, z))

    S.collection.objects.link(CAMERA)
    S.camera = CAMERA
    bpy.ops.preferences.addon_enable(module="cycles")
    S.render.engine = "CYCLES"
    S.cycles.samples = 40
    S.cycles.use_denoising = True
    S.cycles.max_bounces = 4
    S.view_settings.view_transform = "Khronos PBR Neutral"  # garde les néons bien colorés, comme dans le jeu
    S.view_settings.exposure = 0.3
    # La lueur autour des néons : l'effet « Bloom » réglé dans jeu/carte/Ambiance.luau
    lueur = bpy.data.node_groups.new("Lueur", "CompositorNodeTree")
    lueur.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    rendu, halo, sortie = (lueur.nodes.new(n) for n in ("CompositorNodeRLayers", "CompositorNodeGlare", "NodeGroupOutput"))
    for nom, valeur in {"Type": "Bloom", "Threshold": 1.1, "Strength": 0.16, "Size": 0.35}.items():
        halo.inputs[nom].default_value = valeur
    lueur.links.new(rendu.outputs["Image"], halo.inputs["Image"])
    lueur.links.new(halo.outputs["Image"], sortie.inputs[0])
    S.compositing_node_group = lueur
    S.render.use_stamp_filename = False  # sinon le chemin du dossier est écrit dans chaque image


def photo(fichier):
    S.render.filepath = fichier
    bpy.ops.render.render(write_still=True)

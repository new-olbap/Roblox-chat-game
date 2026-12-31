-- Boîte à outils de la carte. Un lieu = un fichier ici, et ses modèles dans blender/pieces/<même nom>.py.
-- Aides : P, cyl, boule, barre, ampoule, guirlande, auvent, banc ; siege, siegeLibre ; lumiere, invite, ecran, enseigne
--    (sur une pièce) ; lieu, modele, creer ; hex, couleur ; pose ; viser (CFrame.lookAt de Lune 0.10.4 est faux).
-- AJOUTER UN OBJET, par exemple une borne dans les coins détente. En studs, Y en haut, -Z devant.
-- 1. La forme simple, dans carte/Coins.luau. Elle porte les collisions, les invites, les sièges et les lumières :
--      local O = require("./outils")
--      local coins = O.lieu("Coins")                        -- le dossier Carte.Coins
--      local cf = O.viser(O.V(60, 0, 60), O.V(0, 0, 0))     -- au sol en (60, 0, 60), face à la place
--      local borne = O.P(coins, O.V(2, 4, 2), cf * O.CFrame.new(0, 2, 0), O.ROUGE, { nom = "Borne" })
--      O.invite(borne, "Lire", "Lire", "Borne")
-- 2. La pose, juste après. Elle mettra le modèle « Borne » dans Carte.Coins (« Coins/Nord » : un sous-dossier) :
--      O.pose("Borne", "Coins", cf, O.CANARD)                 -- CANARD : la couleur des pièces « Var » du modèle
-- 3. Le modèle, dans blender/pieces/Coins.py, dessiné autour du point posé (formes : voir blender/outils.py) :
--      @modele
--      def Borne(m):                                        # nom sans accent ni espace
--          m.boite("Var", 2, 4, 2, T(0, 2, 0))              # dans le jeu : une pièce Borne__Var
--      vue("borne", (50, 6, 50), (60, 3, 60))               # une image d'aperçu : d'où, vers où
-- 4. Quand les modèles sont installés, il ne reste des formes simples que :
--    - visibles : celles nommées Sol, Ecran, DalleA, DalleB ou Arrivee, avec leur texte (SurfaceGui) ;
--    - invisibles : celles qui bloquent le passage, celles qui ont un enfant (invite, lumière…), et Centre, Pivot,
--      Vue, Siege, Depart. Le reste est supprimé, comme les textes des panneaux. Joueurs et clics traversent les modèles.
-- 5. Ce qui bouge ensemble va dans un même Model, forme simple et pose (voir GrandeRoue : Tourne, Cabines).
--    Ce qui se porte va dans ServerStorage.Accessoires, avec une pièce « Handle » et sans O.pose (voir Buvettes).
-- 6. À la fin du fichier : return function(carte) … end, un contrôle rejoué sur la carte fabriquée, ou return nil.
-- 7. Pour voir : construire.luau, modeles.py apercus borne, tester_installateur.luau, tester_jeu.luau, dans cet ordre.
local rbx = require("@lune/roblox")
local Style = require("../src/commun/Style")
local Instance, CFrame, Color3, Enum, UDim2, Vector2 = rbx.Instance, rbx.CFrame, rbx.Color3, rbx.Enum, rbx.UDim2, rbx.Vector2
local V, A = rbx.Vector3.new, CFrame.Angles

local O = { CFrame = CFrame, Enum = Enum, V = V, A = A } :: any

-- 1. Couleurs
function O.hex(code: string): any
	return Color3.fromRGB(tonumber(code:sub(1, 2), 16), tonumber(code:sub(3, 4), 16), tonumber(code:sub(5, 6), 16))
end
O.ROUGE, O.JAUNE, O.CANARD, O.GRENAT, O.BLANC = O.hex("D93A30"), O.hex("F2B33D"), O.hex("2E8C93"), O.hex("A8322C"), O.hex("FFF3DC")
O.NUIT, O.SOMBRE, O.CHEMIN = O.hex("24336B"), O.hex("1A2450"), O.hex("9A5F49")
O.HERBE, O.ALLEE, O.FIL = O.hex("3E8557"), O.hex("F0DDB8"), O.hex("A8493F")
-- Le néon est réservé aux enseignes et à quelques contours. Tout le reste est mat, ou une ampoule de cette couleur chaude.
O.CHAUD, O.DORE = O.hex("FFD29A"), O.hex("E3A63A")
local FETE = { O.ROUGE, O.JAUNE, O.CANARD, O.GRENAT }
-- Rouge, jaune, bleu canard, grenat, puis on recommence : pour alterner dans une boucle.
function O.couleur(i: number): any
	return FETE[i % 4 + 1]
end

-- 2. Orientation : un cadre placé en « a », face avant vers « b ».
-- CFrame.lookAt de Lune 0.10.4 se trompe d'orientation : calcul refait ici.
function O.viser(a: any, b: any): any
	local dos = (a - b).Unit
	local haut = if math.abs(dos.Y) > 0.999 then V(0, 0, 1) else V(0, 1, 0)
	local droite = haut:Cross(dos).Unit
	return CFrame.fromMatrix(a, droite, dos:Cross(droite), dos)
end
-- Contrôle : tout tourne dans le même sens que dans Roblox.
local function verifier(cadre: any, attendu: any)
	assert((cadre.Position - attendu).Magnitude < 1e-4)
end
local DEVANT = CFrame.new(0, 0, -1)
verifier(A(0, math.pi / 2, 0) * DEVANT, V(-1, 0, 0))
verifier(A(math.pi / 2, 0, 0) * DEVANT, V(0, 1, 0))
verifier(A(0, 0, math.pi / 2) * CFrame.new(1, 0, 0), V(0, 1, 0))
for _, d in { V(0, 1, 0), V(3, 4, 0), V(0, 3, 4), V(-2, 1, 5) } do
	verifier(O.viser(V(0, 0, 0), d) * DEVANT, d.Unit)
end

-- 3. Objets et dossiers
O.jeu = Instance.new("DataModel")
function O.creer(classe: string, parent: any, props: { [string]: any }?): any
	local objet = Instance.new(classe)
	for cle, valeur in props or {} do
		objet[cle] = valeur
	end
	objet.Parent = parent
	return objet
end
function O.modele(nom: string, parent: any): any
	return O.creer("Model", parent, { Name = nom })
end
O.carte = O.modele("Carte", O.jeu:GetService("Workspace"))
O.carte.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
-- Un dossier de Carte, créé au premier appel : plusieurs fichiers peuvent remplir le même.
function O.lieu(nom: string): any
	return O.carte:FindFirstChild(nom) or O.modele(nom, O.carte)
end

-- 4. Formes simples
export type Options = {
	nom: string?,
	classe: string?, -- « Seat »… au lieu de « Part »
	forme: string?, -- « Ball » ou « Cylinder » au lieu d'un bloc
	neon: boolean?, -- brille, sans ombre
	mat: any, -- une autre matière
	trans: number?, -- 0 : opaque, 1 : invisible
	solide: boolean?, -- false : on passe à travers
	ombre: boolean?, -- false : pas d'ombre
	ancre: boolean?, -- false : pas fixé (accessoires)
	fantome: boolean?, -- ni collision, ni contact, ni clic : du décor
}
function O.P(parent: any, taille: any, cadre: any, couleur: any, options: Options?): any
	local o = options or {} :: Options
	local p = Instance.new(o.classe or "Part")
	p.Name = o.nom or "Part"
	p.Anchored = o.ancre ~= false
	p.Size = taille
	p.CFrame = cadre
	p.Color = couleur
	p.Material = if o.neon then Enum.Material.Neon else o.mat or Enum.Material.SmoothPlastic
	if o.forme then
		p.Shape = Enum.PartType[o.forme]
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = o.solide ~= false
	p.Transparency = o.trans or 0
	p.CastShadow = not o.neon and o.ombre ~= false
	if o.fantome then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
	p.Parent = parent
	return p
end
local P = O.P

local function avecForme(options: Options?, forme: string): Options
	local o = table.clone(options or {}) :: Options
	o.forme = forme
	return o
end
-- Cylindre debout.
function O.cyl(parent: any, diametre: number, hauteur: number, cadre: any, couleur: any, options: Options?): any
	return P(parent, V(hauteur, diametre, diametre), cadre * A(0, 0, math.pi / 2), couleur, avecForme(options, "Cylinder"))
end
function O.boule(parent: any, diametre: number, cadre: any, couleur: any, options: Options?): any
	return P(parent, V(diametre, diametre, diametre), cadre, couleur, avecForme(options, "Ball"))
end
function O.ampoule(parent: any, diametre: number, cadre: any, couleur: any): any
	return O.boule(parent, diametre, cadre, couleur, { neon = true, fantome = true })
end
-- Barre carrée d'un point à un autre.
function O.barre(parent: any, a: any, b: any, epaisseur: number, couleur: any, options: Options?): any
	return P(parent, V(epaisseur, epaisseur, (b - a).Magnitude), O.viser((a + b) / 2, b), couleur, options)
end
-- Siège de manège : on n'y est assis que par le serveur (Sieges.asseoir).
function O.siege(parent: any, cadre: any): any
	local p = P(parent, V(2.2, 0.4, 2), cadre, O.BLANC, { classe = "Seat", nom = "Siege", trans = 1, ombre = false, solide = false })
	p.CanTouch = false
	p.CanQuery = false
	return p
end
-- Siège de banc : on s'y assoit en marchant dessus.
function O.siegeLibre(parent: any, taille: any, cadre: any): any
	return P(parent, taille, cadre, O.BLANC, { classe = "Seat", nom = "Siege", trans = 1, ombre = false })
end

-- 5. Ce qu'on accroche à une pièce
function O.lumiere(p: any, couleur: any, portee: number, force: number)
	O.creer("PointLight", p, { Color = couleur, Range = portee, Brightness = force })
end
-- Le bouton de Roblox, avec son dessin à lui. « deuxieme » : un autre choix au même endroit, sur F (Y à la manette), à côté du premier.
function O.invite(p: any, nom: string, action: string, objet: string, deuxieme: boolean?): any
	return O.creer("ProximityPrompt", p, {
		Name = nom,
		ActionText = action,
		ObjectText = objet,
		KeyboardKeyCode = if deuxieme then Enum.KeyCode.F else Enum.KeyCode.E,
		GamepadKeyCode = if deuxieme then Enum.KeyCode.ButtonY else Enum.KeyCode.ButtonX,
		UIOffset = Vector2.new(0, if deuxieme then -84 else 0), -- en pixels : un bouton en fait 72 de haut
		MaxActivationDistance = 12,
		MaxIndicatorDistance = 40, -- le petit repère de Roblox : de loin, on voit où il se passe quelque chose
		RequiresLineOfSight = false,
		HoldDuration = 0,
	})
end
-- Textes sur la face avant. Chaque ligne : nom, t (texte), c (couleur), et x, y, w, h de 0 à 1.
function O.ecran(p: any, lignes: { any })
	local gui = O.creer("SurfaceGui", p, {
		Name = "Gui",
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 30,
		LightInfluence = 0,
	})
	for _, l in lignes do
		O.creer("TextLabel", gui, {
			Name = l.nom,
			Text = l.t,
			Position = UDim2.fromScale(l.x, l.y),
			Size = UDim2.fromScale(l.w, l.h),
			BackgroundTransparency = 1,
			TextColor3 = l.c or O.BLANC,
			TextScaled = true,
			FontFace = rbx.Font.new(Style.policeTitre, Enum.FontWeight[Style.graisseTitre]),
		})
	end
end
-- Un seul titre, sur tout le panneau.
function O.enseigne(p: any, texte: string, couleur: any)
	O.ecran(p, { { nom = "Titre", t = texte, x = 0.04, y = 0.1, w = 0.92, h = 0.8, c = couleur } })
end

-- 6. Décor de fête
-- Fil d'ampoules entre deux points, qui pend de « fleche » studs au milieu.
function O.guirlande(parent: any, a: any, b: any, n: number, fleche: number)
	local avant = a
	for i = 1, n do
		local t = i / n
		local point = a:Lerp(b, t) - V(0, math.sin(t * math.pi) * fleche, 0)
		O.barre(parent, avant, point, 0.12, O.SOMBRE, { fantome = true, ombre = false })
		if i < n then
			O.ampoule(parent, 0.8, CFrame.new(point), O.CHAUD)
		end
		avant = point
	end
end
-- Toit rayé au-dessus d'un stand, avec une ampoule toutes les deux bandes.
function O.auvent(parent: any, cadre: any, largeur: number, profondeur: number, y: number, couleur: any)
	local n = math.floor(largeur / 3)
	for i = 1, n do
		local x = -largeur / 2 + (i - 0.5) * largeur / n
		P(parent, V(largeur / n, 0.5, profondeur + 1), cadre * CFrame.new(x, y, 0) * A(-0.16, 0, 0), if i % 2 == 0 then O.BLANC else couleur)
		if i % 2 == 1 then
			O.ampoule(parent, 0.8, cadre * CFrame.new(x, y - 1.2, -profondeur / 2 - 0.6), O.CHAUD)
		end
	end
end
-- Banc de trois places. « chemin » : le dossier de Carte où va son modèle.
function O.banc(parent: any, chemin: string, cadre: any, couleur: any, modele: string?)
	O.pose(modele or "Banc", chemin, cadre, couleur)
	P(parent, V(9, 0.8, 2.6), cadre * CFrame.new(0, 1.6, 0), couleur)
	P(parent, V(9, 2.4, 0.6), cadre * CFrame.new(0, 3.4, 1.2), couleur)
	for _, x in { -3.6, 3.6 } do
		P(parent, V(0.8, 1.3, 2.2), cadre * CFrame.new(x, 0.65, 0), O.BLANC)
	end
	for _, x in { -3, 0, 3 } do
		O.siegeLibre(parent, V(2.4, 0.3, 2.2), cadre * CFrame.new(x, 2.1, -0.1))
	end
end
-- Gros coussin rond : on s'y assoit en marchant dessus ou avec son bouton. Il s'écrase tout seul (client/Coins.luau trouve tous les « Coussin1, 2… »).
function O.coussin(parent: any, chemin: string, i: number, cadre: any)
	local nom = "Coussin" .. i
	local modele, couleur = O.modele(nom, parent), O.couleur(i - 1)
	O.pose("Coussin", `{chemin}/{nom}`, cadre, couleur)
	O.cyl(modele, 3.4, 1.5, cadre * CFrame.new(0, 0.75, 0), couleur, { fantome = true })
	-- Roblox tient un joueur assis 1,5 stud au-dessus du haut du siège : ici, posé sur le coussin écrasé (1,5 x 0,72 = 1,08).
	local siege = O.siegeLibre(modele, V(2.4, 1, 2.4), cadre * CFrame.new(0, 0.5, 0))
	local invite = O.invite(siege, "Asseoir", "S'asseoir", "Coussin")
	invite.MaxActivationDistance = 5 -- assis, on ne voit pas celles des voisins
	invite.MaxIndicatorDistance = 0 -- il y en a trop
end

-- 7. Emplacements des modèles Blender : { modèle, dossier dans Carte, cadre, couleur des pièces « Var », échelle }
O.poses = {}
function O.pose(modele: string, chemin: string, cadre: any, couleur: any?, echelle: number?)
	table.insert(O.poses, { modele, chemin, { cadre:GetComponents() }, if couleur then couleur:ToHex() else "", echelle or 1 })
end

-- 8. Ce que src/client/Maneges.luau attend d'un manège : à rejouer dans le contrôle de chaque manège.
function O.controlerManege(manege: any)
	assert(manege.Centre and manege.Tourne and manege.Quai:FindFirstChildOfClass("ProximityPrompt") and manege:GetAttribute("Periode"))
	for _, cabine in manege.Cabines:GetChildren() do
		assert(cabine.Pivot)
	end
end

return O

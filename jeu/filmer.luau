-- Joue une scène avec les vrais scripts du jeu et note, image par image, ce qu'un des joueurs a sous les yeux.
--   lune run filmer.luau <scène> [image …]       après tester_installateur.luau. Avec des numéros, s'arrête au plus grand
-- Il écrit sortie/film_<scène>.json (format : ../blender/film.py et ecran.luau). Ensuite, pour en faire une image :
--   node ecran.mjs <scène> surfaces              les écrans du décor
--   python ../blender/modeles.py film <scène>    le décor et les joueurs
--   node ecran.mjs <scène>                       l'interface par-dessus
--   node ecran.mjs <scène> video                 ../apercus/<scène>.mp4, ou .jpg pour une photo
--
-- Une scène est un fichier scenes/<nom>.luau, qui rend :
--   images, ips         combien d'images, combien par seconde (un diviseur de 60). ips = 1 : des photos
--   largeur, hauteur    l'écran du joueur, en pixels. Téléphone : 844 x 390 (jusqu'à 500 de haut, il joue avec les doigts)
--   debut(sim, O)       installe la scène, serveur déjà démarré, et rend le nom du joueur dont on voit l'écran
--   chaque(sim, O, n)   facultatif : avant chaque image (la première est la 1). Avancer sim.heure ici, c'est changer de plan
--   camera(sim, O, n)   facultatif : CFrame et champ vertical en degrés. Sinon, la caméra du jeu de ce joueur
--   sansInterface       facultatif : sans menus ni boutons
-- « sim » vient de simulateur.luau. « O » vient de essais/outils.luau, avec en plus O.viser(d'où, vers où) pour la caméra.
local fs, process, serde, rbx = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local creerSim = require("./simulateur")
local Ecran = require("./ecran")
local O = require("./essais/outils")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local nom = process.args[1] or ""
assert(fs.isFile(`scenes/{nom}.luau`), "écris le nom d'une scène du dossier scenes, par exemple : lune run filmer.luau menu")
local scene = require("./scenes/" .. nom) :: any
local derniere = if process.args[2] then 1 else scene.images
for i = 2, #process.args do
	local n = tonumber(process.args[i])
	assert(n and n >= 1 and n <= scene.images, `la scène va de l'image 1 à la {scene.images}`)
	derniere = math.max(derniere, n)
end
assert(60 % scene.ips == 0, "ips doit diviser 60 : c'est l'horloge du simulateur")

-- CFrame.lookAt de Lune 0.10.4 se trompe d'orientation : calcul refait ici.
function O.viser(a: any, b: any): any
	local dos = (a - b).Unit
	local haut = if math.abs(dos.Y) > 0.999 then V(0, 0, 1) else V(0, 1, 0)
	local droite = haut:Cross(dos).Unit
	return CFrame.fromMatrix(a, droite, dos:Cross(droite), dos)
end

local function nombres(...: number): { number }
	local t = { ... }
	for i, x in t do
		t[i] = math.round(x * 1e4) / 1e4
	end
	return t
end
local function nombre(x: number): number
	return nombres(x)[1]
end
local function point(v: any): { number }
	return nombres(v.X, v.Y, v.Z)
end
local function cadre(c: any): { number }
	return nombres(c:GetComponents())
end

-- 1. Comment est chaque pièce de la carte avant que les scripts y touchent, puis la scène.
math.randomseed(1)
O.fichier = "sortie/FeteForaine_modeles.rbxl"
local sim = creerSim(O.fichier)
local arriver = sim.arriver
function sim.arriver(qui: string, options: any): any -- chacun a l'écran et les commandes de la scène, sauf si elle lui en donne d'autres
	options = options or {}
	options.ecran = options.ecran or rbx.Vector2.new(scene.largeur, scene.hauteur)
	options.materiel = options.materiel or (if scene.hauteur <= 500 then "Touch" else nil)
	return arriver(qui, options)
end
local carte = {}
for cle, objet in sim.serveur.parCle do
	if objet:IsA("BasePart") and objet:IsDescendantOf(sim.serveur.jeu.Workspace) then
		table.insert(carte, {
			cle = cle,
			modele = objet:GetAttribute("Modele"),
			inverse = objet.CFrame:Inverse(),
			taille = objet.Size,
			couleur = objet.Color,
			trans = objet.Transparency,
			film = { nom = objet.Name, repos = point(objet.CFrame.Position) } :: any,
		})
	end
end
sim.demarrer()
sim.demarrer = function() end -- une scène qui l'appelle aussi ne lance pas le serveur deux fois
local vu = assert(sim.clientDe[scene.debut(sim, O)], "debut doit rendre le nom d'un joueur qui a un écran")
local espace = vu.jeu.Workspace
local deLaCarte = {}
for _, p in carte do
	local objet = vu.parCle[p.cle]
	if objet then -- nil : un script l'a détruite pendant « debut », elle sera notée invisible
		deLaCarte[objet] = p
	end
end
local film = {
	nom = nom,
	ips = scene.ips,
	images = derniere,
	largeur = scene.largeur,
	hauteur = scene.hauteur,
	sansInterface = scene.sansInterface,
	cameras = {},
	pieces = {},
	neuves = {},
	copies = {},
	joueurs = {},
	gerbes = {},
	surfaces = {},
	surfacesArbres = {},
	ecrans = {},
	ecranParImage = {},
	vues = { images = 0, cameras = {}, joueurs = {}, neuves = {} } :: any,
}

-- 2. Les objets. Une liste ne commence qu'au premier changement : les images d'avant reçoivent la valeur de départ.
local function noter(t: any, liste: string, n: number, change: any, depart: any)
	if change and not t[liste] then
		t[liste] = table.create(n - 1, depart)
	end
	if t[liste] then
		t[liste][n] = change or depart
	end
end
local IMMOBILE = cadre(CFrame.new())
local function noterPiece(p: any, objet: any, n: number)
	local d = objet.CFrame * p.inverse
	local ecart = d.Position.Magnitude + (d.RightVector - V(1, 0, 0)).Magnitude + (d.UpVector - V(0, 1, 0)).Magnitude
	noter(p.film, "cadres", n, ecart > 1e-3 and cadre(d), IMMOBILE)
	noter(p.film, "tailles", n, (objet.Size - p.taille).Magnitude > 1e-3 and point(objet.Size / p.taille), { 1, 1, 1 })
	noter(p.film, "couleurs", n, objet.Color ~= p.couleur and objet.Color:ToHex(), p.couleur:ToHex())
	noter(p.film, "trans", n, objet.Transparency ~= p.trans and nombre(objet.Transparency), p.trans)
end

local neuves = {}
local function noterNeuve(objet: any, n: number)
	local neuve = neuves[objet]
	if not neuve then
		local forme = if objet.ClassName == "Part" then objet.Shape.Name else "Block"
		neuve = { forme = forme, neon = objet.Material.Name == "Neon", couleur = objet.Color:ToHex(), images = {} }
		neuves[objet] = neuve
		table.insert(film.neuves, neuve)
	end
	neuve.images[tostring(n)] = { c = cadre(objet.CFrame), s = point(objet.Size), t = nombre(objet.Transparency), k = objet.Color:ToHex() }
end

-- Un modèle Blender copié par un script : ses pièces ont le même parent. Une seule suffit pour savoir où il est posé, et à quelle échelle.
local boites = serde.decode("json", fs.readFile("sortie/boites.json"))
local origines = serde.decode("json", fs.readFile("../blender/poses.json")).origines
local copies = {}
local function noterCopie(objet: any, n: number)
	local modele, cle = objet.Name:match("^(%w+)__(%w+)$")
	local boite = boites[objet.Name]
	if not boite then
		return -- « Disque » et « Coeur » ont perdu le nom de leur modèle : ses autres pièces suffisent
	end
	copies[objet.Parent] = copies[objet.Parent] or {}
	local copie = copies[objet.Parent][modele]
	if not copie then
		copie = { modele = modele, images = {} }
		copies[objet.Parent][modele] = copie
		table.insert(film.copies, copie)
	end
	if cle:sub(1, 3) == "Var" then
		copie.couleur = copie.couleur or objet.Color:ToHex()
	end
	local bas, haut = V(table.unpack(boite[1])), V(table.unpack(boite[2]))
	local echelle = objet.Size.Magnitude / (haut - bas).Magnitude
	local centre = ((bas + haut) / 2 - V(table.unpack(origines[modele]))) * echelle
	local image = copie.images[tostring(n)] or { v = {}, t = {} }
	image.c, image.e, image.v[cle], image.t[cle] = cadre(objet.CFrame * CFrame.new(-centre)), nombre(echelle), true, nombre(objet.Transparency)
	image.k = if cle == "Var" then objet.Color:ToHex() else image.k
	copie.images[tostring(n)] = image
end

-- 3. Les joueurs. Tant que le simulateur ne donne pas les 15 membres d'un corps R15, on les déduit : debout, ou assis les genoux pliés.
-- { membre, tenu par, articulation vue du centre de celui qui tient, puis du centre du membre, angle quand on est assis }
local CORPS = {
	{ "LowerTorso", "HumanoidRootPart", V(0, -1, 0), V(0, -0.2, 0), 0 },
	{ "UpperTorso", "LowerTorso", V(0, 0.2, 0), V(0, -0.8, 0), 0 },
	{ "Head", "UpperTorso", V(0, 0.8, 0), V(0, -0.6, 0), 0 },
}
for _, c in { { "Left", -1 }, { "Right", 1 } } do
	local cote, x = c[1], c[2]
	table.insert(CORPS, { cote .. "UpperArm", "UpperTorso", V(x, 0.563, 0), V(-x / 2, 0.394, 0), 35 })
	table.insert(CORPS, { cote .. "LowerArm", cote .. "UpperArm", V(0, -0.334, 0), V(0, 0.259, 0), 40 })
	table.insert(CORPS, { cote .. "Hand", cote .. "LowerArm", V(0, -0.501, 0), V(0, 0.125, 0), 0 })
	table.insert(CORPS, { cote .. "UpperLeg", "LowerTorso", V(x / 2, -0.2, 0), V(0, 0.421, 0), 90 })
	table.insert(CORPS, { cote .. "LowerLeg", cote .. "UpperLeg", V(0, -0.401, 0), V(0, 0.379, 0), -90 })
	table.insert(CORPS, { cote .. "Foot", cote .. "LowerLeg", V(0, -0.547, 0), V(0, 0.101, 0), 0 })
end
local MEMBRES = { HumanoidRootPart = true }
for _, m in CORPS do
	MEMBRES[m[1]] = true
end
local function membres(perso: any): { [string]: { number } }
	local t = {}
	local entier, assis = perso:FindFirstChild("UpperTorso"), vu.assisSur[perso.Humanoid]
	local deduits = { HumanoidRootPart = perso.HumanoidRootPart.CFrame }
	for _, m in CORPS do
		local membre = perso:FindFirstChild(m[1])
		if not entier then
			local angle = math.rad(if assis then m[5] else 0)
			deduits[m[1]] = deduits[m[2]] * CFrame.new(m[3]) * CFrame.Angles(angle, 0, 0) * CFrame.new(-m[4])
			t[m[1]] = cadre(deduits[m[1]])
		elseif membre and membre.Transparency < 1 then
			t[m[1]] = cadre(membre.CFrame)
		end
	end
	return t
end
local HAUTS = { "FF6FB5", "21D4FD", "FFE14D", "8B5CFF" } -- la couleur de chacun, par ordre d'arrivée
local parNom = {}
local function noterJoueurs(n: number)
	for _, joueur in vu.jeu:GetService("Players"):GetPlayers() do
		if not parNom[joueur.Name] then
			parNom[joueur.Name] = { nom = joueur.Name, couleur = HAUTS[#film.joueurs % #HAUTS + 1], images = table.create(n - 1, {}) }
			table.insert(film.joueurs, parNom[joueur.Name])
		end
		local perso = joueur.Character
		parNom[joueur.Name].images[n] = if perso and perso.Parent then membres(perso) else {}
	end
	for _, j in film.joueurs do
		j.images[n] = j.images[n] or {} -- il est parti
	end
end

-- Les scènes 3D posées dans l'interface (ViewportFrame) : un petit film à part, dont chaque « image » est une scène différente.
local vues, dansVues = {}, {}
function Ecran.vue(objet: any): number?
	local camera, taille = objet.CurrentCamera, objet.AbsoluteSize
	if not camera or taille.Y == 0 then
		return nil -- sa taille arrive au tour suivant
	end
	local corps, formes = {}, {}
	for _, o in objet:GetDescendants() do
		if o:IsA("Model") and o:FindFirstChild("UpperTorso") then
			corps[o.Name] = membres(o)
		elseif o:IsA("BasePart") and o.Transparency < 1 and not (MEMBRES[o.Name] and o.Parent:FindFirstChild("UpperTorso")) then
			table.insert(formes, { forme = if o.ClassName == "Part" then o.Shape.Name else "Block", c = cadre(o.CFrame), s = point(o.Size), t = nombre(o.Transparency), k = o.Color:ToHex() })
		end
	end
	local vue = { c = cadre(camera.CFrame), f = nombre(camera.FieldOfView), rapport = nombre(taille.X / taille.Y) }
	local texte = serde.encode("json", { vue, corps, formes })
	if not vues[texte] then
		film.vues.images += 1
		local n = film.vues.images
		vues[texte], film.vues.cameras[n] = n, vue
		for qui, m in corps do
			if not dansVues[qui] then
				local rang = table.find(film.joueurs, parNom[qui]) or #film.joueurs + 1
				dansVues[qui] = { rang = rang - 1, couleur = HAUTS[(rang - 1) % #HAUTS + 1], images = {} }
				table.insert(film.vues.joueurs, dansVues[qui])
			end
			dansVues[qui].images[tostring(n)] = m
		end
		for _, f in formes do
			table.insert(film.vues.neuves, { forme = f.forme, neon = false, couleur = f.k, images = { [tostring(n)] = f } })
		end
	end
	return vues[texte]
end

-- 4. La caméra. Celle du jeu est derrière le joueur, à 12,5 studs, un peu au-dessus : comme juste après son arrivée.
-- shortcut: elle ne tourne pas et ne se rapproche pas devant un mur, à compléter si une scène en a besoin
local function regarder(n: number): (any, number)
	local camera, perso = vu.camera, vu.joueur.Character
	if scene.camera then
		local place, champ = scene.camera(sim, O, n)
		-- Les animations du décor tournent autour de Focus : ici, devant la caméra de cinéma et pas près du joueur.
		camera.CFrame, camera.Focus = place, place * CFrame.new(0, 0, -40)
		return place, champ
	elseif camera.CameraType.Name ~= "Scriptable" and perso and perso.Parent then
		local corps = perso.HumanoidRootPart.CFrame
		local tete = corps.Position + V(0, 1.5, 0)
		camera.CFrame = O.viser(tete - (corps * CFrame.Angles(math.rad(-15), 0, 0)).LookVector * 12.5, tete)
		camera.Focus = CFrame.new(tete)
	end
	return camera.CFrame, camera.FieldOfView
end

-- 5. L'interface. ecran.mjs calcule la taille de chaque objet et on la rend aux scripts, qui changent parfois leur mise en page en la lisant.
local mesureur = not scene.sansInterface and process.create("node", { "ecran.mjs", "mesurer" })
local function mesurer(texte: string): any
	mesureur.stdin:write(`\{"arbre":{texte},"largeur":{scene.largeur},"hauteur":{scene.hauteur}}\n`)
	local reponse = ""
	repeat
		reponse ..= assert(mesureur.stdout:read(), "ecran.mjs s'est arrêté : lance « node ecran.mjs mesurer » pour savoir pourquoi")
	until reponse:sub(-1) == "\n"
	return serde.decode("json", reponse)
end
local mesures, numeros = {}, {}
local function noterEcran(n: number)
	local texte, arbre, objets = "", nil, nil
	for _ = 1, 4 do -- jusqu'à ce que plus rien ne change
		arbre, objets = Ecran.interface(vu)
		local nouveau = serde.encode("json", arbre)
		if nouveau == texte then
			break
		end
		texte = nouveau
		mesures[texte] = mesures[texte] or mesurer(texte)
		for i, m in mesures[texte] do
			local taille = rbx.Vector2.new(m[3], m[4])
			local cle = if objets[i]:IsA("UIGridStyleLayout") then "AbsoluteContentSize" else "AbsoluteSize"
			if objets[i][cle] ~= taille then
				objets[i][cle] = taille
			end
		end
	end
	if not numeros[texte] then
		numeros[texte] = #film.ecrans
		table.insert(film.ecrans, arbre)
	end
	film.ecranParImage[n] = numeros[texte]
end

local parGui, contenus = {}, {}
local function noterSurfaces(n: number)
	local montre = {}
	for _, s in Ecran.surfaces(vu) do
		local texte = serde.encode("json", { s.largeurPx, s.hauteurPx, s.arbre })
		if not contenus[texte] then
			contenus[texte] = #film.surfacesArbres + 1
			table.insert(film.surfacesArbres, { id = contenus[texte], largeurPx = s.largeurPx, hauteurPx = s.hauteurPx, arbre = s.arbre })
		end
		local id, surface = contenus[texte], parGui[s.gui]
		if not surface then
			surface = { cadre = cadre(s.piece.CFrame), taille = point(s.piece.Size), face = s.face, id = id }
			surface.ids = if n > 1 then table.create(n - 1, 0) else nil
			parGui[s.gui] = surface
			table.insert(film.surfaces, surface)
		end
		montre[surface] = id
	end
	for _, surface in film.surfaces do -- « ids » : ce que l'écran montre à chaque image s'il change pendant le film. 0 : éteint
		local id = montre[surface] or 0
		noter(surface, "ids", n, id ~= surface.id and id, surface.id)
	end
end

-- 6. Le tournage
local EFFETS = { Beam = true, Trail = true, Highlight = true, ParticleEmitter = true, Fire = true, Smoke = true, Sparkles = true }
local oublis, heure, emises, coupe = {}, sim.heure, 0, -math.huge
for n = 1, derniere do
	local maintenant = (n - 1) / scene.ips -- secondes de film
	regarder(n)
	if scene.chaque then
		scene.chaque(sim, O, n)
	end
	if sim.heure - heure > 1 then -- nouveau plan : ce qui volait encore dans l'ancien s'y arrête
		coupe = maintenant
		for _, g in film.gerbes do
			g.duree = { math.min(g.duree[1], coupe - g.quand), math.min(g.duree[2], coupe - g.quand) }
		end
	end
	sim.avancer(1 / scene.ips)
	heure = sim.heure
	local place, champ = regarder(n)
	film.cameras[n] = { c = cadre(place), f = nombre(champ) }

	local presentes = {}
	for _, objet in espace:GetDescendants() do
		if not objet:IsA("BasePart") then
			if EFFETS[objet.ClassName] and objet.Enabled then
				oublis[`{objet.Name} ({objet.ClassName})`] = true
			end
			continue
		end
		local p = deLaCarte[objet]
		if p and p.modele then
			presentes[p] = true
			noterPiece(p, objet, n)
		elseif p and p.trans < 1 then
			if objet.Color ~= p.couleur or objet.Transparency ~= p.trans then
				oublis[p.film.nom .. " (forme simple de la carte qui change)"] = true
			end
		elseif objet.Transparency >= 1 or (not p and MEMBRES[objet.Name] and objet.Parent:FindFirstChildOfClass("Humanoid")) then
			continue -- invisible, ou membre d'un joueur
		elseif objet:GetAttribute("Modele") then
			noterCopie(objet, n)
		else
			noterNeuve(objet, n)
		end
	end
	for _, p in carte do
		if p.modele and not presentes[p] then
			noter(p.film, "trans", n, 1, p.trans)
		end
	end
	noterJoueurs(n)
	noterSurfaces(n)
	if mesureur then
		noterEcran(n)
	end

	for i = emises + 1, #sim.emissions do
		local e = sim.emissions[i]
		local g, quand = e.gerbe, math.max(maintenant + e.heure - heure, coupe)
		local place = g.ClassName == "ParticleEmitter" and g.Parent and Ecran.ou(g.Parent)
		if e.monde == vu and not place then
			oublis[`{g.Name} ({g.ClassName})`] = true
		elseif e.monde == vu and e.nombre > 0 and quand + g.Lifetime.Max > 0 then
			table.insert(film.gerbes, {
				quand = quand,
				position = point(place),
				couleur = g.Color.Keypoints[#g.Color.Keypoints].Value:ToHex(),
				nombre = e.nombre,
				vitesse = { g.Speed.Min, g.Speed.Max },
				duree = { g.Lifetime.Min, g.Lifetime.Max },
				taille = g.Size.Keypoints[1].Value,
				trainee = g.Drag,
				chute = point(g.Acceleration),
			})
		end
	end
	emises = #sim.emissions
end
if mesureur then
	mesureur.stdin:write("fin\n")
end

for _, p in carte do
	local f = p.film
	if f.cadres or f.tailles or f.couleurs or f.trans then
		f.cadres = f.cadres or table.create(derniere, IMMOBILE)
		table.insert(film.pieces, f)
	end
end
film.imagesDuJeu = #sim.images
for i, pixels in sim.images do -- les planches d'autocollants, telles que le jeu les a décodées
	fs.writeFile(`sortie/image_{i}.rgba`, pixels)
end
fs.writeFile(`sortie/film_{nom}.json`, serde.encode("json", film))
print(`{nom} : {derniere} images, {#film.pieces} pièces qui changent, {#film.neuves} formes et {#film.copies} modèles créés, {#film.joueurs} joueurs, `
	.. `{#film.gerbes} gerbes, {#film.surfacesArbres} écrans du décor, {#film.ecrans} interfaces`)
for quoi in oublis do
	print("Pas montré : " .. quoi)
end
for _, texte in sim.avertissements do
	print("Un script prévient : " .. texte)
end

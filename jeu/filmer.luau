-- Enregistre le mouvement calculé par les vrais scripts, image par image, pour l'aperçu animé.
-- Usage : lune run filmer.luau, puis python3 ../blender/modeles.py film roue   (après tester_installateur.luau)
local fs, serde, rbx = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local creerSim = require("./simulateur")
local IMAGES, PAR_SECONDE = 150, 20

local function nombres(...: number): { number }
	local t = { ... }
	for i, x in t do
		t[i] = math.round(x * 1e4) / 1e4
	end
	return t
end
local function point(v: any): { number }
	return nombres(v.X, v.Y, v.Z)
end

math.randomseed(1)
local sim = creerSim("sortie/FeteForaine_modeles.rbxl")
sim.heure = math.floor(sim.heure / 70) * 70 + 11 -- la première cabine passe en haut au bout de 3 s
sim.demarrer()
for _, nom in { "Ana", "Ben", "Clo" } do
	sim.arriver(nom)
end
local vuPar = sim.clientDe.Clo -- debout sur la place
local carte = sim.serveur.jeu.Workspace.Carte
local invite = carte.Attractions.GrandeRoue.Quai:FindFirstChildOfClass("ProximityPrompt")
sim.appuyer("Ana", invite)
sim.appuyer("Ben", invite)
sim.avancer(0.5)
local cabine = sim.serveur.assisSur[sim.serveur.parCle["humanoid:Ana"]].Parent

local pieces = {}
for _, objet in carte:GetDescendants() do
	if objet:GetAttribute("Modele") then
		table.insert(pieces, { reel = sim.serveur.double(objet, vuPar), repos = objet.CFrame, couleur = objet.Color, nom = objet.Name, cadres = {}, couleurs = {} })
	end
end
local joueurs = {
	{ nom = "Ana", couleur = "FF6FB5", cadres = {} },
	{ nom = "Ben", couleur = "21D4FD", cadres = {} },
}
local suivi, debut = {}, sim.heure
for _ = 1, IMAGES do
	sim.avancer(1 / PAR_SECONDE)
	for _, p in pieces do
		local delta = p.reel.CFrame * p.repos:Inverse()
		p.bouge = p.bouge or (delta.Position.Magnitude + (delta.RightVector - rbx.Vector3.new(1, 0, 0)).Magnitude + (delta.UpVector - rbx.Vector3.new(0, 1, 0)).Magnitude) > 1e-3
		p.teinte = p.teinte or p.reel.Color ~= p.couleur
		table.insert(p.cadres, nombres(delta:GetComponents()))
		table.insert(p.couleurs, p.reel.Color:ToHex())
	end
	for _, j in joueurs do
		table.insert(j.cadres, nombres(vuPar.parCle["perso:" .. j.nom].HumanoidRootPart.CFrame:GetComponents()))
	end
	table.insert(suivi, point(sim.serveur.double(cabine, vuPar).Pivot.Position))
end

local film = { images = IMAGES, par_seconde = PAR_SECONDE, suivi = suivi, joueurs = joueurs, pieces = {}, gerbes = {} }
for _, p in pieces do
	if p.bouge or p.teinte then
		table.insert(film.pieces, { nom = p.nom, repos = point(p.repos.Position), cadres = p.cadres, couleurs = p.teinte and p.couleurs or nil })
	end
end
for _, e in sim.emissions do
	if e.monde == vuPar then
		local g, attache = e.gerbe, e.gerbe.Parent
		table.insert(film.gerbes, {
			quand = e.heure - debut - 1 / PAR_SECONDE,
			position = point(attache.Parent.CFrame * attache.Position),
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
fs.writeFile("sortie/film.json", serde.encode("json", film))
print(`{#film.pieces} pièces en mouvement, {#film.gerbes} gerbes, {IMAGES} images`)

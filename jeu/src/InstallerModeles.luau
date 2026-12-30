-- À lancer une fois dans la barre de commande de Studio, après l'import du FBX :
--   require(game.ServerStorage.InstallerModeles)()
-- Remplace les formes simples par les modèles Blender. On peut le relancer sans risque.
local COULEURS = {
	Rose = "FF2F92", Jaune = "FFE14D", Cyan = "21D4FD", Violet = "8B5CFF", Blanc = "FFFFFF",
	Sombre = "241C50", Nuit = "3A3370", Chemin = "544A96", Dalle = "6A5DB8", Metal = "5A5480",
	Bois = "B9703F", Dore = "E9B44C", Creme = "FFE9C7", Noir = "17122E", Disque = "463C6E", Coeur = "FFFFFF",
	Chaud = "FFD29A", Fenetre = "C79A66", Fil = "B5487F", Herbe = "2B8A68", HerbeC = "329872",
	Allee = "DDD2F7", Bord = "9C8BD0", Pave = "CBBCEE", Feuille = "35A877", Feuille2 = "4CC389", Feuille3 = "2A8F6B", Buche = "8A5230",
	Terre = "B8937A", Pierre = "8F86B5", Braise = "FF7A2F", Rideau = "C22765", Rideau2 = "9C1C54", Planche = "C98A55", Rayure = "F3E6CF",
	Argent = "C9CEDF", Rouge = "E0344B", Vitre = "DDEBFF", Lune = "9CC4FF", Givre = "E6F0FF",
	PastelRose = "FFB3D1", PastelJaune = "FFE3A3", PastelVert = "B8F0C8", PastelBleu = "A8D8FF", PastelLilas = "D9C2FF",
}
local GARDER = { Centre = true, Pivot = true, Vue = true, Siege = true }
local VISIBLES = { DalleA = true, DalleB = true, Arrivee = true, Sol = true, Ecran = true, Cable = true }

-- « Parent = nil » et pas Destroy : Ctrl+Z dans Studio sait le défaire.
return function()
	local Poses = require(script.Poses)
	local carte = workspace.Carte

	local function garderVisible(part)
		return VISIBLES[part.Name] == true
	end

	-- 1. Retrouver les pièces importées et les trois cubes repères.
	local pieces, reperes, importes, inconnus = {}, {}, {}, {}
	for _, objet in workspace:GetDescendants() do
		if objet:IsA("MeshPart") and not objet:GetAttribute("Modele") then
			local prop, cle = objet.Name:match("^(%w+)__(%w+)")
			if prop == "Repere" then
				assert(not reperes[cle], "Le modèle a été importé deux fois : supprime-en un dans l'Explorer, puis relance.")
				reperes[cle] = objet
				table.insert(importes, objet)
			elseif prop and Poses.origines[prop] then
				pieces[prop] = pieces[prop] or {}
				table.insert(pieces[prop], { part = objet, cle = cle })
				table.insert(importes, objet)
			elseif prop then
				inconnus[objet] = prop
			end
		end
	end
	assert(reperes.A and reperes.B and reperes.C, "Importe d'abord FeteForaine_modeles.fbx (File > Import), dans l'espace de travail.")
	for objet, prop in inconnus do
		assert(objet.Parent ~= reperes.A.Parent, prop .. " est inconnu de cette carte : ouvre d'abord le FeteForaine.rbxl livré avec ce .fbx.")
	end
	local manquants = {}
	for prop in Poses.origines do
		if not pieces[prop] then
			table.insert(manquants, prop)
		end
	end
	assert(#manquants == 0, "Import incomplet, il manque : " .. table.concat(manquants, ", "))

	-- 2. Les repères donnent l'échelle et l'orientation choisies par l'import.
	local a = reperes.A.CFrame.Position
	local vx, vz = reperes.B.CFrame.Position - a, reperes.C.CFrame.Position - a
	local echelle = 100 / vx.Magnitude
	assert(math.abs(vz.Magnitude * echelle - 100) < 1, "Import déformé : réimporte sans changer les proportions.")
	-- Studio rapetisse sans rien dire une pièce de plus de 2048 studs : la roue et le sol auraient une mauvaise taille.
	assert(echelle > 0.1, "Import trop grand : supprime-le, puis réimporte le .fbx livré avec ce jeu, en laissant « Scale Unit » sur « Studs ».")
	local x, z = vx.Unit, vz.Unit
	local repere = CFrame.fromMatrix(a, x, z:Cross(x), z)
	local versFichier = repere:Inverse()

	local gabarits = {}
	for prop, liste in pieces do
		local o = Poses.origines[prop]
		gabarits[prop] = {}
		for _, p in liste do
			local cf = versFichier * p.part.CFrame
			local rotation = cf - cf.Position
			local position = cf.Position * echelle - Vector3.new(o[1], o[2], o[3])
			table.insert(gabarits[prop], {
				part = p.part, cle = p.cle, taille = p.part.Size * echelle, rotation = rotation, position = position,
			})
		end
	end

	local function copier(gabarit, cf, couleur, ech, parent)
		local copie = gabarit.part:Clone()
		local cle = gabarit.cle
		local neon = cle:sub(-1) == "N"
		local base = if neon then cle:sub(1, -2) else cle
		copie:SetAttribute("Modele", true)
		copie.Name = if base == "Disque" or base == "Coeur" then base else gabarit.part.Name
		copie.Anchored = true
		copie.CanCollide = false
		copie.CanTouch = false
		copie.CanQuery = base == "Disque" or base == "Coeur"
		-- Une ombre coûte cher sur un téléphone : seulement pour les grandes choses qui ne bougent pas.
		local t = gabarit.taille * ech
		local bouge = parent.Name == "Tourne" or parent.Parent.Name == "Cabines"
		local loin = copie.Name:match("^Immeuble") or copie.Name:match("^Cloture")
		copie.CastShadow = not (neon or bouge or loin) and math.max(t.X, t.Y, t.Z) >= 5 and math.min(t.X, t.Y, t.Z) > 1
		copie.Color = Color3.fromHex(if base == "Var" then couleur else COULEURS[base])
		copie.Transparency = if base == "Vitre" then 0.86 else 0
		copie.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		copie.Size = t
		copie.CFrame = cf * CFrame.new(gabarit.position * ech) * gabarit.rotation
		copie.Parent = parent
		return copie
	end

	-- 3. Cacher ou retirer les formes simples. Les collisions, sièges et lumières restent.
	for _, part in carte:GetDescendants() do
		if part:IsA("BasePart") and part.Parent then
			if part:GetAttribute("Modele") or part.Name == "Disque" or part.Name == "Coeur" then
				part.Parent = nil
			elseif not garderVisible(part) then
				local gui = part:FindFirstChildOfClass("SurfaceGui")
				if gui then
					gui.Parent = nil
				end
				if not part.CanCollide and #part:GetChildren() == 0 and not GARDER[part.Name] then
					part.Parent = nil
				else
					part.Transparency = 1
					part.CastShadow = false
				end
			end
		end
	end

	-- 4. Poser les modèles.
	local total = 0
	for _, pose in Poses.poses do
		local parent = carte
		for nom in pose[2]:gmatch("[^/]+") do
			parent = parent[nom]
		end
		local cf = CFrame.new(table.unpack(pose[3]))
		for _, gabarit in gabarits[pose[1]] do
			copier(gabarit, cf, pose[4], pose[5], parent)
			total += 1
		end
	end

	-- 5. Les gourmandises à tenir.
	for _, accessoire in game:GetService("ServerStorage").Accessoires:GetChildren() do
		local poignee = accessoire.Handle
		for _, enfant in accessoire:GetChildren() do
			if enfant ~= poignee then
				enfant.Parent = nil
			end
		end
		for _, soudure in poignee:GetChildren() do
			if soudure:IsA("Weld") then
				soudure.Parent = nil
			end
		end
		for _, gabarit in gabarits[accessoire.Name] do
			local copie = copier(gabarit, poignee.CFrame, "FFFFFF", 1, accessoire)
			copie.Name = `{accessoire.Name}__{gabarit.cle}` -- serveur/Feu.luau les cherche par leur nom : sans ce que l'import a pu y ajouter
			copie.Anchored = false
			copie.Massless = true
			local soudure = Instance.new("Weld")
			soudure.Part0, soudure.Part1 = poignee, copie
			soudure.C0 = poignee.CFrame:Inverse() * copie.CFrame
			soudure.Parent = copie
		end
	end

	-- 6. Retirer l'import, qui a servi de gabarit.
	for _, objet in importes do
		objet.Parent = nil
	end
	print(`Terminé : {total} pièces posées. Supprime le modèle importé s'il reste vide.`)
	return total
end

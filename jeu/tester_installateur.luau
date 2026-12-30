-- Simule l'import Studio (échelle et rotation quelconques) puis lance l'installateur.
-- Usage : lune run tester_installateur.luau   (après python3 ../blender/modeles.py, qui écrit sortie/boites.json)
local fs, serde, luau, rbx = require("@lune/fs"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local boites = serde.decode("json", fs.readFile("sortie/boites.json"))
local function lancer(source, env)
	return luau.load(source, { environment = env, injectGlobals = true })()
end
for _, essai in { { 1, CFrame.new() }, { 0.28, CFrame.new(40, 7, -12) * CFrame.Angles(0, 1.1, 0) }, { 3.571, CFrame.new(0, 90, 0) * CFrame.Angles(-math.pi / 2, 0, 0.4) }, { 100, CFrame.new() } } do
	local ech, tour = essai[1], essai[2]
	local jeu = rbx.deserializePlace(fs.readFile("FeteForaine.rbxl"))
	local ws = jeu:GetService("Workspace")
	local import = rbx.Instance.new("Model")
	import.Parent = ws
	for nom, b in boites do
		local p = rbx.Instance.new("MeshPart")
		p.Name, p.Anchored = nom .. (if ech < 1 then "_Node" else ""), true -- l'import de Studio ajoute parfois un bout au nom
		p.Size = V(b[2][1] - b[1][1], b[2][2] - b[1][2], b[2][3] - b[1][3]) * ech
		p.CFrame = tour * CFrame.new(V(b[1][1] + b[2][1], b[1][2] + b[2][2], b[1][3] + b[2][3]) / 2 * ech)
		p.Parent = import
	end
	local module = jeu:GetService("ServerStorage").InstallerModeles
	local poses = lancer(module.Poses.Source, {})
	local env = { game = jeu, workspace = ws, script = module, CFrame = CFrame, Vector3 = rbx.Vector3, Color3 = rbx.Color3, Enum = rbx.Enum, Instance = rbx.Instance,
		require = function() return poses end }
	-- Un .fbx plus récent que la carte doit être refusé : sinon tout est posé de travers, sans un mot.
	local intrus = rbx.Instance.new("MeshPart")
	intrus.Name, intrus.Parent = "Nouveau__Rouge", import
	local ok, refus = pcall(lancer(module.Source, env))
	assert(not ok and tostring(refus):match("Nouveau est inconnu de cette carte"), "carte plus vieille que le .fbx")
	intrus:Destroy()
	if ech == 100 then -- les premiers .fbx du projet arrivaient cent fois trop grands, et Studio rabotait les plus grosses pièces sans un mot
		ok, refus = pcall(lancer(module.Source, env))
		assert(not ok and tostring(refus):match("Import trop grand"), "import cent fois trop grand : il faut le dire")
		continue
	end
	local double = import:Clone() -- importer deux fois poserait tout en double, une fois de travers
	double.Parent = ws
	ok, refus = pcall(lancer(module.Source, env))
	assert(not ok and tostring(refus):match("importé deux fois"), "modèle importé deux fois : il faut le dire")
	double:Destroy()
	local total = lancer(module.Source, env)()
	assert(fs.readFile("../README.md"):find(`Terminé : {total} pièces posées`, 1, true), `README.md doit annoncer « Terminé : {total} pièces posées »`)
	local morceaux = 0
	for _ in boites do
		morceaux += 1
	end
	assert(fs.readFile("../README.md"):find(`Il y a {morceaux} morceaux`, 1, true), `README.md doit annoncer « Il y a {morceaux} morceaux »`)
	-- Chaque pièce posée doit être là où Blender la place.
	local attendu = {}
	for _, pose in poses.poses do
		local o = poses.origines[pose[1]]
		for nom, b in boites do
			if nom:match("^(%w+)__") == pose[1] then
				local centre = (V(b[1][1] + b[2][1], b[1][2] + b[2][2], b[1][3] + b[2][3]) / 2 - V(o[1], o[2], o[3])) * pose[5]
				table.insert(attendu, (CFrame.new(table.unpack(pose[3])) * CFrame.new(centre)).Position)
			end
		end
	end
	local i, pire, restes = 0, 0, 0
	local poseesParCle = {}
	for _, p in ws.Carte:GetDescendants() do
		if p:GetAttribute("Modele") then
			table.insert(poseesParCle, p.CFrame.Position)
		elseif p:IsA("BasePart") and p.Transparency < 1 then
			restes += 1
		end
	end
	assert(#poseesParCle == #attendu, "nombre de pièces")
	local grille = {}
	for _, p in poseesParCle do
		local k = `{math.round(p.X) + 0},{math.round(p.Y) + 0},{math.round(p.Z) + 0}`
		grille[k] = grille[k] or {}
		table.insert(grille[k], p)
	end
	for _, a in attendu do
		local mieux = math.huge
		for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do
			for _, p in grille[`{math.round(a.X) + dx + 0},{math.round(a.Y) + dy + 0},{math.round(a.Z) + dz + 0}`] or {} do mieux = math.min(mieux, (p - a).Magnitude) end
		end end end
		if mieux > 0.05 then print("écart", a, mieux) end
		pire = math.max(pire, mieux)
	end
	assert(pire < 0.05, "pièce mal placée de " .. pire)
	assert(ws.Carte.StandTir.Lignes.Ligne1.Cibles.Cible1.Disque and ws.Carte.Attractions.GrandeRoue.Cabines.Cabine1.Pivot)
	for _, acc in jeu:GetService("ServerStorage").Accessoires:GetChildren() do assert(#acc:GetChildren() >= 3) end
	local guimauve = jeu:GetService("ServerStorage").Accessoires.Guimauve
	assert(guimauve:FindFirstChild("Guimauve__Var") and guimauve:FindFirstChild("Guimauve__BraiseN"), "serveur/Feu.luau ne retrouve pas la guimauve")
	fs.writeFile("sortie/FeteForaine_modeles.rbxl", rbx.serializePlace(jeu)) -- pour tester_jeu.luau
	print(`échelle {ech} : {total} pièces, écart max {string.format("%.4f", pire)}, formes simples encore visibles : {restes}`)
end

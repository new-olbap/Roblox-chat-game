-- Fait jouer les vrais scripts dans le simulateur et vérifie les règles du jeu, avec les formes simples puis les modèles Blender.
-- Usage : lune run tester_jeu.luau                      tout, plusieurs essais à la fois
--         lune run tester_jeu.luau simples roue tir     seulement ces essais (« simples » ou « modeles », puis les noms)
-- (après construire.luau, ../blender/modeles.py et tester_installateur.luau)
local fs, process, task = require("@lune/fs"), require("@lune/process"), require("@lune/task")
local FICHIERS = { simples = "FeteForaine.rbxl", modeles = "sortie/FeteForaine_modeles.rbxl" }

local noms = {}
for _, f in fs.readDir("essais") do
	local nom = f:match("^(%w+)%.luau$")
	if nom and nom ~= "outils" then
		table.insert(noms, nom)
	end
end
table.sort(noms)

local version = process.args[1]
if version and #process.args > 1 then
	-- Un seul processus : on joue les essais demandés.
	local O = require("./essais/outils")
	O.fichier = assert(FICHIERS[version], "écris « simples » ou « modeles »")
	assert(fs.isFile(O.fichier), O.fichier .. " manque : lance d'abord tester_installateur.luau")
	local rates = 0
	for i = 2, #process.args do
		for _, e in require("./essais/" .. process.args[i]) :: any do
			math.randomseed(1)
			local debut = os.clock()
			local ok, detail = pcall(e[2])
			rates += if ok then 0 else 1
			print(`  {if ok then "ok  " else "RATÉ"} {process.args[i]} : {e[1]}{if detail then " : " .. tostring(detail) else ""} ({math.round(os.clock() - debut)} s)`)
		end
	end
	process.exit(if rates > 0 then 1 else 0)
end

assert(not version or FICHIERS[version], "écris « simples » ou « modeles »")
local file, enCours, rates = {}, 0, 0
for _, v in { "simples", "modeles" } do
	for _, nom in if not version or version == v then noms else {} do
		table.insert(file, { v, nom })
	end
end
for _ = 1, 4 do -- quatre à la fois : un par processeur
	enCours += 1
	task.spawn(function()
		while #file > 0 do
			local e = table.remove(file, 1)
			local r = process.exec("lune", { "run", "tester_jeu.luau", e[1], e[2] })
			rates += if r.ok then 0 else 1
			print(e[1] .. "\n" .. r.stdout:gsub("\n$", "") .. (if r.ok then "" else r.stderr))
		end
		enCours -= 1
	end)
end
while enCours > 0 do
	task.wait(0.1)
end
print(if rates > 0 then `{rates} fichier(s) d'essais en échec` else "Tout est bon")
process.exit(if rates > 0 then 1 else 0)

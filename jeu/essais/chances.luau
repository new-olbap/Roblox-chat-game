-- Le tirage de la machine à pince : le total fait 100 %, et un million de tirages retombe sur les chances affichées.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local Config = require("../src/commun/Config") :: any
-- Lots.luau demande ses voisins à Roblox (script.Parent) : ici, on lui donne directement les réglages.
local function charger(config: any): any
	local source = fs.readFile("src/commun/Lots.luau"):gsub("require%(script%.Parent%.Config%)", "CONFIG", 1)
	return luau.load(source, { environment = { CONFIG = config } })()
end
local Lots = charger(Config)
-- Un hasard reproductible, avec la même porte que Random de Roblox.
local function hasard(graine: number): any
	math.randomseed(graine)
	return {
		NextInteger = function(_, a: number, b: number): number
			return math.random(a, b)
		end,
		NextNumber = function(): number
			return math.random()
		end,
	}
end

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

essai("réglages : 100 % en tout, chaque modèle a une part, et les mêmes chances que demandées", function()
	local total, dixMillieme = 0, 0
	local voulues = { Titre = 50, Trainee = 30, Aura = 17.99, Fly = 2, VIP = 0, Secret = 0.01 }
	for _, s in Config.SORTES do
		total += s.chance
		dixMillieme += math.round(s.chance * 100)
		assert(voulues[s.cle] == s.chance, s.cle)
		for _, m in Config.MODELES[s.cle] or {} do
			assert(m.part > 0, `{m.nom} : avec une part de 0, ce modèle ne sortirait jamais`)
		end
	end
	assert(math.abs(total - 100) < 1e-9 and dixMillieme == 10000, `total : {total} %`)
	assert(#Config.MODELES.Titre == 20 and #Config.MODELES.Trainee == 6 and #Config.MODELES.Aura == 5 and #Lots.TOUS == 34)
	return nil
end)

essai("un million de tirages : chaque sorte et chaque modèle tombent comme annoncé", function()
	local N, h, vus, parSorte = 1e6, hasard(7), {}, {}
	for _ = 1, N do
		local lot = Lots.tirer(h)
		vus[lot] = (vus[lot] or 0) + 1
	end
	-- L'écart normal est de quelques racines carrées du nombre attendu : au-delà de 5, ce ne serait plus du hasard.
	local function controler(nom: string, vu: number, chance: number)
		local attendu = N * chance
		assert(math.abs(vu - attendu) < 5 * math.sqrt(attendu * (1 - chance)) + 1, `{nom} : {vu} au lieu de {attendu}`)
	end
	for _, lot in Lots.TOUS do
		local s = Lots.sorte(lot)
		parSorte[s.cle] = (parSorte[s.cle] or 0) + (vus[lot] or 0)
		controler(lot, vus[lot] or 0, s.chance / 100 / #(Config.MODELES[s.cle] or { 1 }))
	end
	assert(not vus.VIP, "le VIP se vend seulement en boutique")
	local lignes = {}
	for _, s in Config.SORTES do
		controler(s.cle, parSorte[s.cle], s.chance / 100)
		table.insert(lignes, `{s.nom} {parSorte[s.cle] / N * 100} %`)
	end
	return table.concat(lignes, ", ")
end)

essai("les parts des modèles : trois fois plus de chances donne trois fois plus de tirages, sans toucher aux autres sortes", function()
	local config = table.clone(Config)
	config.MODELES = table.clone(Config.MODELES)
	config.MODELES.Aura = { { cle = "Doree", nom = "A", part = 3 }, { cle = "Lune", nom = "B", part = 1 } }
	local autres, h, dorees, lunes = charger(config), hasard(3), 0, 0
	for _ = 1, 2e5 do
		local lot = autres.tirer(h)
		dorees += if lot == "Aura/Doree" then 1 else 0
		lunes += if lot == "Aura/Lune" then 1 else 0
	end
	assert(math.abs(dorees / lunes - 3) < 0.15 and math.abs((dorees + lunes) / 2e5 - 0.1799) < 0.005, `{dorees} contre {lunes}`)
	return nil
end)

essai("les parts à virgule, en % si on veut : 0,5 et 0,01 tombent comme écrit", function()
	local config, parts = table.clone(Config), { 50, 30, 17.49, 2, 0.5, 0.01 }
	config.MODELES = table.clone(Config.MODELES)
	config.MODELES.Trainee = {}
	for i, part in parts do
		config.MODELES.Trainee[i] = { cle = "M" .. i, nom = "Modèle " .. i, part = part }
	end
	local N, autres, h, vus = 1e6, charger(config), hasard(5), {}
	for _ = 1, N do
		local lot = autres.modele("Trainee", h)
		vus[lot] = (vus[lot] or 0) + 1
	end
	local lignes = {}
	for i, part in parts do
		local vu, attendu = vus["Trainee/M" .. i] or 0, N * part / 100
		table.insert(lignes, `{part} : {vu / N * 100} %`)
		assert(math.abs(vu - attendu) < 5 * math.sqrt(attendu) + 1, table.concat(lignes, ", "))
	end
	return table.concat(lignes, ", ")
end)

essai("un nom inventé n'est pas un lot", function()
	for _, faux in { "Titre", "Titre/Inconnu", "Aura/PopCorn", "", 3, {}, true } :: { any } do
		assert(Lots.sorte(faux) == nil, tostring(faux))
	end
	assert(Lots.sorte("Secret").chance == 0.01 and Lots.nom("Secret") == "???", "on ne dit pas ce que c'est")
	return nil
end)

return essais

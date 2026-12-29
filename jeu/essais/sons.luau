local fs, luau, rbx = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local O = require("./outils")
local CFrame = rbx.CFrame

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

-- Volume des deux groupes chez ce joueur : { Musique, Sons }.
local function verifier(client: any, musique: number, sons: number, quoi: string)
	local service = client.jeu:GetService("SoundService")
	local m, s = service.Musique.Volume, service.Sons.Volume
	assert(math.abs(m - musique) < 0.001 and math.abs(s - sons) < 0.001, `{quoi} : musique {m}, sons {s}`)
end
-- Le volume met 0,2 s à baisser et 1 s à remonter.
local BAISSE, REMONTE = 0.4, 1.2
local function placer(sim: any, nom: string, x: number)
	O.corps(sim.clientDe[nom], nom).CFrame = CFrame.new(x, 3, 36)
end

essai("la liste, les fichiers et les appels du jeu vont ensemble", function()
	local liste = (luau.load(fs.readFile("src/commun/Sons.luau")) :: any)()
	local n = 0
	for nom in liste do
		n += 1
		assert(fs.isFile(`sons/{nom}.ogg`), `« {nom} » n'a pas de fichier : écris ce son dans sons/fabriquer.py`)
	end
	for _, f in fs.readDir("sons") do
		local nom = f:match("^(%w+)%.ogg$")
		assert(not nom or liste[nom], `{f} n'est pas dans commun/Sons.luau`)
	end
	for _, f in fs.readDir("src/client") do
		for nom in fs.readFile("src/client/" .. f):gmatch('Sons%.%l+%("(%w+)"') do
			assert(liste[nom], `{f} demande « {nom} », absent de commun/Sons.luau`)
		end
	end
	return `{n} sons`
end)

essai("la musique et les sons baissent quand un voisin parle, et remontent 1,5 s après", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { micro = true })
	sim.arriver("Ben", { micro = true })
	placer(sim, "Ana", 0)
	placer(sim, "Ben", 19)
	sim.avancer(REMONTE)
	verifier(ana, 1, 1, "silence")
	sim.parler("Ben", 0.004)
	sim.avancer(BAISSE)
	verifier(ana, 1, 1, "un souffle dans le micro ne suffit pas")
	sim.parler("Ben", 0.04)
	sim.avancer(BAISSE)
	verifier(ana, 0.3, 0.3, "Ben parle à 19 studs")
	sim.parler("Ben", 0)
	sim.avancer(1.2)
	verifier(ana, 0.3, 0.3, "il reprend son souffle")
	sim.avancer(0.4 + REMONTE)
	verifier(ana, 1, 1, "il s'est tu depuis plus de 1,5 s")

	placer(sim, "Ben", 21)
	sim.parler("Ben", 0.04)
	sim.avancer(BAISSE)
	verifier(ana, 1, 1, "Ben parle à 21 studs")
	sim.parler("Ana", 0.04)
	sim.avancer(BAISSE)
	verifier(ana, 1, 1, "sa propre voix")

	placer(sim, "Ben", 5)
	sim.avancer(BAISSE)
	verifier(ana, 0.3, 0.3, "Ben s'approche en parlant")
	sim.partir("Ben")
	sim.avancer(1.6 + REMONTE)
	verifier(ana, 1, 1, "Ben quitte le jeu en pleine phrase")
	return nil
end)

essai("réglages « Musique » et « Sons » : coupés même pendant une voix, et rendus", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	sim.arriver("Ben", { micro = true })
	local musique, sons = O.menu(ana)["Musique : oui"], O.menu(ana)["Sons : oui"]
	ana.tirer(musique, "Activated")
	sim.avancer(REMONTE)
	verifier(ana, 0, 1, "musique coupée")
	sim.parler("Ben", 0.04)
	sim.avancer(BAISSE)
	verifier(ana, 0, 0.3, "musique coupée, un voisin parle")
	ana.tirer(sons, "Activated")
	sim.avancer(BAISSE)
	verifier(ana, 0, 0, "tout est coupé")
	sim.parler("Ben", 0)
	sim.avancer(1.6 + REMONTE)
	verifier(ana, 0, 0, "tout reste coupé après la voix")
	assert(O.donner(sim, "Ana", "SansMusique") == true and O.donner(sim, "Ana", "SansSons") == true, "le serveur garde le choix")
	ana.tirer(musique, "Activated")
	ana.tirer(sons, "Activated")
	sim.avancer(REMONTE)
	verifier(ana, 1, 1, "tout est rendu")
	return nil
end)

essai("numéro collé, son de secours, ou silence sans erreur", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { sansAnimations = true })
	ana.jeu:GetService("ReplicatedStorage").Commun.Sons.Source = [[return {
		colle = { id = 424242, secours = 111, volume = 0.5, vitesse = 1.5 },
		secours = { id = 0, secours = 111, volume = 0.5, vitesse = 1.5 },
		vide = { id = 0, volume = 0.5 },
		air = { id = 777, volume = 0.5, boucle = true, proche = 50, loin = 150 },
	}]]
	local Sons = ana.lancer(ana.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Sons)
	local piece = O.carte(ana):FindFirstChildWhichIsA("BasePart", true)
	local function dernier(numero: number, vitesse: number, groupe: string, quoi: string): any
		local e = sim.sons[#sim.sons]
		assert(e and e.monde == ana, quoi .. " : rien n'a été joué")
		local son = e.son
		assert(son.SoundId == "rbxassetid://" .. numero, `{quoi} : {son.SoundId}`)
		assert(math.abs(son.PlaybackSpeed - vitesse) < 0.001 and son.SoundGroup.Name == groupe, quoi)
		return son
	end

	Sons.jouer("colle")
	dernier(424242, 1, "Sons", "le numéro collé remplace le secours, à vitesse normale")
	Sons.jouer("secours", piece)
	local un = dernier(111, 1.5, "Sons", "id = 0 : le secours")
	Sons.jouer("secours", piece)
	assert(un.Parent == piece and dernier(111, 1.5, "Sons", "second appel") ~= un, "deux sons rapprochés se chevauchent")
	sim.avancer(10.1)
	assert(not piece:FindFirstChildWhichIsA("Sound"), "les sons finis sont retirés")

	local n = #sim.sons
	piece.CFrame = ana.camera.CFrame + rbx.Vector3.new(0, 81, 0)
	Sons.jouer("secours", piece)
	assert(#sim.sons == n, "à plus de 80 studs, on ne l'entend pas : il n'est pas lancé")
	Sons.jouer("vide", piece)
	assert(Sons.musique("vide") == nil and #sim.sons == n, "sans numéro : silence")
	assert(Sons.musique("air", piece) == dernier(777, 1, "Musique", "la musique rend son Sound"))
	local air = sim.sons[#sim.sons].son
	assert(air.Looped and air.Parent == piece and air.RollOffMinDistance == 50 and air.RollOffMaxDistance == 150, "en boucle, à sa portée")
	sim.avancer(11)
	assert(air.Parent == piece, "une musique n'est jamais retirée toute seule")
	return nil
end)

essai("mégaphone : porte loin, sauf chez ceux qui l'ont coupé ; rendu à la fin et après une réapparition", function()
	local sim = O.nouveau()
	local ana, cleo = sim.arriver("Ana"), sim.arriver("Cleo")
	sim.arriver("Ben", { micro = true })
	placer(sim, "Ben", 90)
	cleo.tirer(O.menu(cleo)["Entendre le mégaphone : oui"], "Activated")
	-- Plus grande distance, en studs, où l'on entend encore la voix de Ben : 62 sur la courbe habituelle (0 à 80), 400 au mégaphone.
	local function portees(chezAna: number, chezCleo: number, quoi: string)
		sim.avancer(0.3)
		for client, voulue in { [ana] = chezAna, [cleo] = chezCleo } do
			local loin = 0
			for distance, volume in client.parCle["perso:Ben"]:FindFirstChildWhichIsA("AudioEmitter", true):GetDistanceAttenuation() do
				loin = if volume > 0 then math.max(loin, distance) else loin
			end
			assert(loin == voulue, `{quoi} : {client.joueur.Name} entend Ben jusqu'à {loin} studs`)
		end
	end
	local ben = sim.serveur.parCle["joueur:Ben"]
	sim.avancer(REMONTE)
	portees(62, 62, "avant")
	ben:SetAttribute("Megaphone", 1)
	portees(400, 62, "il prend le mégaphone")
	sim.parler("Ben", 0.04)
	sim.avancer(BAISSE)
	verifier(ana, 0.3, 0.3, "la voix du mégaphone à 90 studs")
	verifier(cleo, 1, 1, "mégaphone coupé : une voix lointaine ne compte pas")
	sim.reapparaitre("Ben")
	portees(400, 62, "il réapparaît pendant son tour")
	ben:SetAttribute("Megaphone", nil)
	portees(62, 62, "son tour est fini")
	sim.reapparaitre("Ben")
	portees(62, 62, "il réapparaît après son tour")
	return nil
end)

return essais

local fs, luau, rbx = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local O = require("./outils")
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local Horaires = (luau.load(fs.readFile("src/commun/Ambiance.luau")) :: any)()
local ANNONCE, REJOINDRE = "Spectacle de lumières dans 20 secondes : lève la tête !", "Rejoins les autres sur la place !"

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

local function prochain(sim: any): number -- l'heure du prochain spectacle
	return (sim.heure // Horaires.TOUTES_LES + 1) * Horaires.TOUTES_LES
end
-- Tout ce que le spectacle pourrait laisser changé chez ce joueur : { objet, propriété, valeur }.
local function etat(client: any): { any }
	local air, t = client.jeu:GetService("Lighting"), {}
	local function noter(objet: any, cles: { string })
		for _, cle in cles do
			table.insert(t, { objet, cle, objet[cle] })
		end
	end
	noter(air, { "Ambient", "OutdoorAmbient", "Brightness", "ExposureCompensation" })
	for _, dossier in { O.carte(client).Place, O.carte(client).Ambiance } do
		for _, objet in dossier:GetDescendants() do
			if objet:IsA("BasePart") then
				noter(objet, if objet.Parent.Name == "Faisceau" then { "Color", "Transparency", "Size", "CFrame" } else { "Color", "Transparency", "Size" })
			elseif objet:IsA("Light") then
				noter(objet, { "Color", "Brightness", "Range", "Enabled" })
			end
		end
	end
	return t
end
-- Combien de ces valeurs ne sont plus celles d'avant ? (un cadre recalculé peut différer d'un cheveu)
local function changees(notes: { any }): (number, string?)
	local n, lequel = 0, nil
	for _, e in notes do
		local v = e[1][e[2]]
		if v ~= e[3] and not (e[2] == "CFrame" and (v.Position - e[3].Position).Magnitude < 1e-3 and v.UpVector:Dot(e[3].UpVector) > 0.9999) then
			n, lequel = n + 1, `{e[1]:GetFullName()}.{e[2]}`
		end
	end
	return n, lequel
end
-- Les lumières du spectacle : « virages » notera quand chacune cesse de monter, ou de descendre.
local function lumieres(client: any): { any }
	local t = {}
	for _, e in etat(client) do
		if e[2]:match("Ambient$") or (e[2] == "Color" and (e[1]:IsA("Light") or (e[1].Material.Name == "Neon" and e[1].Transparency < 1))) then
			table.insert(t, { objet = e[1], cle = e[2], extreme = O.luminance(e[3]), sens = 0, virages = {} })
		end
	end
	return t
end
local function message(client: any): string? -- celui qu'on lit en haut de l'écran, s'il parle du spectacle
	for texte, objet in O.menu(client) do
		if (texte == REJOINDRE or texte:find("Spectacle")) and O.visible(objet) then
			return texte
		end
	end
	return nil
end

essai("horaires : pile à l'heure, 30 secondes, et des feux jamais trop rapprochés", function()
	local h = 1766900400 -- un multiple de 600
	for ecart, voulu in { [0] = 0, [29.5] = 29.5, [30] = -570, [580] = -20, [599.5] = -0.5, [600] = 0 } do
		assert(Horaires.moment(h + ecart) == voulu, `{ecart} s après : {Horaires.moment(h + ecart)}`)
	end
	for i, quand in Horaires.FEUX do
		assert(i == 1 or quand - Horaires.FEUX[i - 1] > 1.19, "feux trop rapprochés : " .. quand)
		assert(quand <= Horaires.DUREE - 2, "un feu dure 2 secondes : il doit finir avec le spectacle")
	end
end)

essai("guirlandes : elles vont d'un lampadaire à l'autre, ondulent, et leurs bouts ne bougent pas", function()
	local sim = O.nouveau()
	local ana, dan, eli = sim.arriver("Ana"), sim.arriver("Dan", { mouvementReduit = true }), sim.arriver("Eli")
	O.corps(eli, "Eli").CFrame = CFrame.new(0, 3, 128)
	local notes, repos = {}, O.carte(sim.serveur).Place.Guirlandes
	assert(#repos:GetChildren() == 8, "huit guirlandes")
	for _, guirlande in repos:GetChildren() do
		local milieu = guirlande:GetAttribute("Attache")
		local bouts = { milieu * V(0, -0.2, 15.31), milieu * V(0, -0.2, -15.31) } -- là où finit le fil du modèle
		for _, bout in bouts do
			local pres = math.huge
			for _, lampadaire in O.carte(sim.serveur).Place.Lampadaires:GetChildren() do
				pres = math.min(pres, (lampadaire.Faisceau:GetAttribute("Attache").Position - bout).Magnitude)
			end
			assert(pres < 0.25, `{guirlande.Name} finit à {pres} studs du globe`)
		end
		local long = 0
		for _, piece in guirlande:GetDescendants() do
			if piece:IsA("BasePart") then
				table.insert(notes, { piece = piece, bouts = bouts })
				local cadre = milieu:ToObjectSpace(piece.CFrame)
				local demi = piece.Size / 2
				long = math.max(long, math.abs(cadre.Position.Z) + math.abs(cadre.RightVector.Z) * demi.X + math.abs(cadre.UpVector.Z) * demi.Y + math.abs(cadre.LookVector.Z) * demi.Z)
				assert(math.abs(cadre.Position.X) < 0.5 and cadre.Position.Y < 0.5, "le fil pend sous la ligne entre les deux globes")
			end
		end
		assert(long > 15 and long < 16.5, `{guirlande.Name} s'étend à {long} studs de son milieu`)
	end
	sim.avancer(0.5) -- Eli s'éloigne : tout se fige chez lui
	local fige = {}
	for _, note in notes do
		fige[note] = sim.serveur.double(note.piece, eli).CFrame
	end
	local pireBout, ondule = 0, {}
	sim.avancer(6, function()
		for _, note in notes do
			for _, client in { ana, dan, eli } do
				local piece = sim.serveur.double(note.piece, client)
				local bouge = piece.CFrame * note.piece.CFrame:Inverse()
				for _, bout in note.bouts do
					pireBout = math.max(pireBout, (bouge * bout - bout).Magnitude)
				end
				ondule[client] = math.max(ondule[client] or 0, (piece.Position - note.piece.Position).Magnitude)
			end
			assert(sim.serveur.double(note.piece, eli).CFrame == fige[note], "rien ne bouge de loin")
		end
	end)
	assert(pireBout < 0.15, "un bout se décroche : " .. pireBout)
	assert(ondule[ana] > 0.4 and ondule[ana] < 1, "ça ondule doucement : " .. ondule[ana])
	assert(ondule[dan] < 1e-3, "immobiles en réduit : " .. ondule[dan])
	return `le fil bouge de {math.round(ondule[ana] * 100) / 100} stud, les bouts de {math.round(pireBout * 1000) / 1000}`
end)

essai("ballons : ils flottent au bout de leur ficelle et s'écartent de celui qui passe dessous", function()
	local sim = O.nouveau()
	local ana, dan, eli = sim.arriver("Ana"), sim.arriver("Dan", { mouvementReduit = true }), sim.arriver("Eli")
	O.corps(eli, "Eli").CFrame = CFrame.new(-60, 3, -90)
	local ballon = O.carte(sim.serveur).Ambiance.Ballons.Ballon4
	local attache = ballon:GetAttribute("Attache")
	local haut = attache * V(0, 7.4, 0)
	-- Où est ce ballon chez ce joueur, et où est le bas de sa ficelle ?
	local function voir(client: any): (any, any)
		local piece = ballon:FindFirstChildWhichIsA("BasePart", true)
		local bouge = sim.serveur.double(piece, client).CFrame * piece.CFrame:Inverse()
		return bouge * haut, bouge * attache.Position
	end
	local function flotter(client: any, duree: number): (number, any)
		local loin, somme, n = 0, V(0, 0, 0), 0
		sim.avancer(duree, function()
			local ici, pied = voir(client)
			assert((pied - attache.Position).Magnitude < 1e-3, "la ficelle reste accrochée à son poids")
			loin, somme, n = math.max(loin, (ici - haut).Magnitude), somme + ici, n + 1
		end)
		return loin, somme / n
	end
	for _, client in { ana, dan } do
		O.corps(client, client.nom).CFrame = CFrame.new(haut.X + 12, 3, haut.Z)
	end
	local loin = flotter(ana, 12)
	assert(loin > 0.4 and loin < 1.5, "il flotte doucement : " .. loin)
	assert(flotter(dan, 6) < 1e-3, "immobile en réduit")
	local fige = voir(eli)
	sim.avancer(6)
	assert(voir(eli) == fige, "immobile de loin")
	O.corps(ana, "Ana").CFrame = CFrame.new(haut.X + 2, 3, haut.Z)
	local _, moyenne = flotter(ana, 12)
	assert(moyenne.X < haut.X - 1.5, "il s'écarte d'Ana : " .. moyenne.X - haut.X)
	-- Elle passe pile dessous : pas de saut d'un côté à l'autre.
	local avant, pas = nil, 0
	for x = -8, 8, 0.25 do -- elle court : 15 studs par seconde
		O.corps(ana, "Ana").CFrame = CFrame.new(haut.X + x, 3, haut.Z)
		sim.avancer(sim.pas)
		local ici = voir(ana)
		pas, avant = math.max(pas, avant and x > -7 and (ici - avant).Magnitude or 0), ici
	end
	assert(pas < 0.8, "aucun saut : " .. pas)
	return `{math.round((haut.X - moyenne.X) * 10) / 10} studs d'écart`
end)

essai("spectacle : à l'heure, 30 secondes, pareil pour tous, et tout redevient exactement comme avant", function()
	local sim = O.nouveau()
	sim.pas = 1 / 30
	local ana, dan, fay = sim.arriver("Ana"), sim.arriver("Dan", { mouvementReduit = true }), sim.arriver("Fay")
	O.corps(fay, "Fay").CFrame = CFrame.new(0, 3, 128) -- à l'autre bout de la fête : elle le voit aussi
	sim.avancer(1)
	local notes, lampes = {}, {}
	for _, client in { ana, dan, fay } do
		notes[client], lampes[client] = etat(client), lumieres(client)
	end
	assert(#lampes[ana] > 30, "lumières suivies : " .. #lampes[ana])
	local debut = prochain(sim)
	sim.heure = debut - 1
	sim.avancer(0.9)
	for client, note in notes do
		assert(changees(note) == 0, "rien ne change avant l'heure")
	end

	local ben, premier, dernier = nil, nil, 0
	local pires = { longueur = 0, faisceaux = 0, ecart = 0 }
	sim.avancer(31.5, function()
		local t = sim.heure - debut
		if t > 10 and not ben then
			ben = sim.arriver("Ben") -- arrive au milieu
			lampes[ben] = lumieres(ben)
		end
		-- Fay coupe les animations en plein milieu, puis les remet.
		fay.joueur:SetAttribute("AnimReduites", (t > 14 and t < 17) or nil)
		if changees(notes[ana]) > 0 then
			premier, dernier = premier or t, t
		end
		-- La même chose au même moment. Les couleurs changent 15 fois par seconde : un appareil peut avoir une étape de retard.
		if ben and t > 10.2 then
			for i, lampe in lampes[ana] do
				local a, b = lampe.objet[lampe.cle], lampes[ben][i].objet[lampe.cle]
				pires.ecart = math.max(pires.ecart, math.abs(a.R - b.R), math.abs(a.G - b.G), math.abs(a.B - b.B))
			end
		end
		local n = 0
		for _, note in notes[ana] do
			local piece = note[1]
			if note[2] == "Size" and piece.Parent.Name == "Faisceau" then
				local longueur = math.max(piece.Size.X, piece.Size.Y, piece.Size.Z)
				n += if longueur > 100 and piece.Transparency < 0.9 then 1 else 0
				pires.longueur = math.max(pires.longueur, longueur)
				if ben and t > 10.2 then
					assert((piece.CFrame.Position - ana.double(piece, ben).CFrame.Position).Magnitude < 1e-3, "mêmes faisceaux chez Ana et Ben")
				end
				local reduit = ana.double(piece, dan)
				assert(reduit.Size == note[3] and reduit.Transparency == ana.double(piece, sim.serveur).Transparency, "pas de faisceau en réduit")
			end
		end
		pires.faisceaux = math.max(pires.faisceaux, n)
		for client, liste in lampes do
			for _, lampe in liste do
				local ecart = O.luminance(lampe.objet[lampe.cle]) - lampe.extreme
				if ecart * lampe.sens > 0 then
					lampe.extreme += ecart
				elseif math.abs(ecart) > 0.1 then -- un dixième de la lumière. Un éclat, c'est monter puis descendre ; les règles d'accessibilité en permettent trois par seconde
					if lampe.sens ~= 0 then
						table.insert(lampe.virages, t)
						local depuis = t - (lampe.virages[#lampe.virages - 1] or -math.huge)
						assert(depuis > 0.8, `{client.nom} : {lampe.objet:GetFullName()} varie deux fois en {depuis} s`)
					end
					lampe.sens, lampe.extreme = math.sign(ecart), lampe.extreme + ecart
				end
			end
		end
	end)
	assert(premier and premier < 0.2 and dernier > 29.7 and dernier < 30.1, `de {premier} à {dernier} s`)
	assert(pires.faisceaux == 8 and pires.longueur > 200, `{pires.faisceaux} faisceaux de {pires.longueur} studs`)
	assert(pires.ecart < 0.08, "Ana et Ben ne voient pas les mêmes couleurs : " .. pires.ecart)
	for _, lampe in lampes[dan] do
		assert(#lampe.virages <= 1, "en réduit, une seule montée et une seule descente")
	end
	for client, note in notes do
		local n, lequel = changees(note)
		assert(n == 0, `chez {client.nom}, {n} valeurs ne sont pas revenues, comme {lequel}`)
	end
	local n = changees(etat(ben))
	assert(n == 0)
	for _, lampe in lampes[ben] do
		local repos = ben.double(lampe.objet, sim.serveur)
		assert(lampe.objet[lampe.cle] == repos[lampe.cle], "chez Ben, arrivé au milieu, tout revient aussi")
	end

	-- Le feu d'artifice : les 11 pour Ana, seulement la suite pour Ben, aucun pour Dan, et pas ceux de la pause de Fay.
	local function feux(client: any): { number }
		local t = {}
		for _, e in O.emissions(sim, client) do
			local quand = e.heure - debut
			if e.gerbe:IsDescendantOf(O.carte(client).Ambiance) and quand - (t[#t] or -1) > 0.1 then
				table.insert(t, quand)
			end
		end
		return t
	end
	local vus = feux(ana)
	assert(#vus == #Horaires.FEUX, "feux vus par Ana : " .. #vus)
	for i, quand in vus do
		assert(math.abs(quand - Horaires.FEUX[i]) < 0.05, "un feu en retard : " .. quand)
	end
	assert(#feux(ben) == 8 and feux(ben)[1] >= 12, "Ben ne reçoit pas d'un coup ce qu'il a manqué")
	assert(#feux(dan) == 0, "pas de feu d'artifice en réduit")
	assert(#feux(fay) == 10, "Fay a coupé les animations pendant le feu de 14,4 s : " .. #feux(fay))
	return `{#lampes[ana]} lumières suivies`
end)

essai("annonces : 20 secondes avant et au début, jamais pendant une activité ou un manège", function()
	local sim = O.nouveau()
	sim.pas = 1 / 30
	local debut = prochain(sim)
	sim.heure = debut - 60 -- avant leur arrivée : sauter dix minutes ensuite les rendrait absents, et Ben perdrait sa place
	local ana, ben, clo = sim.arriver("Ana"), sim.arriver("Ben"), sim.arriver("Clo")
	O.monterRoue(sim, "Ben")
	local fiche = sim.serveur.parCle["joueur:Clo"]
	fiche:SetAttribute("Activite", "Essai")
	sim.avancer(6) -- les messages de la roue s'effacent
	assert(sim.heure < debut - 20.5)
	sim.heure = debut - 20.5
	sim.avancer(0.4)
	assert(message(ana) == nil, "pas trop tôt")
	local lus = { [ana] = {}, [ben] = {}, [clo] = {} }
	sim.avancer(28, function()
		if sim.heure > debut - 8 then
			fiche:SetAttribute("Activite", nil) -- son tour est fini
		end
		for client, t in lus do
			local texte = message(client)
			if texte and t[#t] ~= texte then
				table.insert(t, texte)
			end
		end
	end)
	assert(#lus[ana] == 2 and lus[ana][1] == ANNONCE and lus[ana][2] == REJOINDRE, table.concat(lus[ana], " / "))
	assert(#lus[ben] == 0, "assis dans la roue, l'écran reste à la roue")
	assert(#lus[clo] == 2 and lus[clo][1]:find("dans [78] secondes") and lus[clo][2] == REJOINDRE, table.concat(lus[clo], " / "))
	assert(message(ana) == nil, "les annonces s'effacent")
end)

essai("musiques : la douce s'efface pendant le spectacle, l'autre commence au bon endroit", function()
	local sim = O.nouveau()
	sim.pas = 1 / 30
	sim.heure = prochain(sim) + 10
	local ana = sim.arriver("Ana", { sansAnimations = true })
	ana.jeu:GetService("ReplicatedStorage").Commun.Sons.Source = [[return {
		musique = { id = 777, volume = 0.35, boucle = true, proche = 50, loin = 150 },
		spectacle = { id = 888, volume = 0.6 },
	}]]
	ana.lancer(ana.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client)
	ana.jeu:GetService("SoundService").spectacle.TimeLength = 30
	sim.avancer(0.2)
	local sons = {}
	for _, e in sim.sons do
		sons[e.son.SoundId:match("%d+")] = e.son
	end
	local douce, fete = sons["777"], sons["888"]
	assert(douce.Parent == O.carte(ana).Ambiance.Centre and douce.Looped, "la musique vient du milieu de la place")
	assert(douce.Volume == 0, "elle se tait pendant le spectacle : " .. douce.Volume)
	assert(fete.TimePosition >= 9.9 and fete.TimePosition < 10.5, "elle arrive en plein spectacle : " .. fete.TimePosition)
	assert(not fete.Parent:IsA("BasePart"), "la musique du spectacle s'entend partout")
	sim.avancer(20)
	assert(math.abs(douce.Volume - 0.35) < 1e-6 and douce.Parent ~= nil, "la musique douce revient : " .. douce.Volume)
	assert(fete.Parent == nil, "celle du spectacle est rangée")
	sim.heure += Horaires.TOUTES_LES - 40
	sim.avancer(1)
	assert(math.abs(douce.Volume - 0.35) < 1e-6, "rien avant le prochain")
end)

essai("peu de choses à la fois : pièces en mouvement et sources d'étincelles", function()
	local sim = O.nouveau()
	sim.pas = 1 / 15
	local ana = sim.arriver("Ana")
	O.corps(ana, "Ana").CFrame = CFrame.new(0, 3, 20)
	sim.heure = prochain(sim) + 8
	sim.avancer(1)
	local avant, sources = {}, 0
	for _, objet in O.carte(ana):GetDescendants() do
		if objet:IsA("BasePart") and (objet:IsDescendantOf(O.carte(ana).Place) or objet:IsDescendantOf(O.carte(ana).Ambiance)) then
			avant[objet] = objet.CFrame
		end
		sources += if objet:IsA("ParticleEmitter") and objet.Enabled then 1 else 0 -- les autres partent par gerbes
	end
	sim.avancer(2 / 15)
	local n = 0
	for piece, cadre in avant do
		n += if piece.CFrame ~= cadre then 1 else 0
	end
	local limite = if O.fichier:find("modeles") then 60 else 100 -- les formes simples ont une pièce par ampoule
	assert(n > 20 and n <= limite, "pièces en mouvement : " .. n)
	assert(sources <= 8, "sources d'étincelles allumées : " .. sources)
	return `{n} pièces, {sources} sources allumées`
end)

return essais

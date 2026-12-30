-- Le plan de la carte : rien ne bouche un chemin, et chaque stand se tourne vers un chemin tout proche.
local fs, serde = require("@lune/fs"), require("@lune/serde")
local rbx = require("@lune/roblox")
local O = require("./outils")
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local chemins = require("../carte/chemins") :: { any }

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

-- Tout ce qui arrête un joueur, avec sa boîte bien droite : plus rapide à comparer, et un peu plus grande que la pièce.
local function solides(carte: any): { any }
	local t = {}
	for _, p in carte:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Sol" and p.Name ~= "Chemin" then
			local c, moitie = p.CFrame, p.Size / 2
			local e = c.RightVector:Abs() * moitie.X + c.UpVector:Abs() * moitie.Y + c.LookVector:Abs() * moitie.Z
			local q = c.Position
			table.insert(t, { piece = p, x0 = q.X - e.X, x1 = q.X + e.X, y0 = q.Y - e.Y, y1 = q.Y + e.Y, z0 = q.Z - e.Z, z1 = q.Z + e.Z })
		end
	end
	return t
end
-- Appelle f(x, z, sens x, sens z, chemin) tous les deux studs au milieu de chaque chemin.
local function parcourir(f: (number, number, number, number, any) -> ())
	for _, c in chemins do
		for i = 1, if c.ferme then #c.points else #c.points - 1 do
			local a, b = c.points[i], c.points[i % #c.points + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local long = math.sqrt(dx * dx + dz * dz)
			for pas = 0, long, 2 do
				f(a[1] + dx * pas / long, a[2] + dz * pas / long, dx / long, dz / long, c)
			end
		end
	end
end
-- La distance d'un point au bord du chemin le plus proche. « vers » : seulement ceux qui sont de ce côté.
local function jusquAuChemin(p: any, vers: any?): number
	local mieux = math.huge
	parcourir(function(x, z, _, _, c)
		local d = V(x - p.X, 0, z - p.Z)
		if not vers or vers:Dot(d.Unit) > 0.7 then
			mieux = math.min(mieux, d.Magnitude - c.largeur / 2)
		end
	end)
	return mieux
end

essai("chemins : on y marche partout, sur toute leur largeur", function()
	local murs, points = solides(O.carte(O.nouveau().serveur)), 0
	parcourir(function(x, z, sx, sz, c)
		for cote = -1, 1 do
			local d = cote * (c.largeur / 2 - 0.5)
			local px, pz = x - sz * d, z + sx * d
			points += 1
			for _, m in murs do
				-- On enjambe ce qui fait moins d'un stud (les quais) ; on passe sous ce qui est au-dessus de la tête.
				if px > m.x0 and px < m.x1 and pz > m.z0 and pz < m.z1 and m.y1 > 1.1 and m.y0 < 6 then
					local dedans = m.piece.CFrame:PointToObjectSpace(V(px, math.max(m.y0, 1.1) + 0.05, pz)):Abs() - m.piece.Size / 2
					assert(math.max(dedans.X, dedans.Y, dedans.Z) > 0, `{m.piece:GetFullName()} bouche le chemin {c.nom} en ({math.round(px)}, {math.round(pz)})`)
				end
			end
		end
	end)
	return `{points} points vérifiés`
end)

essai("plantes : ni buisson ni parterre sur un chemin", function()
	local carte, basses = O.carte(O.nouveau().serveur), {}
	for _, lieu in { carte.Nature, carte.Promenade } do
		for _, p in lieu:GetDescendants() do
			if p:IsA("BasePart") and p.Position.Y < 2.5 then
				table.insert(basses, p)
			end
		end
	end
	parcourir(function(x, z, sx, sz, c)
		for cote = -1, 1 do
			local d = cote * (c.largeur / 2 - 0.5)
			for _, p in basses do
				local q = p.CFrame:PointToObjectSpace(V(x - sz * d, p.Position.Y, z + sx * d)):Abs() - p.Size / 2
				assert(math.max(q.X, q.Y, q.Z) > 0, `{p:GetFullName()} est sur le chemin {c.nom} en ({math.round(x)}, {math.round(z)})`)
			end
		end
	end)
	return `{#basses} pièces basses`
end)

essai("arbres : au moins dix modèles, des troncs espacés, et jamais deux pareils côte à côte dans les bois", function()
	local arbres, modeles, combien = {}, {}, 0
	for _, pose in serde.decode("json", fs.readFile("../blender/poses.json")).poses do
		local nom, place = pose[1], V(pose[3][1], 0, pose[3][3])
		if pose[2] ~= "Nature" or nom == "Banc" or nom:match("^Buisson") then
			continue
		end
		for _, a in arbres do
			local d = (a.place - place).Magnitude
			assert(d > 7, `{nom} et {a.nom} se touchent en ({place})`)
			assert(d > 20 or a.nom ~= nom, `deux {nom} côte à côte en ({place})`)
		end
		combien += if modeles[nom] then 0 else 1
		modeles[nom] = true
		table.insert(arbres, { nom = nom, place = place })
	end
	assert(combien >= 10, `{combien} modèles d'arbres`)
	return `{#arbres} arbres, {combien} modèles`
end)

essai("stands : tournés vers un chemin, et leur comptoir est à deux pas", function()
	local carte = O.carte(O.nouveau().serveur)
	local stands, pire = {
		StandTir = carte.StandTir.Ecran,
		Debat = carte.Debat.Ecran,
		Photomaton = carte.Photomaton.Entree,
		Feu = carte.Coins.Feu.Lueur,
		Talents = carte.Talents.Centre,
	}, 0
	for i = 1, 4 do
		stands["Buvette" .. i] = carte.Decor["Buvette" .. i].Comptoir
	end
	for nom, devant in stands do
		local stand, proche = devant.Parent, math.huge
		assert(jusquAuChemin(devant.Position, devant.CFrame.LookVector) < 35, `{nom} n'a pas de chemin devant lui`)
		for _, objet in stand:GetDescendants() do
			if objet:IsA("ProximityPrompt") or nom == "Debat" and objet.Name:match("^Dalle%u$") then
				local place = if objet:IsA("ProximityPrompt") then objet.Parent.Position else objet.Position
				proche = math.min(proche, jusquAuChemin(place))
			end
		end
		assert(proche < 14, `{nom} : {math.round(proche)} studs entre le chemin et le comptoir`)
		pire = math.max(pire, proche)
	end
	return `au plus {math.round(pire)} studs du chemin`
end)

essai("arbres et bancs : jamais dans un stand, ni collés à lui", function()
	local carte = O.carte(O.nouveau().serveur)
	local plants, murs = solides({ GetDescendants = function()
		return carte.Nature:GetDescendants()
	end }), solides(carte)
	for _, p in plants do
		for _, m in murs do
			local jeu = 1.5
			if not m.piece:IsDescendantOf(carte.Nature) and p.x0 - jeu < m.x1 and p.x1 + jeu > m.x0 and p.z0 - jeu < m.z1 and p.z1 + jeu > m.z0 and m.y0 < 5 and m.y1 > 1.1 then
				error(`{p.piece:GetFullName()} en ({math.round(p.x0)}, {math.round(p.z0)}) touche {m.piece:GetFullName()}`)
			end
		end
	end
	return #plants .. " pièces solides"
end)

-- Au départ, la caméra de Roblox est à une douzaine de studs derrière la tête, un peu plus haut.
essai("assis sur un banc ou un coussin : ni mur ni arbre entre la caméra et soi", function()
	local carte = O.carte(O.nouveau().serveur)
	local caches, sieges = {}, 0
	for _, p in carte:GetDescendants() do
		if p:IsA("Part") and p.Transparency < 0.25 and math.min(p.Size.X, p.Size.Y, p.Size.Z) >= 0.5 then -- pas les modèles : leur boîte est plus grande qu'eux
			table.insert(caches, p)
		end
	end
	for _, lieu in { carte.Coins, carte.Nature, carte.Place, carte.Promenade, carte.Colline, carte.Etang } do
		for _, siege in lieu:GetDescendants() do
			if siege:IsA("Seat") then
				sieges += 1
				for recul = 2, 12 do
					local oeil = (siege.CFrame * CFrame.new(0, 4 + recul / 5, recul)).Position
					for _, p in caches do
						local d, moitie = p.CFrame:PointToObjectSpace(oeil), p.Size / 2
						local dedans = if p.Shape.Name == "Ball" then d.Magnitude < moitie.X else math.abs(d.X) < moitie.X and math.abs(d.Y) < moitie.Y and math.abs(d.Z) < moitie.Z
						assert(not dedans, `{p:GetFullName()} cache la vue à {recul} studs derrière {siege:GetFullName()} en ({math.round(siege.Position.X)}, {math.round(siege.Position.Z)})`)
					end
				end
			end
		end
	end
	return sieges .. " places"
end)

essai("sentiers des coins : tout droit jusqu'au milieu, sans toucher un coussin", function()
	local coins, juste = O.carte(O.nouveau().serveur).Coins, math.huge
	for _, c in chemins do
		local coin = coins:FindFirstChild(c.nom)
		if coin then
			local sieges, milieu = {}, V(0, 0, 0)
			for _, siege in coin:GetDescendants() do
				if siege:IsA("Seat") then
					table.insert(sieges, siege)
					milieu += siege.Position
				end
			end
			milieu /= #sieges
			local bout = V(c.points[#c.points][1], milieu.Y, c.points[#c.points][2])
			for pas = 0, 20 do
				for _, siege in sieges do
					local ecart = siege.CFrame:PointToObjectSpace(bout:Lerp(milieu, pas / 20)):Abs() - siege.Size / 2
					juste = math.min(juste, math.max(ecart.X, ecart.Z))
					assert(math.max(ecart.X, ecart.Z) > 1, `{c.nom} : le sentier mène sur un coussin`)
				end
			end
		end
	end
	return `au plus juste {math.round(juste * 10) / 10} studs`
end)

return essais

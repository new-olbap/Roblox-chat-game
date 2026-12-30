local rbx = require("@lune/roblox")
local O = require("./outils")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

-- Les emplacements choisis : milieu (x, z), nombre de coussins, du milieu aux coussins, rayon de l'herbe, vers où c'est ouvert.
local PREVU = {
	GrandeRonde = { 0, 112, 6, 6.2, 22, V(0, 0, -1) },
	Balcon = { -54, -97.5, 4, 5, 15, V(1, 0, 0) },
	Lanterne = { -157, -66, 3, 4.7, 10.5, V(1, 0, 0) },
	Lampions = { 116.3, 30, 3, 4.7, 12, V(0, 0, -1) },
	Lucioles = { 50, -94, 2, 3.2, 10, V(-1, 0, 0) },
	Feu = { -94, 98.5, 8, 8, 21, V(0.762, 0, -0.648) },
}
-- Les terrains gardés pour plus tard : x et z du milieu, largeur, profondeur. Maison hantée, autos tamponneuses, montagnes russes.
local LIBRES = { { -99, -88.5, 58, 62 }, { 96, -85, 64, 70 }, { 0, -163, 250, 58 } }

local function coussins(coin: any): { any }
	local t = {}
	for _, objet in coin:GetChildren() do
		if objet.Name:match("^Coussin") then
			table.insert(t, objet)
		end
	end
	return t
end
local function aPlat(p: any): any
	return V(p.X, 0, p.Z)
end
-- La moitié de la place que prend une pièce dans chaque sens de la carte.
local function etendue(piece: any): any
	local c, t = piece.CFrame, piece.Size / 2
	return c.RightVector:Abs() * t.X + c.UpVector:Abs() * t.Y + c.LookVector:Abs() * t.Z
end
-- Le coussin qu'on voit : sa hauteur, sa largeur et le bas.
local function forme(coussin: any): any
	local bas, haut, largeur = math.huge, -math.huge, 0
	for _, piece in coussin:GetChildren() do
		if piece.Transparency < 1 then
			local y, e = piece.Position.Y, etendue(piece).Y
			bas, haut = math.min(bas, y - e), math.max(haut, y + e)
			local debout = piece.CFrame:VectorToObjectSpace(V(0, 1, 0)):Abs()
			local aPlat = piece.Size * (V(1, 1, 1) - debout)
			largeur = math.max(largeur, aPlat.X, aPlat.Y, aPlat.Z)
		end
	end
	return { hauteur = haut - bas, largeur = largeur, bas = bas }
end
-- Tout ce qui est visible dans un coin : taille, place et transparence de chaque pièce.
local function photo(objet: any): { [any]: any }
	local t = {}
	for _, piece in objet:GetDescendants() do
		if piece:IsA("BasePart") then
			t[piece] = { piece.Size, piece.CFrame, piece.Transparency }
		end
	end
	return t
end
local function pareil(avant: { [any]: any }): boolean
	for piece, a in avant do
		local d = a[2]:ToObjectSpace(piece.CFrame)
		local tourne = (d.RightVector - V(1, 0, 0)).Magnitude + (d.UpVector - V(0, 1, 0)).Magnitude
		if piece.Size ~= a[1] or d.Position.Magnitude > 1e-3 or tourne > 1e-3 or piece.Transparency ~= a[3] then
			return false
		end
	end
	return true
end
local function regarder(client: any, x: number, z: number)
	client.camera.Focus = CFrame.new(x, 4, z)
end

essai("six coins à leur place, tournés vers le milieu, terrains gardés libres", function()
	local sim = O.nouveau()
	local carte = O.carte(sim.serveur)
	local total, sieges = 0, {}
	for nom, p in PREVU do
		local coin, milieu = carte.Coins[nom], V(p[1], 0, p[2])
		local liste, ouverture = coussins(coin), 1
		assert(#liste == p[3], nom .. " : " .. #liste .. " coussins")
		total += #liste
		for i, coussin in liste do
			local siege = coussin.Siege
			local vers = milieu - aPlat(siege.Position)
			assert(math.abs(vers.Magnitude - p[4]) < 0.02, "à la bonne distance du milieu")
			assert(siege.CFrame.LookVector:Dot(vers.Unit) > 0.9999, "tourné vers le milieu")
			assert(siege.CanTouch and siege.CanCollide and not siege.Disabled, "on s'assoit en marchant dessus")
			local invite = siege:FindFirstChildOfClass("ProximityPrompt")
			assert(invite.Enabled and invite.ActionText == "S'asseoir" and not invite.RequiresLineOfSight)
			for j = i + 1, #liste do
				local ecart = (siege.Position - liste[j].Siege.Position).Magnitude
				assert(ecart > 5.3, "on passe entre deux coussins : " .. ecart)
				assert(invite.MaxActivationDistance < ecart, "assis, on ne voit pas l'invite du voisin")
			end
			ouverture = math.min(ouverture, (-vers.Unit):Dot(p[6]) * -1)
			table.insert(sieges, { nom, siege.Position })
		end
		-- Au feu, l'angle est un peu plus serré, mais le cercle est plus grand : l'entrée est plus large que celle du grand coin.
		assert(p[3] == 2 or ouverture > (if nom == "Feu" then -0.77 else -0.75), nom .. " : l'entrée du cercle est libre du bon côté")

		local lumieres = 0
		for _, objet in coin:GetDescendants() do
			if objet:IsA("Light") then
				lumieres += 1
				assert(not objet.Shadows)
			elseif objet:IsA("BasePart") then
				local herbe = objet.Name:match("^Herbe")
				local q, e = objet.Position, etendue(objet)
				if herbe and aPlat(q - milieu).Magnitude < 1 then -- ronde : tournée, sa boîte paraît plus grande
					e = V(p[5], e.Y, p[5])
					assert(math.max(objet.Size.X, objet.Size.Y, objet.Size.Z) < p[5] * 2.03 and e.Y < 0.6, "une nappe basse")
				end
				assert(aPlat(q - milieu).Magnitude < p[5] + 0.5, objet:GetFullName() .. " dépasse de l'herbe")
				assert(math.max(math.abs(q.X) + e.X, math.abs(q.Z + 20) + e.Z) < 176, `{objet:GetFullName()} en ({math.round(q.X)}, {math.round(q.Z)}) est dans la clôture`)
				assert(nom ~= "Balcon" or q.Y + e.Y < 3, "rien ne cache la roue : " .. objet:GetFullName())
				for _, l in LIBRES do
					local dehors = math.max(math.abs(q.X - l[1]) - e.X - l[3] / 2, math.abs(q.Z - l[2]) - e.Z - l[4] / 2)
					assert(dehors > 0, objet:GetFullName() .. " est sur un terrain gardé")
				end
			end
		end
		assert(lumieres == 1, nom .. " : une seule lumière")
		for _, objet in carte:GetDescendants() do
			if objet:IsA("ProximityPrompt") and not objet:IsDescendantOf(carte.Coins) then
				local loin = aPlat(objet.Parent.Position - milieu).Magnitude - p[4]
				assert(loin > 12, `{nom} gêne {objet:GetFullName()}`)
			end
		end
	end
	assert(total == 26 and #carte.Coins:GetChildren() == 6, "coussins : " .. total)
	local proche = math.huge
	for i, a in sieges do
		for j = i + 1, #sieges do
			if sieges[j][1] ~= a[1] then
				proche = math.min(proche, (sieges[j][2] - a[2]).Magnitude)
			end
		end
	end
	assert(proche > 49, "les conversations ne se mélangent pas : " .. proche)
	for lieu, mini in { Etang = 49, Colline = 49, Promenade = 33 } do -- un banc de passage peut être un peu plus près
		for _, s in carte[lieu]:GetDescendants() do
			for _, a in if s:IsA("Seat") then sieges else {} do
				local d = (s.Position - a[2]).Magnitude
				assert(d > mini, `{lieu} : un siège à {math.round(d)} studs du coin {a[1]}`)
			end
		end
	end
	return `{total} coussins, {math.round(proche)} studs entre deux cercles`
end)

essai("s'asseoir écrase le coussin, se lever lui rend exactement sa forme", function()
	local sim = O.nouveau()
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	local dan = sim.arriver("Dan", { mouvementReduit = true })
	local coussin = O.carte(sim.serveur).Coins.GrandeRonde.Coussin3
	local siege, avant, libre = coussin.Siege, {}, forme(coussin)
	assert(math.abs(libre.hauteur - 1.5) < 0.05 and libre.largeur > 3.3 and libre.largeur < 3.75, "un gros coussin")
	for _, client in sim.clients do
		avant[client] = photo(sim.serveur.double(coussin, client))
		client.camera.CFrame = siege.CFrame + V(0, 5, 20) -- assez près pour entendre
	end

	-- Le bouton, puis ce que chacun voit image par image
	sim.appuyer("Ana", siege.Asseoir)
	local mini, maxi, reduit = 1, 0, {}
	sim.avancer(1, function()
		local h = forme(sim.serveur.double(coussin, ben)).hauteur / libre.hauteur
		mini, maxi = math.min(mini, h), math.max(maxi, h)
		reduit[math.round(forme(sim.serveur.double(coussin, dan)).hauteur / libre.hauteur * 100)] = true
	end)
	assert(O.siegeDe(sim.serveur, "Ana") == siege and coussin:GetAttribute("Occupe") == true, "assise")
	assert(not siege.Asseoir.Enabled, "plus d'invite sur un coussin pris")
	assert(mini < 0.7 and mini > 0.65 and maxi < 1.001, `un petit rebond : de {maxi} à {mini}`)
	for client in avant do
		local vu = sim.serveur.double(coussin, client)
		local f = forme(vu)
		assert(math.abs(f.hauteur / libre.hauteur - 0.72) < 1e-3, "hauteur x 0,72 : " .. f.hauteur / libre.hauteur)
		assert(math.abs(f.largeur / libre.largeur - 1.08) < 0.01, "largeur x 1,08 : " .. f.largeur / libre.largeur)
		assert(math.abs(f.bas - libre.bas) < 1e-3, "il reste posé sur l'herbe")
		assert(vu.Siege.CFrame == siege.CFrame and vu.Siege.Size == siege.Size, "le siège ne bouge pas")
	end
	for h in reduit do
		assert(h == 100 or h == 72, "animations réduites : d'un coup, sans rebond")
	end
	-- Les cuisses font 1 stud d'épaisseur, 1 stud sous le milieu du corps : elles touchent le coussin sans s'y noyer.
	local cuisses = O.corps(sim.serveur, "Ana").Position.Y - 1.5
	local dessus = forme(sim.serveur.double(coussin, ben))
	local enfonce = dessus.bas + dessus.hauteur - cuisses
	assert(enfonce > 0 and enfonce < 0.15, "assis sur le coussin écrasé : " .. enfonce)
	local sons = 0
	for _, s in sim.sons do
		sons += if s.son.Name == "pouf" then 1 else 0
	end
	assert(sons == 3, "un « pouf » chacun : " .. sons)

	sim.sauter("Ana")
	sim.avancer(1)
	assert(coussin:GetAttribute("Occupe") == false and siege.Asseoir.Enabled, "libre pour le suivant")
	for client, a in avant do
		assert(pareil(a), "il reprend exactement sa forme")
	end
	-- Vite assis, vite levé : le deuxième mouvement remplace le premier.
	sim.appuyer("Ben", siege.Asseoir)
	sim.avancer(0.15)
	sim.sauter("Ben")
	sim.avancer(1)
	for client, a in avant do
		assert(pareil(a), "même quand on se relève au milieu du mouvement")
	end
	return `enfoncé de {string.format("%.2f", enfonce)} stud`
end)

essai("six amis dans le grand cercle, un curieux arrive après", function()
	local sim = O.nouveau()
	local coin = O.carte(sim.serveur).Coins.GrandeRonde
	local milieu, sieges = V(0, 0, 112), {}
	for i = 1, 6 do
		sim.arriver("J" .. i, { fantome = i > 1 })
		sim.appuyer("J" .. i, coin["Coussin" .. i].Siege.Asseoir)
		sim.avancer(0.3)
	end
	for i = 1, 6 do
		local corps = O.corps(sim.serveur, "J" .. i).CFrame
		assert(O.siegeDe(sim.serveur, "J" .. i) == coin["Coussin" .. i].Siege, "chacun son coussin")
		assert(corps.LookVector:Dot((milieu - aPlat(corps.Position)).Unit) > 0.999, "chacun regarde le milieu")
		sieges[coin["Coussin" .. i].Siege] = true
	end
	-- Il n'a pas vu les autres s'asseoir : les coussins sont quand même écrasés chez lui.
	local ben = sim.arriver("Ben")
	sim.avancer(0.6)
	local libre = forme(O.carte(ben).Coins.Balcon.Coussin1).hauteur
	for _, coussin in coussins(O.carte(ben).Coins.GrandeRonde) do
		assert(math.abs(forme(coussin).hauteur / libre - 0.72) < 1e-3, "écrasé dès l'arrivée")
	end
	assert(not pcall(sim.appuyer, "Ben", coin.Coussin1.Siege.Asseoir), "aucune place : aucune invite")
	-- Déjà assis, on ne change pas de coussin sans se lever.
	local autre = O.carte(sim.serveur).Coins.Balcon.Coussin1
	sim.appuyer("J1", autre.Siege.Asseoir)
	sim.avancer(0.5)
	assert(not autre:GetAttribute("Occupe") and O.siegeDe(sim.serveur, "J1") == coin.Coussin1.Siege)
	assert(sim.messages[#sim.messages].texte == "Lève-toi d'abord.")
	return nil
end)

essai("partir, mourir ou réapparaître assis : le coussin est rendu", function()
	local sim = O.nouveau()
	local ben = sim.arriver("Ben")
	local coin = O.carte(sim.serveur).Coins.Lanterne
	local avant = photo(sim.serveur.double(coin.Coussin1, ben))
	for _, cas in { "partir", "mourir", "reapparaitre" } do
		sim.arriver("Ana")
		sim.appuyer("Ana", coin.Coussin1.Siege.Asseoir)
		sim.avancer(1)
		assert(coin.Coussin1:GetAttribute("Occupe") == true and not pareil(avant), cas .. " : assise")
		if cas == "mourir" then
			sim.serveur.parCle["humanoid:Ana"].Health = 0
		else
			sim[cas]("Ana")
		end
		sim.avancer(1)
		assert(coin.Coussin1:GetAttribute("Occupe") == false and coin.Coussin1.Siege.Asseoir.Enabled, cas .. " : place rendue")
		assert(pareil(avant), cas .. " : forme rendue")
		if cas ~= "partir" then
			sim.partir("Ana")
		end
		sim.avancer(4) -- Roblox refuse un moment le siège qu'on vient de quitter
	end
	return nil
end)

essai("se relever aussitôt peut emporter le siège (défaut de Roblox) : coussins, bancs et tabourets reviennent à leur place", function()
	local sim = O.nouveau()
	sim.arriver("Ana")
	local carte = O.carte(sim.serveur)
	for _, lieu in { carte.Coins, carte.Place } do
		local siege = lieu:FindFirstChildWhichIsA("Seat", true)
		local place = siege.CFrame
		siege:Sit(sim.serveur.parCle["humanoid:Ana"])
		sim.avancer(0.3)
		assert(O.siegeDe(sim.serveur, "Ana") == siege, "assise")
		sim.sauter("Ana", 0.1)
		sim.avancer(0.1)
		siege.CFrame = place + V(20, 0, 5)
		sim.avancer(4)
		assert((siege.CFrame.Position - place.Position).Magnitude < 1e-3, lieu.Name)
	end
	return nil
end)

essai("le vent et les lucioles : doux, près du joueur seulement, coupés en réduit", function()
	local sim = O.nouveau()
	local ana, loin = sim.arriver("Ana"), sim.arriver("Loin")
	local dan = sim.arriver("Dan", { mouvementReduit = true })
	regarder(ana, 0, 112)
	regarder(dan, 0, 112)
	regarder(loin, 0, 62) -- sous l'arche, à 50 studs
	local vus = {}
	for _, client in sim.clients do
		vus[client] = photo(O.carte(client).Coins)
	end
	local coins = O.carte(ana).Coins
	local bouge, penche, rapide, avant = {}, 0, 0, {}
	sim.avancer(25, function()
		for _, piece in coins.GrandeRonde.Flore:GetChildren() do
			local d = vus[ana][piece][2]:Inverse() * piece.CFrame
			local angle = math.acos(math.clamp((d.RightVector.X + d.UpVector.Y - d.LookVector.Z - 1) / 2, -1, 1))
			bouge[piece] = bouge[piece] or angle > 0.01
			penche = math.max(penche, math.deg(angle))
		end
		for _, luciole in coins.GrandeRonde.Lucioles:GetChildren() do
			local p = luciole.Position
			assert(p.Y > 0.6 and p.Y < 3.2 and aPlat(p - V(0, 0, 112)).Magnitude < 17, "elles restent au-dessus de l'herbe")
			assert(luciole.Transparency <= 0.71, "on les voit toujours un peu")
			if avant[luciole] then
				rapide = math.max(rapide, math.abs(luciole.Transparency - avant[luciole][1]) / sim.pas / 4)
				assert((p - avant[luciole][2]).Magnitude < 0.2, "aucun saut")
			end
			avant[luciole] = { luciole.Transparency, p }
			bouge[luciole] = true
		end
	end)
	for _, coin in coins:GetChildren() do
		for _, piece in coin.Flore:GetChildren() do
			assert(not piece.CastShadow, "pas d'ombre sur ce qui bouge au vent")
		end
	end
	local n = 0
	for piece, oui in bouge do
		assert(oui, piece.Name .. " ne bouge jamais")
		n += 1
	end
	assert(n >= 25 and n <= 40, "pièces animées à la fois : " .. n)
	assert(penche > 5 and penche <= 6.01, "le vent penche de " .. penche .. " degrés")
	assert(rapide < 0.5, "un fondu lent : " .. rapide)
	for nom in PREVU do
		if nom ~= "GrandeRonde" then
			local autres = {}
			for piece, a in vus[ana] do
				if piece:IsDescendantOf(coins[nom]) then
					autres[piece] = a
				end
			end
			assert(pareil(autres), nom .. " bouge alors qu'il est loin")
		end
	end
	assert(pareil(vus[loin]), "rien ne bouge de loin")
	assert(pareil(vus[dan]), "rien ne bouge en réduit")

	-- Quelqu'un passe : les lucioles lui laissent la place.
	local luciole = O.carte(ana).Coins.GrandeRonde.Lucioles:GetChildren()[1]
	local p = vus[ana][luciole][2].Position
	O.corps(ana, "Ana").CFrame = CFrame.new(p.X, 3, p.Z)
	sim.avancer(0.5)
	assert(aPlat(luciole.Position - p).Magnitude > 2, "elle s'écarte")
	-- Ana coupe les animations : tout revient à sa place.
	ana.jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer("Reglage", "AnimReduites", true)
	sim.avancer(0.5)
	assert(pareil(vus[ana]), "tout revient à sa place")
	return `{n} pièces animées, {string.format("%.1f", penche)}°`
end)

return essais

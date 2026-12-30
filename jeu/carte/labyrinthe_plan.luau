-- Le plan du labyrinthe : toujours le même, tiré « au hasard » une fois pour toutes. Les haies, l'entrée et le milieu, en studs, depuis son coin.
-- construire.luau le donne à Blender (poses.json) ; essais/labyrinthe.luau y marche jusqu'à la cloche.
local COLONNES, LIGNES, CASE = 5, 11, 6.2
local PLAN = { x = 142, z = 54, epaisseur = 1.5, murs = {} :: { { number } }, entree = { 0, 1.5 * CASE }, coeur = { 3 * CASE, 6 * CASE }, chemin = {} :: { { number } }, trajet = 0 }

local alea = 2027
local function hasard(n: number): number
	alea = (alea * 16807) % 2147483647
	return alea % n + 1
end
-- 1. Creuser : on avance dans une case jamais vue ; au fond d'une impasse, on revient sur ses pas. Il n'y a donc qu'un seul bon chemin.
local ouvert: { [string]: boolean }, vues: { [number]: boolean } = {}, {}
local function porte(c: number, l: number, dc: number, dl: number): string -- le mur à droite d'une case, ou celui en dessous
	return `{math.min(c, c + dc)},{math.min(l, l + dl)},{if dc ~= 0 then "d" else "b"}`
end
local function creuser(c: number, l: number)
	vues[l * COLONNES + c] = true
	local sens = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	while #sens > 0 do
		local d = table.remove(sens, hasard(#sens)) :: { number }
		local c2, l2 = c + d[1], l + d[2]
		if c2 >= 0 and c2 < COLONNES and l2 >= 0 and l2 < LIGNES and not vues[l2 * COLONNES + c2] then
			ouvert[porte(c, l, d[1], d[2])] = true
			creuser(c2, l2)
		end
	end
end
creuser(0, 1)
-- La salle de la cloche : quatre cases sans murs.
ouvert["2,5,d"], ouvert["2,6,d"], ouvert["2,5,b"], ouvert["3,5,b"] = true, true, true, true

-- 2. Les murs, en longues haies d'un seul tenant.
local function ranger(murs: (number) -> boolean, n: number, haie: (number, number) -> { number })
	local debut = nil
	for i = 0, n do
		if i < n and murs(i) then
			debut = debut or i
		elseif debut then
			table.insert(PLAN.murs, haie(debut * CASE, i * CASE))
			debut = nil
		end
	end
end
for c = 0, COLONNES do
	ranger(function(l)
		return if c == 0 then l ~= 1 elseif c == COLONNES then true else not ouvert[`{c - 1},{l},d`]
	end, LIGNES, function(a, b)
		return { c * CASE, a, c * CASE, b }
	end)
end
for l = 0, LIGNES do
	ranger(function(c)
		return l == 0 or l == LIGNES or not ouvert[`{c},{l - 1},b`]
	end, COLONNES, function(a, b)
		return { a, l * CASE, b, l * CASE }
	end)
end

-- 3. Le plus court chemin, de l'entrée à la salle : on part de la salle, et chaque case retient vers où aller.
local vers: { [number]: number }, file = { [5 * COLONNES + 2] = -1 }, { 5 * COLONNES + 2 }
for _, case in file do -- la file s'allonge pendant qu'on la lit
	local c, l = case % COLONNES, case // COLONNES
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local suivante = (l + d[2]) * COLONNES + c + d[1]
		if ouvert[porte(c, l, d[1], d[2])] and not vers[suivante] then
			vers[suivante] = case
			table.insert(file, suivante)
		end
	end
end
local case = COLONNES -- la première case après l'arche
while case ~= -1 do
	table.insert(PLAN.chemin, { (case % COLONNES + 0.5) * CASE, (case // COLONNES + 0.5) * CASE })
	case = vers[case]
end
PLAN.trajet = #PLAN.chemin * CASE
return PLAN

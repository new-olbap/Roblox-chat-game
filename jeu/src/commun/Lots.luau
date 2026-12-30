-- Les lots : leurs noms complets et le tirage. Aucun service de Roblox ici : les essais refont un million de tirages.
-- Un lot s'écrit « Titre/PopCorn », « Aura/Lune »… ou « Fly », « VIP », « Secret », qui n'ont qu'un seul modèle.
local Config = require(script.Parent.Config)

local Lots = {}

export type Sorte = { cle: string, nom: string, rarete: string, chance: number, couleur: string }
type Hasard = { NextInteger: (any, number, number) -> number, NextNumber: (any) -> number }

local sortes: { [string]: Sorte } = {}
local noms: { [string]: string } = {} -- tous les lots qui existent
Lots.TOUS = {} :: { string } -- dans l'ordre des réglages
for _, s in Config.SORTES do
	sortes[s.cle] = s
	for _, m in Config.MODELES[s.cle] or { { cle = "", nom = s.nom } } do
		local lot = if m.cle == "" then s.cle else `{s.cle}/{m.cle}`
		noms[lot] = m.nom
		table.insert(Lots.TOUS, lot)
	end
end

-- « Titre/PopCorn » → la sorte « Titre ». Vide si ce lot n'existe pas : tout ce qui vient d'un joueur passe par ici.
function Lots.sorte(lot: any): Sorte?
	return if type(lot) == "string" and noms[lot] then sortes[lot:match("^%a+")] else nil
end

function Lots.nom(lot: string): string
	return noms[lot]
end

-- L'attribut du joueur qui dit s'il a ce lot : « Lot_Titre_PopCorn », car Roblox refuse la barre dans un nom d'attribut.
function Lots.attribut(lot: string): string
	return "Lot_" .. (lot:gsub("/", "_"))
end

-- Une sorte, puis un modèle de cette sorte. En dix-millièmes : des nombres entiers, donc pas d'erreur d'arrondi.
function Lots.tirer(hasard: Hasard): string
	local n = hasard:NextInteger(1, 10000)
	for _, s in Config.SORTES do
		n -= math.round(s.chance * 100)
		if n <= 0 then
			return Lots.modele(s.cle, hasard)
		end
	end
	error("Les chances de Config.SORTES ne font pas 100 %")
end

-- Un modèle de cette sorte, selon sa part.
function Lots.modele(sorte: string, hasard: Hasard): string
	local modeles, total = Config.MODELES[sorte], 0
	if not modeles then
		return sorte -- « Fly » ou « Secret » : un seul modèle
	end
	for _, m in modeles do
		total += m.part
	end
	local n = hasard:NextNumber() * total -- pas un entier : une part peut avoir une virgule
	for _, m in modeles do
		n -= m.part
		if n <= 0 then
			return `{sorte}/{m.cle}`
		end
	end
	return `{sorte}/{modeles[#modeles].cle}` -- il restait un arrondi
end

return Lots

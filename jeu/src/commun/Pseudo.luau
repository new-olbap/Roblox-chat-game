-- Style du pseudo : les polices, les couleurs et ce qui est permis. Le serveur et chaque appareil font le même calcul.
local Pseudo = {}

export type Style = { police: number, couleur1: Color3, couleur2: Color3? } -- sans « couleur2 » : une couleur unie
export type Police = { police: Font, echelle: number }

-- 1. Les 12 polices. Leur numéro est dans les sauvegardes : en ajouter à la fin, sans jamais changer l'ordre.
-- « echelle » : TextSize règle la hauteur de ligne, pas celle des lettres ; ce facteur leur donne à toutes la même hauteur à l'œil.
local G = Enum.FontWeight
local function police(nom: string, graisse: Enum.FontWeight, echelle: number): Police
	return { police = Font.new(if nom:match("^rbx") then nom else `rbxasset://fonts/families/{nom}.json`, graisse), echelle = echelle }
end
Pseudo.POLICES = {
	police("SourceSansPro", G.SemiBold, 0.97),
	police("Montserrat", G.SemiBold, 0.88),
	police("FredokaOne", G.Regular, 0.85),
	police("DenkOne", G.Regular, 0.79),
	police("ComicNeueAngular", G.Bold, 0.74),
	police("rbxassetid://12187365104", G.Regular, 0.89), -- Blaka, la seule qui vient de la boutique de Roblox
	police("PressStart2P", G.Regular, 0.59),
	police("Merriweather", G.Regular, 0.85),
	police("Nunito", G.ExtraBold, 1),
	police("Sarpanch", G.Bold, 1.13),
	police("GrenzeGotisch", G.SemiBold, 1.2),
	police("Kalam", G.Bold, 1.14),
}
Pseudo.BLAKA = 6
Pseudo.SECOURS = police("GrenzeGotisch", G.Bold, 1.2) -- à la place de Blaka, si elle ne se charge pas

-- 2. Les couleurs toutes prêtes : crème, jaune, orange, corail, rose, fuchsia, puis violet, bleu, cyan, turquoise, vert, citron.
Pseudo.COULEURS = {} :: { Color3 }
for hexa in ("FFF1D6 FFCA0D FF8F0D FF5454 FF9CB9 FC43C8 C385FF 5395FF 33D0FF 44FDDA 47EA5F D0FF36"):gmatch("%x+") do
	table.insert(Pseudo.COULEURS, Color3.fromHex(hexa))
end
Pseudo.DEFAUT = { police = 9, couleur1 = Pseudo.COULEURS[1] } :: Style

-- 3. La clarté, telle que l'œil la ressent : 0 pour le noir, 1 pour le blanc.
Pseudo.CLARTE = 0.5 -- le moins qu'on accepte : au moins 4,5 de contraste avec le contour sombre, dans toutes les teintes
function Pseudo.clarte(c: Color3): number
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end

-- La même teinte, à la clarté voulue : on monte ou baisse la lumière et, si elle est déjà au plus fort, on ajoute du blanc.
function Pseudo.porter(c: Color3, voulue: number): Color3
	local y, haut = Pseudo.clarte(c), math.max(c.R, c.G, c.B)
	local k = if haut > 0 then math.min(1 / haut, voulue / y) else 0
	local vive = Color3.new(c.R * k, c.G * k, c.B * k)
	return vive:Lerp(Color3.new(1, 1, 1), math.max(0, (voulue - y * k) / (1 - y * k)))
end

-- Trop sombre, une couleur ne se lit pas la nuit : éclaircie juste ce qu'il faut. Les autres ne changent pas.
function Pseudo.eclaircir(c: Color3): Color3
	return if Pseudo.clarte(c) < Pseudo.CLARTE then Pseudo.porter(c, Pseudo.CLARTE) else c
end

-- 4. Ce qu'un appareil demande peut être faux : rien si la police n'est pas dans la liste, ou si une couleur n'existe pas.
local function existe(c: any): boolean
	for _, v in if typeof(c) == "Color3" then { c.R, c.G, c.B } else { -1 } do
		if not (v >= 0 and v <= 1) then -- écrit ainsi, « pas un nombre » (NaN) est refusé aussi
			return false
		end
	end
	return true
end
function Pseudo.verifier(numero: any, couleur1: any, couleur2: any): Style?
	if type(numero) ~= "number" or not Pseudo.POLICES[numero] or not existe(couleur1) or not (couleur2 == nil or existe(couleur2)) then
		return nil
	end
	return { police = numero, couleur1 = Pseudo.eclaircir(couleur1), couleur2 = couleur2 and Pseudo.eclaircir(couleur2) }
end

-- 5. Le style que le serveur a publié sur ce joueur. Pas encore arrivé, ou jamais choisi : celui par défaut.
function Pseudo.lire(player: Player): (number, Color3, Color3?)
	local couleur1 = player:GetAttribute("PseudoCouleur1")
	if not couleur1 then
		return Pseudo.DEFAUT.police, Pseudo.DEFAUT.couleur1, nil
	end
	return player:GetAttribute("PseudoPolice") or Pseudo.DEFAUT.police, couleur1, player:GetAttribute("PseudoCouleur2")
end

return Pseudo

-- Les trois planches d'autocollants : normal, appuye, desactive. 72 dessins chacune, puis l'étiquette et la bande des mots sur la dernière ligne.
-- Pour en changer un : jeu/icones, puis « node jeu/icones/planches.mjs ».
local AssetService = game:GetService("AssetService")
local ContentProvider = game:GetService("ContentProvider")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Commun.Style)
local dossier = ReplicatedStorage.Planches
local COTE = Vector2.new(1008, 1008)

local Planches = {
	images = {} :: { [string]: Content }, -- vide tant que la planche n'est pas prête
	cases = require(dossier.cases) :: { [string]: { number } }, -- dessin → rang de sa case, sa penchée, celle de son mot
}

local function peindre(etat: string): Content
	local texte, n = "", 1
	while dossier:FindFirstChild(etat .. n) do -- en morceaux : un script s'arrête à 200 000 caractères
		texte ..= (require(dossier[etat .. n]) :: any)
		n += 1
	end
	local pixels = EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(texte)), Enum.CompressionAlgorithm.Zstd)
	local image = assert(AssetService:CreateEditableImage({ Size = COTE }), "plus assez de mémoire")
	image:WritePixelsBuffer(Vector2.zero, COTE, pixels)
	local ok, resultat, contenu = pcall(AssetService.CreateDataModelContentAsync, AssetService, Content.fromObject(image))
	if ok and resultat == Enum.CreateContentResult.Success then
		image:Destroy() -- 4 Mo rendus : l'image modifiable ne sert plus
		return contenu
	end
	return Content.fromObject(image) -- plus lourd, mais on voit les dessins
end

-- Prépare les planches l'une après l'autre, sans bloquer l'écran. « prete » est appelée après chacune.
function Planches.charger(prete: () -> ())
	for _, etat in { "normal", "appuye", "desactive" } do
		local numero = Style.planches[etat]
		local ok, image = true, nil
		if numero > 0 then
			local uri = `rbxassetid://{numero}`
			ok, image = false, `l'image {numero} ne se charge pas`
			ContentProvider:PreloadAsync({ uri }, function(_, statut)
				if statut == Enum.AssetFetchStatus.Success then
					ok, image = true, Content.fromUri(uri) :: any
				end
			end)
		else
			ok, image = pcall(peindre, etat)
		end
		if not ok then
			warn(`Dessins de l'interface : Roblox refuse de les préparer ({image}). Dans Studio : Experience Settings, Security, allume « Allow Mesh / Image APIs ». En attendant, tous les mots restent affichés.`)
			return
		end
		Planches.images[etat] = image
		prete()
		task.wait()
	end
end

return Planches

-- Petite question en bas de l'écran, qui ne bloque pas le jeu : « Encore un tour ? », « Ana t'offre une crêpe »…
local Interface = require(script.Parent.Interface)

local Demande = {}
export type Choix = { texte: string, action: (() -> ())? }

-- Le premier choix est mis en avant. Sans réponse au bout de « duree » secondes, la question s'en va sans rien faire.
-- Rend la fonction qui la retire plus tôt.
function Demande.poser(texte: string, choix: { Choix }, duree: number): () -> ()
	local carte = Interface.creer("Frame", Interface.bas, {
		LayoutOrder = -1,
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	})
	Interface.liste(carte, false)
	Interface.pancarte(carte, texte)
	local rangee = Interface.rangee(1, carte)
	local function retirer()
		carte:Destroy()
	end
	for i, c in choix do
		Interface.bouton(rangee, c.texte, i == 1, function()
			retirer()
			if c.action then
				c.action()
			end
		end, { LayoutOrder = i, Size = UDim2.fromOffset(145, 48) }) -- à deux, ils ne touchent pas le bouton de saut du plus petit téléphone
	end
	rangee.Visible = true
	if Interface.occupee() then
		Interface.afficher(texte) -- une fenêtre cache les boutons : on prévient, il répondra en la fermant
	end
	task.delay(duree, retirer)
	return retirer
end

return Demande

-- Petite question en haut de l'écran, qui ne bloque pas le jeu : « Encore un tour ? », « Ana t'offre une crêpe »…
local Interface = require(script.Parent.Interface)

local Demande = {}
export type Choix = { texte: string, action: (() -> ())?, icone: string? } -- sans « icone » : « valider » pour le premier, « fermer » pour les autres

-- Sans réponse au bout de « duree » secondes, la question s'en va sans rien faire. Rend la fonction qui la retire plus tôt.
function Demande.poser(texte: string, choix: { Choix }, duree: number): () -> ()
	local etiquette, rangee = Interface.question()
	local bloc = rangee.Parent :: Instance
	local function retirer()
		bloc:Destroy()
	end
	for i, c in choix do
		Interface.autocollant(rangee, c.icone or (if i == 1 then "valider" else "fermer"), c.texte, function()
			retirer()
			if c.action then
				c.action()
			end
		end, { LayoutOrder = i })
	end
	etiquette.Text = texte
	etiquette.Visible, rangee.Visible = true, true
	if Interface.occupee() then
		Interface.afficher(texte) -- une fenêtre cache les boutons : on prévient, il répondra en la fermant
	end
	task.delay(duree, retirer)
	return retirer
end

return Demande

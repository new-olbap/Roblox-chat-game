-- Pseudo : le style choisi est vérifié et gardé ici, puis publié en attributs. Ceux qui arrivent après le voient donc aussi.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Commun = require(ReplicatedStorage.Commun.Pseudo)
local Noyau = require(script.Parent.Noyau)

local Pseudo = {}
local DELAI = 2 -- secondes entre deux changements

-- Rien de choisi, ou une sauvegarde illisible : aucun attribut, et chaque appareil montre le style par défaut.
function Pseudo.publier(player: Player)
	local d = Noyau.donnees[player]
	local garde = d and d.pseudo
	local ok, style = pcall(function()
		return garde and Commun.verifier(garde.police, Color3.fromHex(garde.couleur1), garde.couleur2 and Color3.fromHex(garde.couleur2))
	end)
	if ok and style then
		player:SetAttribute("PseudoPolice", style.police)
		player:SetAttribute("PseudoCouleur2", style.couleur2)
		player:SetAttribute("PseudoCouleur1", style.couleur1) -- en dernier : sans elle, Commun.lire donne le style par défaut
	end
end

Noyau.ecouter("Pseudo", function(player, police, couleur1, couleur2)
	local style = Commun.verifier(police, couleur1, couleur2)
	local d = Noyau.donnees[player]
	if not style then
		return -- un tricheur : l'appareil n'envoie jamais ça
	elseif not d then
		Noyau.notifier(player, "Ta partie n'est pas encore arrivée. Réessaie dans un instant.")
	elseif Noyau.tropVite(player, "pseudo", DELAI) then
		Noyau.notifier(player, `Attends {DELAI} secondes avant de changer encore ton pseudo.`)
	else
		-- Une couleur ne se garde pas telle quelle dans une sauvegarde de Roblox : on écrit son code.
		d.pseudo = { police = style.police, couleur1 = style.couleur1:ToHex(), couleur2 = style.couleur2 and style.couleur2:ToHex() }
		Pseudo.publier(player)
		Noyau.notifier(player, "Pseudo enregistré.", true)
	end
end)

return Pseudo

-- L'Éclipse, le lot secret : son gagnant change le ciel de tout le serveur pendant 30 secondes.
-- Jamais deux en même temps, jamais avec le spectacle de lumières, et une attente pour chaque joueur, même s'il change de serveur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Ambiance = require(ReplicatedStorage.Commun.Ambiance)
local Config = require(ReplicatedStorage.Commun.Config)
local Joueurs = require(script.Parent.Joueurs)
local Noyau = require(script.Parent.Noyau)
local SECRET = Config.SECRET

Noyau.ecouter("Eclipse", function(player)
	local d = Noyau.donnees[player]
	if not d or not Noyau.possede(player, "Secret") or Noyau.tropVite(player, "eclipse", 1) then
		return
	end
	local maintenant = Workspace:GetServerTimeNow()
	local spectacle = Ambiance.moment(maintenant)
	local attente = (d.eclipse or 0) + SECRET.attente - os.time()
	if maintenant < (Workspace:GetAttribute("Eclipse") or 0) + SECRET.duree then
		Noyau.notifier(player, "Une Éclipse est déjà là : lève la tête !")
	elseif attente > 0 then
		local minutes = math.ceil(attente / 60)
		Noyau.notifier(player, `Ton Éclipse revient dans {minutes} minute{if minutes > 1 then "s" else ""}.`)
	elseif spectacle > -SECRET.duree - 5 then
		Noyau.notifier(player, "Le spectacle de lumières passe d'abord. Réessaie dans une minute.")
	else
		d.eclipse = os.time()
		Workspace:SetAttribute("Eclipse", maintenant) -- l'heure du départ : chaque appareil dessine le reste, même arrivé au milieu
		task.spawn(Joueurs.sauver, player)
	end
end)

return nil

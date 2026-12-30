-- Labyrinthe : passer sous l'arche lance le chronomètre, sonner la cloche l'arrête. Pas de tickets : son record, et le meilleur temps à l'entrée.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Noyau = require(script.Parent.Noyau)

local labyrinthe = Workspace.Carte.Labyrinthe
local arche = (labyrinthe.Depart :: BasePart).CFrame -- son avant regarde dedans
local panneau = labyrinthe.Ecran.Gui.Temps :: TextLabel

-- Plus vite que ça, on a volé par-dessus les haies. Dans un couloir, on coupe les angles : 0,6.
local PLUS_COURT = labyrinthe:GetAttribute("Trajet") :: number * 0.6 / Config.VITESSE.rapide
local departs: { [Player]: number } = {}
local places: { [Player]: Vector3 } = {} -- au tour d'avant
local meilleur = math.huge -- sur ce serveur

local function secondes(t: number): string
	return ("%.1f s"):format(t):gsub("%.", ",")
end

-- Juste devant l'arche, le chronomètre reste à zéro. En sortant, on n'a pas de cloche à sonner : rien à arrêter.
task.spawn(function()
	while true do
		for _, joueur in Players:GetPlayers() do
			local corps = Noyau.racine(joueur)
			local place = corps and arche:PointToObjectSpace(corps.Position)
			if place and math.abs(place.X) < 3 and place.Z > 0 and place.Z < 3.5 then
				departs[joueur] = os.clock()
			elseif place and places[joueur] and departs[joueur] and (place - places[joueur]).Magnitude > 20 then
				departs[joueur] = math.huge -- déplacé d'un coup (la fin de l'essai du Fly) : refusé, comme un vol
			end
			places[joueur] = place :: Vector3
		end
		task.wait(0.1) -- au pas de course, 2,4 studs : on ne saute pas la zone
	end
end)

labyrinthe.Cloche.Pivot.Sonner.Triggered:Connect(function(joueur)
	if Noyau.tropVite(joueur, "Cloche", 2) then
		return
	end
	Noyau.dire(nil, "Cloche")
	local depart = departs[joueur]
	departs[joueur] = nil
	if not depart then
		return
	end
	local t, d = os.clock() - depart, Noyau.donnees[joueur]
	if t < PLUS_COURT then
		Noyau.notifier(joueur, "Ding ! Mais en volant, ça ne compte pas.")
		return
	end
	local ancien = d and d.records.Labyrinthe
	if d then
		d.records.Labyrinthe = math.min(ancien or t, t)
	end
	local suite = if not ancien then "Reviens battre ton record !" elseif t < ancien then "Nouveau record !" else `Ton record : {secondes(ancien)}.`
	Noyau.notifier(joueur, `Ding ! {secondes(t)}. {suite}`)
	if t < meilleur then
		meilleur = t
		panneau.Text = `Meilleur temps : {joueur.DisplayName}, {secondes(t)}`
	end
end)
Players.PlayerRemoving:Connect(function(joueur)
	departs[joueur], places[joueur] = nil, nil
end)

return nil

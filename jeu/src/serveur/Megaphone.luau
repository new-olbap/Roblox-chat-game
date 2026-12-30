-- Mégaphone de la place : des tours de 30 secondes que toute la fête entend. La file, les réactions et les signalements sont dans Scene.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Megaphone = require(ReplicatedStorage.Commun.Megaphone)
local Noyau = require(script.Parent.Noyau)
local Scene = require(script.Parent.Scene)

local place = Scene.ouvrir("Megaphone", Megaphone, {
	ou = "au mégaphone",
	repos = 0,
	reperes = function()
		return { RightHand = Workspace.Carte.Megaphone.Micro.Prise }
	end,
	apres = function(t, totaux)
		task.wait(Megaphone.PAUSE)
		if t.joueur.Parent then
			local bilan = Megaphone.bilan(totaux)
			Noyau.notifier(t.joueur, if bilan == "" then "Merci pour ton passage au mégaphone !" else `Le public t'a envoyé {bilan} !`)
		end
	end,
})
Noyau.ecouter("MegaphoneFile", place.file)
Noyau.ecouter("MegaphoneReponse", place.reponse)
Noyau.ecouter("MegaphoneReaction", place.reaction)
Noyau.ecouter("MegaphoneSignaler", place.signaler)

return nil

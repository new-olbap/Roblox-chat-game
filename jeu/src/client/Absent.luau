-- Signes de vie : dès que le joueur touche une commande ou parle au micro, le serveur le sait. Lui seul décide qui est absent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Commun.Config)
local Liaison = require(script.Parent.Liaison)
local Voix = require(script.Parent.Voix)
local player = Players.LocalPlayer

local BRUIT = 0.2 -- un stick usé n'est jamais tout à fait au milieu
local dernier = -math.huge

local function signe()
	-- Absent, on le dit tout de suite ; sinon, une fois de temps en temps suffit.
	local delai = if player:GetAttribute("Absent") then 1 else Config.ABSENT.signe
	if os.clock() - dernier >= delai then
		dernier = os.clock()
		Liaison.envoyer("Actif")
	end
end

-- Seulement ce que fait une personne : un téléphone envoie aussi, tout seul, ce que mesurent ses capteurs de mouvement.
local function commande(entree: InputObject): string?
	local genre = entree.UserInputType.Name
	return genre:match("^Mouse") or genre:match("^Gamepad") or genre:match("^Keyboard$") or genre:match("^Touch$")
end
UserInputService.InputBegan:Connect(function(entree)
	if commande(entree) then
		signe()
	end
end)
UserInputService.InputChanged:Connect(function(entree)
	local genre = commande(entree)
	if genre and (genre ~= "Gamepad" or entree.Position.Magnitude > BRUIT) then
		signe()
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if Voix.niveau(player) > Voix.SEUIL then
			signe()
		end
	end
end)

return nil

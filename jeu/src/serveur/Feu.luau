-- Feu de camp : la question du moment, les votes des joueurs assis, et les guimauves. S'asseoir et se lever : serveur/Coins.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Feu = require(ReplicatedStorage.Commun.Feu)
local Buvettes = require(script.Parent.Buvettes)
local Noyau = require(script.Parent.Noyau)
local Sieges = require(script.Parent.Sieges)

-- Ce que les appareils montrent est dans les attributs du feu : celui qui arrive au milieu voit la même chose que les autres.
local foyer = Workspace.Carte.Coins.Feu
local assis: { [Player]: boolean } = {}

-- 1. La question. Une nouvelle remet les votes à zéro.
local recentes: { number } = {}
local posee = -math.huge

local function changer()
	local numero
	repeat
		numero = math.random(#Feu.QUESTIONS)
	until not table.find(recentes, numero)
	table.insert(recentes, numero)
	if #recentes > Feu.ECART then
		table.remove(recentes, 1)
	end
	posee = Workspace:GetServerTimeNow()
	for player in assis do
		player:SetAttribute("FeuVote", nil)
	end
	foyer:SetAttribute("FeuPour", 0)
	foyer:SetAttribute("FeuFin", posee + Feu.DUREE)
	foyer:SetAttribute("FeuQuestion", numero) -- en dernier : un appareil qui la reçoit a déjà tout le reste
end

local function compter()
	local nombre, pour = 0, 0
	for player in assis do
		nombre += 1
		pour += if player:GetAttribute("FeuVote") then 1 else 0
	end
	foyer:SetAttribute("FeuAssis", nombre)
	foyer:SetAttribute("FeuPour", pour)
	local age = Workspace:GetServerTimeNow() - posee
	if age >= Feu.DUREE or (age >= Feu.PAUSE and nombre > 0 and pour >= Feu.majorite(nombre)) then
		changer()
	end
end

-- 2. La guimauve : pendant qu'elle grille, le bâton est tendu vers les flammes. Ensuite, c'est une gourmandise comme les autres.
local GUIMAUVE = 5 -- dans commun/Buvettes.luau
local TENDU = CFrame.new(0, -1.6, 0) * CFrame.Angles(math.rad(98), 0, 0) -- la main tient le bout du bâton, qui descend un peu
type Cuisson = { objet: Tool, debut: number }
local cuissons: { [Player]: Cuisson } = {}

-- « t » : combien de secondes elle est restée au-dessus du feu.
local function retirer(player: Player, t: number)
	local objet: any = cuissons[player].objet
	cuissons[player] = nil
	player:SetAttribute("FeuGrille", nil)
	if not objet.Parent then
		return -- il vient de mourir : elle a déjà disparu
	end
	objet:SetAttribute("FeuGrille", nil)
	objet.Grip = CFrame.new()
	objet.Guimauve__Var.Color = Feu.couleur(t)
	objet.Guimauve__BraiseN:Destroy() -- elle ne brûle plus
	objet:SetAttribute("Morceaux", #objet:GetChildren()) -- offerte, l'appareil du voisin attend ce nombre-là
	local cuisson = Feu.cuisson(t)
	Noyau.notifier(player, cuisson.texte)
	Noyau.dire(nil, "FeuGuimauve", player, cuisson.nom)
end

Noyau.ecouter("FeuGriller", function(player)
	if not assis[player] or player:GetAttribute("BuvettePlat") then
		return
	elseif Noyau.tropVite(player, "FeuGriller", Feu.ENTRE_GUIMAUVES) then
		Noyau.notifier(player, "Laisse le feu reprendre des forces, encore quelques secondes.", true)
		return
	end
	local debut = Workspace:GetServerTimeNow()
	player:SetAttribute("FeuGrille", debut) -- avant de la recevoir : son écran ne propose pas de la manger
	local objet: any = Buvettes.servir(player, GUIMAUVE, false, Vector3.zero, 0) -- servie depuis longtemps : elle est tout de suite dans la main
	objet.Grip = TENDU
	objet.Guimauve__BraiseN.Transparency = 1 -- chaque appareil l'allume quand elle prend feu
	objet:SetAttribute("FeuGrille", debut)
	local cuisson = { objet = objet, debut = debut }
	cuissons[player] = cuisson
	task.wait(Feu.CUISSON)
	if cuissons[player] == cuisson then
		retirer(player, Feu.CUISSON)
	end
end)

Noyau.ecouter("FeuRetirer", function(player, heure)
	if cuissons[player] then
		retirer(player, (Noyau.heure(heure) or Workspace:GetServerTimeNow()) - cuissons[player].debut)
	end
end)

-- 3. Qui est assis. Relu en entier à chaque fois : peu importe si Roblox annonce le nouveau coussin avant l'ancien.
local sieges: { Seat } = {}
local function relever()
	local avant = assis
	assis = {}
	for _, siege in sieges do
		local player = Sieges.joueur(siege)
		if player then
			assis[player] = true
			player:SetAttribute("FeuPlace", true)
		end
	end
	for player in avant do
		if not assis[player] then -- levé, mort ou parti
			player:SetAttribute("FeuPlace", nil)
			player:SetAttribute("FeuVote", nil)
			if cuissons[player] then
				cuissons[player] = nil
				player:SetAttribute("FeuGrille", nil)
				Buvettes.jeter(player)
			end
		end
	end
	compter()
end
for _, siege in foyer:GetDescendants() do
	if siege:IsA("Seat") then
		table.insert(sieges, siege)
		siege:GetPropertyChangedSignal("Occupant"):Connect(relever)
	end
end

-- Le numéro de la question vient avec le vote : parti juste avant qu'elle change, il ne compte pas pour la suivante.
Noyau.ecouter("FeuAutre", function(player, question, oui)
	if assis[player] and question == foyer:GetAttribute("FeuQuestion") then
		player:SetAttribute("FeuVote", if oui == true then true else nil)
		compter()
	end
end)

task.spawn(function()
	while true do
		relever()
		task.wait(0.5)
	end
end)

return nil

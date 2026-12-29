-- Grande roue gratuite : on choisit avec qui monter, la roue s'arrête en haut, une question aide à se parler.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Noyau = require(script.Parent.Noyau)
local Roue = require(ReplicatedStorage.Commun.Roue)
local Sieges = require(script.Parent.Sieges)
local roue = Workspace.Carte.Attractions.GrandeRoue

type Cabine = {
	modele: Instance,
	sieges: { Seat },
	mode: string, -- le choix de ses passagers : « amis » ou « rencontre ». Ne compte plus dès qu'elle est vide
	question: number, -- quand sa question a changé
}
local cabines: { Cabine } = {}
for n = 1, Roue.CABINES do
	local modele = roue.Cabines["Cabine" .. n]
	table.insert(cabines, { modele = modele, sieges = Sieges.preparer(modele, roue.Quai), mode = "", question = 0 })
end

local function passagers(cabine: Cabine): { Player }
	local liste = {}
	for _, siege in cabine.sieges do
		local player = Sieges.joueur(siege)
		if player then
			table.insert(liste, player)
		end
	end
	return liste
end

-- 1. La rotation. L'horaire du prochain arrêt tient dans un attribut : chaque appareil en tire l'angle lui-même.
local horaire = Roue.lire(nil)
task.spawn(function()
	while true do
		local occupees = {}
		for n, cabine in cabines do
			occupees[n] = #passagers(cabine) > 0
		end
		local suivant = Roue.suivant(horaire, Workspace:GetServerTimeNow(), occupees)
		if suivant then
			horaire = suivant
			roue:SetAttribute("Horaire", Roue.ecrire(horaire))
		end
		task.wait(0.25)
	end
end)

-- 2. La question : la même pour toute la cabine.
local function changerQuestion(cabine: Cabine)
	local n = #Roue.QUESTIONS
	cabine.question = os.clock()
	cabine.modele:SetAttribute("Question", (cabine.modele:GetAttribute("Question") or math.random(n)) % n + 1)
end
Noyau.ecouter("RoueQuestion", function(player)
	for _, cabine in cabines do
		if table.find(passagers(cabine), player) and os.clock() - cabine.question >= Roue.DELAI_QUESTION then
			changerQuestion(cabine)
		end
	end
end)

-- 3. Monter. Le quai demande d'abord avec qui.
local invite = roue.Quai:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
invite.Triggered:Connect(function(player)
	if Noyau.pret(player) then
		Noyau.dire(player, "RoueChoisir")
	end
end)

local function peutMonter(player: Player): boolean
	if not Noyau.pret(player) then
		return false
	elseif not Noyau.pres(player, roue.Quai.Position, Roue.DISTANCE_QUAI) then
		Noyau.notifier(player, "Rapproche-toi du quai pour monter.")
		return false
	end
	return true
end

-- Ses amis parmi ceux qui ont choisi « Avec mes amis », et vrai si Roblox n'a pas su répondre pour l'un d'eux.
-- Les questions partent toutes en même temps : l'une après l'autre, ce serait long. Roblox garde lui-même les réponses.
local function sesAmis(player: Player): ({ [Player]: boolean }, boolean)
	local amis: { [Player]: boolean }, attendues, panne = {}, 0, false
	local limite = os.clock() + 3
	repeat -- un ami a pu s'asseoir pendant l'attente : on redemande pour les nouveaux
		local nouveaux = false
		for _, cabine in cabines do
			for _, autre in if cabine.mode == "amis" then passagers(cabine) else {} do
				if amis[autre] ~= nil then
					continue
				end
				amis[autre] = false
				nouveaux = true
				attendues += 1
				task.spawn(function()
					local ok, reponse = pcall(player.IsFriendsWithAsync, player, autre.UserId)
					amis[autre] = ok and reponse
					panne = panne or not ok
					attendues -= 1
				end)
			end
		end
		while attendues > 0 and os.clock() < limite do
			task.wait()
		end
	until not nouveaux or attendues > 0
	return amis, panne or attendues > 0
end

-- La place qui convient le mieux : d'abord avec du monde, sinon dans une cabine vide, et toujours au plus près du quai.
local function trouver(player: Player, mode: string, amis: { [Player]: boolean }): (Cabine?, Seat?)
	local angle = Roue.angle(horaire, Workspace:GetServerTimeNow())
	local choisie: Cabine?, place: Seat?, mieux = nil, nil, math.huge
	for n, cabine in cabines do
		local dedans = passagers(cabine)
		local vide, connu = #dedans == 0, false
		for _, autre in dedans do
			connu = connu or amis[autre] == true
		end
		local siege = Sieges.libre(player, cabine.sieges)
		local note = Roue.hauteur(n, angle) + (if vide then 10 else 0)
		if siege and note < mieux and (vide or (cabine.mode == mode and (mode == "rencontre" or connu))) then
			choisie, place, mieux = cabine, siege, note
		end
	end
	return choisie, place
end

Noyau.ecouter("RoueChoix", function(player, mode)
	if (mode ~= "amis" and mode ~= "rencontre") or Noyau.tropVite(player, "RoueChoix", 0.5) or not peutMonter(player) then
		return
	end
	local amis, panne = {}, false
	if mode == "amis" then
		amis, panne = sesAmis(player)
		if not player.Parent or not peutMonter(player) then
			return -- pendant la réponse de Roblox, il est parti, mort ou déjà monté
		end
	end
	local cabine, siege = trouver(player, mode, amis)
	if not cabine or not siege then
		Noyau.notifier(
			player,
			if mode == "rencontre"
				then "C'est complet, reviens dans un instant !"
				else "Plus de cabine libre pour toi et tes amis. Attends un peu, ou choisis « Rencontrer quelqu'un »."
		)
		return
	end
	if #passagers(cabine) == 0 then
		cabine.mode = mode
	end
	changerQuestion(cabine) -- avant de s'asseoir : le nouveau ne voit pas passer l'ancienne
	if not Sieges.asseoir(player, siege) then
		return
	end
	-- On présente tout le monde.
	local noms = {}
	for _, autre in passagers(cabine) do
		if autre ~= player then
			table.insert(noms, autre.DisplayName)
			Noyau.notifier(autre, `{player.DisplayName} monte avec toi. Dis-lui bonjour !`)
		end
	end
	local dernier = table.remove(noms)
	Noyau.notifier(
		player,
		if dernier
			then `Tu montes avec {if #noms > 0 then table.concat(noms, ", ") .. " et " else ""}{dernier}. Dis bonjour !`
			elseif panne then "Roblox ne trouve pas tes amis pour l'instant. Bon voyage quand même !"
			elseif mode == "amis" then "Cabine réservée : dis à tes amis de choisir « Avec mes amis » !"
			else "Personne pour l'instant, mais on peut te rejoindre à tout moment !",
		true
	)
end)

return nil

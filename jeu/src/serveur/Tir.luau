-- Stand de tir : une partie payante par ligne, gagnée à l'adresse.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Noyau = require(script.Parent.Noyau)
local racine = Noyau.racine

local ETEINTE = Color3.fromRGB(70, 60, 110)
local ALLUMEE = Color3.fromRGB(255, 47, 146)
local DOREE = Color3.fromRGB(255, 225, 77)

local function laser(player: Player, cible: BasePart)
	local depart = racine(player)
	if not depart then
		return
	end
	local a, b = depart.Position + Vector3.new(0, 1, 0), cible.Position
	local trait = Instance.new("Part")
	trait.Anchored = true
	trait.CanCollide = false
	trait.CanQuery = false
	trait.CanTouch = false
	trait.Material = Enum.Material.Neon
	trait.Color = Color3.fromRGB(33, 212, 253)
	trait.Size = Vector3.new(0.15, 0.15, (b - a).Magnitude)
	trait.CFrame = CFrame.lookAt(a:Lerp(b, 0.5), b)
	trait.Parent = Workspace
	task.delay(0.1, trait.Destroy, trait)
end

for _, ligne in Workspace.Carte.StandTir.Lignes:GetChildren() do
	local sol = ligne.Sol :: BasePart
	local invite = sol:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
	local cibles = ligne.Cibles:GetChildren()
	local tireur: Player? = nil
	local active: Instance? = nil
	local touchee = false

	for _, cible in cibles do
		local detecteur = cible:FindFirstChildOfClass("ClickDetector") :: ClickDetector
		detecteur.MouseClick:Connect(function(player)
			if player == tireur and cible == active and not touchee then
				touchee = true
				laser(player, cible.Disque)
			end
		end)
	end

	local function present(player: Player): boolean
		local corps = racine(player)
		return player.Parent ~= nil and corps ~= nil and (corps.Position - sol.Position).Magnitude < 10
	end

	invite.Triggered:Connect(function(player)
		if tireur or not Noyau.libre(player) or not Noyau.payer(player, Config.PRIX_TIR) then
			return
		end
		tireur = player
		invite.Enabled = false
		local score, numero, precedente = 0, 0, 0
		player:SetAttribute("Score", 0)
		player:SetAttribute("FinTir", Workspace:GetServerTimeNow() + Config.DUREE_TIR)
		player:SetAttribute("Ligne", ligne.Name)
		local enCours = true
		local poste = Noyau.installer(player, "Tir", nil, function()
			enCours = false
		end)
		task.wait(0.6)

		local fin = os.clock() + Config.DUREE_TIR - 0.6
		while enCours and os.clock() < fin and present(player) do
			numero += 1
			local choix = math.random(#cibles)
			if choix == precedente then
				choix = choix % #cibles + 1
			end
			precedente = choix
			local cible = cibles[choix]
			local doree = numero % 5 == 0
			cible.Disque.Color = if doree then DOREE else ALLUMEE
			cible.Disque.Material = Enum.Material.Neon
			touchee, active = false, cible
			local limite = math.min(fin, os.clock() + math.max(0.9, 1.8 - numero * 0.04))
			while not touchee and os.clock() < limite do
				task.wait()
			end
			active = nil
			cible.Disque.Color = ETEINTE
			cible.Disque.Material = Enum.Material.SmoothPlastic
			if touchee then
				score += if doree then 2 else 1
				player:SetAttribute("Score", score)
			end
			task.wait(0.12)
		end

		tireur = nil
		if poste then
			poste.quitter()
		end
		local tickets = Config.tickets(score)
		Noyau.gagner(player, 0, tickets)
		Noyau.notifier(player, `Bien joué ! +{tickets} tickets.`)
		task.wait(1)
		invite.Enabled = true
	end)
end

return nil

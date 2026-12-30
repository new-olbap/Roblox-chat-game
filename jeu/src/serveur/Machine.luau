-- Machine à pince « Attrape-surprise » : quatre côtés, un joueur à chacun. Le lot est tiré et enregistré dès le paiement (voir Lots).
-- Ici, on joue la scène : choisir, viser, attraper, ouvrir. L'appareil n'apprend le lot qu'à l'ouverture.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Regles = require(ReplicatedStorage.Commun.Lots)
local Machine = require(ReplicatedStorage.Commun.Machine)
local Lots = require(script.Parent.Lots)
local Noyau = require(script.Parent.Noyau)
local Poses = require(script.Parent.Poses)

-- Les panneaux : la carte a gardé les chances et les prix du jour où elle a été fabriquée.
local textes = Machine.textes(Config)
for _, label in Workspace.Carte.Machine:GetDescendants() do
	if label:IsA("TextLabel") then
		label.Text = textes[label.Name] or label.Text
	end
end

-- Ce que chaque côté montre à tous : Joueur, Phase (« choix », « vise », « film », « lot »), Pince, et les heures Fin et Appui.
-- La boule ouverte : Couleur, Rarete, Lot.
type Partie = { cote: Model, phase: string, poste: Noyau.Poste? }
local parties: { [Player]: Partie } = {}
local muets: { [Player]: boolean } = {} -- ne veulent pas que leur lot mythique soit annoncé

local function montrer(cote: Model, etat: { [string]: any })
	for _, nom in { "Phase", "Pince", "Fin", "Appui", "Couleur", "Rarete", "Lot" } do
		cote:SetAttribute(nom, etat[nom])
	end
end

-- Passe à la phase suivante. « suite » arrive toute seule au bout de « delai » secondes, si le joueur n'a rien fait d'autre.
local function phase(player: Player, nom: string, delai: number, suite: (Player) -> ())
	local ancienne = parties[player]
	local p: Partie = { cote = ancienne.cote, poste = ancienne.poste, phase = nom }
	parties[player] = p -- une nouvelle table : les attentes d'avant ne comptent plus
	task.delay(delai, function()
		if parties[player] == p then
			suite(player)
		end
	end)
end

local function choisir(player: Player)
	montrer(parties[player].cote, { Phase = "choix" })
	phase(player, "choix", Machine.CHOIX, function()
		Noyau.quitter(player)
		Noyau.notifier(player, "Ta place est libérée. Reviens quand tu veux !")
	end)
end

local function ouvrir(player: Player)
	local cote = parties[player].cote
	local r = Lots.ouvrir(player)
	if not r then -- déjà ouverte par « Joueurs.arrive » (voir Lots) : son message est passé
		return Noyau.quitter(player)
	end
	local sorte = Regles.sorte(r.lot) :: Regles.Sorte
	cote:SetAttribute("Couleur", sorte.couleur)
	cote:SetAttribute("Rarete", sorte.rarete)
	cote:SetAttribute("Lot", Regles.nom(r.lot))
	cote:SetAttribute("Phase", "lot")
	local mythique = r.lot == "Secret" and not r.rendu
	Noyau.dire(player, "MachineLot", Lots.phrase(r), mythique)
	if mythique then -- annoncé à tous, sans dire ce que c'est, sauf si le gagnant refuse : ici seulement, car ici il voit la question
		muets[player] = nil
		task.delay(Machine.ANNONCE, function()
			for _, autre in if player.Parent and not muets[player] then Players:GetPlayers() else {} do
				Noyau.notifier(autre, `{player.DisplayName} vient de gagner le lot le plus rare de la machine !`)
			end
			muets[player] = nil
		end)
	end
	phase(player, "lot", Machine.GARDE, Noyau.quitter)
end

local function attraper(player: Player)
	local cote = parties[player].cote
	cote:SetAttribute("Appui", Workspace:GetServerTimeNow())
	cote:SetAttribute("Phase", "film")
	phase(player, "film", Machine.FILM.ouvre, ouvrir)
end

for _, cote in Workspace.Carte.Machine.Cotes:GetChildren() do
	local invite = cote.Sol:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
	invite.Triggered:Connect(function(player)
		if cote:GetAttribute("Joueur") then
			Noyau.notifier(player, "Cette place vient d'être prise.")
			return
		elseif not Noyau.pret(player) then
			return
		end
		local reste = Lots.ouvrir(player) -- il est parti sans attendre l'ouverture, et il revient déjà
		if reste then
			Noyau.notifier(player, Lots.phrase(reste))
		end
		cote:SetAttribute("Joueur", player.UserId) -- d'abord : son appareil cherche son côté dès qu'il est installé
		invite.Enabled = false
		parties[player] = { cote = cote, phase = "" }
		local relacher: (() -> ())? = nil
		local poste = Noyau.installer(player, "Machine", Noyau.debout(player, cote.Sol.CFrame * CFrame.new(0, cote.Sol.Size.Y / 2, 0)), function()
			parties[player] = nil
			if relacher then
				relacher()
			end
			cote:SetAttribute("Joueur", nil)
			montrer(cote, {})
			invite.Enabled = true
			-- Parti avant l'ouverture : le lot est à lui quand même. S'il a quitté le jeu, il le trouvera en revenant (voir Lots).
			task.delay(0.5, function()
				local r = player.Parent and Lots.ouvrir(player)
				if r then
					Noyau.notifier(player, Lots.phrase(r))
				end
			end)
		end)
		if poste then
			relacher = Poses.prendre(player, { LeftHand = cote.Levier.Pivot.Main, RightHand = cote.Rouge.Pivot.Main })
			choisir(player)
		else
			parties[player] = nil
			cote:SetAttribute("Joueur", nil)
			invite.Enabled = true
		end
	end)
end

Noyau.ecouter("MachinePayer", function(player, avec)
	local p = parties[player]
	if p and p.phase == "choix" and Lots.essayer(player, avec) then
		montrer(p.cote, { Phase = "vise", Pince = Vector3.new(table.unpack(Machine.REPOS)), Fin = Workspace:GetServerTimeNow() + Config.ESSAI.duree })
		phase(player, "vise", Config.ESSAI.duree + 0.5, attraper) -- pas d'appui : la pince descend là où elle est
	end
end)

local function placer(p: Partie, x: any, z: any)
	local bonX, bonZ = Machine.borner(x, z)
	if bonX and bonZ then
		p.cote:SetAttribute("Pince", Vector3.new(bonX, 0, bonZ))
	end
end
-- Pour les autres seulement : ils voient la pince bouger. Le lot, lui, est déjà tiré.
Noyau.ecouter("MachinePince", function(player, x, z)
	local p = parties[player]
	if p and p.phase == "vise" and not Noyau.tropVite(player, "pince", 0.1) then
		placer(p, x, z)
	end
end)
Noyau.ecouter("MachineAttraper", function(player, x, z)
	local p = parties[player]
	if p and p.phase == "vise" then
		placer(p, x, z)
		attraper(player)
	end
end)
Noyau.ecouter("MachinePasser", function(player)
	local p = parties[player]
	if p and (p.phase == "vise" or p.phase == "film") then
		p.cote:SetAttribute("Appui", Workspace:GetServerTimeNow() - Machine.FILM.ouvre)
		ouvrir(player)
	end
end)
Noyau.ecouter("MachineEncore", function(player)
	local p = parties[player]
	if p and p.phase == "lot" then
		choisir(player)
	end
end)
Noyau.ecouter("MachineTaire", function(player)
	muets[player] = true
end)

return nil

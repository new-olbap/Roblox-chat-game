-- Traînées de pas et auras des joueurs proches. Chaque appareil dessine les siennes d'après l'attribut du joueur : rien d'autre ne passe par le réseau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Anim = require(script.Parent.Anim)
local player = Players.LocalPlayer
local modeles = Workspace.Carte.Parures
local TOUR = Anim.TOUR

local PORTEE, AU_PLUS = 70, 12 -- studs, et joueurs dessinés en même temps : les plus proches
local PAS, VIE, TRACES = 2.6, 1.6, 8 -- studs entre deux traces, vie d'une trace (secondes), traces par joueur
local GROSSEUR = 1.5 -- taille d'une trace, comparée à son modèle
local LOIN = CFrame.new(0, -80, 0) -- sous le sol : plus rapide que de rendre transparent

-- Une trace : sa hauteur au départ et à la fin, son écart de chaque côté, ses tours sur elle-même, sa transparence.
local ALLURES: { [string]: { de: number, a: number, ecart: number, tours: number, trans: number? } } = {
	Etoiles = { de = 0.3, a = 1.4, ecart = 0.5, tours = 0.5 },
	Bulles = { de = 0.3, a = 2.4, ecart = 0.7, tours = 0, trans = 0.45 },
	Petales = { de = 1.6, a = 0.1, ecart = 0.7, tours = 0.7 },
	Confettis = { de = 1.9, a = 0.1, ecart = 0.8, tours = 1.5 },
	Lucioles = { de = 0.5, a = 1.5, ecart = 0.9, tours = 0 },
	Nuages = { de = 0.25, a = 0.5, ecart = 0.35, tours = 0, trans = 0.2 },
}

type Trace = { groupe: Anim.Groupe, ne: number, place: Vector3, tour: number, taille: number }
type Dessin = {
	dossier: Folder,
	aura: string?,
	trainee: string?,
	ronde: Anim.Groupe?,
	traces: { Trace },
	suivante: number,
	dernier: Vector3?, -- où la dernière trace est tombée
}
local dessins: { [Player]: Dessin } = {}
local dossier = Instance.new("Folder")
dossier.Name = "Parures"
dossier.Parent = Workspace

-- Ce que porte ce joueur : « Lune » pour « Aura/Lune ». Sur son propre appareil, l'essai de la boutique passe devant.
local function porte(joueur: Player, sorte: string): string?
	local lot = (joueur == player and joueur:GetAttribute("Essai_" .. sorte)) or joueur:GetAttribute(sorte)
	local cle = type(lot) == "string" and lot:match("/(%w+)$")
	return if cle and modeles:FindFirstChild(sorte .. cle) then cle else nil
end

local function copier(nom: string, parent: Instance): Anim.Groupe
	local copie = (modeles :: any)[nom]:Clone()
	local pivot = copie.Pivot.CFrame
	copie.Pivot:Destroy()
	copie.Parent = parent
	return Anim.groupe(copie, pivot)
end

local function retirer(joueur: Player)
	local d = dessins[joueur]
	if d then
		dessins[joueur] = nil
		d.dossier:Destroy()
	end
end

local function dessiner(joueur: Player, aura: string?, trainee: string?)
	local d = dessins[joueur]
	if d and d.aura == aura and d.trainee == trainee then
		return
	end
	retirer(joueur)
	local rang = Instance.new("Folder")
	rang.Name, rang.Parent = joueur.Name, dossier
	local traces: { Trace } = {}
	if trainee then
		local couleurs = {}
		for _, m in Config.MODELES.Trainee do
			couleurs = if m.cle == trainee then m.couleurs else couleurs
		end
		for i = 1, TRACES do
			local groupe = copier("Trainee" .. trainee, rang)
			for _, p in groupe.pieces do
				if p.part.Color:ToHex():lower() == couleurs[1]:lower() then -- posée avec la première couleur
					p.part.Color = Color3.fromHex(couleurs[(i - 1) % #couleurs + 1])
					p.part.Transparency = ALLURES[trainee].trans or 0
				end
			end
			Anim.placer(groupe, LOIN)
			traces[i] = { groupe = groupe, ne = -math.huge, place = Vector3.zero, tour = 0, taille = 1 }
		end
	end
	dessins[joueur] = {
		dossier = rang,
		aura = aura,
		trainee = trainee,
		ronde = if aura then copier("Aura" .. aura, rang) else nil,
		traces = traces,
		suivante = 1,
	}
end

-- Deux fois par seconde : qui est assez près, et qu'est-ce qu'il porte ?
local function choisir()
	local foyer = (Workspace.CurrentCamera :: Camera).Focus.Position
	local proches = {}
	for _, joueur in Players:GetPlayers() do
		local corps = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local aura, trainee = porte(joueur, "Aura"), porte(joueur, "Trainee")
		local distance = if corps and (aura or trainee) then (corps.Position - foyer).Magnitude else math.huge
		if distance < PORTEE then
			table.insert(proches, { joueur = joueur, distance = distance, aura = aura, trainee = trainee })
		end
	end
	table.sort(proches, function(a, b)
		return a.distance < b.distance
	end)
	local vus = {}
	for i = 1, math.min(#proches, AU_PLUS) do
		local p = proches[i]
		vus[p.joueur] = true
		dessiner(p.joueur, p.aura, p.trainee)
	end
	for joueur in dessins do
		if not vus[joueur] then
			retirer(joueur)
		end
	end
end

local function laisserUneTrace(d: Dessin, pied: Vector3, maintenant: number)
	local trace = d.traces[d.suivante]
	d.suivante = d.suivante % TRACES + 1
	local ecart = ALLURES[d.trainee :: string].ecart
	trace.ne = maintenant
	trace.place = pied + Vector3.new((math.random() - 0.5) * 2 * ecart, 0, (math.random() - 0.5) * 2 * ecart)
	trace.tour = math.random() * TOUR
end

local choisiA = 0
Anim.ajouter(Vector3.zero, function(maintenant, simple)
	if maintenant - choisiA >= 0.5 then
		choisiA = maintenant
		choisir()
	end
	for joueur, d in dessins do
		local perso = joueur.Character
		local corps = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
		if not corps or not humanoid then
			retirer(joueur)
			continue
		end
		local pied = corps.Position - Vector3.new(0, corps.Size.Y / 2 + humanoid.HipHeight, 0)
		local debout = humanoid.Health > 0 and not humanoid.Sit and joueur:GetAttribute("Activite") == nil
		if d.ronde then
			local flotte = if simple then 0 else math.sin(maintenant * 1.6) * 0.07
			local tour = if simple then 0 else (maintenant % 14) / 14 * TOUR
			Anim.placer(d.ronde, if debout then CFrame.new(pied + Vector3.new(0, 0.32 + flotte, 0)) * CFrame.Angles(0, tour, 0) else LOIN)
		end
		if d.trainee then
			local fait = if d.dernier then (pied - d.dernier).Magnitude else math.huge
			if fait > PAS then
				if fait < 12 and debout then -- plus loin d'un coup : il a été déplacé, il n'a pas marché
					laisserUneTrace(d, pied, maintenant)
				end
				d.dernier = pied
			end
			local allure = ALLURES[d.trainee]
			for _, trace in d.traces do
				local t = (maintenant - trace.ne) / VIE
				-- Elle naît et disparaît en changeant de taille, par paliers : changer la taille à chaque image coûterait cher.
				local taille = if t >= 1 then 0 else math.ceil(math.min(t / 0.12, (1 - t) / 0.35, 1) * 5) / 5
				if taille > 0 then
					local y = allure.de + (allure.a - allure.de) * (if simple then 0 else t)
					local cadre = CFrame.new(trace.place + Vector3.new(0, y, 0)) * CFrame.Angles(0, trace.tour + (if simple then 0 else t * allure.tours * TOUR), 0)
					Anim.placer(trace.groupe, cadre, if taille ~= trace.taille then taille * GROSSEUR else nil)
				elseif trace.taille > 0 then
					Anim.placer(trace.groupe, LOIN)
				end
				trace.taille = taille
			end
		end
	end
end, { portee = math.huge })

return nil

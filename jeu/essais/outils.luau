-- Outils partagés par les essais : un faux Roblox tout neuf, et de quoi regarder ce que voit chaque joueur.
local rbx = require("@lune/roblox")
local creerSim = require("../simulateur")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local O = { fichier = "FeteForaine.rbxl" } :: any
local attendus = { "panne simulée" } -- une panne demandée par l'essai n'est pas une surprise
-- Un avertissement du jeu (warn, attente sans fin…) fait échouer l'essai en cours, sauf s'il contient un texte annoncé ici.
-- L'annonce vaut pour tout le fichier d'essais.
function O.attendre(texte: string)
	table.insert(attendus, texte)
end
-- options : { magasin = autre.magasin } pour un deuxième serveur qui lit les mêmes sauvegardes.
function O.nouveau(options: any): any
	local sim = creerSim(O.fichier, options)
	sim.attendus = attendus
	sim.demarrer()
	return sim
end
function O.carte(monde: any): any
	return monde.jeu.Workspace.Carte
end
function O.invite(sim: any, manege: string): any
	return O.carte(sim.serveur).Attractions[manege].Quai:FindFirstChildOfClass("ProximityPrompt")
end
-- Monte dans la grande roue : va au quai et appuie sur « Rencontrer quelqu'un » (par défaut) ou « Avec mes amis » (« amis »).
function O.monterRoue(sim: any, nom: string, choix: string?)
	local client, quai = sim.clientDe[nom], O.carte(sim.serveur).Attractions.GrandeRoue.Quai
	O.corps(client or sim.serveur, nom).CFrame = quai.CFrame + V(0, 4, 0)
	if client then
		sim.avancer(0.2)
	end
	sim.appuyer(nom, if choix == "amis" then quai.Amis else quai.Rencontre)
	sim.avancer(0.55)
end
-- Une partie déjà commencée : ni tickets de bienvenue ni première partie de tir offerte. Le reste vient de « d ».
function O.garde(sim: any, id: number, d: any)
	local garde = { bienvenue = true, tirOffert = true, pieces = 40, tickets = 0, porte = {} } :: any
	for cle, valeur in d or {} do
		garde[cle] = valeur
	end
	sim.magasin.Joueurs_v1 = sim.magasin.Joueurs_v1 or {}
	sim.magasin.Joueurs_v1["j_" .. id] = garde
end
-- De grandes ailes, comme on en achète dans la boutique de Roblox.
function O.ailes(sim: any, nom: string): any
	local ailes
	sim.serveur.jouer(function(env)
		ailes = env.Instance.new("Accessory")
		local poignee, plume, attache, soudure = env.Instance.new("Part"), env.Instance.new("Part"), env.Instance.new("Attachment"), env.Instance.new("Weld")
		ailes.Name, ailes.AccessoryType, poignee.Name, attache.Name = "Ailes", rbx.Enum.AccessoryType.Back, "Handle", "BodyBackAttachment"
		poignee.Size, plume.Size = V(0.2, 0.2, 0.2), V(8, 3, 0.2)
		soudure.Part0, soudure.Part1 = poignee, plume
		attache.Parent, soudure.Parent, poignee.Parent, plume.Parent = poignee, plume, ailes, ailes
	end)
	sim.serveur.parCle["humanoid:" .. nom]:AddAccessory(ailes)
	return ailes
end
-- Un message envoyé au serveur sans passer par l'écran : un joueur sans appareil, ou un tricheur.
function O.envoyer(sim: any, nom: string, ...: any)
	sim.serveur.tirer(sim.serveur.jeu.ReplicatedStorage.Reseau.Action, "OnServerEvent", sim.serveur.parCle["joueur:" .. nom], ...)
end
-- Tout le monde touche à sa manette : personne ne devient absent au milieu d'un long essai.
function O.actifs(sim: any)
	for _, joueur in sim.serveur.jeu:GetService("Players"):GetPlayers() do
		O.envoyer(sim, joueur.Name, "Actif")
	end
end
-- Le dernier message reçu par ce joueur.
function O.dernierMessage(sim: any, nom: string): string
	for i = #sim.messages, 1, -1 do
		if sim.messages[i].joueur == nom then
			return sim.messages[i].texte
		end
	end
	return ""
end
function O.corps(monde: any, nom: string): any
	return monde.parCle["perso:" .. nom].HumanoidRootPart
end
function O.siegeDe(monde: any, nom: string): any
	return monde.assisSur[monde.parCle["humanoid:" .. nom]]
end
-- Fait marcher le joueur tout droit jusqu'à ce point, à la vitesse de son personnage. Faux s'il reste bloqué (assis, ancré, mort).
function O.marcher(sim: any, nom: string, position: any): boolean
	local monde = sim.clientDe[nom] or sim.serveur
	local humanoid, arrive = monde.parCle["humanoid:" .. nom], nil
	local lien = humanoid.MoveToFinished:Connect(function(ok)
		arrive = ok
	end)
	repeat -- Roblox abandonne au bout de 8 s : on relance tant que le joueur avance
		local depuis, limite = O.corps(monde, nom).Position, sim.heure + 9
		arrive = nil
		humanoid:MoveTo(position)
		while arrive == nil and sim.heure < limite do
			sim.avancer(sim.pas)
		end
	until arrive or humanoid.Parent == nil or (O.corps(monde, nom).Position - depuis).Magnitude < 1
	lien:Disconnect()
	return arrive == true
end
function O.donner(sim: any, nom: string, attribut: string): any
	return sim.serveur.parCle["joueur:" .. nom]:GetAttribute(attribut)
end
-- Range un objet sous son texte, et sous ce texte d'une seule ligne. Les étiquettes d'un bouton portent aussi son mot : c'est lui qu'on veut.
local function noter(textes: { [string]: any }, objet: any)
	for _, texte in { objet.Text, (objet.Text:gsub("%s+", " ")) } do
		local avant = textes[texte]
		if objet:IsA("TextButton") or not (avant and avant:IsA("TextButton")) then
			textes[texte] = objet
		end
	end
end
function O.menu(client: any): { [string]: any }
	local t = {}
	for _, objet in client.joueur.PlayerGui.Fete:GetDescendants() do
		if objet:IsA("TextButton") or objet:IsA("TextLabel") then
			noter(t, objet)
		end
	end
	return t
end
function O.visible(objet: any): boolean -- lui et tous ses parents, sur l'écran du joueur
	return objet[1].monde.cachePar(objet) == nil
end
-- La fenêtre ouverte et ses textes visibles : local cadre, textes = O.fenetre(ana). nil si aucune n'est ouverte.
function O.fenetre(client: any): (any, { [string]: any }?)
	for _, cadre in client.joueur.PlayerGui.Fete:GetChildren() do
		if cadre:FindFirstChildOfClass("ScrollingFrame") and O.visible(cadre) then
			local textes = {}
			for _, objet in cadre:GetDescendants() do
				if (objet:IsA("TextButton") or objet:IsA("TextLabel") or objet:IsA("TextBox")) and O.visible(objet) then
					noter(textes, objet)
				end
			end
			return cadre, textes
		end
	end
	return nil
end
-- Le bouton visible qui porte ce texte, ou à défaut qui le contient : sim.toucher("Ana", O.bouton(ana, "Réglages")). nil s'il n'y en a pas.
function O.bouton(client: any, texte: string): any
	local contient = nil
	for _, objet in client.joueur.PlayerGui:GetDescendants() do
		if objet:IsA("TextButton") and O.visible(objet) then
			if objet.Text == texte then
				return objet
			end
			contient = contient or (objet.Text:find(texte, 1, true) and objet)
		end
	end
	return contient or nil
end
-- Le bouton de Roblox que ce joueur voit autour de lui : allumé, à portée, et dont le texte contient celui-ci. Le plus proche s'il y en a deux.
function O.prompt(client: any, texte: string): any
	local corps, trouve, distance = O.corps(client, client.joueur.Name), nil, math.huge
	for _, objet in client.jeu.Workspace:GetDescendants() do
		if objet:IsA("ProximityPrompt") and objet.Enabled and objet.ActionText:find(texte, 1, true) then
			local d = (objet.Parent.Position - corps.Position).Magnitude
			if d <= objet.MaxActivationDistance and d < distance then
				trouve, distance = objet, d
			end
		end
	end
	return trouve
end
-- Appuie sur ce qui porte ce texte : un bouton à l'écran ou, sinon, un bouton de Roblox (celui posé sur un joueur suit avec 0,2 s de retard).
function O.agir(sim: any, nom: string, texte: string)
	local client = sim.clientDe[nom]
	local bouton = O.bouton(client, texte)
	if bouton then
		sim.toucher(nom, bouton)
		return
	end
	if not O.prompt(client, texte) then
		sim.avancer(0.25)
	end
	sim.appuyer(nom, assert(O.prompt(client, texte), `{nom} ne voit pas de bouton « {texte} »`))
end
function O.emissions(sim: any, client: any): { any }
	local t = {}
	for _, e in sim.emissions do
		if e.monde == client then
			table.insert(t, e)
		end
	end
	return t
end
function O.luminance(c: any): number
	return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
end

return O

-- Duel au stand de tir, vu sur le téléphone d'Ana : ce que vaut chaque cible, le compte à rebours et les premiers tirs, le plein rythme, puis la fin.
local rbx = require("@lune/roblox")
local Tir = require("../src/commun/Tir") :: any
local V, V2, Enum = rbx.Vector3.new, rbx.Vector2.new, rbx.Enum
local depart: number, tireurs: { () -> () }

-- Un tireur qui joue tout seul : il touche chaque cible du doigt « reaction » secondes après son lever, sauf les pièges.
-- Rend la fonction à appeler à chaque image, et la liste des cibles annoncées. Sert aussi aux essais.
local function tireur(sim: any, nom: string, reaction: number, choix: ((lever: any) -> boolean)?): (() -> (), { any })
	local client = sim.clientDe[nom]
	local ligne: any
	for _, l in client.jeu.Workspace.Carte.StandTir.Lignes:GetChildren() do
		ligne = if l:GetAttribute("Tireur") == client.joueur.UserId then l else ligne
	end
	local levers: { any } = {}
	client.jeu:GetService("ReplicatedStorage").Reseau.Evenement.OnClientEvent:Connect(function(quoi, noms, cible, place, heure, duree, glisse)
		if quoi == "TirLever" and table.find(noms, ligne.Name) then
			table.insert(levers, { cible = cible, place = place, heure = heure, duree = duree, glisse = glisse })
		end
	end)
	return function()
		for _, l in levers do
			if not l.vue and sim.heure >= l.heure + reaction then
				l.vue = true
				if if choix then choix(l) else l.cible ~= 6 then
					local k = math.clamp((sim.heure - l.heure) / l.duree, 0, 1)
					local x, y = Tir.place(l.place)
					local p = client.camera:WorldToScreenPoint(ligne.Centre.CFrame * V(x + l.glisse * k * k * (3 - 2 * k), y + Tir.CENTRE, Tir.FOND))
					l.tire = sim.heure
					sim.entree(nom, { UserInputType = if client.materiel == "Touch" then Enum.UserInputType.Touch else Enum.UserInputType.MouseButton1, Position = V2(p.X, p.Y) })
				end
			end
		end
	end,
		levers
end

local function jusqua(sim: any, heure: number)
	sim.avancer(heure - sim.heure, function()
		for _, f in tireurs do
			f()
		end
	end)
end

return {
	tireur = tireur,
	jusqua = jusqua,
	depart = function(): number
		return depart
	end,
	images = 260,
	ips = 20,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		local lignes = O.carte(sim.serveur).StandTir.Lignes
		tireurs = {}
		for i, nom in { "Ana", "Ben" } do
			local client = sim.arriver(nom)
			sim.avancer(0.5)
			O.corps(client, nom).CFrame = lignes["Ligne" .. i + 1].Sol.CFrame + V(0, 3, 0)
		end
		sim.avancer(0.2)
		for i, nom in { "Ana", "Ben" } do -- tous les deux au stand avant le premier appui : on attend le deuxième
			sim.appuyer(nom, lignes["Ligne" .. i + 1].Sol:FindFirstChildOfClass("ProximityPrompt"))
			table.insert(tireurs, (tireur(sim, nom, if i == 1 then 0.45 else 0.75)))
		end
		depart = lignes.Ligne2:GetAttribute("Depart")
		jusqua(sim, depart - 3.6)
		return "Ana"
	end,
	chaque = function(sim, _, n)
		if n == 121 then
			jusqua(sim, depart + 27)
		elseif n == 191 then
			jusqua(sim, depart + 44.2)
		end
		for _, f in tireurs do
			f()
		end
	end,
}

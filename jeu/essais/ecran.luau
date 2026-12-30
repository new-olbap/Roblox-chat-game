-- Ce que ecran.luau retient de l'écran d'un joueur, sur des objets dont on connaît la réponse. Le dessin a ses essais dans ecran.mjs.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Ecran = require("../ecran")
local V = rbx.Vector3.new

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
local function creer(client: any, classe: string, proprietes: { [string]: any }, enfants: { any }?): any
	local objet = if client.env then client.env.Instance.new(classe) else client.emballer(rbx.Instance.new(classe))
	for nom, valeur in proprietes do
		objet[nom] = valeur
	end
	for _, enfant in enfants or {} do
		enfant.Parent = objet
	end
	return objet
end
local function noms(arbre: any): string
	local t = { arbre.n }
	for _, enfant in arbre.e or {} do
		table.insert(t, noms(enfant))
	end
	return table.concat(t, " ")
end

essai("aperçu de l'écran : seulement ce qui est visible, et chaque objet à son rang", function()
	local ana = O.nouveau().arriver("Ana")
	local corps, joueur = O.corps(ana, "Ana"), ana.joueur.PlayerGui
	joueur:ClearAllChildren()
	for _, objet in ana.jeu.Workspace:GetDescendants() do
		if objet:IsA("BillboardGui") then
			objet:Destroy() -- ceux de la carte : les soldes de la machine, la question du feu
		end
	end
	creer(ana, "ScreenGui", { Name = "Jeu", Parent = joueur }, {
		creer(ana, "Frame", { Name = "Ouverte" }, { creer(ana, "TextLabel", { Name = "Titre", Font = rbx.Enum.Font.FredokaOne }), creer(ana, "Sound", {}) }),
		creer(ana, "Frame", { Name = "Fermee", Visible = false }, { creer(ana, "TextLabel", {}) }),
	})
	creer(ana, "ScreenGui", { Enabled = false, Parent = joueur }, { creer(ana, "Frame", {}) })
	creer(ana, "BillboardGui", { Name = "Bulle", StudsOffsetWorldSpace = V(0, 3, 0), Parent = corps }, { creer(ana, "TextLabel", { Name = "Mot" }) })

	local arbre, objets = Ecran.interface(ana)
	assert(noms(arbre) == "PlayerGui Jeu Ouverte Titre Bulle Mot", noms(arbre))
	local rangs = {}
	for i, objet in objets do
		rangs[i] = objet.Name
	end
	assert(table.concat(rangs, " ") == noms(arbre), "les tailles calculées iraient au mauvais objet")
	assert(arbre.e[1].e[1].e[1].p.FontFace.famille == "FredokaOne", "l'ancienne propriété Font compte aussi")
	assert((V(table.unpack(arbre.e[2].monde)) - corps.Position - V(0, 3, 0)).Magnitude < 1e-3, "la bulle est au-dessus du joueur")
	return nil
end)

essai("aperçu de l'écran : un écran du décor a la taille de sa face", function()
	local ana = O.nouveau().arriver("Ana")
	local reglages = { Face = rbx.Enum.NormalId.Right, SizingMode = rbx.Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50 }
	creer(ana, "Part", { Name = "Essai", Size = V(4, 2, 1), Parent = ana.jeu.Workspace }, { creer(ana, "SurfaceGui", reglages, { creer(ana, "Frame", {}) }) })
	for _, s in Ecran.surfaces(ana) do
		if s.piece.Name == "Essai" then
			assert(s.face == "Right" and s.largeurPx == 50 and s.hauteurPx == 100, `{s.largeurPx} x {s.hauteurPx}`)
			return nil
		end
	end
	error("écran oublié")
end)

return essais

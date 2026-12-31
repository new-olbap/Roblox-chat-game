-- Fabrique FeteForaine.rbxl (carte + scripts), ../blender/poses.json (où vont les modèles, les chemins et les haies) et apercu.json (les formes visibles).
-- La carte est dans jeu/carte, un fichier par lieu. Pour ajouter un objet, lis le début de carte/outils.luau.
local fs, serde, rbx = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local O = require("./carte/outils")
local creer, jeu = O.creer, O.jeu
local workspace = jeu:GetService("Workspace")

-- 1. La carte. L'ordre des lieux est celui des objets dans le fichier.
local LIEUX = { "Sol", "Nature", "Promenade", "Colline", "Etang", "Labyrinthe", "Megaphone", "Place", "Entree", "GrandeRoue", "Carrousel", "StandTir", "Machine", "Debat", "Buvettes", "Coins", "Feu", "Photomaton", "Talents", "Ambiance", "Parures" }
local controles = {}
for _, nom in LIEUX do
	local controle = require("./carte/" .. nom)
	if type(controle) == "function" then -- un lieu sans contrôle rend nil, que Lune change en « true »
		table.insert(controles, controle)
	end
end
workspace.StreamingEnabled = false
workspace.SignalBehavior = rbx.Enum.SignalBehavior.Immediate -- l'ordre des événements des essais ; Roblox changera un jour son réglage par défaut
workspace.PlayerCharacterDestroyBehavior = rbx.Enum.PlayerCharacterDestroyBehavior.Enabled -- un joueur parti est effacé de la mémoire ; Roblox en fait la règle pour tous les jeux
jeu:GetService("StarterPlayer").CharacterUseJumpPower = true
jeu:GetService("StarterGui").ScreenOrientation = rbx.Enum.ScreenOrientation.LandscapeSensor
jeu:GetService("TextChatService").ChatVersion = rbx.Enum.ChatVersion.TextChatService -- sans cette ligne, un fichier fait hors de Studio garde l'ancien chat, qui ne marche plus
-- Voix : le nouveau système de son de Roblox, le seul qui donne le volume d'une voix et laisse changer sa portée (mégaphone).
-- « Legacy » : la voix s'entend de 7 à 80 studs, comme dans le vocal habituel.
local voix = jeu:GetService("VoiceChatService")
voix.UseAudioApi = rbx.Enum.AudioApiRollout.Enabled
voix.EnableDefaultVoice = true
voix.DefaultDistanceAttenuation = rbx.Enum.VoiceChatDistanceAttenuationType.Legacy
jeu:GetService("SoundService").CharacterSoundsUseNewApi = rbx.Enum.RolloutState.Disabled
local coffre = jeu:GetService("ServerStorage")
for _, accessoire in coffre.Accessoires:GetChildren() do -- les gourmandises à tenir : voir carte/Buvettes.luau
	O.pose(accessoire.Name, "", rbx.CFrame.new()) -- sans dossier : l'installateur le pose dans l'accessoire
end

-- 2. Les poses, pour Blender (json) et pour l'installateur (dans le jeu). Chaque modèle a sa case dans le .fbx, tous les 110 studs.
local origines, ordre = {}, {}
for _, p in O.poses do
	if not origines[p[1]] then
		origines[p[1]] = { (#ordre % 6) * 110, 0, (#ordre // 6) * 110 }
		table.insert(ordre, p[1])
	end
end
fs.writeFile("../blender/poses.json", serde.encode("json", { poses = O.poses, origines = origines, ordre = ordre, chemins = require("./carte/chemins"), labyrinthe = require("./carte/labyrinthe_plan") }))
local source = { "-- Généré par construire.luau\nreturn {\norigines = {" }
for _, nom in ordre do
	table.insert(source, `{nom}=\{{table.concat(origines[nom], ",")}},`)
end
table.insert(source, "},\nposes = {")
for _, p in O.poses do
	if p[2] ~= "" then
		local cadre = {}
		for i, x in p[3] do
			cadre[i] = string.format("%.5g", x)
		end
		table.insert(source, `\{"{p[1]}","{p[2]}",\{{table.concat(cadre, ",")}},"{p[4]}",{p[5]}},`)
	end
end
table.insert(source, "},\n}")
local installateur = creer("ModuleScript", coffre, { Name = "InstallerModeles", Source = fs.readFile("src/InstallerModeles.luau") })
creer("ModuleScript", installateur, { Name = "Poses", Source = table.concat(source, "\n") })

-- 3. Les scripts : chaque fichier de src/commun, src/planches, src/serveur et src/client devient un module.
local function modules(dossier: string, parent: any)
	local fichiers = fs.readDir("src/" .. dossier)
	table.sort(fichiers)
	for _, f in fichiers do
		creer("ModuleScript", parent, { Name = f:match("^(%w+)%.luau$"), Source = fs.readFile(`src/{dossier}/{f}`) })
	end
end
local partage = jeu:GetService("ReplicatedStorage")
modules("commun", creer("Folder", partage, { Name = "Commun" }))
modules("planches", creer("Folder", partage, { Name = "Planches" })) -- à part : Client.client.luau démarre chacun de ses modules
local reseau = creer("Folder", partage, { Name = "Reseau" })
for _, nom in { "Notif", "Action", "Evenement" } do
	creer("RemoteEvent", reseau, { Name = nom })
end
modules("serveur", creer("Script", jeu:GetService("ServerScriptService"), { Name = "Serveur", Source = fs.readFile("src/Serveur.server.luau") }))
local depart = creer("StarterPlayerScripts", jeu:GetService("StarterPlayer"), { Name = "StarterPlayerScripts" })
modules("client", creer("LocalScript", depart, { Name = "Client", Source = fs.readFile("src/Client.client.luau") }))
fs.writeFile("FeteForaine.rbxl", rbx.serializePlace(jeu))

-- 4. Contrôles, sur le fichier relu : ce que les scripts attendent, et les orientations, qui doivent survivre à l'enregistrement.
local relu = rbx.deserializePlace(fs.readFile("FeteForaine.rbxl"))
local carteRelue = relu:GetService("Workspace").Carte
for _, controle in controles do
	controle(carteRelue, relu)
end
local apres = carteRelue:GetDescendants()
for i, p in O.carte:GetDescendants() do
	if p:IsA("BasePart") then
		local x, y = { p.CFrame:GetComponents() }, { apres[i].CFrame:GetComponents() }
		for k = 1, 12 do
			assert(math.abs(x[k] - y[k]) < 1e-3, p:GetFullName())
		end
	end
end

-- 5. Les formes simples visibles, pour un aperçu sans Studio
local formes, sieges = {}, 0
for _, p in workspace:GetDescendants() do
	if p:IsA("Seat") then
		sieges += 1
	end
	if p:IsA("BasePart") and p.Transparency < 1 then
		local gui, lampe = p:FindFirstChild("Gui"), p:FindFirstChildOfClass("PointLight")
		local textes = if gui then {} else nil
		for _, l in if gui then gui:GetChildren() else {} do
			table.insert(textes, { l.Text, l.Position.X.Scale, l.Position.Y.Scale, l.Size.X.Scale, l.Size.Y.Scale, l.TextColor3:ToHex() })
		end
		table.insert(formes, {
			s = { p.Size.X, p.Size.Y, p.Size.Z },
			c = { p.CFrame:GetComponents() },
			k = p.Color:ToHex(),
			n = p.Material == rbx.Enum.Material.Neon,
			a = p.Transparency,
			f = if p:IsA("Part") then p.Shape.Name else "Block",
			t = textes,
			l = if lampe then { lampe.Color:ToHex(), lampe.Range, lampe.Brightness } else nil,
		})
	end
end
fs.writeFile("apercu.json", serde.encode("json", formes))
print("pièces visibles", #formes, "sièges", sieges, "OK")

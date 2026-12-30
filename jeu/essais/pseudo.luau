-- Pseudos : ce que le serveur accepte, ce qui est gardé, ce qui se dessine au-dessus des têtes, et la fenêtre « Mon pseudo ».
local rbx = require("@lune/roblox")
local O = require("./outils")
local creerSim = require("../simulateur")
local CFrame, V, Color3, Enum = rbx.CFrame, rbx.Vector3.new, rbx.Color3, rbx.Enum

O.attendre("Sauvegarde ratée") -- les pannes de ce fichier sont voulues
local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

local ANA = { id = 11 }
local ROUGE, BLEU, CREME = Color3.fromHex("FF5454"), Color3.fromHex("5395FF"), Color3.fromHex("FFF1D6")
local function commun(sim: any): any
	return sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Pseudo)
end
-- Le style publié, tel qu'un appareil le lit : « 3 FF5454 5395FF ».
local function publie(sim: any, nom: string, chez: string?): string
	local joueur = (if chez then sim.clientDe[chez] else sim.serveur).parCle["joueur:" .. nom]
	local police, couleur1, couleur2 = commun(sim).lire(joueur)
	return `{police} {couleur1:ToHex()}{if couleur2 then " " .. couleur2:ToHex() else ""}`
end
local DEFAUT = "9 FFF1D6"

essai("couleurs : une couleur trop sombre est éclaircie juste ce qu'il faut, sans changer de teinte", function()
	local P = commun(O.nouveau())
	assert(#P.POLICES == 12 and #P.COULEURS == 12, "12 polices et 12 couleurs")
	for i, c in P.COULEURS do
		assert(P.eclaircir(c) == c, `la couleur prête {i} se lit déjà`)
	end
	local pire = math.huge
	for t = 0, 35 do
		for _, s in { 0, 0.4, 1 } do
			for v = 0, 1, 0.1 do
				local avant = Color3.fromHSV(t / 36, s, v)
				local apres = P.eclaircir(avant)
				if P.clarte(avant) >= P.CLARTE then
					assert(apres == avant, "assez claire : elle ne change pas")
					continue
				end
				assert(math.abs(P.clarte(apres) - P.CLARTE) < 1e-4, "ni trop peu, ni trop")
				local teinte, gris = apres:ToHSV()
				local ecart = math.abs(teinte - t / 36)
				assert(v == 0 or gris < 0.01 or math.min(ecart, 1 - ecart) < 0.003, `la teinte {t} a bougé`)
				-- Contraste de lecture (WCAG) avec le contour sombre
				local function lineaire(x: number): number
					return if x <= 0.04045 then x / 12.92 else ((x + 0.055) / 1.055) ^ 2.4
				end
				local lumiere = 0.2126 * lineaire(apres.R) + 0.7152 * lineaire(apres.G) + 0.0722 * lineaire(apres.B)
				pire = math.min(pire, (lumiere + 0.05) / (0.0027 + 0.05))
			end
		end
	end
	assert(pire >= 4.5, `contraste le plus bas : {pire}`)
	return `contraste jamais sous {math.floor(pire * 10) / 10}`
end)

essai("serveur : une police ou une couleur qui n'existe pas est refusée", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	sim.arriver("Ana", ANA)
	sim.arriver("Ben")
	sim.avancer(1)
	assert(publie(sim, "Ana") == DEFAUT, "au départ, le style par défaut : " .. publie(sim, "Ana"))
	local nan = 0 / 0
	for i, faux in
		{
			{ 0, ROUGE },
			{ 13, ROUGE },
			{ 1.5, ROUGE },
			{ -1, ROUGE },
			{ nan, ROUGE },
			{ math.huge, ROUGE },
			{ "3", ROUGE },
			{ {}, ROUGE },
			{ true, ROUGE },
			{ 3 },
			{ 3, "FF5454" },
			{ 3, 5 },
			{ 3, V(1, 0, 0) },
			{ 3, Color3.new(1.2, 0, 0) },
			{ 3, Color3.new(0, -0.1, 0) },
			{ 3, Color3.new(0, 0, nan) },
			{ 3, Color3.new(math.huge, 0, 0) },
			{ 3, ROUGE, "bleu" },
			{ 3, ROUGE, Color3.new(0, 0, 9) },
			{ 3, ROUGE, false },
		} :: { any }
	do
		sim.avancer(2.1)
		O.envoyer(sim, "Ana", "Pseudo", faux[1], faux[2], faux[3])
		sim.avancer(0.2)
		assert(publie(sim, "Ana") == DEFAUT, `demande {i} acceptée : {publie(sim, "Ana")}`)
	end
	O.envoyer(sim, "Ana", "Pseudo", 3, ROUGE, BLEU)
	sim.avancer(0.2)
	assert(publie(sim, "Ana") == "3 FF5454 5395FF", "un vrai choix passe : " .. publie(sim, "Ana"))
	assert(publie(sim, "Ana", "Ben") == "3 FF5454 5395FF" and publie(sim, "Ben", "Ana") == DEFAUT, "chacun le sien, vu par tous")
	sim.avancer(2.1)
	O.envoyer(sim, "Ana", "Pseudo", 3, Color3.new(0, 0, 0.2))
	sim.avancer(0.2)
	local P = commun(sim)
	local _, bleu = P.lire(sim.serveur.parCle["joueur:Ana"])
	assert(math.abs(P.clarte(bleu) - P.CLARTE) < 0.005 and bleu.B == 1, "une couleur trop sombre est éclaircie par le serveur : " .. publie(sim, "Ana"))
	return nil
end)

essai("serveur : un changement toutes les 2 secondes, et le joueur sait pourquoi", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	O.envoyer(sim, "Ana", "Pseudo", 1, ROUGE)
	sim.avancer(1.7)
	O.envoyer(sim, "Ana", "Pseudo", 2, BLEU)
	sim.avancer(0.2)
	assert(publie(sim, "Ana") == "1 FF5454" and O.dernierMessage(sim, "Ana"):match("2 secondes"), "trop vite : " .. publie(sim, "Ana"))
	sim.avancer(0.3)
	O.envoyer(sim, "Ana", "Pseudo", 2, BLEU)
	sim.avancer(0.2)
	assert(publie(sim, "Ana") == "2 5395FF", "deux secondes après, c'est accepté")
	return nil
end)

essai("sauvegarde : le style revient, une ancienne partie marche, et une panne n'efface rien", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	O.envoyer(sim, "Ana", "Pseudo", 12, ROUGE, BLEU)
	sim.avancer(1)
	sim.reapparaitre("Ana")
	sim.avancer(1)
	assert(publie(sim, "Ana") == "12 FF5454 5395FF", "gardé après une réapparition")
	sim.partir("Ana")
	sim.avancer(1)
	local garde = sim.magasin.Joueurs_v1.j_11.pseudo
	assert(garde.police == 12 and garde.couleur1 == "FF5454" and garde.couleur2 == "5395FF", "écrit en texte : Roblox ne garde pas une couleur")

	sim.arriver("Ana", ANA)
	sim.arriver("Clo") -- arrive après : elle voit le style d'Ana, sans que rien soit renvoyé
	sim.avancer(1)
	assert(publie(sim, "Ana") == "12 FF5454 5395FF" and publie(sim, "Ana", "Clo") == "12 FF5454 5395FF", "revenu à la connexion")

	-- Une partie d'avant cette nouveauté, puis une sauvegarde abîmée : le style par défaut, et rien d'autre ne change.
	sim.magasin.Joueurs_v1.j_12 = { pieces = 77, tickets = 5 }
	sim.magasin.Joueurs_v1.j_13 = { pieces = 88, pseudo = { police = 99, couleur1 = "pas une couleur" } }
	sim.arriver("Ben", { id = 12 })
	sim.arriver("Dan", { id = 13 })
	sim.avancer(1)
	assert(publie(sim, "Ben") == DEFAUT and O.donner(sim, "Ben", "Pieces") == 77, "ancienne partie")
	assert(publie(sim, "Dan") == DEFAUT and O.donner(sim, "Dan", "Pieces") == 88, "sauvegarde abîmée")

	-- Panne à l'arrivée : style par défaut. La vraie sauvegarde n'est jamais écrasée, même s'il change de style pendant la panne.
	sim.partir("Ana")
	sim.avancer(1)
	sim.magasinEnPanne = true
	sim.arriver("Ana", ANA)
	sim.avancer(3)
	O.envoyer(sim, "Ana", "Pseudo", 1, ROUGE)
	sim.avancer(0.3)
	assert(publie(sim, "Ana") == DEFAUT and O.dernierMessage(sim, "Ana"):match("pas encore arrivée"), "partie pas arrivée : elle sait pourquoi")
	sim.avancer(150)
	sim.magasinEnPanne = false
	O.envoyer(sim, "Ana", "Pseudo", 2, BLEU)
	sim.avancer(0.3)
	assert(publie(sim, "Ana") == "2 5395FF", "elle peut quand même changer pour cette visite")
	sim.avancer(130)
	sim.partir("Ana")
	sim.avancer(5)
	assert(sim.magasin.Joueurs_v1.j_11.pseudo.police == 12, "la vraie sauvegarde n'a pas bougé")
	return nil
end)

-- 2. Au-dessus des têtes
local function etiquette(sim: any, chez: string, nom: string): any
	return sim.clientDe[chez].joueur.PlayerGui:FindFirstChild(nom) or error(`{chez} n'a pas d'étiquette pour {nom}`)
end
local function placer(sim: any, nom: string, x: number, z: number)
	O.corps(sim.clientDe[nom] or sim.serveur, nom).CFrame = CFrame.new(x, 3, z)
end
local function choisir(sim: any, nom: string, police: number, couleur1: any, couleur2: any?)
	O.envoyer(sim, nom, "Pseudo", police, couleur1, couleur2)
end
-- Tout ce que l'écran d'un joueur contient, pour voir si quelque chose grossit.
local function objets(sim: any, nom: string): number
	return #sim.clientDe[nom].joueur.PlayerGui:GetDescendants()
end

essai("étiquette : un seul nom par tête, celui d'affichage, au style choisi, pour ceux d'avant et ceux d'après", function()
	local sim = O.nouveau()
	sim.arriver("Ana", ANA)
	sim.arriver("Zoé Éclair")
	sim.avancer(1)
	placer(sim, "Ana", 0, 20)
	placer(sim, "Zoé Éclair", 6, 20)
	choisir(sim, "Zoé Éclair", 11, ROUGE, BLEU)
	sim.avancer(1)
	sim.arriver("Dan")
	placer(sim, "Dan", -6, 20)
	sim.avancer(1)
	for _, chez in { "Ana", "Zoé Éclair", "Dan" } do
		for _, nom in { "Ana", "Zoé Éclair", "Dan" } do
			local e = etiquette(sim, chez, nom)
			assert(e.Enabled and e.Nom.Text == nom and e.Nom.TextTransparency == 0, `{chez} lit {nom}`)
			assert(e.Adornee == sim.clientDe[chez].parCle["perso:" .. nom].Head, "sur la bonne tête")
			assert(sim.clientDe[chez].parCle["humanoid:" .. nom].DisplayDistanceType.Name == "None", "le nom de Roblox est caché")
		end
		local e = etiquette(sim, chez, "Zoé Éclair")
		assert(e.Nom.FontFace.Family:match("GrenzeGotisch") and e.Nom.UIGradient.Enabled, "police et dégradé")
		local couleurs = e.Nom.UIGradient.Color.Keypoints
		assert(couleurs[1].Value:ToHex() == "FF5454" and couleurs[2].Value:ToHex() == "5395FF", "les deux couleurs")
		assert(O.luminance(e.Nom.UIStroke.Color) < 0.05 and e.Nom.UIStroke.StrokeSizingMode.Name == "ScaledSize", "contour sombre, qui rétrécit avec le texte")
	end
	local ana = etiquette(sim, "Dan", "Ana").Nom
	assert(ana.TextColor3 == CREME and not ana.UIGradient.Enabled and ana.FontFace.Family:match("Nunito"), "style par défaut")
	sim.partir("Zoé Éclair")
	sim.avancer(0.5)
	assert(not sim.clientDe.Ana.joueur.PlayerGui:FindFirstChild("Zoé Éclair"), "parti : plus d'étiquette")
	return nil
end)

essai("étiquette : déjà là avant le script du serveur, sauvegarde en panne : le nom de Roblox est caché tout de suite", function()
	local sim = creerSim(O.fichier)
	sim.attendus = { "Sauvegarde ratée", "panne simulée" }
	sim.magasinEnPanne = true
	sim.arriver("Ana", { sansAnimations = true })
	sim.demarrer()
	sim.arriver("Ben")
	sim.avancer(1)
	for _, nom in { "Ana", "Ben" } do
		assert(etiquette(sim, "Ben", nom).Enabled and sim.clientDe.Ben.parCle["humanoid:" .. nom].DisplayDistanceType.Name == "None", `deux noms au-dessus de {nom}`)
	end
	return nil
end)

essai("étiquette : un accessoire qui s'appelle « Head » n'est pas pris pour la tête, et n'arrête les pseudos de personne", function()
	local sim = O.nouveau()
	sim.arriver("Ana", ANA)
	sim.arriver("Ben")
	sim.avancer(1)
	sim.serveur.jouer(function(env)
		local perso = env.game:GetService("Players").Ben.Character
		local tete, faux = perso.Head, env.Instance.new("Accessory")
		faux.Name = "Head"
		env.Instance.new("Part", faux).Name = "Handle"
		tete.Parent = nil -- le faux passe devant la vraie
		faux.Parent, tete.Parent = perso, perso
	end)
	sim.avancer(1)
	sim.arriver("Clo")
	sim.avancer(1)
	for _, nom in { "Ben", "Clo" } do
		local e = etiquette(sim, "Ana", nom)
		assert(e.Enabled and e.Adornee:IsA("BasePart") and e.Adornee.Name == "Head", nom)
	end
	return nil
end)

essai("étiquette : elle s'efface en douceur entre 45 et 60 studs", function()
	local sim = O.nouveau()
	sim.arriver("Ana", ANA)
	sim.arriver("Ben")
	sim.avancer(1)
	placer(sim, "Ana", 0, 0)
	local avant, vus = 0, {}
	for z = -20, -80, -2 do
		placer(sim, "Ben", 0, z)
		sim.avancer(0.2)
		local ana = sim.clientDe.Ana
		local d = (ana.parCle["perso:Ben"].Head.Position - ana.camera.CFrame.Position).Magnitude
		local e = etiquette(sim, "Ana", "Ben")
		local clair = if e.Enabled then e.Nom.TextTransparency else 1
		assert(clair >= avant, "jamais un retour en arrière")
		assert(if d < 45 then clair == 0 elseif d > 60 then clair == 1 else math.abs(clair - (d - 45) / 15) < 0.03, `à {d} studs : {clair}`)
		assert(not e.Enabled or e.Nom.UIStroke.Transparency == clair, "le contour s'efface avec le texte")
		avant = clair
		vus[clair] = true
	end
	local paliers = 0
	for _ in vus do
		paliers += 1
	end
	assert(paliers >= 6, "un fondu, pas une coupure")
	return `{paliers} paliers`
end)

essai("étiquette : lisible sur chaque écran, jamais coupée, et sous la bulle de discussion", function()
	local sim = O.nouveau()
	local ECRANS = { Ana = rbx.Vector2.new(667, 375), Dan = rbx.Vector2.new(844, 390), Clo = rbx.Vector2.new(1920, 1080) }
	for nom, ecran in ECRANS do
		sim.arriver(nom, { ecran = ecran, materiel = if nom == "Clo" then nil else "Touch" })
	end
	local LONG = "Maximilien_Le_Grand1" -- 20 lettres : le plus long que Roblox accepte
	sim.arriver(LONG)
	sim.arriver("Ben")
	sim.avancer(1)
	choisir(sim, LONG, 7, ROUGE) -- la police la plus large
	local bulles = sim.clientDe.Ana.jeu:GetService("TextChatService"):FindFirstChildOfClass("BubbleChatConfiguration")
	local plusGrand = 0
	for nom in ECRANS do
		placer(sim, nom, 0, 0)
	end
	for z = 8, -36, -2 do
		placer(sim, "Ben", 1, z)
		placer(sim, LONG, -1, z)
		sim.avancer(0.2)
		for chez, ecran in ECRANS do
			local client = sim.clientDe[chez]
			local d = (client.parCle["perso:Ben"].Head.Position - client.camera.CFrame.Position).Magnitude
			local stud = ecran.Y / 2 / math.tan(math.rad(client.camera.FieldOfView) / 2) / d -- pixels d'un stud à cet endroit
			local ben, long = etiquette(sim, chez, "Ben"), etiquette(sim, chez, LONG)
			assert(ben.Nom.TextSize >= 18 and ben.Nom.TextSize <= 36, `taille {ben.Nom.TextSize}`)
			assert(ben.SizeOffset.Y == 0.5 and ben.StudsOffset.Y > 0, "posée au-dessus de la tête : le visage reste libre")
			assert(long.Nom.TextSize < ben.Nom.TextSize and not long.Nom.TextWrapped, "un pseudo long rétrécit, sur une seule ligne")
			assert(long.Size.X.Offset >= 20 * long.Nom.TextSize, "et il tient tout entier")
			assert(long.Size.X.Offset <= 11 * ben.Size.Y.Offset, "sans prendre tout l'écran")
			plusGrand = math.max(plusGrand, long.Size.X.Offset / ecran.X)
			-- Roblox pose la bulle et la voix à 1 stud (plus ce réglage) du sommet de la tête ; leur pointe mesure 8 pixels.
			local haut = if d <= 38 then ben.StudsOffset.Y * stud + ben.Size.Y.Offset else 0 -- vers 40 studs, Roblox réduit la bulle à trois points
			assert(haut <= (1 + bulles.VerticalStudsOffset) * stud + 8 + 1, `la bulle toucherait le pseudo à {d} studs`)
			assert(haut <= (bulles.LocalPlayerStudsOffset.Y + bulles.VerticalStudsOffset) * stud + 8 + 1, "la mienne aussi")
		end
	end
	return `le plus long prend {math.round(plusGrand * 100)} % de l'écran, au plus`
end)

-- Une couronne de 0,6 stud de haut, posée sur la tête comme un chapeau de la boutique de Roblox.
local function couronner(sim: any, nom: string)
	sim.serveur.jouer(function(env)
		local couronne, poignee, attache = env.Instance.new("Accessory"), env.Instance.new("Part"), env.Instance.new("Attachment")
		poignee.Name, poignee.Size, attache.Name, attache.CFrame = "Handle", V(1.3, 0.6, 1.3), "HatAttachment", CFrame.new(0, -0.3, 0)
		attache.Parent, poignee.Parent = poignee, couronne
		sim.serveur.parCle["humanoid:" .. nom]:AddAccessory(couronne)
	end)
end

essai("étiquette : au-dessus de la couronne, et le badge VIP sur la même ligne, une seule fois", function()
	local sim = O.nouveau()
	O.garde(sim, 11, { lots = { VIP = "jeu" } })
	sim.arriver("Ana", ANA)
	sim.arriver("Ben", { id = 12 })
	couronner(sim, "Ana")
	O.ailes(sim, "Ben")
	sim.avancer(2)
	local ana, ben = etiquette(sim, "Ben", "Ana"), etiquette(sim, "Ben", "Ben")
	assert(math.abs(ben.StudsOffsetWorldSpace.Y - 0.6) < 0.05, `Ben : juste au-dessus de la tête, ses ailes ne comptent pas ({ben.StudsOffsetWorldSpace.Y})`)
	assert(ana.StudsOffsetWorldSpace.Y > 0.9 and ana.StudsOffsetWorldSpace.Y < 1.6, `Ana : au-dessus de sa couronne ({ana.StudsOffsetWorldSpace.Y})`)
	local badges = {}
	for _, objet in sim.clientDe.Ben.jeu:GetDescendants() do
		if objet:IsA("TextLabel") and objet.Text == "VIP" and objet:FindFirstAncestorWhichIsA("BillboardGui") then
			table.insert(badges, objet)
		end
	end
	assert(#badges == 1 and badges[1].Parent == ana, `{#badges} badge VIP`)
	local badge = badges[1]
	assert(ana.Size.X.Offset * (1 - ana.Nom.Size.X.Scale) - ana.Nom.Size.X.Offset >= badge.Size.X.Offset, "le nom commence après le badge")
	assert(badge.TextSize >= 14 and badge.Size.Y.Offset >= badge.TextSize and badge.Size.Y.Offset <= ana.Size.Y.Offset, "le badge se lit et tient dans l'étiquette")
	assert(ana.Nom.TextXAlignment.Name == "Left" and ben.Nom.TextXAlignment.Name == "Center")
	sim.reapparaitre("Ana")
	sim.avancer(1)
	assert(etiquette(sim, "Ben", "Ana") == ana and #ana:GetDescendants() == 5, "la même étiquette après une réapparition")
	O.envoyer(sim, "Ana", "Reglage", "SansBadge", true)
	sim.avancer(0.3)
	assert(#ana:GetDescendants() == 3 and ana.Nom.TextXAlignment.Name == "Center", "badge rangé : le nom revient au milieu, chez les autres aussi")
	O.envoyer(sim, "Ana", "Reglage", "SansBadge", false)
	sim.avancer(0.3)
	assert(#ana:GetDescendants() == 5, "badge remis")
	return nil
end)

essai("étiquette : le titre sous le nom, « AFK » au-dessus et à sa place, et rien ne touche la bulle", function()
	local sim = O.nouveau()
	O.garde(sim, 12, { lots = { ["Titre/Fourchette"] = "jeu", VIP = "jeu" }, porte = { Titre = "Titre/Fourchette" } })
	sim.arriver("Ana", { id = 11, ecran = rbx.Vector2.new(844, 390), materiel = "Touch" })
	sim.arriver("Ben", { id = 12 })
	sim.avancer(1)
	placer(sim, "Ana", 0, 0)
	local ana, vus = sim.clientDe.Ana, 0
	local bulles = ana.jeu:GetService("TextChatService"):FindFirstChildOfClass("BubbleChatConfiguration")
	for z = 6, -36, -2 do
		placer(sim, "Ben", 0, z)
		sim.avancer(0.2)
		local ben = etiquette(sim, "Ana", "Ben")
		local d = (ana.parCle["perso:Ben"].Head.Position - ana.camera.CFrame.Position).Magnitude
		local stud = 390 / 2 / math.tan(math.rad(ana.camera.FieldOfView) / 2) / d
		if ben.Ligne.Visible then
			vus += 1
			assert(ben.Ligne.Text == "Barbe à papa à la fourchette" and ben.Ligne.TextSize >= 14, ben.Ligne.Text)
			assert(ben.Ligne.Position.Y.Offset >= ben.Nom.Position.Y.Offset + ben.Nom.Size.Y.Offset, "sous le nom")
			assert(ben.Ligne.Position.Y.Offset + ben.Ligne.Size.Y.Offset <= ben.Size.Y.Offset, "dans l'étiquette")
			local vip = nil
			for _, objet in ben:GetChildren() do
				vip = if objet:IsA("TextLabel") and objet.Text == "VIP" then objet else vip
			end
			assert(vip.Position.X.Offset > 0 and vip.Position.X.Offset + vip.Size.X.Offset <= ben.Nom.Position.X.Offset, "le badge et le nom restent ensemble, au milieu")
		else
			assert(d > 18, `le titre se cache déjà à {d} studs`)
		end
		assert(if d <= 38 then ben.StudsOffset.Y * stud + ben.Size.Y.Offset <= (1 + bulles.VerticalStudsOffset) * stud + 9 else true, `la bulle toucherait à {d} studs`)
	end
	placer(sim, "Ben", 0, 4)
	sim.serveur.parCle["joueur:Ben"]:SetAttribute("Absent", true)
	sim.avancer(0.3)
	local ben = etiquette(sim, "Ana", "Ben")
	assert(ben.Ligne.Visible and ben.Ligne.Text == "AFK" and ben.Ligne.TextColor3:ToHex() == "BDB9C9", ben.Ligne.Text)
	assert(ben.Ligne.Position.Y.Offset + ben.Ligne.Size.Y.Offset <= ben.Nom.Position.Y.Offset, "au-dessus du nom")
	sim.serveur.parCle["joueur:Ben"]:SetAttribute("Absent", nil)
	sim.avancer(0.3)
	assert(ben.Ligne.Text == "Barbe à papa à la fourchette", "de retour : son titre revient")
	O.envoyer(sim, "Ben", "Porter", "Titre/Fourchette")
	sim.avancer(0.3)
	assert(not ben.Ligne.Visible and ben.Nom.Position.Y.Offset == 0, "titre rangé")
	ana.joueur:SetAttribute("Essai_Titre", "Titre/PopCorn") -- la boutique : sur son écran seulement
	sim.avancer(0.3)
	assert(etiquette(sim, "Ana", "Ana").Ligne.Text == "Majesté du pop-corn" and not etiquette(sim, "Ben", "Ana"):FindFirstChild("Ligne"), "essai chez soi seulement")
	return `titre lu à {vus} distances sur téléphone`
end)

essai("étiquette : cachée pour soi à la première personne et au tir, visible pour les autres ; visible dans la roue", function()
	local sim = O.nouveau()
	sim.arriver("Ana", ANA)
	sim.arriver("Ben")
	sim.avancer(1)
	placer(sim, "Ben", 3, 20)
	placer(sim, "Ana", 0, 20)
	sim.avancer(0.3)
	assert(etiquette(sim, "Ana", "Ana").Enabled, "elle voit son propre pseudo")
	local tete = sim.clientDe.Ana.parCle["perso:Ana"].Head
	tete.LocalTransparencyModifier = 1 -- ce que fait Roblox à la première personne
	sim.avancer(0.3)
	assert(not etiquette(sim, "Ana", "Ana").Enabled and etiquette(sim, "Ben", "Ana").Enabled, "première personne : caché pour elle seule")
	tete.LocalTransparencyModifier = 0

	local ligne = O.carte(sim.serveur).StandTir.Lignes.Ligne2
	O.corps(sim.clientDe.Ana, "Ana").CFrame = ligne.Sol.CFrame + V(0, 3, 0)
	O.corps(sim.clientDe.Ben, "Ben").CFrame = ligne.Sol.CFrame + V(4, 3, 8)
	sim.avancer(0.3)
	sim.appuyer("Ana", ligne.Sol:FindFirstChildOfClass("ProximityPrompt"))
	sim.avancer(0.5)
	assert(sim.clientDe.Ana.camera.CameraType == Enum.CameraType.Scriptable, "elle tire")
	assert(not etiquette(sim, "Ana", "Ana").Enabled and etiquette(sim, "Ben", "Ana").Enabled, "au tir : caché pour elle, visible pour Ben")

	local autre = O.nouveau()
	autre.pas = 0.05
	for _, nom in { "Ana", "Ben" } do
		autre.arriver(nom)
	end
	autre.avancer(1)
	assert(not etiquette(autre, "Ana", "Ben").AlwaysOnTop, "à pied : un mur cache le nom, comme la personne")
	O.monterRoue(autre, "Ana")
	O.monterRoue(autre, "Ben")
	autre.avancer(2)
	assert(O.siegeDe(autre.serveur, "Ana") and O.siegeDe(autre.serveur, "Ben"), "assis dans la roue")
	local tour = 0
	for _ = 1, 60 do
		autre.avancer(1)
		for _, nom in { "Ana", "Ben" } do
			local e = etiquette(autre, "Ana", nom)
			assert(e.Enabled and e.AlwaysOnTop and e.Nom.TextTransparency == 0, `{nom} : lisible dans la cabine, malgré le toit`)
		end
		tour += 1
	end
	return `{tour} s dans la roue`
end)

essai("étiquette : quarante pseudos, peu d'objets, et rien ne grossit après vingt réapparitions", function()
	local sim = O.nouveau()
	sim.arriver("Ana", ANA)
	for i = 2, 40 do
		sim.arriver("Joueur" .. i, { fantome = true })
	end
	sim.avancer(1)
	for i = 2, 40 do
		O.corps(sim.serveur, "Joueur" .. i).CFrame = CFrame.new(i % 8 * 4 - 14, 3, 10 - i // 8 * 4)
		choisir(sim, "Joueur" .. i, i % 12 + 1, commun(sim).COULEURS[i % 12 + 1], if i % 2 == 0 then BLEU else nil)
	end
	placer(sim, "Ana", 0, 26)
	sim.avancer(2)
	local n, visibles = 0, 0
	for _, e in sim.clientDe.Ana.joueur.PlayerGui:GetChildren() do
		if e:IsA("BillboardGui") and e:FindFirstChild("Nom") then
			n += 1 + #e:GetDescendants()
			visibles += if e.Enabled then 1 else 0
		end
	end
	assert(visibles == 40 and n == 160, `{visibles} étiquettes visibles, {n} objets`)
	local ecrits = 0
	for _, e in sim.clientDe.Ana.joueur.PlayerGui:GetChildren() do
		if e:IsA("BillboardGui") then
			for _, objet in { e, table.unpack(e:GetDescendants()) } do
				objet.Changed:Connect(function()
					ecrits += 1
				end)
			end
		end
	end
	sim.avancer(1)
	assert(ecrits == 0, `personne ne bouge, et pourtant {ecrits} propriétés sont réécrites en 1 s`)
	local client = sim.clientDe.Ana
	local Pseudo = client.require(client.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Pseudo)
	local debut = os.clock()
	for i = 1, 50 do
		Pseudo.tour(sim.heure + i)
	end
	local duree = (os.clock() - debut) / 50 * 1000
	local avant = objets(sim, "Ana")
	for i = 1, 20 do
		sim.reapparaitre("Ana")
		sim.reapparaitre("Joueur" .. i + 1)
		sim.avancer(0.5)
	end
	sim.avancer(1)
	assert(objets(sim, "Ana") == avant, `{avant} objets, puis {objets(sim, "Ana")}`)
	-- Un personnage absent n'a pas d'étiquette, et elle revient avec lui.
	client.parCle["perso:Joueur9"].Head.Parent = nil
	sim.avancer(0.3)
	assert(not etiquette(sim, "Ana", "Joueur9").Enabled, "pas de corps, pas de nom")
	return `{n} objets, un tour de boucle : {math.round(duree * 10) / 10} ms dans le simulateur`
end)

essai("étiquette : si Blaka ne se charge pas, une autre police gothique la remplace et rien n'est coupé", function()
	local sim = O.nouveau()
	sim.policesEnPanne = true
	sim.arriver("Ana", ANA)
	sim.avancer(1)
	choisir(sim, "Ana", 6, ROUGE)
	sim.avancer(0.5)
	local e = etiquette(sim, "Ana", "Ana")
	assert(e.Nom.FontFace.Family:match("GrenzeGotisch") and e.Enabled and e.Size.X.Offset > 0, e.Nom.FontFace.Family)
	sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Réglages"))
	sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Mon pseudo"))
	local case = O.fenetre(sim.clientDe.Ana):FindFirstChild("Police6", true)
	assert(case.FontFace == e.Nom.FontFace, "la même dans la fenêtre")
	assert(case.TextSize == case.Parent.Police11.TextSize, `son « Gg » est plus petit que les autres : {case.TextSize}`)
	return nil
end)

-- 3. La fenêtre « Mon pseudo »
local V2 = rbx.Vector2.new
local function ouvrir(sim: any, nom: string): any
	local client = sim.clientDe[nom]
	sim.toucher(nom, O.bouton(client, "Réglages"))
	sim.toucher(nom, O.bouton(client, "Mon pseudo"))
	sim.avancer(0.2)
	local cadre = O.fenetre(client)
	assert(cadre and cadre.Name == "MonPseudo", "la fenêtre s'ouvre")
	return cadre
end
-- Touche des cases de la fenêtre par leur nom, l'une après l'autre.
local function prendre(sim: any, nom: string, ...: string)
	local cadre = O.fenetre(sim.clientDe[nom])
	for _, case in { ... } do
		sim.toucher(nom, cadre:FindFirstChild(case, true))
	end
	sim.avancer(0.2)
end
-- Le style qu'on voit au-dessus de la tête, dans la même écriture que « publie ».
local function vu(sim: any, chez: string, nom: string): string
	local n = etiquette(sim, chez, nom).Nom
	local police = 0
	for i, p in sim.clientDe[chez].require(sim.clientDe[chez].jeu:GetService("ReplicatedStorage").Commun.Pseudo).POLICES do
		police = if p.police == n.FontFace then i else police
	end
	local k = n.UIGradient.Color.Keypoints
	return `{police} {if n.UIGradient.Enabled then `{k[1].Value:ToHex()} {k[2].Value:ToHex()}` else n.TextColor3:ToHex()}`
end

essai("fenêtre : elle ne s'ouvre jamais seule, et se ferme quand une activité commence", function()
	local sim = O.nouveau()
	sim.arriver("Ana", ANA)
	sim.avancer(10)
	assert(not O.fenetre(sim.clientDe.Ana), "rien ne s'ouvre tout seul")
	local ligne = O.carte(sim.serveur).StandTir.Lignes.Ligne2
	O.corps(sim.clientDe.Ana, "Ana").CFrame = ligne.Sol.CFrame + V(0, 3, 0)
	sim.avancer(0.3)
	ouvrir(sim, "Ana")
	prendre(sim, "Ana", "Police7")
	sim.appuyer("Ana", ligne.Sol:FindFirstChildOfClass("ProximityPrompt"))
	sim.avancer(0.5)
	assert(O.donner(sim, "Ana", "Activite") and not O.fenetre(sim.clientDe.Ana), "le tir commence : la fenêtre se ferme")
	O.envoyer(sim, "Ana", "Quitter")
	sim.avancer(2)
	assert(etiquette(sim, "Ana", "Ana").Enabled and vu(sim, "Ana", "Ana") == DEFAUT and publie(sim, "Ana") == DEFAUT, "fermer sans enregistrer, c'est annuler")
	return nil
end)

essai("fenêtre : l'aperçu se voit tout de suite, chez soi seulement ; « Enregistrer » le montre à tous", function()
	local sim = O.nouveau()
	sim.arriver("Zoé Éclair", { ecran = V2(844, 390), materiel = "Touch" })
	sim.arriver("Ben")
	sim.avancer(1)
	placer(sim, "Zoé Éclair", 0, 20)
	placer(sim, "Ben", 4, 20)
	local cadre = ouvrir(sim, "Zoé Éclair")
	local function choisies(): string -- les cases au bord lumineux
		local noms = {}
		for _, objet in cadre:GetDescendants() do
			local bord = objet:IsA("TextButton") and objet:FindFirstChildOfClass("UIStroke")
			if bord and bord.Thickness == 4 and O.visible(objet) then
				local allumee = false
				for _, ombre in objet:GetChildren() do
					allumee = allumee or ombre:IsA("UIShadow") and not ombre.Inset and ombre.Enabled
				end
				assert(allumee, objet.Name .. " : la lumière suit le choix")
				table.insert(noms, if objet.Text == "" or objet.Text == "Gg" then objet.Name else objet.Text)
			end
		end
		return table.concat(noms, ", ")
	end
	assert(choisies() == "Police9, Uni, Pastille1", "le style du moment est montré : " .. choisies())
	assert(cadre.Apercu.Text == "Zoé Éclair", "le nom d'affichage, sans rien changer")
	prendre(sim, "Zoé Éclair", "Police3", "Pastille9")
	assert(choisies() == "Police3, Uni, Pastille9", choisies())
	assert(vu(sim, "Zoé Éclair", "Zoé Éclair") == "3 33D0FF", vu(sim, "Zoé Éclair", "Zoé Éclair"))
	assert(cadre.Apercu.FontFace == etiquette(sim, "Zoé Éclair", "Zoé Éclair").Nom.FontFace and cadre.Apercu.TextColor3:ToHex() == "33D0FF", "la même chose dans la fenêtre")
	assert(vu(sim, "Ben", "Zoé Éclair") == DEFAUT and publie(sim, "Zoé Éclair") == DEFAUT, "les autres ne voient encore rien")
	local curseur = cadre:FindFirstChild("Teinte", true):FindFirstChildOfClass("Frame"):FindFirstChildOfClass("Frame")
	assert(math.abs(curseur.Position.X.Scale - 0.54) < 0.01, "les barres montrent la couleur choisie")

	sim.toucher("Zoé Éclair", O.bouton(sim.clientDe["Zoé Éclair"], "Dégradé"))
	sim.avancer(0.2)
	assert(choisies() == "Police3, Dégradé, Couleur 2, Pastille6", choisies())
	assert(curseur.Position.X.Scale > 0.8, "celle qu'on est en train de changer")
	prendre(sim, "Zoé Éclair", "Pastille2", "Couleur1", "Pastille11")
	assert(vu(sim, "Zoé Éclair", "Zoé Éclair") == "3 47EA5F FFCA0D", "chaque couleur se change à part : " .. vu(sim, "Zoé Éclair", "Zoé Éclair"))
	sim.toucher("Zoé Éclair", O.bouton(sim.clientDe["Zoé Éclair"], "Uni"))
	sim.avancer(0.2)
	assert(vu(sim, "Zoé Éclair", "Zoé Éclair") == "3 47EA5F" and choisies() == "Police3, Uni, Pastille11", "retour à une seule couleur")
	sim.toucher("Zoé Éclair", O.bouton(sim.clientDe["Zoé Éclair"], "Dégradé"))
	sim.toucher("Zoé Éclair", O.bouton(sim.clientDe["Zoé Éclair"], "Enregistrer"))
	assert(not O.fenetre(sim.clientDe["Zoé Éclair"]), "la fenêtre se ferme")
	sim.avancer(3, function()
		assert(vu(sim, "Zoé Éclair", "Zoé Éclair") == "3 47EA5F FFCA0D", "l'ancien style ne revient pas, même un instant")
	end)
	assert(vu(sim, "Ben", "Zoé Éclair") == "3 47EA5F FFCA0D" and publie(sim, "Zoé Éclair") == "3 47EA5F FFCA0D", "tout le monde le voit")
	return nil
end)

essai("fenêtre : « Annuler », « Fermer » et la touche B remettent le style d'avant ; « Style par défaut » attend « Enregistrer »", function()
	local sim = O.nouveau()
	sim.arriver("Ana", ANA)
	sim.arriver("Ben")
	sim.avancer(1)
	choisir(sim, "Ana", 5, ROUGE, BLEU)
	sim.avancer(0.5)
	local avant = "5 FF5454 5395FF"
	for _, sortie in { "Annuler", "Fermer", "B" } do
		sim.materiel("Ana", if sortie == "B" then "Gamepad" else "KeyboardAndMouse")
		ouvrir(sim, "Ana")
		prendre(sim, "Ana", "Police12", "Pastille3")
		assert(vu(sim, "Ana", "Ana") == "12 FF8F0D 5395FF", vu(sim, "Ana", "Ana"))
		local tactile = sim.clientDe.Ana.jeu:GetService("GuiService")
		assert(not tactile.TouchControlsEnabled, "le bouton de saut n'est pas sur la fenêtre")
		if sortie == "B" then
			sim.entree("Ana", { KeyCode = "ButtonB" })
		else
			sim.toucher("Ana", O.bouton(sim.clientDe.Ana, sortie))
		end
		sim.avancer(0.3)
		assert(not O.fenetre(sim.clientDe.Ana) and vu(sim, "Ana", "Ana") == avant, sortie)
		assert(tactile.TouchControlsEnabled, "et il revient avec le jeu")
	end
	sim.materiel("Ana", "KeyboardAndMouse")
	ouvrir(sim, "Ana")
	sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Style par défaut"))
	sim.avancer(0.3)
	assert(vu(sim, "Ana", "Ana") == DEFAUT and vu(sim, "Ben", "Ana") == avant, "un aperçu, pas encore un choix")
	sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Enregistrer"))
	sim.avancer(1.5)
	assert(vu(sim, "Ana", "Ana") == DEFAUT and vu(sim, "Ben", "Ana") == DEFAUT and publie(sim, "Ana") == DEFAUT, "enregistré")
	return nil
end)

essai("fenêtre : quatre colonnes, trois sur un petit écran, tout assez grand pour un doigt, et le personnage reste visible", function()
	local sim = O.nouveau()
	local ECRANS = { Ana = { 667, 375, 3 }, Ben = { 844, 390, 4 }, Clo = { 1024, 768, 4 }, Dan = { 1280, 720, 4 }, Eli = { 1920, 1080, 4 } }
	for nom, e in ECRANS do
		sim.arriver(nom, { ecran = V2(e[1], e[2]), materiel = if e[1] < 1100 then "Touch" else nil })
	end
	sim.avancer(1)
	for nom, e in ECRANS do
		local cadre = ouvrir(sim, nom)
		local corps = cadre:FindFirstChildOfClass("ScrollingFrame")
		local large = corps.AbsoluteSize.X - 16
		local case = cadre:FindFirstChild("Police1", true).Parent.UIGridLayout.CellSize
		assert((large + 8) // (case.X.Offset + 8) == e[3], `{nom} : {(large + 8) / (case.X.Offset + 8)} colonnes`)
		assert(case.X.Offset >= 64 and case.Y.Offset >= 48, `{nom} : cases de {case}`)
		for _, objet in cadre:GetDescendants() do
			local grille = objet:IsA("GuiButton") and objet.Parent:FindFirstChildOfClass("UIGridLayout")
			if grille then
				assert(grille.CellSize.Y.Offset >= 48 or grille.CellSize.Y.Scale == 1 and objet.Parent.Size.Y.Offset >= 48, `{objet.Name} est trop petit`)
			elseif objet:IsA("GuiButton") then
				assert(objet.AbsoluteSize.X >= 48 and objet.AbsoluteSize.Y >= 48, `{objet.Name} {objet.AbsoluteSize}`)
			end
		end
		local coin, taille = cadre.AbsolutePosition, cadre.AbsoluteSize
		assert(coin.X >= e[1] * 0.55 and coin.X + taille.X <= e[1], `{nom} : la fenêtre laisse le milieu de l'écran libre ({coin.X})`)
		assert(coin.Y >= 0 and coin.Y + taille.Y <= e[2], `{nom} : elle tient en hauteur`)
	end
	return nil
end)

essai("fenêtre : sa propre couleur, au doigt, à la souris et à la manette : celle qu'on voit, et toujours lisible", function()
	for _, genre in { "Touch", "KeyboardAndMouse", "Gamepad" } do
		local sim = O.nouveau()
		sim.arriver("Ana", { ecran = V2(844, 390), materiel = genre })
		sim.avancer(1)
		local P, client = commun(sim), sim.clientDe.Ana
		local cadre = ouvrir(sim, "Ana")
		local corps = cadre:FindFirstChildOfClass("ScrollingFrame")
		local function couleur(): any
			return cadre.Apercu.TextColor3
		end
		if genre == "Gamepad" then
			local choisie = client.jeu:GetService("GuiService").SelectedObject
			assert(choisie and choisie:IsDescendantOf(cadre), "la manette est déjà dans la fenêtre")
			local guide = client.jeu:GetService("GuiService")
			for _, nom in { "Teinte", "Clarte" } do
				local barre = cadre:FindFirstChild(nom, true)
				assert(barre.NextSelectionLeft == barre and barre.NextSelectionRight == barre, "gauche et droite restent sur la barre")
				guide.SelectedObject = barre
				local avant = couleur()
				sim.entree("Ana", { KeyCode = "Thumbstick1", Position = V(if nom == "Teinte" then 1 else -1, 0, 0) })
				sim.avancer(0.6)
				sim.entree("Ana", { KeyCode = "Thumbstick1", Position = V(0, 0, 0) })
				local apres = couleur()
				assert(apres ~= avant, nom .. " : le stick la fait avancer")
				sim.avancer(0.5)
				assert(couleur() == apres, "et s'arrête quand on le lâche")
				sim.entree("Ana", { KeyCode = "DPadRight", etat = "Begin" })
				sim.entree("Ana", { KeyCode = "DPadRight", etat = "End" })
				assert(couleur() ~= apres, "la croix avance d'un petit pas")
			end
			guide.SelectedObject = cadre:FindFirstChild("Police2", true)
			local avant = couleur()
			sim.entree("Ana", { KeyCode = "DPadRight" })
			sim.avancer(0.3)
			assert(couleur() == avant, "ailleurs, la croix ne change pas la couleur")
		else
			local glisse = if genre == "Touch" then "Touch" else "MouseMovement"
			local function tirer(nom: string, places: { number }): { any }
				local barre = cadre:FindFirstChild(nom, true)
				local couleurs = {}
				sim.toucher("Ana", barre, "Begin")
				assert(not corps.ScrollingEnabled, "la fenêtre ne défile pas sous le doigt")
				local piste = barre:FindFirstChildOfClass("Frame")
				for _, x in places do
					sim.entree("Ana", { UserInputType = glisse, etat = "Change", Position = piste.AbsolutePosition + piste.AbsoluteSize * V2(x, 0.5) })
					table.insert(couleurs, couleur())
				end
				sim.toucher("Ana", barre, "End")
				assert(corps.ScrollingEnabled, "et défile de nouveau ensuite")
				return couleurs
			end
			local teintes = tirer("Teinte", { 1 / 3, 2 / 3, -4, 5, 0.5 })
			local function proche(c: any, hex: string): boolean
				local voulu = Color3.fromHex(hex)
				return math.abs(c.R - voulu.R) + math.abs(c.G - voulu.G) + math.abs(c.B - voulu.B) < 0.02
			end
			assert(proche(teintes[1], "00FF00") and proche(teintes[5], "00FFFF"), `la couleur vive qu'on voit sous le doigt : {teintes[1]:ToHex()} {teintes[5]:ToHex()}`)
			assert(proche(teintes[2], P.eclaircir(Color3.new(0, 0, 1)):ToHex()) and teintes[3] == teintes[4], "le bleu pur est éclairci ; hors de la barre, on reste au bout")
			local clartes = tirer("Clarte", { 0, 1, 0.5 })
			assert(proche(clartes[2], "FFFFFF") and math.abs(P.clarte(clartes[1]) - P.CLARTE) < 0.01, `de la plus sombre qui se lit au blanc : {clartes[1]:ToHex()} {clartes[2]:ToHex()}`)
			for _, c in { teintes, clartes } do
				for _, x in c do
					assert(P.eclaircir(x) == x, "jamais trop sombre : " .. x:ToHex())
				end
			end
			if genre == "KeyboardAndMouse" then
				local avant = couleur()
				sim.entree("Ana", { UserInputType = glisse, Position = V2(600, 200) })
				assert(couleur() == avant, "une fois lâchée, la barre ne suit plus la souris")
			end
		end
		local voulue = couleur():ToHex()
		sim.toucher("Ana", O.bouton(client, "Enregistrer"))
		sim.avancer(0.5)
		assert(publie(sim, "Ana") == "9 " .. voulue, `{genre} : {publie(sim, "Ana")}, voulu {voulue}`)
	end
	return nil
end)

return essais

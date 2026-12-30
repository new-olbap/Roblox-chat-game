-- Photomaton : une séance de 1 à 4 joueurs, la bande, l'album et l'image enregistrée.
local rbx = require("@lune/roblox")
local O = require("./outils")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

local function cabine(sim: any): any
	return O.carte(sim.serveur).Photomaton
end
local function etat(sim: any): string
	return cabine(sim):GetAttribute("Etat")
end
local function regles(sim: any): any -- commun/Photo.luau, tel que le serveur le voit
	return sim.serveur.require(sim.serveur.jeu.ReplicatedStorage.Commun.Photo)
end
local function donnees(sim: any, nom: string): any
	return sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Noyau).donnees[sim.serveur.parCle["joueur:" .. nom]]
end
local function dehors(sim: any, nom: string)
	O.corps(sim.clientDe[nom] or sim.serveur, nom).CFrame = cabine(sim).Entree.CFrame * CFrame.new(0, -1.6, -3)
	sim.avancer(0.1)
end
local function entrer(sim: any, nom: string)
	dehors(sim, nom)
	sim.appuyer(nom, cabine(sim).Entree.Prendre)
	sim.avancer(0.3)
end
local function toucher(sim: any, nom: string, texte: string)
	sim.toucher(nom, O.bouton(sim.clientDe[nom], texte) or error(`{nom} ne voit pas « {texte} »`))
	sim.avancer(0.3)
end
local function dedans(sim: any, nom: string): boolean
	return O.donner(sim, nom, "Activite") == "Photo"
end

essai("les règles : date, pseudos, quatre photos, voile doux", function()
	local sim = O.nouveau()
	local Photo = regles(sim)
	assert(Photo.date(os.time({ year = 2026, month = 12, day = 30, hour = 12 })) == "30 décembre 2026")
	assert(Photo.date(os.time({ year = 2027, month = 8, day = 1, hour = 12 })) == "1er août 2027")
	assert(Photo.noms({}) == "" and Photo.noms({ { nom = "Ana" } }) == "Ana")
	assert(Photo.noms({ { nom = "Ana" }, { nom = "Léo" }, { nom = "Zoé" } }) == "Ana, Léo et Zoé")
	assert(Photo.valide(Photo.FONDS, 6) and not Photo.valide(Photo.FONDS, 7) and not Photo.valide(Photo.FONDS, "1") and not Photo.valide(Photo.FONDS, 1.5))
	assert(#Photo.FONDS == 6 and #Photo.CADRES == 5 and table.concat(Photo.POSES, ", ") == "Drôle, Cool, Surpris, Saut")
	for t, n in { [97] = 0, [99.99] = 0, [100] = 1, [102.4] = 1, [102.5] = 2, [105] = 3, [107.5] = 4, [200] = 4 } do
		assert(Photo.prises(100, t) == n, `{t} s : {Photo.prises(100, t)} photo(s)`)
	end
	assert(Photo.voile(-1) == 0 and Photo.voile(0) <= 0.4 and Photo.voile(0.2) < Photo.voile(0) and Photo.voile(0.4) == 0, "le voile dépasse 40 % ou traîne")
	assert(Photo.ECART >= 1 / 3, "plus de 3 éclairs par seconde")
end)

essai("les poses : rien ne se détache, les pieds au sol, le visage vers l'appareil, et le chapeau suit la tête", function()
	local sim = O.nouveau()
	local Photo, n = regles(sim), 0
	sim.arriver("Ana", { fantome = true })
	local perso = sim.serveur.parCle["perso:Ana"]
	sim.serveur.jouer(function(env)
		local chapeau = env.Instance.new("Accessory")
		local poignee = env.Instance.new("Part")
		poignee.Name, poignee.Size, poignee.Parent = "Handle", V(1, 0.5, 1), chapeau
		local prise = env.Instance.new("Attachment")
		prise.Name, prise.CFrame, prise.Parent = "HatAttachment", CFrame.new(0, -0.2, 0), poignee
		chapeau.Parent = perso
	end)
	local ailes = O.ailes(sim, "Ana") -- une poignée et un bloc à côté
	local corps = 0
	for _, piece in perso:GetDescendants() do
		corps += if piece:IsA("BasePart") then 1 else 0
	end
	for pose, nom in Photo.POSES do
		local vues = {}
		for photo = 1, Photo.PHOTOS do
			for rang = 1, Photo.PLACES do
				local cadres, compte, attaches, bas = Photo.poser(perso, pose, photo, rang), 0, {}, math.huge
				for piece, cadre in cadres do
					compte += 1
					for _, attache in piece:GetChildren() do
						if attache:IsA("Attachment") and (attache.Name:find("Rig") or attache.Name == "HatAttachment") then
							local ici, autre = cadre * attache.Position, attaches[attache.Name]
							assert(not autre or (autre - ici).Magnitude < 1e-3, `{nom} : {attache.Name} s'ouvre de {autre and (autre - ici).Magnitude}`)
							attaches[attache.Name] = ici
						end
					end
					if piece.Name:match("Foot$") or piece.Name:match("Leg$") then
						local t = piece.Size
						bas = math.min(bas, cadre.Y - (math.abs(cadre.RightVector.Y) * t.X + math.abs(cadre.UpVector.Y) * t.Y + math.abs(cadre.LookVector.Y) * t.Z) / 2)
					end
				end
				assert(compte == corps, `{nom} : {compte} pièces posées sur {corps}`)
				for _, bloc in ailes:GetChildren() do
					if bloc:IsA("BasePart") then
						local avant, apres = ailes.Handle.CFrame:ToObjectSpace(bloc.CFrame), cadres[ailes.Handle]:ToObjectSpace(cadres[bloc])
						assert((avant.Position - apres.Position).Magnitude < 1e-3, `{nom} : les ailes se défont`)
					end
				end
				assert((cadres[ailes.Handle].Position - cadres[perso.UpperTorso].Position).Magnitude < 2, "les ailes sont dans le dos")
				local sol = if nom == "Saut" then Photo.BOND else 0
				assert(math.abs(bas - sol) < 1e-3, `{nom}, photo {photo} : les pieds sont à {bas}`)
				local tete = cadres[perso.Head]
				assert(tete.LookVector.Z < -0.8 and tete.UpVector.Y > 0.8, `{nom}, photo {photo} : on ne voit pas le visage`)
				assert(cadres[perso.HumanoidRootPart].Rotation == CFrame.identity, "la racine reste droite : c'est elle que le serveur place")
				if rang == 1 then
					for k, autre in vues do
						local ecart = 0
						for piece, cadre in cadres do
							ecart = math.max(ecart, (cadre.Position - autre[piece].Position).Magnitude)
						end
						assert(ecart > 0.4, `{nom} : les photos {k} et {photo} se ressemblent trop`)
					end
					table.insert(vues, cadres)
				end
				n += 1
			end
		end
	end
	return `{n} poses`
end)

essai("sur la bande, personne ne cache le visage d'un autre, quelles que soient les poses", function()
	local sim = O.nouveau()
	local Photo, n = regles(sim), 0
	sim.arriver("Ana", { fantome = true })
	local perso, poses = sim.serveur.parCle["perso:Ana"], {}
	for pose = 1, #Photo.POSES do
		for photo = 1, Photo.PHOTOS do
			for rang = 1, 2 do
				poses[`{pose} {photo} {rang}`] = Photo.poser(perso, pose, photo, rang)
			end
		end
	end
	-- La ligne droite de l'appareil au visage rencontre-t-elle cette pièce ?
	local function cache(oeil: any, visage: any, cadre: any, taille: any): boolean
		local depuis, sens = cadre:PointToObjectSpace(oeil), cadre:VectorToObjectSpace(visage - oeil)
		local entre, sort = 0, 1
		for _, axe in { "X", "Y", "Z" } do
			local a, b = (-taille[axe] / 2 - depuis[axe]) / sens[axe], (taille[axe] / 2 - depuis[axe]) / sens[axe]
			entre, sort = math.max(entre, math.min(a, b)), math.min(sort, math.max(a, b))
		end
		return entre < sort
	end
	for combien = 2, Photo.PLACES do
		local places, oeil = Photo.places(combien), Photo.viser(combien).Position
		for i = 1, combien do
			for j = 1, combien do
				for cas = 0, if i == j then -1 else 63 do
					local photo = cas % 4 + 1
					local tete = places[i] * poses[`{cas // 4 % 4 + 1} {photo} {(i - 1) % 2 + 1}`][perso.Head]
					for piece, cadre in poses[`{cas // 16 + 1} {photo} {(j - 1) % 2 + 1}`] do
						if piece.Name ~= "HumanoidRootPart" and cache(oeil, (tete * CFrame.new(0, 0, -0.5)).Position, places[j] * cadre, piece.Size) then
							error(`{combien} joueurs, photo {photo} : {piece.Name} du {j}e ({Photo.POSES[cas // 16 + 1]}) cache le {i}e ({Photo.POSES[cas // 4 % 4 + 1]})`)
						end
					end
					n += 1
				end
			end
		end
	end
	return n .. " cas"
end)

essai("un vieux corps à six membres se pose aussi, sans rien perdre", function()
	local sim = O.nouveau()
	local Photo = regles(sim)
	local modele = sim.serveur.jouer(function(env)
		local m = env.Instance.new("Model")
		for nom, c in { HumanoidRootPart = V(5, 3, 5), Torso = V(5, 3, 5), Head = V(5, 4.6, 5), ["Left Leg"] = V(4.5, 1, 5), ["Right Leg"] = V(5.5, 1, 5) } do
			local p = env.Instance.new("Part")
			p.Name, p.Size, p.CFrame, p.Parent = nom, V(1, 2, 1), CFrame.new(c), m
		end
		sim.essaiModele = m
	end) or sim.essaiModele
	local cadres = Photo.poser(modele, 1, 1, 1)
	assert(math.abs(cadres[modele["Left Leg"]].Y - 1) < 1e-6 and math.abs(cadres[modele.Head].Y - 4.6) < 1e-6 and math.abs(cadres[modele.Head].X) < 1e-6)
end)

essai("seul : accepter lance le 3-2-1, quatre photos à 2,5 s d'écart, puis la bande, et tout est rendu", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { id = 11, ecran = rbx.Vector2.new(667, 375), materiel = "Touch" })
	sim.avancer(0.5)
	dehors(sim, "Ana")
	local avant = O.corps(sim.serveur, "Ana").Position
	entrer(sim, "Ana")
	assert(dedans(sim, "Ana") and etat(sim) == "choix" and cabine(sim):GetAttribute("Qui") == "11")
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Scriptable, "la caméra se met en face")
	assert(not ana.jeu:GetService("GuiService").TouchControlsEnabled, "le manche s'efface")
	assert(ana.joueur.PlayerGui.Viseur.Enabled and not O.menu(ana)["Réglages"].Parent.Visible)
	sim.avancer(5)
	assert(etat(sim) == "choix", "sans accord, rien ne part")
	toucher(sim, "Ana", "D'accord")
	assert(etat(sim) == "photos")
	local depart, photos, avantPrises = cabine(sim):GetAttribute("Depart"), {}, 0
	assert(math.abs(depart - sim.heure - 3) < 0.5, "un rebours de 3 s")
	local sons = #sim.sons
	sim.avancer(12, function()
		local n = 0
		for i = sons + 1, #sim.sons do
			n += if sim.sons[i].son.Name == "declic" then 1 else 0
		end
		if n > avantPrises then
			avantPrises = n
			table.insert(photos, sim.heure)
		end
	end)
	assert(#photos == 4, `{#photos} photos`)
	for k = 2, 4 do
		assert(math.abs(photos[k] - photos[k - 1] - 2.5) < 0.1, `{photos[k] - photos[k - 1]} s entre deux photos`)
	end
	assert(etat(sim) == "bande")
	local _, textes = O.fenetre(ana)
	local date = false
	for t in textes do
		date = date or t:match("^%d+e?r? %S+ 20%d%d$") ~= nil
	end
	assert(textes["Ana"] and date, "le pseudo et la date sont sur la bande")
	assert(textes["Garder dans mon album"] and textes["Enregistrer l'image"] and textes["Encore"])
	toucher(sim, "Ana", "Fermer")
	assert(etat(sim) == "libre" and not dedans(sim, "Ana") and cabine(sim):GetAttribute("Qui") == "")
	assert(cabine(sim).Entree.Prendre.Enabled and cabine(sim).Entree.Prendre.ActionText == "Prendre une photo")
	sim.avancer(1)
	assert((O.corps(sim.serveur, "Ana").Position - avant).Magnitude < 1 and not O.corps(sim.serveur, "Ana").Anchored, "elle est rendue là où elle était")
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Custom and ana.camera.FieldOfView == 70 and ana.jeu:GetService("GuiService").TouchControlsEnabled)
	assert(not ana.joueur.PlayerGui.Viseur.Enabled and sim.serveur.parCle["humanoid:Ana"].WalkSpeed > 0)
	assert(O.donner(sim, "Ana", "PhotoAccord") == nil and O.donner(sim, "Ana", "PhotoPose") == nil)
	assert(not O.corps(sim.serveur, "Ana"):FindFirstChild("PhotoRightHand") and not sim.serveur.parCle["humanoid:Ana"]:FindFirstChildWhichIsA("IKControl"))
end)

essai("à quatre : chacun sa pose, un seul fond, la même bande chez tous ; le cinquième attend dehors", function()
	local sim = O.nouveau()
	for i, nom in { "Ana", "Ben", "Clo", "Dan", "Eli" } do
		sim.arriver(nom, { id = i, sansAnimations = nom == "Eli" })
	end
	sim.avancer(0.5)
	for _, nom in { "Ana", "Ben", "Clo", "Dan" } do
		assert(cabine(sim).Entree.Prendre.Enabled)
		entrer(sim, nom)
	end
	assert(cabine(sim):GetAttribute("Qui") == "1,2,3,4")
	assert(not cabine(sim).Entree.Prendre.Enabled and cabine(sim).Entree.Prendre.ActionText == "Rejoindre")
	dehors(sim, "Eli")
	sim.serveur.tirer(cabine(sim).Entree.Prendre, "Triggered", sim.serveur.parCle["joueur:Eli"])
	sim.avancer(0.2)
	assert(not dedans(sim, "Eli") and O.dernierMessage(sim, "Eli"):find("pleine"), O.dernierMessage(sim, "Eli"))
	-- Tous tiennent dans la cabine, sur son plancher, et personne n'est dans personne.
	sim.avancer(0.6)
	local centre = cabine(sim).Centre.CFrame
	for i, nom in { "Ana", "Ben", "Clo", "Dan" } do
		local p = centre:PointToObjectSpace(O.corps(sim.serveur, nom).Position)
		assert(math.abs(p.X) < 4 and p.Z > -1 and p.Z < 2.6 and math.abs(p.Y - (if i % 2 == 0 then 5 else 3)) < 0.5, `{nom} est en {p}`)
		assert(O.corps(sim.serveur, nom).CFrame.LookVector:Dot(centre.LookVector) > 0.95, nom .. " tourne le dos")
		for _, autre in { "Ana", "Ben", "Clo", "Dan" } do
			assert(autre == nom or (O.corps(sim.serveur, nom).Position - O.corps(sim.serveur, autre).Position).Magnitude > 1.9)
		end
		assert(O.donner(sim, nom, "PhotoPose") == i, "quatre poses différentes au départ")
	end
	-- Le fond et le cadre sont à tous, la pose est à soi.
	toucher(sim, "Ben", "Fond")
	sim.avancer(0.2)
	toucher(sim, "Clo", "Fond")
	toucher(sim, "Dan", "Cadre")
	toucher(sim, "Ana", "Pose")
	for _, nom in { "Ana", "Ben", "Clo", "Dan" } do
		assert(O.bouton(sim.clientDe[nom], "Fond\nRayures") and O.bouton(sim.clientDe[nom], "Cadre\nAmpoules"), nom .. " ne voit pas le choix des autres")
	end
	assert(O.donner(sim, "Ana", "PhotoPose") == 2 and O.donner(sim, "Ben", "PhotoPose") == 2 and O.donner(sim, "Clo", "PhotoPose") == 3)
	toucher(sim, "Ana", "D'accord")
	toucher(sim, "Ben", "D'accord")
	toucher(sim, "Clo", "D'accord")
	assert(etat(sim) == "choix" and O.menu(sim.clientDe.Ana)["On attend Dan."], "il manque l'accord de Dan")
	toucher(sim, "Dan", "D'accord")
	assert(etat(sim) == "photos" and not cabine(sim).Entree.Prendre.Enabled)
	assert(not O.bouton(sim.clientDe.Ana, "Fond") and O.bouton(sim.clientDe.Ana, "Pose"), "pendant les photos, seule la pose se change")
	sim.avancer(3.6) -- la première est faite, Ana change de pose pour les suivantes
	toucher(sim, "Ana", "Pose")
	O.envoyer(sim, "Ben", "PhotoFond", 1)
	sim.avancer(8)
	assert(etat(sim) == "bande")
	local reference
	for _, nom in { "Ana", "Ben", "Clo", "Dan" } do
		O.envoyer(sim, nom, "PhotoGarder")
		sim.avancer(0.1)
		local fiche = donnees(sim, nom).album[1]
		reference = reference or fiche
		assert(fiche == reference, "la même fiche pour tous")
		local _, textes = O.fenetre(sim.clientDe[nom])
		assert(textes["Ana, Ben, Clo et Dan"], nom .. " ne voit pas les quatre pseudos")
	end
	assert(reference.fond == 3 and reference.cadre == 2 and #reference.qui == 4)
	assert(table.concat(reference.qui[1].poses, ",") == "2,3,3,3", table.concat(reference.qui[1].poses, ","))
	assert(table.concat(reference.qui[4].poses, ",") == "4,4,4,4")
	return "4 bandes identiques"
end)

essai("un accord qui manque : 30 s, puis dehors, et les autres sont pris en photo sans lui", function()
	local sim = O.nouveau()
	for i, nom in { "Ana", "Ben", "Clo" } do
		sim.arriver(nom, { id = i })
	end
	sim.avancer(0.5)
	entrer(sim, "Ana")
	entrer(sim, "Ben")
	toucher(sim, "Ana", "D'accord")
	sim.avancer(10)
	entrer(sim, "Clo") -- arrivée après l'accord d'Ana : on lui demande aussi le sien
	assert(O.bouton(sim.clientDe.Clo, "D'accord") and etat(sim) == "choix")
	sim.avancer(18)
	assert(dedans(sim, "Ben") and etat(sim) == "choix")
	sim.avancer(3)
	assert(not dedans(sim, "Ben") and dedans(sim, "Ana") and dedans(sim, "Clo") and etat(sim) == "choix", "Ben sort, Clo a encore du temps")
	assert(O.dernierMessage(sim, "Ben"):find("ta place se libère"))
	toucher(sim, "Clo", "D'accord")
	assert(etat(sim) == "photos" and cabine(sim):GetAttribute("Qui") == "1,3")
end)

essai("un accord retiré arrête tout ; personne ne garde la cabine plus de 90 s sans photo", function()
	local sim = O.nouveau()
	for i, nom in { "Ana", "Ben" } do
		sim.arriver(nom, { id = i })
	end
	sim.avancer(0.5)
	entrer(sim, "Ana")
	entrer(sim, "Ben")
	toucher(sim, "Ana", "D'accord")
	toucher(sim, "Ana", "Attendez-moi !")
	toucher(sim, "Ben", "D'accord")
	sim.avancer(2)
	assert(etat(sim) == "choix" and O.donner(sim, "Ana", "PhotoAccord") == false, "Ana a changé d'avis")
	local duree = 5
	while etat(sim) ~= "libre" and duree < 100 do -- elle fait traîner : oui, non, oui, non
		O.envoyer(sim, "Ben", "PhotoAccord", false)
		O.envoyer(sim, "Ana", "PhotoAccord", duree % 2 == 0)
		sim.avancer(1)
		duree += 1
	end
	assert(duree > 80 and duree < 95, `cabine prise {duree} s`)
	assert(not dedans(sim, "Ana") and not dedans(sim, "Ben"))
	entrer(sim, "Ben")
	assert(etat(sim) == "choix", "et la cabine resert aussitôt")
end)

essai("départ, mort ou déconnexion, à chaque étape : la cabine se libère, et l'absent n'est sur aucune photo", function()
	local n = 0
	for _, etape in { "choix", "rebours", "photos", "bande" } do
		for _, fin in { "quitter", "mort", "deconnexion" } do
			for _, seul in { true, false } do
				local sim = O.nouveau()
				sim.arriver("Ana", { id = 11, sansAnimations = true })
				sim.arriver("Ben", { id = 12, sansAnimations = true })
				sim.avancer(0.5)
				entrer(sim, "Ana")
				if not seul then
					entrer(sim, "Ben")
				end
				if etape ~= "choix" then
					O.envoyer(sim, "Ana", "PhotoAccord", true)
					O.envoyer(sim, "Ben", "PhotoAccord", true)
					sim.avancer(if etape == "rebours" then 1.5 elseif etape == "photos" then 6 else 12)
				end
				assert(etat(sim) == (if etape == "rebours" then "photos" else etape))
				if fin == "quitter" then
					O.envoyer(sim, "Ana", "Quitter")
				elseif fin == "mort" then
					sim.serveur.parCle["humanoid:Ana"].Health = 0
				else
					sim.partir("Ana")
				end
				sim.avancer(0.3)
				local quoi = `{etape}, {fin}{if seul then ", seule" else ""}`
				if fin ~= "deconnexion" then
					assert(not dedans(sim, "Ana") and O.donner(sim, "Ana", "PhotoAccord") == nil, quoi)
				end
				if seul then
					assert(etat(sim) == "libre" and cabine(sim).Entree.Prendre.Enabled, quoi)
				else
					assert(cabine(sim):GetAttribute("Qui") == "12" and dedans(sim, "Ben"), quoi)
					O.envoyer(sim, "Ben", "PhotoAccord", true)
					sim.avancer(12)
					assert(etat(sim) == "bande", quoi .. " : " .. etat(sim))
					O.envoyer(sim, "Ben", "PhotoGarder")
					sim.avancer(0.1)
					local fiche = donnees(sim, "Ben").album[1]
					assert(#fiche.qui == (if etape == "bande" then 2 else 1), quoi .. " : elle est encore sur la bande")
					assert(#fiche.qui[1].poses == 4)
				end
				n += 1
			end
		end
	end
	return n .. " fins"
end)

essai("messages truqués : ni fiche, ni texte, ni numéro inconnu, et rien de ceux qui sont dehors", function()
	local sim = O.nouveau()
	sim.arriver("Ana", { id = 11, sansAnimations = true })
	sim.arriver("Mal", { id = 66, sansAnimations = true })
	sim.avancer(0.5)
	entrer(sim, "Ana")
	local photomaton = cabine(sim)
	local function sain(quoi: string)
		sim.avancer(0.5)
		assert(photomaton:GetAttribute("Fond") == 1 and photomaton:GetAttribute("Cadre") == 1 and etat(sim) == "choix", quoi)
		assert(O.donner(sim, "Ana", "PhotoPose") == 1 and O.donner(sim, "Ana", "PhotoAccord") == false, quoi)
	end
	for _, m in { "PhotoFond", "PhotoCadre", "PhotoPose" } do
		for _, v in { 0, 7, -1, 1.5, 0 / 0, math.huge, "2", true, { 2 } } :: { any } do
			O.envoyer(sim, "Ana", m, v)
			sain(`{m} {tostring(v)}`)
		end
		O.envoyer(sim, "Ana", m)
		O.envoyer(sim, "Mal", m, 2) -- il n'est pas dans la cabine
		sain(m)
	end
	for _, v in { 1, "oui", { true } } :: { any } do
		O.envoyer(sim, "Ana", "PhotoAccord", v)
		sain("accord " .. tostring(v))
	end
	local fausse = { t = 1, fond = 1, cadre = 1, qui = { { id = 1, nom = "gros mot", poses = { 1, 1, 1, 1 } } } }
	for _, nom in { "Ana", "Mal" } do
		O.envoyer(sim, nom, "PhotoGarder", fausse)
		O.envoyer(sim, nom, "PhotoEncore")
		O.envoyer(sim, nom, "PhotoSupprimer", fausse)
		O.envoyer(sim, nom, "PhotoSupprimer", 0 / 0)
		O.envoyer(sim, nom, "PhotoAlbum", fausse)
	end
	sain("fausse fiche")
	assert(#donnees(sim, "Ana").album == 0 and #donnees(sim, "Mal").album == 0, "rien n'entre dans l'album sans photo")
	-- Trop loin de la cabine, l'invite ne sert à rien.
	O.corps(sim.serveur, "Mal").CFrame = CFrame.new(0, 3, 0)
	sim.serveur.tirer(photomaton.Entree.Prendre, "Triggered", sim.serveur.parCle["joueur:Mal"])
	sim.avancer(0.3)
	assert(not dedans(sim, "Mal"))
	-- Quelqu'un qui tape comme un fou : le mur ne change pas plus de 3 fois par seconde.
	local changements = 0
	photomaton:GetAttributeChangedSignal("Fond"):Connect(function()
		changements += 1
	end)
	sim.avancer(2, function()
		O.envoyer(sim, "Ana", "PhotoFond", photomaton:GetAttribute("Fond") % 6 + 1)
	end)
	assert(changements >= 4 and changements <= 6, `{changements} fonds en 2 s`)
end)

essai("l'éclair : doux, quatre fois, jamais plus de 3 par seconde ; aucun voile en animations réduites", function()
	for _, reduit in { false, true } do
		local sim = O.nouveau()
		local ana = sim.arriver("Ana", { id = 11, mouvementReduit = reduit })
		sim.avancer(0.5)
		entrer(sim, "Ana")
		toucher(sim, "Ana", "D'accord")
		local viseur = ana.joueur.PlayerGui.Viseur
		local voile, lampe = nil, O.carte(ana).Photomaton.Lampe:FindFirstChildOfClass("PointLight")
		for _, f in viseur:GetChildren() do
			voile = if f:IsA("Frame") and f.Size == rbx.UDim2.fromScale(1, 1) and f.Name == "Frame" then f else voile
		end
		local eclats, fort, avant, lueur, chiffres = {}, 0, 0, lampe.Brightness, {}
		sim.avancer(12, function()
			local force = 1 - voile.BackgroundTransparency
			if force > avant + 0.05 then
				table.insert(eclats, sim.heure)
			end
			fort, avant = math.max(fort, force), force
			lueur = math.max(lueur, lampe.Brightness)
			for _, t in viseur:GetChildren() do
				if t:IsA("TextLabel") and t.Text ~= "" then
					chiffres[t.Text] = true
				end
			end
		end)
		assert(chiffres["3"] and chiffres["2"] and chiffres["1"], "on voit 3, 2, 1")
		assert(#eclats == (if reduit then 0 else 4) and fort <= 0.401, `{#eclats} éclairs, force {fort}`)
		for i = 2, #eclats do
			assert(eclats[i] - eclats[i - 1] > 1 / 3)
		end
		assert(math.abs(lampe.Brightness - 1) < 0.01 and (if reduit then lueur < 1.01 else lueur > 1.3 and lueur < 1.7), `la lampe monte à {lueur}`)
	end
end)

essai("encore : on refait des photos ensemble, avec un nouvel accord de chacun", function()
	local sim = O.nouveau()
	sim.arriver("Ana", { id = -1 }) -- Studio numérote ainsi les joueurs de ses essais à plusieurs
	sim.arriver("Ben", { id = 12 })
	sim.avancer(0.5)
	entrer(sim, "Ana")
	entrer(sim, "Ben")
	toucher(sim, "Ana", "D'accord")
	toucher(sim, "Ben", "D'accord")
	assert(sim.clientDe.Ana.camera.CameraType == rbx.Enum.CameraType.Scriptable, "la cabine reconnaît aussi ces joueurs-là")
	sim.avancer(11.5)
	toucher(sim, "Ana", "Encore")
	assert(etat(sim) == "choix" and dedans(sim, "Ana") and dedans(sim, "Ben"))
	assert(O.donner(sim, "Ana", "PhotoAccord") == false, "l'accord d'avant ne compte plus")
	assert(O.fenetre(sim.clientDe.Ben) and O.dernierMessage(sim, "Ben"):find("Encore"), "Ben regarde encore sa bande, il est prévenu")
	toucher(sim, "Ben", "Encore")
	assert(not O.fenetre(sim.clientDe.Ben) and etat(sim) == "choix")
	toucher(sim, "Ana", "D'accord")
	toucher(sim, "Ben", "D'accord")
	sim.avancer(11.5)
	assert(etat(sim) == "bande" and O.fenetre(sim.clientDe.Ana) and O.fenetre(sim.clientDe.Ben))
	sim.avancer(46) -- ils s'endorment devant : la cabine se libère toute seule
	assert(etat(sim) == "libre" and not dedans(sim, "Ana") and not dedans(sim, "Ben"))
end)

essai("à la manette : la croix accepte et choisit, B quitte ; la bande se ferme avec B", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { id = 11, materiel = "Gamepad" })
	local function touche(code: string)
		sim.entree("Ana", { UserInputType = rbx.Enum.UserInputType.Gamepad1, KeyCode = (rbx.Enum.KeyCode :: any)[code] })
		sim.avancer(0.4)
	end
	sim.avancer(0.5)
	entrer(sim, "Ana")
	touche("DPadDown") -- vers la rangée des choix
	touche("DPadLeft")
	touche("DPadUp")
	touche("DPadRight")
	assert(cabine(sim):GetAttribute("Fond") == 2 and cabine(sim):GetAttribute("Cadre") == 2 and O.donner(sim, "Ana", "PhotoPose") == 2, "fond, cadre, pose")
	touche("DPadDown") -- et retour
	touche("DPadUp")
	assert(etat(sim) == "photos", "la croix vers le haut : D'accord")
	sim.avancer(11.5)
	assert(O.fenetre(ana) and ana.jeu:GetService("GuiService").SelectedObject.Text == "Garder dans mon album")
	touche("ButtonB")
	assert(not O.fenetre(ana) and etat(sim) == "libre")
	entrer(sim, "Ana")
	touche("ButtonB")
	assert(etat(sim) == "libre" and not dedans(sim, "Ana"))
end)

essai("l'album à la manette : le bouton choisi se voit toujours, « Supprimer » mène à « Non », et une bande supprimée ne se repropose pas", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { id = 11, materiel = "Gamepad" })
	local function choisi(): any -- ce sur quoi A appuierait
		local objet = ana.jeu:GetService("GuiService").SelectedObject
		assert(objet and O.visible(objet), "la manette n'est sur rien, ou sur un bouton caché")
		return objet
	end
	sim.avancer(0.5)
	entrer(sim, "Ana")
	toucher(sim, "Ana", "D'accord")
	sim.avancer(11.5)
	choisi()
	toucher(sim, "Ana", "Fermer")
	sim.avancer(0.5)
	sim.appuyer("Ana", cabine(sim).Album.Voir)
	sim.avancer(0.3)
	toucher(sim, "Ana", "Garder ma dernière bande")
	choisi()
	toucher(sim, "Ana", "Ana")
	choisi()
	toucher(sim, "Ana", "Supprimer")
	assert(choisi().Text == "Non, la garder", "un deuxième appui trop rapide supprimerait la bande")
	toucher(sim, "Ana", "Non, la garder")
	choisi()
	toucher(sim, "Ana", "Supprimer")
	toucher(sim, "Ana", "Oui, la supprimer")
	choisi()
	assert(#donnees(sim, "Ana").album == 0 and not O.bouton(ana, "Garder ma dernière bande"), "à peine supprimée, elle est reproposée")
end)

essai("un album demandé trop tôt, ou une bande de l'album encore ouverte : on entre dans la cabine et on y reste", function()
	local sim = O.nouveau()
	sim.magasinLatence = 3 -- sa sauvegarde arrive lentement : l'album ne répond pas encore
	local ana = sim.arriver("Ana", { id = 11 })
	sim.avancer(0.5)
	dehors(sim, "Ana")
	sim.appuyer("Ana", cabine(sim).Album.Voir)
	sim.avancer(4)
	assert(O.dernierMessage(sim, "Ana"):find("se charge"))
	entrer(sim, "Ana")
	toucher(sim, "Ana", "D'accord")
	sim.avancer(11.5)
	toucher(sim, "Ana", "Garder dans mon album")
	assert(dedans(sim, "Ana") and O.bouton(ana, "Gardée !"), "garder sa bande l'a fait sortir")
	toucher(sim, "Ana", "Fermer")
	sim.avancer(0.5)
	sim.appuyer("Ana", cabine(sim).Album.Voir)
	sim.avancer(0.3)
	toucher(sim, "Ana", "Ana")
	sim.appuyer("Ana", cabine(sim).Entree.Prendre) -- la touche E marche aussi sous une fenêtre
	sim.avancer(1)
	assert(dedans(sim, "Ana") and not O.fenetre(ana), "à peine entrée, déjà dehors")
end)

essai("l'album : garder, plein, supprimer après confirmation, et retrouver ses bandes à la visite suivante", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { id = 11 })
	sim.arriver("Ben", { id = 12, sansAnimations = true })
	sim.avancer(0.5)
	entrer(sim, "Ana")
	entrer(sim, "Ben")
	O.envoyer(sim, "Ben", "PhotoAccord", true)
	toucher(sim, "Ana", "D'accord")
	sim.avancer(11.5)
	toucher(sim, "Ana", "Garder dans mon album")
	assert(#donnees(sim, "Ana").album == 1 and O.bouton(ana, "Gardée !"))
	toucher(sim, "Ana", "Gardée !")
	O.envoyer(sim, "Ana", "PhotoGarder")
	sim.avancer(0.2)
	assert(#donnees(sim, "Ana").album == 1, "gardée une seule fois")
	toucher(sim, "Ana", "Fermer")
	O.envoyer(sim, "Ben", "Quitter")
	sim.avancer(0.5)

	-- Onze autres bandes : l'album est plein, la nouvelle attend qu'on fasse de la place.
	local album = donnees(sim, "Ana").album
	for i = 1, 11 do
		table.insert(album, { t = 1000 * i, fond = i % 6 + 1, cadre = i % 5 + 1, qui = { { id = 900 + i, nom = "Ami" .. i, poses = { 1, 2, 3, 4 } } } })
	end
	entrer(sim, "Ana")
	toucher(sim, "Ana", "D'accord")
	sim.avancer(11.5)
	toucher(sim, "Ana", "Garder dans mon album")
	assert(#album == 12 and O.dernierMessage(sim, "Ana"):find("plein") and O.bouton(ana, "Garder dans mon album"))
	toucher(sim, "Ana", "Fermer")
	sim.avancer(0.5)

	-- L'album s'ouvre à la cabine, et depuis les réglages.
	sim.appuyer("Ana", cabine(sim).Album.Voir)
	sim.avancer(0.3)
	local _, textes = O.fenetre(ana)
	assert(textes["12 bandes sur 12"] and textes["Garder ma dernière bande"])
	toucher(sim, "Ana", "Ami3")
	assert(not ana.jeu:GetService("GuiService").TouchControlsEnabled, "le manche serait sous les boutons")
	toucher(sim, "Ana", "Fermer")
	assert(ana.jeu:GetService("GuiService").TouchControlsEnabled)
	toucher(sim, "Ana", "Réglages")
	toucher(sim, "Ana", "Mon album photo")
	toucher(sim, "Ana", "Ami3")
	_, textes = O.fenetre(ana)
	assert(textes["Ami3"] and textes["Supprimer"] and textes["Retour à l'album"] and not textes["Encore"])
	toucher(sim, "Ana", "Supprimer")
	assert(#album == 12, "un seul appui ne supprime rien")
	toucher(sim, "Ana", "Non, la garder")
	toucher(sim, "Ana", "Supprimer")
	toucher(sim, "Ana", "Oui, la supprimer")
	assert(#album == 11, "supprimée")
	for _, fiche in album do
		assert(fiche.t ~= 3000, "c'est la bonne qui est partie")
	end
	_, textes = O.fenetre(ana)
	assert(textes["11 bandes sur 12"], "on revient à l'album")
	O.envoyer(sim, "Ana", "PhotoSupprimer", 3000) -- deuxième appui en retard
	sim.avancer(0.2)
	assert(#album == 11)
	toucher(sim, "Ana", "Garder ma dernière bande")
	assert(#album == 12 and not O.bouton(ana, "Garder ma dernière bande"))

	-- Un album plein, avec douze voisins différents, se garde bien (Roblox refuse une sauvegarde qui déclare plus de 4 comptes), et la bande
	-- revient à la visite suivante, sur un autre serveur.
	sim.partir("Ana")
	sim.avancer(1)
	assert(#sim.magasin.Joueurs_v1.j_11.album == 12)
	local suite = O.nouveau({ magasin = sim.magasin })
	suite.arriver("Ana", { id = 11 })
	suite.avancer(1)
	assert(#donnees(suite, "Ana").album == 12)
	suite.appuyer("Ana", cabine(suite).Album.Voir)
	suite.avancer(0.3)
	suite.toucher("Ana", O.bouton(suite.clientDe.Ana, "Ana et Ben"))
	suite.avancer(1)
	_, textes = O.fenetre(suite.clientDe.Ana)
	assert(textes["Ana et Ben"], "la bande de l'autre jour se redessine")
end)

essai("une sauvegarde d'avant le photomaton, sans album, marche toujours", function()
	local sim = O.nouveau()
	sim.magasin.Joueurs_v1 = { j_11 = { pieces = 77, tickets = 3, lots = {} } }
	local ana = sim.arriver("Ana", { id = 11 })
	sim.avancer(1)
	assert(O.donner(sim, "Ana", "Pieces") == 77 and #donnees(sim, "Ana").album == 0)
	sim.appuyer("Ana", cabine(sim).Album.Voir)
	sim.avancer(0.3)
	local _, textes = O.fenetre(ana)
	for t in textes do
		if t:find("vide") then
			return t
		end
	end
	error("l'album vide n'explique rien")
end)

essai("la bande : quatre photos, tous les personnages ; un absent est refabriqué, ou laisse une silhouette", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { id = 11 })
	sim.avancer(0.5)
	donnees(sim, "Ana").album[1] = { t = os.time(), fond = 6, cadre = 1, qui = { { id = 11, nom = "Ana", poses = { 1, 2, 3, 4 } }, { id = 99, nom = "Zoé", poses = { 4, 3, 2, 1 } } } }
	ana.jouer(function(env) -- Ana regarde son album à la première personne : Roblox cache son corps et son visage
		env.Instance.new("Decal").Parent = ana.parCle["perso:Ana"].Head
		for _, o in ana.parCle["perso:Ana"]:GetDescendants() do
			if o:IsA("BasePart") or o:IsA("Decal") then
				o.LocalTransparencyModifier = 1
			end
		end
	end)
	local function ouvrir(): { any }
		sim.appuyer("Ana", cabine(sim).Album.Voir)
		sim.avancer(0.2)
		sim.toucher("Ana", O.bouton(ana, "Ana et Zoé"))
		sim.avancer(0.2)
		local mondes = {}
		for _, o in ana.joueur.PlayerGui.Fete:GetDescendants() do
			if o:IsA("WorldModel") then
				table.insert(mondes, o)
			end
		end
		assert(#mondes == 4, `{#mondes} photos`)
		return mondes
	end
	local function noms(monde: any): string
		local t = {}
		for _, m in monde:GetChildren() do
			if m:IsA("Model") then
				table.insert(t, m.Name)
			end
		end
		table.sort(t)
		return table.concat(t, ",")
	end
	for _, monde in ouvrir() do
		assert(noms(monde) == "Ana,Silhouette", "tout de suite : " .. noms(monde))
		for _, o in monde:GetDescendants() do
			assert(not o:IsA("BasePart") or o.Anchored, "une pièce tomberait")
			assert(not (o:IsA("BasePart") or o:IsA("Decal")) or o.LocalTransparencyModifier == 0, o.Name .. " ne se voit pas sur la photo")
			assert(not (o:IsA("Constraint") or o:IsA("JointInstance") or o:IsA("LuaSourceContainer") or o:IsA("Animator")), o.ClassName .. " reste dans la photo")
		end
	end
	sim.avancer(1)
	for _, o in ana.joueur.PlayerGui.Fete:GetDescendants() do
		assert(not (o:IsA("Model") and o.Name == "Silhouette"), "Zoé est arrivée")
	end
	assert(sim.clientDe.Ana.parCle["perso:Ana"].Parent == ana.jeu.Workspace, "le vrai personnage n'a pas bougé")
	toucher(sim, "Ana", "Fermer")
	sim.corpsEnPanne = true
	local mondes = ouvrir()
	sim.avancer(2)
	assert(noms(mondes[1]) == "Ana,Silhouette", "Roblox ne répond pas : la silhouette reste")
	toucher(sim, "Ana", "Fermer")
	assert(#ana.joueur.PlayerGui.Fete:GetDescendants() > 0)
	for _, o in ana.joueur.PlayerGui.Fete:GetDescendants() do
		assert(not o:IsA("WorldModel"), "la bande fermée est détruite")
	end
end)

essai("enregistrer l'image : partage, galerie si le partage est interdit, et un mot simple si Roblox refuse", function()
	for _, cas in { "partage", "galerie", "refusee", "muette", "panne" } do
		local sim = O.nouveau()
		local ana = sim.arriver("Ana", { id = 11 })
		sim.avancer(0.5)
		entrer(sim, "Ana")
		toucher(sim, "Ana", "D'accord")
		sim.avancer(11.5)
		sim.partageInterdit = cas == "galerie"
		sim.capture = if cas == "partage" or cas == "galerie" then nil else cas
		sim.toucher("Ana", O.bouton(ana, "Enregistrer l'image"))
		sim.avancer(0.1)
		local gui, roblox = ana.joueur.PlayerGui, ana.jeu:GetService("StarterGui")
		assert(gui.Capture.Enabled and gui.Capture:FindFirstChild("Bande", true), "la bande passe en grand le temps de l'image")
		assert(roblox:GetCore("TopbarEnabled") == false, "la discussion de Roblox serait sur l'image")
		sim.avancer(if cas == "muette" then 6 else 1)
		assert(not gui.Capture.Enabled and gui.Fete:FindFirstChild("Bande", true) and O.fenetre(ana), cas .. " : la bande revient à sa place")
		assert(roblox:GetCore("TopbarEnabled") == true, cas .. " : la discussion et le menu de Roblox reviennent")
		local d = sim.demandes[#sim.demandes]
		if cas == "partage" or cas == "galerie" then
			assert(d and d.genre == cas and d.joueur == "Ana", cas)
		else
			assert(not d and O.menu(ana)["Roblox n'a pas pu enregistrer l'image. Fais une capture d'écran de la bande !"], cas)
		end
		assert(dedans(sim, "Ana"), "et on est toujours dans la cabine")
	end
	-- Sortie de la cabine en pleine capture : rien ne casse, l'écran revient.
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { id = 11 })
	sim.avancer(0.5)
	entrer(sim, "Ana")
	toucher(sim, "Ana", "D'accord")
	sim.avancer(11.5)
	sim.toucher("Ana", O.bouton(ana, "Enregistrer l'image"))
	sim.avancer(0.1)
	O.envoyer(sim, "Ana", "Quitter")
	sim.avancer(1)
	assert(not ana.joueur.PlayerGui.Capture.Enabled and not dedans(sim, "Ana") and not ana.joueur.PlayerGui.Capture:FindFirstChild("Bande", true))
	assert(ana.jeu:GetService("StarterGui"):GetCore("TopbarEnabled") == true, "la discussion et le menu de Roblox reviennent")
end)

return essais

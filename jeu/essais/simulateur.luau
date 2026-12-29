-- Essais du simulateur lui-même : s'il ment, tous les autres essais mentent avec lui.
local rbx = require("@lune/roblox")
local creerSim = require("../simulateur")
local O = require("./outils")
local CFrame, V, V2, Enum = rbx.CFrame, rbx.Vector3.new, rbx.Vector2.new, rbx.Enum

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
-- La carte, sans les scripts du jeu : ces essais ne doivent dépendre que du simulateur.
local function vide(options: any?): any
	local sim = creerSim(O.fichier, options)
	sim.attendus = {}
	local arriver = sim.arriver
	function sim.arriver(nom: string, o: any): any
		o = o or {}
		o.sansAnimations = true
		return arriver(nom, o)
	end
	return sim
end
-- L'erreur attendue doit venir, et dire ce qui ne va pas.
local function refuse(motif: string, f: () -> ())
	local ok, e = pcall(f)
	assert(not ok, `aurait dû être refusé : {motif}`)
	assert(tostring(e):find(motif, 1, true), `refusé pour une autre raison : {e}`)
end
local function pres(a: any, b: any, tolerance: number?): boolean
	return (if type(a) == "number" then math.abs(a - b) else (a - b).Magnitude) < (tolerance or 1e-3)
end

essai("recopie : ce que fait le serveur arrive chez les joueurs, ce que fait un joueur reste chez lui", function()
	local sim = vide()
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	local serveur = sim.serveur
	local modele, piece = serveur.jouer(function(env)
		local modele = env.Instance.new("Model")
		modele.Name = "Neuf"
		local piece = env.Instance.new("Part")
		piece.Name, piece.Size, piece.CFrame = "Neuve", V(1, 2, 3), CFrame.new(5, 6, 7)
		piece:SetAttribute("Couleur", "rose")
		piece:AddTag("Etiquette neuve")
		piece.Parent = modele
		modele.PrimaryPart = piece
		modele.Parent = env.workspace
		return modele, piece
	end)
	for _, client in { ana, ben } do
		local vu = client.jeu.Workspace.Neuf
		assert(vu ~= modele and vu.PrimaryPart == vu.Neuve, "chacun a sa copie, reliée à ses propres pièces")
		assert(vu.Neuve.Size == V(1, 2, 3) and vu.Neuve.CFrame.Position == V(5, 6, 7) and vu.Neuve:GetAttribute("Couleur") == "rose")
		assert(client.jeu:GetService("CollectionService"):GetTagged("Etiquette neuve")[1] == vu.Neuve, "les étiquettes suivent")
	end

	-- Écrire, seulement si la valeur change
	local chezAna, changements = ana.jeu.Workspace.Neuf.Neuve, 0
	for _, objet in { piece, chezAna } do
		objet:GetPropertyChangedSignal("Transparency"):Connect(function()
			changements += 1
		end)
	end
	piece.Transparency, piece.Transparency = 0.5, 0.5
	assert(chezAna.Transparency == 0.5 and changements == 2, "une annonce de chaque côté pour une seule vraie valeur")
	piece:SetAttribute("Couleur", "jaune")
	piece:RemoveTag("Etiquette neuve")
	assert(chezAna:GetAttribute("Couleur") == "jaune" and not chezAna:HasTag("Etiquette neuve"))
	chezAna.Transparency = 1
	assert(piece.Transparency == 0.5 and ben.jeu.Workspace.Neuf.Neuve.Transparency == 0.5, "ce que fait Ana reste chez elle")
	piece:PivotTo(CFrame.new(0, 50, 0))
	assert(chezAna.Position == V(0, 50, 0))

	-- Déplacer, cacher, montrer, copier, détruire
	piece.Parent = serveur.jeu:GetService("ReplicatedStorage")
	assert(ana.jeu:GetService("ReplicatedStorage").Neuve == chezAna, "déplacé, pas refait")
	piece.Parent = serveur.jeu:GetService("ServerStorage")
	assert(chezAna.Parent == nil and #ana.jeu:GetService("ServerStorage"):GetChildren() == 0, "ServerStorage ne se montre pas")
	piece.Parent = modele
	local copie = modele:Clone()
	copie.Name = "Copie"
	assert(ana.jeu.Workspace:FindFirstChild("Copie") == nil and copie.PrimaryPart == copie.Neuve, "un clone reste caché tant qu'il n'est pas rangé")
	copie.Parent = serveur.jeu.Workspace
	local clo = sim.arriver("Clo")
	for _, client in { ana, ben, clo } do
		assert(client.jeu.Workspace.Copie.Neuve:GetAttribute("Couleur") == "jaune", "Clo arrive plus tard et voit l'état du moment")
	end
	copie:ClearAllChildren()
	modele:Destroy()
	for _, client in sim.clients do
		assert(#client.jeu.Workspace.Copie:GetChildren() == 0 and not client.jeu.Workspace:FindFirstChild("Neuf"))
	end
	refuse("verrouillé", function()
		modele.Parent = serveur.jeu.Workspace
	end)

	-- Debout, c'est l'appareil du joueur qui commande son corps, sauf si le serveur l'a ancré.
	local corps, ici = O.corps(serveur, "Ana"), O.corps(ana, "Ana")
	ici.CFrame = CFrame.new(10, 3, 10)
	sim.avancer(0.1)
	assert(pres(corps.Position, V(10, 3, 10)) and pres(O.corps(ben, "Ana").Position, V(10, 3, 10)))
	corps.Anchored = true
	corps.Parent:PivotTo(CFrame.new(-20, 3, 0))
	ici.CFrame = CFrame.new(99, 3, 99)
	sim.avancer(0.1)
	for _, monde in { serveur, ana, ben } do
		assert(pres(O.corps(monde, "Ana").Position, V(-20, 3, 0)), "ancré par le serveur : il ne bouge plus")
	end
	return nil
end)

essai("corps R15 : membres, articulations, objets tenus, poses, mort et retour", function()
	local sim = vide()
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	local serveur = sim.serveur
	local perso, humanoid = serveur.parCle["perso:Ana"], serveur.parCle["humanoid:Ana"]
	local membres = 0
	for _, objet in perso:GetChildren() do
		membres += if objet:IsA("MeshPart") then 1 else 0
	end
	assert(membres == 15 and humanoid.RootPart == perso.PrimaryPart and humanoid.RigType == Enum.HumanoidRigType.R15)
	assert(perso.RightHand.RightGripAttachment and perso.Head.HatAttachment and perso.UpperTorso.BodyBackAttachment and humanoid.Animator)
	assert(perso.RightUpperArm:FindFirstChildOfClass("AnimationConstraint").Name == "RightShoulder" and not perso:FindFirstChildWhichIsA("Motor6D", true))
	perso:PivotTo(CFrame.new(30, 3, 0) * CFrame.Angles(0, math.pi / 2, 0))
	assert(pres(perso.LeftFoot.Position.Y - perso.LeftFoot.Size.Y / 2, 0), "les pieds touchent le sol")
	assert(pres(perso.Head.Position, V(30, 4.6, 0), 0.5) and pres(perso.RightHand.Position.Z, -1.5, 0.1), "les membres suivent la racine")
	assert(pres(ben.parCle["perso:Ana"].Head.Position, perso.Head.Position))

	-- Un outil : la soudure RightGrip le met dans la main, chez tout le monde, bras levé.
	serveur.jouer(function(env)
		local outil, poignee, bout = env.Instance.new("Tool"), env.Instance.new("Part"), env.Instance.new("Part")
		poignee.Name, poignee.Size, bout.Name = "Handle", V(0.4, 0.4, 0.4), "Bout"
		bout.CFrame = CFrame.new(0, 2, 0)
		poignee.Parent, bout.Parent, outil.Name, outil.Grip = outil, outil, "Megaphone", CFrame.new(0, -0.5, 0)
		local soudure = env.Instance.new("WeldConstraint")
		soudure.Part0, soudure.Part1, soudure.Parent = poignee, bout, poignee
		humanoid:EquipTool(outil)
		assert(not outil.Parent, "Roblox ignore un outil rangé nulle part")
		outil.Parent = env.game:GetService("Players").Ana.Backpack
		humanoid:EquipTool(outil)
	end)
	local main, tenu = ben.parCle["perso:Ana"].RightHand, ben.parCle["perso:Ana"].Megaphone
	assert(pres((tenu.Handle.CFrame * tenu.Grip).Position, main.RightGripAttachment.WorldPosition), "la main tient la poignée par son point Grip")
	assert(pres((tenu.Bout.Position - tenu.Handle.Position).Magnitude, 2), "ce qui est soudé à la poignée suit")
	assert(main.Position.Y > 3, "bras levé")
	humanoid:UnequipTools()
	assert(serveur.parCle["joueur:Ana"].Backpack:FindFirstChild("Megaphone") and not ben.parCle["perso:Ana"]:FindFirstChild("Megaphone"))

	-- IKControl : la main atteint sa cible, même mobile, et s'arrête au bout du bras.
	local cible = serveur.jouer(function(env)
		local part, attache, ik = env.Instance.new("Part"), env.Instance.new("Attachment"), env.Instance.new("IKControl")
		part.Name, part.Anchored, part.CFrame = "Cible", true, perso.RightUpperArm.CFrame * CFrame.new(0.2, 0.3, -1.3)
		attache.Parent, part.Parent = part, env.workspace
		ik.Type, ik.EndEffector, ik.ChainRoot, ik.Target = env.Enum.IKControlType.Position, perso.RightHand, perso.RightUpperArm, attache
		ik.SmoothTime, ik.Parent = 0, humanoid
		return part
	end)
	assert(pres(ben.parCle["perso:Ana"].RightHand.Position, cible.Position, 0.01), "la main est sur la cible chez Ben")
	cible.CFrame += V(0, 0.4, 0)
	assert(pres(perso.RightHand.Position, cible.Position, 0.01) and pres(perso.RightLowerArm.Size.Y, 1.052))
	cible.CFrame += V(0, 50, 0)
	assert((perso.RightHand.Position - perso.RightUpperArm.Position).Magnitude < 2.5, "le bras ne s'étire pas")
	humanoid.IKControl:Destroy()
	assert(perso.RightHand.Position.Y < 2.5, "bras rendu")

	-- Assis : jambes pliées ; l'écriture de Transform ne tient qu'une image.
	serveur.jouer(function(env)
		local siege = env.Instance.new("Seat")
		siege.Anchored, siege.CFrame, siege.Parent = true, CFrame.new(-50, 5, 0), env.workspace
		siege:Sit(humanoid)
	end)
	local assis = ben.parCle["perso:Ana"]
	assert(pres(assis.HumanoidRootPart.Position, V(-50, 7, 0)) and assis.LeftUpperLeg.Position.Y > assis.LeftFoot.Position.Y + 0.9 and pres(assis.LeftUpperLeg.CFrame.UpVector.Y, 0), "cuisse à plat")
	assert(serveur.parCle["humanoid:Ana"].Sit and assis.Humanoid.SeatPart.Occupant == assis.Humanoid)
	local clo = sim.arriver("Clo")
	assert(clo.parCle["humanoid:Ana"].Sit and pres(O.corps(clo, "Ana").Position, V(-50, 7, 0)), "Clo arrive et la voit déjà assise")
	sim.sauter("Ana")
	sim.avancer(0.2)
	local avant = assis.RightHand.Position
	assis.RightUpperArm.RightShoulder.Transform = CFrame.Angles(math.pi / 2, 0, 0)
	assert(not pres(assis.RightHand.Position, avant), "Transform bouge le bras")
	sim.avancer(sim.pas)
	assert(pres(assis.RightHand.Position - assis.HumanoidRootPart.Position, avant - assis.HumanoidRootPart.Position, 0.2), "à refaire à chaque image")

	-- Mort une seule fois, puis un corps neuf au bout de RespawnTime.
	local morts = 0
	humanoid.Died:Connect(function()
		morts += 1
	end)
	humanoid:TakeDamage(30)
	assert(humanoid.Health == 70 and ana.parCle["humanoid:Ana"].Health == 70 and morts == 0)
	humanoid.Health = -5
	humanoid.Health = 0
	assert(humanoid.Health == 0 and morts == 1)
	local attente = serveur.jeu:GetService("Players").RespawnTime
	sim.avancer(attente - 0.1)
	assert(serveur.parCle["perso:Ana"] == perso)
	sim.avancer(0.2)
	assert(serveur.parCle["perso:Ana"] ~= perso and perso.Parent == nil and ana.joueur.Character == ana.parCle["perso:Ana"])
	return nil
end)

essai("signaux, tâches et mouvements (Tween)", function()
	local sim, suite = vide(), {}
	local function note(mot: string)
		table.insert(suite, mot)
	end
	local function dit(): string
		local mots = table.concat(suite, " ")
		table.clear(suite)
		return mots
	end

	-- Signaux
	sim.serveur.jouer(function(env)
		local evenement = env.Instance.new("BindableEvent")
		local lien = evenement.Event:Connect(function(x)
			note("connect" .. x)
		end)
		evenement.Event:Once(function(x)
			note("once" .. x)
		end)
		env.task.spawn(function()
			note("wait" .. evenement.Event:Wait())
		end)
		evenement:Fire(1)
		lien:Disconnect()
		assert(not lien.Connected)
		evenement:Fire(2)
		evenement.Event:Connect(function()
			note("jamais")
		end)
		evenement:Destroy()
		evenement:Fire(3)
	end)
	assert(dit() == "connect1 once1 wait1", "Destroy coupe les signaux")

	-- Tâches
	sim.serveur.jouer(function(env)
		local task = env.task
		task.defer(note, "defer")
		task.delay(0.2, note, "delay")
		local annule = task.delay(0.1, note, "annulé")
		task.spawn(function(mot)
			note(mot)
			local dt = task.wait(0.1)
			note(if dt >= 0.1 and dt < 0.14 then "wait" else "wait " .. dt)
		end, "spawn")
		task.cancel(annule)
		note("fin")
	end)
	assert(dit() == "spawn fin defer")
	sim.avancer(0.3)
	local dits = dit()
	assert(dits == "wait delay", dits)
	refuse("panne exprès", function()
		sim.serveur.jouer(function(env)
			pcall(function()
				env.task.spawn(error, "panne exprès") -- comme dans Roblox, ce pcall n'attrape pas l'erreur d'une autre tâche
			end)
		end)
	end)

	-- Mouvements
	local piece, cadre, mouvement
	sim.serveur.jouer(function(env)
		piece, cadre = env.Instance.new("Part"), env.Instance.new("Frame")
		piece.Color, piece.CFrame = env.Color3.new(0, 0, 0), env.CFrame.new(0, 0, 0)
		local TweenService, info = env.game:GetService("TweenService"), env.TweenInfo.new(1, env.Enum.EasingStyle.Linear)
		TweenService:Create(piece, info, {
			Transparency = 1,
			CFrame = env.CFrame.new(10, 0, 0) * env.CFrame.Angles(0, math.pi / 2, 0),
			Size = V(5, 5, 5),
			Color = env.Color3.new(1, 1, 1),
		}):Play()
		local parti = env.Instance.new("Part")
		TweenService:Create(cadre, info, { Position = env.UDim2.new(1, 100, 0, 0), AnchorPoint = V2(1, 0.5) }):Play()
		parti:Destroy()
	end)
	sim.avancer(0.5)
	assert(pres(piece.Transparency, 0.5, 0.04) and pres(piece.Position, V(5, 0, 0), 0.4) and pres(piece.Color.R, 0.5, 0.04))
	assert(pres(piece.CFrame.LookVector, V(-math.sqrt(0.5), 0, -math.sqrt(0.5)), 0.05), "la rotation aussi est progressive")
	assert(pres(cadre.Position.X.Scale, 0.5, 0.04) and pres(cadre.AnchorPoint, V2(0.5, 0.25), 0.04))
	sim.avancer(0.6)
	assert(piece.Transparency == 1 and piece.Position == V(10, 0, 0) and piece.Size == V(5, 5, 5), "juste à la valeur finale")
	local function lancer(info: { any }): any
		return sim.serveur.jouer(function(env)
			piece.Transparency = 0
			mouvement = env.game:GetService("TweenService"):Create(piece, env.TweenInfo.new(table.unpack(info, 1, 6)), { Transparency = 1 })
			mouvement.Completed:Connect(function(etat)
				note(etat.Name)
			end)
			mouvement:Play()
			return mouvement
		end)
	end
	-- À mi-temps, dans le sens Out
	for style, attendu in { Sine = math.sqrt(0.5), Quad = 0.75, Cubic = 0.875, Back = 1.08770, Bounce = 0.765625, Elastic = 1.015625 } do
		lancer({ 1, Enum.EasingStyle[style], Enum.EasingDirection.Out })
		sim.avancer(0.5)
		assert(pres(piece.Transparency, attendu), `{style} : {piece.Transparency} au lieu de {attendu}`)
		sim.avancer(0.6)
		assert(piece.Transparency == 1, style)
	end
	assert(dit() == string.rep("Completed ", 5) .. "Completed")
	lancer({ 0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 1, true, 0.3 }) -- attend 0,3 s, puis deux allers-retours
	sim.avancer(0.25)
	assert(piece.Transparency == 0 and mouvement.PlaybackState == Enum.PlaybackState.Delayed)
	sim.avancer(0.55)
	assert(piece.Transparency > 0.9 and mouvement.PlaybackState == Enum.PlaybackState.Playing, "bout du premier aller")
	sim.avancer(1.4)
	assert(suite[1] == nil and pres(piece.Transparency, 0.2, 0.05), "presque revenu")
	sim.avancer(0.2)
	assert(dit() == "Completed" and piece.Transparency == 0, "revenu au départ")
	lancer({ 1, Enum.EasingStyle.Linear })
	sim.avancer(0.5)
	mouvement:Pause()
	sim.avancer(1)
	assert(pres(piece.Transparency, 0.5, 0.04) and suite[1] == nil, "en pause")
	mouvement:Play()
	sim.avancer(0.2)
	mouvement:Cancel()
	assert(pres(piece.Transparency, 0.7, 0.05) and dit() == "Cancelled", "annulé : il reste où il est")
	return nil
end)

essai("commandes : clavier, souris, doigt, manette, boutons de l'écran", function()
	local sim = vide()
	local ana = sim.arriver("Ana", { ecran = V2(1000, 500) })
	local uis, vues = ana.jeu:GetService("UserInputService"), {}
	local function dit(): string
		local mots = table.concat(vues, " ")
		table.clear(vues)
		return mots
	end
	local reponse
	ana.jouer(function(env)
		for _, nom in { "InputBegan", "InputChanged", "InputEnded" } do
			uis[nom]:Connect(function(entree, pris)
				local touche = if entree.KeyCode == env.Enum.KeyCode.Unknown then entree.UserInputType.Name else entree.KeyCode.Name
				table.insert(vues, `{nom}:{touche}{if pris then ":pris" else ""}`)
			end)
		end
		uis:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			table.insert(vues, uis.PreferredInput.Name)
		end)
		env.game:GetService("ContextActionService"):BindAction("Tirer", function(nom, etat, entree)
			table.insert(vues, `{nom}:{etat.Name}:{entree.KeyCode.Name}`)
			return reponse
		end, false, env.Enum.KeyCode.E, env.Enum.UserInputType.Touch)
	end)
	sim.entree("Ana", { KeyCode = Enum.KeyCode.Q })
	assert(dit() == "InputBegan:Q InputEnded:Q", "un appui bref")
	sim.entree("Ana", { KeyCode = Enum.KeyCode.E, prisParInterface = true })
	assert(dit() == "InputBegan:E:pris InputEnded:E:pris", "tapé dans un champ de texte : l'action ne reçoit rien")
	sim.entree("Ana", { KeyCode = Enum.KeyCode.E, etat = "Begin" })
	assert(dit() == "Tirer:Begin:E InputBegan:E:pris" and uis:IsKeyDown(Enum.KeyCode.E), "l'action garde l'appui")
	ana.jeu:GetService("ContextActionService"):UnbindAction("Tirer")
	assert(dit() == "Tirer:Cancel:Unknown", "déliée pendant l'appui")
	sim.entree("Ana", { KeyCode = Enum.KeyCode.E, etat = "End" })
	assert(dit() == "InputEnded:E" and not uis:IsKeyDown(Enum.KeyCode.E))
	sim.entree("Ana", { UserInputType = Enum.UserInputType.MouseMovement, Position = V2(300, 200) })
	assert(dit() == "InputChanged:MouseMovement" and uis:GetMouseLocation() == V2(300, 258), "GetMouseLocation compte la barre du haut")
	refuse("sim.materiel", function()
		sim.entree("Ana", { UserInputType = Enum.UserInputType.Touch, Position = V2(1, 1) })
	end)
	assert(not uis.TouchEnabled and uis.MouseEnabled)
	sim.materiel("Ana", "Touch")
	assert(dit() == "Touch" and uis.TouchEnabled and not uis.MouseEnabled and uis.PreferredInput == Enum.PreferredInput.Touch)
	reponse = Enum.ContextActionResult.Pass
	ana.jeu:GetService("ContextActionService"):BindAction("Viser", function(nom)
		table.insert(vues, nom)
		return reponse
	end, false, Enum.UserInputType.Touch)
	sim.entree("Ana", { UserInputType = Enum.UserInputType.Touch, Position = V2(1, 1) })
	assert(dit() == "Viser InputBegan:Touch Viser InputEnded:Touch", "Pass laisse passer l'appui")

	-- Boutons de l'écran
	local bouton, cadre, ecran
	ana.jouer(function(env)
		ecran, cadre, bouton = env.Instance.new("ScreenGui"), env.Instance.new("Frame"), env.Instance.new("TextButton")
		cadre.Position, cadre.Size = env.UDim2.new(0.5, 0, 0, 10), env.UDim2.fromScale(0.5, 0.5)
		bouton.AnchorPoint, bouton.Position, bouton.Size = V2(1, 0), env.UDim2.fromScale(1, 0), env.UDim2.fromOffset(100, 40)
		cadre.Parent, bouton.Parent, ecran.Parent = ecran, cadre, env.game:GetService("Players").LocalPlayer.PlayerGui
		bouton.Activated:Connect(function(entree, clics)
			table.insert(vues, `bouton {entree.UserInputType.Name} {clics}`)
		end)
		bouton:GetPropertyChangedSignal("GuiState"):Connect(function()
			table.insert(vues, bouton.GuiState.Name)
		end)
	end)
	assert(cadre.AbsoluteSize == V2(500, 221) and bouton.AbsolutePosition == V2(900, 10), "place calculée sous la barre du haut")
	sim.toucher("Ana", bouton)
	assert(dit() == "InputBegan:Touch:pris Press InputEnded:Touch:pris Idle bouton Touch 0")
	for _, cas in { { cadre, "Visible" }, { ecran, "Enabled" }, { bouton, "Interactable" } } do
		cas[1][cas[2]] = false
		refuse(cas[2], function()
			sim.toucher("Ana", bouton)
		end)
		cas[1][cas[2]] = true
	end
	local GuiService = ana.jeu:GetService("GuiService")
	GuiService:Select(ecran)
	assert(GuiService.SelectedObject == bouton)
	assert(GuiService.TouchControlsEnabled and GuiService.TopbarInset.Height == 58 and GuiService.TopbarInset.Max.X == 1000)
	return nil
end)

essai("caméra, rayons et volumes", function()
	local sim = vide()
	local ana = sim.arriver("Ana", { ecran = V2(1000, 500) })
	local camera, monde = ana.camera, ana.jeu.Workspace
	local cible, vitre = ana.jouer(function(env) -- à 1000 studs de haut, loin de la carte
		local cible, vitre = env.Instance.new("Part"), env.Instance.new("Part")
		cible.Size, cible.CFrame, cible.Parent = V(4, 4, 4), CFrame.new(0, 1000, -20) * CFrame.Angles(0, math.pi / 4, 0), env.workspace
		vitre.Size, vitre.CFrame, vitre.Parent = V(10, 10, 1), CFrame.new(0, 1000, -10), env.workspace
		return cible, vitre
	end)
	camera.CFrame = CFrame.new(0, 1000, 0)
	assert(camera.ViewportSize == V2(1000, 500))
	local milieu = camera:ViewportPointToRay(500, 250)
	assert(pres(milieu.Direction, V(0, 0, -1)) and pres(milieu.Origin, V(0, 1000, 0)))
	assert(pres(camera:ScreenPointToRay(500, 250 - 58).Direction, milieu.Direction), "ScreenPointToRay compte sous la barre du haut")
	local vu, visible = camera:WorldToViewportPoint(V(3, 1001, -20))
	assert(visible and pres(vu.Z, 20) and pres(camera:ViewportPointToRay(vu.X, vu.Y).Direction, V(3, 1, -20).Unit), "aller et retour")
	assert(not select(2, camera:WorldToViewportPoint(V(0, 1000, 5))), "derrière la caméra")

	local direction = milieu.Direction * 100
	assert(monde:Raycast(milieu.Origin, direction).Instance == vitre)
	vitre.CanQuery = false
	assert(monde:Raycast(milieu.Origin, direction).Instance == vitre, "CanQuery ne compte que si CanCollide est faux")
	vitre.CanCollide = false
	local touche = monde:Raycast(milieu.Origin, direction)
	assert(touche.Instance == cible and pres(touche.Distance, 20 - 2 * math.sqrt(2)), "l'arête de la pièce tournée")
	assert(monde:Raycast(milieu.Origin, milieu.Direction * 10) == nil, "trop court")
	assert(pres(monde:Raycast(V(0, 1100, -20), V(0, -200, 0)).Normal, V(0, 1, 0)))
	local filtre = ana.env.RaycastParams.new()
	filtre.FilterDescendantsInstances = { cible }
	assert(monde:Raycast(milieu.Origin, direction, filtre) == nil)
	filtre.FilterType = Enum.RaycastFilterType.Include
	assert(monde:Raycast(milieu.Origin, direction, filtre).Instance == cible)
	refuse("n'existe pas dans RaycastParams", function()
		(filtre :: any).FilterDescendants = {}
	end)

	local dedans = ana.env.OverlapParams.new()
	dedans.FilterType, dedans.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { cible }
	assert(#monde:GetPartBoundsInRadius(V(0, 1005, -20), 3.1, dedans) == 1 and #monde:GetPartBoundsInRadius(V(0, 1005, -20), 2.9, dedans) == 0)
	assert(#monde:GetPartBoundsInBox(CFrame.new(3.5, 1000, -20), V(2, 1, 1), dedans) == 1)
	assert(#monde:GetPartBoundsInBox(CFrame.new(3.5, 1000, -17.5), V(2, 1, 1), dedans) == 0, "à côté du coin, pas dedans")
	assert(monde:GetPartsInPart(vitre)[1] == nil)
	vitre.Position = V(0, 1000, -18)
	assert(monde:GetPartsInPart(vitre)[1] == cible)
	return nil
end)

essai("joueurs : amis, voix et portée", function()
	local sim = vide()
	local reglages = sim.serveur.jeu:GetService("VoiceChatService")
	reglages.DefaultDistanceAttenuation, reglages.UseAudioApi = Enum.VoiceChatDistanceAttenuationType.Inverse, Enum.AudioApiRollout.Automatic
	refuse("UseAudioApi", function()
		sim.arriver("Ana", { micro = true })
	end)
	reglages.UseAudioApi = Enum.AudioApiRollout.Enabled
	local ana = sim.arriver("Ana", { id = 101, amis = { 102 }, micro = true })
	local ben, clo = sim.arriver("Ben", { id = 102, micro = true }), sim.arriver("Clo", { id = 103 })
	local surServeur = sim.serveur.parCle["joueur:Ana"]
	assert(surServeur:IsFriendsWithAsync(102) and not surServeur:IsFriendsWithAsync(103))
	assert(ben.joueur:IsFriendsWith(101) and #ben.joueur:GetFriendsInServerAsync() == 1, "l'amitié va dans les deux sens")
	sim.amisEnPanne = true
	refuse("panne simulée", function()
		surServeur:IsFriendsWithAsync(102)
	end)

	-- Ana parle. Ben est à 5 studs, puis à 50.
	local micro, emetteur = ben.parCle["joueur:Ana"].AudioDeviceInput, ben.parCle["perso:Ana"].AudioEmitter
	assert(emetteur.Wire.SourceInstance == micro and ana.camera.AudioListener and not clo.parCle["joueur:Clo"]:FindFirstChild("AudioDeviceInput"))
	local auMicro, aOreille = ben.jouer(function(env)
		local mesures = {}
		for _, source in { micro, ben.camera.AudioListener } do
			local mesure, fil = env.Instance.new("AudioAnalyzer"), env.Instance.new("Wire")
			fil.SourceInstance, fil.TargetInstance, fil.Parent, mesure.Parent = source, mesure, mesure, source
			table.insert(mesures, mesure)
		end
		return mesures[1], mesures[2]
	end)
	ben.camera.CFrame = CFrame.new(O.corps(ben, "Ana").Position + V(0, 0, 5))
	assert(auMicro.RmsLevel == 0 and aOreille.RmsLevel == 0)
	sim.parler("Ana", 0.05)
	assert(pres(auMicro.RmsLevel, 0.05, 1e-6) and pres(aOreille.RmsLevel, 0.01, 1e-6), "5 fois moins fort à 5 studs")
	emetteur:SetDistanceAttenuation({ [10] = 1, [110] = 0 })
	assert(emetteur:GetDistanceAttenuation()[110] == 0 and next(ana.parCle["perso:Ana"].AudioEmitter:GetDistanceAttenuation()) == nil, "réglé chez Ben seulement")
	assert(pres(aOreille.RmsLevel, 0.05, 1e-6))
	ben.camera.CFrame += V(0, 0, 55)
	assert(pres(aOreille.RmsLevel, 0.025, 1e-6) and pres(auMicro.RmsLevel, 0.05, 1e-6), "la moitié à mi-chemin")
	micro.Muted = true
	assert(auMicro.RmsLevel == 0)
	sim.parler("Ana", 0)
	refuse("n'a pas de micro", function()
		sim.parler("Clo", 1)
	end)
	return nil
end)

essai("sauvegarde et achats : pannes, latence, deux serveurs, reçu rejoué", function()
	local magasin = {}
	local un, deux = vide({ magasin = magasin }), vide({ magasin = magasin })
	local a = un.serveur.jeu:GetService("DataStoreService"):GetDataStore("Essai")
	local b = deux.serveur.jeu:GetService("DataStoreService"):GetDataStore("Essai")
	assert(a:GetAsync("x") == nil and a:UpdateAsync("x", function()
		return nil
	end) == nil and next(magasin.Essai) == nil, "nil : rien n'est écrit")
	local envoyee = { pieces = 5 }
	a:SetAsync("x", envoyee)
	local valeur, info = b:GetAsync("x")
	assert(valeur.pieces == 5 and info.Version == "1", "l'autre serveur lit le même magasin")
	envoyee.pieces, valeur.pieces = 98, 99
	assert(magasin.Essai.x.pieces == 5, "on envoie et on reçoit des copies")

	-- « b » écrit pendant que « a » attend : la fonction de « a » est rappelée avec la nouvelle valeur.
	un.magasinLatence = 0.3
	local lus = {}
	un.serveur.jouer(function(env)
		env.task.spawn(function()
			a:UpdateAsync("x", function(ancien)
				table.insert(lus, ancien.pieces)
				ancien.pieces += 1
				return ancien
			end)
			table.insert(lus, "écrit")
		end)
	end)
	assert(lus[1] == nil, "l'appel rend la main")
	un.avancer(0.35)
	b:SetAsync("x", { pieces = 50 })
	un.avancer(1)
	assert(table.concat(lus, " ") == "5 50 écrit" and magasin.Essai.x.pieces == 51, table.concat(lus, " "))
	un.magasinLatence, un.magasinEnPanne = 0, true
	refuse("panne simulée", function()
		a:SetAsync("x", 1)
	end)
	un.magasinEnPanne = "apres" -- le pire cas : l'écriture est faite, mais le jeu croit que non
	refuse("panne simulée", function()
		a:SetAsync("x", 1)
	end)
	un.magasinEnPanne = false
	assert(a:RemoveAsync("x") == 1 and a:GetAsync("x") == nil)
	for motif, faux in { ["mélange liste et dictionnaire"] = { 1, a = 2 }, ["est un Vector3"] = { v = V(1, 2, 3) }, ["pas un nombre"] = 0 / 0 } :: any do
		refuse(motif, function()
			a:SetAsync("x", faux)
		end)
	end

	-- Achat : Roblox rappelle ProcessReceipt jusqu'à « PurchaseGranted », même si le joueur est passé sur un autre serveur.
	local reponse = "NotProcessedYet"
	for _, sim in { un, deux } do
		sim.serveur.jouer(function(env)
			env.game:GetService("MarketplaceService").ProcessReceipt = function(recu)
				assert(recu.ProductId == 777 and recu.PlayerId == 101)
				return env.Enum.ProductPurchaseDecision[reponse]
			end
		end)
	end
	un.arriver("Ana", { id = 101 })
	local achat = un.acheter("Ana", 777)
	assert(achat.reponse.Name == "NotProcessedYet" and achat.essais == 1)
	un.relancerAchats("Ana")
	un.partir("Ana")
	reponse = "PurchaseGranted"
	deux.arriver("Ana", { id = 101 })
	assert(achat.essais == 3 and achat.reponse.Name == "PurchaseGranted", "payé une fois, donné une fois")
	deux.relancerAchats("Ana")
	assert(achat.essais == 3)
	return nil
end)

essai("sons et particules", function()
	local sim = vide()
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	local suite = {}
	local son = ana.jouer(function(env)
		local son = env.Instance.new("Sound", env.workspace)
		son.Ended:Connect(function()
			table.insert(suite, "fini")
		end)
		return son
	end)
	son.TimeLength = 2 -- l'essai impose ce que Roblox lirait dans le fichier du son
	son:Play()
	assert(#sim.sons == 1 and sim.sons[1].monde == ana and sim.sons[1].son == son and son.Playing and son.IsPlaying)
	sim.avancer(0.5)
	son:Pause()
	sim.avancer(3)
	assert(pres(son.TimePosition, 0.5, 0.02) and not son.Playing)
	son:Resume()
	sim.avancer(1.4)
	assert(son.Playing and #suite == 0)
	sim.avancer(0.2)
	assert(not son.Playing and #suite == 1, "fini après 2 s d'écoute")
	son:Play()
	son:Stop()
	assert(son.TimePosition == 0 and #suite == 1, "Stop n'est pas une fin")
	table.clear(sim.sons)
	ana.jeu:GetService("SoundService"):PlayLocalSound(son)
	assert(#sim.sons == 1 and sim.sons[1].son == son)
	-- Un son lancé par le serveur s'entend chez chacun.
	table.clear(sim.sons)
	sim.serveur.jouer(function(env)
		local commun = env.Instance.new("Sound")
		commun.Name, commun.Parent = "Commun", env.workspace
		commun:Play()
	end)
	assert(#sim.sons == 3 and ben.jeu.Workspace.Commun.Playing)
	local gerbe = ana.jouer(function(env)
		local gerbe = env.Instance.new("ParticleEmitter")
		gerbe.Parent, gerbe.Enabled = env.workspace, false
		gerbe:Emit(7)
		gerbe:Clear()
		return gerbe
	end)
	assert(not gerbe.Enabled and sim.emissions[1].nombre == 7 and sim.emissions[2].nombre == 0)
	return nil
end)

essai("rigueur : ce que Roblox refuse est refusé, un avertissement surprise fait échouer", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local function dans(monde: any, motif: string, f: (any) -> ())
		refuse(motif, function()
			monde.jouer(f)
		end)
	end
	dans(sim.serveur, "Transparence n'existe pas", function(env)
		env.Instance.new("Part").Transparence = 1
	end)
	dans(ana, "Vitesse n'existe pas", function(env)
		return env.workspace.Vitesse
	end)
	dans(sim.serveur, "Transparency attend", function(env)
		env.Instance.new("Part").Transparency = "0.5"
	end)
	dans(ana, "AbsoluteSize est en lecture seule", function(env)
		env.Instance.new("Frame").AbsoluteSize = V2(1, 1)
	end)
	dans(sim.serveur, "ColorMap est en lecture seule", function(env)
		env.Instance.new("SurfaceAppearance").ColorMap = "rbxassetid://0"
	end)
	dans(sim.serveur, "FireServer ne marche que dans un script joueur", function(env)
		env.Instance.new("RemoteEvent"):FireServer()
	end)
	dans(ana, "GetDataStore ne marche que dans un script serveur", function(env)
		env.game:GetService("DataStoreService"):GetDataStore("Triche")
	end)
	dans(ana, "OnServerEvent ne marche que dans un script serveur", function(env)
		env.Instance.new("RemoteEvent").OnServerEvent:Connect(print)
	end)
	dans(sim.serveur, "ne peut pas créer", function(env)
		env.Instance.new("Partt")
	end)
	-- Une erreur dans le jeu arrête l'essai, même derrière le pcall d'un autre script.
	refuse("RATE", function()
		sim.serveur.jouer(function(env)
			env.task.delay(0.1, error, "RATE")
		end)
		sim.avancer(0.2)
	end)

	table.clear(sim.avertissements)
	refuse("avertissement non annoncé (O.attendre) : lampe grillée 3", function()
		ana.jouer(function(env)
			env.warn("lampe grillée", 3)
		end)
	end)
	O.attendre("WaitForChild(\"JamaisLa\")")
	sim.serveur.jouer(function(env)
		env.task.spawn(function()
			env.workspace:WaitForChild("JamaisLa")
		end)
		assert(env.workspace:WaitForChild("Absent", 0) == nil)
	end)
	sim.avancer(6)
	assert(#sim.avertissements == 2, "annoncé : il est noté, l'essai continue")
	return nil
end)

essai("outils : marcher, fenêtre ouverte, bouton visible", function()
	local sim = O.nouveau()
	sim.pas = 1 / 20
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	local depart = sim.heure
	assert(O.marcher(sim, "Ana", V(140, 0, 36)) and pres(O.corps(sim.serveur, "Ana").Position, V(140, 3, 36), 0.01), "plus loin que les 8 s de MoveTo")
	assert(pres(sim.heure - depart, 140 / 16, 0.2), "16 studs par seconde")
	assert(pres(O.corps(ben, "Ana").Position, O.corps(ana, "Ana").Position))
	O.corps(sim.serveur, "Ana").Anchored = true
	assert(not O.marcher(sim, "Ana", V(0, 0, 0)), "ancré : il reste là")

	local appuis = 0
	local fenetre = ana.jouer(function(env)
		local Interface = env.require(env.game:GetService("StarterPlayer").StarterPlayerScripts.Client.Interface)
		local fenetre = Interface.fenetre("Essai du simulateur")
		Interface.bouton(fenetre.corps, "Compter les appuis", true, function()
			appuis += 1
		end)
		return fenetre
	end)
	assert(O.fenetre(ana) == nil and O.bouton(ana, "Compter") == nil and O.menu(ana)["Compter les appuis"], "fermée : rien ne se voit")
	refuse("ne se voit pas", function()
		sim.toucher("Ana", O.bouton(ana, "Compter"))
	end)
	ana.jouer(fenetre.ouvrir)
	local cadre, textes = O.fenetre(ana)
	assert(cadre == fenetre.cadre and textes["Essai du simulateur"] and O.visible(textes["Compter les appuis"]) and O.fenetre(ben) == nil)
	sim.toucher("Ana", O.bouton(ana, "Compter"))
	assert(appuis == 1)
	sim.toucher("Ana", O.bouton(ana, "Fermer"))
	assert(O.fenetre(ana) == nil)
	return nil
end)

return essais

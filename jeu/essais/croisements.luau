-- Ce qui se passe entre deux attractions, ou entre le jeu et les menus de Roblox : c'est là que la relecture croisée a trouvé des défauts.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Tir = require("../src/commun/Tir") :: any
local CFrame, V, Enum = rbx.CFrame, rbx.Vector3.new, rbx.Enum

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

local function nouveau(options: any, ...: string): (any, ...any)
	local sim, clients = O.nouveau(), {}
	sim.pas = 1 / 30
	for i, nom in { ... } do
		local o = table.clone(options)
		o.id = 10 + i
		clients[i] = sim.arriver(nom, o)
	end
	sim.avancer(0.5)
	return sim, table.unpack(clients)
end
local function scene(monde: any): any
	return O.carte(monde).Megaphone
end
local function ligne(monde: any): any
	return O.carte(monde).StandTir.Lignes.Ligne1
end
local function entrerDansLaFile(sim: any, nom: string)
	sim.appuyer(nom, scene(sim.serveur).Bornes:GetChildren()[1].Prendre)
	sim.toucher(nom, O.bouton(sim.clientDe[nom], "Blague"))
	sim.avancer(0.3)
end
local function tirer(sim: any, nom: string)
	O.corps(sim.clientDe[nom], nom).CFrame = ligne(sim.serveur).Sol.CFrame + V(0, 3, 0)
	sim.avancer(0.2)
	sim.appuyer(nom, ligne(sim.serveur).Sol:FindFirstChildOfClass("ProximityPrompt"))
	sim.avancer(0.2)
	assert(O.donner(sim, nom, "Activite") == "Tir")
end
local function surCheval(sim: any, nom: string, numero: number)
	O.corps(sim.clientDe[nom], nom).CFrame = O.carte(sim.serveur).Attractions.Carrousel.Quai.CFrame + V(0, 4, 0)
	sim.avancer(0.2)
	O.envoyer(sim, nom, "CarrouselMonter", numero)
	sim.avancer(0.5)
	assert(O.siegeDe(sim.serveur, nom), nom .. " est à cheval")
end
local function touche(sim: any, nom: string, code: any)
	sim.entree(nom, { KeyCode = code, prisParInterface = true })
	sim.avancer(0.3)
end
local function choisi(bouton: any): boolean -- le dessin d'une touche se voit sur ce bouton
	local image = bouton:FindFirstChild("Touche")
	return image ~= nil and image.Visible
end

essai("mégaphone et tir : on n'appelle pas celui qui joue ; il garde sa place et voit son score, et le suivant passe devant", function()
	local sim, ana, ben, clo = nouveau({}, "Ana", "Ben", "Clo")
	entrerDansLaFile(sim, "Clo") -- Clo est au micro : Ana et Ben attendent
	sim.toucher("Clo", O.bouton(clo, "Monter"))
	entrerDansLaFile(sim, "Ana")
	entrerDansLaFile(sim, "Ben")
	tirer(sim, "Ana")
	local depart = ligne(sim.serveur):GetAttribute("Depart")
	sim.avancer(depart + 32 - sim.heure) -- le tour de Clo est fini
	assert(not O.bouton(ana, "Monter") and O.bouton(ben, "Monter"), "Ben est appelé à la place d'Ana")
	sim.toucher("Ben", O.bouton(ben, "Passer mon tour"))
	sim.avancer(13)
	assert(not O.bouton(ana, "Monter") and scene(sim.serveur):GetAttribute("File") == "11", "Ana n'a pas été appelée, et n'a rien perdu")
	sim.avancer(depart + Tir.DUREE + 2 - sim.heure)
	assert(not O.bouton(ana, "Monter") and O.donner(sim, "Ana", "Activite") == "Tir", "on la laisse lire son score")
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	sim.avancer(1)
	assert(O.bouton(ana, "Monter"), "sa partie finie, c'est à elle")
	tirer(sim, "Ana") -- appelée, elle préfère rejouer : la question s'efface, sa place reste
	sim.avancer(15)
	assert(not O.bouton(ana, "Monter") and scene(sim.serveur):GetAttribute("File") == "11", "elle garde sa place")
	return nil
end)

essai("mégaphone et carrousel : descendu du cheval puis monté sur scène dans la foulée, on y reste", function()
	for _, delai in { 0.15, 0.45 } do
		local sim, ana, ben = nouveau({}, "Ana", "Ben")
		entrerDansLaFile(sim, "Ben")
		sim.toucher("Ben", O.bouton(ben, "Monter"))
		entrerDansLaFile(sim, "Ana")
		local centre, pres, numero = scene(sim.serveur).Centre.Position, math.huge, 1
		for i = 1, 12 do -- le cheval le plus proche de la scène : on garde sa place dans la file
			local cheval = O.carte(sim.serveur).Attractions.Carrousel.Cabines:FindFirstChild("Cheval" .. i)
			local d = if cheval then (cheval:FindFirstChildOfClass("Seat").Position - centre).Magnitude else math.huge
			if d < pres then
				pres, numero = d, i
			end
		end
		surCheval(sim, "Ana", numero)
		sim.avancer(35)
		sim.toucher("Ana", O.bouton(ana, "Monter"))
		sim.avancer(1.2 - delai)
		assert(O.dernierMessage(sim, "Ana") == "Lève-toi d'abord.", O.dernierMessage(sim, "Ana"))
		sim.sauter("Ana", 0.1)
		sim.avancer(delai)
		sim.toucher("Ana", O.bouton(ana, "Monter"))
		sim.avancer(1)
		local loin = (O.corps(sim.serveur, "Ana").Position - centre).Magnitude
		assert(O.donner(sim, "Ana", "Activite") == "Megaphone" and loin < 6, `{delai} s après : à {loin} studs du micro`)
	end
	return nil
end)

essai("descendu d'un manège, SeatPart bloqué par Roblox : le public garde ses boutons", function()
	local sim, ana, ben = nouveau({}, "Ana", "Ben")
	sim.seatPartBloque = true
	surCheval(sim, "Ben", 1)
	sim.sauter("Ben")
	sim.avancer(1)
	O.corps(ben, "Ben").CFrame = scene(sim.serveur).Centre.CFrame + V(0, 0, 20)
	sim.avancer(0.5)
	entrerDansLaFile(sim, "Ana")
	sim.toucher("Ana", O.bouton(ana, "Monter"))
	sim.avancer(1)
	assert(ben.parCle["humanoid:Ben"].SeatPart, "le bug est bien imité")
	assert(O.bouton(ben, "Bravo") and O.bouton(ben, "Options"))
	return nil
end)

essai("à la manette, dans la grande roue avec une gourmandise : la croix vers le bas passe d'une rangée à l'autre", function()
	local sim, ana = nouveau({ materiel = "Gamepad" }, "Ana")
	local comptoir = O.carte(sim.serveur).Decor.Buvette1.Comptoir
	O.corps(ana, "Ana").CFrame = comptoir.CFrame * CFrame.new(0, 1.2, -4)
	sim.avancer(0.3)
	O.envoyer(sim, "Ana", "BuvetteAcheter", 1)
	sim.avancer(2)
	O.monterRoue(sim, "Ana")
	sim.avancer(1)
	local descendre, manger = O.bouton(ana, "Descendre"), O.bouton(ana, "Manger")
	assert(choisi(descendre) and choisi(manger), "la rangée de la cabine, et la touche qui mène à l'autre")
	local reste = O.corps(sim.serveur, "Ana").Parent:FindFirstChildOfClass("Tool"):GetAttribute("Reste")
	touche(sim, "Ana", Enum.KeyCode.DPadDown)
	assert(O.corps(sim.serveur, "Ana").Parent:FindFirstChildOfClass("Tool"):GetAttribute("Reste") == reste, "changer de rangée n'appuie sur rien")
	touche(sim, "Ana", Enum.KeyCode.DPadUp) -- « Manger » est seul dans sa rangée
	sim.avancer(1)
	local tenue = O.corps(sim.serveur, "Ana").Parent:FindFirstChildOfClass("Tool")
	assert(tenue:GetAttribute("Reste") < reste, "une bouchée, dans la cabine")
	assert(O.siegeDe(sim.serveur, "Ana"), "toujours assise")
	return nil
end)

essai("menu de Roblox ouvert : B et la croix ne touchent plus au jeu", function()
	local sim, ana = nouveau({ materiel = "Gamepad" }, "Ana")
	local menu = ana.jeu:GetService("GuiService")
	O.monterRoue(sim, "Ana")
	menu.MenuIsOpen = true
	for _, code in { "DPadUp", "DPadLeft", "DPadRight", "ButtonB" } do
		touche(sim, "Ana", Enum.KeyCode[code])
	end
	assert(O.siegeDe(sim.serveur, "Ana"), "toujours dans la cabine")
	menu.MenuIsOpen = false
	touche(sim, "Ana", Enum.KeyCode.DPadRight)
	sim.avancer(1)
	assert(not O.siegeDe(sim.serveur, "Ana"), "menu fermé, la croix marche de nouveau")
	tirer(sim, "Ana")
	menu.MenuIsOpen = true
	touche(sim, "Ana", Enum.KeyCode.ButtonB)
	assert(O.donner(sim, "Ana", "Activite") == "Tir")
	menu.MenuIsOpen = false
	touche(sim, "Ana", Enum.KeyCode.ButtonB)
	assert(O.donner(sim, "Ana", "Activite") == nil)
	return nil
end)

essai("à un poste : on s'arrête avant d'être ancré, on ne saute plus, on se voit toujours, et tout est rendu", function()
	local sim, ana = nouveau({ materiel = "Gamepad" }, "Ana")
	local lui, elle, saut = sim.serveur.parCle["humanoid:Ana"], ana.parCle["humanoid:Ana"], Enum.HumanoidStateType.Jumping
	local vitesse, tete = lui.WalkSpeed, ana.parCle["perso:Ana"].Head
	tete.LocalTransparencyModifier = 1 -- ce que fait Roblox à la première personne
	tirer(sim, "Ana")
	assert(elle.WalkSpeed == 0 and not O.corps(ana, "Ana").Anchored, "ses jambes s'arrêtent d'abord")
	sim.avancer(0.5)
	assert(O.corps(ana, "Ana").Anchored and not elle:GetStateEnabled(saut), "A et Espace tirent, sans la faire sauter")
	assert(tete.LocalTransparencyModifier == 0, "elle se voit, même venue de la première personne")
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	sim.avancer(0.2)
	assert(lui.WalkSpeed == vitesse and elle:GetStateEnabled(saut) and not O.corps(ana, "Ana").Anchored, "tout est rendu")
	sim.avancer(3)
	tirer(sim, "Ana")
	O.envoyer(sim, "Ana", "Quitter") -- repartie avant d'être ancrée : rien ne doit la clouer au sol ensuite
	sim.avancer(1)
	assert(not O.corps(sim.serveur, "Ana").Anchored and lui.WalkSpeed == vitesse)
	return nil
end)

essai("écrire dans la discussion de Roblox : la barre d'espace ne tire pas", function()
	local sim, ana = nouveau({ materiel = "KeyboardAndMouse" }, "Ana")
	local discussion, coups = ana.jeu:GetService("TextChatService"):FindFirstChildOfClass("ChatInputBarConfiguration"), 0
	ana.jeu:GetService("ReplicatedStorage").Reseau.Evenement.OnClientEvent:Connect(function(nom)
		coups += if nom == "TirCoup" then 1 else 0
	end)
	tirer(sim, "Ana")
	sim.avancer(12) -- l'attente d'un adversaire, 3, 2, 1, et la partie est lancée
	discussion.IsFocused = true
	touche(sim, "Ana", Enum.KeyCode.Space)
	assert(coups == 0, "elle écrit")
	discussion.IsFocused = false
	touche(sim, "Ana", Enum.KeyCode.Space)
	assert(coups == 1, "elle joue")
	return nil
end)

essai("la liste des joueurs de Roblox ne couvre ni « Quitter » ni « Options »", function()
	local sim, ana, ben = nouveau({}, "Ana", "Ben")
	local phone = sim.arriver("Clo", { materiel = "Touch", ecran = rbx.Vector2.new(667, 375) })
	local function liste(): boolean
		return ana.jeu:GetService("StarterGui"):GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
	end
	assert(liste(), "visible en se promenant")
	tirer(sim, "Ana")
	assert(not liste(), "rangée pendant une activité")
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	sim.avancer(0.2)
	assert(liste(), "rendue à la fin")
	entrerDansLaFile(sim, "Ben")
	O.corps(ana, "Ana").CFrame = CFrame.new(6, 3, 20)
	O.corps(phone, "Clo").CFrame = CFrame.new(-6, 3, 20)
	sim.toucher("Ben", O.bouton(ben, "Monter"))
	sim.avancer(1)
	assert(O.bouton(ana, "Options").Parent.Name == "Bas" and liste(), "sur un grand écran : sous les réactions")
	assert(O.bouton(phone, "Options").Parent.Name == "Coin", "sur un téléphone, où la liste est cachée : en haut à droite")
	return nil
end)

essai("animations réduites : ni l'enseigne du tir ni le porte-voix ne changent de couleur", function()
	local sim, ana = nouveau({ mouvementReduit = true }, "Ana")
	local function neon(racine: any): any
		for _, p in racine:GetDescendants() do
			if p:IsA("BasePart") and p.Material == Enum.Material.Neon then
				return p
			end
		end
		return nil
	end
	local function fixe(piece: any, duree: number): boolean
		local couleur, change = piece.Color, false
		sim.avancer(duree, function()
			change = change or O.luminance(piece.Color) ~= O.luminance(couleur)
		end)
		return not change
	end
	O.corps(ana, "Ana").CFrame = ligne(ana).Sol.CFrame + V(0, 3, 0)
	sim.avancer(1)
	sim.serveur.jouer(function(env, nom)
		env.game:GetService("ReplicatedStorage").Reseau.Evenement:FireAllClients("TirFete", nom)
	end, "Ligne1")
	assert(fixe(neon(O.carte(ana).StandTir.Enseigne), 4), "l'enseigne du tir")
	O.corps(ana, "Ana").CFrame = CFrame.new(8, 3, 11)
	sim.avancer(1)
	assert(fixe(neon(scene(ana).Tete), 4), "le néon du porte-voix")
	return nil
end)

return essais

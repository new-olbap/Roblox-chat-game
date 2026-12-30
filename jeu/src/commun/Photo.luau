-- Photomaton : les réglages et les règles, les mêmes sur le serveur et sur l'appareil.
local Photo = {}

-- 1. Réglages. Les durées sont en secondes.
Photo.PLACES = 4 -- joueurs au plus dans la cabine
Photo.PHOTOS = 4 -- photos sur une bande
Photo.ALBUM = 12 -- bandes gardées au plus par joueur
Photo.ACCORD = 30 -- pour dire « D'accord » ; ensuite, on sort de la cabine
Photo.SEANCE = 90 -- pour lancer les photos ; ensuite, la cabine se vide
Photo.REBOURS = 3
Photo.ECART = 2.5 -- entre deux photos
Photo.VOILE = 0.4 -- durée du voile blanc d'une photo
Photo.CLARTE = 0.4 -- le voile au plus fort : 0 = invisible, 1 = tout blanc
Photo.REGARDER = 45 -- pour regarder sa bande ; ensuite, la cabine se vide
Photo.BOND = 0.8 -- studs : hauteur du saut

-- Ce qu'on choisit. Le serveur ne reçoit que des numéros : l'ordre compte, les bandes gardées s'en souviennent.
-- Pour en ajouter : à la fin de la liste, avec son dessin dans client/Bande.luau (ou sa pose plus bas).
Photo.FONDS = { "Nuit étoilée", "Fête foraine", "Rayures", "Confettis", "Nuages", "Arc-en-ciel" }
Photo.CADRES = { "Étoiles", "Ampoules", "Rayures", "Pois", "Simple" }
Photo.POSES = { "Drôle", "Cool", "Surpris", "Saut" }
Photo.SAUT = 4 -- le numéro de « Saut » : cette pose décolle du sol

-- Une bande, telle que le serveur l'écrit et que l'album la garde. L'image est redessinée d'après elle à chaque fois.
-- « t » : l'heure des photos, qui sert aussi de nom à la bande. « nom » : le pseudo de ce jour-là.
-- shortcut: un voisin qui fait effacer son compte Roblox reste dans les albums des autres (Roblox n'efface seul que sa clé, et n'accepte
-- que 4 comptes déclarés par sauvegarde) ; à compléter par un nettoyage des albums le jour où une telle demande arrive
export type Fiche = { t: number, fond: number, cadre: number, qui: { { id: number, nom: string, poses: { number } } } }

function Photo.valide(liste: { any }, n: any): boolean
	return type(n) == "number" and liste[n] ~= nil
end

local MOIS = { "janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre" }
-- Le jour, à l'heure de celui qui regarde.
function Photo.date(t: number): string
	local jour = os.date("*t", t)
	return `{if jour.day == 1 then "1er" else jour.day} {MOIS[jour.month]} {jour.year}`
end

function Photo.noms(qui: { { nom: string } }): string
	local noms = {}
	for i, q in qui do
		noms[i] = q.nom
	end
	local dernier = table.remove(noms)
	return if #noms == 0 then dernier or "" else `{table.concat(noms, ", ")} et {dernier}`
end

-- 2. Le temps. « depart » : l'heure de la première photo.
-- Combien de photos sont déjà prises.
function Photo.prises(depart: number, maintenant: number): number
	return math.clamp(math.floor((maintenant - depart) / Photo.ECART) + 1, 0, Photo.PHOTOS)
end
-- Le voile blanc, « age » secondes après une photo : 0 = invisible.
function Photo.voile(age: number): number
	return if age < 0 then 0 else Photo.CLARTE * math.max(0, 1 - age / Photo.VOILE)
end

-- 3. Où se tient chacun, dans la cabine comme sur la bande : de gauche à droite sur l'image, face à -Z, le sol en 0.
-- À trois ou quatre, un sur deux est derrière, sur la marche : aucun bras levé ne cache un visage.
Photo.MARCHE = 2 -- studs : hauteur de la marche du fond (celle de la cabine est dans carte/Photomaton.luau)
Photo.RECUL = 2.1 -- et sa distance derrière le premier rang
local ECARTS = { { 0 }, { 1.9, -1.9 }, { 2.1, 0, -2.1 }, { 3, 1, -1, -3 } }
function Photo.places(n: number): { CFrame }
	local places = {}
	for i, x in ECARTS[n] do
		local derriere = n > 2 and i % 2 == 0
		local ou = Vector3.new(x, if derriere then Photo.MARCHE else 0, if derriere then Photo.RECUL else 0)
		places[i] = CFrame.new(ou) * CFrame.Angles(0, x * 0.06, 0) -- les bords se tournent un peu vers le milieu
	end
	return places
end
-- D'où la bande les regarde, un peu d'en haut : la place de l'appareil et son champ en degrés, pour une photo carrée.
local LARGEURS = { 7.6, 8.4, 9.4, 10.8 } -- studs vus dans une photo, selon le nombre de joueurs
function Photo.viser(n: number): (CFrame, number)
	local loin, large = 16, LARGEURS[n]
	return CFrame.new(0, large / 2 - 0.55, 0) * CFrame.Angles(math.rad(12), math.pi, 0) * CFrame.new(0, 0, loin), math.deg(2 * math.atan(large / 2 / loin))
end

-- 4. Les poses, calculées sans animation : dans une photo, un personnage copié n'en joue pas.
-- Deux façons de prendre chaque pose ; avec leurs miroirs, les quatre photos sont toutes différentes.
-- Angles en degrés { x, y, z }, du côté droit ; « Left » : les mêmes à l'envers, sauf s'ils sont écrits.
-- Épaule et hanche : x vers l'avant, z vers l'extérieur. Coude : x vers l'avant, z vers le haut. Genou : x négatif vers l'arrière.
-- Buste et tête : x en arrière, z vers la gauche.
type Angles = { [string]: { number } }
local FACONS: { { Angles } } = {
	{ -- Drôle : les mains en oreilles de lapin et une jambe en l'air, puis la poule, coudes en ailes et genoux pliés
		{ Root = { 0, 0, -6 }, Neck = { 0, 0, 16 }, RightShoulder = { 0, 0, 128 }, RightElbow = { 0, 0, 74 }, RightHip = { 0, 0, 34 }, RightKnee = { -30, 0, 0 }, LeftHip = { 0, 0, 6 } },
		{ Waist = { -10, 0, -8 }, Neck = { 18, 0, 20 }, RightShoulder = { -90, 26, 57 }, RightElbow = { 149, 0, 0 }, RightHip = { 30, -26, 18 }, RightKnee = { -56, 0, 0 } },
	},
	{ -- Cool : le doigt vers le ciel, l'autre main sur la hanche, puis les bras croisés, de trois quarts
		{ Waist = { 4, -10, 7 }, Neck = { 4, 12, 4 }, RightShoulder = { -178, -19, 24 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { -29, -28, -3 }, LeftElbow = { 54, 0, 0 }, RightHip = { 0, 0, 16 }, LeftHip = { 0, 0, 2 } },
		{ Root = { 0, 24, 0 }, Waist = { 6, 6, 0 }, Neck = { -4, -24, -8 }, RightShoulder = { 60, 36, -59 }, RightElbow = { 54, 0, 0 }, LeftShoulder = { 45, -43, 59 }, LeftElbow = { 48, 0, 0 }, RightHip = { 14, 0, 4 }, LeftHip = { -4, 0, -10 } },
	},
	{ -- Surpris : les mains sur les joues, puis les bras grands ouverts, sur un pied
		{ Waist = { 8, 0, 9 }, Neck = { 4, 0, 8 }, RightShoulder = { 43, 56, 10 }, RightElbow = { 145, 0, 0 }, RightHip = { 0, 0, 14 }, RightKnee = { -24, 0, 0 }, LeftHip = { 0, 0, 0 } },
		{ Root = { 0, 0, 6 }, Waist = { 10, 0, 0 }, Neck = { 6, 0, 0 }, RightShoulder = { 137, -6, 49 }, RightElbow = { 11, 0, 0 }, RightHip = { 0, 0, 28 }, RightKnee = { -50, 0, 0 }, LeftHip = { 0, 0, -4 } },
	},
	{ -- Saut : une jambe devant et l'autre pliée, puis en étoile
		{ Waist = { 4, 0, -6 }, Neck = { 6, 0, 10 }, RightShoulder = { 0, 0, 152 }, RightElbow = { 0, 0, 10 }, RightHip = { -6, 0, 14 }, RightKnee = { -84, 0, 0 }, LeftHip = { 46, 0, -10 }, LeftKnee = { -66, 0, 0 } },
		{ Root = { 0, 0, 9 }, Neck = { 4, 0, -12 }, RightShoulder = { 0, 0, 122 }, RightElbow = { 0, 0, 10 }, RightHip = { 0, 0, 40 }, RightKnee = { -8, 0, 0 } },
	},
}
for _, facons in FACONS do
	for _, f in facons do
		for _, nom in { "Shoulder", "Elbow", "Hip", "Knee" } do
			local d = f["Right" .. nom]
			if d and not f["Left" .. nom] then
				f["Left" .. nom] = { d[1], -d[2], -d[3] }
			end
		end
	end
end

-- Ce qui tient quoi, du bassin vers les bouts : { ce qui tient, ce qui est tenu, l'articulation }.
local LIENS = { { "HumanoidRootPart", "LowerTorso", "Root" }, { "LowerTorso", "UpperTorso", "Waist" }, { "UpperTorso", "Head", "Neck" } }
for _, c in { "Left", "Right" } do
	table.insert(LIENS, { "UpperTorso", c .. "UpperArm", c .. "Shoulder" })
	table.insert(LIENS, { c .. "UpperArm", c .. "LowerArm", c .. "Elbow" })
	table.insert(LIENS, { c .. "LowerArm", c .. "Hand", c .. "Wrist" })
	table.insert(LIENS, { "LowerTorso", c .. "UpperLeg", c .. "Hip" })
	table.insert(LIENS, { c .. "UpperLeg", c .. "LowerLeg", c .. "Knee" })
	table.insert(LIENS, { c .. "LowerLeg", c .. "Foot", c .. "Ankle" })
end

-- L'angle d'une articulation. Dans le miroir, la gauche et la droite s'échangent.
local function angle(f: Angles, nom: string, miroir: boolean): CFrame
	if miroir then
		nom = nom:gsub("^%u%l+", { Left = "Right", Right = "Left" })
	end
	local a = f[nom]
	if not a then
		return CFrame.identity
	end
	local sens = if miroir then -1 else 1
	return CFrame.Angles(math.rad(a[1]), sens * math.rad(a[2]), sens * math.rad(a[3]))
end

-- La place de chaque pièce du corps et de ses accessoires, pose prise, pour des pieds posés en (0, 0, 0).
-- « photo » et « rang » font varier la pose. Un vieux corps à 6 membres n'a pas ces attaches : il reste comme il est.
function Photo.poser(perso: Model, pose: number, photo: number, rang: number): { [BasePart]: CFrame }
	local facon, miroir = FACONS[pose][(photo + rang) % 2 + 1], photo > 2
	local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart
	local corps: { [BasePart]: CFrame } = {}
	for _, objet in perso:GetChildren() do
		if objet:IsA("BasePart") then
			corps[objet] = racine.CFrame:ToObjectSpace(objet.CFrame)
		end
	end
	for _, l in LIENS do
		local tient, tenu = perso:FindFirstChild(l[1]) :: BasePart?, perso:FindFirstChild(l[2]) :: BasePart?
		local a = tient and tient:FindFirstChild(l[3] .. "RigAttachment") :: Attachment?
		local b = tenu and tenu:FindFirstChild(l[3] .. "RigAttachment") :: Attachment?
		if tient and tenu and a and b then
			corps[tenu] = corps[tient] * a.CFrame * angle(facon, l[3], miroir) * b.CFrame:Inverse()
		end
	end

	-- Le point le plus bas touche le sol, quels que soient la taille du corps et le pli des genoux.
	local bas, attaches = math.huge, {}
	for piece, cadre in corps do
		local t = piece.Size
		local demi = (math.abs(cadre.RightVector.Y) * t.X + math.abs(cadre.UpVector.Y) * t.Y + math.abs(cadre.LookVector.Y) * t.Z) / 2
		bas = math.min(bas, cadre.Position.Y - demi)
		for _, attache in piece:GetChildren() do
			if attache:IsA("Attachment") then
				attaches[attache.Name] = cadre * attache.CFrame
			end
		end
	end
	-- Un accessoire se tient à l'attache du corps qui porte le même nom que la sienne ; à défaut, à la tête. Ceux du jeu ont plusieurs blocs.
	local tete = perso:FindFirstChild("Head") :: BasePart?
	for _, objet in perso:GetChildren() do
		local poignee = objet:IsA("Accessory") and objet:FindFirstChild("Handle") :: BasePart?
		if poignee then
			local cadre = if tete then corps[tete] * tete.CFrame:ToObjectSpace(poignee.CFrame) else racine.CFrame:ToObjectSpace(poignee.CFrame)
			for _, attache in poignee:GetChildren() do
				if attache:IsA("Attachment") and attaches[attache.Name] then
					cadre = attaches[attache.Name] * attache.CFrame:Inverse()
				end
			end
			for _, bloc in objet:GetDescendants() do
				if bloc:IsA("BasePart") then
					corps[bloc] = cadre * poignee.CFrame:ToObjectSpace(bloc.CFrame)
				end
			end
		end
	end
	local monte = CFrame.new(0, (if pose == Photo.SAUT then Photo.BOND else 0) - bas, 0)
	for piece, cadre in corps do
		corps[piece] = monte * cadre
	end
	return corps
end

return Photo

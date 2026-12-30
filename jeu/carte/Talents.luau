-- Scène de talents : une petite scène de théâtre dos à la clôture, et ses bancs. Tout le jeu est dans src/*/Talents.luau et src/*/Scene.luau.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, pose = O.P, O.cyl, O.pose
local pi = math.pi

local scene = O.lieu("Talents")
local FANTOME = { fantome = true }
local ROUGE, SOMBRE, PLANCHE, RAYURE = O.hex("B32A2A"), O.hex("8A1F22"), O.hex("C98A55"), O.hex("FFE9C7")
-- Au sol, au milieu de la scène, face au public. À droite (+X), vu par celui qui est sur scène : le projecteur.
local ici = O.viser(V(112, 0, 90), V(0, 0, 90))
local SOL = 1.6 -- le dessus des planches
local function place(x: number, y: number, z: number): any
	return ici * CFrame.new(x, y, z)
end

-- 1. L'estrade
pose("TalentsScene", "Talents", ici)
P(scene, V(22, SOL, 13), place(0, SOL / 2, 0), O.GRENAT)
P(scene, V(21.4, 0.1, 12.4), place(0, SOL, 0), PLANCHE, FANTOME)
-- Où se tient celui qui passe.
P(scene, V(1, 1, 1), place(0, SOL, -1.2), O.BLANC, { nom = "Centre", trans = 1, fantome = true })
for _, x in { -1, 1 } do
	cyl(scene, 0.8, 13.8, place(x * 11.3, 6.9, -6.2), O.DORE, FANTOME)
	O.boule(scene, 1.2, place(x * 11.3, 14.3, -6.2), O.CHAUD, FANTOME)
end
-- On n'y monte qu'à son tour : une boîte invisible arrête les autres, même ceux qui sautent très haut.
local MUR = { nom = "Mur", trans = 1, ombre = false }
P(scene, V(22, 12.4, 0.4), place(0, SOL + 6.2, -6.3), O.BLANC, MUR)
P(scene, V(22, 12.4, 0.4), place(0, SOL + 6.2, 6.3), O.BLANC, MUR)
P(scene, V(0.4, 12.4, 13), place(-10.8, SOL + 6.2, 0), O.BLANC, MUR)
P(scene, V(0.4, 12.4, 13), place(10.8, SOL + 6.2, 0), O.BLANC, MUR)
P(scene, V(22, 0.4, 13), place(0, SOL + 12.6, 0), O.BLANC, MUR)

-- 2. Le micro sur pied. client/Talents.luau le cache quand on danse.
local micro = O.modele("Micro", scene)
pose("TalentsMicro", "Talents/Micro", place(0, SOL, -2.4))
local pied = cyl(micro, 0.2, 4.2, place(0, SOL + 2.1, -2.4), O.DORE, { nom = "Pied", fantome = true })
O.boule(micro, 0.6, place(0, SOL + 4.3, -2.3), O.GRENAT, FANTOME)
O.creer("Attachment", pied, { Name = "Prise", CFrame = pied.CFrame:ToObjectSpace(place(0.3, SOL + 3.3, -2.4)) }) -- sa main droite

-- 3. Le décor : tout ce que la caméra de celui qui passe traverserait, caché sur son appareil pendant son tour.
local ecrans = O.modele("Ecrans", scene)
pose("TalentsDecor", "Talents/Ecrans", ici)
P(ecrans, V(21, 15, 0.6), place(0, SOL + 7.5, 5.6), ROUGE, FANTOME)
for _, x in { -1, 1 } do
	P(ecrans, V(0.6, 14, 6), place(x * 10.4, SOL + 7, 2.4), ROUGE, FANTOME)
end
for i = 0, 8 do -- l'auvent, plus bas devant
	P(ecrans, V(21.2 / 9, 0.4, 13.7), place((i - 4) * 21.2 / 9, 16, -0.4) * A(-0.146, 0, 0), if i % 2 == 0 then ROUGE else RAYURE, FANTOME)
end
O.enseigne(P(ecrans, V(15, 3.6, 0.6), place(0, 17.4, -6.4), O.SOMBRE, FANTOME), "TALENTS", O.ROUGE)
P(ecrans, V(22.4, 4.8, 0.5), place(0, 11.1, -6.1), O.GRENAT, FANTOME)
O.ecran(P(ecrans, V(13, 3.9, 0.3), place(0, 11.1, -6.6), O.SOMBRE, { nom = "Ecran", fantome = true }), {
	{ nom = "Haut", t = "TALENTS", x = 0.04, y = 0.05, w = 0.72, h = 0.2, c = O.JAUNE },
	{ nom = "Temps", t = "", x = 0.78, y = 0.05, w = 0.18, h = 0.2 },
	{ nom = "Milieu", t = "Montre ton talent !", x = 0.04, y = 0.27, w = 0.92, h = 0.35 },
	{ nom = "Compte", t = "", x = 0.04, y = 0.64, w = 0.92, h = 0.15, c = O.CANARD },
	{ nom = "Suite", t = "", x = 0.04, y = 0.81, w = 0.92, h = 0.15 },
})
O.lumiere(O.ampoule(ecrans, 0.8, place(0, 9.6, -4.4), O.CHAUD), O.hex("FFE9C7"), 28, 1) -- éclaire toute la scène

-- 4. Le rideau : deux pans que client/Talents.luau élargit ou serre. « Pivot » : le bord qui ne bouge pas ; le pan part vers les -X.
local rideau = O.modele("Rideau", scene)
for nom, cote in { Droite = 1, Gauche = -1 } do
	local pan = O.modele(nom, rideau)
	local bord = place(cote * 10.4, SOL, -5.3) * A(0, if cote > 0 then 0 else pi, 0)
	pose("TalentsRideau", "Talents/Rideau/" .. nom, bord)
	P(pan, V(1, 1, 1), bord, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
	for k = 0, 7 do
		P(pan, V(1.3, 7.4, 0.5), bord * CFrame.new(-0.65 - k * 1.3, 3.75, 0), if k % 2 == 0 then ROUGE else SOMBRE, FANTOME)
	end
end

-- 5. Le projecteur sur pied. Sa tête suit celui qui passe ; « Lampe » porte la lumière, éteinte au départ.
local projecteur = O.modele("Projecteur", scene)
local axe = O.viser(place(16, 9.4, -15).Position, place(0, SOL + 2.5, -1.2).Position)
pose("TalentsPied", "Talents/Projecteur", O.viser(place(16, 0, -15).Position, place(0, 0, -1.2).Position))
P(projecteur, V(0.6, 9, 0.6), place(16, 4.5, -15), O.SOMBRE)
local tete = O.modele("Tete", projecteur)
pose("TalentsProjecteur", "Talents/Projecteur/Tete", axe)
P(tete, V(1, 1, 1), axe, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
cyl(tete, 1.8, 2.4, axe * A(pi / 2, 0, 0), O.DORE, FANTOME)
local lampe = P(tete, V(0.4, 0.4, 0.4), axe * CFrame.new(0, 0, -1.6), O.CHAUD, { nom = "Lampe", trans = 1, fantome = true })
O.creer("SpotLight", lampe, {
	Color = O.hex("FFF1D6"),
	Face = O.Enum.NormalId.Front,
	Angle = 26,
	Range = 34,
	Brightness = 0,
})
-- Son faisceau est posé vingt fois trop petit, caché dans la lampe : l'appareil du joueur le fait jaillir quand quelqu'un passe.
local PETIT = 1 / 20
local faisceau = O.modele("Faisceau", projecteur)
pose("TalentsFaisceau", "Talents/Projecteur/Faisceau", axe, nil, PETIT)
cyl(faisceau, 3.4 * PETIT, 19 * PETIT, axe * CFrame.new(0, 0, -11 * PETIT) * A(pi / 2, 0, 0), O.CHAUD, { neon = true, fantome = true })

-- 6. Deux bornes pour entrer dans la file : au bout du sentier, et au pied de la scène pour ceux qui sont assis.
local bornes = O.modele("Bornes", scene)
for _, p in { { 76.6, 94 }, { 103, 98.4 } } do
	local cadre = O.viser(V(p[1], 0, p[2]), V(0, 0, 90))
	pose("TalentsBorne", "Talents", cadre) -- pas dans Bornes : client/Scene.luau n'y attend que des bornes
	O.invite(P(bornes, V(1.1, 3, 1.1), cadre * CFrame.new(0, 1.5, 0), ROUGE, { nom = "Borne" }), "Prendre", "Monter sur scène", "Scène de talents")
end

-- 7. Le public : dix-huit places assises, une allée au milieu, et de l'herbe derrière et sur les côtés.
for i, x in { 94, 87, 80 } do
	for j, z in { 83.5, 96.5 } do
		O.banc(scene, "Talents", O.viser(V(x, 0, z), V(200, 0, z)), if (i + j) % 2 == 0 then ROUGE else O.DORE, "TalentsBanc")
	end
end

return function(carte)
	local t = carte.Talents
	assert(t.Centre and t.Micro.Pied.Prise and t.Ecrans.Ecran.Gui.Milieu and t.Projecteur.Tete.Lampe.SpotLight and #t.Bornes:GetChildren() == 2)
	assert(t.Rideau.Gauche.Pivot and t.Rideau.Droite.Pivot)
end

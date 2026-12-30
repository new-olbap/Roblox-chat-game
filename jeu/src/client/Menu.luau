-- Menu de gauche : pièces et tickets, récompenses, réglages, boutique. Rien ne s'ouvre jamais tout seul.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Commun.Config)
local Boutique = require(script.Parent.Boutique)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local MonPseudo = require(script.Parent.MonPseudo)
local Recompenses = require(script.Parent.Recompenses)
local Vignette = require(script.Parent.Vignette)
local player = Players.LocalPlayer

local rafraichir: { () -> () } = {}
local ordre = 0
local function rangee(corps: Instance, contenu: string, fort: boolean, action: () -> ()): TextButton
	ordre += 1
	return Interface.bouton(corps, contenu, fort, action, { LayoutOrder = ordre, Size = UDim2.new(1, -10, 0, 48) })
end

-- 1. Réglages, gardés par le serveur d'une partie à l'autre
local reglages = Interface.fenetre("Réglages")
rangee(reglages.corps, "Mon pseudo", true, MonPseudo.ouvrir)
local function regler(cle: string, valeur: boolean)
	player:SetAttribute(cle, valeur)
	Liaison.envoyer("Reglage", cle, valeur)
end
for _, r in {
	{ cle = "AnimReduites", nom = "Animations", non = "toutes", oui = "réduites" },
	{ cle = "SansMusique", nom = "Musique", non = "oui", oui = "non" },
	{ cle = "SansSons", nom = "Sons", non = "oui", oui = "non" },
	{ cle = "SansMegaphone", nom = "Entendre le mégaphone", non = "oui", oui = "non" },
	{ cle = "SansTalents", nom = "Entendre la scène de talents", non = "oui", oui = "non" },
	{ cle = "SansVitesse", nom = "Vitesse", non = "rapide", oui = "normale", apres = Config.MINUTES_AVANTAGES },
	{ cle = "SansSaut", nom = "Saut", non = "super", oui = "normal", apres = Config.MINUTES_AVANTAGES },
} do
	local bouton = rangee(reglages.corps, "", false, function()
		regler(r.cle, not player:GetAttribute(r.cle))
	end)
	table.insert(rafraichir, function()
		bouton.Text = `{r.nom} : {if player:GetAttribute(r.cle) then r.oui else r.non}`
		bouton.Visible = (player:GetAttribute("Actif") or 0) >= (r.apres or 0) -- pas encore débloqué : rien à régler
	end)
end
rangee(reglages.corps, "Mon album photo", false, function()
	(require(script.Parent.Photo) :: any).album() -- chargé au clic : une panne du photomaton laisse le menu entier
end)
-- « Animations réduites » suit le réglage de Roblox au départ, puis le dernier choix du joueur.
if player:GetAttribute("AnimReduites") == nil then
	player:SetAttribute("AnimReduites", GuiService.ReducedMotionEnabled)
end
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	regler("AnimReduites", GuiService.ReducedMotionEnabled)
end)

-- 2. Colonne de gauche
local solde = Interface.texte(Interface.menu, "", {
	LayoutOrder = 1,
	Size = UDim2.fromOffset(150, 52),
	TextSize = 16,
	BackgroundColor3 = Interface.couleur("nuit"),
	BackgroundTransparency = 0,
})
Interface.entourer(solde)
Interface.bouton(Interface.menu, "Mes récompenses", true, Recompenses.ouvrir, { LayoutOrder = 2, TextSize = 15 })
local bas = Interface.creer("Frame", Interface.menu, { LayoutOrder = 3, Size = UDim2.fromOffset(150, 48), BackgroundTransparency = 1 })
Interface.bouton(bas, "Réglages", false, reglages.ouvrir, { Size = UDim2.fromOffset(95, 48), TextSize = 15 })
Vignette.sac(Interface.bouton(bas, "", false, Boutique.ouvrir, { Name = "Boutique", Position = UDim2.fromOffset(102, 0), Size = UDim2.fromOffset(48, 48) }))
table.insert(rafraichir, function()
	local pieces, tickets = player:GetAttribute("Pieces") or 0, player:GetAttribute("Tickets") or 0
	solde.Text = `{pieces} pièce{if pieces > 1 then "s" else ""}\n{tickets} ticket{if tickets > 1 then "s" else ""}`
end)

local function toutRafraichir()
	for _, f in rafraichir do
		f()
	end
end
player.AttributeChanged:Connect(toutRafraichir)
toutRafraichir()

return nil

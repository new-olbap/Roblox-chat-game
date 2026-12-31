-- Menu de gauche : pièces et tickets, puis quatre autocollants. Rien ne s'ouvre jamais tout seul.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Commun.Config)
local Boutique = require(script.Parent.Boutique)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local MonPseudo = require(script.Parent.MonPseudo)
local Recompenses = require(script.Parent.Recompenses)
local player = Players.LocalPlayer

local rafraichir: { () -> () } = {}

-- 1. Réglages : une carte chacun, jaune quand c'est allumé. Le serveur les garde d'une partie à l'autre.
local reglages = Interface.fenetre("Réglages")
local cartes = Interface.grille(reglages.corps, 4)
local function regler(cle: string, valeur: boolean)
	player:SetAttribute(cle, valeur)
	Liaison.envoyer("Reglage", cle, valeur)
end
for rang, r in { -- l'attribut « cle » dit que c'est éteint
	{ cle = "AnimReduites", icone = "animations", nom = "Animations", allume = "Toutes", eteint = "Réduites" },
	{ cle = "SansMusique", icone = "musique", nom = "Musique", allume = "Oui", eteint = "Non" },
	{ cle = "SansSons", icone = "son", nom = "Sons", allume = "Oui", eteint = "Non" },
	{ cle = "SansMegaphone", icone = "megaphone", nom = "Mégaphone", allume = "Oui", eteint = "Non" },
	{ cle = "SansTalents", icone = "micro", nom = "Scène de talents", allume = "Oui", eteint = "Non" },
	{ cle = "SansVitesse", icone = "vitesse", nom = "Vitesse", allume = "Rapide", eteint = "Normale", apres = Config.MINUTES_AVANTAGES },
	{ cle = "SansSaut", icone = "saut", nom = "Saut", allume = "Super", eteint = "Normal", apres = Config.MINUTES_AVANTAGES },
} do
	local carte = Interface.carte(cartes, r.icone, r.nom, function()
		regler(r.cle, not player:GetAttribute(r.cle))
	end, { LayoutOrder = rang })
	table.insert(rafraichir, function()
		local allume = not player:GetAttribute(r.cle)
		carte:SetAttribute("Choisi", allume)
		carte:SetAttribute("Detail", if allume then r.allume else r.eteint)
		carte.Visible = (player:GetAttribute("Actif") or 0) >= (r.apres or 0) -- pas encore débloqué : rien à régler
	end)
end
Interface.carte(cartes, "album", "Mon album photo", function()
	(require(script.Parent.Photo) :: any).album() -- chargé au clic : une panne du photomaton laisse le menu entier
end, { LayoutOrder = 10 }):SetAttribute("Detail", "Ouvrir")
-- « Animations réduites » suit le réglage de Roblox au départ, puis le dernier choix du joueur.
if player:GetAttribute("AnimReduites") == nil then
	player:SetAttribute("AnimReduites", GuiService.ReducedMotionEnabled)
end
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	regler("AnimReduites", GuiService.ReducedMotionEnabled)
end)

-- 2. Les soldes, puis les autocollants : ils se rangent deux par deux
local pieces, tickets = Interface.compteur(Interface.menu, "piece", 1), Interface.compteur(Interface.menu, "ticket", 2)
table.insert(rafraichir, function()
	pieces.Text = tostring(player:GetAttribute("Pieces") or 0)
	tickets.Text = tostring(player:GetAttribute("Tickets") or 0)
end)
local boutons = Interface.creer("Frame", Interface.menu, {
	LayoutOrder = 3,
	AutomaticSize = Enum.AutomaticSize.XY,
	Size = UDim2.new(),
	BackgroundTransparency = 1,
})
Interface.autocollant(boutons, "boutique", "Boutique", Boutique.ouvrir, { Name = "Boutique", LayoutOrder = 1 })
Interface.autocollant(boutons, "recompenses", "Mes récompenses", Recompenses.ouvrir, { LayoutOrder = 2 }, "Récompenses")
Interface.autocollant(boutons, "pseudo", "Mon pseudo", MonPseudo.ouvrir, { LayoutOrder = 3 }, "Pseudo")
Interface.autocollant(boutons, "reglages", "Réglages", reglages.ouvrir, { LayoutOrder = 4 })

local function toutRafraichir()
	for _, f in rafraichir do
		f()
	end
end
player.AttributeChanged:Connect(toutRafraichir)
toutRafraichir()

return nil

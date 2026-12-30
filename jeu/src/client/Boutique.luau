-- La boutique en Robux : la liste des articles, puis une fiche pour essayer et acheter. Elle ne s'ouvre que si le joueur appuie sur le petit sac.
-- Tout achat est choisi avant de payer, et passe par la fenêtre officielle de Roblox.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Config = require(ReplicatedStorage.Commun.Config)
local Lots = require(ReplicatedStorage.Commun.Lots)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Poste = require(script.Parent.Poste)
local Vignette = require(script.Parent.Vignette)
local player = Players.LocalPlayer

-- Roblox a sa propre boutique, dans son menu : elle vendrait un modèle sans le faire choisir, et le Fly à qui l'a déjà.
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.ExperienceShop, false)

local Boutique = {}
local liste = Interface.fenetre("Boutique")
local rafraichir: { () -> () } = {}
local function toutRafraichir()
	for _, f in rafraichir do
		f()
	end
end

local function possede(lot: string): boolean
	return player:GetAttribute(if Lots.sorte(lot) then Lots.attribut(lot) else "Pass_" .. lot) == true
end

-- 1. Essayer sur soi. « Essai_Titre », « Essai_Fly »… : ces attributs n'existent que sur cet appareil, et passent devant le lot porté.
local CONSEILS = { Fly = "Garde le saut appuyé pour monter.", Trainee = "Marche pour la voir." }
local numeros: { [string]: number } = {} -- le dernier essai de chaque sorte
local function essayer(sorte: string, lot: string)
	if sorte ~= "Titre" then -- le reste ne se voit que debout
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if Poste.occupe() then
			Interface.afficher("Finis d'abord ton tour.")
			return
		elseif humanoid and humanoid.Sit then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
	local cle = "Essai_" .. sorte
	local n = (numeros[cle] or 0) + 1
	numeros[cle] = n
	Interface.fermer()
	player:SetAttribute(cle, lot)
	Interface.afficher(`Essai gratuit : {Config.ESSAI_BOUTIQUE} secondes. {CONSEILS[sorte] or "Les autres ne le voient pas."}`)
	task.delay(Config.ESSAI_BOUTIQUE, function()
		if n == numeros[cle] then -- sinon, un essai plus récent a pris la suite
			player:SetAttribute(cle, nil)
			Interface.afficher("Essai fini. Tu retrouves la boutique avec le petit sac.", true)
		end
	end)
end

-- 2. La fiche d'un article : un texte ou une grille de modèles, puis « Retour », « Essayer » et « Acheter ».
type Article = { id: number, cle: string, nom: string, texte: string? }
local function fiche(article: Article, prix: () -> string, acheter: (string) -> ()): () -> ()
	local modeles = Config.MODELES[article.cle]
	local f = Interface.fenetre(article.nom, nil, liste.ouvrir)
	local choix = if modeles then nil else article.cle
	local cases: { [string]: Vignette.Case } = {}

	Interface.texte(f.corps, if modeles then "Choisis ton modèle. Il est à toi pour toujours." else article.texte or "", {
		LayoutOrder = 1,
		Size = UDim2.new(1, -10, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
	Interface.bouton(f.pied, "Retour", false, liste.ouvrir, { LayoutOrder = 1, Size = UDim2.fromOffset(100, 48) })
	local essai = Interface.bouton(f.pied, `Essayer {Config.ESSAI_BOUTIQUE} s`, false, function()
		if article.cle == "VIP" then
			essayer("Fly", "Fly") -- compris dans le VIP
		elseif choix then
			essayer(article.cle, choix)
		end
	end, { LayoutOrder = 2, Size = UDim2.fromOffset(124, 48) })
	local achat = Interface.bouton(f.pied, "", true, function()
		if choix and prix() ~= "Bientôt" and not possede(choix) then
			acheter(choix)
		end
	end, { LayoutOrder = 3, Size = UDim2.fromOffset(160, 48) })

	local function ecrire()
		local p = prix()
		for lot, case in cases do
			case.montrer(true, if possede(lot) then "Obtenu" else p, lot == choix)
		end
		essai.Visible = choix ~= nil and (modeles ~= nil or article.cle == "Fly" or article.cle == "VIP")
		achat.Visible = choix ~= nil
		achat.Text = if choix and possede(choix) then "Obtenu" elseif p == "Bientôt" then p elseif p == "" then "Acheter" else `Acheter : {p}`
	end
	if modeles then
		local grille = Vignette.grille(f.corps, 2)
		for place, lot in Lots.TOUS do
			if (Lots.sorte(lot) :: Lots.Sorte).cle == article.cle then
				cases[lot] = Vignette.creer(grille, lot, function()
					choix = lot
					ecrire()
				end)
				cases[lot].bouton.LayoutOrder = place
			end
		end
	end
	table.insert(rafraichir, ecrire)
	return function()
		ecrire()
		f.ouvrir()
	end
end

-- 3. La liste
local rang = 0
local demandes: { () -> () } = {}
local function vendre(article: Article, genre: Enum.InfoType, acheter: (string) -> ())
	rang += 1
	local modeles = Config.MODELES[article.cle] ~= nil
	local construit = modeles or article.texte ~= nil -- sinon : rien à essayer, rien à payer
	local enVente, robux = construit and article.id ~= 0, nil :: number?
	local function prix(): string -- vide tant que Roblox ne l'a pas dit : il change selon le pays du joueur
		return if not enVente then "Bientôt" elseif robux then `{robux} Robux` else ""
	end
	table.insert(demandes, function()
		local ok, info = pcall(function()
			return if prix() == "" then MarketplaceService:GetProductInfoAsync(article.id, genre) else nil
		end)
		if ok and info then
			robux, enVente = info.PriceInRobux, info.IsForSale ~= false
			toutRafraichir()
		end
	end)
	local ouvrir: (() -> ())? = nil
	local ligne = Interface.bouton(liste.corps, "", construit, function()
		if not construit then
			Interface.afficher("Bientôt disponible !")
			return
		end
		local montrer = ouvrir or fiche(article, prix, acheter)
		ouvrir = montrer
		montrer()
	end, { LayoutOrder = rang, Size = UDim2.new(1, -10, 0, 48) })
	table.insert(rafraichir, function()
		local etat = if not modeles and possede(article.cle) then "Obtenu" else prix()
		ligne.Text = if etat == "" then article.nom else `{article.nom} : {etat}`
		ligne.Visible = not (article.cle == "Fly" and possede("VIP")) -- le VIP a déjà le Fly
	end)
end
for _, produit in Config.PRODUITS do
	vendre(produit, Enum.InfoType.Product, function(lot)
		Liaison.envoyer("Acheter", lot) -- le serveur note le modèle choisi, puis ouvre la fenêtre de Roblox
	end)
end
for _, pass in Config.PASS do
	vendre(pass, Enum.InfoType.GamePass, function()
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end)
end
player.AttributeChanged:Connect(toutRafraichir)
toutRafraichir()
function Boutique.ouvrir()
	for _, demander in demandes do -- à chaque ouverture, les prix qui manquent encore
		task.spawn(demander)
	end
	liste.ouvrir()
end

return Boutique

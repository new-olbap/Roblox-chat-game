-- Vitesse et super saut débloqués : une petite fête autour du joueur. La progression se lit dans « Mes récompenses ».
local Players = game:GetService("Players")

local Anim = require(script.Parent.Anim)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Sons = require(script.Parent.Sons)

Liaison.ecouter("Avantages", function()
	Interface.afficher("Vitesse et super saut débloqués, pour toujours ! À régler dans « Réglages ».")
	Sons.jouer("gagne")
	local perso = Players.LocalPlayer.Character
	local corps = perso and perso:FindFirstChild("HumanoidRootPart")
	if not corps or Anim.reduites() then
		return
	end
	for _, nom in { "jaune", "rouge", "canard" } do
		local gerbe = Interface.creer("ParticleEmitter", corps, {
			Enabled = false,
			Color = ColorSequence.new(Interface.couleur(nom)),
			Size = NumberSequence.new(0.5, 0.2),
			Lifetime = NumberRange.new(1, 1.8),
			Speed = NumberRange.new(10, 16),
			SpreadAngle = Vector2.new(50, 50),
			Acceleration = Vector3.new(0, -14, 0),
			Drag = 1,
		})
		gerbe:Emit(12)
		task.delay(3, gerbe.Destroy, gerbe)
	end
end)

return nil

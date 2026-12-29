-- Stand de tir : vue de face, score et temps restant.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Interface = require(script.Parent.Interface)
local Poste = require(script.Parent.Poste)
local player = Players.LocalPlayer
local lignes = Workspace.Carte.StandTir.Lignes

local score = Interface.bandeau(1)
local ping = Interface.creer("Sound", Interface.gui, { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.4 })
player:GetAttributeChangedSignal("Score"):Connect(function()
	if (player:GetAttribute("Score") or 0) > 0 then
		ping:Play()
	end
end)

Poste.quand("Tir", function()
	Poste.camera(lignes[player:GetAttribute("Ligne")].Vue.CFrame)
	score.Visible = true
	return function()
		score.Visible = false
	end
end)

RunService.PreRender:Connect(function()
	if score.Visible then
		local reste = math.max(0, math.ceil((player:GetAttribute("FinTir") or 0) - Workspace:GetServerTimeNow()))
		score.Text = `Touche les cibles !  {player:GetAttribute("Score") or 0} pts, {reste} s`
	end
end)

return nil

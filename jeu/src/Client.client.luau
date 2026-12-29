-- Démarre chaque partie du jeu côté joueur. Si l'une tombe en panne, les autres continuent.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
for _, module in script:GetChildren() do
	task.spawn(require, module)
end

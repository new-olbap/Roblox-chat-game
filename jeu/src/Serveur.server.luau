-- Démarre chaque partie du jeu côté serveur. Si l'une tombe en panne, les autres continuent.
for _, module in script:GetChildren() do
	task.spawn(require, module)
end

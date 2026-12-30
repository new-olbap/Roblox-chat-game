-- Contrôle : la même fenêtre sur le plus petit téléphone, où les cases passent sur 3 colonnes. Pas une scène d'aperçu.
local scene = table.clone(require("./pseudo_menu"))
scene.largeur, scene.hauteur = 667, 375
return scene

-- Les mêmes photos que « pseudo_menu », sur un ordinateur.
local scene = table.clone(require("./pseudo_menu"))
scene.largeur, scene.hauteur = 1280, 720
return scene

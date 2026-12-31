-- Les mêmes photos que « interface », sur un ordinateur.
local scene = table.clone(require("./interface"))
scene.largeur, scene.hauteur = 1920, 1080
return scene

-- Les mêmes photos que « interface », sur le plus petit téléphone.
local scene = table.clone(require("./interface"))
scene.largeur, scene.hauteur = 667, 375
return scene

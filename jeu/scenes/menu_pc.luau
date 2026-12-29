-- Les mêmes photos que « menu », sur un ordinateur.
local scene = table.clone(require("./menu"))
scene.largeur, scene.hauteur = 1280, 720
return scene

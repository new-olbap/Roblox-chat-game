-- Quatre photos du stand de tir sur un téléphone : on attend un autre joueur, « 3 », le jeu, puis le résultat.
local scene = table.clone(require("./tir"))
scene.images, scene.ips = 4, 1
scene.chaque = function(sim, _, n)
	scene.jusqua(sim, scene.depart() + ({ -3.6, -2.5, 27, 46.9 })[n])
end
return scene

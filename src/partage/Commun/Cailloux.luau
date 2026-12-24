--!strict
-- La pluie de cailloux du Titan Bestial : un seul tirage de hasard, donné par une graine.
-- Le serveur compte les dégâts et chaque joueur dessine : tout le monde voit les mêmes cailloux.
local C = require(script.Parent.Parent.Config.Formes)
local Maths = require(script.Parent.Maths)
local Cailloux = {}
Cailloux.Chute = 90 -- gravité des cailloux, en studs par seconde au carré
Cailloux.Montee = 30 -- petit élan vers le haut

-- Vitesse de départ de chaque caillou.
function Cailloux.eventail(depart: Vector3, vers: Vector3, graine: number): { Vector3 }
	local K = C.Capacites.bestial.A
	local h = Random.new(graine)
	local base = CFrame.lookAt(Vector3.zero, Maths.unite(vers - depart))
	local liste = {}
	for i = 1, K.cailloux do
		local a, r = h:NextNumber(0, math.pi * 2), math.sqrt(h:NextNumber()) * K.ecart * (if i == 1 then 0 else 1)
		liste[i] = (base * CFrame.Angles(math.rad(math.sin(a) * r * 0.6), math.rad(math.cos(a) * r), 0)).LookVector * K.vitesse * h:NextNumber(0.9, 1.08) + Vector3.new(0, Cailloux.Montee, 0)
	end
	return liste
end
-- Où serait un caillou lancé droit sur la cible, `t` secondes après : sert à dessiner la trajectoire quand on vise.
function Cailloux.place(depart: Vector3, vers: Vector3, t: number): Vector3
	local v = Maths.unite(vers - depart) * C.Capacites.bestial.A.vitesse + Vector3.new(0, Cailloux.Montee, 0)
	return depart + v * t - Vector3.new(0, Cailloux.Chute * t * t / 2, 0)
end

return Cailloux

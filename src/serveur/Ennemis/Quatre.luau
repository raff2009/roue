--!strict
-- Titan à quatre pattes : bas et vif. Il passe dans les ruelles, grimpe sur les petites maisons et bondit.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local CE = require(Vertige.Config.Ennemis)
local Maths = require(Vertige.Commun.Maths)
local Etat = require(script.Parent.Parent.Etat)
local Commun = require(script.Parent.Commun)
local T = CE.Types.quatre
local Quatre = {}

function Quatre.creer(t: any)
	t.couche = 1 -- à quatre pattes, il passe là où les petits passent
	t.grimpeA = os.clock() + Maths.tirer(Commun.h, 1, T.grimpe)
end

local function chasser(t: any, dt: number)
	local maintenant = os.clock()
	local p = (Etat.corps(t.cible))
	-- Sa proie est en hauteur : il prend un toit.
	if maintenant > t.grimpeA and p.Y - t.pos.Y > t.taille * 0.9 and maintenant - t.vuA < 1 and Maths.plat(p - t.pos).Magnitude < 170 then
		t.grimpeA = maintenant + T.grimpe * Maths.tirer(Commun.h, 0.7, 1.4)
		if Commun.monter(t, p, T.toit) then
			return
		end
	end
	Commun.chasser(t, dt)
end

function Quatre.penser(t: any, dt: number)
	Commun.penser(t, dt, chasser)
end
return Quatre

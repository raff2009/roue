--!strict
-- Titan rapide : un sprinteur. Il s'accroche à une seule proie et plonge pour l'attraper,
-- mais il tourne mal : lancé à fond, il glisse dans les virages.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local CE = require(Vertige.Config.Ennemis)
local Maths = require(Vertige.Commun.Maths)
local Etat = require(script.Parent.Parent.Etat)
local Commun = require(script.Parent.Commun)
local Rapide = {}

function Rapide.creer(t: any)
	t.glisse = CE.Types.rapide.glisse
end

local function chasser(t: any, dt: number)
	-- Il se lance de plus en plus vite en ligne droite, et doit ralentir s'il a dépassé sa proie.
	local v = Maths.plat((Etat.corps(t.cible)) - t.pos)
	local ecart = math.abs(Maths.ecartAngle(t.lacet, Maths.lacet(v)))
	local voulu = if ecart > 1.2 then 0.45 else 1
	t.lance = Maths.versNombre(t.lance or 0.7, voulu, if voulu < 1 then 1.6 else 0.9, dt)
	Commun.chasser(t, dt, t.course * t.lance)
end

function Rapide.penser(t: any, dt: number)
	Commun.penser(t, dt, chasser)
end
return Rapide

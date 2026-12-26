--!strict
-- Titan Assaillant, côté serveur : mains durcies, rage puis fatigue, charge.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local Commun = require(script.Parent.Commun)
local Carte = require(script.Parent.Parent.Carte)
local K = C.Capacites.assaillant
local M = {} :: any

function M.A(e: any, f: any)
	-- Deux secondes de formation : il marche lentement et ne frappe pas ; ensuite ses poings font plus mal.
	local montee = K.A.montee / f.vite
	f.garde = false
	f.charge = os.clock() + montee
	f.formation = f.charge
	f.durci = os.clock() + montee + K.A.duree
	Commun.annoncer(e, "Diamant", montee, K.A.duree, f.vite)
end
function M.E(e: any, f: any)
	local t = os.clock()
	f.rage, f.fatigue = t + 0.9 + K.E.duree, t + 0.9 + K.E.duree + K.E.fatigue
	f.charge = t + 0.9 -- il hurle : pas de coup pendant ce temps
	f.rythme = C.Formes.assaillant.rythme * K.E.rythme
	Commun.annoncer(e, "Rage", 0.9 + K.E.duree, K.E.fatigue)
	task.delay(0.9 + K.E.duree, function()
		if e.forme == f then
			f.rythme = C.Formes.assaillant.rythme
			f.charge = math.max(f.charge, f.fatigue) -- à bout de souffle : plus un geste
			f.garde = false
		end
	end)
end
function M.R(e: any, f: any)
	Commun.annoncer(e, "Charge", K.R.duree)
	M.foncer(e, f, K.R, "buste")
end
-- Aussi utilisé par le Cuirassé : tout ce qui est devant vole.
function M.foncer(e: any, f: any, k: any, _os: string)
	f.charge = os.clock() + k.duree
	local touches = {}
	task.spawn(function()
		while Commun.tient(e, f) and os.clock() < f.charge do
			local r = e.racine :: BasePart
			Carte.ecrouler(r.Position, f.taille * 0.24)
			Commun.zone(e, r.Position + Vector3.new(0, f.taille * 0.5, 0) + Commun.avant(e) * f.taille * 0.18, f.taille * 0.24, k.degats, { pousse = 60, sonne = 1.6 }, touches)
			task.wait(0.08)
		end
	end)
end
-- Les mains durcies et la rage s'ajoutent à la force du poing.
function M.coup(_e: any, f: any, geste: string, q: any): number
	local t = os.clock()
	local force = 1
	if f.rage > t then
		force *= K.E.force
	end
	if f.durci > t and not string.find(geste, "genou") then
		force *= K.A.force
		q.boss, q.casse = K.A.contreBoss, true
	end
	return force
end
function M.coups(f: any): any
	return if f.rage > os.clock() then { coups = C.Formes.assaillant.rage } else C.Formes.assaillant
end
return M

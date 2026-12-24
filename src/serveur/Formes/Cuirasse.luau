--!strict
-- Titan Cuirassé, côté serveur : saisie et projection, charge épaule en avant, blindage.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local Reseau = require(Vertige.Commun.Reseau)
local Commun = require(script.Parent.Commun)
local Assaillant = require(script.Parent.Assaillant)
local Etat = require(script.Parent.Parent.Etat)
local K = C.Capacites.cuirasse
local HAUT = Vector3.new(0, 1, 0)
local M = {} :: any

-- Entre ses deux mains, devant lui et au-dessus.
local function mains(e: any, f: any): Vector3
	return (Commun.os(e, "poignetD", "tenir_titan", 0.5).Position + Commun.os(e, "poignetG", "tenir_titan", 0.5).Position) / 2 + Commun.avant(e) * f.taille * 0.03
end
local function lancer(e: any, f: any, dir: Vector3?)
	local x = f.tient
	f.tient = nil
	if not x then
		return
	end
	local vers = Maths.unite(Maths.plat(dir or Commun.avant(e)), Commun.avant(e))
	local lacet = Maths.lacet(vers)
	local g = Gestes.Liste.jeter_titan
	f.charge = os.clock() + (g.impacts[1] + 0.25) / f.rythme
	Commun.annoncer(e, "Jeter", lacet, if x.e then x.e.joueur.UserId else 0)
	task.delay(g.impacts[1] / f.rythme, function()
		if not Commun.vivante(x) then
			return
		end
		if not Commun.tient(e, f) then
			Commun.tenir(x, 0.1, "reception", nil)
			return
		end
		local p = (e.racine :: BasePart).Position - HAUT * 3 + vers * f.taille * 0.35 + HAUT * f.taille * 0.35
		Commun.projeter(e, x, vers * K.A.vitesse + HAUT * K.A.montee, K.A.degats, p)
	end)
end
function M.A(e: any, f: any, _point: Vector3?, _force: number?): boolean
	local geste = "saisir_titan"
	Commun.geste(e, geste)
	local impact = Gestes.Liste[geste].impacts[1] / f.rythme
	f.charge = os.clock() + impact + 0.3
	f.dernierCoup = os.clock()
	task.delay(impact, function()
		if not Commun.tient(e, f) then
			return
		end
		local x = Commun.devant(e, f.taille * 0.85, 0.35)
		if not x or x.taille > f.taille * 1.35 then
			return
		end
		if x.boss then
			Commun.toucher(e, x, C.Coup * 2, Commun.pos(x) + HAUT * x.taille * 0.6, { sonne = 1.5 })
			return
		end
		f.tient, f.charge = x, os.clock() + 0.25
		Commun.tenir(x, K.A.tenir + 2, "saisi", e)
		Commun.annoncer(e, "Tenir", if x.e then x.e.joueur.UserId else 0, if x.e then 0 else x.id, K.A.tenir)
		local fin = os.clock() + K.A.tenir
		while Commun.tient(e, f) and f.tient == x and Commun.vivante(x) and os.clock() < fin do
			local r = e.racine :: BasePart
			local _, lacet = r.CFrame:ToOrientation()
			-- Tenu par le cou : la gorge arrive dans les mains, les pieds pendent.
			Commun.placer(x, mains(e, f) - HAUT * x.taille * 0.84, lacet + math.pi)
			task.wait(0.05)
		end
		if f.tient == x then
			if Commun.tient(e, f) and Commun.vivante(x) then
				lancer(e, f, (f :: any).direction)
			else
				f.tient = nil
				if Commun.vivante(x) then
					Commun.tenir(x, 0.6, "reception", nil)
					Commun.placer(x, Commun.pos(x) - HAUT * 1000)
				end
			end
		end
	end)
	return true
end
-- A une deuxième fois : il jette, dans la direction de la caméra.
function M.encore(e: any, f: any, touche: string, point: Vector3?): boolean
	if touche == "A" and f.tient and os.clock() > f.charge then
		local dir = if point then point - (e.racine :: BasePart).Position else nil
		lancer(e, f, dir)
		return true
	end
	return false
end
function M.E(e: any, f: any)
	Commun.annoncer(e, "Epaule", K.E.duree)
	Assaillant.foncer(e, f, K.E, "epauleD")
end
function M.R(e: any, f: any)
	local a = C.Formes.cuirasse.armure.points
	f.reductionFin = os.clock() + K.R.duree
	f.armure = math.min(a, f.armure + a * K.R.repare)
	Commun.annoncer(e, "Blindage", K.R.duree)
	Commun.etat(e, "armure", Commun.stade(f))
	Reseau.Forme:FireClient(e.joueur, "vie", f.vie / C.Formes.cuirasse.vie, f.armure / a)
end
function M.fin(_e: any, f: any)
	local x = f.tient
	f.tient = nil
	if x and Commun.vivante(x) then
		Commun.tenir(x, 0.6, "reception", nil)
	end
end
local _ = Etat
return M

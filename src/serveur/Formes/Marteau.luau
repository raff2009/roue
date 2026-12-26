--!strict
-- Titan Marteau d'armes, côté serveur : l'épée, le grand marteau, et une attaque spéciale pour chacun.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local CC = require(Vertige.Config.CapacitesConfig)
local Gestes = require(Vertige.Commun.Gestes)
local Commun = require(script.Parent.Commun)
local Carte = require(script.Parent.Parent.Carte)
local K = C.Capacites.marteau
local HAUT = Vector3.new(0, 1, 0)
local M = {} :: any

-- L'arme met du temps à se former : pas un coup avant qu'elle soit finie.
local function forger(e: any, f: any, arme: string): boolean
	if f.arme == arme then
		return false
	end
	f.arme = arme
	f.garde = false
	f.charge = os.clock() + CC.Arme.Fin / f.vite
	f.formation = f.charge
	Commun.annoncer(e, "Forger", arme, f.vite)
	return true
end
-- Encore la même touche : il range son arme.
function M.encore(e: any, f: any, touche: string): boolean
	local arme = if touche == "A" then "epee" elseif touche == "E" then "masse" else nil
	if not arme or f.arme ~= arme then
		return false
	end
	if os.clock() > f.charge then
		f.arme = nil
		f.charge = os.clock() + 0.3
		Commun.annoncer(e, "Ranger", f.vite)
	end
	return true
end
function M.A(e: any, f: any): boolean
	return forger(e, f, "epee")
end
function M.E(e: any, f: any): boolean
	return forger(e, f, "masse")
end
function M.R(e: any, f: any): boolean
	if not f.arme then
		return false
	end
	local epee = f.arme == "epee"
	local geste = if epee then "epee_tour" else "masse_saut"
	local g = Gestes.Liste[geste]
	Commun.geste(e, geste)
	Commun.annoncer(e, "Special", f.arme)
	f.charge = os.clock() + (g.impacts[1] + 0.35) / f.rythme
	f.dernierCoup = os.clock()
	if epee then
		-- La lame fait tout le tour : on frappe à quatre instants, chaque cible une seule fois.
		local touches = {}
		for i = 0, 3 do
			task.delay((g.impacts[1] - 0.12 + i * 0.1) / f.rythme, function()
				if Commun.tient(e, f) then
					local p = (e.racine :: BasePart).Position + HAUT * f.taille * 0.5
					local n = Commun.zone(e, p, f.taille * 0.95, K.R.tour, { sonne = 1.6, pousse = 44 }, touches)
					Carte.ecrouler(p, f.taille * 0.5)
					if n > 0 then
						Commun.impact(e, p + Commun.avant(e) * f.taille * 0.5, 1.4)
					end
				end
			end)
		end
	else
		task.delay(g.impacts[1] / f.rythme, function()
			if Commun.tient(e, f) then
				local p = (e.racine :: BasePart).Position - HAUT * 3 + Commun.avant(e) * f.taille * 0.7
				Commun.zone(e, p + HAUT * 8, K.R.rayon, K.R.saut, { sonne = 2.2, pousse = 60, casse = true }, {})
				Carte.ecrouler(p, K.R.rayon * 0.8)
				Commun.impact(e, p, 3)
			end
		end)
	end
	return true
end
-- Il frappe le sol du poing : des pics blancs sortent l'un après l'autre, droit devant lui.
function M.T(e: any, f: any): boolean
	local g = Gestes.Liste.marteau
	local dans = g.impacts[1] / f.rythme
	Commun.annoncer(e, "Pics", f.rythme)
	f.charge = os.clock() + dans + 0.45
	f.dernierCoup = os.clock()
	task.delay(dans, function()
		if not Commun.tient(e, f) then
			return
		end
		local de, avant = (e.racine :: BasePart).Position - HAUT * 3, Commun.avant(e)
		local touches: { [any]: boolean } = {}
		for i = 1, K.T.nombre do
			local p = de + avant * f.taille * (0.35 + K.T.pas * i)
			Commun.zone(e, p + HAUT * f.taille * 0.2, K.T.rayon, K.T.degats, { sonne = 2, pousse = 10 }, touches)
			Carte.ecrouler(p, K.T.rayon)
			task.wait(K.T.delai)
			if not Commun.tient(e, f) then
				return
			end
		end
	end)
	return true
end
function M.coups(f: any): any
	return if f.arme then C.Formes.marteau.armes[f.arme] else C.Formes.marteau
end
function M.coup(_e: any, f: any, geste: string, q: any): number
	if f.arme == "masse" and string.sub(geste, 1, 5) == "masse" then
		q.casse, q.pousse, q.sonne = true, 48, 1.4
	end
	return if f.arme then 1 / C.Formes.marteau.forceCoup else 1
end
return M

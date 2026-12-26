--!strict
-- Titan Féminin, côté serveur : coup de pied circulaire, enchaînement en rythme, projection par-dessus l'épaule, bond. Le contre est dans Commun.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local Commun = require(script.Parent.Commun)
local Navigation = require(script.Parent.Parent.Navigation)
local Carte = require(script.Parent.Parent.Carte)
local K = C.Capacites.feminin
local HAUT = Vector3.new(0, 1, 0)
local M = {} :: any
M.Serie = K.E.gestes :: { string }

-- Un tour complet sur elle-même : le talon passe partout autour d'elle.
function M.A(e: any, f: any)
	local g = Gestes.Liste.circulaire_tour
	local dans = g.impacts[1] / f.rythme
	Commun.annoncer(e, "Circulaire", f.rythme)
	f.charge = os.clock() + dans + 0.4
	f.dernierCoup = os.clock()
	local touches: { [any]: boolean } = {}
	for i = 0, 2 do
		task.delay(dans + (i - 1) * 0.08, function()
			if not Commun.tient(e, f) then
				return
			end
			local p = (e.racine :: BasePart).Position - HAUT * 3
			for _, x in Commun.cibles(e) do
				local v = Maths.plat(Commun.pos(x) - p)
				if touches[x] or v.Magnitude > K.A.rayon + x.taille * 0.16 then
					continue
				end
				touches[x] = true
				Commun.impact(e, Commun.pos(x) + HAUT * math.min(x.taille, f.taille) * 0.7, 1.5)
				if x.boss or x.taille > f.taille * 1.2 then
					Commun.toucher(e, x, K.A.degats, Commun.pos(x) + HAUT * math.min(x.taille, f.taille) * 0.75, { sonne = 1.4, pousse = 40 })
				else
					Commun.projeter(e, x, Maths.unite(v, Commun.avant(e)) * K.A.vitesse + HAUT * K.A.montee, K.A.degats)
				end
			end
			Carte.ecrouler(p + HAUT * f.taille * 0.4, K.A.rayon * 0.7)
		end)
	end
end
function M.E(e: any, f: any)
	f.serie = K.E.coups
	Commun.annoncer(e, "Enchainement", K.E.coups)
	local ici = {}
	f.serieId = ici
	task.delay(K.E.coups * 1.2, function()
		if f.serieId == ici then
			f.serie = 0
		end
	end)
end
function M.coup(_e: any, f: any, geste: string, _q: any, final: boolean): number
	if f.serie > 0 and table.find(M.Serie, geste) then
		f.serie -= 1
		return (if f.serie == 0 and final then K.E.final else K.E.degats) / C.Coup / (C.Force[geste] or 1)
	end
	return 1
end
function M.coups(f: any): any
	return if f.serie > 0 then { coups = M.Serie } else C.Formes.feminin
end
function M.T(e: any, f: any)
	local g = Gestes.Liste.projection
	Commun.geste(e, "projection")
	f.charge = os.clock() + g.impacts[1] / f.rythme + 0.35
	f.dernierCoup = os.clock()
	task.delay(0.24 / f.rythme, function()
		if not Commun.tient(e, f) then
			return
		end
		local x = Commun.devant(e, f.taille * 0.8, 0.3)
		if not x or x.taille > f.taille * 1.3 then
			return
		end
		if x.boss then
			Commun.toucher(e, x, K.T.degats, Commun.pos(x) + HAUT * x.taille * 0.6, { sonne = 1.5 })
			return
		end
		local avant = Commun.avant(e)
		local debut, duree = os.clock(), (g.impacts[1] - 0.24) / f.rythme
		Commun.tenir(x, duree + 0.4, "saisi", e)
		Commun.annoncer(e, "Projeter", if x.e then x.e.joueur.UserId else 0, if x.e then 0 else x.id, duree)
		-- L'adversaire passe de devant à derrière elle, par-dessus son épaule.
		local de = Commun.pos(x)
		while os.clock() - debut < duree do
			local u = math.clamp((os.clock() - debut) / duree, 0, 1)
			local r = (e.racine :: BasePart).Position - HAUT * 3
			local p = de:Lerp(r - avant * f.taille * 0.42, u * u) + HAUT * math.sin(math.pi * u) * f.taille * 0.62
			Commun.placer(x, p, Maths.lacet(-avant) + u * math.pi)
			task.wait(0.05)
			if not Commun.tient(e, f) or not Commun.vivante(x) then
				return
			end
		end
		local r = (e.racine :: BasePart).Position - HAUT * 3
		Commun.projeter(e, x, -avant * 60 + HAUT * 4, K.T.degats, r - avant * f.taille * 0.42)
	end)
end
function M.R(e: any, f: any, point: Vector3?): boolean
	if not point then
		return false
	end
	local r = e.racine :: BasePart
	local v = point - r.Position
	local d = math.min(v.Magnitude, K.R.portee)
	local p = r.Position + Maths.unite(v) * d
	local arrivee = Vector3.new(p.X, Navigation.sol(p.X, p.Z), p.Z)
	local duree = math.max(0.35, d / K.R.vitesse)
	f.charge = os.clock() + duree
	Commun.annoncer(e, "Bond", arrivee, duree)
	task.delay(duree, function()
		if Commun.tient(e, f) then
			local touches = {}
			Commun.zone(e, arrivee + HAUT * f.taille * 0.4, K.R.rayon, K.R.degats, { sonne = 1.6 }, touches)
			Commun.zone(e, arrivee, K.R.rayon * 1.2, K.R.degats * 0.6, nil, touches)
		end
	end)
	return true
end
return M

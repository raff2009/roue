--!strict
-- Titan Mâchoire, côté serveur : bond sur le dos et nuque brisée, détente, rafale de griffes.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local Commun = require(script.Parent.Commun)
local K = C.Capacites.machoire
local HAUT = Vector3.new(0, 1, 0)
local M = {} :: any

function M.A(e: any, f: any, point: Vector3?): boolean
	-- La cible la plus proche du regard, à portée.
	local r = (e.racine :: BasePart).Position
	local vers = if point then Maths.unite(point - r) else Commun.avant(e)
	local mieux, x = -math.huge, nil
	for _, o in Commun.cibles(e) do
		local v = Commun.pos(o) + HAUT * o.taille * 0.6 - r
		local d = v.Magnitude
		local note = Maths.unite(v):Dot(vers) * 90 - d * 0.35
		if d < K.A.portee and Maths.unite(v):Dot(vers) > 0.45 and note > mieux then
			mieux, x = note, o
		end
	end
	if not x then
		return false
	end
	local d = (Commun.nuque(x) - r).Magnitude
	local vol = math.clamp(d / K.A.vitesse, 0.28, 0.9)
	local morsure = Gestes.Liste.mordre_nuque
	f.charge = os.clock() + vol + 1.25
	Commun.annoncer(e, "Nuque", if x.e then x.e.joueur.UserId else 0, if x.e then 0 else x.id, vol)
	task.delay(vol, function()
		if not Commun.tient(e, f) or not Commun.vivante(x) or (Commun.nuque(x) - (e.racine :: BasePart).Position).Magnitude > x.taille + 60 then
			return
		end
		if not x.boss then
			Commun.tenir(x, 1.3, "saisi", nil)
		end
		task.wait(morsure.impacts[1])
		if not Commun.tient(e, f) or not Commun.vivante(x) then
			return
		end
		local p = Commun.nuque(x)
		Commun.impact(e, p, 1.2)
		if x.e then
			-- Une grosse part de sa vie, qu'aucune garde n'arrête.
			Commun.toucher(e, x, C.Formes[x.id].vie * K.A.joueur / C.CoupJoueur / C.Nuque, p, { nuque = true, sansGarde = true, pousse = 0 })
		elseif x.boss then
			Commun.toucher(e, x, K.A.boss / C.Nuque, p, { nuque = true, boss = 1 })
		else
			Commun.toucher(e, x, 99999, p, { nuque = true })
		end
	end)
	return true
end
function M.E(e: any, f: any, point: Vector3?): boolean
	local r = (e.racine :: BasePart).Position
	local dir = if point then Maths.unite(point - r) else Commun.avant(e)
	Commun.annoncer(e, "Detente", dir, K.E.duree)
	local touches = {}
	for i = 1, 4 do
		task.delay(K.E.duree * i / 4, function()
			if Commun.tient(e, f) then
				Commun.zone(e, (e.racine :: BasePart).Position + HAUT * f.taille * 0.4, f.taille * 0.3, C.Coup * 0.6, nil, touches)
			end
		end)
	end
	return true
end
function M.R(e: any, f: any)
	Commun.annoncer(e, "Rafale", K.R.coups, K.R.tempo)
	f.charge = os.clock() + K.R.coups * K.R.tempo + 0.2
	f.dernierCoup = os.clock()
	for i = 1, K.R.coups do
		task.delay(0.1 + i * K.R.tempo, function()
			if Commun.tient(e, f) then
				local p = (e.racine :: BasePart).Position + Commun.avant(e) * f.taille * 0.5 + HAUT * f.taille * (0.35 + 0.12 * (i % 3))
				if Commun.zone(e, p, f.taille * 0.36, K.R.degats, { pousse = 6, sonne = 0.5 }) > 0 then
					Commun.impact(e, p, 0.5)
				end
			end
		end)
	end
end
return M

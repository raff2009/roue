--!strict
-- Titan Bestial, côté serveur : pluie de cailloux, cri qui commande, grand fauchage.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local CC = require(Vertige.Config.CapacitesConfig)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local Cailloux = require(Vertige.Commun.Cailloux)
local Reseau = require(Vertige.Commun.Reseau)
local Commun = require(script.Parent.Commun)
local Serveur = script.Parent.Parent
local Carte = require(Serveur.Carte)
local Etat = require(Serveur.Etat)
local Navigation = require(Serveur.Navigation)
local Titans = require(Serveur.Titans)
local Combat = require(Serveur.Combat)
local K = C.Capacites.bestial
local HAUT = Vector3.new(0, 1, 0)
local M = {} :: any

function M.A(e: any, f: any, point: Vector3?): boolean
	if not point then
		return false
	end
	-- Un lancer du bras droit, le suivant du bras gauche.
	local geste = if CC.Lancer.Alterne and f.lancerGauche then "rocher_g" else "rocher"
	f.lancerGauche = not f.lancerGauche
	local g = Gestes.Liste[geste]
	local cible: Vector3 = point
	f.point = nil -- on oublie ce qu'il visait la fois d'avant
	Commun.annoncer(e, "Rocher", cible, geste, f.rythme)
	local dans = g.impacts[1] / f.rythme
	f.charge = os.clock() + dans + 0.3
	f.dernierCoup = os.clock()
	task.delay(dans, function()
		if not Commun.tient(e, f) then
			return
		end
		local vise: Vector3 = f.point or cible
		local depart = Commun.main(e, geste, g.impacts[1], 0)
		local graine = math.random(1, 1e6)
		Commun.annoncer(e, "Pluie", depart, vise, graine)
		local touches: { [any]: number } = {}
		for i, w in Cailloux.eventail(depart, vise, graine) do
			task.spawn(function()
				local p, v = depart, w
				for _ = 1, math.ceil(Cailloux.Duree / 0.05) do
					local q = p + v * 0.05
					v -= HAUT * Cailloux.Chute * 0.05
					local mur = Carte.rayon(p, q)
					local fin = if mur then mur.Position else nil
					if not fin then
						for _, x in Commun.cibles(e) do
							local bas = Commun.pos(x)
							if Maths.distanceSegments(p, q, bas, bas + HAUT * x.taille * 0.95) < x.taille * 0.16 + 5 then
								fin = (p + q) / 2
								break
							end
						end
					end
					if fin or q.Y < Navigation.sol(q.X, q.Z) or (q - depart).Magnitude > K.A.portee then
						local ici = fin or q
						if e.forme == f then
							for _, x in Commun.cibles(e) do
								-- Trois cailloux au plus sur la même cible : la pluie couvre une zone, elle ne foudroie pas.
								if (touches[x] or 0) < 3 and Maths.distanceSegment(ici, Commun.pos(x), Commun.pos(x) + HAUT * x.taille * 0.95) < K.A.rayon + x.taille * 0.16 then
									touches[x] = (touches[x] or 0) + 1
									Commun.toucher(e, x, K.A.degats, ici, { sonne = 1 })
								end
							end
						end
						if i % 4 == 1 then
							Carte.ecrouler(ici, K.A.rayon * 0.9)
						end
						return
					end
					p = q
					task.wait(0.05)
				end
			end)
		end
	end)
	return true
end
function M.E(e: any, f: any)
	Commun.annoncer(e, "Cri", K.E.rayon)
	f.charge = os.clock() + K.E.pose
	task.delay(0.55, function()
		if not Commun.tient(e, f) then
			return
		end
		local p = (e.racine :: BasePart).Position
		for _, x in Commun.cibles(e) do
			if Maths.plat(Commun.pos(x) - p).Magnitude < K.E.rayon then
				if x.e then
					local o = x
					o.hypnose = os.clock() + K.E.hypnose
					o.garde = false
					Etat.diffuser(Reseau.Forme, "hypnose", o.e.joueur.UserId, K.E.hypnose)
				elseif x.boss then
					Titans.etourdir(x, 1.4)
				else
					Titans.interrompre(x)
					x.etat = "libre"
					x.obeit = { fin = os.clock() + K.E.obeissance, frapper = function(autre: any, d: number, dir: Vector3)
						if not Combat.blesser(autre, d, e, true, dir) then
							Titans.etourdir(autre, 0.8, dir * 14)
						end
					end }
					Etat.diffuser(Reseau.Forme, "obeit", x.id, K.E.obeissance)
				end
			end
		end
	end)
end
function M.R(e: any, f: any)
	local g = Gestes.Liste.grand_bras
	Commun.annoncer(e, "Fauchage")
	local dans = g.impacts[1] / f.rythme * 0.9
	f.charge = os.clock() + dans + 0.4
	f.dernierCoup = os.clock()
	task.delay(dans, function()
		if not Commun.tient(e, f) then
			return
		end
		local p = (e.racine :: BasePart).Position
		Carte.ecrouler(p, K.R.rayon * 0.8)
		Commun.impact(e, p + Commun.avant(e) * f.taille * 0.6 + HAUT * f.taille * 0.4, 1.5)
		for _, x in Commun.cibles(e) do
			local v = Maths.plat(Commun.pos(x) - p)
			if v.Magnitude < K.R.rayon + x.taille * 0.15 then
				if x.boss or x.taille > f.taille * 1.2 then
					Commun.toucher(e, x, K.R.degats, Commun.pos(x) + HAUT * x.taille * 0.6, { sonne = 1.5 })
				else
					Commun.projeter(e, x, Maths.unite(v, Commun.avant(e)) * K.R.vitesse + HAUT * K.R.montee, K.R.degats)
				end
			end
		end
	end)
end
return M

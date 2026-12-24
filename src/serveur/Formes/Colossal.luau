--!strict
-- Titan Colossal, côté serveur : vapeur brûlante, coup de pied dévastateur, grande explosion.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local Reseau = require(Vertige.Commun.Reseau)
local Commun = require(script.Parent.Commun)
local Serveur = script.Parent.Parent
local Carte = require(Serveur.Carte)
local Etat = require(Serveur.Etat)
local Joueurs = require(Serveur.Joueurs)
local K = C.Capacites.colossal
local HAUT = Vector3.new(0, 1, 0)
local M = {} :: any

-- Les soldats adverses aussi sont brûlés et repoussés, mais seulement là où les duels sont permis.
local function soldats(e: any, p: Vector3, rayon: number, degats: number, pousse: number)
	if not Commun.duel() then
		return
	end
	for _, o in Etat.joueurs do
		local r = o.racine
		if o ~= e and r and not o.forme and Etat.actif(o) then
			local v = r.Position - p
			if Maths.plat(v).Magnitude < rayon and math.abs(v.Y) < 130 then
				Reseau.Forme:FireClient(o.joueur, "souffle", p, pousse)
				Joueurs.blesser(o, degats, Maths.unite(v, HAUT), "vapeur")
			end
		end
	end
end
function M.A(e: any, f: any)
	Commun.annoncer(e, "Vapeur", K.A.duree, K.A.rayon)
	f.vapeur = os.clock() + K.A.duree
	task.spawn(function()
		while Commun.tient(e, f) and os.clock() < f.vapeur do
			local p = (e.racine :: BasePart).Position
			for _, x in Commun.cibles(e) do
				local v = Maths.plat(Commun.pos(x) - p)
				if v.Magnitude < K.A.rayon + x.taille * 0.15 then
					local proche = 1 - 0.6 * v.Magnitude / K.A.rayon
					Commun.toucher(e, x, K.A.degats * 0.5 * proche, Commun.pos(x) + HAUT * x.taille * 0.6, { sonne = 0.7, pousse = K.A.pousse * 0.35 * proche, sansGarde = true })
				end
			end
			soldats(e, p, K.A.rayon, 7, K.A.pousse)
			task.wait(0.5)
		end
	end)
end
function M.E(e: any, f: any)
	local g = Gestes.Liste.coup_pied_lourd
	Commun.geste(e, "coup_pied_lourd")
	Commun.annoncer(e, "CoupDePied")
	local dans = g.impacts[1] / f.rythme
	f.charge = os.clock() + dans + 0.35
	f.dernierCoup = os.clock()
	task.delay(dans, function()
		if not Commun.tient(e, f) then
			return
		end
		local av = Commun.avant(e)
		local p = (e.racine :: BasePart).Position + av * f.taille * 0.42
		Carte.ecrouler(p, K.E.rayon)
		Carte.ecrouler(p + av * K.E.rayon * 0.8, K.E.rayon * 0.8)
		Commun.impact(e, p + HAUT * f.taille * 0.12, 3)
		for _, x in Commun.cibles(e) do
			local v = Maths.plat(Commun.pos(x) - p)
			if v.Magnitude < K.E.rayon + x.taille * 0.15 and v:Dot(av) > -K.E.rayon * 0.7 then
				if x.boss or x.taille > f.taille * 0.9 then
					Commun.toucher(e, x, K.E.degats, Commun.pos(x) + HAUT * x.taille * 0.5, { sonne = 2 })
				else
					Commun.projeter(e, x, av * K.E.vitesse + HAUT * K.E.montee, K.E.degats)
				end
			end
		end
		soldats(e, p, K.E.rayon, 45, 120)
	end)
end
function M.R(e: any, f: any)
	local reste = Maths.borne01((f.fin - os.clock()) / C.Duree)
	Commun.annoncer(e, "Explosion", K.R.charge, K.R.rayon)
	f.charge = os.clock() + K.R.charge
	f.fin = math.max(f.fin, os.clock() + K.R.charge + 0.5)
	task.delay(K.R.charge, function()
		if not Commun.tient(e, f) then
			return
		end
		local degats = K.R.degatsMin + (K.R.degatsMax - K.R.degatsMin) * reste
		local p = (e.racine :: BasePart).Position
		for _, x in Commun.cibles(e) do
			local d = Maths.plat(Commun.pos(x) - p).Magnitude - x.taille * 0.15
			if d < K.R.rayon then
				Commun.toucher(e, x, degats * (1 - 0.4 * d / K.R.rayon), Commun.pos(x) + HAUT * x.taille * 0.6, { boss = 0.45, sonne = 2.5, sansGarde = true })
			end
		end
		soldats(e, p, K.R.rayon * 0.8, 70, 150)
		Carte.ecrouler(p, K.R.rayon * 0.45)
		Commun.finir(e, "explosion")
	end)
end
return M

--!strict
-- Titan Colossal : plus haut que le mur. Lent, il balaie très large, écrase les maisons
-- et souffle une vapeur brûlante qui repousse tout le monde.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Raids).Colossal
local CT = require(Vertige.Config.Titans)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Titans = require(script.Parent.Parent.Titans)
local Joueurs = require(script.Parent.Parent.Joueurs)
local Navigation = require(script.Parent.Parent.Navigation)
local Carte = require(script.Parent.Parent.Carte)
local Etat = require(script.Parent.Parent.Etat)
local Commun = require(script.Parent.Commun)

return function(): any
	local b = Commun.nouveau()
	local prochaineVapeur = os.clock() + 14
	local vapeur, tic = 0, 0
	local base = b.annuler
	function b.annuler()
		base()
		if vapeur > 0 and b.t then
			vapeur = 0
			Commun.signaler(b.t, "vapeur", 0, 0)
		end
	end
	function b.surPhase(phase: number)
		b.vitesse = 1 + (phase - 1) * 0.14
		prochaineVapeur = 0
	end
	function b.surCoup(t: any, zone: string, degats: number, _e: any): (number, string, boolean)
		if vapeur > os.clock() then
			return 0, "rebond", false
		end
		if zone == "nuque" then
			return degats * (if t.etat == "genoux" then 1.4 else 1), "nuque", false
		end
		return degats, "touche", false
	end
	function b.penser(t: any, dt: number)
		local maintenant = os.clock()
		b.t = t
		if vapeur > 0 then
			t.vitesse = 0
			if maintenant > vapeur then
				vapeur = 0
				Titans.jouer(t, nil)
				t.prochaine = maintenant + 1.2
				return
			end
			-- La vapeur sort du haut du corps : brûlure et souffle.
			tic += dt
			if tic >= 0.4 then
				tic = 0
				local centre = t.pos + Vector3.new(0, t.taille * 0.62, 0)
				for _, e in Etat.joueurs do
					if Etat.actif(e) and e.racine then
						local p = (Etat.corps(e))
						local bas = Vector3.new(centre.X, math.clamp(p.Y, t.pos.Y, centre.Y + 20), centre.Z)
						if (p - bas).Magnitude < C.rayonVapeur * (if p.Y < t.pos.Y + t.taille * 0.35 then 0.6 else 1) then
							Joueurs.blesser(e, C.degatsVapeur * 0.4 * t.degats, Maths.unite(p - bas), "vapeur")
							Reseau.Combat:FireClient(e.joueur, "souffle", bas, 46)
						end
					end
				end
			end
			return
		end
		if Commun.phases(b, t) then
			return
		end
		if maintenant > prochaineVapeur and maintenant > t.prochaine then
			local pres = false
			for _, e in Etat.joueurs do
				if Etat.actif(e) and e.racine and Maths.plat(e.racine.Position - t.pos).Magnitude < C.rayonVapeur * 1.5 then
					pres = true
				end
			end
			if pres then
				prochaineVapeur = maintenant + C.delaiVapeur / b.vitesse
				Commun.signaler(t, "vapeur", 1.3, C.dureeVapeur)
				Titans.montrer(t, "durcir", 1.3, nil, function()
					vapeur = os.clock() + C.dureeVapeur
				end)
				return
			end
		end
		local cible = t.cible
		if not cible then
			return
		end
		local p = (Etat.corps(cible))
		local plat = Maths.plat(p - t.pos)
		if maintenant >= t.prochaine then
			local noms = Titans.attaquesPossibles(t, p, C.attaques)
			if #noms > 0 then
				local nom = Titans.tirerAttaque(noms)
				local q = Titans.attaquer(t, CT.Attaques[nom], p, b.vitesse)
				if nom == "marteau" or nom == "balayage" then
					-- Ses poings emportent les maisons.
					q.quand = function()
						local devant = Vector3.new(-math.sin(t.lacet), 0, -math.cos(t.lacet))
						Carte.ecrouler(t.pos + devant * t.taille * 0.45, t.taille * (if nom == "marteau" then 0.24 else 0.15))
					end
				end
				return
			end
		end
		-- Il avance tout droit : les maisons ne l'arrêtent pas.
		if plat.Magnitude > t.taille * 0.35 then
			local ecart = Titans.tourner(t, plat, dt)
			t.vitesse = Maths.versNombre(t.vitesse, t.course * b.vitesse * math.max(0, math.cos(math.min(1.5, ecart))), 1.5, dt)
			local devant = Vector3.new(-math.sin(t.lacet), 0, -math.cos(t.lacet))
			local q = t.pos + devant * t.vitesse * dt
			if Maths.plat(q).Magnitude < 330 then
				t.pos = Vector3.new(q.X, Maths.versNombre(t.pos.Y, Navigation.sol(q.X, q.Z), 3, dt), q.Z)
				tic += dt
				if tic > 0.5 then
					tic = 0
					Carte.ecrouler(t.pos, t.taille * 0.13)
				end
			else
				t.vitesse = Maths.versNombre(t.vitesse, 0, 3, dt)
			end
		else
			t.vitesse = Maths.versNombre(t.vitesse, 0, 3, dt)
			Titans.tourner(t, plat, dt)
		end
	end
	return b
end

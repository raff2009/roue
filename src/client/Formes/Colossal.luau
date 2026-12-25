--!strict
-- Titan Colossal, à l'écran : vapeur brûlante, coup de pied dévastateur, grande explosion.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local Gestes = require(Vertige.Commun.Gestes)
local Client = script.Parent.Parent
local Contexte = require(Client.Contexte)
local Effets = require(Client.Effets)
local Sons = require(Client.Sons)
local Ciel = require(Client.Ciel) :: any
local Commun = require(script.Parent.Commun)
local K = C.Capacites.colossal
local V = Vector3.new
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB
local M = { pouvoirs = {} } :: any
local BRULANT = rgb(255, 226, 200)

-- D'où sort la vapeur : tout le dos, les épaules, les côtes et les cuisses.
local BOUCHES = { "buste", "colonne", "epauleG", "epauleD", "cou", "hancheG", "hancheD", "coudeG", "coudeD", "genouG", "genouD" }
function M.pouvoirs.Vapeur(f: any, retard: number, duree: number, rayon: number)
	local t0 = os.clock() - retard
	f.charge = { nom = "Vapeur", mode = "libre", part = 0.5, debut = t0, fin = t0 + duree }
	Commun.jouer(f, "vapeur", 1, retard)
	Sons.titan("colossal", "effort", f.corps:os("tete").Position, 0.8)
	Sons.pendant("vapeur_pression", function(): Vector3
		return f.corps:os("buste").Position
	end, duree, 1)
	if not f.moi then
		Contexte.dire("annonce", "VAPEUR BRÛLANTE ! ÉLOIGNE-TOI")
	end
	-- Des jets continus sur le corps, et un mur de vapeur qui roule vers l'extérieur.
	local jets: { any } = {}
	for i, nom in BOUCHES do
		local p = Effets.piece(V(1, 1, 1), CFrame.new(f.pos), BRULANT, Enum.Material.SmoothPlastic, 1)
		local e = Effets.emetteur("vapeur", 4.6, p)
		e.Rate, e.Speed, e.Lifetime = 26, NumberRange.new(60, 130), NumberRange.new(0.8, 1.7)
		e.SpreadAngle, e.LightEmission = Vector2.new(38, 38), 0.45
		e.Color = ColorSequence.new(rgb(255, 244, 232), rgb(236, 224, 216))
		e.Enabled = true
		jets[i] = { p = p, nom = nom, a = i * 2.4 }
	end
	-- L'air qui tremble : une grande bulle de verre presque invisible déforme ce qu'il y a derrière.
	local air = Effets.piece(V(4, 4, 4), CFrame.new(f.pos), rgb(255, 250, 244), Enum.Material.Glass, 0.985)
	air.Shape = Enum.PartType.Ball
	local tour, sifflet = 0, 0
	Commun.effet(f, "vapeur", function(t: number, dt: number): boolean
		local u = math.clamp((t - t0) / 0.7, 0, 1) * math.clamp((t0 + duree - t) / 0.5, 0, 1)
		for _, j in jets do
			local cf = f.corps:os(j.nom)
			local d = CFrame.Angles(0, j.a + math.sin(t * 1.7 + j.a) * 0.5, 0) * CFrame.Angles(0.35, 0, 0)
			j.p.CFrame = CFrame.lookAt(cf.Position, cf.Position + (CFrame.Angles(0, f.lacet, 0) * d).LookVector) * CFrame.Angles(-math.pi / 2, 0, 0)
		end
		local d = math.min(2000, rayon * 1.5 * (0.35 + 0.65 * u) * (1 + 0.03 * math.sin(t * 11)))
		air.Size = V(d, d, d)
		air.CFrame = CFrame.new(f.pos + HAUT * f.taille * 0.4)
		tour += dt
		if tour > 0.09 then
			tour = 0
			for _ = 1, 3 do
				local a = math.random() * math.pi * 2
				local dir = V(math.cos(a), 0, math.sin(a))
				local r = rayon * (0.15 + 0.6 * math.random())
				Effets.souffle("vapeur", Commun.sol(f.pos + dir * r) + HAUT * 6, 3, 7, dir + HAUT * 0.25, BRULANT)
			end
			-- Tout ce qui traîne au sol est soufflé.
			local a = math.random() * math.pi * 2
			local p = Commun.sol(f.pos + V(math.cos(a), 0, math.sin(a)) * rayon * 0.4)
			Effets.gravats(p, 2, 1.6, 60, rgb(140, 128, 114))
		end
		sifflet -= dt
		if sifflet <= 0 then
			sifflet = 0.75
			Sons.jouer("vapeur", f.corps:os("buste").Position, 1, 0.8 + math.random() * 0.2)
			Effets.onde(f.pos, rayon, BRULANT, 0.9)
			Contexte.dire("tremble", f.pos, 0.6, rayon * 2.4)
		end
		return t < t0 + duree
	end, function()
		for _, j in jets do
			local e = j.p:FindFirstChildOfClass("ParticleEmitter")
			if e then
				e.Enabled = false
			end
			task.delay(2, function()
				j.p:Destroy()
			end)
		end
		air:Destroy()
	end)
end

function M.pouvoirs.CoupDePied(f: any, retard: number)
	local rythme = C.Formes.colossal.rythme
	local dans = Gestes.Liste.coup_pied_lourd.impacts[1] / rythme - retard
	f.charge = { nom = "CoupDePied", mode = "fixe", debut = os.clock(), fin = os.clock() + dans + 0.5 }
	-- La jambe monte lentement : terre et pierres tombent de la semelle.
	Commun.effet(f, "pied", function(t: number): boolean
		if math.random() < 0.6 then
			local p = f.corps:os("chevilleD").Position
			Effets.gravats(p, 1, f.taille * 0.012, 4, rgb(126, 112, 96))
			Effets.souffle("poussiere", p, 1, 3, -HAUT)
		end
		return t < f.charge.fin - 0.5
	end, nil)
	Sons.titan("colossal", "effort", f.corps:os("tete").Position, 1)
	Commun.apres(f, dans - 0.3, function()
		local p = f.corps:os("chevilleD").Position
		Commun.trainee(f, function()
			local q = f.corps:os("chevilleD").Position
			return q + HAUT * f.taille * 0.05, q - HAUT * f.taille * 0.03
		end, 0.5, rgb(236, 226, 210), 0.5)
		Sons.jouer("coup_air", p, 1, 0.65, 2.5)
	end)
	Commun.apres(f, dans, function()
		local av = Commun.avant(f)
		local p = Commun.sol(f.pos + av * f.taille * 0.42)
		Commun.fracas(p, K.E.rayon, 3, { cratere = true })
		Contexte.dire("tremble", p, 1.5, 1300)
		-- Le sol s'ouvre devant lui, et tout part vers l'avant.
		for i = 1, 3 do
			local q = Commun.sol(p + av * K.E.rayon * 0.75 * i)
			Commun.apres(f, i * 0.07, function()
				Effets.fissurer(q, K.E.rayon * (0.75 - 0.14 * i), { duree = 12 })
				Effets.gravats(q, 12, 5 - i * 0.8, 90, rgb(132, 118, 102))
				Effets.souffle("poussiere", q, 10, 6, av + HAUT * 0.8)
			end)
		end
	end)
end

function M.pouvoirs.Explosion(f: any, retard: number, charge: number, rayon: number)
	local t0 = os.clock() - retard
	f.charge = { nom = "Explosion", mode = "fixe", debut = t0, fin = t0 + charge + 0.4 }
	Commun.jouer(f, "explosion", 3 / charge, retard)
	Contexte.dire("annonce", if f.moi then "EXPLOSION..." else "GRANDE EXPLOSION : ÉLOIGNE-TOI")
	Sons.jouer("serum_gronde", f.corps:os("buste").Position, 1)
	-- Le cercle au sol prévient tout le monde, l'air est aspiré vers lui, la peau s'éclaire de l'intérieur.
	local anneau = Effets.piece(V(1, rayon * 2, rayon * 2), CFrame.new(f.pos + HAUT * 1.2) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 110, 50), Enum.Material.Neon, 0.9)
	anneau.Shape = Enum.PartType.Cylinder
	local tour = 0
	local fini = false
	Commun.halo(f, "explosionHalo", rgb(255, 150, 70), t0 + charge, function(t: number): number
		local u = math.clamp((t - t0) / charge, 0, 1)
		return u * u * (0.75 + 0.25 * math.sin(u * u * 70))
	end)
	Commun.effet(f, "explosion", function(t: number, dt: number): boolean
		local u = math.clamp((t - t0) / charge, 0, 1)
		anneau.Transparency = 0.9 - 0.3 * u * (0.5 + 0.5 * math.sin(u * u * 60))
		Ciel.demander("explosion" .. f.userId, f.pos, rgb(255, 104, 60), 0.75 * u, 0.4 * u)
		tour += dt
		if tour > 0.07 then
			tour = 0
			Effets.souffle("braise", f.corps:os("buste").Position, 6, 3)
			local a = math.random() * math.pi * 2
			local d = V(math.cos(a), 0, math.sin(a))
			Effets.souffle("poussiere", Commun.sol(f.pos + d * rayon * 0.5) + HAUT * 4, 3, 5, -d + HAUT * 0.2)
			Effets.souffle("vapeur", f.corps.monde[math.random(1, #f.corps.monde)].Position, 2, 4)
			Contexte.dire("tremble", f.pos, 0.3 + 0.5 * u, 500)
		end
		if t < t0 + charge then
			return true
		end
		fini = true
		return false
	end, function()
		anneau:Destroy()
		if fini then
			M.exploser(f, rayon)
		end
	end)
end
function M.exploser(f: any, rayon: number)
	local c = f.corps:os("buste").Position
	Commun.flash(c, 1100, 0.9, rgb(255, 226, 190), 0.5)
	Commun.boule(c, rayon * 0.7, 0.8, rgb(255, 214, 150), 0.95)
	Commun.boule(c, rayon * 0.95, 1.2, rgb(255, 128, 60), 0.5)
	Sons.jouer("explosion", c, 1)
	Contexte.dire("tremble", c, 1.6, 1800)
	for i = 0, 2 do
		task.delay(i * 0.12, function()
			Effets.onde(f.pos, rayon * (1 + 0.25 * i), rgb(255, 190, 120), 0.9)
		end)
	end
	Effets.gravats(f.pos, 44, 4.4, 130, rgb(120, 104, 92))
	Effets.fissurer(f.pos, rayon * 0.32, { duree = 20, cratere = true, braise = rgb(255, 120, 50) })
	for i = 1, 18 do
		local a = i / 18 * math.pi * 2
		local d = V(math.cos(a), 0.7, math.sin(a))
		Effets.souffle("fumeeNoire", f.pos + V(d.X, 0, d.Z) * rayon * 0.3, 4, 3.4, d)
		Effets.souffle("flamme", f.pos + V(d.X, 0.1, d.Z) * rayon * 0.2, 5, 5, d)
	end
	-- Le nuage monte en colonne.
	for i = 0, 7 do
		task.delay(0.1 + i * 0.11, function()
			Effets.souffle("fumeeNoire", f.pos + HAUT * (20 + i * 26), 7, 5 + i * 0.5, HAUT)
		end)
	end
	Ciel.pluieDeCendres(8)
end

return M

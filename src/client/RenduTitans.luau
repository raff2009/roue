--!strict
-- Affiche les titans du serveur : positions lissées, gestes à l'heure, pas lourds, mort en fumée.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Reseau = require(Vertige.Commun.Reseau)
local Paquet = require(Vertige.Commun.Paquet)
local Gestes = require(Vertige.Commun.Gestes)
local Maths = require(Vertige.Commun.Maths)
local General = require(Vertige.Config.General)
local CT = require(Vertige.Config.Titans)
local Contexte = require(script.Parent.Contexte)
local Corps = require(script.Parent.Corps)
local Ennemis = require(script.Parent.Ennemis)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Crier = require(script.Parent.Crier)
local RenduTitans = {}
local V = Vector3.new
local RETARD = 0.13 -- on affiche les titans avec ce petit retard, pour lisser le réseau

RenduTitans.liste = {} :: { [number]: any }

local function sol(p: Vector3): number
	local c = Contexte.carte
	return if c then c.hauteur(p.X, p.Z) else 0
end
RenduTitans.sol = sol

-- Tremblement selon la distance : la caméra écoute ce signal.
local function trembler(p: Vector3, force: number, portee: number)
	Contexte.dire("tremble", p, force, portee)
end

-- Les voix des titans ennemis : une parmi quatre, plus grave quand ils sont grands.
-- Les titans de raid ne crient que s'ils en ont le droit (Config/Cris et Crier) ; ici, seulement leur souffle d'effort, s'ils en ont un.
function RenduTitans.voix(t: any, quoi: string, volume: number?)
	local tete = t.corps:os("tete").Position
	if t.boss then
		Sons.titan(t.modele, "effort", tete, volume, if quoi == "mort" then 0.8 else 1)
		return
	end
	local ton = math.clamp(math.sqrt(35 / t.taille), 0.72, 1.35) * (0.96 + 0.08 * ((t.id * 7) % 10) / 10)
	local n = 1 + t.id % 4
	local nom = if quoi == "mort" then "ennemi_mort" elseif quoi == "cri" then "ennemi_cri_" .. n elseif t.type == "deviant" then "ennemi_deviant" else "ennemi_" .. n
	Sons.jouer(nom, tete, volume, ton, t.taille / 35)
end

function RenduTitans.naitre(f: any)
	local ancien = RenduTitans.liste[f.id]
	if ancien then
		ancien.corps:detruire()
	end
	local racine = CFrame.new(f.position) * CFrame.Angles(0, f.lacet, 0)
	local t: any = {
		id = f.id, modele = f.modele, type = f.type, taille = f.taille, boss = f.type == "boss",
		corps = Corps.nouveau(f.modele, f.taille, f.id, racine, f.style, f.look),
		tampon = { { t = workspace:GetServerTimeNow() - 1, p = f.position, l = f.lacet, r = 0 } },
		pos = f.position, lacet = f.lacet, vit = Vector3.zero, regard = 0,
		rythme = f.rythme or 1, visee = f.visee or 0, mort = false, tMort = 0, retard = 0, vapeur = 0, bras = {} :: { [string]: number },
		rage = false, durci = 0, ouvert = 0, souffle = nil :: any, garde = false, charge = 0,
	}
	t.look = f.look
	-- Perché sur un toit ou en plein saut, ses pieds suivent sa hauteur et non le sol.
	t.sol = function(p: Vector3): number
		local y = sol(p)
		return if t.pos.Y - y > t.taille * 0.12 + 3 then t.pos.Y else y
	end
	t.corps.surPas = function(p: Vector3)
		local k = t.taille / 40
		Effets.souffle("poussiere", p, if t.taille > 60 then 5 else 2, math.clamp(k * 1.1, 0.5, 5))
		if t.boss then
			Sons.titan(t.modele, "pas", p, 1, 1, math.max(0.7, k * 0.8))
		else
			Sons.jouer(if t.taille < 27 then "pas_leger" else "pas_titan", p, math.clamp(0.35 + k * 0.5, 0.3, 1), math.clamp(1.25 - k * 0.25, 0.7, 1.3), math.max(0.6, k))
		end
		trembler(p, 0.1 + 0.28 * k, t.taille * 4 + 40)
		Contexte.dire("pas", p, t.taille)
	end
	RenduTitans.liste[f.id] = t
	if f.look then
		Ennemis.prevoir(f.look)
	end
	if f.geste and f.geste > 0 then
		RenduTitans.geste(f.id, f.geste, f.t0, f.rythme, f.visee)
	end
	for cote, reste in (f.bras or {}) :: { [string]: number } do
		if reste > 0 then
			t.bras[cote] = os.clock() + reste
		end
	end
	if f.mort then
		RenduTitans.mourir(f.id, 0, f.geste)
	end
	Contexte.dire("titanNe", t)
end

function RenduTitans.geste(id: number, numero: number, t0: number, rythme: number, visee: number)
	local t = RenduTitans.liste[id]
	if not t or t.mort then
		return
	end
	local nom = Gestes.Noms[numero]
	t.rythme, t.visee = rythme or 1, visee or 0
	local retard = math.clamp((workspace:GetServerTimeNow() - (t0 or 0)) * t.rythme, 0, 1.2)
	t.corps.anim:jouer(nom, retard)
	t.gesteNom = nom
	if nom and Gestes.Liste[nom].cri then
		-- Un cri : son geste avance à la vitesse du son.
		t.rythme = 1
		Crier.lancer({ id = t.modele, cle = t, corps = t.corps, retard = retard, actif = function(): boolean
			return not t.mort and RenduTitans.liste[id] == t
		end })
	elseif nom == "defier" or nom == "dresser" then
		-- Il ne crie pas : on n'entend que la vapeur et son poids.
		local dans = Gestes.Liste[nom].impacts[1] / t.rythme - retard
		task.delay(math.max(0, dans), function()
			if t.gesteNom == nom and not t.mort then
				local p = if nom == "dresser" then t.corps:os("orteilD").Position else t.pos
				p = V(p.X, sol(p), p.Z)
				Sons.titan(t.modele, "pas", p, 1, 0.85, math.max(1, t.taille / 45))
				Sons.jouer("vapeur", t.corps:os("buste").Position, 0.9)
				Effets.onde(p, t.taille * 0.7)
				for i = 1, 6 do
					local a = i / 6 * math.pi * 2
					Effets.souffle("vapeur", t.corps:os("buste").Position, 2, math.clamp(t.taille / 22, 0.6, 5), V(math.cos(a), 0.2, math.sin(a)))
				end
				trembler(p, 0.7, 260 + t.taille * 2)
			end
		end)
	elseif nom == "repere" then
		RenduTitans.voix(t, if t.boss then "voix" else "cri", 0.85) -- il t'a vu
	elseif nom and Gestes.Liste[nom].impacts[1] and Gestes.Liste[nom].main then
		-- Souffle du bras juste avant l'impact : le coup s'entend venir.
		task.delay(math.max(0, Gestes.Liste[nom].impacts[1] - 0.16 - retard) / t.rythme, function()
			if t.gesteNom == nom and not t.mort then
				local p = t.corps:os("buste").Position
				if t.boss then
					Sons.titan(t.modele, "vide", p, 1, 1, t.taille / 50)
				else
					Sons.jouer("coup_air", p, 0.6 + t.taille * 0.006, math.clamp(1.3 - t.taille / 120, 0.8, 1.2))
				end
				-- Il souffle ou gronde dans l'effort, pas à chaque fois.
				if math.random() < 0.55 then
					RenduTitans.voix(t, "voix", 0.8)
				end
			end
		end)
	end
end

function RenduTitans.mourir(id: number, userId: number, numero: number?, rythme: number?)
	local t = RenduTitans.liste[id]
	if not t or t.mort then
		return
	end
	t.mort = true
	t.tMort = os.clock()
	Sons.taire(t)
	t.corps.anim:taire()
	-- La chute dépend du côté d'où vient le coup : le serveur dit laquelle.
	local chute = Gestes.Noms[numero or 0]
	if not chute or string.sub(chute, 1, 4) ~= "mort" then
		chute = "mort"
	end
	t.corps.anim:jouer(chute, 0)
	local choc = Gestes.Liste[chute].impacts[1] or 1.15
	t.rythme = rythme or 1
	t.tueur = userId
	Contexte.dire("titanMort", t, userId)
	-- Le choc suit le geste, même quand la chute est au ralenti.
	t.chute = 0
	local suites: { { a: number, f: () -> () } } = {}
	t.suites = suites
	table.insert(suites, { a = choc, f = function()
		if chute == "mort_toit" then
			-- Le toit plie sous lui : tuiles, poutres et poussière.
			local ici = t.corps:os("buste").Position
			Sons.jouer("maison_brisee", ici, 0.8, 1.15)
			for k = 1, 5 do
				local q = ici + V((math.random() - 0.5) * t.taille * 0.3, -t.taille * 0.06, (math.random() - 0.5) * t.taille * 0.3)
				Effets.souffle("poussiere", q, 4, t.taille / 16)
				Effets.gravats(q, 2, t.taille / 26, 30, if k % 2 == 0 then Color3.fromRGB(150, 74, 54) else Color3.fromRGB(104, 74, 52), if k % 2 == 0 then Enum.Material.Slate else Enum.Material.Wood)
			end
		else
			Effets.onde(V(t.pos.X, sol(t.pos), t.pos.Z), t.taille * 0.8)
		end
		Sons.jouer("effondrement", t.pos, math.clamp(t.taille / 50, 0.5, 1), math.clamp(1.2 - t.taille / 200, 0.7, 1.15), math.clamp(t.taille / 45, 0.4, 2))
		trembler(t.pos, 0.3 + t.taille / 70, t.taille * 5)
	end })
	table.insert(suites, { a = choc + 1.4, f = function()
		Sons.jouer("evaporation", t.pos, math.clamp(t.taille / 45, 0.5, 1), 1, t.taille / 40)
	end })
end

function RenduTitans.retirer(id: number)
	local t = RenduTitans.liste[id]
	if t then
		Sons.taire(t)
		t.corps:detruire()
		RenduTitans.liste[id] = nil
	end
end

function RenduTitans.vider()
	for id in table.clone(RenduTitans.liste) do
		RenduTitans.retirer(id)
	end
end

-- Position lissée à l'instant voulu.
local function interpoler(t: any, instant: number)
	local b = t.tampon
	while #b > 2 and b[2].t <= instant do
		table.remove(b, 1)
	end
	local a, c = b[1], b[2]
	if not c then
		return a.p, a.l, a.r
	end
	local u = math.clamp((instant - a.t) / math.max(c.t - a.t, 1e-3), 0, 1.6)
	return a.p:Lerp(c.p, u), a.l + Maths.ecartAngle(a.l, c.l) * math.min(u, 1), c.r
end

local parNumero: { [number]: Player } = {}
local function cibleDe(n: number): Vector3?
	if n == 0 then
		return nil
	end
	local j = parNumero[n]
	if not j or not j.Parent or j:GetAttribute("Numero") ~= n then
		parNumero[n] = nil :: any
		for _, x in Players:GetPlayers() do
			if x:GetAttribute("Numero") == n then
				parNumero[n] = x
				j = x
				break
			end
		end
	end
	local perso = j and j.Character
	local r = perso and perso.PrimaryPart
	return if r then r.Position else nil
end

local BLANC = Color3.new(1, 1, 1)
local function habiller(t: any, dt: number)
	-- Couleur selon l'état : rage, peau durcie.
	local c = BLANC
	local maintenant = os.clock()
	if t.durci > maintenant then
		c = Color3.fromRGB(176, 214, 240)
	elseif t.rage then
		c = Color3.fromRGB(255, 196, 176)
	end
	if t.couleur ~= c then
		t.couleur = c
		t.corps:teinter(c)
	end
	t.vapeur += dt
	if t.vapeur > 0.12 then
		t.vapeur = 0
		local m = t.corps.monde
		local k = math.clamp(t.taille / 30, 0.5, 5)
		if t.mort then
			local age = t.chute
			if age > 0.6 and age < CT.Evaporation then
				for _ = 1, 2 do
					Effets.souffle("vapeur", m[math.random(1, #m)].Position, 2, k * 1.2)
				end
			end
		else
			if t.rage then
				Effets.souffle("vapeur", m[math.random(3, 7)].Position, 1, k)
			end
			if t.durci > maintenant then
				Effets.souffle("cristal", m[math.random(1, #m)].Position, 2, k)
			end
			if t.ouvert > maintenant then
				Effets.souffle("vapeur", t.corps:point("nuque"), 1, k * 0.7)
			end
			for cote, fin in t.bras do
				if fin > maintenant then
					Effets.souffle("vapeur", t.corps:os("coude" .. cote).Position, 1, k * 0.8)
				else
					t.bras[cote] = nil
				end
			end
			if t.charge > maintenant then
				Effets.souffle("poussiere", t.pos, 3, k * 1.4)
			end
			local s = t.souffle
			if s and maintenant > s.debut and maintenant < s.fin then
				for _ = 1, 3 do
					local a = math.random() * math.pi * 2
					local d = V(math.cos(a), 0.2, math.sin(a))
					Effets.souffle("vapeur", t.pos + V(d.X, 0, d.Z) * t.taille * 0.2 + V(0, t.taille * (0.15 + math.random() * 0.75), 0), 4, k * 1.6, d)
				end
				if maintenant - (t.sifflement or 0) > 0.9 then
					t.sifflement = maintenant
					Sons.jouer("vapeur", t.corps:os("buste").Position, 1)
				end
			end
		end
	end
end

function RenduTitans.avancer(dt: number)
	local cam = workspace.CurrentCamera
	local oeil = if cam then cam.CFrame.Position else Vector3.zero
	local avant = if cam then cam.CFrame.LookVector else V(0, 0, -1)
	local instant = workspace:GetServerTimeNow() - RETARD
	local basse = Contexte.options.qualite == "basse"
	local mini = if basse then 1 / 30 else 0
	local net = if basse then 0.55 else 1 -- en qualité basse, les corps légers arrivent plus tôt
	for _, t in RenduTitans.liste do
		t.retard += dt
		-- Loin ou derrière nous : on anime moins souvent.
		local v = t.pos - oeil
		local d = v.Magnitude - t.taille * 2
		local pas = mini
		if t.look then
			local n = Ennemis.niveau(v.Magnitude, t.taille, t.corps.niveau, net)
			t.corps:detail(n)
			if n == 3 then
				pas = 1 / 12
			elseif n == 2 then
				pas = math.max(pas, 1 / 30)
			end
			if v:Dot(avant) < 0 and v.Magnitude > 90 + t.taille then
				pas = math.max(pas, 1 / 8) -- dans notre dos
			end
		elseif d > General.DistanceSimple * 2 then
			pas = 1 / 15
		elseif d > General.DistanceSimple or (d > 120 and v:Dot(avant) < 0) then
			pas = math.max(pas, 1 / 24)
		end
		if t.attache or t.lache then
			pas = 0
		end
		if t.retard >= pas then
			local h = t.retard
			t.retard = 0
			local p, l, r = interpoler(t, instant)
			-- Tenu par un titan jouable : il suit ses mains. Lâché, il rejoint sa vraie place en douceur.
			local racine: CFrame
			if t.attache then
				racine = t.attache()
				local _, lacet = racine:ToOrientation()
				t.tenu = racine
				p, l = racine.Position, lacet
			else
				racine = CFrame.new(p) * CFrame.Angles(0, l, 0)
				if t.tenu then
					t.lache = { cf = t.tenu, debut = os.clock() }
					t.tenu = nil
				end
				local x = t.lache
				if x then
					local u = (os.clock() - x.debut) / 0.28
					if u < 1 then
						racine = x.cf:Lerp(racine, Maths.doux(u))
						p = racine.Position
					else
						t.lache = nil
					end
				end
			end
			if (p - t.pos).Magnitude > 90 then
				t.pos = p
			end
			local vit = (p - t.pos) / math.max(h, 1e-3)
			t.vit = t.vit:Lerp(Maths.plat(vit), Maths.lissage(12, h))
			t.pos, t.lacet, t.regard = p, l, r
			t.corps:avancer(h, racine, if t.mort or t.tenu then Vector3.zero else t.vit, {
				sol = if t.tenu then nil else t.sol, cible = if t.mort then nil else cibleDe(r), rythme = t.rythme, visee = t.visee, detail = if t.look and t.corps.niveau > 1 then 1 else 0,
			})
			if t.mort then
				t.chute += h * t.rythme
				while t.suites[1] and t.suites[1].a <= t.chute do
					local f = t.suites[1].f
					table.remove(t.suites, 1)
					task.spawn(f)
				end
				local age = os.clock() - t.tMort
				t.corps:montrer(1 - Maths.doux(Maths.plage(age, CT.Evaporation * 0.36, CT.Evaporation * 0.94)))
			end
			habiller(t, h)
		end
	end
end

-- Titan touché par un rayon : pour accrocher un câble.
function RenduTitans.viser(origine: Vector3, dir: Vector3, portee: number, marge: number): (any, number?, number?, Vector3?)
	local qui, mieux, mos, mp = nil, portee, nil, nil
	for _, t in RenduTitans.liste do
		if not t.mort then
			local d, i, p = t.corps:viser(origine, dir, mieux, marge)
			if d and d < mieux then
				qui, mieux, mos, mp = t, d, i, p
			end
		end
	end
	return qui, if qui then mieux else nil, mos, mp
end

-- Pousse le joueur hors des corps.
function RenduTitans.repousser(p: Vector3, rayon: number, sauf: number?): (Vector3?, number, any)
	for _, t in RenduTitans.liste do
		if not t.mort and t.id ~= sauf then
			local n, prof = t.corps:toucher(p, rayon)
			if n then
				return n, prof, t
			end
		end
	end
	return nil, 0, nil
end

-- Messages des boss.
local BOSS: { [string]: (any, ...any) -> () } = {
	phase = function(t, n)
		Contexte.dire("phaseBoss", t, n)
	end,
	rage = function(t)
		t.rage = true
		Sons.pendant("coeur_rage", function(): Vector3
			return t.corps:os("buste").Position
		end, 14, 1)
		Contexte.dire("annonce", "IL ENRAGE")
	end,
	articulation = function(t, zone, cassees, total)
		local p = t.corps:point(zone)
		Effets.souffle("eclat", p, 24, 2)
		Effets.gravats(p, 9, t.taille * 0.035, 26, CT.Modeles[t.modele].matiere)
		Sons.jouer("plaque", p, 1)
		Contexte.dire("annonce", `ARTICULATION BRISÉE  {cassees}/{total}`)
	end,
	ouvert = function(t, duree)
		t.ouvert = os.clock() + duree
		Contexte.dire("annonce", "SA NUQUE EST OUVERTE")
	end,
	referme = function(t)
		t.ouvert = 0
		Sons.jouer("plaque", t.corps:os("cou").Position, 0.7, 1.2)
		Contexte.dire("annonce", "L'ARMURE S'EST REFERMÉE")
	end,
	charge = function(t)
		t.charge = os.clock() + 3
		RenduTitans.voix(t, "voix", 1)
		if t.train then
			t.train.fermer()
		end
		t.train = Sons.pendant("charge_train", function(): Vector3
			return t.pos
		end, 3, 1)
	end,
	choc = function(t)
		t.charge = 0
		if t.train then
			t.train.fermer()
			t.train = nil
		end
		Sons.jouer("plaque", t.pos, 1)
		Effets.onde(t.pos, t.taille * 0.7)
		trembler(t.pos, 1, 300)
	end,
	durcir = function(t, duree)
		t.durci = if duree > 0 then os.clock() + duree else 0
		Effets.souffle("cristal", t.corps:os("buste").Position, 30, 3)
		Sons.jouer("cristaux", t.pos, 1, 0.85)
	end,
	garde = function(t, oui)
		t.garde = oui
	end,
	vapeur = function(t, delai, duree)
		if duree <= 0 then
			t.souffle = nil
		else
			t.souffle = { debut = os.clock() + delai, fin = os.clock() + delai + duree }
			Contexte.dire("annonce", "VAPEUR ! ÉLOIGNE-TOI")
		end
	end,
}

local MESSAGES: { [string]: (...any) -> () } = {
	naitre = RenduTitans.naitre,
	geste = RenduTitans.geste,
	mort = RenduTitans.mourir,
	retire = RenduTitans.retirer,
	style = function(id, style: string)
		local t = RenduTitans.liste[id]
		if t then
			t.corps.anim:styler(style, true)
		end
	end,
	elan = function(id, point: Vector3) -- il quitte le sol
		local t = RenduTitans.liste[id]
		if t then
			Effets.onde(point, t.taille * 0.3)
			Sons.jouer("coup_pied", point, 1, 0.8, t.taille / 40)
			trembler(point, 0.25 + t.taille / 160, t.taille * 6)
		end
	end,
	choc = function(_id, point: Vector3, rayon: number)
		Effets.onde(point, rayon)
		Effets.gravats(point, 7, rayon * 0.07, 34, Color3.fromRGB(150, 138, 122))
		Sons.jouer("coup_titan", point, 1, math.clamp(1.25 - rayon / 90, 0.75, 1.2), math.clamp(rayon / 22, 0.8, 2.5))
		trembler(point, 0.5 + rayon / 50, rayon * 9)
	end,
	bras = function(id, cote: string, duree: number)
		local t = RenduTitans.liste[id]
		if t then
			t.bras[cote] = os.clock() + duree
			Effets.souffle("vapeur", t.corps:os("coude" .. cote).Position, 14, t.taille / 26)
		end
	end,
	prise = function(id, userId: number, cote: string, broye: boolean?)
		Contexte.dire("prise", id, userId, cote, broye)
	end,
	boss = function(id, quoi: string, ...)
		local t = RenduTitans.liste[id]
		local f = BOSS[quoi]
		if t and f then
			f(t, ...)
		end
	end,
}

function RenduTitans.demarrer()
	Reseau.Titan.OnClientEvent:Connect(function(nom: string, ...)
		local f = MESSAGES[nom]
		if f then
			f(...)
		end
	end)
	Reseau.Etat.OnClientEvent:Connect(function(b: buffer)
		local instant, lignes = Paquet.lire(b)
		for _, l in lignes do
			local t = RenduTitans.liste[l.id]
			if t then
				local n = t.tampon
				if instant > n[#n].t then -- un paquet en retard est ignoré
					table.insert(n, { t = instant, p = V(l.x, l.y, l.z), l = l.lacet, r = l.regard })
					if #n > 8 then
						table.remove(n, 1)
					end
				end
			end
		end
	end)
end

return RenduTitans

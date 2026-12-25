--!strict
-- Les animaux : chevaux, attelages, moutons, poules, chats et oiseaux. Comme les habitants, ils n'existent que chez chaque joueur.
-- Chaque animal est fait de quelques pièces rigides articulées aux pattes, au cou et aux ailes.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Monde)
local Fiches = require(Vertige.Commun.PiecesDecor)
local Palettes = require(Vertige.Commun.Palettes)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Reserve = require(script.Parent.Reserve)
local Vie = require(script.Parent.Vie)
local Sons = require(script.Parent.Sons)
local Animaux = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos = math.sin, math.cos
local rgb = Color3.fromRGB

type Morceaux = { { any } }
local function L(l: Morceaux): Morceaux
	return l
end
-- Les morceaux de chaque animal : { modèle, place de l'articulation, nom du mouvement, miroir }
local CORPS: { [string]: any } = {
	cheval = {
		taille = 0.86, pas = 6.4, marche = 5, course = 34, max = 1,
		morceaux = L {
			{ "cheval_corps", V(0, 0, 0), "corps" }, { "cheval_tete", V(0, 7, -3), "tete" },
			{ "cheval_cuisse", V(-0.75, 5.9, -2.5), "avG" }, { "cheval_cuisse", V(0.75, 5.9, -2.5), "avD" }, { "cheval_cuisse", V(-0.75, 5.9, 3), "arG" }, { "cheval_cuisse", V(0.75, 5.9, 3), "arD" },
			{ "cheval_canon", V(-0.75, 5.9, -2.5), "avG2" }, { "cheval_canon", V(0.75, 5.9, -2.5), "avD2" }, { "cheval_canon", V(-0.75, 5.9, 3), "arG2" }, { "cheval_canon", V(0.75, 5.9, 3), "arD2" },
		},
	},
	mouton = {
		taille = 0.95, pas = 2.2, marche = 2.2, course = 15, max = 5,
		morceaux = L { { "mouton_corps", V(0, 0, 0), "corps" }, { "mouton_patte", V(-0.5, 1.8, -1.1), "avG" }, { "mouton_patte", V(0.5, 1.8, -1.1), "avD" }, { "mouton_patte", V(-0.5, 1.8, 1.1), "arG" }, { "mouton_patte", V(0.5, 1.8, 1.1), "arD" } },
	},
	poule = {
		taille = 0.95, pas = 0.9, marche = 2.4, course = 13, max = 5,
		morceaux = L { { "poule_corps", V(0, 0, 0), "corps" }, { "poule_patte", V(-0.17, 0.78, 0.05), "avG" }, { "poule_patte", V(0.17, 0.78, 0.05), "avD" } },
	},
	chat = {
		taille = 0.95, pas = 1.5, marche = 3.4, course = 24, max = 1,
		morceaux = L { { "chat_corps", V(0, 0, 0), "corps" }, { "chat_queue", V(0, 1.1, 0.95), "queue" }, { "chat_patte", V(-0.17, 0.95, -0.65), "avG" }, { "chat_patte", V(0.17, 0.95, -0.65), "avD" }, { "chat_patte", V(-0.17, 0.95, 0.7), "arG" }, { "chat_patte", V(0.17, 0.95, 0.7), "arD" } },
	},
	oiseau = {
		taille = 0.95, pas = 0.5, marche = 1.4, course = 30, max = 7,
		morceaux = L { { "oiseau_corps", V(0, 0.32, 0), "corps" }, { "oiseau_aile", V(0.12, 0.37, 0), "aileD" }, { "oiseau_aile", V(-0.12, 0.37, 0), "aileG", true } },
	},
}
local ROBES: { [string]: { Color3 } } = {
	cheval = Palettes.Robes, chat = Palettes.Chats, poule = Palettes.Poules, mouton = { rgb(228, 220, 204), rgb(214, 204, 186) },
	oiseau = { rgb(62, 58, 62), rgb(112, 108, 112), rgb(88, 74, 64), rgb(150, 150, 154) },
}

local liste: { any } = {}
Animaux.liste = liste

local function pretes(noms: { string }): boolean
	local ok = true
	for _, m in noms do
		for _, c in Fiches[m].couches do
			local n = "d_" .. m .. "_" .. c
			if not Reserve.absente(n) and not Reserve.prete(n) then
				ok = false
			end
		end
	end
	return ok
end
local TOUS: { [string]: { string } } = { attelage = { "charrette", "charrette_foin" } }
for sorte, c in CORPS do
	local vus: { [string]: boolean }, l = {}, {}
	for _, m in c.morceaux do
		if not vus[m[1]] then
			vus[m[1]] = true
			table.insert(l, m[1])
		end
	end
	TOUS[sorte] = l
end

local function ajouter(a: any, modele: string, place: Vector3, nom: string, miroir: boolean?, k: number, robe: Color3?)
	local f = Fiches[modele]
	for _, c in f.couches do
		local couleur, matiere = Palettes.ton(f, c, 1)
		if robe and f.teintes and f.teintes[c] == "robe" then
			couleur = robe
		elseif robe and a.sorte == "mouton" and c == "enduit" then
			couleur = robe
		end
		local n = "d_" .. modele .. "_" .. c
		local e = V(k, k, k)
		local p = Reserve.prendre(n, couleur, matiere, CF(0, -500, 0), e, Contexte.options.qualite == "haute" and a.sorte == "cheval")
		if p then
			table.insert(a.pieces, { p = p, nom = nom, place = place * k, c = Reserve.centre(n, e), miroir = miroir })
		end
	end
end
local function creer(sorte: string, pos: Vector3, lacet: number): any
	local c = CORPS[sorte]
	local robes = ROBES[sorte]
	local a: any = {
		sorte = sorte, c = c, pos = pos, lacet = lacet, vers = lacet, foyer = pos, phase = math.random() * 6, graine = math.random() * 9, vitesse = 0, reelle = 0,
		etat = "calme", pieces = {}, suite = os.clock() + math.random() * 4, k = c.taille * (0.92 + math.random() * 0.16), retard = 0, vol = 0, place = nil, but = nil,
	}
	local robe = robes[math.random(#robes)]
	for _, m in c.morceaux do
		ajouter(a, m[1], m[2], m[3], m[4], a.k, robe)
	end
	table.insert(liste, a)
	return a
end
local function retirer(i: number)
	local a = liste[i]
	for _, m in a.pieces do
		Reserve.rendre(m.p)
	end
	if a.place then
		a.place.pris -= 1
		a.place.repos = os.clock() + (if a.etat == "calme" then 0 else 14)
	end
	liste[i] = liste[#liste]
	liste[#liste] = nil
end
function Animaux.vider()
	for i = #liste, 1, -1 do
		retirer(i)
	end
end

-------------------------------------------------------------- Mouvements
local pieces: { BasePart }, places: { CFrame } = {}, {}
local n = 0
local MIROIR = CFrame.fromMatrix(Vector3.zero, V(-1, 0, 0), V(0, 1, 0), V(0, 0, -1)) -- demi-tour : l'aile droite devient la gauche

local function poser(a: any, t: number)
	local racine = CF(a.pos) * A(0, a.lacet, 0)
	local v = a.reelle
	local marche = math.min(1, v / a.c.marche)
	local galop = Maths.plage(v, a.c.marche * 1.5, a.c.course * 0.7)
	local ph = a.phase
	local g = a.graine
	local r: { [string]: CFrame } = {}
	local corps = CFrame.identity
	if a.sorte == "cheval" then
		local s = sin(ph)
		corps = CF(0, (math.abs(sin(ph)) * 0.12 * marche + galop * (sin(ph * 1) * 0.55 + 0.2)) * a.k, 0) * A(galop * sin(ph + 0.8) * 0.12, 0, 0)
		-- Il broute de temps en temps, sinon il relève la tête et regarde.
		local broute = if a.attele then 0 else (1 - marche) * Maths.plage(sin(t * 0.22 + g), 0.1, 0.4)
		r.tete = A(-broute * 1.35 - 0.05 * marche * s - galop * (0.35 + 0.12 * s) + sin(t * 0.9 + g) * 0.05, sin(t * 0.5 + g * 2) * 0.16 * (1 - broute) * (1 - marche), 0)
		local amp = 0.42 * marche + 0.35 * galop
		-- Au pas : les pattes en diagonale. Au galop : l'avant puis l'arrière.
		for nom: string, d: number in { avG = 0, arD = 0.5 + galop * 2.2, avD = math.pi - galop * 2.6, arG = math.pi + 0.5 - galop * 0.2 } :: { [string]: number } do
			local q = sin(ph + d)
			r[nom] = A(q * amp, 0, 0)
			local plie = math.max(0, cos(ph + d)) * (0.75 * marche + 0.6 * galop) + 0.02
			r[nom .. "2"] = A(if string.sub(nom, 1, 2) == "av" then -plie else plie * 0.7, 0, 0)
		end
	elseif a.sorte == "mouton" or a.sorte == "chat" then
		local amp = 0.5 * marche + 0.35 * galop
		corps = CF(0, math.abs(sin(ph)) * 0.05 * marche + galop * math.max(0, sin(ph)) * 0.35, 0) * A((if a.sorte == "mouton" then (1 - marche) * -0.12 * Maths.plage(sin(t * 0.3 + g), 0, 0.3) else 0) + galop * sin(ph) * 0.14, 0, 0)
		r.avG, r.arD = A(sin(ph) * amp, 0, 0), A(sin(ph + galop * 2) * amp, 0, 0)
		r.avD, r.arG = A(-sin(ph) * amp, 0, 0), A(-sin(ph + galop * 2) * amp, 0, 0)
		r.queue = A(sin(t * 1.2 + g) * 0.12 + galop * 0.8, sin(t * 1.9 + g) * 0.35 * (1 - galop), 0)
	elseif a.sorte == "poule" then
		-- Elle picore : le corps bascule d'un coup sec.
		local pique = (1 - marche) * Maths.plage(sin(t * 1.1 + g), 0.4, 0.5) * (0.6 + 0.4 * math.max(0, sin(t * 11 + g)))
		corps = CF(0, math.abs(sin(ph)) * 0.05 * marche, 0) * CF(0, 0.8 * a.k, 0) * A(-pique * 0.95 + marche * sin(ph * 2) * 0.08, 0, sin(ph) * 0.06 * marche) * CF(0, -0.8 * a.k, 0)
		r.avG, r.avD = A(sin(ph) * 0.7 * marche, 0, 0), A(-sin(ph) * 0.7 * marche, 0, 0)
	elseif a.sorte == "oiseau" then
		local vole = a.vol
		if vole > 0 then
			-- Il bat des ailes par à-coups, puis plane.
			local bat = if a.montee then 1 else Maths.plage(sin(t * 0.9 + g), -0.35, 0.2)
			local b = sin(t * (17 + g % 3) + g) * (0.2 + 0.7 * bat)
			r.aileD, r.aileG = A(0, 0, b + 0.12), A(0, 0, -b - 0.12)
			corps = A(0.12 * (if a.montee then 1 else 0), 0, a.penche or 0)
		else
			local pique = Maths.plage(sin(t * 1.3 + g), 0.5, 0.6)
			corps = CF(0, 0.42 * a.k, 0) * A(0.42 - pique * 1.05, sin(t * 0.8 + g) * 0.4, 0) * CF(0, -0.32 * a.k, 0)
			r.aileD, r.aileG = A(0.1, -1.25, -0.35), A(0.1, 1.25, 0.35)
		end
	end
	local ici = racine * corps
	for _, m in a.pieces do
		n += 1
		pieces[n] = m.p
		local nom: string = m.nom
		local cf: CFrame
		if string.sub(nom, -1) == "2" and r[nom] then
			-- Le bas de la patte suit la cuisse.
			cf = ici * CF(m.place) * r[string.sub(nom, 1, -2)] * CF(0, -2.9 * a.k, 0) * r[nom]
		elseif nom == "charrette" then
			cf = a.charrette
		else
			cf = ici * CF(m.place) * (r[nom] or CFrame.identity)
			if m.miroir then
				cf *= MIROIR
			end
		end
		places[n] = cf * m.c
	end
end

-- Un oiseau qui vole où on veut, sans foyer : pour le ciel de l'accueil. Rien tant que ses formes ne sont pas prêtes.
function Animaux.volant(): any
	if not pretes(TOUS.oiseau) then
		return nil
	end
	local a: any = { sorte = "oiseau", c = CORPS.oiseau, pieces = {} }
	for _, m in CORPS.oiseau.morceaux do
		ajouter(a, m[1], m[2], m[3], m[4], 1.5, ROBES.oiseau[1])
	end
	return {
		poser = function(_: any, cf: CFrame, phase: number, bat: number)
			local b = sin(phase * 2.2) * (0.2 + 0.7 * bat)
			for _, m in a.pieces do
				local ici = cf * CF(m.place)
				if m.nom ~= "corps" then
					ici *= A(0, 0, if m.nom == "aileD" then b + 0.12 else -b - 0.12)
				end
				if m.miroir then
					ici *= MIROIR
				end
				m.p.CFrame = ici * m.c
			end
		end,
		rendre = function(_: any)
			for _, m in a.pieces do
				Reserve.rendre(m.p)
			end
			a.pieces = {}
		end,
	}
end

-- Il part voir ailleurs, pas loin de chez lui.
local function flaner(a: any, t: number)
	a.suite = t + 2 + math.random() * 7
	if math.random() < 0.55 then
		local r = if a.sorte == "cheval" then 9 elseif a.sorte == "mouton" then 16 else 7
		local ang = math.random() * 6.28
		a.but = a.foyer + V(cos(ang), 0, sin(ang)) * r * math.random()
		a.vitesse = a.c.marche * (0.7 + math.random() * 0.4)
	else
		a.but = nil
	end
end
local function fuir(a: any, p: Vector3, t: number)
	if a.etat == "fuit" then
		return
	end
	a.etat, a.fin = "fuit", t + 4 + math.random() * 3
	local d = Maths.unite(Maths.plat(a.pos - p), V(1, 0, 0))
	a.but = a.pos + (d + V(math.random() - 0.5, 0, math.random() - 0.5) * 0.8).Unit * 160
	a.vitesse = a.c.course * (0.85 + math.random() * 0.3)
	if a.sorte == "cheval" and math.random() < 0.5 then
		Sons.jouer("cheval", a.pos, 0.8)
	elseif a.sorte == "poule" and math.random() < 0.4 then
		Sons.jouer("poule", a.pos, 0.6)
	end
end
local function envoler(a: any, p: Vector3, t: number)
	a.vol, a.etat, a.montee = 1, "vole", true
	a.depart = t + math.random() * 0.35
	local d = Maths.unite(Maths.plat(a.pos - p), V(1, 0, 0))
	a.dir = (d + V(math.random() - 0.5, 0.55 + math.random() * 0.4, math.random() - 0.5)).Unit
	a.fin = t + 7 + math.random() * 6
	a.haut = a.pos.Y + 45 + math.random() * 50
end
-- Fait s'envoler tous les oiseaux proches. Renvoie combien.
function Animaux.effrayer(p: Vector3, rayon: number): number
	local combien = 0
	local t = os.clock()
	for _, a in liste do
		if a.sorte == "oiseau" and a.etat ~= "vole" and (a.pos - p).Magnitude < rayon then
			envoler(a, p, t)
			combien += 1
		end
	end
	if combien > 1 then
		Sons.jouer("oiseaux_envol", p, 0.8)
	end
	return combien
end

local PORTEES: { [string]: number } = { basse = 90, moyenne = 140, haute = 200 }
local ATTELAGE = 9.4 -- distance entre le cheval et sa charrette
local function atteler(oeil: Vector3, portee: number)
	if #Vie.noeuds == 0 or not pretes(TOUS.attelage) or not pretes(TOUS.cheval) then
		return
	end
	for _ = 1, 10 do
		local s = Vie.noeuds[math.random(#Vie.noeuds)]
		local d = (s.p - oeil).Magnitude
		if d < portee and d > portee * 0.45 and #s.v > 0 and select(2, Vie.danger(s.p)) > C.Habitants.peur * 1.3 then
			local v = s.v[math.random(#s.v)]
			local dir = Maths.unite(Maths.plat(v.p - s.p), V(0, 0, -1))
			local a = creer("cheval", s.p, Maths.lacet(dir))
			a.k = 0.86
			a.attele, a.noeud, a.avant, a.but, a.vitesse = true, v, s, v.p, 7
			a.charrette = CF(a.pos - dir * ATTELAGE) * A(0, a.lacet, 0)
			ajouter(a, if math.random() < 0.5 then "charrette_foin" else "charrette", Vector3.zero, "charrette", nil, 1, nil)
			return
		end
	end
end

local avantPeuple, avantDanger = 0, 0
local numero = -1
function Animaux.avancer(dt: number)
	local cam = workspace.CurrentCamera
	if not cam or not Vie.prete() then
		if #liste > 0 then
			Animaux.vider()
		end
		return
	end
	if numero ~= Vie.numero then
		numero = Vie.numero
		Animaux.vider()
	end
	local q = Contexte.qualite()
	local k = Vie.reglage().animaux or 1
	local maxBetes, maxOiseaux = math.floor(q.animaux * k + 0.5), math.floor(q.oiseaux * k + 0.5)
	local oeil = cam.CFrame.Position
	local portee = PORTEES[Contexte.options.qualite] or 200
	local t = os.clock()
	avantPeuple -= dt
	if avantPeuple < 0 then
		avantPeuple = 0.3
		local betes, oiseaux, attelages = 0, 0, 0
		for _, a in liste do
			if a.sorte == "oiseau" then
				oiseaux += 1
			else
				betes += 1
			end
			if a.attele then
				attelages += 1
			end
		end
		for _, sorte in { "cheval", "mouton", "poule", "chat", "oiseau" } do
			local reste = if sorte == "oiseau" then maxOiseaux - oiseaux else maxBetes - betes
			if reste > 0 then
				local pres = Vie.autour(sorte, oeil, portee)
				local p = pres[math.random(math.max(1, #pres))]
				if p and p.pris == 0 and p.repos < t and pretes(TOUS[sorte]) and select(2, Vie.danger(p.p)) > 170 then
					for i = 1, math.min(reste, CORPS[sorte].max) do
						local ang, r = i * 2.4 + p.p.X, if i == 1 then 0 else math.sqrt(i) * (if sorte == "mouton" then 4.6 elseif sorte == "oiseau" then 1.5 else 1.8)
						local ici = p.p + V(cos(ang) * r, 0, sin(ang) * r)
						local a = creer(sorte, V(ici.X, Vie.sol(ici.X, ici.Y, ici.Z), ici.Z), if sorte == "cheval" then p.a else math.random() * 6.28)
						a.place = p
						p.pris += 1
						if sorte == "oiseau" then
							oiseaux += 1
						else
							betes += 1
						end
					end
				end
			end
		end
		if attelages < (if Contexte.options.qualite == "haute" then 2 else 1) and betes < maxBetes + 2 and maxBetes > 0 then
			atteler(oeil, portee)
		end
	end
	avantDanger -= dt
	local regarder = avantDanger < 0
	if regarder then
		avantDanger = 0.2
	end
	local moi = Contexte.racine
	n = 0
	for i = #liste, 1, -1 do
		local a = liste[i]
		local loin = (a.pos - oeil).Magnitude
		if loin > portee * 1.35 + (if a.vol > 0 then 120 else 0) then
			retirer(i)
			continue
		end
		if regarder and a.etat == "calme" then
			local titan, d = Vie.danger(a.pos)
			if titan and titan.taille == 0 and a.sorte ~= "oiseau" then
				retirer(i) -- l'explosion passe par ici
				continue
			end
			local passant = moi and (moi.Position - a.pos).Magnitude or 1e6
			if a.sorte == "oiseau" then
				if titan and d < C.Animaux.envolTitan then
					Animaux.effrayer(a.pos, 20)
				elseif moi and passant < C.Animaux.envol then
					Animaux.effrayer(moi.Position, C.Animaux.envol * 1.3)
				end
			elseif titan and d < C.Habitants.peur then
				fuir(a, titan.pos, t)
			elseif moi and (a.sorte == "poule" or a.sorte == "chat") and passant < 11 then
				fuir(a, moi.Position, t)
				a.fin = t + 1 + math.random()
				a.revient = true
			end
		end
		a.retard += dt
		if a.retard < (if loin > 100 then 1 / 14 elseif loin > 50 then 1 / 24 else 1 / 45) then
			continue
		end
		local e = math.min(a.retard, 0.2)
		a.retard = 0
		if a.etat == "vole" then
			if t > a.depart then
				if a.pos.Y > a.haut then
					a.montee = false
				end
				-- En l'air, il tourne en large cercle.
				local cap = if a.montee then a.dir else (Maths.plat(a.dir).Unit + V(0, -0.02, 0))
				if not a.montee then
					local tourne = (if a.graine > 4.5 then 0.55 else -0.55) * e
					a.dir = CFrame.fromAxisAngle(V(0, 1, 0), tourne):VectorToWorldSpace(a.dir)
					a.penche = if a.graine > 4.5 then 0.45 else -0.45
				end
				a.pos += cap * a.c.course * e
				a.lacet = Maths.lacet(a.dir)
				if t > a.fin then
					retirer(i)
					continue
				end
			end
			poser(a, t)
			continue
		end
		if a.attele then
			local v = if a.but then Maths.plat(a.but - a.pos) else nil
			if v and v.Magnitude < 5 then
				local suite: Vie.Noeud? = nil
				local mieux = -9
				for _, x in a.noeud.v do
					local note = Maths.unite(x.p - a.noeud.p):Dot(Maths.unite(a.noeud.p - a.avant.p)) + math.random() * 0.5
					if x ~= a.avant and note > mieux then
						suite, mieux = x, note
					end
				end
				if suite and mieux > -0.4 then
					a.avant, a.noeud, a.but = a.noeud, suite, suite.p
				else
					a.but, a.vitesse = nil, 0 -- au bout de la rue, il s'arrête et attend
				end
			end
		elseif a.etat == "fuit" and t > a.fin then
			if a.revient then
				a.etat, a.foyer, a.revient, a.but = "calme", a.pos, nil, nil
				a.suite = t + 3
			else
				retirer(i)
				continue
			end
		elseif a.etat == "calme" and t > a.suite then
			flaner(a, t)
		end
		local vitesse = 0
		if a.but then
			local v = Maths.plat(a.but - a.pos)
			if v.Magnitude > 1 then
				vitesse = a.vitesse
				a.vers = Maths.lacet(v)
			else
				a.but = nil
			end
		end
		a.reelle = Maths.versNombre(a.reelle, vitesse, if a.etat == "fuit" then 6 else 3, e)
		if a.reelle > 0.05 then
			a.lacet = Maths.versAngle(a.lacet, a.vers, if a.etat == "fuit" then 7 elseif a.attele then 0.9 else 2.5, e)
			local p = a.pos + V(-sin(a.lacet), 0, -cos(a.lacet)) * a.reelle * e
			a.pos = V(p.X, Maths.versNombre(a.pos.Y, Vie.sol(p.X, a.pos.Y, p.Z), 14, e), p.Z)
			a.phase += math.pi * a.reelle * e / (a.c.pas * a.k * (1 + 0.9 * Maths.plage(a.reelle, a.c.marche * 1.5, a.c.course)))
		end
		if a.attele then
			-- La charrette suit, tirée par ses brancards.
			local tire: Vector3 = a.pos
			local roue = a.charrette.Position
			local d = Maths.unite(Maths.plat(tire - roue), V(0, 0, -1))
			local r = tire - d * ATTELAGE
			local y = Vie.sol(r.X, roue.Y, r.Z)
			local cahot = sin(t * 9) * 0.012 * math.min(1, a.reelle / 5)
			a.charrette = CFrame.lookAt(V(r.X, y, r.Z), V(tire.X, y + (a.pos.Y - y) * 0.6, tire.Z)) * A(cahot, 0, cahot * 1.4)
		end
		poser(a, t)
	end
	if n > 0 then
		for i = n + 1, #pieces do
			pieces[i], places[i] = nil :: any, nil :: any
		end
		workspace:BulkMoveTo(pieces, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Animaux

--!strict
-- Les habitants : ils marchent dans les rues, discutent, tiennent les étals, montent la garde, regardent passer les soldats,
-- et s'enfuient quand un titan approche. Ils n'existent que chez chaque joueur, autour de sa caméra : le serveur n'en sait rien.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vertige = ReplicatedStorage:WaitForChild("Vertige")
local C = require(Vertige.Config.Monde)
local Maths = require(Vertige.Commun.Maths)
local Rigs = require(Vertige.Commun.RigsHabitants)
local Contexte = require(script.Parent.Contexte)
local Images = require(script.Parent.Images)
local Modeles = require(script.Parent.Modeles)
local Vent = require(script.Parent.Vent)
local Vie = require(script.Parent.Vie)
local Sons = require(script.Parent.Sons)
local Habitants = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local H = C.Habitants
local TAILLE: number = H.taille
local sin, cos, abs = math.sin, math.cos, math.abs

local dossier = Instance.new("Folder")
dossier.Name = "Habitants"
dossier.Parent = workspace
Habitants.liste = {} :: { any }
local liste: { any } = Habitants.liste

-------------------------------------------------------------- Modèles
type Gabarit = { etat: string, piece: MeshPart?, centre: Vector3, morceaux: { [number]: MeshPart }? }
local gabarits: { [string]: Gabarit } = {}
local peaux: { [number]: ((MeshPart) -> ()) | false } = {}
local osDe = Rigs.osDe

local function installe(nom: string): Instance?
	local d = ReplicatedStorage:FindFirstChild("Modeles")
	local h = d and d:FindFirstChild("Habitants")
	return h and h:FindFirstChild(nom)
end
local function peau(n: number): ((MeshPart) -> ())?
	if peaux[n] == nil then
		local a = installe("palette_" .. n)
		local s = a and a:FindFirstChildOfClass("SurfaceAppearance")
		if s then
			peaux[n] = function(p: MeshPart)
				s:Clone().Parent = p
			end
		else
			local ok, f = pcall(function(): any
				return Modeles.texture(Images.lire(`habitant_{n}_image`) :: buffer)
			end)
			peaux[n] = if ok then f else false
		end
	end
	local f = peaux[n]
	return if type(f) == "function" then f else nil
end
local function construire(sorte: string): Gabarit
	local range = installe(sorte)
	if range and range:IsA("MeshPart") then
		return { etat = "pret", piece = range, centre = (range:GetAttribute("Centre") or Vector3.zero) :: Vector3 }
	end
	local b = Images.lire(`habitant_{sorte}_forme`)
	if not b then
		error("données absentes", 0)
	end
	local os_ = osDe(sorte)
	local ok, p, centre = pcall(function(): (any, any)
		local mesh, c = Modeles.forme(b, TAILLE, os_)
		local q = Modeles.piece(Content.fromObject(mesh))
		if not Modeles.aSesOs(q) then
			mesh:Destroy()
			error("squelette non reconnu", 0)
		end
		return q, c
	end)
	if ok then
		Modeles.ajouterOs(p, centre, os_, TAILLE)
		return { etat = "pret", piece = p, centre = centre }
	end
	-- Sans squelette : le corps est découpé aux articulations.
	local g: Gabarit = { etat = "pret", centre = Vector3.zero, morceaux = {} }
	local porteur: { number } = {}
	for i in os_ do
		porteur[i] = i
	end
	for i, o in os_ do
		local mesh, c = Modeles.morceau(b, TAILLE, i, porteur)
		if mesh then
			local q = Modeles.pieceFigee(mesh)
			q:SetAttribute("Appui", c - o.place * TAILLE)
			local m: any = g.morceaux
			m[i] = q
		end
	end
	return g
end
local enTravail = false
-- Prépare les quatre modèles et leurs couleurs, l'un après l'autre.
local function preparer(): boolean
	local tous = true
	for sorte in Rigs.Rigs do
		local g = gabarits[sorte]
		if not g or g.etat == "attente" then
			tous = false
		end
	end
	if not tous and not enTravail then
		enTravail = true
		task.spawn(function()
			for n = 1, Rigs.Palettes do
				peau(n)
				task.wait()
			end
			for sorte in Rigs.Rigs do
				local ok, g = pcall(construire, sorte)
				gabarits[sorte] = if ok then g else { etat = "absent", centre = Vector3.zero }
				task.wait()
			end
			enTravail = false
		end)
	end
	return tous
end

-------------------------------------------------------------- Poses
-- Au repos du modèle, les bras sont écartés : on calcule une fois la rotation qui les laisse pendre.
local function entre(a: Vector3, b: Vector3): CFrame
	local x, y = a.Unit, b.Unit
	local axe = x:Cross(y)
	if axe.Magnitude < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axe.Unit, math.acos(math.clamp(x:Dot(y), -1, 1)))
end
local bras: { [string]: any } = {}
for sorte, r in Rigs.Rigs do
	local b = {}
	for _, c in { "G", "D" } do
		local s = if c == "G" then -1 else 1
		local ep = entre(r["coude" .. c] - r["epaule" .. c], V(s * 0.14, -1, 0.02))
		local av = r["poignet" .. c] - r["coude" .. c]
		b["ep" .. c] = ep
		b["co" .. c] = entre(av, ep:VectorToObjectSpace(V(s * 0.06, -1, -0.16)))
	end
	bras[sorte] = b
end

-- Les angles d'une personne : tout est calculé ici, à partir de ce qu'elle fait.
local function poser(h: any, t: number)
	local o: { [string]: CFrame } = h.angles
	local b = bras[h.sorte]
	local ph = h.phase
	local g = h.graine
	local souffle = sin(t * 1.7 + g)
	local v = h.allure -- 0 immobile, 1 marche, 2 course
	local marche, course = math.min(1, v), math.clamp(v - 1, 0, 1)
	local amp = 0.46 * marche + 0.42 * course
	local s, c = sin(ph), cos(ph)
	-- Jambes : la jambe avance tendue, revient pliée.
	o.hancheG = A(s * amp + 0.06 * course, 0, 0)
	o.hancheD = A(-s * amp + 0.06 * course, 0, 0)
	o.genouG = A(-math.max(0, c * 0.75 + 0.2) * (0.75 * marche + 0.75 * course) - 0.04, 0, 0)
	o.genouD = A(-math.max(0, -c * 0.75 + 0.2) * (0.75 * marche + 0.75 * course) - 0.04, 0, 0)
	o.chevilleG = A(-s * 0.25 * marche, 0, 0)
	o.chevilleD = A(s * 0.25 * marche, 0, 0)
	local balance = (1 - marche) * sin(t * 0.55 + g * 2) * 0.05
	o.bassin = CF(balance * TAILLE * 0.35, (abs(c) * 0.035 * marche + 0.05 * course * abs(c)) * TAILLE - 0.012 * TAILLE * marche, 0) * A(0, -s * 0.09 * marche, balance + c * 0.03 * marche)
	o.colonne = A(-0.03 * marche - 0.2 * course + souffle * 0.012, s * 0.1 * marche, -balance * 1.2)
	o.buste = A(souffle * 0.014 - h.voute, s * 0.08 * marche, 0)
	-- Bras
	local bal = 0.42 * marche + 0.5 * course
	local eG, eD = A(-s * bal, 0, 0), A(s * bal, 0, 0)
	local plie = 0.18 * marche + 1.25 * course
	local cG, cD = A(plie + 0.1, 0, 0), A(plie + 0.1, 0, 0)
	local lacet, tangage = h.teteL, h.teteT
	if h.geste == "parle" then
		-- Une main puis l'autre accompagnent la parole.
		local parle = h.parle
		local e = sin(t * 2.6 + g) * 0.5 + 0.5
		local q = sin(t * 0.7 + g * 3)
		if q > 0 then
			eD = A(0.35 * parle * (0.5 + e), 0, 0.12 * parle)
			cD = A(0.3 + 1.15 * parle * (0.4 + 0.6 * e), 0.3 * sin(t * 3.1 + g) * parle, 0)
		else
			eG = A(0.35 * parle * (0.5 + e), 0, -0.12 * parle)
			cG = A(0.3 + 1.15 * parle * (0.4 + 0.6 * e), -0.3 * sin(t * 3.1 + g) * parle, 0)
		end
		tangage += sin(t * 2.2 + g) * 0.09 * (0.4 + parle)
	elseif h.geste == "croise" then
		eG, eD = A(0.55, 0, 0.34), A(0.5, 0, -0.34)
		cG, cD = A(1.5, 0, 0.75), A(1.42, 0, -0.75)
	elseif h.geste == "etal" then
		-- Un marchand : une main posée, l'autre qui montre ses fruits ou qui appelle.
		local appelle = Maths.plage(sin(t * 0.45 + g), 0.35, 0.6)
		eG = A(0.62, 0, -0.1)
		cG = A(0.55, 0, 0)
		eD = A(0.5 + appelle * 2, 0, 0.16 + appelle * 0.12)
		cD = A(0.5 + appelle * (0.35 + sin(t * 7) * 0.3), 0, 0)
		o.colonne = A(-0.12 + appelle * 0.12, sin(t * 0.8 + g) * 0.16, 0)
	elseif h.geste == "garde" then
		eD = A(0.12, 0, 0.1)
		cD = A(1.1, 0, -0.15)
	elseif h.geste == "panique" then
		-- Les bras au-dessus de la tête, ou devant soi.
		if h.crie then
			eG = A(2.55 + sin(t * 9 + g) * 0.2, 0, -0.18)
			eD = A(2.55 + sin(t * 9 + g + 1.4) * 0.2, 0, 0.18)
			cG, cD = A(0.55, 0, 0), A(0.55, 0, 0)
		end
	end
	o.epauleG, o.epauleD = eG * b.epG, eD * b.epD
	-- Le coude plie dans l'axe du corps, quelle que soit la position de l'épaule.
	o.coudeG = b.epG:Inverse() * cG * b.epG * b.coG
	o.coudeD = b.epD:Inverse() * cD * b.epD * b.coD
	o.cou = A(tangage * 0.4, lacet * 0.4, 0)
	o.tete = A(tangage * 0.6 + 0.03 * course, lacet * 0.6 - s * 0.08 * marche, 0)
end

local pieces: { BasePart }, places: { CFrame } = {}, {}
local nPieces = 0
local function appliquer(h: any)
	local racine = CF(h.pos) * A(0, h.lacet, 0)
	if h.p then
		nPieces += 1
		-- Le bassin bouge avec son os ; la pièce suit la racine.
		pieces[nPieces], places[nPieces] = h.p, racine * h.centre
		for nom, os_ in h.os do
			os_.Transform = h.angles[nom] or CFrame.identity
		end
	elseif h.morceaux then
		local monde: { [string]: CFrame } = {}
		local rig = Rigs.Rigs[h.sorte]
		for i, nom in Rigs.Os do
			local pa = Rigs.Parents[i]
			local place = rig[nom] * TAILLE
			local base = if pa then monde[pa] * CF(place - rig[pa] * TAILLE) else racine * CF(place)
			monde[nom] = base * (h.angles[nom] or CFrame.identity)
			local m = h.morceaux[i]
			if m then
				nPieces += 1
				pieces[nPieces], places[nPieces] = m.p, monde[nom] * m.a
			end
		end
	end
end

-------------------------------------------------------------- Naissance et départ
local SORTES = { "homme", "femme", "paysan", "femme", "homme", "paysan" }
local function creer(sorte: string, pos: Vector3, lacet: number): any?
	local g = gabarits[sorte]
	if not g or g.etat ~= "pret" then
		return nil
	end
	local h: any = {
		sorte = sorte, pos = pos, lacet = lacet, vers = lacet, allure = 0, phase = math.random() * 6, graine = math.random() * 9, voute = if sorte == "paysan" then 0.07 else 0.01,
		angles = {}, teteL = 0, teteT = 0, parle = 0, geste = "rien", etat = "attend", vitesse = 0, montre = 0, retard = math.random() * 0.1, visibles = {}, os = {}, ne = os.clock(),
	}
	local k = 0.94 + math.random() * 0.12
	h.k = k
	local palette = if sorte == "garde" then 5 else math.random(1, Rigs.Palettes - 1)
	h.palette = palette
	local poserPeau = peau(palette)
	local function habiller(q: MeshPart): MeshPart
		local p = q:Clone()
		if poserPeau then
			Modeles.habiller(p, poserPeau)
		end
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = Contexte.options.qualite == "haute"
		p.Transparency = 1
		p.Name = sorte
		p.Parent = dossier
		table.insert(h.visibles, p)
		return p
	end
	if g.piece then
		h.p = habiller(g.piece)
		h.centre = CF(g.centre)
		for _, o in h.p:GetDescendants() do
			if o:IsA("Bone") then
				h.os[o.Name] = o
			end
		end
	else
		h.morceaux = {}
		for i, q in g.morceaux :: any do
			h.morceaux[i] = { p = habiller(q), a = CF(q:GetAttribute("Appui") :: Vector3) }
		end
	end
	table.insert(liste, h)
	return h
end
local function retirer(i: number)
	local h = liste[i]
	for _, p in h.visibles do
		p:Destroy()
	end
	if h.place then
		h.place.pris -= 1
		if h.fui then
			h.place.repos = os.clock() + H.oubli
		end
	end
	liste[i] = liste[#liste]
	liste[#liste] = nil
end
function Habitants.vider()
	for i = #liste, 1, -1 do
		retirer(i)
	end
end

-- Le carrefour suivant : on évite de revenir sur ses pas, et on s'éloigne du titan si on fuit.
local function suivant(h: any)
	local n: Vie.Noeud = h.noeud
	local choix: Vie.Noeud? = nil
	local mieux = -math.huge
	for _, v in n.v do
		local note = math.random() - (if v == h.avant then 3 else 0)
		if h.titan then
			note = Maths.unite(v.p - n.p):Dot(Maths.unite(Maths.plat(n.p - h.titan.pos))) + math.random() * 0.2
		end
		if note > mieux then
			choix, mieux = v, note
		end
	end
	if choix then
		h.avant, h.noeud = n, choix
		local d = Maths.unite(Maths.plat(choix.p - n.p), V(0, 0, 1))
		h.but = choix.p + V(d.Z, 0, -d.X) * h.cote
	end
end
local function plusProche(p: Vector3): Vie.Noeud?
	local n, d = nil, 120
	for _, x in Vie.noeuds do
		local e = (x.p - p).Magnitude
		if e < d then
			n, d = x, e
		end
	end
	return n
end

local function fuir(h: any, titan: any)
	h.etat, h.fui, h.titan = "fuit", true, titan
	h.geste = "panique"
	h.crie = math.random() < 0.6 and h.sorte ~= "garde"
	h.fin = os.clock() + 5 + math.random() * 5
	h.vitesse = H.course * (0.85 + math.random() * 0.3)
	h.cote = (math.random() - 0.5) * 14
	local n = h.noeud or plusProche(h.pos)
	if n then
		h.noeud, h.avant = n, nil
		suivant(h)
	else
		h.but = h.pos + Maths.unite(Maths.plat(h.pos - titan.pos), V(0, 0, 1)) * 90
	end
	if h.crie and math.random() < 0.35 then
		Sons.jouer(if h.sorte == "femme" then "cri_habitante" else "cri_habitant", h.pos, 0.7)
	end
end

-- Remplit les places autour de la caméra.
local PORTEES: { [string]: number } = { basse = 95, moyenne = 140, haute = 200 }
local function peupler(oeil: Vector3, portee: number, combien: number)
	if #liste >= combien then
		return
	end
	local maintenant = os.clock()
	-- D'abord les gens installés quelque part, puis les passants.
	local fixes = 0
	for _, h in liste do
		if h.place then
			fixes += 1
		end
	end
	if fixes < combien * 0.55 then
		local choix: { Vie.Place } = {}
		for _, quoi in { "causerie", "etal", "garde", "garde" } do
			for _, p in Vie.autour(quoi, oeil, portee) do
				local max = if quoi == "causerie" then 3 elseif quoi == "etal" then 2 else 1
				if p.pris < max and p.repos < maintenant and select(2, Vie.danger(p.p)) > H.peur * 1.25 then
					table.insert(choix, p)
				end
			end
		end
		if #choix > 0 then
			local p = choix[math.random(#choix)]
			local rang = p.pris
			if p.quoi == "garde" then
				local h = creer("garde", p.p, 0)
				if h then
					h.etat, h.a, h.b, h.place, h.vitesse, h.geste = "ronde", p.p, p.b or p.p, p, H.marche * 0.7, "garde"
					h.but = h.b
					h.surMur = true
				end
			elseif p.quoi == "etal" then
				-- Le marchand derrière son étal, puis un client devant.
				local cf = CF(p.p) * A(0, p.a, 0)
				local derriere = rang == 0
				local ici = cf * CF(if derriere then 0 else math.random() * 5 - 2.5, 0, if derriere then 0 else -8.6)
				local h = creer(SORTES[math.random(#SORTES)], ici.Position, p.a + (if derriere then 0 else math.pi))
				if h then
					h.place, h.etat = p, "reste"
					h.geste = if derriere then "etal" else (if math.random() < 0.5 then "croise" else "parle")
					h.parle = if derriere then 0 else 0.6
				end
			else
				local a = rang * 2.1 + (p.p.X % 6)
				local ici = p.p + V(math.cos(a), 0, math.sin(a)) * 2.7
				local h = creer(SORTES[math.random(#SORTES)], ici, Maths.lacet(p.p - ici))
				if h then
					h.place, h.etat, h.geste, h.groupe = p, "reste", if math.random() < 0.25 then "croise" else "parle", rang
				end
			end
			p.pris += 1
			return
		end
	end
	if #Vie.noeuds > 0 then
		for _ = 1, 8 do
			local n = Vie.noeuds[math.random(#Vie.noeuds)]
			local d = (n.p - oeil).Magnitude
			if d < portee and d > 26 and #n.v > 0 and select(2, Vie.danger(n.p)) > H.peur * 1.25 then
				local h = creer(SORTES[math.random(#SORTES)], n.p, 0)
				if h then
					h.etat, h.vitesse, h.noeud = "marche", H.marche * (0.8 + math.random() * 0.4), n
					h.cote = (if math.random() < 0.5 then -1 else 1) * (4 + math.random() * 7)
					suivant(h)
					if h.but then
						-- Il part quelque part au milieu de la rue, déjà en marche.
						local d2 = Maths.plat(h.but - h.pos)
						h.pos += d2 * math.random() * 0.8 + V(d2.Unit.Z, 0, -d2.Unit.X) * h.cote
						h.lacet = Maths.lacet(d2)
						h.vers = h.lacet
						h.allure = 1
					end
				end
				return
			end
		end
	end
end

local avantPeuple, avantDanger = 0, 0
local numero = -1
function Habitants.avancer(dt: number)
	local cam = workspace.CurrentCamera
	if not cam or not Vie.prete() then
		if #liste > 0 then
			Habitants.vider()
		end
		return
	end
	if numero ~= Vie.numero then
		numero = Vie.numero
		Habitants.vider()
	end
	local q = Vent.qualite()
	local combien = math.floor(q.habitants * (Vie.reglage().habitants or 1) + 0.5)
	if combien <= 0 or not preparer() then
		return
	end
	local oeil = cam.CFrame.Position
	local avant = cam.CFrame.LookVector
	local portee = PORTEES[Contexte.options.qualite] or 200
	avantPeuple -= dt
	if avantPeuple < 0 then
		avantPeuple = if Contexte.ecran == "jeu" and #liste > combien * 0.6 then 0.35 else 0.05
		peupler(oeil, portee, combien)
	end
	avantDanger -= dt
	local regarder = avantDanger < 0
	if regarder then
		avantDanger = 0.25
	end
	local t = os.clock()
	nPieces = 0
	for i = #liste, 1, -1 do
		local h = liste[i]
		local d = h.pos - oeil
		local loin = d.Magnitude
		-- Apparition et disparition en douceur : personne ne surgit ni ne s'évapore d'un coup.
		local voulu = if h.rentre or loin > portee * 1.2 then 0 else 1
		if h.montre ~= voulu then
			h.montre = math.clamp(h.montre + (if voulu == 1 then 1 else -1) * dt * 2.2, 0, 1)
			for _, p in h.visibles do
				p.Transparency = 1 - h.montre
			end
		end
		if voulu == 0 and h.montre <= 0 then
			retirer(i)
			continue
		end
		if regarder and h.etat ~= "fuit" then
			local titan, dist = Vie.danger(h.pos)
			if titan and dist < H.peur * (0.75 + (h.graine % 1) * 0.5) * (if h.surMur then 0.5 else 1) then
				fuir(h, titan)
			end
		end
		h.retard += dt
		local pas = if loin > 110 then 1 / 12 elseif loin > 55 or d:Dot(avant) < 0 then 1 / 20 else 1 / 40
		if h.retard < pas then
			continue
		end
		local e = math.min(h.retard, 0.2)
		h.retard = 0
		-- Où va-t-il ?
		local vitesse = 0
		if h.but then
			local v = Maths.plat(h.but - h.pos)
			local reste = v.Magnitude
			if reste < 2 then
				if h.etat == "marche" or h.etat == "fuit" then
					suivant(h)
				elseif h.etat == "ronde" then
					-- Au bout de sa ronde, il s'arrête, regarde au loin, puis repart.
					if not h.pause then
						h.pause = t + 2 + math.random() * 4
					elseif t > h.pause then
						h.pause = nil
						h.but = if h.but == h.b then h.a else h.b
					end
				end
			else
				vitesse = h.vitesse
				h.vers = Maths.lacet(v)
			end
		end
		if h.etat == "fuit" and t > h.fin then
			h.rentre = true
		end
		h.lacet = Maths.versAngle(h.lacet, h.vers, if h.etat == "fuit" then 9 else 4, e)
		local reelle = Maths.versNombre(h.reelle or vitesse, vitesse, 6, e)
		h.reelle = reelle
		if reelle > 0.1 then
			local dir = V(-sin(h.lacet), 0, -cos(h.lacet))
			local p = h.pos + dir * reelle * e
			local y: number
			if h.surMur and h.etat ~= "fuit" then
				local l = Maths.plat(h.b - h.a).Magnitude
				y = h.a.Y + (h.b.Y - h.a.Y) * math.clamp(Maths.plat(p - h.a).Magnitude / math.max(1, l), 0, 1)
			else
				y = Vie.sol(p.X, h.pos.Y, p.Z)
			end
			h.pos = V(p.X, Maths.versNombre(h.pos.Y, y, 14, e), p.Z)
			local foulee = 2 * TAILLE * 0.53 * sin(0.46 + 0.42 * math.clamp((reelle - H.marche) / (H.course - H.marche), 0, 1))
			h.phase += math.pi * reelle * e / foulee
		elseif not h.pose then
			h.pose = true
			h.pos = V(h.pos.X, if h.surMur then h.pos.Y else Vie.sol(h.pos.X, h.pos.Y, h.pos.Z), h.pos.Z)
		end
		h.allure = Maths.versNombre(h.allure, if reelle < 0.2 then 0 elseif reelle <= H.marche * 1.3 then math.min(1, reelle / H.marche) else 1 + math.clamp((reelle - H.marche) / (H.course - H.marche), 0, 1), 8, e)
		-- Il regarde le soldat qui passe près de lui.
		local vl, vt = 0, 0
		local moi = Contexte.racine
		if moi and h.etat ~= "fuit" then
			local x = moi.Position - (h.pos + V(0, TAILLE * 0.9, 0))
			if x.Magnitude < 48 then
				vl = math.clamp(Maths.ecartAngle(h.lacet, Maths.lacet(x)), -1.1, 1.1)
				vt = math.clamp(math.atan2(x.Y, Maths.plat(x).Magnitude), -0.4, 0.8)
				if abs(Maths.ecartAngle(h.lacet, Maths.lacet(x))) > 1.9 then
					vl, vt = 0, 0
				end
			end
		end
		h.teteL = Maths.versNombre(h.teteL, vl, 5, e)
		h.teteT = Maths.versNombre(h.teteT, vt, 5, e)
		if h.groupe then
			-- Chacun parle à son tour.
			h.parle = Maths.versNombre(h.parle, if math.floor(t / 3.2 + h.place.p.X) % math.max(2, h.place.pris) == h.groupe then 1 else 0.05, 4, e)
		end
		poser(h, t)
		appliquer(h)
	end
	if nPieces > 0 then
		for i = nPieces + 1, #pieces do
			pieces[i], places[i] = nil :: any, nil :: any
		end
		workspace:BulkMoveTo(pieces, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Habitants

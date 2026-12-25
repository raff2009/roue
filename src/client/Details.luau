--!strict
-- Les détails du décor, ajoutés chez chaque joueur autour de sa caméra. La map ne contient que des volumes simples ;
-- de près, ce fichier pose par-dessus les tuiles, les poutres, les volets, les feuillages et les petits objets.
-- Trois niveaux : rien, une version légère pour les maisons au loin, puis toutes les couches.
local CollectionService = game:GetService("CollectionService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Fiches = require(Vertige.Commun.PiecesDecor)
local Palettes = require(Vertige.Commun.Palettes)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Reserve = require(script.Parent.Reserve)
local Vent = require(script.Parent.Vent)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Details = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local TOUFFES = { rond = "d_touffe_feuilles", peuplier = "d_touffe_feuilles", aiguilles = "d_aiguilles_feuilles", retombant = "d_retombant_feuilles" }
local TOUFFE_B = "d_touffe_b_feuilles"
local MURS = { pan_mur = true, pan_mur_b = true, fissure = true, mousse_mur = true, chaine = true }
local LUEUR = Color3.fromRGB(255, 196, 112)

type Fiche = { m: Instance, d: string, f: any, cf: CFrame, t: number, e: number, s: Vector3?, n: number, haut: number, sorte: string, k: number, niveau: number, pieces: { MeshPart }, extras: { Instance }, vitres: { { p: MeshPart, c: Color3 } }, arbre: any, pendus: { any }, casse: boolean, sans: boolean, graine: number }
local liste: { Fiche } = {}
local par: { [Instance]: Fiche } = {}
Details.liste = liste

-- Une grille pour retrouver vite ce qui est autour d'un point.
local CASE = 64
local grille: { [string]: { Fiche } } = {}
local function cle(x: number, z: number): string
	return math.floor(x / CASE) .. "," .. math.floor(z / CASE)
end
-- Appelle f sur chaque modèle du décor à moins de `r` studs du point.
function Details.autour(p: Vector3, r: number, f: (Fiche, number) -> ())
	for i = math.floor((p.X - r) / CASE), math.floor((p.X + r) / CASE) do
		for j = math.floor((p.Z - r) / CASE), math.floor((p.Z + r) / CASE) do
			for _, x in (grille[i .. "," .. j] or {}) :: { Fiche } do
				local d = Maths.plat(x.cf.Position - p).Magnitude
				if d < r then
					f(x, d)
				end
			end
		end
	end
end

local function cacher(x: Fiche, oui: boolean)
	for _, p in x.m:GetChildren() do
		if p.Name == "Loin" and p:IsA("BasePart") then
			p.LocalTransparencyModifier = if oui then 1 else 0
		end
	end
end

local function venu(m: Instance)
	local d, cf = m:GetAttribute("D"), m:GetAttribute("C")
	local f = Fiches[d :: any]
	if par[m] or not f or typeof(cf) ~= "CFrame" then
		return
	end
	local e = (m:GetAttribute("E") or 1) :: number
	local s = m:GetAttribute("S") :: Vector3?
	local nombre = (m:GetAttribute("N") or 1) :: number
	local sorte = if MURS[d :: string] then "mur" elseif f.famille == "maison" then "maison" elseif f.famille == "objet" then "objet" else "arbre"
	local haut = (f.haut[2] - f.bas[2]) * e * (if s then s.Y else 1) * nombre
	local x: Fiche = {
		m = m, d = d :: string, f = f, cf = cf, t = (m:GetAttribute("T") or 1) :: number, e = e, s = s, n = nombre, haut = haut, sorte = sorte,
		-- Les grands modèles se voient de plus loin.
		k = if sorte == "objet" then math.clamp(haut / 5, 0.7, 2) elseif sorte == "arbre" then math.clamp(haut / 22, 0.45, 3) elseif sorte == "maison" then math.clamp(haut / 45, 0.85, 2.4) else 1,
		niveau = 0, pieces = {}, extras = {}, vitres = {}, arbre = nil, pendus = {}, casse = false, sans = false, graine = (cf.X * 12.9 + cf.Z * 78.2) % 6.28,
	}
	par[m] = x
	table.insert(liste, x)
	local c = cle(cf.X, cf.Z)
	grille[c] = grille[c] or {}
	table.insert(grille[c], x)
	m.ChildAdded:Connect(function(p)
		if x.niveau > 0 and p.Name == "Loin" and p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
		end
	end)
end

local function vider(x: Fiche)
	for _, p in x.pieces do
		Reserve.rendre(p)
	end
	table.clear(x.pieces)
	for _, i in x.extras do
		i:Destroy()
	end
	table.clear(x.extras)
	table.clear(x.vitres)
	if x.arbre then
		Vent.lacherArbre(x.arbre)
		x.arbre = nil
	end
	for _, p in x.pendus do
		Vent.lacherPendu(p)
	end
	table.clear(x.pendus)
end

local function parti(m: Instance)
	local x = par[m]
	if not x then
		return
	end
	par[m] = nil
	vider(x)
	x.niveau = -1
	local i = table.find(liste, x)
	if i then
		liste[i] = liste[#liste]
		liste[#liste] = nil
	end
	local g = grille[cle(x.cf.X, x.cf.Z)]
	local j = g and table.find(g, x)
	if j then
		table.remove(g, j)
	end
end

-------------------------------------------------------------- Poser
-- Les formes d'un modèle à chaque niveau.
local besoins: { [string]: { { nom: string, couche: string } } } = {}
local function formes(x: Fiche, niveau: number): { { nom: string, couche: string } }
	local c = x.d .. niveau
	local deja = besoins[c]
	local b: { { nom: string, couche: string } } = deja or {}
	if not deja then
		if niveau == 1 then
			table.insert(b, { nom = "d_" .. x.d .. "_loin", couche = "bois" })
			if table.find(x.f.couches, "vitres") then
				table.insert(b, { nom = "d_" .. x.d .. "_vitres", couche = "vitres" })
			end
		else
			for _, couche in x.f.couches do
				table.insert(b, { nom = "d_" .. x.d .. "_" .. couche, couche = couche })
			end
		end
		besoins[c] = b
	end
	return b
end
local function touffes(x: Fiche): (string?, string?)
	local t = if x.f.touffes then TOUFFES[x.f.genre] else nil
	return t, if t == TOUFFES.rond and x.f.genre == "rond" then TOUFFE_B else t
end
local function pretes(x: Fiche, niveau: number): boolean
	local ok = true
	for _, b in formes(x, niveau) do
		if Reserve.absente(b.nom) then
			-- Forme introuvable : ce modèle garde sa version simple au lieu de disparaître.
			x.sans = true
			return false
		elseif not Reserve.prete(b.nom) then
			ok = false
		end
	end
	if niveau == 2 then
		local a, b = touffes(x)
		if a and b then
			ok = (Reserve.absente(a) or Reserve.prete(a)) and (Reserve.absente(b) or Reserve.prete(b)) and ok
		end
		for _, o in x.f.objets or {} do
			local f = Fiches[o.o]
			for _, couche in if f then f.couches else {} do
				local nom = "d_" .. o.o .. "_" .. couche
				ok = (Reserve.absente(nom) or Reserve.prete(nom)) and ok
			end
		end
	end
	return ok
end

local function eclairer(x: Fiche)
	for _, q in x.vitres do
		-- Le soir, deux maisons sur trois ont de la lumière.
		local oui = Details.soir and (x.graine * 7.3) % 1 < 0.66
		q.p.Color = if oui then LUEUR else q.c
		q.p.Material = if oui then Enum.Material.Neon else Enum.Material.Glass
		q.p.Transparency = if oui then 0.12 else 0
	end
end
Details.soir = false

local function petite(x: Fiche, t: Vector3, cf: CFrame, c: Color3, m: Enum.Material, nom: string, tag: string?, a: number?): Part
	local p = Effets.piece(t, cf, c, m, a)
	p.Name = nom
	if tag then
		p:AddTag(tag)
	end
	p.Parent = Reserve.dossier
	table.insert(x.extras, p)
	return p
end

local function poser(x: Fiche, niveau: number)
	vider(x)
	x.niveau = niveau
	cacher(x, niveau > 0)
	if niveau <= 0 then
		return
	end
	local f = x.f
	local mur = Contexte.carte and Contexte.carte.mur
	local k = (x.s or V(1, 1, 1)) * x.e
	local ombre = niveau == 2 and x.sorte ~= "objet" and Contexte.options.qualite == "haute"
	local tronc: MeshPart? = nil
	for etage = 1, x.n do
		local cf = if etage > 1 then x.cf * CF(0, 60 * (etage - 1) * k.Y, 0) else x.cf
		for _, b in formes(x, niveau) do
			local c, m = Palettes.ton(f, b.couche, x.t, mur)
			local p = Reserve.prendre(b.nom, c, m, cf, k, ombre and (b.couche == "toit" or b.couche == "bois" or b.couche == "pierre"))
			if p then
				table.insert(x.pieces, p)
				if b.couche == "vitres" and x.sorte == "maison" then
					table.insert(x.vitres, { p = p, c = c })
				elseif b.couche == "bois" then
					tronc = p
				end
			end
		end
	end
	if #x.vitres > 0 then
		eclairer(x)
	end
	if niveau < 2 then
		return
	end
	-- Feuillages
	local ta, tb = touffes(x)
	if ta and tb then
		local c, m = Palettes.ton(f, "feuilles", x.t, mur)
		local arbre = { base = x.cf, phase = x.graine, haut = x.haut, k = math.clamp(x.e, 0.6, 2.2), tronc = if x.d == "geant" then nil else tronc, tronc0 = if tronc then tronc.CFrame else CFrame.identity, touffes = {} }
		local haut = f.haut[2]
		for _, t in f.touffes do
			haut = math.max(haut, t[2])
		end
		for i, t in f.touffes do
			local nom = if i % 2 == 0 then tb else ta
			local clair = 0.86 + 0.28 * ((i * 37 % 11) / 11)
			local ici = x.cf * CF(t[1] * x.e, t[2] * x.e, t[3] * x.e) * A(0, i * 1.7, 0)
			local taille = V(t[4], t[4] * t[5], t[4]) * x.e
			local p = Reserve.prendre(nom, Color3.new(math.min(1, c.R * clair), math.min(1, c.G * clair), math.min(1, c.B * clair)), m, ici, taille, ombre and i % 3 == 0)
			if p then
				table.insert(x.pieces, p)
				table.insert(arbre.touffes, { p = p, cf = p.CFrame, y = math.clamp(t[2] / haut, 0.2, 1), phase = x.graine + i * 1.3 })
			end
		end
		x.arbre = arbre
		Vent.arbre(arbre)
	end
	-- Lanternes, fumée des cheminées, feux et enseignes
	for i, l in f.lampes or {} do
		petite(x, V(0.7, 0.9, 0.7) * x.e, x.cf * CF(l[1] * x.e, l[2] * x.e, l[3] * x.e), Color3.fromRGB(255, 214, 150), Enum.Material.Neon, "Lanterne", if i <= 2 then "Lampe" else nil)
	end
	for _, l in f.fumees or {} do
		if l[4] > 0 then
			petite(x, V(0.4, 0.4, 0.4), x.cf * CF(l[1] * x.e, l[2] * x.e, l[3] * x.e), Color3.new(), Enum.Material.Slate, "Fumee", "Fumee", 1)
		end
	end
	for _, l in f.feux or {} do
		petite(x, V(1.6, 0.4, 0.8), x.cf * CF(l[1] * x.e, l[2] * x.e, l[3] * x.e), Color3.fromRGB(255, 140, 60), Enum.Material.Neon, "Foyer", "Foyer")
	end
	for _, o in f.objets or {} do
		local g = Fiches[o.o]
		if g then
			local pivot = x.cf * CF(o.p[1] * x.e, o.p[2] * x.e, o.p[3] * x.e) * A(0, o.a, 0)
			local rideau = o.o == "rideau"
			local pendu = { parts = {}, pivot = pivot, souple = if rideau then 0.42 else 0.2, phase = x.graine + o.p[1], cote = if rideau then 0.25 else 1, mur = rideau }
			for _, couche in g.couches do
				local c, m = Palettes.ton(g, couche, x.t, mur)
				local p = Reserve.prendre("d_" .. o.o .. "_" .. couche, c, m, pivot, V(1, 1, 1) * x.e)
				if p then
					table.insert(x.pieces, p)
					table.insert(pendu.parts, { p = p, cf = pivot:ToObjectSpace(p.CFrame) })
				end
			end
			table.insert(x.pendus, pendu)
			Vent.pendu(pendu)
		end
	end
end

-------------------------------------------------------------- Suivi de la caméra
local file: { Fiche } = {}
local enFile: { [Fiche]: boolean } = {}
local curseur = 0

local function voulu(x: Fiche, oeil: Vector3, q: any): number
	if x.casse or x.sans then
		return 0
	end
	local p = x.cf.Position
	local d = V(p.X - oeil.X, math.max(0, oeil.Y - p.Y - x.haut, p.Y - oeil.Y), p.Z - oeil.Z).Magnitude
	local marge = if x.niveau == 2 then 1.12 else 1 -- un peu de marge : pas de clignotement quand on fait des allers-retours
	if d < q[x.sorte] * x.k * marge then
		return 2
	elseif x.sorte == "maison" and x.f.loin and d < q.loin * (if x.niveau == 1 then 1.06 else 1) then
		return 1
	end
	return 0
end

function Details.avancer(dt: number)
	local cam = workspace.CurrentCamera
	if not cam or #liste == 0 then
		return
	end
	local oeil = cam.CFrame.Position
	local q = Vent.qualite()
	local presse = Contexte.ecran ~= "jeu" -- pendant le chargement et dans les menus, on se dépêche
	local total = #liste
	for _ = 1, math.min(total, math.ceil(total * math.min(1, dt * (if presse then 12 else 3.5)))) do
		curseur = curseur % #liste + 1
		local x = liste[curseur]
		if not enFile[x] and voulu(x, oeil, q) ~= x.niveau then
			enFile[x] = true
			table.insert(file, x)
		end
	end
	if #file == 0 then
		return
	end
	-- Le plus proche d'abord.
	if #file > 1 then
		local d: { [Fiche]: number } = {}
		for _, x in file do
			d[x] = (x.cf.Position - oeil).Magnitude / x.k
		end
		table.sort(file, function(a, b)
			return d[a] > d[b]
		end)
	end
	local fin = os.clock() + (if presse then 0.009 else 0.0022)
	local gardes: { Fiche } = {}
	while #file > 0 and os.clock() < fin do
		local x = table.remove(file) :: Fiche
		enFile[x] = nil
		if par[x.m] == x then
			local niveau = voulu(x, oeil, q)
			if niveau ~= x.niveau then
				if niveau == 0 or pretes(x, niveau) then
					poser(x, niveau)
				elseif niveau == 2 and x.niveau == 0 and x.sorte == "maison" and pretes(x, 1) then
					poser(x, 1) -- la version légère en attendant
				else
					enFile[x] = true
					table.insert(gardes, x)
					if #gardes > 24 then
						break
					end
				end
			end
		end
	end
	for _, x in gardes do
		table.insert(file, x)
	end
end
-- Reste-t-il du travail autour du joueur ? Sert à l'écran de chargement.
function Details.occupe(): number
	return #file + Reserve.enAttente()
end

function Details.eclairage(soir: boolean)
	if Details.soir ~= soir then
		Details.soir = soir
		for _, x in liste do
			if #x.vitres > 0 then
				eclairer(x)
			end
		end
	end
end

-- La qualité a changé : tout est reposé avec les nouvelles distances et les bonnes ombres.
local derniere = Contexte.options.qualite
Contexte.sur("options", function()
	if derniere ~= Contexte.options.qualite then
		derniere = Contexte.options.qualite
		for _, x in liste do
			if x.niveau == 2 then
				vider(x)
				cacher(x, false)
				x.niveau = 0
			end
		end
	end
end)

-------------------------------------------------------------- Un titan marche dessus
local DUR = { fontaine = true, puits = true, canon = true, ravitaillement = true, lampadaire = true }
-- Écrase les petits objets : ils volent en éclats, seulement chez les joueurs qui les voient.
function Details.casser(p: Vector3, rayon: number): number
	local n = 0
	Details.autour(p, rayon, function(x)
		if x.sorte == "objet" and not x.casse and not DUR[x.d] and x.haut < 14 and math.abs(x.cf.Y - p.Y) < 14 then
			n += 1
			x.casse = true
			local vu = x.niveau == 2
			poser(x, 0)
			for _, i in x.m:GetChildren() do
				if i:IsA("BasePart") then
					i.LocalTransparencyModifier = 1
					i.CanCollide, i.CanQuery = false, false
				end
			end
			if vu and n <= 4 then
				local c, m = Palettes.ton(x.f, x.f.couches[1], x.t, nil)
				Effets.gravats(x.cf.Position + V(0, 1, 0), 5, math.clamp(x.haut * 0.26, 0.6, 1.8), 26, c, m)
				Effets.souffle("poussiere", x.cf.Position, 2, 0.8)
				if n == 1 then
					Sons.jouer("bois_brise", x.cf.Position, 1)
				end
			end
		end
	end)
	return n
end

function Details.demarrer()
	CollectionService:GetInstanceAddedSignal("Detail"):Connect(venu)
	CollectionService:GetInstanceRemovedSignal("Detail"):Connect(parti)
	for _, m in CollectionService:GetTagged("Detail") do
		venu(m)
	end
end

return Details

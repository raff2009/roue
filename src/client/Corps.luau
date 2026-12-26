--!strict
-- Un corps de titan à l'écran : squelette, animation, modèle 3D et capsules pour les coups et les câbles.
-- Sert aux titans du serveur comme aux joueurs transformés.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Rigs = require(Vertige.Commun.Rigs) :: any
local Squelette = require(Vertige.Commun.Squelette)
local Animateur = require(Vertige.Commun.Animateur)
local Maths = require(Vertige.Commun.Maths)
local Modeles = require(script.Parent.Modeles)
local Ennemis = require(script.Parent.Ennemis)
local Effets = require(script.Parent.Effets)
local Gestes = require(Vertige.Commun.Gestes)
local Mv = require(Vertige.Config.Mouvements)
local Corps = {}
Corps.__index = Corps

local squelettes: { [string]: any } = {}

function Corps.nouveau(modele: string, taille: number, graine: number, racine: CFrame, style: string?, look: any?): any
	local cle = modele .. taille
	local s = squelettes[cle]
	if not s then
		s = Squelette.creer(taille, Rigs[modele])
		squelettes[cle] = s
	end
	local self = setmetatable({}, Corps) :: any
	self.modele, self.taille, self.s = modele, taille, s
	self.style = style or modele -- sa façon de bouger ; un skin garde celle de son titan
	self.anim = Animateur.nouveau(s, graine, self.style)
	self.racine = racine
	self.monde = nil
	self.v = nil
	self.detruit = false
	self.pas = 0
	self.opacite = 1
	self.surPas = nil :: ((Vector3) -> ())?
	-- Position de départ tout de suite connue, même avant la première image.
	self.monde = Squelette.resoudre(s, racine, {}, {})
	self.look, self.niveau, self.versions = look, 0, {} :: { [number]: any }
	if look then
		return self -- le corps arrive avec Corps.detail, selon la distance
	end
	task.spawn(function()
		local v = Modeles.creer(modele, taille)
		if Modeles.source(modele) == "manquant" and self.style ~= modele and Rigs[self.style] then
			-- Le skin n'a pas pu se charger : son titan normal le remplace, avec les mêmes mesures.
			v.modele:Destroy()
			v = Modeles.creer(self.style, taille)
		end
		if self.detruit then
			v.modele:Destroy()
			return
		end
		self:prendre(v)
	end)
	return self
end

-- Met un modèle à l'écran : même pose, même opacité et même teinte que celui d'avant.
function Corps.prendre(self: any, v: any)
	local avant = self.v
	self.v = v
	local module: any = if self.look then Ennemis else Modeles
	module.poser(v, self.s, self.racine, self.monde, if self.niveau == 1 and self.vecu then self.anim else nil)
	Modeles.transparence(v, 1 - self.opacite)
	if self.peau then
		Modeles.peau(v, self.peau)
	end
	if self.teinte then
		module.teinter(v, self.teinte)
	end
	v.modele.Parent = Effets.dossier
	if avant and avant ~= v then
		avant.modele.Parent = nil
	end
end

-- Titan ennemi : change de version (1 de près, 2 à mi-distance, 3 de loin). Les versions déjà créées sont gardées.
function Corps.detail(self: any, niveau: number)
	if self.niveau == niveau or self.enCreation or self.detruit then
		return
	end
	local v = self.versions[niveau]
	if v then
		self.niveau = niveau
		self:prendre(v)
		return
	end
	if self.niveau > 0 and not Ennemis.pret(self.look, niveau) then
		return -- on garde l'ancienne version tant que la nouvelle n'est pas prête
	end
	self.enCreation = true
	task.spawn(function()
		local ok, n = pcall(Ennemis.creer, self.look, self.taille, niveau)
		self.enCreation = false
		if not ok then
			warn("VERTIGE : un titan ennemi n'a pas pu être assemblé. " .. tostring(n))
			self.niveau = niveau
			return
		end
		if self.detruit then
			n.modele:Destroy()
			return
		end
		self.versions[niveau] = n
		self.niveau = niveau
		self:prendre(n)
	end)
end

-- Une animation importée (Config/Mouvements, ImporteesTitans) prend la place d'un geste. Elle est calée sur la durée du geste :
-- les coups touchent au même moment. Sans identifiant, il ne se passe rien ici.
local function piste(self: any): any
	local nom = self.anim.geste
	if not nom then
		return nil
	end
	local l = Mv.ImporteesTitans[self.style]
	local id = l and l[nom] or Mv.ImporteesTitans.tous[nom]
	if not id or id == "" then
		return nil
	end
	self.pistes = self.pistes or {}
	local p = self.pistes[id]
	if p == nil then
		local c = self.v.modele:FindFirstChildOfClass("AnimationController") or Instance.new("AnimationController")
		c.Parent = self.v.modele
		local a = c:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		a.Parent = c
		local x = Instance.new("Animation")
		x.AnimationId = if string.find(id, "^%d+$") then "rbxassetid://" .. id else id
		local bon, r = pcall(a.LoadAnimation, a, x)
		p = if bon then r else false
		self.pistes[id] = p
	end
	return if p and p.Length > 0 then p else nil
end
local function melanger(self: any, dt: number, poser: () -> ())
	local v = self.v
	local p = piste(self)
	self.partImport = math.clamp((self.partImport or 0) + (if p then dt else -dt) / 0.15, 0, 1)
	if p and self.pisteActive ~= p then
		if self.pisteActive then
			self.pisteActive:Stop(0)
		end
		self.pisteActive = p
		p:Play(0, 1, 0)
	end
	if p then
		local def = Gestes.Liste[self.anim.geste]
		p.TimePosition = math.clamp(self.anim.t / def.duree, 0, 0.999) * p.Length
	elseif self.partImport <= 0 and self.pisteActive then
		self.pisteActive:Stop(0)
		self.pisteActive = nil
	end
	local k = Maths.doux(self.partImport)
	local lues = {}
	if k > 0 then
		for i, b in v.os do
			lues[i] = b.Transform
		end
	end
	poser()
	if k > 0 then
		local d = ((self.racine :: CFrame) * self.s.repos[1].Position - self.monde[1].Position) * k
		for _, q in v.pieces do
			q.CFrame += d
		end
		for i, b in v.os do
			b.Transform = v.transforme[i]:Lerp(lues[i], k)
		end
	end
end

function Corps.avancer(self: any, dt: number, racine: CFrame, vitesse: Vector3, o: { sol: ((Vector3) -> number)?, cible: Vector3?, rythme: number?, visee: number?, hauteur: number?, detail: number?, colere: number? })
	self.racine = racine
	self.vitesse = vitesse
	self.vecu = true -- le visage a déjà été calculé au moins une fois
	self.monde = self.anim:avancer(dt, { racine = racine, vitesse = vitesse, sol = o.sol, cible = o.cible, rythme = o.rythme, visee = o.visee, hauteur = o.hauteur, detail = o.detail, colere = o.colere })
	if self.v and self.look then
		Ennemis.poser(self.v, self.s, racine, self.monde, if self.niveau == 1 then self.anim else nil)
	elseif self.v then
		local fin = if (o.detail or 0) < 1 then self.anim else nil
		if self.v.morceaux or (self.partImport or 0) <= 0 and not piste(self) then
			Modeles.poser(self.v, self.s, racine, self.monde, fin)
		else
			melanger(self, dt, function()
				Modeles.poser(self.v, self.s, racine, self.monde, fin)
			end)
		end
	end
	if self.anim.pas ~= self.pas then
		self.pas = self.anim.pas
		if self.surPas then
			self.surPas(self.anim.dernierPied)
		end
	end
end

function Corps.montrer(self: any, opacite: number)
	if math.abs(opacite - self.opacite) > 0.004 or (opacite ~= self.opacite and (opacite == 0 or opacite == 1)) then
		self.opacite = opacite
		if self.v then
			Modeles.transparence(self.v, 1 - opacite)
		end
	end
end
-- Titan jouable : une autre peau (voir Pieces.peau), ou la sienne si rien n'est donné.
-- Un skin a son propre modèle : les autres peaux de son titan ne lui vont pas, il garde la sienne.
function Corps.habiller(self: any, poser: ((MeshPart) -> ())?)
	if self.modele ~= self.style then
		return
	end
	self.peau = poser
	if self.v then
		Modeles.peau(self.v, poser)
		if self.teinte then
			Modeles.teinter(self.v, self.teinte)
		end
	end
end
function Corps.teinter(self: any, c: Color3)
	self.teinte = c
	if self.v then
		local module: any = if self.look then Ennemis else Modeles
		module.teinter(self.v, c)
	end
end

function Corps.detruire(self: any)
	self.detruit = true
	if self.v then
		self.v.modele:Destroy()
		self.v = nil
	end
	for _, v in self.versions do
		v.modele:Destroy()
	end
	table.clear(self.versions)
end

function Corps.os(self: any, nom: string): CFrame
	return self.monde[self.s.index[nom]]
end

-- Les trois articulations d'un doigt, dans le sens du modèle au repos, repliées comme à l'écran.
local RANG: { [string]: number } = {}
for i, f in Squelette.Fins do
	RANG[f.nom] = i
end
function Corps.phalanges(self: any, doigt: string, c: string): { CFrame }
	local rig = if self.v and self.v.rig then self.v.rig else Rigs[self.modele]
	local i = self.s.index["poignet" .. c]
	local cf: CFrame = self.monde[i] * self.s.aligne[i]
	local avant = rig.repos["poignet" .. c]
	local r = {}
	for part = 1, 3 do
		local nom = doigt .. part .. c
		cf *= CFrame.new((rig.fins[nom] - avant) * self.taille)
		avant = rig.fins[nom]
		local t = self.v and self.v.transformeFins and self.v.transformeFins[RANG[nom]]
		if t then
			cf *= t
		end
		r[part] = cf
	end
	return r
end
-- Le creux de la main fermée : là où passe le manche d'une arme. Y suit l'arme (vers l'index), X suit les doigts tendus.
local prises: { [string]: CFrame } = {}
function Corps.prise(self: any, c: string): CFrame
	local i = self.s.index["poignet" .. c]
	local cle = self.modele .. c
	local p = prises[cle]
	if not p then
		local rig = Rigs[self.modele]
		local base = rig.repos["poignet" .. c]
		local centre, n = Vector3.zero, 0
		local un, quatre = Vector3.zero, Vector3.zero
		for _, d in { "index", "majeur", "annulaire", "auriculaire" } do
			local a, b, q = rig.fins[d .. "1" .. c], rig.fins[d .. "2" .. c], rig.fins[d .. "3" .. c]
			local cf = CFrame.new(a - base) * Animateur.pliFerme(rig, d, 1, c, 1)
			local s1 = cf.Position
			cf = cf * CFrame.new(b - a) * Animateur.pliFerme(rig, d, 2, c, 1)
			local s2 = cf.Position
			cf = cf * CFrame.new(q - b) * Animateur.pliFerme(rig, d, 3, c, 1)
			centre += s1 + s2 + cf.Position + cf * (q - b)
			n += 4
			if d == "index" then
				un = a
			elseif d == "auriculaire" then
				quatre = a
			end
		end
		centre /= n
		local axe = rig.axes["majeur1" .. c]
		if axe:Dot(un - quatre) < 0 then
			axe = -axe
		end
		local long = Vector3.zero
		for _, d in { "index", "majeur", "annulaire", "auriculaire" } do
			long += rig.fins[d .. "1" .. c] - base
		end
		long = Maths.unite(long - axe * long:Dot(axe), Vector3.new(0, -1, 0))
		p = CFrame.fromMatrix(centre, long, axe)
		prises[cle] = p
	end
	return self.monde[i] * self.s.aligne[i] * (p.Rotation + p.Position * self.taille)
end
-- Extrémités de la capsule d'un os, dans le monde.
-- Ses deux yeux : leur place à l'écran, ou rien si ce modèle n'a pas d'yeux connus.
function Corps.yeux(self: any): (Vector3?, Vector3?)
	local rig = Rigs[self.modele]
	local f = rig and rig.fins
	if not f or not f.oeilG or not f.oeilD then
		return nil, nil
	end
	local tete, repos = self:os("tete") :: CFrame, rig.repos.tete
	return tete * ((f.oeilG - repos) * self.taille), tete * ((f.oeilD - repos) * self.taille)
end
function Corps.capsule(self: any, i: number): (Vector3, Vector3, number)
	return Squelette.capsule(self.s, self.monde, i)
end

local ZONES: { [string]: string } = { jambeG = "genouG", jambeD = "genouD", brasG = "coudeG", brasD = "coudeD", corps = "colonne" }
function Corps.point(self: any, zone: string): Vector3
	if zone == "nuque" then
		return self:os("cou") * self.s.nuque
	elseif zone == "yeux" then
		return self:os("tete") * self.s.oeil
	end
	return self:os(ZONES[zone]).Position
end
function Corps.main(self: any, cote: string): Vector3
	return self:os("poignet" .. cote) * Vector3.new(0, -self.s.longueurs.main * 0.75, -self.taille * 0.02)
end

-- Rayon contre le corps, avec une marge. Renvoie la distance, l'os et le point dans le repère de l'os.
function Corps.viser(self: any, origine: Vector3, dir: Vector3, portee: number, marge: number): (number?, number?, Vector3?)
	local centre = self.racine.Position + Vector3.new(0, self.taille * 0.5, 0)
	local u = math.clamp((centre - origine):Dot(dir), 0, portee)
	if (origine + dir * u - centre).Magnitude > self.taille * 0.75 + marge then
		return nil
	end
	local mieux, mos, mp = math.huge, nil, nil
	for i = 1, #self.monde do
		local a, b, r = self:capsule(i)
		-- Points les plus proches entre le rayon et la capsule.
		local ab = b - a
		local w = origine - a
		local bb, bd = ab:Dot(ab), ab:Dot(dir)
		local d, e = dir:Dot(w), ab:Dot(w)
		local denom = bb - bd * bd
		local s = if denom > 1e-4 then math.clamp((e - bd * d) / denom, 0, 1) else 0
		local q = a + ab * s
		local t = math.max(0, (q - origine):Dot(dir))
		local ecart = (origine + dir * t - q).Magnitude
		if ecart < r + marge and t < portee and t < mieux then
			local surface = q + Maths.unite(origine - q) * r * 0.9
			mieux, mos, mp = t, i, self.monde[i]:PointToObjectSpace(surface)
		end
	end
	if mos then
		return mieux, mos, mp
	end
	return nil
end

-- Une boule touche-t-elle le corps ? Renvoie la direction de sortie et la profondeur.
function Corps.toucher(self: any, p: Vector3, rayon: number): (Vector3?, number)
	local rel = p - self.racine.Position
	if rel.X * rel.X + rel.Z * rel.Z > (self.taille * 0.6 + rayon) ^ 2 or rel.Y > self.taille * 1.15 or rel.Y < -self.taille * 0.2 then
		return nil, 0
	end
	local n, prof = nil, 0
	for i = 1, #self.monde do
		local a, b, r = self:capsule(i)
		local d, q = Maths.distanceSegment(p, a, b)
		local e = r * 0.92 + rayon - d
		if e > prof then
			prof = e
			n = Maths.unite(p - q, Vector3.new(0, 1, 0))
		end
	end
	return n, prof
end

return Corps

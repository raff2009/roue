--!strict
-- Un corps de titan à l'écran : squelette, animation, modèle 3D et capsules pour les coups et les câbles.
-- Sert aux titans du serveur comme aux joueurs transformés.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Rigs = require(Vertige.Commun.Rigs) :: any
local Squelette = require(Vertige.Commun.Squelette)
local Animateur = require(Vertige.Commun.Animateur)
local Maths = require(Vertige.Commun.Maths)
local CT = require(Vertige.Config.Titans)
local Modeles = require(script.Parent.Modeles)
local Effets = require(script.Parent.Effets)
local Corps = {}
Corps.__index = Corps

-- Un os porte souvent plusieurs fils : le bassin continue vers la colonne, le buste vers le cou.
local SUITE: { [string]: string } = { bassin = "colonne", buste = "cou" }
local squelettes: { [string]: any } = {}
local postures: { [string]: { [string]: CFrame } } = {}
function Corps.posture(modele: string): { [string]: CFrame }
	local p: any = postures[modele]
	if not p then
		p = {}
		for nom, a in CT.Modeles[modele].posture do
			p[nom] = CFrame.Angles(math.rad(a.X), math.rad(a.Y), math.rad(a.Z))
		end
		postures[modele] = p
	end
	return p
end

function Corps.nouveau(modele: string, taille: number, graine: number, racine: CFrame): any
	local cle = modele .. taille
	local s = squelettes[cle]
	if not s then
		s = Squelette.creer(taille, Rigs[modele])
		-- Bout de chaque capsule : l'os suivant, ou l'extrémité mesurée.
		local bouts: { any } = {}
		for i, o in s.os do
			local fils: number? = nil
			local suite = SUITE[o.nom]
			for k, e in s.os do
				if e.parent == i and (suite == nil or e.nom == suite) then
					fils = k
					break
				end
			end
			bouts[i] = fils or (s.bouts[o.nom] or Vector3.new(0, if o.nom == "tete" then taille * 0.04 else -taille * 0.015, 0))
		end
		s.capsules = bouts
		squelettes[cle] = s
	end
	local self = setmetatable({}, Corps) :: any
	self.modele, self.taille, self.s = modele, taille, s
	self.anim = Animateur.nouveau(s, graine)
	self.racine = racine
	self.monde = nil
	self.v = nil
	self.detruit = false
	self.pas = 0
	self.opacite = 1
	self.surPas = nil :: ((Vector3) -> ())?
	-- Position de départ tout de suite connue, même avant la première image.
	self.monde = Squelette.resoudre(s, racine, {}, {})
	task.spawn(function()
		local v = Modeles.creer(modele, taille)
		if self.detruit then
			v.modele:Destroy()
			return
		end
		self.v = v
		Modeles.poser(v, s, self.racine, self.monde)
		if self.opacite < 1 then
			Modeles.transparence(v, 1 - self.opacite)
		end
		if self.teinte then
			Modeles.teinter(v, self.teinte)
		end
		v.modele.Parent = Effets.dossier
	end)
	return self
end

function Corps.avancer(self: any, dt: number, racine: CFrame, vitesse: Vector3, o: { sol: ((Vector3) -> number)?, cible: Vector3?, rythme: number?, visee: number? })
	self.racine = racine
	self.vitesse = vitesse
	self.monde = self.anim:avancer(dt, { racine = racine, vitesse = vitesse, sol = o.sol, cible = o.cible, rythme = o.rythme, visee = o.visee, posture = Corps.posture(self.modele) })
	if self.v then
		Modeles.poser(self.v, self.s, racine, self.monde)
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
function Corps.teinter(self: any, c: Color3)
	self.teinte = c
	if self.v then
		Modeles.teinter(self.v, c)
	end
end

function Corps.detruire(self: any)
	self.detruit = true
	if self.v then
		self.v.modele:Destroy()
		self.v = nil
	end
end

function Corps.os(self: any, nom: string): CFrame
	return self.monde[self.s.index[nom]]
end

-- Extrémités de la capsule d'un os, dans le monde.
function Corps.capsule(self: any, i: number): (Vector3, Vector3, number)
	local a = self.monde[i]
	local b = self.s.capsules[i]
	return a.Position, if type(b) == "number" then self.monde[b].Position else a * b, self.s.rayons[i]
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

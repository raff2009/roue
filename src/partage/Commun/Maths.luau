--!strict
-- Petits outils de calcul. Tous les lissages donnent le même résultat à 30 ou 144 images par seconde.
local Maths = {}

-- Part du chemin à faire pendant dt, pour un lissage indépendant du nombre d'images.
function Maths.lissage(vitesse: number, dt: number): number
	return 1 - math.exp(-vitesse * dt)
end

function Maths.versNombre(a: number, b: number, vitesse: number, dt: number): number
	return a + (b - a) * (1 - math.exp(-vitesse * dt))
end

function Maths.borne01(x: number): number
	return if x < 0 then 0 elseif x > 1 then 1 else x
end

function Maths.plage(x: number, a: number, b: number): number
	if a == b then
		return if x >= b then 1 else 0
	end
	return Maths.borne01((x - a) / (b - a))
end

-- Départ et arrivée en douceur.
function Maths.doux(t: number): number
	t = Maths.borne01(t)
	return t * t * (3 - 2 * t)
end

function Maths.accelere(t: number): number
	t = Maths.borne01(t)
	return t * t * t
end

function Maths.freine(t: number): number
	t = 1 - Maths.borne01(t)
	return 1 - t * t * t
end

-- Dépasse un peu l'arrivée puis revient : donne de la vie à un geste.
function Maths.elastique(t: number): number
	t = Maths.borne01(t) - 1
	return 1 + 2.4 * t * t * t + 1.4 * t * t
end

function Maths.ecartAngle(a: number, b: number): number
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

function Maths.versAngle(a: number, b: number, vitesseMax: number, dt: number): number
	local e = Maths.ecartAngle(a, b)
	return a + math.clamp(e, -vitesseMax * dt, vitesseMax * dt)
end

-- Lacet d'une direction. Un corps de lacet 0 regarde vers -Z, comme dans Roblox.
function Maths.lacet(d: Vector3): number
	return math.atan2(-d.X, -d.Z)
end

function Maths.plat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Maths.unite(v: Vector3, defaut: Vector3?): Vector3
	local m = v.Magnitude
	if m < 1e-5 then
		return defaut or Vector3.new(0, 0, -1)
	end
	return v / m
end

function Maths.fini(v: Vector3): boolean
	local s = v.X + v.Y + v.Z
	return s == s and math.abs(s) < 1e7
end

-- Point du segment a-b le plus proche de p, et distance.
function Maths.distanceSegment(p: Vector3, a: Vector3, b: Vector3): (number, Vector3)
	local ab = b - a
	local l2 = ab:Dot(ab)
	local t = if l2 < 1e-8 then 0 else math.clamp((p - a):Dot(ab) / l2, 0, 1)
	local q = a + ab * t
	return (p - q).Magnitude, q
end

-- Distance entre deux segments (balayage d'une main contre un corps).
function Maths.distanceSegments(a1: Vector3, b1: Vector3, a2: Vector3, b2: Vector3): number
	local meilleur = math.huge
	for i = 0, 6 do
		local d = Maths.distanceSegment(a1:Lerp(b1, i / 6), a2, b2)
		if d < meilleur then
			meilleur = d
		end
	end
	return meilleur
end

-- Ressort amorti exact : même mouvement quel que soit dt.
export type Ressort = { valeur: any, vitesse: any, frequence: number }

function Maths.ressort(valeur: any, frequence: number): Ressort
	return { valeur = valeur, vitesse = valeur * 0, frequence = frequence }
end

function Maths.avancerRessort(r: Ressort, cible: any, dt: number): any
	local w = r.frequence * 2 * math.pi
	local e = math.exp(-w * dt)
	local x = r.valeur - cible
	local c = r.vitesse + x * w
	r.valeur = cible + (x + c * dt) * e
	r.vitesse = (r.vitesse - c * (w * dt)) * e
	return r.valeur
end

-- Angle entre deux orientations, en radians.
function Maths.angle(a: CFrame, b: CFrame): number
	local d = a.Rotation:Inverse() * b.Rotation
	return math.acos(math.clamp((d.RightVector.X + d.UpVector.Y - d.LookVector.Z - 1) / 2, -1, 1))
end
-- Ressort qui rebondit un peu (chaînes, poignets, tête).
function Maths.avancerSouple(r: Ressort, cible: any, dt: number, amorti: number): any
	local w = r.frequence * 2 * math.pi
	local z = math.clamp(amorti, 0.05, 0.98)
	local wd = w * math.sqrt(1 - z * z)
	local e = math.exp(-z * w * dt)
	local c, s = math.cos(wd * dt), math.sin(wd * dt)
	local x = r.valeur - cible
	local b = (r.vitesse + x * (z * w)) / wd
	r.valeur = cible + (x * c + b * s) * e
	r.vitesse = ((b * wd - x * (z * w)) * c - (x * wd + b * (z * w)) * s) * e
	return r.valeur
end

-- Hasard à graine : la même graine donne toujours la même map.
export type Hasard = { etat: number }

function Maths.hasard(graine: number): Hasard
	return { etat = (graine * 2654435761) % 4294967296 }
end

function Maths.tirer(h: Hasard, a: number?, b: number?): number
	h.etat = (h.etat * 1664525 + 1013904223) % 4294967296
	local u = (h.etat // 256) / 16777216
	if a and b then
		return a + (b - a) * u
	end
	return u
end

function Maths.tirerEntier(h: Hasard, a: number, b: number): number
	return math.min(b, math.floor(Maths.tirer(h, a, b + 1)))
end

function Maths.choisir<T>(h: Hasard, liste: { T }): T
	return liste[Maths.tirerEntier(h, 1, #liste)]
end

-- Relief doux et répétable, sans dépendre d'un tirage : sert au sol des maps.
function Maths.onde(x: number, z: number, taille: number, graine: number): number
	local a, b = x / taille, z / taille
	return (
		math.sin(a * 1.7 + graine)
		+ math.sin(b * 1.9 - graine * 1.3)
		+ math.sin((a + b) * 1.3 + graine * 0.7)
		+ math.sin((a - b) * 2.3 + graine * 2.1) * 0.6
	) / 3.6
end

return Maths

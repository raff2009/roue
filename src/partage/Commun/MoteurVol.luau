--!strict
-- Le cœur du vol, en calcul pur : aucune instance Roblox ici, donc testable et identique partout.
-- Un câble accroché tire tout de suite. Un seul câble : le corps file en arc autour du point.
-- Deux câbles : il est propulsé tout droit, entre les deux points. Le gaz s'ajoute par-dessus.
local Mur = require(script.Parent.Mur)
local MoteurVol = {}

export type Cable = { accroche: boolean, point: Vector3, longueur: number, vitessePoint: Vector3?, age: number, cote: number, fini: boolean,
	normale: Vector3?, -- le mur où le grappin est planté ; rien pour un titan
}
export type Etat = {
	position: Vector3, vitesse: Vector3, gaz: number,
	gauche: Cable, droite: Cable,
	bonus: number, -- secondes restantes du bonus de vitesse
	mur: number, -- secondes restantes de course sur un mur
	normaleMur: Vector3?,
	economie: number, -- multiplicateur du gaz dépensé (moins de 1 quand la mission a beaucoup de titans)
	libre: number, -- secondes passées en l'air sans câble ni gaz
	plane: number, -- secondes restantes à flotter après le grand saut
	limite: number?, -- distance du centre où se trouve le mur invisible
	tension: number, -- 0 à 1 : à quel point les câbles tirent, pour les poses et la caméra
}
export type Entrees = { direction: Vector3, regard: Vector3, gaz: boolean }

local ZERO = Vector3.new(0, 0, 0)
local HAUT = Vector3.new(0, 1, 0)

function MoteurVol.nouvelEtat(position: Vector3, gaz: number): Etat
	return {
		position = position, vitesse = ZERO, gaz = gaz,
		gauche = { accroche = false, point = ZERO, longueur = 0, age = 0, cote = -1, fini = false },
		droite = { accroche = false, point = ZERO, longueur = 0, age = 0, cote = 1, fini = false },
		bonus = 0, mur = 0, normaleMur = nil, economie = 1, tension = 0, libre = 0, plane = 0,
	}
end

-- Combien coûte chaque action dans une mission de `total` titans.
function MoteurVol.economie(total: number?, C: any): number
	local n = if total and total > 0 then total else C.TitansInconnus
	return math.min(1, C.TitansReference / n)
end

function MoteurVol.depenser(etat: Etat, cout: number)
	etat.gaz = math.max(0, etat.gaz - cout * etat.economie)
end

function MoteurVol.accrocher(etat: Etat, cable: Cable, point: Vector3, C: any, normale: Vector3?)
	cable.accroche = true
	cable.normale = normale
	cable.fini = false
	cable.point = point
	cable.vitessePoint = nil
	cable.age = 0
	cable.longueur = math.max(C.LongueurMin, (etat.position - point).Magnitude)
end

-- Décroche et donne le bonus si on lâche dans la montée. Renvoie vrai si le bonus est gagné.
function MoteurVol.decrocher(etat: Etat, cable: Cable, C: any): boolean
	if not cable.accroche then
		return false
	end
	cable.accroche = false
	if etat.gauche.accroche or etat.droite.accroche then
		return false
	end
	local v = etat.vitesse.Magnitude
	if etat.vitesse.Y > C.MonteeMini and v > 60 then
		local nouvelle = math.min(v * (1 + C.BonusDecrochage), math.max(C.VitesseMaxBonus, v))
		etat.vitesse = etat.vitesse * (nouvelle / v)
		etat.bonus = C.DureeBonus
		return true
	end
	return false
end

-- Départ du boost : un coup sec, avec ou sans câble.
function MoteurVol.coupDeGaz(etat: Etat, direction: Vector3, regard: Vector3, C: any)
	local dir = MoteurVol.directionGaz(etat, direction, regard, C)
	local v = etat.vitesse
	-- Le coup de gaz donne moins quand on file déjà très vite dans ce sens.
	local deja = math.max(0, v:Dot(dir)) / C.VitesseMaxBonus
	etat.vitesse = v + dir * C.CoupDeGaz * math.clamp(1.25 - deja, 0.25, 1)
	MoteurVol.depenser(etat, C.GazCoup)
end

local function milieu(etat: Etat): Vector3?
	local G, D = etat.gauche, etat.droite
	if G.accroche and D.accroche then
		return (G.point + D.point) / 2
	elseif G.accroche then
		return G.point
	elseif D.accroche then
		return D.point
	end
	return nil
end

-- Où pousse le gaz : le regard, un peu le câble, et les touches Z, Q, S, D.
function MoteurVol.directionGaz(etat: Etat, direction: Vector3, regard: Vector3, C: any): Vector3
	local dir = regard
	if direction.Magnitude > 0.05 then
		dir = dir * 0.6 + direction * 0.8
	end
	local point = milieu(etat)
	if point then
		local vers = point - etat.position
		if vers.Magnitude > 1 then
			dir = dir.Unit * C.PartVisee + vers.Unit * (1 - C.PartVisee)
		end
	end
	dir += HAUT * 0.14
	return if dir.Magnitude > 1e-3 then dir.Unit else HAUT
end

-- Le câble comme limite de distance : il ne laisse pas s'éloigner, et garde toute la vitesse de côté.
local function corde(etat: Etat, cable: Cable, h: number, C: any)
	local rel = etat.position - cable.point
	local dist = rel.Magnitude
	if dist < 1e-3 then
		return
	end
	if cable.longueur > dist then
		cable.longueur = math.max(C.LongueurMin, dist, cable.longueur - C.Enrouleur * h)
	end
	if dist <= cable.longueur then
		return
	end
	local n = rel / dist
	local vp = cable.vitessePoint or ZERO
	local v = etat.vitesse - vp
	local sortie = v:Dot(n)
	local avant = v.Magnitude
	if sortie > 0 then
		local tangente = v - n * sortie
		local mt = tangente.Magnitude
		-- Virage propre : on garde toute la vitesse. Choc brutal : la part qui s'éloigne est perdue.
		if mt > 1e-3 and sortie < avant * 0.5 then
			tangente = tangente * (avant / mt)
		end
		v = tangente
	end
	local depasse = dist - cable.longueur
	etat.position = etat.position - n * math.min(depasse, math.max(60, avant) * h)
	etat.vitesse = v + vp
end

-- Un câble accélère jusqu'à sa vitesse, et tourne l'élan vers là où il tire, sans le freiner.
local function tirerVers(v: Vector3, dir: Vector3, force: number, max: number, guide: number): Vector3
	local m = v.Magnitude
	local dans = v:Dot(dir)
	local vite = if dans > 0 then math.max(dans, m * 0.95) else dans
	local acc = dir * (force * math.clamp((max - vite) / 40, 0, 1))
	if dans > 0 and m > 1 then
		acc += (dir * m - v) * guide
	end
	return acc
end

-- Traction d'un seul câble : on vise un peu à côté du point, donc on passe en arc autour de lui.
local function tirerUn(etat: Etat, cable: Cable, e: Entrees, C: any, force: number): Vector3
	local vers = cable.point - etat.position
	local dist = vers.Magnitude
	if dist < 1e-2 then
		return ZERO
	end
	local dir = vers / dist
	local plat = Vector3.new(dir.X, 0, dir.Z)
	-- Le câble gauche laisse le point à gauche, le câble droit à droite.
	-- Autour d'un titan, on passe large ; vers le décor, on va droit au point visé.
	local cote = if plat.Magnitude > 0.05 then plat.Unit:Cross(HAUT) else ZERO
	local arc = if cable.normale then C.DecalageDirect else C.DecalageArc
	local ecart = math.min(arc / dist, 0.7) * -cable.cote
	local vise = dir + cote * ecart + HAUT * math.min(6 / dist, 0.25)
	vise = vise.Unit
	local v = etat.vitesse - (cable.vitessePoint or ZERO)
	local vitesse = v.Magnitude
	-- Près du point : la traction devient un virage, on garde l'élan et on tourne autour.
	local loin = math.clamp((dist - arc) / 30, 0, 1)
	local acc = tirerVers(v, vise, force, C.VitesseTraction, (if cable.normale then C.GuidageDirect else C.Guidage) * force / C.Traction) * loin
	if loin < 1 and vitesse > 1 then
		local tangente = v - dir * v:Dot(dir)
		if tangente.Magnitude > 1 then
			acc += tangente.Unit * (force * 0.6 * (1 - loin) * math.clamp((C.VitesseArc - vitesse) / 30, 0, 1))
		else
			acc += (cote * -cable.cote + e.regard * 0.5) * force * 0.4 * (1 - loin)
		end
	end
	return acc
end

-- En arrivant sur le mur visé, l'élan tourne le long du mur, vers le haut et vers le regard : ni choc, ni blocage.
local function longer(etat: Etat, cable: Cable, v: Vector3, e: Entrees, h: number, C: any): Vector3
	local n = cable.normale
	if not n or math.abs(n.Y) > 0.6 then
		return v
	end
	local rel = etat.position - cable.point
	local d = rel:Dot(n)
	local vn = v:Dot(n)
	if d < 0 or vn >= 0 or (rel - n * d).Magnitude > 70 then
		return v
	end
	local permis = math.max(6, d * C.FreinMur)
	if -vn <= permis then
		return v
	end
	local m = v.Magnitude
	local long = v - n * vn
	local vise = e.regard + e.direction + HAUT * 0.7
	vise -= n * vise:Dot(n)
	vise = if vise.Magnitude > 0.05 then vise.Unit else HAUT
	long = long + vise * m * math.min(1, h * 7)
	return long.Unit * math.sqrt(math.max(0, m * m - permis * permis)) - n * permis
end

local function pas(etat: Etat, e: Entrees, h: number, C: any)
	local G, D = etat.gauche, etat.droite
	local accroche = G.accroche or D.accroche
	local pousse = e.gaz and etat.gaz > 0
	local gravite = C.Gravite
	local faible = if etat.gaz <= 0 then C.SansGaz else 1
	local acc = ZERO

	if accroche then
		local age = math.max(if G.accroche then G.age else 0, if D.accroche then D.age else 0)
		local u = math.clamp(age / C.Montee, 0, 1)
		local rampe = u * u * (3 - 2 * u) -- accélération rapide mais progressive
		local force = C.Traction * rampe * faible
		gravite *= 1 - C.Allegement * rampe * faible
		if G.accroche and D.accroche then
			local a, b = G.point - etat.position, D.point - etat.position
			local dir = ZERO
			if a.Magnitude > 1 then
				dir += a.Unit
			end
			if b.Magnitude > 1 then
				dir += b.Unit
			end
			if dir.Magnitude > 0.25 then
				-- Entre les deux points : presque tout droit, un peu vers le haut et vers le regard.
				-- Les deux grappins au même endroit : droit dessus.
				local serre = math.clamp((G.point - D.point).Magnitude / 60, 0, 1)
				dir = (dir.Unit + e.regard * (0.05 + 0.3 * serre) + HAUT * 0.06).Unit
				acc += tirerVers(etat.vitesse, dir, force * C.ForceDouble, C.VitesseDouble, C.Guidage * 1.6 * rampe * faible)
			end
		else
			acc += tirerUn(etat, if G.accroche then G else D, e, C, force)
		end
		etat.tension = etat.tension + (rampe - etat.tension) * math.min(1, h * 12)
	else
		etat.tension = etat.tension * math.exp(-6 * h)
	end
	if etat.mur > 0 and etat.normaleMur then
		-- Course sur le mur : presque plus de gravité, on reste collé à la paroi.
		gravite *= 0.12
		etat.mur -= h
		local n = etat.normaleMur
		local vn = etat.vitesse:Dot(n)
		if vn < 0 then
			etat.vitesse = etat.vitesse - n * vn
		end
		if etat.mur <= 0 then
			etat.normaleMur = nil
		end
	end
	if etat.plane > 0 then
		-- Après le grand saut : arrivé en haut, on flotte un moment avant de retomber.
		if accroche or pousse then
			etat.plane = 0
		elseif etat.vitesse.Y < C.PlaneVitesse then
			etat.plane -= h
			gravite *= C.PlaneGravite + (1 - C.PlaneGravite) * math.clamp(1 - etat.plane / 0.5, 0, 1)
		end
	end
	acc -= HAUT * gravite

	-- Z et S en l'air : monter et descendre. Sans câble ni gaz, on ne monte que le temps de l'élan.
	etat.libre = if accroche or pousse then 0 else etat.libre + h
	local y = e.direction.Y
	if y > 0.05 then
		local reste = math.clamp(1 - (etat.libre - C.MonteeLibre) / 0.5, C.Planer, 1)
		local place = if etat.vitesse.Y < 0 then 1 else math.clamp((C.VitesseMonteeAir - etat.vitesse.Y) / 30, 0, 1)
		acc += HAUT * (y * C.MonteeAir * reste * place)
	elseif y < -0.05 then
		acc += HAUT * (y * C.DescenteAir * math.clamp((etat.vitesse.Y + C.VitesseDescenteAir) / 40, 0, 1))
	end
	if math.abs(e.direction.X) + math.abs(e.direction.Z) > 0.05 then
		acc += Vector3.new(e.direction.X, 0, e.direction.Z) * C.ControleAir
		-- Les touches tournent aussi l'élan : on vire sans perdre de vitesse.
		local v = etat.vitesse
		local plat = Vector3.new(v.X, 0, v.Z)
		local m = plat.Magnitude
		if m > 25 then
			local u = plat / m
			local croix = u.X * e.direction.Z - u.Z * e.direction.X
			local a = math.clamp(croix, -1, 1) * C.Virage * h
			local c, s = math.cos(a), math.sin(a)
			etat.vitesse = Vector3.new(v.X * c - v.Z * s, v.Y, v.X * s + v.Z * c)
		end
	end

	if pousse then
		acc += MoteurVol.directionGaz(etat, e.direction, e.regard, C) * C.Poussee
		etat.gaz = math.max(0, etat.gaz - C.GazPoussee * etat.economie * h)
	end

	local v = etat.vitesse + acc * h
	v = v * math.exp(-C.Trainee * h)

	-- Plafond doux : près de la limite, on ralentit au lieu de buter.
	local plafond = if etat.bonus > 0 or pousse then C.VitesseMaxBonus else C.VitesseMax
	local m = v.Magnitude
	if m > plafond then
		v = v * ((plafond + (m - plafond) * math.exp(-16 * h)) / m)
	end
	etat.bonus = math.max(0, etat.bonus - h)
	for _, c in { G, D } do
		if c.accroche then
			v = longer(etat, c, v, e, h, C)
		end
	end
	etat.vitesse = v
	etat.position += v * h

	local deux = G.accroche and D.accroche
	for _, c in { G, D } do
		if c.accroche then
			c.age += h
			if c.vitessePoint then
				c.point += c.vitessePoint * h
			end
			local vers = c.point - etat.position
			local dist = vers.Magnitude
			if deux then
				-- On a dépassé les points : les grappins se décrochent, l'élan reste.
				if c.age > 0.12 and etat.vitesse.Magnitude > 40 and vers:Dot(etat.vitesse) < 0 then
					c.fini = true
				end
			else
				corde(etat, c, h, C)
				-- Le point visé du décor est atteint ou dépassé : on lâche, l'élan reste.
				if c.normale and c.age > 0.12 and dist < C.DistanceArrivee + 6 + etat.vitesse.Magnitude * 0.06 and (vers:Dot(etat.vitesse) < 0 or dist < C.DistanceArrivee) then
					c.fini = true
				elseif dist < C.DistanceArrivee and etat.vitesse.Magnitude < C.VitesseArc * 0.6 and c.age > 0.25 then
					c.fini = true
				end
			end
		end
	end
	-- Le mur invisible au bout de la map : on ralentit, puis on glisse le long.
	if etat.limite then
		etat.vitesse = Mur.vitesse(etat.limite, etat.position, etat.vitesse)
		etat.position = (Mur.point(etat.limite, etat.position))
	end
end

-- Avance le vol de dt secondes. La même durée totale donne la même trajectoire à 30, 60 ou 144 images.
function MoteurVol.avancer(etat: Etat, e: Entrees, dt: number, C: any)
	local n = math.max(1, math.ceil(dt * C.TauxCalcul - 1e-6))
	local h = dt / n
	for _ = 1, n do
		pas(etat, e, h, C)
	end
end

-- Saut arrière : s'ajoute à l'élan, ne le remet jamais à zéro.
function MoteurVol.bond(etat: Etat, regard: Vector3, C: any)
	local arriere = Vector3.new(-regard.X, 0, -regard.Z)
	arriere = if arriere.Magnitude > 1e-3 then arriere.Unit else Vector3.new(0, 0, 1)
	local v = etat.vitesse
	local deja = v:Dot(arriere)
	etat.vitesse = v + arriere * math.max(20, C.BondArriere - math.max(deja, 0)) + HAUT * math.max(0, C.BondHaut - math.max(v.Y, 0))
	etat.plane = C.PlaneDuree
end

function MoteurVol.doubleSaut(etat: Etat, direction: Vector3, C: any)
	local v = etat.vitesse
	etat.vitesse = Vector3.new(v.X, math.max(v.Y, 0) * 0.15 + C.DoubleSaut, v.Z) + direction * C.DoubleSautAvant
	etat.plane = 0
end

-- Arrivée sur un mur à faible angle : on garde sa vitesse le long de la paroi.
function MoteurVol.toucherMur(etat: Etat, normale: Vector3, C: any): boolean
	local v = etat.vitesse
	local m = v.Magnitude
	if m < C.CourseMurVitesse or math.abs(normale.Y) > 0.5 then
		return false
	end
	local face = -v:Dot(normale) / m
	if face <= 0 or face > math.sin(math.rad(C.CourseMurAngle)) then
		return false
	end
	local le = v - normale * v:Dot(normale)
	if le.Magnitude < 1 then
		return false
	end
	etat.vitesse = le.Unit * m
	etat.normaleMur = normale
	if etat.mur <= 0 then
		etat.mur = C.CourseMurDuree
	end
	return true
end

return MoteurVol

--!strict
-- Le cœur du vol, en calcul pur : aucune instance Roblox ici, donc testable et identique partout.
-- Le câble est une corde : tendu, il annule seulement la vitesse qui éloigne de l'accroche
-- et garde toute la vitesse de côté. C'est ce qui crée le balancier.
local MoteurVol = {}

export type Cable = { accroche: boolean, point: Vector3, longueur: number, vitessePoint: Vector3? }
export type Etat = {
	position: Vector3, vitesse: Vector3, gaz: number,
	gauche: Cable, droite: Cable,
	bonus: number, -- secondes restantes du bonus de vitesse
	mur: number, -- secondes restantes de course sur un mur
	normaleMur: Vector3?,
}
export type Entrees = { direction: Vector3, regard: Vector3, gaz: boolean }

local ZERO = Vector3.new(0, 0, 0)
local HAUT = Vector3.new(0, 1, 0)

function MoteurVol.nouvelEtat(position: Vector3, gaz: number): Etat
	return {
		position = position, vitesse = ZERO, gaz = gaz,
		gauche = { accroche = false, point = ZERO, longueur = 0 },
		droite = { accroche = false, point = ZERO, longueur = 0 },
		bonus = 0, mur = 0, normaleMur = nil,
	}
end

function MoteurVol.accrocher(etat: Etat, cable: Cable, point: Vector3, C: any)
	cable.accroche = true
	cable.point = point
	cable.vitessePoint = nil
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

local function corde(etat: Etat, cable: Cable, vitesseTreuil: number, h: number, C: any)
	local rel = etat.position - cable.point
	local dist = rel.Magnitude
	if dist < 1e-3 then
		return
	end
	if vitesseTreuil > 0 then
		cable.longueur = math.max(C.LongueurMin, math.min(cable.longueur, dist + 1) - vitesseTreuil * h)
	elseif cable.longueur > dist then
		-- Le tambour avale le mou : le câble reste prêt, sans tirer.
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
		-- Tension progressive : on garde toute la vitesse. Choc brutal : la part qui s'éloigne est perdue.
		if mt > 1e-3 and sortie < avant * 0.35 then
			tangente = tangente * (avant / mt)
		end
		v = tangente
	end
	-- Le câble ramène doucement sur sa longueur, sans à-coup.
	local depasse = dist - cable.longueur
	local rappel = math.min(depasse * 12, math.max(vitesseTreuil, 60))
	local rentree = -v:Dot(n)
	if rentree < rappel then
		if vitesseTreuil > 0 then
			v = v - n * (rappel - rentree)
		else
			etat.position = etat.position - n * math.min(depasse, rappel * h)
		end
	end
	etat.vitesse = v + vp
end

local function pas(etat: Etat, e: Entrees, h: number, C: any)
	local acc = Vector3.new(0, -C.Gravite, 0)
	local G, D = etat.gauche, etat.droite
	local accroche = G.accroche or D.accroche
	local pousse = e.gaz and accroche and etat.gaz > 0

	if etat.mur > 0 and etat.normaleMur then
		-- Course sur le mur : presque plus de gravité, on reste collé à la paroi.
		acc = acc * 0.12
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

	if e.direction.Magnitude > 0.05 then
		acc += e.direction * C.ControleAir
	end

	if pousse then
		local point = if G.accroche and D.accroche then (G.point + D.point) / 2 elseif G.accroche then G.point else D.point
		local vers = point - etat.position
		if vers.Magnitude > 1 then
			local dir = vers.Unit * (1 - C.PartVisee) + e.regard * C.PartVisee
			acc += dir.Unit * C.Poussee
		end
		etat.gaz = math.max(0, etat.gaz - C.GazPoussee * h)
	end

	local v = etat.vitesse + acc * h
	v = v * math.exp(-C.Trainee * h)

	-- Plafond doux : près de la limite, on ralentit au lieu de buter.
	local plafond = if etat.bonus > 0 then C.VitesseMaxBonus else C.VitesseMax
	local m = v.Magnitude
	if m > plafond then
		v = v * ((plafond + (m - plafond) * math.exp(-24 * h)) / m)
	end
	etat.bonus = math.max(0, etat.bonus - h)
	etat.vitesse = v
	etat.position += v * h

	local treuil = if pousse then C.Treuil else 0
	if G.accroche then
		if G.vitessePoint then
			G.point += G.vitessePoint * h
		end
		corde(etat, G, treuil, h, C)
	end
	if D.accroche then
		if D.vitessePoint then
			D.point += D.vitessePoint * h
		end
		corde(etat, D, treuil, h, C)
	end
	-- Bord de la map : la Brume ramène vers le centre, sans mur invisible.
	local plat = Vector3.new(etat.position.X, 0, etat.position.Z)
	local dehors = plat.Magnitude - C.LimiteBord
	if dehors > 0 then
		etat.vitesse -= plat.Unit * (dehors * C.ForceBord * h)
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

-- Bond en arrière : s'ajoute à l'élan, ne le remet jamais à zéro.
function MoteurVol.bond(etat: Etat, regard: Vector3, C: any)
	local arriere = Vector3.new(-regard.X, 0, -regard.Z)
	arriere = if arriere.Magnitude > 1e-3 then arriere.Unit else Vector3.new(0, 0, 1)
	local v = etat.vitesse
	local deja = v:Dot(arriere)
	etat.vitesse = v + arriere * math.max(20, C.BondArriere - math.max(deja, 0)) + HAUT * math.max(0, C.BondHaut - math.max(v.Y, 0))
end

function MoteurVol.doubleSaut(etat: Etat, direction: Vector3, C: any)
	local v = etat.vitesse
	etat.vitesse = Vector3.new(v.X, math.max(v.Y, 0) * 0.35 + C.DoubleSaut, v.Z) + direction * C.DoubleSautAvant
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

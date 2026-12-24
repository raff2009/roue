--!strict
-- Déviant : imprévisible. Il reçoit un comportement au hasard, et en change parfois en plein combat.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local CE = require(Vertige.Config.Ennemis)
local Maths = require(Vertige.Commun.Maths)
local Serveur = script.Parent.Parent
local Titans = require(Serveur.Titans)
local Etat = require(Serveur.Etat)
local Navigation = require(Serveur.Navigation)
local Commun = require(script.Parent.Commun)
local T = CE.Types.deviant
local h = Commun.h
local V = Vector3.new
local Deviant = {}

-- Vitesse entre courseMin et courseMax, ramenée à sa taille.
local function allure(t: any, part: number): number
	return (T.courseMin + (T.courseMax - T.courseMin) * part) * t.course / T.course
end

local function changer(t: any, nom: string?)
	local choix = nom
	while not choix or choix == t.comportement do
		choix = Maths.choisir(h, T.comportements)
	end
	t.comportement = choix
	t.changeA = os.clock() + Maths.tirer(h, T.change[1], T.change[2])
	t.phase, t.fuite = nil, nil
	Titans.styler(t, if choix == "bizarre" then (if Maths.tirer(h) < 0.5 then "deviant_bras" else "deviant_penche") else Maths.choisir(h, T.allures))
end
Deviant.changer = changer

function Deviant.creer(t: any)
	changer(t, Maths.choisir(h, T.comportements))
	t.sautA = os.clock() + Maths.tirer(h, 1, T.saut)
end

local CHASSES: { [string]: (t: any, dt: number) -> () } = {}

-- 1. Il ignore les joueurs et court vers un autre endroit.
function CHASSES.ignore(t: any, dt: number)
	if not t.fuite then
		local a = Maths.tirer(h, 0, math.pi * 2)
		t.fuite = Navigation.pointLibre(t.pos + V(math.cos(a), 0, math.sin(a)) * Maths.tirer(h, 150, 320), t.couche)
	end
	if Commun.aller(t, t.fuite, allure(t, 0.65), dt) then
		t.fuite, t.immobile = nil, 0
	end
end

-- 2. Il s'arrête net, fixe sa proie, puis fonce.
function CHASSES.fige(t: any, dt: number)
	local maintenant = os.clock()
	local f = t.phase
	if not f then
		t.phase = { fin = maintenant + Maths.tirer(h, 1.2, 2.2), fonce = false }
		Titans.montrer(t, if Maths.tirer(h) < 0.5 then "pencher" else "fixer", t.phase.fin - maintenant, 0.8)
	elseif maintenant < f.fin then
		if f.fonce then
			Commun.chasser(t, dt, allure(t, 1))
		else
			t.vitesse = 0
		end
	elseif f.fonce then
		t.phase = nil
	else
		t.phase = { fin = maintenant + Maths.tirer(h, 3.5, 6), fonce = true }
	end
end

-- 3. Il saute très haut et retombe sur les toits.
function CHASSES.sauteur(t: any, dt: number)
	local maintenant = os.clock()
	local p = (Etat.corps(t.cible))
	if maintenant > t.sautA and Maths.plat(p - t.pos).Magnitude < 260 then
		t.sautA = maintenant + T.saut * Maths.tirer(h, 0.6, 1.3)
		if Commun.monter(t, p, T.toit) then
			return
		end
		-- Pas de toit : il retombe tout près de sa proie.
		local v = Maths.plat(p - t.pos)
		if v.Magnitude > t.taille then
			Titans.bondir(t, Navigation.pointLibre(t.pos + v.Unit * math.min(v.Magnitude * 0.8, 60 + t.taille * 3), t.couche), nil)
			return
		end
	end
	Commun.chasser(t, dt, allure(t, 0.5))
end

-- 4. Il court avec une démarche bizarre, jamais à la même vitesse.
function CHASSES.bizarre(t: any, dt: number)
	local u = 0.5 + 0.5 * math.sin(os.clock() * 1.1 + t.id * 1.7)
	Commun.chasser(t, dt, allure(t, u))
end

-- 5. Il fait semblant de partir, puis se retourne d'un coup.
function CHASSES.feinte(t: any, dt: number)
	local maintenant = os.clock()
	local f = t.phase
	if not f then
		t.phase = { fin = maintenant + Maths.tirer(h, 1.8, 3.2), part = true }
	elseif maintenant > f.fin then
		if f.part then
			t.phase = { fin = maintenant + Maths.tirer(h, 4, 6.5), part = false }
			-- Volte-face : il se retourne en un éclair.
			t.lacet = Maths.versAngle(t.lacet, Maths.lacet(Maths.plat((Etat.corps(t.cible)) - t.pos)), 99, 1)
			Titans.montrer(t, "fixer", 0.35, 1.8)
		else
			t.phase = nil
		end
	elseif f.part then
		local v = Maths.plat(t.pos - (Etat.corps(t.cible)))
		Commun.aller(t, Navigation.pointLibre(t.pos + Maths.unite(v, V(0, 0, 1)) * 70, t.couche), allure(t, 0.05), dt)
	else
		Commun.chasser(t, dt, allure(t, 0.95))
	end
end

function Deviant.penser(t: any, dt: number)
	if os.clock() > t.changeA then
		changer(t)
	end
	Commun.penser(t, dt, CHASSES[t.comportement])
end
return Deviant

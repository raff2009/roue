--!strict
-- Le gardien : limite le nombre de messages et refuse les déplacements impossibles.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local General = require(Vertige.Config.General)
local MapConfig = require(Vertige.Config.MapConfig)
local Mur = require(Vertige.Commun.Mur)
local Carte = require(script.Parent.Carte)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Gardien = {}

type Seau = { jetons: number, instant: number }
local seaux: { [Player]: { [string]: Seau } } = {}
local LIMITES: { [string]: { number } } = { -- réserve, messages rendus par seconde
	Demande = { 14, 5 }, Action = { 44, 30 }, Cable = { 30, 20 }, Reglage = { 20, 10 },
}

function Gardien.permet(j: Player, canal: string, cout: number?): boolean
	local limites = LIMITES[canal]
	local s = seaux[j]
	if not s then
		s = {}
		seaux[j] = s
	end
	local t = os.clock()
	local b = s[canal]
	if not b then
		b = { jetons = limites[1], instant = t }
		s[canal] = b
	end
	b.jetons = math.min(limites[1], b.jetons + (t - b.instant) * limites[2])
	b.instant = t
	local c = cout or 1
	if b.jetons < c then
		return false
	end
	b.jetons -= c
	return true
end

function Gardien.nombre(x: any, min: number, max: number): number?
	if type(x) ~= "number" or x ~= x then
		return nil
	end
	return math.clamp(x, min, max)
end

function Gardien.vecteur(v: any): Vector3?
	if typeof(v) ~= "Vector3" or not Maths.fini(v) then
		return nil
	end
	return v
end

type Suivi = { position: Vector3, instant: number, exces: number, libreJusqua: number, vitesse: number }
local suivis: { [Player]: Suivi } = {}

-- Autorise un grand déplacement voulu par le serveur (apparition, éjection, prise).
function Gardien.libere(j: Player, duree: number)
	local s = suivis[j]
	if s then
		s.libreJusqua = math.max(s.libreJusqua, os.clock() + duree)
	else
		suivis[j] = { position = Vector3.zero, instant = os.clock(), exces = 0, libreJusqua = os.clock() + duree, vitesse = 0 }
	end
end

-- Vitesse du joueur mesurée par le serveur, sur le dernier demi-tour de seconde.
function Gardien.vitesse(j: Player): number
	local s = suivis[j]
	return if s then s.vitesse else 0
end

-- Le point sûr le plus proche si ce point est hors du monde ; rien si tout va bien.
function Gardien.secours(p: Vector3): Vector3?
	local map = Carte.actuelle
	if not map or not map.limite then
		return nil
	end
	local marge = MapConfig.Mur.Secours
	local q = p
	if not Maths.fini(p) then
		q = map.objectif or Vector3.zero
	elseif Mur.dehors(map.limite, p) > marge then
		q = (Mur.point(map.limite - 30, p))
	elseif p.Y > map.hauteur(p.X, p.Z) - marge then
		return nil
	end
	return Vector3.new(q.X, map.hauteur(q.X, q.Z) + 5, q.Z)
end

function Gardien.surveiller(j: Player, racine: BasePart)
	local t = os.clock()
	local s = suivis[j]
	if not s then
		suivis[j] = { position = racine.Position, instant = t, exces = 0, libreJusqua = t + 2, vitesse = 0 }
		return
	end
	local dt = t - s.instant
	if dt < 0.2 then
		return
	end
	-- Dehors malgré le mur invisible, ou passé sous la map : retour au point sûr le plus proche.
	local sur = Gardien.secours(racine.Position)
	if sur then
		s.exces, s.position, s.instant, s.libreJusqua = 0, sur, t, t + 1.5
		racine.CFrame = CFrame.new(sur) * racine.CFrame.Rotation
		racine.AssemblyLinearVelocity = Vector3.zero
		Reseau.Combat:FireClient(j, "correction", sur)
		return
	end
	local d = (racine.Position - s.position).Magnitude
	local v = d / dt
	s.vitesse = if t < s.libreJusqua then math.min(v, General.VitesseServeurMax) else v
	if v > General.VitesseServeurMax and t > s.libreJusqua then
		s.exces += 1
		if s.exces >= 3 then
			-- Trop loin, trop vite, plusieurs fois de suite : on ramène au dernier point sûr.
			s.exces = 0
			local retour = s.position
			s.libreJusqua = t + 1.5
			racine.CFrame = CFrame.new(retour) * racine.CFrame.Rotation
			racine.AssemblyLinearVelocity = Vector3.zero
			Reseau.Combat:FireClient(j, "correction", retour)
			s.instant = t
			return
		end
	else
		s.exces = math.max(0, s.exces - 0.25)
	end
	if s.exces == 0 or t < s.libreJusqua then
		s.position = racine.Position
		s.instant = t
	else
		s.position = s.position:Lerp(racine.Position, math.min(1, General.VitesseServeurMax * dt / math.max(d, 1)))
		s.instant = t
	end
end

function Gardien.demarrer()
	Players.PlayerRemoving:Connect(function(j)
		seaux[j] = nil
		suivis[j] = nil
	end)
end

return Gardien

--!strict
-- Titan Cuirassé : les lames rebondissent. Il faut casser deux articulations pour ouvrir sa nuque.
-- Sa charge traverse les maisons.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Raids).Cuirasse
local Combat = require(Vertige.Config.Combat)
local Maths = require(Vertige.Commun.Maths)
local Titans = require(script.Parent.Parent.Titans)
local Navigation = require(script.Parent.Parent.Navigation)
local Carte = require(script.Parent.Parent.Carte)
local Etat = require(script.Parent.Parent.Etat)
local Commun = require(script.Parent.Commun)
local ARTICULATIONS = { "jambeG", "jambeD", "brasG", "brasD" }

return function(): any
	local b = Commun.nouveau()
	local usure: { [string]: number } = { jambeG = 0, jambeD = 0, brasG = 0, brasD = 0 }
	local cassees = 0
	local ouverteJusqua = 0
	local prochaineCharge = os.clock() + 8
	local charge: any = nil

	local base = b.annuler
	function b.annuler()
		base()
		charge = nil
	end
	function b.surPhase(phase: number)
		b.vitesse = 1 + (phase - 1) * 0.12
	end
	-- Un gros choc (poing d'un joueur titan) casse directement une articulation.
	function b.briser(t: any)
		for _, z in ARTICULATIONS do
			if usure[z] < Combat.ResistanceArticulation then
				b.surCoup(t, z, Combat.ResistanceArticulation, nil)
				return
			end
		end
	end
	function b.surCoup(t: any, zone: string, degats: number, _e: any, lance: boolean?): (number, string, boolean)
		if lance and zone ~= "yeux" then
			-- Une lance fait sauter une plaque d'armure, où qu'elle explose.
			for _, z in ARTICULATIONS do
				if usure[z] < Combat.ResistanceArticulation and (zone == z or zone == "corps" or zone == "nuque") then
					zone, degats = z, math.max(degats, Combat.ResistanceArticulation * 0.55)
					break
				end
			end
		end
		local ouverte = os.clock() < ouverteJusqua
		if zone == "yeux" then
			return degats, "touche", false
		elseif zone == "nuque" then
			if ouverte then
				return degats * 1.7, "nuque", false
			end
			return 0, "rebond", true
		elseif zone == "corps" then
			return 0, "rebond", true
		end
		if ouverte or usure[zone] >= Combat.ResistanceArticulation then
			return 0, "rebond", true
		end
		usure[zone] += degats
		if usure[zone] >= Combat.ResistanceArticulation then
			cassees += 1
			Commun.signaler(t, "articulation", zone, cassees, C.articulations)
			if cassees >= C.articulations then
				ouverteJusqua = os.clock() + C.ouverture
				Commun.signaler(t, "ouvert", C.ouverture)
				Titans.agenouiller(t, C.ouverture * 0.6)
			else
				Titans.etourdir(t, 0.9)
			end
			-- Le coup ne compte plus comme une jambe tranchée : c'est l'armure qui cède.
			return 0, "articulation", false
		end
		return degats * 0.2, "fissure", false
	end
	function b.penser(t: any, dt: number)
		local maintenant = os.clock()
		if ouverteJusqua > 0 and maintenant > ouverteJusqua then
			ouverteJusqua = 0
			cassees = 0
			for z in usure do
				usure[z] = 0
			end
			Commun.signaler(t, "referme")
		end
		if charge then
			-- Charge : tête baissée, en ligne droite.
			local devant = Vector3.new(-math.sin(t.lacet), 0, -math.cos(t.lacet))
			if maintenant < charge.depart then
				if t.cible then
					Titans.tourner(t, Maths.plat((Etat.corps(t.cible)) - t.pos), dt, 1.6)
				end
				return
			end
			t.vitesse = Maths.versNombre(t.vitesse, C.vitesseCharge, 4, dt)
			if t.cible then
				Titans.tourner(t, Maths.plat((Etat.corps(t.cible)) - t.pos), dt, 0.22)
			end
			local p = t.pos + devant * t.vitesse * dt
			Carte.ecrouler(p + devant * t.taille * 0.15, t.taille * 0.2)
			Titans.zone(t, p + Vector3.new(0, t.taille * 0.35, 0) + devant * t.taille * 0.12, t.taille * 0.3, C.degatsCharge, charge.touches)
			local mur = Navigation.bouchee(p.X + devant.X * t.taille * 0.25, p.Z + devant.Z * t.taille * 0.25, 2)
			if mur or maintenant > charge.fin then
				charge = nil
				prochaineCharge = maintenant + C.delaiCharge / b.vitesse
				Commun.signaler(t, "choc")
				Titans.etourdir(t, if mur then 2.4 else 1)
				return
			end
			t.pos = Vector3.new(p.X, Maths.versNombre(t.pos.Y, Navigation.sol(p.X, p.Z), 8, dt), p.Z)
			return
		end
		if Commun.phases(b, t) then
			return
		end
		if t.cible and maintenant > prochaineCharge and maintenant > t.prochaine then
			local d = Maths.plat((Etat.corps(t.cible)) - t.pos).Magnitude
			if d > t.taille * 0.9 and d < 420 then
				charge = { depart = maintenant + 0.9, fin = maintenant + 0.9 + C.dureeCharge, touches = {} }
				t.vitesse = 0
				Titans.jouer(t, "charge")
				Commun.signaler(t, "charge")
				return
			end
		end
		Commun.chasser(b, t, dt, C.attaques, if b.phase >= 3 then { { "direct", "crochet", "marteau" } } else nil, 0.5)
	end
	return b
end

--!strict
-- Titan Féminin : agile. Elle protège sa nuque avec la main, se durcit un moment et attrape
-- les câbles : il faut décrocher à temps.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Raids).Feminin
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Titans = require(script.Parent.Parent.Titans)
local Joueurs = require(script.Parent.Parent.Joueurs)
local Etat = require(script.Parent.Parent.Etat)
local Commun = require(script.Parent.Commun)

return function(): any
	local b = Commun.nouveau()
	local garde, finGarde, prochaineGarde = false, 0, 0
	local dure, prochainDurcir = 0, os.clock() + 12
	local prochainCable = os.clock() + 6
	local cable: any = nil

	local base = b.annuler
	function b.annuler()
		base()
		garde = false
		cable = nil
	end
	function b.surPhase(phase: number)
		b.vitesse = 1 + (phase - 1) * 0.1
	end
	function b.surCoup(t: any, zone: string, degats: number, _e: any): (number, string, boolean)
		if os.clock() < dure then
			return 0, "rebond", true
		end
		if zone == "nuque" then
			if garde and t.brasCoupe.D < os.clock() then
				return 0, "rebond", true -- la main protège : tranche le bras, ou attends
			end
			return degats * (if t.etat == "genoux" or t.etat == "aveugle" then 1.35 else 1), "nuque", false
		end
		return degats, "touche", false
	end
	-- Un joueur est-il sur le point d'atteindre sa nuque ?
	local function menace(t: any): boolean
		local nuque = Titans.point(t, "nuque")
		local derriere = Vector3.new(math.sin(t.lacet), 0, math.cos(t.lacet))
		for _, e in Etat.joueurs do
			if Etat.actif(e) and not e.forme and e.racine then
				local v = e.racine.Position - nuque
				if v.Magnitude < t.taille * C.garde and v:Dot(derriere) > -t.taille * 0.1 and e.racine.AssemblyLinearVelocity.Magnitude > 45 then
					return true
				end
			end
		end
		return false
	end
	function b.penser(t: any, dt: number)
		local maintenant = os.clock()
		if cable then
			-- Elle tient un câble : le joueur a un court instant pour décrocher.
			if maintenant >= cable.fin then
				local e = cable.e
				cable = nil
				local c = e.cables[e.cableVise]
				if Etat.actif(e) and c and c.titan == t.id and c.debut == e.cableDebut then
					Reseau.Combat:FireClient(e.joueur, "cableTire", t.pos + Vector3.new(0, 6, 0), t.id)
					Joueurs.blesser(e, C.degatsCable * t.degats, Vector3.new(0, -1, 0), "cable")
				end
			end
			return
		end
		if Commun.phases(b, t) then
			return
		end
		if maintenant < dure then
			t.vitesse = 0
			return
		elseif dure > 0 then
			dure = 0
			Titans.jouer(t, nil)
			Commun.signaler(t, "durcir", 0)
		end
		if maintenant > prochainDurcir and t.vie < t.vieMax * 0.85 then
			dure = maintenant + C.durcir
			prochainDurcir = maintenant + C.delaiDurcir / b.vitesse
			garde = false
			Titans.jouer(t, "durcir")
			Commun.signaler(t, "durcir", C.durcir)
			return
		end
		if maintenant > prochainCable then
			for _, e in Etat.joueurs do
				for cote, c in e.cables do
					if c.titan == t.id and maintenant - c.debut > 0.55 and Etat.actif(e) then
						prochainCable = maintenant + 7 / b.vitesse
						garde = false
						cable = { e = e, fin = maintenant + C.alerteCable };
						(e :: any).cableVise = cote;
						(e :: any).cableDebut = c.debut
						Titans.jouer(t, "attraper")
						Reseau.Combat:FireClient(e.joueur, "cableAttrape", cote, C.alerteCable)
						return
					end
				end
			end
		end
		if garde then
			t.vitesse = Maths.versNombre(t.vitesse, 0, 3, dt)
			if t.cible then
				Titans.tourner(t, Maths.plat((Etat.corps(t.cible)) - t.pos), dt, 0.55)
			end
			if maintenant > finGarde or t.brasCoupe.D > maintenant then
				garde = false
				prochaineGarde = maintenant + C.repit
				Titans.jouer(t, nil)
				Commun.signaler(t, "garde", false)
			end
			return
		elseif maintenant > prochaineGarde and t.brasCoupe.D < maintenant and menace(t) then
			garde = true
			finGarde = maintenant + C.dureeGarde
			Titans.jouer(t, "garde_nuque")
			Commun.signaler(t, "garde", true)
			return
		end
		Commun.chasser(b, t, dt, C.attaques, { { "coude", "genou" }, { "genou", "pied_retourne" }, { "coude", "genou", "pied_retourne" } }, 0.4 + b.phase * 0.12)
	end
	return b
end

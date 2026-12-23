--!strict
-- Titan Assaillant : rapide et violent. Il enchaîne les coups de poing et enrage sous 30 % de vie.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Raids).Assaillant
local Titans = require(script.Parent.Parent.Titans)
local Commun = require(script.Parent.Commun)

return function(): any
	local b = Commun.nouveau()
	local rage = false
	function b.surPhase(phase: number)
		b.vitesse = 1 + (phase - 1) * 0.08
	end
	function b.penser(t: any, dt: number)
		if Commun.phases(b, t) then
			return
		end
		if not rage and t.vie / t.vieMax <= C.rage then
			rage = true
			b.vitesse = C.rageVitesse
			t.delai *= 0.55
			Commun.signaler(t, "rage", true)
			Titans.montrer(t, "rugir", 1.8, 1.2)
			return
		end
		Commun.chasser(b, t, dt, C.attaques, C.combos, if rage then 0.85 elseif b.phase >= 2 then 0.65 else 0.45)
	end
	return b
end

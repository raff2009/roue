--!strict
-- Un titan vivant dans un cadre : il respire et tourne doucement. Sert à la page des raids.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Formes = require(Vertige.Config.Formes)
local Vignettes = require(script.Parent.Vignettes)
local Corps = require(script.Parent.Parent.Corps) :: any
local V, A = Vector3.new, CFrame.Angles
local Titan = {}

-- Cadrage de chaque titan (il mesure 10 ici) : hauteur visée, recul. Sinon : du bassin à la tête.
local CADRES: { [string]: { number } } = { feminin = { 8.7, 9 } }

export type Vue = { o: ViewportFrame, montrer: (string?) -> (), avancer: (number) -> () }
function Titan.creer(parent: Instance, pos: UDim2, dim: UDim2): Vue
	local v, monde, cam = Vignettes.vue(parent, pos, dim, "titan")
	v.Name = "Titan"
	v.Active = false
	local corps: any = nil
	local actuel: string? = nil
	local numero, age = 0, 0
	local function vider()
		numero += 1
		if corps then
			corps:detruire()
			corps = nil
		end
		monde:ClearAllChildren()
	end
	return {
		o = v,
		montrer = function(id: string?)
			if id == actuel then
				return
			end
			vider()
			actuel = id
			if not id then
				return
			end
			v:SetAttribute("Vue", "titan_" .. id)
			local moi = numero
			task.spawn(function()
				local f = Formes.Formes[id]
				local c = Corps.nouveau(f.modele, 10, 3, CFrame.identity)
				local fin = os.clock() + 12
				while not c.v and os.clock() < fin do
					task.wait()
				end
				if moi ~= numero or not c.v then
					c:detruire()
					return
				end
				c.v.modele.Parent = monde
				corps, age = c, 0
				local q = CADRES[id] or { 7.4, 13.5 }
				cam.FieldOfView, cam.CFrame = 30, CFrame.lookAt(V(0, q[1] - 1.1, -q[2]), V(0, q[1], 0))
			end)
		end,
		avancer = function(dt: number)
			if corps then
				age += dt
				corps:avancer(dt, A(0, 0.35 + math.sin(age * 0.35) * 0.5, 0), Vector3.zero, { rythme = 0.7 })
			end
		end,
	}
end

return Titan

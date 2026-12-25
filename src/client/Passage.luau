--!strict
-- Ce qui se passe quand un titan marche en ville : poussière qui tombe des toits, tuiles qui glissent, oiseaux qui s'envolent,
-- tonneaux et étals écrasés. Le sol qui tremble est déjà géré par la caméra.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Monde)
local Palettes = require(Vertige.Commun.Palettes)
local Contexte = require(script.Parent.Contexte)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Details = require(script.Parent.Details)
local Animaux = require(script.Parent.Animaux)
local Passage = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

type Tuile = { p: BasePart, v: Vector3, r: Vector3, sol: number, fin: number }
local tuiles: { Tuile } = {}

-- Une tuile se décroche du bord d'un toit et tombe dans la rue.
local function decrocher(x: any, vers: Vector3)
	if #tuiles > 40 then
		return
	end
	local f = x.f
	local local_: Vector3 = x.cf:PointToObjectSpace(vers)
	-- Du côté du titan, au bord du toit
	local devant = math.abs(local_.Z) / (f.haut[3] - f.bas[3]) > math.abs(local_.X) / (f.haut[1] - f.bas[1])
	local u = math.random()
	local ici: Vector3
	if devant then
		ici = V(f.bas[1] + (f.haut[1] - f.bas[1]) * u, 0, if local_.Z > 0 then f.haut[3] else f.bas[3])
	else
		ici = V(if local_.X > 0 then f.haut[1] else f.bas[1], 0, f.bas[3] + (f.haut[3] - f.bas[3]) * u)
	end
	local haut = f.haut[2] * (0.45 + math.random() * 0.12)
	local place: CFrame = x.cf * CF(ici * x.e + V(0, haut * x.e, 0))
	local c, m = Palettes.ton(f, "toit", x.t)
	local p = Effets.piece(V(1.3, 0.22, 1.7) * (0.8 + math.random() * 0.5), place * A(math.random() * 0.6, math.random() * 6, 0), c, m)
	local dehors: Vector3 = (vers - x.cf.Position) * V(1, 0, 1)
	dehors = if dehors.Magnitude > 0.1 then dehors.Unit else V(1, 0, 0)
	table.insert(tuiles, { p = p :: BasePart, v = dehors * (3 + math.random() * 6) + V(0, 2, 0), r = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 11, sol = x.cf.Position.Y + 0.3 :: number, fin = os.clock() + 7 })
	Effets.souffle("poussiere", place.Position, 1, 0.5, V(0, -1, 0))
end

-- Un pied se pose. `p` : l'endroit ; `taille` : celle du titan.
function Passage.pas(p: Vector3, taille: number)
	local cam = workspace.CurrentCamera
	local loin = if cam then (cam.CFrame.Position - p).Magnitude else 0
	if loin > 420 then
		return
	end
	if taille >= C.Passage.casse then
		Details.casser(p, 2 + taille * 0.09)
	end
	Animaux.effrayer(p, C.Animaux.envolTitan * math.clamp(taille / 50, 0.4, 1.6))
	if taille < C.Passage.tuiles * 0.55 or Contexte.options.qualite == "basse" and math.random() < 0.6 then
		return
	end
	local combien = 0
	Details.autour(p, 14 + taille * 0.55, function(x: any, d: number)
		if x.sorte == "maison" and x.niveau > 0 and combien < 5 and math.random() < 0.5 then
			combien += 1
			-- La poussière des vieux murs tombe devant les façades.
			local haut = x.cf.Position + V((math.random() - 0.5) * 16, x.haut * 0.5, (math.random() - 0.5) * 16)
			Effets.souffle("poussiere", haut, 2, 0.6, V(0, -1, 0), Color3.fromRGB(196, 184, 166))
			if taille >= C.Passage.tuiles and d < 18 + taille * 0.45 then
				for _ = 1, math.random(1, 3) do
					decrocher(x, p)
				end
			end
		end
	end)
end

function Passage.avancer(dt: number)
	local t = os.clock()
	for i = #tuiles, 1, -1 do
		local x = tuiles[i]
		if x.v.Magnitude > 0 then
			x.v += V(0, -98 * dt, 0)
			local cf = x.p.CFrame
			local p = cf.Position + x.v * dt
			if p.Y < x.sol and x.v.Y < 0 then
				-- Elle éclate au sol en deux morceaux.
				p = V(p.X, x.sol, p.Z)
				if math.random() < 0.5 then
					Sons.jouer("tuile", p, 0.5)
				end
				Effets.souffle("poussiere", p, 1, 0.5)
				x.v = Vector3.zero
				x.p.Size *= V(0.6, 1, 0.55)
				x.p.CFrame = CF(p) * A(0, math.random() * 6, 0)
			else
				x.p.CFrame = CF(p) * cf.Rotation * A(x.r.X * dt, x.r.Y * dt, x.r.Z * dt)
			end
		end
		if t > x.fin then
			x.p:Destroy()
			tuiles[i] = tuiles[#tuiles]
			tuiles[#tuiles] = nil
		elseif t > x.fin - 1 then
			x.p.Transparency = 1 - (x.fin - t)
		end
	end
end
Contexte.sur("pas", Passage.pas)
return Passage

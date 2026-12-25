--!strict
-- Le grand aperçu 3D : on fait tourner l'objet à la souris, au doigt ou avec le stick droit.
-- Lames, sacs et équipement se voient sur ton personnage ; un skin de titan, sur le vrai titan.
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Formes = require(Vertige.Config.Formes)
local Kit = require(script.Parent.Kit)
local Vignettes = require(script.Parent.Vignettes)
local Contexte = require(script.Parent.Parent.Contexte)
local Corps = require(script.Parent.Parent.Corps) :: any
local Modeles = require(script.Parent.Parent.Modeles) :: any
local Skins = require(script.Parent.Parent.Skins)
local Soldat = require(script.Parent.Parent.Soldat)
local C = Kit.C
local D, V2 = UDim2.new, Vector2.new
local V, A, rad = Vector3.new, CFrame.Angles, math.rad
local Apercu = {}

-- Ces objets se montrent sur le personnage : oeil, point visé, angle, et le personnage tourné de combien.
local SUR_SOI: { [string]: { any } } = {
	skin_lames = { V(0, 0.9, -14.6), V(0, -0.2, 0), 32, 0.5 },
	lames = { V(0, 0.9, -14.6), V(0, -0.2, 0), 32, 0.5 },
	skin_equipement = { V(0, 0.8, -11), V(0, -0.5, 0), 32, math.pi - 0.6 },
	skin_sac = { V(0, 1, -12), V(0, 0.1, 0), 32, math.pi - 0.5 },
}

export type Vue = { o: ViewportFrame, montrer: (string?, boolean?) -> (), avancer: (number) -> (), elancer: (number) -> () }
function Apercu.creer(parent: Instance, pos: UDim2, dim: UDim2): Vue
	local v, monde, cam = Vignettes.vue(parent, pos, dim, "apercu")
	v.Name = "Apercu"
	v.Active = true
	local objet: PVInstance? = nil
	local corps: any = nil
	local pans: { Motor6D } = {}
	local tour, elan, depart, repos = 0, 0, 0, 0
	local numero = 0
	local actuel: string? = nil
	local function vider()
		numero += 1
		if corps then
			corps:detruire()
		end
		corps, objet, pans = nil, nil, {}
		monde:ClearAllChildren()
	end
	local glisse: InputObject? = nil
	local avant = V2()
	v.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			glisse, avant, elan = i, V2(i.Position.X, i.Position.Y), 0
		end
	end)
	UserInputService.InputChanged:Connect(function(i: InputObject)
		if glisse and (i == glisse or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local p = V2(i.Position.X, i.Position.Y)
			elan = (p.X - avant.X) * 0.012 * 60
			tour += (p.X - avant.X) * 0.012
			avant, repos = p, 0
		end
	end)
	UserInputService.InputEnded:Connect(function(i: InputObject)
		if i == glisse or (glisse and i.UserInputType == Enum.UserInputType.MouseButton1) then
			glisse = nil
		end
	end)
	local indice = Kit.texte(parent, "", 13, { x = "c", couleur = C.TexteDoux, pos = pos + D(0, 0, dim.Y.Scale, dim.Y.Offset - 20), dim = D(dim.X.Scale, dim.X.Offset, 0, 18) })
	indice.Name = "Indice"

	-- id : un objet du catalogue, un sérum (serum = true), ou nil pour ne rien montrer.
	local function montrer(id: string?, serum: boolean?)
		if id == actuel and id ~= nil and objet then
			return
		end
		vider()
		actuel = id
		v:SetAttribute("Vue", if serum then "serum_" .. tostring(id) else "apercu_" .. tostring(id))
		indice.Text = if id then "Fais glisser pour tourner" else ""
		tour, elan, repos = 0, 0, 0
		if not id then
			return
		end
		local moi = numero
		task.spawn(function()
			if serum then
				local p = Modeles.serum(id, 4)
				if moi ~= numero then
					p:Destroy()
					return
				end
				p.CFrame = A(0, 0, rad(-14))
				p.Parent = monde
				cam.FieldOfView, cam.CFrame = 28, CFrame.lookAt(V(0, 0, 10.4), Vector3.zero)
				objet, depart = p, 0
				return
			end
			local o = Butin.Objets[id]
			local s = SUR_SOI[o.type]
			if s then
				local e: { [string]: string } = table.clone(Contexte.profil and Contexte.profil.equipe or {})
				e[Butin.place(id)] = id
				local m = Soldat.equipe(e)
				if not m then
					return
				elseif moi ~= numero then
					m:Destroy()
					return
				end
				Soldat.poser(m, Soldat.POSE)
				m.Parent = monde
				pans = Soldat.pans(m)
				cam.FieldOfView, cam.CFrame = s[3], CFrame.lookAt(s[1], s[2])
				objet, depart = m, s[4]
			elseif o.type == "skin_titan" then
				Skins.preparer(o.modele, o.titan)
				if moi ~= numero or Modeles.source(o.modele) == "manquant" then
					return
				end
				local c = Corps.nouveau(o.modele, 10, 3, CFrame.identity, Formes.Formes[o.titan or "assaillant"].modele)
				local fin = os.clock() + 10
				while not c.v and os.clock() < fin do
					task.wait()
				end
				if moi ~= numero or not c.v then
					c:detruire()
					return
				end
				c.v.modele.Parent = monde
				corps, depart = c, 0.4
				cam.FieldOfView, cam.CFrame = 32, CFrame.lookAt(V(0, 5.6, -20), V(0, 5, 0))
			else
				local x = Vignettes.scene(id)
				if x and moi == numero then
					x.m.Parent = monde
					cam.FieldOfView, cam.CFrame = x.angle, CFrame.lookAt(x.oeil, x.vers)
					objet, depart = x.m, 0
				end
			end
		end)
	end
	return {
		o = v, montrer = montrer,
		-- Le lance comme une toupie, qui ralentit toute seule.
		elancer = function(force: number)
			elan = force
		end,
		avancer = function(dt: number)
			if not objet and not corps then
				return
			end
			if Kit.manette() then
				for _, i in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
					if i.KeyCode == Enum.KeyCode.Thumbstick2 and math.abs(i.Position.X) > 0.15 then
						tour += i.Position.X * dt * 3
						repos = 0
					end
				end
			end
			if not glisse then
				tour += elan * dt
				elan *= math.exp(-4 * dt)
				repos += dt
				if repos > 2 then
					tour += dt * 0.45 * math.min(1, (repos - 2) / 1.5) -- laissé tranquille, il tourne doucement
				end
			end
			local cf = A(0, depart + tour, 0)
			if corps then
				corps:avancer(dt, cf, Vector3.zero, { rythme = 0.7 })
			elseif objet then
				objet:PivotTo(if objet:IsA("BasePart") then cf * A(0, 0, rad(-14)) else cf)
				Soldat.cape(pans, os.clock(), 0.22)
			end
		end,
	}
end

return Apercu

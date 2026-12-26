--!strict
-- L'équipement vit : bobines et hélice qui tournent, gâchettes, lames rayées puis ébréchées puis cassées,
-- paires dans les fourreaux, lances sur les bras, lames et bonbonnes jetées qui tombent et s'effacent.
-- Tout vient des attributs posés par le serveur sur le personnage : chaque joueur voit donc la même chose.
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Harnais = require(Vertige.Commun.Harnais)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Entrees = require(script.Parent.Entrees)
local Vol = require(script.Parent.Vol)
local Cables = require(script.Parent.Cables)
local Effets = require(script.Parent.Effets)
local Poses = require(script.Parent.Poses)
local Sons = require(script.Parent.Sons)
local Players = game:GetService("Players")
local Equipement = {}
local V = Vector3.new

-------------------------------------------------------------- Objets jetés : ils tombent, roulent, puis s'effacent
type Tombe = { o: { { p: BasePart, cf: CFrame } }, cf: CFrame, v: Vector3, r: Vector3, fin: number, pose: boolean, roule: boolean, haut: number }
local tombes: { Tombe } = {}
local MAX_TOMBES = 24
local sol = RaycastParams.new()
sol.FilterType = Enum.RaycastFilterType.Include
sol.IgnoreWater = true
local function retirer(i: number)
	for _, x in tombes[i].o do
		x.p:Destroy()
	end
	table.remove(tombes, i)
end
-- Copie des pièces et les laisse tomber. La première donne le repère.
local function laisser(pieces: { BasePart }, v: Vector3, r: Vector3, roule: boolean?)
	if #pieces == 0 then
		return
	end
	if #tombes >= MAX_TOMBES then
		retirer(1)
	end
	local base = pieces[1].CFrame
	local o = {}
	for _, p in pieces do
		local q = p:Clone()
		for _, d in q:GetChildren() do
			if not d:IsA("SpecialMesh") then
				d:Destroy()
			end
		end
		q.Anchored = true
		q.Transparency = 0
		q.LocalTransparencyModifier = 0
		q.Parent = Effets.dossier
		table.insert(o, { p = q, cf = base:Inverse() * p.CFrame })
	end
	table.insert(tombes, { o = o, cf = base, v = v, r = r, fin = os.clock() + 10, pose = false, roule = roule == true, haut = 0.15 })
end
local function avancerTombes(dt: number)
	local map = workspace:FindFirstChild("Map")
	sol.FilterDescendantsInstances = if map then { map, workspace.Terrain } else { workspace.Terrain }
	local t = os.clock()
	for i = #tombes, 1, -1 do
		local x = tombes[i]
		if not x.pose then
			x.v -= V(0, 112 * dt, 0)
			local a = x.cf.Position
			local b = a + x.v * dt
			local touche = workspace:Raycast(a, (b - a) + Maths.unite(x.v, V(0, -1, 0)) * 0.3, sol)
			if touche then
				b = touche.Position + touche.Normal * 0.2
				local vn = x.v:Dot(touche.Normal)
				x.v = (x.v - touche.Normal * vn * 1.32) * (if x.roule then 0.86 else 0.55)
				x.r *= if x.roule then 0.9 else 0.4
				if math.abs(vn) > 14 then
					Sons.jouer(if x.roule then "bonbonne_tombe" else "lame_tombe", b, math.clamp(math.abs(vn) / 60, 0.2, 1))
				end
				if x.v.Magnitude < 3 then
					x.pose = true
				end
			end
			x.cf = CFrame.new(b) * CFrame.Angles(x.r.X * dt, x.r.Y * dt, x.r.Z * dt) * x.cf.Rotation
			for _, q in x.o do
				q.p.CFrame = x.cf * q.cf
			end
		end
		local reste = x.fin - t
		if reste < 1 then
			for _, q in x.o do
				q.p.Transparency = 1 - math.max(0, reste)
			end
		end
		if reste <= 0 then
			retirer(i)
		end
	end
end
function Equipement.vider()
	for i = #tombes, 1, -1 do
		retirer(i)
	end
end

-------------------------------------------------------------- Un équipement suivi
local tous: { [Model]: any } = {}
local function de(perso: Model?): any
	if not perso then
		return nil
	end
	local e = tous[perso]
	local eq = perso:FindFirstChild("Equipement")
	if e and e.eq == eq and e.parure == (eq :: Instance):GetAttribute("Parure") then
		return e
	end
	if not eq then
		return nil
	end
	local function poids(nom: string, dans: Instance?): any
		local p = (dans or eq):FindFirstChild(nom)
		local w = p and p:FindFirstChildOfClass("Weld")
		return if w then { p = p, w = w, c0 = w.C0, angle = 0, vitesse = 0 } else nil
	end
	e = { eq = eq, parure = eq:GetAttribute("Parure"), perso = perso, etat = -1, paires = -1, arme = "", lances = "", bobines = {}, gachettes = {}, turbine = poids("Turbine"), detail = true, valve = { G = poids("ValveGazG"), D = poids("ValveGazD") } }
	for _, c in { "G", "D" } do
		e.bobines[c] = poids("Bobine" .. c)
		local g = eq:FindFirstChild("Poignee" .. c)
		e.gachettes[c] = { if g then poids("Gachette1", g) else nil, if g then poids("Gachette2", g) else nil }
	end
	tous[perso] = e
	return e
end
Equipement.de = de

local function montrer(o: Instance?, oui: boolean)
	if o then
		for _, q in o:GetDescendants() do
			if q:IsA("BasePart") and string.sub(q.Name, 1, 6) ~= "Rayure" then
				q.Transparency = if oui then 0 else 1
			end
		end
	end
end
-- Lames neuves, rayées, ébréchées ou cassées. `visibles` : fausses pendant qu'on les change.
local function peindreLames(e: any, etat: number, visibles: boolean)
	for _, c in { "G", "D" } do
		local l = e.eq:FindFirstChild("Lame" .. c)
		if l then
			for i = 1, Harnais.Segments do
				local s, f, r = l:FindFirstChild("Segment" .. i) :: BasePart?, l:FindFirstChild("Fil" .. i) :: BasePart?, l:FindFirstChild("Rayure" .. i) :: BasePart?
				local la = visibles and (etat < 3 or i <= Harnais.Casse)
				if s then
					s.Transparency = if la then 0 else 1
					for _, d in s:GetChildren() do
						if d.Name == "Camouflage" then
							(d :: any).Enabled = la -- les particules et la lumière du camouflage
						end
					end
				end
				if s and f then
					-- Ébréchée : le fil a sauté par endroits.
					local breche = etat == 2 and (i * 3 + (if c == "D" then 1 else 0)) % 5 < 2
					f.Transparency = if la and not breche then 0 else 1
					f.Reflectance = if etat == 0 then 0.2 else 0.05
				end
				if r then
					r.Transparency = if la and etat >= 1 and (etat >= 2 or i % 2 == 0) then (if etat >= 2 then 0 else 0.35) else 1
				end
			end
			local b = l:FindFirstChild("Bout") :: BasePart?
			if b then
				b.Transparency = if visibles and etat < 3 then 0 else 1
			end
		end
	end
end
local function piecesLame(e: any, c: string, depuis: number): { BasePart }
	local r: { BasePart } = {}
	local l = e.eq:FindFirstChild("Lame" .. c)
	if l then
		for i = depuis, Harnais.Segments do
			for _, n in { "Segment", "Fil" } do
				local s = l:FindFirstChild(n .. i)
				if s and s.Transparency < 0.5 then
					table.insert(r, s)
				end
			end
		end
		local b = l:FindFirstChild("Bout")
		if b and b.Transparency < 0.5 then
			table.insert(r, b)
		end
	end
	return r
end

-- Le bout des lames se détache en tournant ; le morceau cassé reste sur la poignée.
local function casser(e: any)
	local r = e.perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then
		return
	end
	for _, c in { "G", "D" } do
		local p = piecesLame(e, c, Harnais.Casse + 1)
		if p[1] then
			Effets.souffle("etincelle", p[1].Position, 14, 1)
			Effets.gravats(p[1].Position, 3, 0.18, 26, Color3.fromRGB(206, 212, 220), Enum.Material.Metal)
		end
		laisser(p, r.AssemblyLinearVelocity * 0.6 + r.CFrame.RightVector * (if c == "D" then 16 else -16) + V(0, 26, 0), V(math.random() - 0.5, 0.4, math.random() - 0.5) * 34)
	end
end
-- On jette ce qui reste des lames. Elles tournent et tombent.
function Equipement.jeterLames(perso: Model?)
	local e = de(perso)
	local r = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not e or not r then
		return
	end
	for _, c in { "G", "D" } do
		laisser(piecesLame(e, c, 1), r.AssemblyLinearVelocity * 0.7 + r.CFrame.RightVector * (if c == "D" then 20 else -20) + V(0, 12, 0), V(math.random() - 0.5, 0.3, if c == "D" then -0.7 else 0.7) * 22)
	end
	e.sansLames = os.clock() + 1.6 -- cachées jusqu'à l'arrivée des neuves
	peindreLames(e, 0, false)
end
function Equipement.jeterBonbonne(perso: Model?)
	local e = de(perso)
	local r = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not e or not r then
		return
	end
	task.delay(0.55, function()
		for _, c in { "G", "D" } do
			local b = e.eq:FindFirstChild("Bonbonne" .. c) :: BasePart?
			if b and b.Parent then
				laisser({ b }, r.CFrame.RightVector * (if c == "D" then 13 else -13) + V(0, 9, 0), V(6, 0, 3), true)
				b.Transparency = 1
				task.delay(0.55, function()
					b.Transparency = 0
				end)
			end
		end
	end)
end
-- Lames rangées dans leurs fourreaux (vrai) ou sorties (faux), avec leur son.
function Equipement.rengainer(perso: Model?, rangees: boolean, son: boolean?)
	local e = de(perso)
	if not e or (e.rangees == true) == rangees then
		return
	end
	e.rangees = rangees
	if son and perso then
		Sons.jouer(if rangees then "lame_ranger" else "lame_sortir", perso:FindFirstChild("HumanoidRootPart"), 1)
	end
end
-- Un reflet court file le long des lames : le coup est chargé.
function Equipement.reflet(perso: Model?)
	local e = de(perso)
	if not e then
		return
	end
	for _, c in { "G", "D" } do
		local l = e.eq:FindFirstChild("Lame" .. c)
		local a0, a1 = l and l:FindFirstChild("Base", true), l and l:FindFirstChild("Pointe", true)
		if l and not l:FindFirstChild("Fil1") and a0 and a1 then
			for i = 0, 5 do
				task.delay(i * 0.018, function()
					Effets.souffle("eclat", a0.WorldPosition:Lerp(a1.WorldPosition, i / 5), 1, 0.25)
				end)
			end
			continue
		end
		for i = 1, Harnais.Segments do
			local f = l and l:FindFirstChild("Fil" .. i) :: BasePart?
			if f then
				task.delay(i * 0.018, function()
					local couleur, matiere = f.Color, f.Material
					f.Color, f.Material = Color3.new(1, 1, 1), Enum.Material.Neon
					task.delay(0.07, function()
						f.Color, f.Material = couleur, matiere
					end)
				end)
			end
		end
	end
end

-------------------------------------------------------------- À chaque image
local function tourner(x: any, dt: number, cible: number, axe: Vector3)
	if x then
		x.vitesse = Maths.versNombre(x.vitesse, cible, 7, dt)
		if math.abs(x.vitesse) > 0.05 then
			x.angle = (x.angle + x.vitesse * dt) % (math.pi * 2)
			x.w.C0 = x.c0 * CFrame.Angles(axe.X * x.angle, axe.Y * x.angle, axe.Z * x.angle)
		end
	end
end
local function presser(x: any, dt: number, oui: boolean)
	if x then
		local a = Maths.versNombre(x.angle, if oui then 1 else 0, 22, dt)
		if math.abs(a - x.angle) > 0.002 then
			x.angle = a
			x.w.C0 = x.c0 * CFrame.new(0, 0, 0.09 * a) * CFrame.Angles(-0.3 * a, 0, 0)
		end
	end
end
local function avancerUn(e: any, dt: number, camera: Vector3)
	local perso = e.perso
	local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine then
		return
	end
	local moi = perso == Contexte.perso
	local t = os.clock()
	-- Ce que dit le serveur : usure, paires, arme en main, lances
	local etat = perso:GetAttribute("Lame") or 0
	local arme = perso:GetAttribute("Arme") or "lames"
	if moi then
		arme = Contexte.armes.arme
	end
	local cachees = (e.sansLames or 0) > t or e.rangees == true
	if etat ~= e.etat or arme ~= e.arme or cachees ~= e.cachees then
		if etat == 3 and e.etat >= 0 and e.etat < 3 and not cachees then
			casser(e)
		elseif etat < e.etat then
			e.sansLames = 0
			cachees = e.rangees == true
		end
		if arme ~= e.arme then
			local lances = arme == "lances"
			montrer(e.eq:FindFirstChild("SupportG"), lances)
			montrer(e.eq:FindFirstChild("SupportD"), lances)
			montrer(e.eq:FindFirstChild("PoigneeG"), not lances)
			montrer(e.eq:FindFirstChild("PoigneeD"), not lances)
			e.lances = ""
		end
		e.etat, e.arme, e.cachees = etat, arme, cachees
		peindreLames(e, etat, arme == "lames" and not cachees)
	end
	local paires = perso:GetAttribute("Paires") or 3
	if paires ~= e.paires then
		e.paires = paires
		for _, c in { "G", "D" } do
			for i = 1, 3 do
				local r = e.eq:FindFirstChild("Rechange" .. c .. i) :: BasePart?
				if r then
					r.Transparency = if i <= paires then 0 else 1
				end
			end
		end
	end
	local g, d = perso:GetAttribute("LanceG") ~= false, perso:GetAttribute("LanceD") ~= false
	if moi then
		g, d = Contexte.armes.G ~= false, Contexte.armes.D ~= false
	end
	local cle = `{arme}{g}{d}`
	if cle ~= e.lances then
		e.lances = cle
		montrer(e.eq:FindFirstChild("LanceG"), arme == "lances" and g)
		montrer(e.eq:FindFirstChild("LanceD"), arme == "lances" and d)
	end
	if (racine.Position - camera).Magnitude > 160 then
		return -- trop loin pour voir les petites pièces bouger
	end
	local j = Players:GetPlayerFromCharacter(perso)
	local id = if j then tostring(j.UserId) else ""
	for _, c in { "G", "D" } do
		local cable = Cables.liste[id .. c]
		local v = if not cable then 0 elseif cable.etat == "vole" then 46 elseif cable.etat == "tendu" then -(6 + racine.AssemblyLinearVelocity.Magnitude * 0.12) else -34
		tourner(e.bobines[c], dt, v, V(1, 0, 0))
		if moi then
			presser(e.gachettes[c][1], dt, Entrees.tenues[if c == "G" then "cableG" else "cableD"] == true)
			presser(e.gachettes[c][2], dt, Vol.pousse)
		else
			presser(e.gachettes[c][1], dt, cable ~= nil)
		end
	end
	local pousse = if moi then Vol.pousse else (Poses.de(perso) or {}).poussait == true
	tourner(e.turbine, dt, if pousse then 58 else 0, V(1, 0, 0))
	-- Le grappin rentre dans son lanceur quand le câble est rangé.
	for _, c in { "G", "D" } do
		local gr = e.eq:FindFirstChild("Grappin" .. c) :: BasePart?
		if gr then
			gr.Transparency = if Cables.liste[id .. c] then 1 else 0
		end
	end
end

function Equipement.demarrer()
	RunService.PreRender:Connect(function(dt: number)
		avancerTombes(dt)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		for perso, e in tous do
			if not perso.Parent then
				tous[perso] = nil
			elseif not (Poses.de(perso) or {}).cache then
				avancerUn(de(perso) or e, dt, cam.CFrame.Position)
			end
		end
		for perso in Poses.tous do
			if not tous[perso] then
				de(perso)
			end
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		if nom ~= "jeu" then
			Equipement.vider()
		end
	end)
end

return Equipement

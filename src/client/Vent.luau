--!strict
-- LE VENT. Un seul pour tout le monde : il a une direction, une force et des rafales qui traversent la map.
-- Tout ce qui bouge avec lui passe par ici, seulement près de la caméra : arbres, herbe, linge, drapeaux, bannières,
-- enseignes, barques, feuilles volantes. Les fumées, les nuages et la pluie suivent la même direction.
local CollectionService = game:GetService("CollectionService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Monde)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Vent = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local W = C.Vent
local DIR = Maths.unite(Maths.plat(W.direction), V(1, 0, 0))
local COTE = V(-DIR.Z, 0, DIR.X)
Vent.dir = DIR
Vent.force = 0 -- force à l'endroit de la caméra, 1 = une bonne brise
Vent.map = 1 -- réglage de la map en cours
local bruit = math.noise
local sin = math.sin
local temps = 0

function Vent.qualite(): any
	return C.Qualites[Contexte.options.qualite] or C.Qualites.haute
end

-- Force du vent à un endroit, maintenant. Les rafales voyagent dans le sens du vent, et il souffle plus fort en hauteur.
function Vent.en(p: Vector3): number
	local u = (p:Dot(DIR) - temps * W.vitesse) / W.espacement
	local r = bruit(u * 2, p:Dot(COTE) / W.espacement * 0.8, temps * 0.02)
	local rafale = Maths.doux(Maths.plage(r, 0.02, 0.42))
	local fond = 0.5 + 0.25 * bruit(temps * 0.06, 7.3, p.X * 0.002)
	return W.force * Vent.map * (fond + rafale * 1.1 * W.rafales) * (1 + math.clamp(p.Y / W.hauteur, 0, 1.5))
end

-- Autour d'un axe : penche dans le sens du vent.
local function penche(angle: number): CFrame
	return CFrame.fromAxisAngle(COTE, -angle)
end
Vent.penche = penche

-------------------------------------------------------------- Ce qui bouge
-- Arbres : { base, phase, haut, tronc = pièce, tronc0, touffes = { { p, cf, y, phase } } }. Donnés par Details.
local arbres: { [any]: any } = {}
function Vent.arbre(x: any)
	arbres[x] = true
end
function Vent.lacherArbre(x: any)
	arbres[x] = nil
end
-- Herbes : { p, base (monde, au sol), cf (de la base au milieu de la pièce), phase, souple }. Données par Vegetation.
local herbes: { [any]: any } = {}
function Vent.herbe(x: any)
	herbes[x] = true
end
function Vent.lacherHerbe(x: any)
	herbes[x] = nil
end
-- Objets pendus : { parts = { { p, cf } }, pivot, axe, souple }.
local pendus: { [any]: any } = {}
function Vent.pendu(x: any)
	pendus[x] = true
end
function Vent.lacherPendu(x: any)
	pendus[x] = nil
end
function Vent.pendusListe(): { any } -- pour les essais
	local l = {}
	for x in pendus do
		table.insert(l, x)
	end
	return l
end

local function suivre(tag: string, venu: (Instance) -> any, table_: { [any]: any })
	local par: { [Instance]: any } = {}
	local function entrer(i: Instance)
		local x = venu(i)
		if x then
			par[i] = x
			table_[x :: any] = true
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(entrer)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(i)
		local x = par[i]
		if x then
			par[i] = nil
			table_[x] = nil
			if x.fin then
				(x.fin :: any)()
			end
		end
	end)
	for _, i in CollectionService:GetTagged(tag) do
		task.spawn(entrer, i)
	end
end

-- Un drapeau est découpé en bandes qui ondulent : l'original devient invisible.
local BANDES = 7
local drapeaux: { [any]: any } = {}
local barques: { [any]: any } = {}

function Vent.demarrer()
	suivre("Drap", function(i)
		if not i:IsA("BasePart") then
			return nil
		end
		local p = i :: BasePart
		return { parts = { { p = p, cf = CF(0, -p.Size.Y / 2, 0) } }, pivot = p.CFrame * CF(0, p.Size.Y / 2, 0), souple = 0.42, phase = p.Position.X * 0.3 + p.Position.Z * 0.2 }
	end, pendus)
	suivre("Banniere", function(i)
		local haut = i:GetAttribute("Haut")
		if not i:IsA("Model") or typeof(haut) ~= "CFrame" then
			return nil
		end
		local parts = {}
		for _, p in i:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(parts, { p = p, cf = haut:ToObjectSpace(p.CFrame) })
			end
		end
		return { parts = parts, pivot = haut, souple = 0.05, phase = haut.X, mur = true }
	end, pendus)
	suivre("Drapeau", function(i)
		if not i:IsA("BasePart") then
			return nil
		end
		local p = i :: BasePart
		return { p = p, mat = p.CFrame * CF(-p.Size.X / 2, 0, 0), l = p.Size.X, h = p.Size.Y, bandes = nil, phase = p.Position.X, fin = nil }
	end, drapeaux)
	suivre("Barque", function(i)
		if not i:IsA("Model") then
			return nil
		end
		return { m = i, cf = i:GetPivot(), phase = i:GetPivot().X * 0.7 }
	end, barques)
end

local pieces: { BasePart }, places: { CFrame } = {}, {}
local n = 0
local function placer(p: BasePart, cf: CFrame)
	n += 1
	pieces[n], places[n] = p, cf
end
local rad = math.rad

local function bougerArbre(x: any, oeil: Vector3, portee: number)
	if (x.base.Position - oeil).Magnitude > portee + x.haut * 0.5 then
		return
	end
	local b = x.base.Position
	local f = Vent.en(b)
	local ph = x.phase
	-- Le tronc penche très peu ; les branches avancent et reviennent ; chaque touffe a son propre rythme.
	local tangue = f * (0.62 + 0.38 * sin(temps * 1.15 + ph))
	local tronc = penche(rad(W.tronc) * tangue)
	local pied = CF(b)
	local pli = pied * tronc * pied:Inverse()
	if x.tronc then
		placer(x.tronc, pli * x.tronc0)
	end
	local pousse = DIR * W.branches * x.k
	local r = rad(W.feuilles)
	for _, t in x.touffes do
		local h = t.y
		local s = sin(temps * 2.3 + t.phase)
		local d = pousse * h * (tangue + 0.45 * f * s) + V(0, 0.22 * f * sin(temps * 1.7 + t.phase * 1.7) * x.k * h, 0)
		placer(t.p, pli * (t.cf + d) * A(r * f * h * s, r * 0.6 * f * sin(temps * 1.3 + t.phase), r * f * h * sin(temps * 2 + t.phase * 2.1)))
	end
end

-- Feuilles volantes autour de la caméra.
local FEUILLES = {
	vertes = { Color3.fromRGB(116, 138, 58), Color3.fromRGB(92, 118, 50), Color3.fromRGB(152, 150, 74) },
	mortes = { Color3.fromRGB(170, 104, 48), Color3.fromRGB(150, 78, 40), Color3.fromRGB(186, 142, 66), Color3.fromRGB(116, 88, 54) },
}
local feuilles: { any } = {}
local BOITE = 46
local function semer(sorte: string)
	local tons = FEUILLES[sorte] or FEUILLES.vertes
	for i, f in feuilles do
		f.p.Color = tons[1 + i % #tons]
	end
	Vent.sorte = sorte
end
Vent.sorte = "vertes"
local function volantes(dt: number, oeil: Vector3, combien: number)
	local tons = FEUILLES[Vent.sorte] or FEUILLES.vertes
	while #feuilles < combien do
		local p = Effets.piece(V(0.55, 0.06, 0.38), CF(oeil), tons[1 + #feuilles % #tons], Enum.Material.SmoothPlastic)
		p.Name = "Feuille"
		table.insert(feuilles, { p = p, pos = oeil + V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * BOITE * 2, ph = math.random() * 9 })
	end
	while #feuilles > combien do
		(table.remove(feuilles) :: any).p:Destroy()
	end
	local f = Vent.force
	for _, x in feuilles do
		local t = temps + x.ph
		x.pos += (DIR * (3 + 17 * f) + COTE * sin(t * 1.3) * 5 + V(0, -2.2 + sin(t * 2.1) * 2.6 * f, 0)) * dt
		-- Elle sort d'un côté de la boîte, elle rentre de l'autre.
		local d = x.pos - oeil
		if math.abs(d.X) > BOITE or math.abs(d.Y) > BOITE or math.abs(d.Z) > BOITE then
			d = V((d.X + BOITE) % (BOITE * 2) - BOITE, (d.Y + BOITE) % (BOITE * 2) - BOITE, (d.Z + BOITE) % (BOITE * 2) - BOITE)
			x.pos = oeil + d
		end
		placer(x.p, CF(x.pos) * A(t * 3.1, t * 1.7, t * 2.3))
	end
end

local reste, reste2, poussiere = 0, 0, 0
local souffle: any = nil
local tourVent, rang = 0, 0
-- À appeler à chaque image.
function Vent.avancer(dt: number)
	temps += dt
	local cam = workspace.CurrentCamera
	local oeil = if cam then cam.CFrame.Position else Vector3.zero
	reste += dt
	local q = Vent.qualite()
	if reste < (if Contexte.options.qualite == "basse" then 1 / 20 else 1 / 36) then
		return
	end
	local h = reste
	reste = 0
	n = 0
	Vent.force += (Vent.en(oeil) - Vent.force) * Maths.lissage(3, h)
	local portee: number = q.vent
	-- Ce qui est loin ne bouge qu'une fois sur trois, chacun son tour : l'œil ne le voit pas, l'ordinateur oui.
	tourVent = (tourVent + 1) % 3
	for x in arbres do
		if x.pres or x.tour == tourVent or not x.tour then
			if not x.tour then
				rang = (rang + 1) % 3
				x.tour = rang
			end
			x.pres = (x.base.Position - oeil).Magnitude < 70
			bougerArbre(x, oeil, portee)
		end
	end
	local couche = rad(W.herbe)
	for x in herbes do
		if x.tour ~= tourVent and not x.pres then
			if x.tour then
				continue
			end
			rang = (rang + 1) % 3
			x.tour = rang
		end
		local b = x.base
		local d = (b.Position - oeil).Magnitude
		x.pres = d < 34
		if d < portee then
			local f = Vent.en(b.Position)
			local a = couche * x.souple * f * (0.7 + 0.4 * sin(temps * 2.6 + x.phase)) + rad(3) * f * sin(temps * 6.1 + x.phase * 3)
			placer(x.p, CF(b.Position) * penche(a) * b.Rotation * x.cf)
		end
	end
	for x in pendus do
		local pivot: CFrame = x.pivot
		if (pivot.Position - oeil).Magnitude < portee * 2.2 then
			local f = Vent.en(pivot.Position)
			local cote = pivot:VectorToObjectSpace(DIR)
			local a = x.souple * f * (0.75 + 0.45 * sin(temps * 2.4 + x.phase)) + x.souple * 0.3 * f * sin(temps * 5.3 + x.phase * 2)
			local z = -cote.Z * a
			if x.mur then
				z = -math.abs(z) -- contre un mur, elle ne peut que s'en écarter
			end
			local tourne = pivot * A(z, 0, (x.cote or 0) * cote.X * a)
			for _, m in x.parts do
				placer(m.p, tourne * m.cf)
			end
		end
	end
	for x in drapeaux do
		local p: BasePart = x.p
		local loin = (x.mat.Position - oeil).Magnitude
		if loin < portee * 4 then
			if not x.bandes then
				x.bandes = {}
				for i = 1, BANDES do
					local b = Effets.piece(V(x.l / BANDES + 0.12, x.h * (1 - (i - 1) / BANDES * 0.12), 0.16), p.CFrame, p.Color, p.Material)
					b.Name = "Bande"
					x.bandes[i] = b
				end
				p.LocalTransparencyModifier = 1
				x.fin = function()
					for _, b in x.bandes or {} do
						b:Destroy()
					end
					x.bandes = nil
				end
			end
			local f = Vent.en(x.mat.Position)
			-- Sans vent il pend, avec du vent il claque.
			local tombe = math.clamp(0.9 - f * 0.75, 0.04, 0.9)
			local ici = CFrame.fromMatrix(x.mat.Position, DIR, V(0, 1, 0))
			local pas = x.l / BANDES
			for i, b in x.bandes do
				local u = i / BANDES
				local vague = sin(temps * (3.6 + f * 2) - i * 0.95 + x.phase) * (0.12 + 0.34 * u) * math.min(1.2, 0.4 + f * 0.6)
				ici *= A(0, vague, 0)
				placer(b, CF(ici.Position) * CFrame.Angles(0, 0, 0) * (ici.Rotation * A(0, 0, -tombe * 0.5)) * CF(pas / 2, 0, 0))
				ici = CF((ici * CF(pas, 0, 0)).Position - V(0, pas * math.sin(tombe) * 0.9, 0)) * ici.Rotation
			end
		elseif x.bandes then
			x.fin()
			p.LocalTransparencyModifier = 0
		end
	end
	volantes(h, oeil, if Contexte.ecran == "resultats" then 0 else q.feuilles)
	if n > 0 then
		-- La liste peut raccourcir d'une image à l'autre.
		for i = n + 1, #pieces do
			pieces[i], places[i] = nil :: any, nil :: any
		end
		workspace:BulkMoveTo(pieces, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- Le souffle s'entend plus fort dans une rafale et en hauteur.
	if not souffle then
		souffle = Sons.boucle("vent_monde")
	end
	souffle.regler(if Contexte.ecran == "resultats" then 0 else math.clamp(Vent.force * 0.5, 0, 1.4), 0.8 + 0.25 * math.min(2, Vent.force))
	reste2 += h
	if reste2 > 0.25 then
		reste2 = 0
		workspace.GlobalWind = DIR * (4 + 16 * Vent.force)
		for x in barques do
			if (x.cf.Position - oeil).Magnitude < 420 then
				x.pres = true
			else
				x.pres = false
			end
		end
	end
	for x in barques do
		if x.pres then
			x.m:PivotTo(x.cf * CF(0, sin(temps * 1.1 + x.phase) * 0.22, 0) * A(rad(1.6) * sin(temps * 0.9 + x.phase), rad(2) * sin(temps * 0.4 + x.phase), rad(2.4) * sin(temps * 1.3 + x.phase)))
		end
	end
	-- La poussière que soulève une rafale au ras du sol.
	poussiere -= h
	local carte = Contexte.carte
	if carte and poussiere < 0 and Vent.force > 0.95 and Vent.pluie ~= true and Contexte.options.qualite ~= "basse" then
		poussiere = 0.28
		local a, d = math.random() * 6.28, 14 + math.random() * 60
		local x, z = oeil.X + math.cos(a) * d - DIR.X * 20, oeil.Z + math.sin(a) * d - DIR.Z * 20
		local y = carte.hauteur(x, z)
		if oeil.Y - y < 90 then
			Effets.souffle("poussiere", V(x, y + 1, z), 2, 0.5, (DIR + V(0, 0.12, 0)).Unit)
		end
	end
end
Vent.pluie = false

-- Change de map : force propre à cette map et couleur des feuilles.
function Vent.regler(m: any?)
	Vent.map = if m then m.vent or 1 else 1
	Vent.pluie = m ~= nil and (m.pluie or 0) > 0
	semer(if m then m.feuilles or "vertes" else "vertes")
end
function Vent.temps(): number
	return temps
end

return Vent

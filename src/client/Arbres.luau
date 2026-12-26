--!strict
-- LES ARBRES DES ALENTOURS : de vrais arbres autour de la caméra, des massifs tout simples plus loin (réglages : Config/MapConfig, partie 4).
-- Leur place est calculée (Maps/Alentours) : tous les joueurs voient les mêmes arbres au même endroit, sans rien envoyer.
-- Autour du joueur, les troncs arrêtent et tout l'arbre retient les câbles. Un titan joué les renverse en marchant.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.MapConfig)
local Colossal = require(Vertige.Config.ColossalConfig)
local Alentours = require(Vertige.Maps.Alentours)
local Maths = require(Vertige.Commun.Maths)
local Brulure = require(script.Parent.Brulure)
local Contexte = require(script.Parent.Contexte)
local Effets = require(script.Parent.Effets)
local Forme = require(script.Parent.Forme) :: any
local Reserve = require(script.Parent.Reserve)
local Sons = require(script.Parent.Sons)
local Arbres = {}
local V, CF = Vector3.new, CFrame.new
local LISSE = Enum.Material.SmoothPlastic
local CASE = Alentours.CASE
local BUDGET = 0.0014 -- temps par image, en secondes : jamais plus

-- Ce qui retient les câbles : le tronc { rayon, hauteur }, puis les boules de feuillage { hauteur, rayon }.
local VOLUMES: { [string]: { tronc: { number }, boules: { { number } }, haut: number } } = {
	rond = { tronc = { 2, 34 }, boules = { { 41, 17 } }, haut = 56 },
	haut = { tronc = { 1.7, 40 }, boules = { { 35, 11 }, { 55, 10 } }, haut = 74 },
	large = { tronc = { 2.9, 27 }, boules = { { 33, 16 } }, haut = 47 },
	sapin = { tronc = { 1.6, 52 }, boules = { { 24, 10 }, { 42, 7 } }, haut = 73 },
	geant = { tronc = { 5, 92 }, boules = { { 70, 23 }, { 100, 21 } }, haut = 124 },
}
local COUCHES = { "tronc", "feuilles", "clair" }

type Pied = { a: Alentours.Arbre, cf: CFrame, d: { MeshPart }, cle: string }
type Case = { i: number, j: number, x: number, z: number, pieds: { Pied }, corps: { BasePart }? }
local cases: { [string]: Case } = {}
local massifs: { { p: { MeshPart }, x: number, z: number, vu: boolean } } = {}
local abattus: { [string]: boolean } = {}
local chutes: { { pied: Pied, t: number, axe: Vector3, sol: Vector3 } } = {}
local file: { { number } } = {}
local voisins: { { number } } = {}
local portee, ici = 0, ""
local carte: any = nil
local feu = 0
local aPoser: { { number } } = {}
Arbres.nombre = 0 -- arbres debout autour de la caméra
function Arbres.massifs(): number
	return #massifs * 2 -- pièces des forêts lointaines
end

local function pretes(): boolean
	local ok = true
	for nom in VOLUMES do
		for _, c in COUCHES do
			ok = Reserve.prete("d_al_" .. nom .. "_" .. c) and ok
		end
	end
	for _, nom in { "massif", "massif_b" } do
		for _, c in { "feuilles", "clair" } do
			ok = Reserve.prete("d_al_" .. nom .. "_" .. c) and ok
		end
	end
	return ok
end

-------------------------------------------------------------- De près : de vrais arbres
local CLAIR = Color3.fromRGB(226, 236, 130)
local function planter(a: Alentours.Arbre, cle: string): Pied
	local pied: Pied = { a = a, cf = CF(a.x, a.y, a.z) * CFrame.Angles(0, a.tour, 0), d = {}, cle = cle }
	local k = V(a.k, a.k, a.k)
	local ombre = Contexte.options.qualite ~= "basse"
	local brule = Brulure.part(a.x, a.z)
	local nom = "d_al_" .. a.sorte .. "_"
	local function couche(c: string, couleur: Color3, m: Enum.Material, o: boolean)
		local p = Reserve.prendre(nom .. c, couleur, m, pied.cf, k, o)
		if p then
			table.insert(pied.d, p)
		end
	end
	if brule then
		-- Après l'explosion : il ne reste qu'un tronc noirci.
		couche("tronc", Colossal.Bois, Enum.Material.Wood, ombre)
	else
		couche("tronc", C.Arbres.tronc, Enum.Material.Wood, ombre)
		couche("feuilles", a.teinte, LISSE, ombre)
		couche("clair", a.teinte:Lerp(CLAIR, 0.24), LISSE, false)
	end
	Arbres.nombre += 1
	return pied
end
local function arracher(p: Pied)
	for _, x in p.d do
		Reserve.rendre(x)
	end
	table.clear(p.d)
	Arbres.nombre -= 1
end

local libres: { BasePart } = {}
local function volume(forme: Enum.PartType, t: Vector3, cf: CFrame, arret: boolean, parent: Instance): BasePart
	local p: any = table.remove(libres)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, 1
		p.Material = Enum.Material.Wood
		p.Name = "Arbre"
	end
	p.Shape = forme
	p.CanCollide, p.CanQuery = arret, true
	p.Size = t
	p.CFrame = cf
	p.Parent = parent
	return p
end
local function solidifier(c: Case)
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	local l: { BasePart } = {}
	for _, pied in c.pieds do
		local a = pied.a
		local v = VOLUMES[a.sorte]
		local r, h = v.tronc[1] * a.k, v.tronc[2] * a.k
		-- Pendant qu'on joue un titan, les troncs ne l'arrêtent pas : il les renverse.
		table.insert(l, volume(Enum.PartType.Cylinder, V(h, r * 2, r * 2), pied.cf * CF(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), Contexte.forme == nil, map))
		if #pied.d > 1 then
			for _, b in v.boules do
				table.insert(l, volume(Enum.PartType.Ball, V(b[2], b[2], b[2]) * 2 * a.k, pied.cf * CF(0, b[1] * a.k, 0), false, map))
			end
		end
	end
	c.corps = l
end
local function vider(c: Case)
	for _, p in (c.corps or {}) :: { BasePart } do
		if #libres < 700 and p.Parent then
			p.Parent = nil
			table.insert(libres, p)
		else
			p:Destroy()
		end
	end
	c.corps = nil
end
local function enlever(cle: string, c: Case)
	vider(c)
	for _, p in c.pieds do
		arracher(p)
	end
	cases[cle] = nil
end
local function semer(i: number, j: number)
	local cle = i .. " " .. j
	if cases[cle] then
		return
	end
	local c: Case = { i = i, j = j, x = (i + 0.5) * CASE, z = (j + 0.5) * CASE, pieds = {}, corps = nil }
	for n, a in Alentours.arbres(carte, i, j) do
		local id = cle .. " " .. n
		if not abattus[id] then
			table.insert(c.pieds, planter(a, id))
		end
	end
	cases[cle] = c
end

-------------------------------------------------------------- De loin : des massifs
local COTE = 192
local function prevoirMassifs()
	table.clear(aPoser)
	local n = math.ceil((carte.limite + C.Etendue.Derriere) / COTE)
	for i = -n, n do
		for j = -n, n do
			local r = math.sqrt(i * i + j * j) * COTE
			if r > carte.bord - 40 and r < carte.limite + C.Etendue.Derriere - 40 then
				table.insert(aPoser, { i * COTE, j * COTE })
			end
		end
	end
end
local function poserMassif(x: number, z: number)
	if carte.bois(x, z) < 0.3 then
		return
	end
	local H = carte.hauteur
	local y = H(x, z)
	local n = V(H(x - 70, z) - H(x + 70, z), 140, H(x, z - 70) - H(x, z + 70)).Unit
	local tour = Alentours.hasard(x // 7, z // 7, 3)
	local avant = V(math.cos(tour * 6.28), 0, math.sin(tour * 6.28))
	local droite = avant:Cross(n).Unit
	local cf = CFrame.fromMatrix(V(x, y - 3, z), droite, n)
	local froid = Maths.onde(x, z, 300, carte.graine + 15) * 0.5 + 0.5 < carte.paysage.sapins
	local tons = if froid then C.Arbres.sapins else C.Arbres.couleurs
	local ton = tons[1 + math.floor(tour * 97) % #tons]:Lerp(tons[1 + math.floor(tour * 31) % #tons], 0.5)
	local nom = if froid then "d_al_massif_b_" else "d_al_massif_"
	local k = V(1, 0.92 + tour * 0.2, 1)
	local l: { MeshPart } = {}
	for _, q in { { "feuilles", 0 }, { "clair", 0.24 } } :: { { any } } do
		local p = Reserve.prendre(nom .. q[1], ton:Lerp(CLAIR, q[2]), LISSE, cf, k, false)
		if p then
			p.LocalTransparencyModifier = 1
			table.insert(l, p)
		end
	end
	table.insert(massifs, { p = l, x = x, z = z, vu = false })
end
local tourMassif = 0
local function montrerMassifs(o: Vector3)
	-- Un huitième à chaque image : cela suffit largement.
	tourMassif = (tourMassif + 1) % 8
	local pres, loin = portee - 130, C.Arbres.massifs[Contexte.options.qualite] or 5000
	for n = 1 + tourMassif, #massifs, 8 do
		local m = massifs[n]
		local d = math.max(math.abs(m.x - o.X), math.abs(m.z - o.Z))
		local vu = d > pres and d < loin and Brulure.part(m.x, m.z) == nil
		if vu ~= m.vu then
			m.vu = vu
			for _, p in m.p do
				p.LocalTransparencyModifier = if vu then 0 else 1
			end
		end
	end
end

-------------------------------------------------------------- Un titan renverse les arbres
local function abattre(c: Case, n: number, depuis: Vector3)
	local pied = table.remove(c.pieds, n) :: Pied
	abattus[pied.cle] = true
	vider(c)
	solidifier(c)
	local a = pied.a
	local sol = V(a.x, a.y, a.z)
	local dir = Maths.unite(Maths.plat(sol - depuis), V(0, 0, -1))
	table.insert(chutes, { pied = pied, t = 0, axe = V(0, 1, 0):Cross(dir), sol = sol })
	Effets.gravats(sol + V(0, 6, 0), 6, 1.6, 26, C.Arbres.tronc)
	Effets.souffle("poussiere", sol, 4, 2)
	Sons.jouer("bois_brise", sol, 1.2, 0.7)
end
local function renverser()
	for _, f in Forme.actives do
		local p, large = f.pos, f.taille * 0.17
		if p and carte and Maths.plat(p).Magnitude > carte.bord - 60 then
			local i0, j0 = math.floor(p.X / CASE), math.floor(p.Z / CASE)
			for i = i0 - 1, i0 + 1 do
				for j = j0 - 1, j0 + 1 do
					local c = cases[i .. " " .. j]
					if c then
						for n = #c.pieds, 1, -1 do
							local a = c.pieds[n].a
							local r = large + VOLUMES[a.sorte].tronc[1] * a.k
							if (a.x - p.X) ^ 2 + (a.z - p.Z) ^ 2 < r * r and p.Y < a.y + VOLUMES[a.sorte].haut * a.k * 0.8 then
								abattre(c, n, p)
							end
						end
					end
				end
			end
		end
	end
end
local function tomber(dt: number)
	for n = #chutes, 1, -1 do
		local x = chutes[n]
		x.t += dt
		local a = x.pied.a
		-- Il part doucement, accélère, puis touche le sol ; ensuite il disparaît dans la poussière.
		local u = math.min(1, x.t / 1.15)
		local angle = math.rad(86) * u * u * u
		local base = CF(x.sol) * CFrame.fromAxisAngle(x.axe, angle) * CF(-x.sol) * x.pied.cf
		local k = V(a.k, a.k, a.k)
		for _, p in x.pied.d do
			p.CFrame = base * Reserve.centre(p.Name, k)
			p.LocalTransparencyModifier = math.clamp((x.t - 2.2) / 0.8, 0, 1)
		end
		if x.t - dt < 1.15 and x.t >= 1.15 then
			local bout = x.sol + x.axe:Cross(V(0, 1, 0)) * VOLUMES[a.sorte].haut * a.k * 0.6
			Effets.souffle("poussiere", bout, 7, 3)
			Sons.jouer("coup_titan", bout, 0.4, 1.2)
		elseif x.t > 3 then
			arracher(x.pied)
			table.remove(chutes, n)
		end
	end
end

-------------------------------------------------------------- Chaque image
function Arbres.vider()
	for cle, c in cases do
		enlever(cle, c)
	end
	for _, m in massifs do
		for _, p in m.p do
			Reserve.rendre(p)
		end
	end
	for _, x in chutes do
		arracher(x.pied)
	end
	table.clear(massifs)
	table.clear(chutes)
	table.clear(abattus)
	table.clear(file)
	table.clear(aPoser)
	ici, carte = "", nil
end
local function regler(R: number)
	portee = R
	table.clear(voisins)
	local n = math.ceil(R / CASE)
	for i = -n, n do
		for j = -n, n do
			local d = math.sqrt(i * i + j * j) * CASE
			if d < R then
				table.insert(voisins, { i, j, d })
			end
		end
	end
	table.sort(voisins, function(a, b)
		return a[3] < b[3]
	end)
	ici = ""
end
local titan = false
local rang = 0
local laMap: Instance? = nil
local prochains = 0
function Arbres.avancer(dt: number)
	local cam = workspace.CurrentCamera
	local neuve = Contexte.carte
	if neuve ~= carte then
		Arbres.vider()
		if neuve and neuve.bois then
			carte = neuve
			prevoirMassifs()
		end
	end
	if not carte or not cam or not pretes() then
		return
	end
	local debut = os.clock()
	local R = (C.Arbres.portee[Contexte.options.qualite] or 680) * (if carte.paysage.foret > 0.6 then C.Arbres.serre else 1)
	if R ~= portee then
		regler(R)
	end
	local o = cam.CFrame.Position
	if feu ~= Brulure.numero or Brulure.avance() and debut % 0.5 < dt then
		-- Quelque chose a brûlé : on replante tout autour.
		feu = Brulure.numero
		for cle, c in cases do
			if #c.pieds > 0 and #c.pieds[1].d > 1 and Brulure.part(c.x, c.z) ~= nil or not Brulure.centre then
				enlever(cle, c)
			end
		end
		ici = ""
	end
	local i, j = math.floor(o.X / CASE), math.floor(o.Z / CASE)
	local cle = i .. " " .. j
	if cle ~= ici then
		ici = cle
		table.clear(file)
		if math.sqrt(o.X * o.X + o.Z * o.Z) > carte.bord - portee - CASE then
			for _, v in voisins do
				if not cases[(i + v[1]) .. " " .. (j + v[2])] then
					table.insert(file, { i + v[1], j + v[2] })
				end
			end
		end
		rang = 0
		for q, c in cases do
			if (c.i - i) ^ 2 + (c.j - j) ^ 2 > ((portee + CASE) / CASE) ^ 2 then
				enlever(q, c)
			end
		end
	end
	while rang < #file and os.clock() - debut < BUDGET do
		rang += 1
		semer(file[rang][1], file[rang][2])
	end
	while #aPoser > 0 and os.clock() - debut < BUDGET do
		local m = table.remove(aPoser) :: { number }
		poserMassif(m[1], m[2])
	end
	montrerMassifs(o)
	renverser()
	tomber(dt)
	-- Les volumes qui arrêtent, seulement autour du joueur.
	local r = Contexte.racine
	local map = workspace:FindFirstChild("Map")
	local change = titan ~= (Contexte.forme ~= nil) or map ~= laMap
	titan, laMap = Contexte.forme ~= nil, map
	if r and (change or debut > prochains) then
		prochains = debut + 0.1
		local p, loin = r.Position, math.min(C.Arbres.collision, portee)
		for _, c in cases do
			local d = (c.x - p.X) ^ 2 + (c.z - p.Z) ^ 2
			if c.corps and (change or d > (loin + CASE) ^ 2) then
				vider(c)
			end
			if not c.corps and #c.pieds > 0 and d < loin * loin and os.clock() - debut < BUDGET * 2 then
				solidifier(c)
			end
		end
	end
end

return Arbres

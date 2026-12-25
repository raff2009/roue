--!strict
-- La boule d'énergie vivante : un cœur qui brille, une peau qui ondule, des filets qui tournent, une enveloppe claire et des arcs.
-- Elle bat comme un cœur, se tord sans arrêt, et se contracte quand l'éclair la frappe. Réglages : Config/TransformationConfig.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local T = require(Vertige.Config.TransformationConfig)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Effets = require(script.Parent.Effets)
local Pieces = require(script.Parent.Pieces)
local B = T.Boule
local V = Vector3.new
local A = CFrame.Angles
local Boule = {}
Boule.Formes = { "boule_vive1", "boule_vive2", "boule_filets" }

-- Prépare les formes. Peut attendre.
function Boule.preparer()
	for _, n in Boule.Formes do
		Pieces.preparer(n)
	end
end

-- Une couche : la forme 3D si elle est prête, sinon une boule lisse.
local function couche(nom: string, c: Color3, transparence: number): any
	local x = if Pieces.pret(nom) then Pieces.creer(nom, c, Enum.Material.Neon) else nil
	if x then
		x.p.Transparency = transparence
		return x
	end
	local p = Effets.piece(V(1, 1, 1), CFrame.new(), c, Enum.Material.Neon, transparence)
	p.Shape = Enum.PartType.Ball
	return { p = p, boule = true }
end
local function poser(x: any, cf: CFrame, k: Vector3)
	if x.boule then
		x.p.Size = V(1, 1, 1) * (k.X + k.Y + k.Z) / 3 * 2
		x.p.CFrame = cf
	else
		Pieces.poser(x, cf, k)
	end
end

-- o : eclair et coeur (couleurs), rayon (à la fin), simple (vue de loin ou téléphone)
function Boule.nouvelle(centre: Vector3, o: { eclair: Color3, coeur: Color3, rayon: number, simple: boolean? }): any
	local self: any = { centre = centre, rayon = B.depart, u = 0 }
	local simple = o.simple == true or Contexte.options.qualite == "basse"
	local coeur = Effets.piece(V(1, 1, 1), CFrame.new(centre), o.coeur, Enum.Material.Neon, 0.7)
	coeur.Shape = Enum.PartType.Ball
	local peau = couche("boule_vive1", o.eclair:Lerp(o.coeur, 0.35), 0.8)
	local filets = couche("boule_filets", o.coeur, 0.2)
	local dehors = couche("boule_vive2", o.eclair, 0.85)
	local filets2 = if simple then nil else couche("boule_filets", o.eclair, 0.35)
	local lampe = Instance.new("PointLight")
	lampe.Color, lampe.Range, lampe.Brightness, lampe.Shadows = o.eclair, 40, 4, false
	lampe.Parent = coeur
	local arcs = Effets.arcs(if simple then 4 else B.arcs, 5, o.coeur, o.eclair)
	local phase, t, tour, attenteArc, aspire = 0, 0, 0, 0, 0
	local pousse = Maths.ressort(0, 2.4) -- contraction puis rebond après une décharge
	-- Une grosse décharge de l'éclair vient de la frapper.
	function self.decharge(force: number)
		pousse.vitesse -= B.recul * force * pousse.frequence * 2 * math.pi
		self.vise = 0.22 -- elle répond : ses arcs partent vers le haut
	end
	-- u : croissance, de 0 à 1. serre : 0, ou jusqu'à 1 quand elle se contracte avant d'exploser.
	function self.avancer(dt: number, u: number, serre: number, place: Vector3)
		t += dt
		self.u, self.centre = u, place
		phase += dt * (B.battement[1] + (B.battement[2] - B.battement[1]) * u * u)
		local p = phase % 1
		-- Deux coups rapprochés, puis un repos : le rythme d'un cœur.
		local bat = math.exp(-((p - 0.12) / 0.07) ^ 2) + 0.6 * math.exp(-((p - 0.36) / 0.09) ^ 2)
		local choc = math.clamp(Maths.avancerSouple(pousse, 0, dt, 0.3), -0.45, 0.35)
		local r = (B.depart + (o.rayon - B.depart) * Maths.doux(u)) * (1 + B.bat * bat + choc)
		r = r + (o.rayon * B.petite - r) * serre
		self.rayon = r
		tour += dt * B.tourne * (1 + 1.6 * u)
		-- Elle se tord : chaque axe gonfle à son tour.
		local d = B.tord * (1 - serre)
		local k = V(1 + d * math.sin(t * 3.1) + d * 0.5 * math.sin(t * 7.3), 1 + d * math.sin(t * 2.6 + 2.1) + d * 0.5 * math.sin(t * 6.1 + 1), 1 + d * math.sin(t * 3.7 + 4) + d * 0.5 * math.sin(t * 8.2 + 3))
		local k2 = V(k.Y, k.Z, k.X)
		local cf = CFrame.new(place)
		local plein = Maths.plage(u, 0.06, B.cache) -- la silhouette se devine, puis disparaît
		coeur.Size = V(1, 1, 1) * r * (0.9 + 0.35 * bat)
		coeur.CFrame = cf
		coeur.Transparency = math.max(0, 0.82 - 0.82 * plein - serre)
		poser(peau, cf * A(tour * 0.3, tour * 0.5, math.sin(t * 1.3) * 0.5), k * r * 0.86)
		peau.p.Transparency = math.max(0, 0.84 - 0.62 * plein - 0.2 * bat * plein - serre)
		poser(filets, cf * A(math.sin(t) * 0.6, tour, tour * 0.4), k2 * r * 0.95)
		filets.p.Transparency = 0.25 - 0.2 * plein
		if filets2 then
			poser(filets2, cf * A(tour * 0.7, -tour * 1.2, 0.8), k * r * 1.08)
			filets2.p.Transparency = 0.45 - 0.15 * bat
		end
		poser(dehors, cf * A(-tour * 0.35, -tour * 0.25, math.cos(t * 1.1) * 0.6), k2 * r * (1.12 + 0.06 * bat))
		dehors.p.Transparency = 0.9 - 0.18 * plein - 0.1 * bat
		lampe.Range = math.min(60, 24 + r * 3)
		lampe.Brightness = (if Contexte.options.flashs == true then 2 else 4) * (0.7 + 0.6 * bat + 1.4 * serre)
		-- Les arcs : ils sautent de sa surface, et remontent vers l'éclair juste après une décharge.
		self.vise = math.max(0, (self.vise or 0) - dt)
		attenteArc -= dt
		if attenteArc <= 0 then
			attenteArc = 0.05 + 0.03 * math.random()
			for i = 1, arcs.nombre do
				local dir = Maths.unite(V(math.random() - 0.5, math.random() - 0.45, math.random() - 0.5), V(0, 1, 0))
				local long = r * (0.35 + 0.75 * math.random())
				if self.vise > 0 and i <= arcs.nombre * 0.6 then
					dir = Maths.unite(V((math.random() - 0.5) * 0.9, 1, (math.random() - 0.5) * 0.9))
					long = r * (1.2 + 1.6 * math.random())
				end
				local a = place + dir * r * 0.95
				local cote = Maths.unite(dir:Cross(V(math.random() - 0.5, 0.3, math.random() - 0.5)), V(1, 0, 0))
				arcs.tracer(i, a, a + (dir + cote * 0.7 * (math.random() - 0.5) * 2) * long, 0.16, math.max(0.05, r * 0.016), if math.random() < 0.8 then 0.05 else 1)
			end
			arcs.poser()
		end
		-- La poussière et les petits cailloux sont attirés vers elle.
		aspire -= dt
		if aspire <= 0 and serre <= 0 then
			aspire = if simple then 0.16 else 0.07
			local a = math.random() * math.pi * 2
			local loin = r * (1.7 + 1.6 * math.random())
			local q = place + V(math.cos(a) * loin, (math.random() - 0.6) * r, math.sin(a) * loin)
			Effets.souffle("braise", q, 2, math.clamp(r / 5, 0.5, 3), place - q, o.eclair)
		end
	end
	function self.detruire()
		for _, x in { peau, filets, dehors, filets2 :: any } do
			if x then
				x.p:Destroy()
			end
		end
		coeur:Destroy()
		arcs.detruire()
	end
	return self
end

return Boule

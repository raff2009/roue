--!strict
-- Les pièces rigides des titans jouables (squelette de la transformation, armes du Titan Marteau d'armes)
-- et leurs autres peaux (muscles à nu, armure fissurée, armure brisée, skins de la boutique).
-- Comme pour les titans : d'abord ce que l'INSTALLER a enregistré, sinon les copies rangées dans le jeu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modeles = require(script.Parent.Modeles)
local Images = require(script.Parent.Images)
local Effets = require(script.Parent.Effets)
local Maths = require(ReplicatedStorage:WaitForChild("Vertige").Commun.Maths)
local Butin = require(ReplicatedStorage.Vertige.Config.Boutique) :: any
local CT = require(ReplicatedStorage.Vertige.Config.Titans)
local dossier = ReplicatedStorage:WaitForChild("Modeles")
local Pieces = {}
local V = Vector3.new
local Liste = require(ReplicatedStorage.Vertige.Commun.PiecesTitans)
local BASE = Liste.Taille
Pieces.Formes, Pieces.Peaux = Liste.Formes, Liste.Peaux
local LUEURS = Liste.Lueurs
-- Les pièces du décor (« d_… ») sont déjà à leur vraie taille ; les autres sont faites dix fois plus grandes.
local function base(nom: string): number
	return if string.sub(nom, 1, 2) == "d_" then 1 else BASE
end

type Gabarit = { p: BasePart?, taille: Vector3, centre: Vector3 }
local gabarits: { [string]: Gabarit } = {}
local enCours: { [string]: boolean } = {}

local function installe(nom: string): Instance?
	local d = dossier:FindFirstChild("Pieces")
	return d and d:FindFirstChild(nom)
end

-- Prépare une forme. Peut attendre.
function Pieces.preparer(nom: string): Gabarit
	while enCours[nom] do
		task.wait()
	end
	local g = gabarits[nom]
	if g then
		return g
	end
	enCours[nom] = true
	local p: BasePart? = nil
	local centre = V()
	local range = installe("objet_" .. nom)
	if range and range:IsA("BasePart") then
		p = range
		centre = (range:GetAttribute("Centre") or V()) :: Vector3
	else
		local function construire(): (any, any)
			local b = Images.lire("objet_" .. nom .. "_forme")
			if not b then
				error("données absentes", 0)
			end
			local mesh, ce = Modeles.forme(b, base(nom))
			local r = Modeles.pieceFigee(mesh, 3)
			r.Anchored = true
			r.CanCollide, r.CanQuery, r.CanTouch = false, false, false
			r.DoubleSided = true
			return r, ce
		end
		local ok, q, c
		for essai = 1, 3 do
			ok, q, c = pcall(construire)
			if ok or not string.find(tostring(q), "mémoire", 1, true) then
				break
			end
			task.wait(essai) -- plus de place pour l'instant : on laisse les autres finir
		end
		if ok then
			p, centre = q, c
		end
	end
	local n: Gabarit = { p = p, taille = if p then p.Size else V(), centre = centre }
	gabarits[nom] = n
	enCours[nom] = nil
	return n
end
function Pieces.pret(nom: string): boolean
	return gabarits[nom] ~= nil and gabarits[nom].p ~= nil
end

-- La forme si elle est déjà prête (sans attendre), pour les fichiers qui gèrent eux-mêmes leurs exemplaires.
function Pieces.gabarit(nom: string): Gabarit?
	return gabarits[nom]
end

-- Un exemplaire d'une forme, ou rien si elle n'est pas disponible.
function Pieces.creer(nom: string, couleur: Color3, matiere: Enum.Material?): any
	local g = Pieces.preparer(nom)
	if not g.p then
		return nil
	end
	local p = (g.p :: BasePart):Clone()
	p.Name = nom
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.Anchored, p.CastShadow = true, false
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p:SetAttribute("Forme", nom)
	p.Parent = Effets.dossier
	return { p = p, taille = g.taille / base(nom), centre = g.centre / base(nom) }
end
-- Pose une pièce : `cf` est l'origine de la forme, `k` sa taille dans chaque sens.
function Pieces.poser(x: any, cf: CFrame, k: Vector3)
	x.p.Size = V(math.max(0.05, x.taille.X * k.X), math.max(0.05, x.taille.Y * k.Y), math.max(0.05, x.taille.Z * k.Z))
	x.p.CFrame = cf * CFrame.new(x.centre * k)
end

-------------------------------------------------------------- Peaux
local peaux: { [string]: any } = {}
-- Prépare une peau. Renvoie de quoi la poser, ou rien.
function Pieces.peau(nom: string): ((MeshPart) -> ())?
	while enCours["peau " .. nom] do
		task.wait()
	end
	if peaux[nom] == nil then
		enCours["peau " .. nom] = true
		local range = installe("peau_" .. nom)
		local a = range and range:FindFirstChildOfClass("SurfaceAppearance")
		if a then
			peaux[nom] = function(p: MeshPart)
				a:Clone().Parent = p
			end
		else
			local ok, f = pcall(function(): any
				local skin = Butin.Objets[nom]
				if skin then
					-- Un skin de la boutique : la peau du titan, repeinte.
					local b = Images.lire("titan_" .. skin.titan .. "_image") or Images.lire("titan_" .. (CT.Modeles[skin.titan].provisoire or "") .. "_image")
					if not b then
						error("données absentes", 0)
					end
					return Modeles.texture(Images.repeindre(b, Images.peinture(skin.look)), if skin.look.braises then Images.repeindre(b, Images.braises(skin.look)) else nil)
				end
				local b = Images.lire("peau_" .. nom .. "_image")
				local l = if LUEURS[nom] then Images.lire("peau_" .. LUEURS[nom] .. "_image") else nil
				return if b then Modeles.texture(b, l) else error("données absentes", 0)
			end)
			peaux[nom] = if ok then f else false
		end
		enCours["peau " .. nom] = nil
	end
	return if peaux[nom] then peaux[nom] else nil
end

-------------------------------------------------------------- Squelette d'un titan
-- { forme, os de départ, os d'arrivée, largeur }
local MEMBRES: { { any } } = {
	{ "os_long", "epauleG", "coudeG", 1 }, { "os_long", "epauleD", "coudeD", 1 }, { "os_double", "coudeG", "poignetG", 1 }, { "os_double", "coudeD", "poignetD", 1 },
	{ "os_long", "hancheG", "genouG", 1.15 }, { "os_long", "hancheD", "genouD", 1.15 }, { "os_double", "genouG", "chevilleG", 1.1 }, { "os_double", "genouD", "chevilleD", 1.1 },
}
local ORDRE_MONTE: { [string]: number } = { os_pied = 0, os_double = 0.22, os_long = 0.4, os_bassin = 0.5, os_cage = 0.62, os_main = 0.55, os_crane = 0.8 }
local OS_BLANC = Color3.fromRGB(232, 218, 188)

-- Les os se forment du sol vers la tête, autour du squelette du corps. À appeler à chaque image avec u de 0 à 1.
function Pieces.squelette(corps: any): any
	local liste: { any } = {}
	local function ajouter(forme: string, faire: () -> (CFrame, Vector3), depart: number?)
		local x = Pieces.creer(forme, OS_BLANC, Enum.Material.Neon)
		if x then
			table.insert(liste, { x = x, faire = faire, depart = depart or ORDRE_MONTE[forme] })
		end
	end
	local s = corps.s
	local H = corps.taille
	for _, m in MEMBRES do
		local forme, a, b, large = m[1], m[2], m[3], m[4]
		local jambe = string.sub(a, 1, 1) == "h" or string.sub(a, 1, 1) == "g"
		ajouter(forme, function()
			local A, B: Vector3 = corps:os(a), corps:os(b).Position
			local l = (B - A.Position).Magnitude
			local haut = Maths.unite(A.Position - B, V(0, 1, 0))
			local cf = CFrame.fromMatrix(A.Position, Maths.unite(A.RightVector - haut * A.RightVector:Dot(haut), A.RightVector), haut)
			return cf, V(l * large, l, l * large)
		end, if jambe then (if forme == "os_long" then 0.36 else 0.2) else (if forme == "os_long" then 0.6 else 0.66))
	end
	for _, c in { "G", "D" } do
		ajouter("os_main", function()
			local l = s.longueurs.main * 1.12
			return corps:os("poignet" .. c) * CFrame.new(0, -l * 0.02, 0), V(if c == "G" then l * 0.8 else -l * 0.8, l, l * 0.8)
		end, 0.7)
		ajouter("os_pied", function()
			local l = H * 0.135
			return CFrame.new(corps:os("cheville" .. c).Position) * corps:os("cheville" .. c).Rotation, V(l, l * 0.95, l)
		end)
	end
	ajouter("os_bassin", function()
		local l = (corps:os("hancheG").Position - corps:os("hancheD").Position).Magnitude * 1.5
		return corps:os("bassin"), V(l, l * 0.9, l * 0.9)
	end)
	ajouter("os_cage", function()
		local a, b: Vector3 = corps:os("colonne"), corps:os("cou").Position
		local l = (b - a.Position).Magnitude
		local haut = Maths.unite(b - a.Position, V(0, 1, 0))
		local d = corps:os("buste").RightVector
		return CFrame.fromMatrix(a.Position, Maths.unite(d - haut * d:Dot(haut), d), haut), V(l * 0.98, l, l * 0.92)
	end)
	ajouter("os_crane", function()
		local t = corps:os("tete")
		local top = (s.bouts.tete or V(0, H * 0.1, 0)).Y
		local h = math.clamp((top - s.oeil.Y) * 2.05, H * 0.08, H * 0.16)
		return t * CFrame.new(0, top - h * 1.02, s.oeil.Z * 0.2), V(h * 0.98, h, h * 0.98)
	end)
	local self = { liste = liste }
	function self.avancer(u: number, froid: number)
		for _, m in liste do
			local v = math.clamp((u - m.depart * 0.72) / 0.28, 0, 1)
			local cf, k = m.faire()
			local e = if v <= 0 then 0.001 else Maths.elastique(v)
			-- L'os pousse depuis son articulation, encore brûlant, puis blanchit.
			Pieces.poser(m.x, cf, V(k.X * (0.3 + 0.7 * e), k.Y * math.min(1, e), k.Z * (0.3 + 0.7 * e)))
			m.x.p.Transparency = if v <= 0 then 1 else 0
			local chaud = 1 - Maths.plage(froid, 0, 1)
			m.x.p.Material = if chaud > 0.35 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			m.x.p.Color = OS_BLANC:Lerp(Color3.fromRGB(255, 206, 104), chaud)
		end
	end
	function self.montrer(o: number)
		for _, m in liste do
			m.x.p.Transparency = math.max(m.x.p.Transparency, 1 - o)
		end
	end
	function self.detruire()
		for _, m in liste do
			m.x.p:Destroy()
		end
		table.clear(liste)
	end
	return self
end

-- Préparées en douceur après les titans, pour que la première transformation n'attende rien.
function Pieces.precharger()
	for _, n in Pieces.Formes do
		Pieces.preparer(n)
		task.wait()
	end
end

return Pieces

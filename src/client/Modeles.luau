--!strict
-- Charge tes modèles 3D de titans et de sérums. Trois sources, dans cet ordre :
--   A. « importé » : enregistrés sur ton compte par ServerStorage > INSTALLER, ou importés avec File > Import (voir Imports).
--   B. « intégré » : les mêmes modèles, rangés dans le fichier de jeu et reconstruits au démarrage.
--      Roblox le refuse dans un jeu enregistré ou publié tant que « Allow Mesh / Image APIs » n'est pas activé.
--   C. un mannequin, si ni A ni B ne marchent : dans Studio, l'accueil explique alors quoi faire.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vertige = ReplicatedStorage:WaitForChild("Vertige")
local Rigs = require(Vertige.Commun.Rigs) :: any
local Squelette = require(Vertige.Commun.Squelette)
local Animateur = require(Vertige.Commun.Animateur)
local CT = require(Vertige.Config.Titans)
local Contexte = require(script.Parent.Contexte)
local Images = require(script.Parent.Images)
local dossier = ReplicatedStorage:WaitForChild("Modeles")
local Modeles = {}
local V = Vector3.new
local TAILLE = 54 -- taille des gabarits

export type Visuel = {
	modele: Model, pieces: { BasePart }, os: { Bone }, repos: { CFrame }, relatif: CFrame, bassin: Vector3, appuis: { CFrame },
	mannequin: boolean, visibles: { BasePart }, transforme: { CFrame }, apparences: { SurfaceAppearance }, echelle: number,
}
type Gabarit = { modele: Model?, source: string }
local gabarits: { [string]: Gabarit } = {}
Modeles.raison = "" -- pourquoi un modèle manque (affiché à l'accueil, dans Studio)

local souffler, lireDonnees = Images.souffler, Images.lire

local function forme(b: buffer, hauteur: number, avecOs: string?): (any, Vector3)
	local nv, nuv, nt, nos = buffer.readu16(b, 0), buffer.readu16(b, 2), buffer.readu16(b, 4), buffer.readu16(b, 6)
	local dim = V(buffer.readf32(b, 8), buffer.readf32(b, 12), buffer.readf32(b, 16)) * hauteur
	local centre = V(buffer.readf32(b, 20), buffer.readf32(b, 24), buffer.readf32(b, 28)) * hauteur
	local mesh = AssetService:CreateEditableMesh()
	if not mesh then
		error("mémoire des modèles pleine")
	end
	local o = 32
	local sommets: { number } = table.create(nv)
	for i = 1, nv do
		local x, y, z = buffer.readu16(b, o) / 65535 - 0.5, buffer.readu16(b, o + 2) / 65535 - 0.5, buffer.readu16(b, o + 4) / 65535 - 0.5
		sommets[i] = mesh:AddVertex(V(x * dim.X, y * dim.Y, z * dim.Z)) -- centré : l'origine du maillage est le centre de la pièce
		o += 6
		if i % 200 == 0 then
			souffler()
		end
	end
	local uvs: { number } = table.create(nuv)
	for i = 1, nuv do
		uvs[i] = mesh:AddUV(Vector2.new(buffer.readu16(b, o) / 65535, buffer.readu16(b, o + 2) / 65535))
		o += 4
		if i % 400 == 0 then
			souffler()
		end
	end
	local ouv = o + nt * 6
	for i = 0, nt - 1 do
		local p, q = o + i * 6, ouv + i * 6
		local f = mesh:AddTriangle(sommets[buffer.readu16(b, p) + 1], sommets[buffer.readu16(b, p + 2) + 1], sommets[buffer.readu16(b, p + 4) + 1])
		mesh:SetFaceUVs(f, { uvs[buffer.readu16(b, q) + 1], uvs[buffer.readu16(b, q + 2) + 1], uvs[buffer.readu16(b, q + 4) + 1] })
		if i % 200 == 0 then
			souffler()
		end
	end
	o = ouv + nt * 6
	if nos > 0 and avecOs then
		local rig = Rigs[avecOs]
		local ids: { number } = {}
		for i, paire in Squelette.Ordre do
			local parent = paire[2]
			local index = if parent then table.find(Modeles.Noms, parent) else nil
			ids[i] = mesh:AddBone({ Name = paire[1], ParentId = if index then ids[index] else nil, CFrame = CFrame.new(rig.repos[paire[1]] * hauteur - centre) })
		end
		local op = o + nv * 4
		for i = 1, nv do
			local os_: { number }, poids: { number }, somme = {}, {}, 0
			for k = 0, 3 do
				local w = buffer.readu8(b, op + (i - 1) * 4 + k)
				if w > 0 then
					table.insert(os_, ids[buffer.readu8(b, o + (i - 1) * 4 + k) + 1])
					table.insert(poids, w)
					somme += w
				end
			end
			for k = 1, #poids do
				poids[k] /= somme
			end
			mesh:SetVertexBones(sommets[i], os_)
			mesh:SetVertexBoneWeights(sommets[i], poids)
			if i % 200 == 0 then
				souffler()
			end
		end
	end
	return mesh, centre
end
Modeles.forme, Modeles.TAILLE = forme, TAILLE -- servent aussi à l'installation dans Studio

-- Fige un objet construit par le code : il ne coûte ensuite pas plus cher qu'un fichier importé.
-- Un maillage avec des os ne doit pas passer par ici : figé, il ne se déforme plus.
local function figer(objet: any): (Content, boolean)
	local ok, resultat, contenu = pcall(function(): (any, any)
		return (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(objet))
	end)
	if ok and resultat == Enum.CreateContentResult.Success and contenu then
		return contenu, true
	end
	return Content.fromObject(objet), false
end

local function piece(contenu: Content): MeshPart
	return AssetService:CreateMeshPartAsync(contenu, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
end
local function maillage(nom: string, hauteur: number, os_: string?): (MeshPart, Vector3)
	local bf, bi = lireDonnees(nom .. "_forme"), lireDonnees(nom .. "_image")
	if not bf or not bi then
		error("données absentes")
	end
	local mesh, centre = forme(bf, hauteur, os_)
	local p: MeshPart
	if os_ then
		p = piece(Content.fromObject(mesh))
		if not (p :: any).HasSkinnedMesh then
			warn(`VERTIGE : « {nom} » est affiché, mais Roblox n'a pas gardé ses os : il ne pliera pas. Lance l'installation : ServerStorage > INSTALLER.`)
		end
	else
		local contenu, fige = figer(mesh)
		local ok, q = pcall(piece, contenu)
		p = if ok then q else piece(Content.fromObject(mesh))
		if ok and fige then
			mesh:Destroy()
		end
	end
	-- L'image : d'abord figée, sinon directe.
	local img = Images.construire(bi)
	local peau, fige = figer(img)
	local pose = false
	for _, essai in { peau, Content.fromObject(img) } do
		local ok, apparence = pcall(function()
			return AssetService:CreateSurfaceAppearanceAsync({ ColorMap = essai })
		end)
		if ok and apparence then
			apparence.Parent = p
			pose = true
			if fige and essai == peau then
				img:Destroy()
			end
			break
		end
	end
	if not pose then
		p.TextureContent = Content.fromObject(img)
	end
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.DoubleSided = true -- comme dans tes fichiers
	return p, centre
end

-- Ajoute le squelette à la pièce d'un titan.
function Modeles.monter(id: string, p: MeshPart, centre: Vector3): Model
	p.Name = "Corps"
	local rig = Rigs[id]
	local os_: { [string]: Bone } = {}
	for _, paire in Squelette.Ordre do
		local nom = paire[1] :: string
		local parent = paire[2]
		local b = Instance.new("Bone")
		b.Name = nom
		local ici = rig.repos[nom] * TAILLE
		b.CFrame = CFrame.new(if parent then ici - rig.repos[parent] * TAILLE else ici - centre)
		b.Parent = if parent then os_[parent] else p
		os_[nom] = b
	end
	local m = Instance.new("Model")
	m.Name = id
	p.Parent = m
	m.PrimaryPart = p
	return m
end

local function construireTitan(id: string): Model
	local p, centre = maillage("titan_" .. id, TAILLE, id)
	return Modeles.monter(id, p, centre)
end

-- Mannequin : une capsule par os. Sert seulement si le vrai modèle manque.
local function construireMannequin(id: string): Model
	local m = Instance.new("Model")
	m.Name = id
	local modele = CT.Modeles[id]
	local s = Squelette.creer(TAILLE, Rigs[id])
	for i, o in s.os do
		local bout: Vector3? = nil
		for _, e in s.os do
			if e.parent == i and (o.nom ~= "bassin" and o.nom ~= "buste" or e.nom == "colonne" or e.nom == "cou") then
				bout = e.decalage
				break
			end
		end
		local v = bout or V(0, if o.nom == "tete" then TAILLE * 0.05 else -TAILLE * 0.02, 0)
		local r = s.rayons[i]
		local p = Instance.new("Part")
		p.Name = o.nom
		p.Size = V(r * 1.7, math.max(r * 1.6, v.Magnitude + r * 0.9), r * 1.7)
		p.Color = modele.matiere
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		local forme_ = Instance.new("SpecialMesh")
		forme_.MeshType = Enum.MeshType.Sphere
		forme_.Parent = p
		p:SetAttribute("Appui", CFrame.new(v / 2) * Squelette.tourner(V(0, 1, 0), v))
		p.Parent = m
	end
	m.PrimaryPart = m:FindFirstChild("bassin") :: BasePart
	return m
end

Modeles.Noms = {} :: { string }
for _, paire in Squelette.Ordre do
	table.insert(Modeles.Noms, paire[1])
end

-- Les os du modèle, dans l'ordre du squelette. L'importateur de Studio peut retirer un petit os (doigt, orteil) :
-- on en remet alors un vide à sa place. Les grands os, eux, sont obligatoires.
local PETITS = { doigts = true, phalange = true, pouce = true, orteil = true, poignet = true, cheville = true }
local function trouverOs(m: Model): { Bone }?
	local liste: { Bone } = {}
	for i, nom in Modeles.Noms do
		local b = m:FindFirstChild(nom, true)
		if b and b:IsA("Bone") then
			liste[i] = b
		elseif PETITS[string.sub(nom, 1, -2)] then
			local vide = Instance.new("Bone")
			vide.Name = nom
			vide.Parent = liste[table.find(Modeles.Noms, Squelette.Ordre[i][2] :: string) :: number]
			liste[i] = vide
		else
			return nil
		end
	end
	return liste
end

-- Prépare un titan. Peut attendre : à lancer dans une tâche à part.
function Modeles.preparer(id: string): Gabarit
	local deja = gabarits[id]
	if deja then
		while deja.source == "en cours" do
			task.wait()
		end
		return deja
	end
	local g: Gabarit = { modele = nil, source = "en cours" }
	gabarits[id] = g
	-- Le serveur range d'abord les modèles importés à leur place.
	local limite = os.clock() + 8
	while not dossier:GetAttribute("Pret") and os.clock() < limite do
		task.wait()
	end
	local importe = dossier:FindFirstChild(id)
	if importe and importe:IsA("Model") and trouverOs(importe) then
		local copie = importe:Clone()
		for _, d in copie:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			end
		end
		g.modele, g.source = copie, "importé"
		return g
	end
	local ok, m = pcall(construireTitan, id)
	if ok then
		g.modele, g.source = m, "intégré"
		return g
	end
	Modeles.raison = tostring(m)
	warn(`VERTIGE : ton titan « {id} » n'est pas chargé ({m}). Arrête l'essai, puis colle dans la barre de commande : require(game.ServerStorage.INSTALLER)()`)
	g.modele, g.source = construireMannequin(id), "mannequin"
	return g
end

function Modeles.source(id: string): string
	local g = gabarits[id]
	return if g then g.source else "absent"
end
function Modeles.pret(id: string): boolean
	local g = gabarits[id]
	return g ~= nil and g.source ~= "en cours"
end

-- Un exemplaire du titan, à la taille voulue.
function Modeles.creer(id: string, taille: number): Visuel
	local g = Modeles.preparer(id)
	local m = (g.modele :: Model):Clone()
	local v: Visuel = { modele = m, pieces = {}, os = {}, repos = {}, relatif = CFrame.identity, bassin = Vector3.zero, appuis = {}, mannequin = g.source == "mannequin", visibles = {}, transforme = {}, apparences = {}, echelle = taille / TAILLE }
	-- Les pièces cachées que Studio ajoute à l'import doivent le rester.
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(v.visibles, d)
		end
	end
	if v.mannequin then
		m:ScaleTo(taille / TAILLE)
		for i, nom in Modeles.Noms do
			local p = m:FindFirstChild(nom) :: BasePart
			v.pieces[i] = p
			local a = p:GetAttribute("Appui") :: CFrame
			v.appuis[i] = CFrame.new(a.Position * (taille / TAILLE)) * a.Rotation
		end
		return v
	end
	local os_ = trouverOs(m) :: { Bone }
	local index: { [string]: Bone } = {}
	for i, b in os_ do
		index[Modeles.Noms[i]] = b
	end
	-- Hauteur réelle du modèle importé, lue sur le squelette : l'échelle de l'import n'a pas d'importance.
	local rig = Rigs[id].repos
	local mesure = (index.tete.WorldPosition - index.bassin.WorldPosition).Magnitude
	local voulu = (rig.tete - rig.bassin).Magnitude * taille
	m:ScaleTo(m:GetScale() * voulu / math.max(mesure, 1e-3))
	-- Repère du modèle lu sur les os : le haut, la droite, puis l'avant (vers -Z).
	local haut = (index.tete.WorldPosition - index.bassin.WorldPosition).Unit
	local droite = index.epauleD.WorldPosition - index.epauleG.WorldPosition
	droite = (droite - haut * droite:Dot(haut)).Unit
	local repere = CFrame.fromMatrix(Vector3.zero, droite, haut, droite:Cross(haut))
	-- Les vraies hanches sont légèrement devant ou derrière la tête : on corrige cette pente.
	local a = rig.tete - rig.bassin
	repere = repere * CFrame.Angles(math.atan2(a.Z, a.Y), 0, 0):Inverse()
	local racine = index.bassin:FindFirstAncestorWhichIsA("BasePart") :: BasePart
	v.pieces = { racine }
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d ~= racine then
			table.insert(v.pieces, d)
		elseif d:IsA("SurfaceAppearance") then
			table.insert(v.apparences, d)
		end
	end
	local inv = repere:Inverse()
	v.relatif = inv * racine.CFrame.Rotation
	v.bassin = racine.CFrame:PointToObjectSpace(index.bassin.WorldPosition)
	for i, b in os_ do
		v.repos[i] = inv * b.WorldCFrame.Rotation
	end
	for i, p in v.pieces do
		v.appuis[i] = racine.CFrame:ToObjectSpace(p.CFrame)
	end
	v.os = os_
	return v
end

-- Donne au modèle la pose calculée. `monde` vient de l'Animateur.
function Modeles.poser(v: Visuel, s: any, racine: CFrame, monde: { CFrame })
	if v.mannequin then
		for i, p in v.pieces do
			p.CFrame = monde[i] * v.appuis[i]
		end
		return
	end
	local rot = racine.Rotation * v.relatif
	local base = CFrame.new(monde[1].Position) * rot * CFrame.new(-v.bassin)
	for i, p in v.pieces do
		p.CFrame = base * v.appuis[i]
	end
	Animateur.transformer(s, racine, monde, v.repos, v.transforme)
	for i, b in v.os do
		b.Transform = v.transforme[i]
	end
end

function Modeles.transparence(v: Visuel, t: number)
	for _, p in v.visibles do
		p.Transparency = t
	end
end
function Modeles.teinter(v: Visuel, c: Color3)
	for _, a in v.apparences do
		a.Color = c
	end
	if v.mannequin then
		for _, p in v.pieces do
			p.Color = c
		end
	end
end

-- Le sérum : ta seringue 3D, ou un tube lumineux si elle manque. Aiguille vers -Y, longueur 1.
local serums: { [string]: BasePart } = {}
local enCours: { [string]: boolean } = {}
function Modeles.serum(id: string, longueur: number): BasePart
	local g = serums[id]
	if not g and not enCours[id] then
		enCours[id] = true
		local importe = dossier:FindFirstChild("serum_" .. id)
		local p = importe and (if importe:IsA("BasePart") then importe else importe:FindFirstChildWhichIsA("BasePart", true)) :: BasePart?
		if p then
			g = p:Clone()
		else
			local ok, q = pcall(function(): BasePart
				return (maillage("serum_" .. id, 1))
			end)
			if ok then
				g = q
			end
		end
		if g then
			serums[id] = g
		end
	end
	if g then
		local c = g:Clone()
		local k = longueur / math.max(c.Size.X, c.Size.Y, c.Size.Z)
		c.Size *= k
		c.Anchored = true
		c.CanCollide, c.CanQuery, c.CanTouch = false, false, false
		return c
	end
	local p = Instance.new("Part")
	p.Size = V(longueur * 0.16, longueur, longueur * 0.16)
	p.Material = Enum.Material.Glass
	p.Color = require(Vertige.Config.Formes).Formes[id].couleur
	p.Transparency = 0.2
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	return p
end

function Modeles.precharger(suivi: ((number, number) -> ())?)
	local ids = { "assaillant", "feminin", "cuirasse", "colossal" }
	for i, id in ids do
		Modeles.preparer(id)
		if suivi then
			suivi(i, #ids)
		end
	end
	local manquants: { string } = {}
	for _, id in ids do
		if Modeles.source(id) == "mannequin" then
			table.insert(manquants, id)
		end
	end
	Contexte.dire("modeles", manquants, Modeles.raison)
	for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "bestial" } do
		Modeles.serum(id, 1):Destroy()
		task.wait()
	end
end

return Modeles

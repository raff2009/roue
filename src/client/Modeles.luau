--!strict
-- Charge tes modèles 3D de titans et de sérums. Trois sources, dans cet ordre :
--   A. « importé » : enregistrés sur ton compte par ServerStorage > INSTALLER, ou importés avec File > Import (voir Imports).
--   B. « intégré » : les mêmes modèles, rangés dans le fichier de jeu et reconstruits au démarrage.
--      Roblox le refuse dans un jeu enregistré ou publié tant que « Allow Mesh / Image APIs » n'est pas activé.
--      Le corps se plie d'un seul tenant. Si Roblox refuse les os, le même modèle est découpé aux articulations : il bouge quand même.
-- Si aucune ne marche, rien ne remplace le titan : la partie ne se lance pas et, dans Studio, l'accueil dit quoi faire.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vertige = ReplicatedStorage:WaitForChild("Vertige")
local Rigs = require(Vertige.Commun.Rigs) :: any
local Squelette = require(Vertige.Commun.Squelette)
local Animateur = require(Vertige.Commun.Animateur)
local Contexte = require(script.Parent.Contexte)
local Images = require(script.Parent.Images)
local Atelier = require(script.Parent.Atelier)
local CT = require(Vertige.Config.Titans)
local dossier = ReplicatedStorage:WaitForChild("Modeles")
local Modeles = {}
local V = Vector3.new
local TAILLE = 54 -- taille des gabarits

export type Visuel = {
	modele: Model, pieces: { BasePart }, os: { Bone }, repos: { CFrame }, relatif: CFrame, bassin: Vector3, appuis: { CFrame },
	fins: { Bone }, rig: any, transformeFins: { CFrame },
	morceaux: boolean, repere: { number }, visibles: { BasePart }, transforme: { CFrame }, apparences: { SurfaceAppearance }, echelle: number,
}
-- maille : le maillage modifiable dont il a besoin pour rester à l'écran (il occupe la réserve de Roblox) ; vivants : ses exemplaires en jeu.
type Gabarit = { modele: Model?, source: string, maille: any?, vivants: number, vu: number, court: boolean? }
local gabarits: { [string]: Gabarit } = {}
Modeles.Noms = {} :: { string }
for _, paire in Squelette.Ordre do
	table.insert(Modeles.Noms, paire[1])
end
Modeles.raison = "" -- pourquoi un modèle manque (affiché à l'accueil, dans Studio)

local souffler, lireDonnees = Images.souffler, Images.lire

-- Tous les os d'un modèle : ceux du corps, puis les os fins (doigts, visage, cheveux).
local TOUS: { { nom: string, parent: string? } } = {}
for _, paire in Squelette.Ordre do
	table.insert(TOUS, { nom = paire[1] :: string, parent = paire[2] })
end
for _, f in Squelette.Fins do
	table.insert(TOUS, { nom = f.nom, parent = f.parent })
end
local function placeOs(rig: any, nom: string): Vector3
	return rig.repos[nom] or rig.fins[nom]
end
export type Os = { nom: string, parent: string?, place: Vector3 } -- place : pour une taille de 1
-- Les os d'un titan jouable, dans l'ordre du modèle.
function Modeles.osDe(id: string): { Os }
	local liste: { Os } = {}
	for i, o in TOUS do
		liste[i] = { nom = o.nom, parent = o.parent, place = placeOs(Rigs[id], o.nom) }
	end
	return liste
end

-- Écrit la forme rangée dans `b` dans un maillage neuf.
local function remplir(mesh: any, b: buffer, hauteur: number, avecOs: { Os }?): Vector3
	local nv, nuv, nt, nos = buffer.readu16(b, 0), buffer.readu16(b, 2), buffer.readu16(b, 4), buffer.readu16(b, 6)
	local dim = V(buffer.readf32(b, 8), buffer.readf32(b, 12), buffer.readf32(b, 16)) * hauteur
	local centre = V(buffer.readf32(b, 20), buffer.readf32(b, 24), buffer.readf32(b, 28)) * hauteur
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
		local ids: { number } = {}
		local numero: { [string]: number } = {}
		for i, o_ in avecOs do
			local index = if o_.parent then numero[o_.parent] else nil
			numero[o_.nom] = i
			-- « Virtual » est obligatoire : sans lui, Roblox refuse l'os et tout le titan avec.
			local os_: any = { Name = o_.nom, CFrame = CFrame.new(o_.place * hauteur - centre), Virtual = false }
			if index then
				os_.ParentId = ids[index]
				ids[i] = mesh:AddBone(os_)
			else
				local ok, id = pcall(function(): number
					return mesh:AddBone(os_)
				end)
				if not ok then
					os_.ParentId = 0 -- 0 = pas de parent
					id = mesh:AddBone(os_)
				end
				ids[i] = id
			end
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
	return centre
end
-- Le maillage, centré sur sa pièce, et la place de ce centre. À jeter ensuite (voir Atelier).
local function forme(b: buffer, hauteur: number, avecOs: { Os }?): (any, Vector3)
	local mesh = Atelier.maillage()
	local ok, r = pcall(remplir, mesh, b, hauteur, avecOs)
	if not ok then
		Atelier.jeter(mesh)
		error(r, 0)
	end
	return mesh, r
end
-- La partie du modèle portée par un seul os, avec un peu de marge aux articulations pour qu'aucun trou ne s'ouvre.
-- Un triangle est gardé par l'os qui le porte le plus, et par ses voisins qui en portent chacun des trois sommets.
local PART = 0.2 * 255
local PORTEUR: { number } = {} -- pour chaque os fin, l'os du corps qui le porte
for i, o in TOUS do
	local n = o.nom
	local p = o.parent
	while i > #Squelette.Ordre and p and not table.find(Modeles.Noms, n) do
		n = p
		p = nil
		for _, q in TOUS do
			if q.nom == n then
				p = q.parent
			end
		end
	end
	PORTEUR[i] = table.find(Modeles.Noms, n) or i
end
local function morceau(b: buffer, hauteur: number, os_: number, porteur: { number }?): (any, Vector3)
	local PORTEUR = porteur or PORTEUR
	local nv, nuv, nt = buffer.readu16(b, 0), buffer.readu16(b, 2), buffer.readu16(b, 4)
	local dim = V(buffer.readf32(b, 8), buffer.readf32(b, 12), buffer.readf32(b, 16)) * hauteur
	local centre = V(buffer.readf32(b, 20), buffer.readf32(b, 24), buffer.readf32(b, 28)) * hauteur
	local os0 = 32 + nv * 6
	local tri = os0 + nuv * 4
	local tuv = tri + nt * 6
	local quels = tuv + nt * 6
	local poids = quels + nv * 4
	local porte: { number } = table.create(nv, 0)
	for i = 0, nv - 1 do
		for k = 0, 3 do
			if PORTEUR[buffer.readu8(b, quels + i * 4 + k) + 1] == os_ then
				porte[i + 1] += buffer.readu8(b, poids + i * 4 + k)
			end
		end
	end
	local function premier(a1: number, a2: number, a3: number): boolean
		local mien = porte[a1 + 1] + porte[a2 + 1] + porte[a3 + 1]
		if mien == 0 then
			return false
		end
		local total: { [number]: number } = {}
		for _, i in { a1, a2, a3 } do
			for k = 0, 3 do
				local o = PORTEUR[buffer.readu8(b, quels + i * 4 + k) + 1] - 1
				total[o] = (total[o] or 0) + buffer.readu8(b, poids + i * 4 + k)
			end
		end
		for o, t in total do
			if t > mien or (t == mien and o < os_ - 1) then
				return false
			end
		end
		return true
	end
	local function point(i: number): Vector3
		local o = 32 + i * 6
		return V((buffer.readu16(b, o) / 65535 - 0.5) * dim.X, (buffer.readu16(b, o + 2) / 65535 - 0.5) * dim.Y, (buffer.readu16(b, o + 4) / 65535 - 0.5) * dim.Z)
	end
	-- D'abord les triangles gardés et leur centre, pour que la pièce soit bien posée sur son milieu.
	local gardes: { number } = {}
	local bas, haut = V(1, 1, 1) * math.huge, V(1, 1, 1) * -math.huge
	for t = 0, nt - 1 do
		local a1, a2, a3 = buffer.readu16(b, tri + t * 6), buffer.readu16(b, tri + t * 6 + 2), buffer.readu16(b, tri + t * 6 + 4)
		if math.min(porte[a1 + 1], porte[a2 + 1], porte[a3 + 1]) >= PART or premier(a1, a2, a3) then
			table.insert(gardes, t)
			for _, i in { a1, a2, a3 } do
				local p = point(i)
				bas, haut = bas:Min(p), haut:Max(p)
			end
		end
	end
	souffler()
	if #gardes < 4 then
		return nil, V()
	end
	local mesh = Atelier.maillage()
	local milieu = (bas + haut) / 2
	local sommets: { [number]: number }, uvs: { [number]: number } = {}, {}
	for n, t in gardes do
		local ids, us = {}, {}
		for k = 0, 2 do
			local i, u = buffer.readu16(b, tri + t * 6 + k * 2), buffer.readu16(b, tuv + t * 6 + k * 2)
			local s, w = sommets[i], uvs[u]
			if not s then
				s = mesh:AddVertex(point(i) - milieu)
				sommets[i] = s
			end
			if not w then
				w = mesh:AddUV(Vector2.new(buffer.readu16(b, os0 + u * 4) / 65535, buffer.readu16(b, os0 + u * 4 + 2) / 65535))
				uvs[u] = w
			end
			ids[k + 1], us[k + 1] = s, w
		end
		mesh:SetFaceUVs(mesh:AddTriangle(ids[1], ids[2], ids[3]), us)
		if n % 200 == 0 then
			souffler()
		end
	end
	return mesh, centre + milieu
end
Modeles.forme, Modeles.morceau, Modeles.TAILLE = forme, morceau, TAILLE -- servent aussi à l'installation dans Studio et aux titans ennemis

local function piece(contenu: Content): MeshPart
	return AssetService:CreateMeshPartAsync(contenu, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
end
-- Un maillage sans os devient une pièce, au plus léger : figé, sinon réduit à sa taille exacte.
-- `reste` : constructions encore possibles à laisser derrière soi quand Roblox refuse de figer (le décor passe après les titans).
-- Le deuxième résultat est le maillage à garder tant que la pièce sert (rien si elle est figée).
local function pieceFigee(mesh: any, reste: number?): (MeshPart, any)
	local fige = Atelier.figer(mesh)
	if fige then
		local ok, q = pcall(piece, fige)
		if ok then
			Atelier.jeter(mesh)
			return q, nil
		end
	end
	local petit = Atelier.reduire(mesh)
	if petit then
		local ok, q = pcall(piece, Content.fromObject(petit))
		Atelier.jeter(mesh)
		if ok and Atelier.place(reste) then
			return q, petit
		end
		petit:Destroy()
	else
		Atelier.jeter(mesh)
	end
	error("mémoire des modèles pleine", 0)
end

-- Roblox met parfois un instant à reconnaître le squelette d'un nouveau maillage.
local function aSesOs(p: MeshPart): boolean
	local fin = os.clock() + 1.5
	while not (p :: any).HasSkinnedMesh and os.clock() < fin do
		task.wait()
	end
	return (p :: any).HasSkinnedMesh
end

-- Une pièce qui se plie avec son squelette, sans vider la réserve de Roblox. Trois façons, de la plus légère à la plus lourde :
--   figée (gratuite, mais Roblox y perd souvent le squelette), réduite à sa taille exacte, ou entière (rare : près de 10 Mo).
-- La première qui garde le squelette sert ensuite pour tous. Sans place, une erreur : l'appelant découpe alors le corps aux articulations.
local voies = { os = true, figee = true, reduite = true }
local familles: { [any]: string } = {} -- maillages gardés entiers : ils comptent dans `entiers` jusqu'à ce qu'on les range
local ENTIERS: { [string]: number } = { titan = 2, corps = 2, tete = 0, habitant = 0 } -- pièces gardées entières, au plus
local entiers: { [string]: number } = {}
-- Le troisième résultat est le maillage à garder tant que la pièce sert (rien si elle est figée).
function Modeles.pieceSouple(b: buffer, hauteur: number, liste: { Os }, famille: string): (MeshPart, Vector3, any)
	if not voies.os then
		error("Roblox refuse les squelettes", 0)
	end
	local ok, mesh, centre = pcall(forme, b, hauteur, liste)
	if not ok then
		if string.find(tostring(mesh), "mémoire", 1, true) == nil then
			voies.os = false
		end
		error(mesh, 0)
	end
	-- Rend la pièce si le squelette est toujours là, faux s'il est perdu, rien si Roblox a refusé.
	local function essayer(contenu: Content): (MeshPart | boolean)?
		local bien, p = pcall(piece, contenu)
		if not bien then
			return nil
		end
		if aSesOs(p) then
			return p
		end
		p:Destroy()
		return false
	end
	if voies.figee then
		local fige = Atelier.figer(mesh)
		local p = if fige then essayer(fige) else nil
		if typeof(p) == "Instance" then
			Atelier.jeter(mesh)
			return p :: MeshPart, centre, nil
		elseif p == false then
			voies.figee = false
		end
	end
	if voies.reduite then
		local petit = Atelier.reduire(mesh)
		local p = if petit then essayer(Content.fromObject(petit)) else nil
		if typeof(p) == "Instance" then
			Atelier.jeter(mesh)
			-- Les titans, jouables ou ennemis, passent avant les habitants et le décor.
			if Atelier.place(if famille == "habitant" and not Atelier.fige then 2 else 1) then
				return p :: MeshPart, centre, petit
			end
			(p :: MeshPart):Destroy()
			petit:Destroy()
			error("plus de place pour un squelette de plus", 0)
		end
		if petit then
			petit:Destroy()
		end
		if p == false then
			voies.reduite = false
		end
	end
	if (entiers[famille] or 0) < (ENTIERS[famille] or 0) then
		local p = essayer(Content.fromObject(mesh))
		if typeof(p) == "Instance" then
			if Atelier.place() then
				entiers[famille] = (entiers[famille] or 0) + 1
				familles[mesh] = famille
				Atelier.garder(mesh)
				return p :: MeshPart, centre, mesh
			end
			(p :: MeshPart):Destroy()
		elseif p == false then
			voies.os = false
		end
	end
	Atelier.jeter(mesh)
	error("squelette non reconnu", 0)
end

-- Règle une pièce et lui met la texture du modèle.
local function habiller(p: MeshPart, peau: (MeshPart) -> ())
	peau(p)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.DoubleSided = true -- comme dans tes fichiers
end

-- Prépare la texture une seule fois : la fonction renvoyée la pose sur autant de pièces qu'on veut.
-- `lueur` : une deuxième image, claire là où la peau doit briller toute seule.
local function texture(bi: buffer, lueur: buffer?): (MeshPart) -> ()
	local carte = Images.contenu(bi)
	local eclat: Content? = nil
	if lueur then
		local ok, c = pcall(Images.contenu, lueur)
		eclat = if ok then c else nil
	end
	local essais: { Content? } = if eclat then { eclat, nil } else {}
	for i = 1, #essais + 1 do
		local ok, apparence = pcall(function()
			return (AssetService :: any):CreateSurfaceAppearanceAsync({ ColorMap = carte, EmissiveMask = essais[i] })
		end)
		if ok and apparence then
			return function(p: MeshPart)
				apparence:Clone().Parent = p
			end
		end
	end
	return function(p: MeshPart)
		p.TextureContent = carte
	end
end
-- La texture d'un titan. Sans aucune place pour elle, sa couleur moyenne : un titan n'est jamais absent à cause de sa peinture.
local function peinture(id: string, bi: buffer): (MeshPart) -> ()
	local ok, f = pcall(texture, bi)
	if ok then
		return f
	end
	warn(`VERTIGE : la peinture de « {id} » n'a pas pu se charger ({f}).`)
	local c = Images.moyenne(bi)
	return function(p: MeshPart)
		p.Color = c
	end
end

local function donnees(nom: string): (buffer, buffer)
	local bf, bi = lireDonnees(nom .. "_forme"), lireDonnees(nom .. "_image")
	if not bf or not bi then
		error("données absentes", 0)
	end
	return bf, bi
end

-- Ajoute les os à une pièce, à la taille des gabarits (ou à une autre).
function Modeles.ajouterOs(p: MeshPart, centre: Vector3, liste: { Os }, taille: number?)
	local os_: { [string]: Bone } = {}
	local places: { [string]: Vector3 } = {}
	for _, o in liste do
		local b = Instance.new("Bone")
		b.Name = o.nom
		local ici = o.place * (taille or TAILLE)
		places[o.nom] = ici
		b.CFrame = CFrame.new(if o.parent then ici - places[o.parent] else ici - centre)
		b.Parent = if o.parent then os_[o.parent] else p
		os_[o.nom] = b
	end
end
-- Ajoute le squelette à la pièce d'un titan.
function Modeles.monter(id: string, p: MeshPart, centre: Vector3): Model
	p.Name = "Corps"
	Modeles.ajouterOs(p, centre, Modeles.osDe(id))
	local m = Instance.new("Model")
	m.Name = id
	p.Parent = m
	m.PrimaryPart = p
	return m
end

Modeles.piece, Modeles.pieceFigee, Modeles.habiller, Modeles.texture = piece, pieceFigee, habiller, texture
-- Rend la place d'une pièce qui ne sert pas ; faux s'il n'y en a plus. Les titans ennemis y mettent leur façon de faire.
Modeles.secours = function(): boolean
	return false
end
-- Le titan en une seule pièce qui se plie, ou le même modèle découpé aux articulations si Roblox refuse les os.
local function construireTitan(id: string): (Model, string, any)
	local bf, bi = donnees("titan_" .. id)
	-- Il faut deux chantiers libres (le neuf et sa copie réduite) : les pièces des titans ennemis qui ne servent pas, puis
	-- un titan que personne ne porte, laissent leur place.
	while not Atelier.place(2) and (Modeles.secours() or Modeles.liberer()) do
	end
	local ok, souple, centre, maille = pcall(Modeles.pieceSouple, bf, TAILLE, Modeles.osDe(id), "titan")
	if ok then
		habiller(souple, peinture(id, bi))
		return Modeles.monter(id, souple, centre), "intégré", maille
	end
	local e = souple
	warn(`VERTIGE : « {id} » est affiché en plusieurs morceaux ({e}).`)
	local m = Instance.new("Model")
	m.Name = id
	local peau: ((MeshPart) -> ())? = nil
	for i, paire in Squelette.Ordre do
		local mesh, c = morceau(bf, TAILLE, i)
		if mesh then
			local p = pieceFigee(mesh)
			peau = peau or peinture(id, bi)
			habiller(p, peau :: any)
			p.Name = paire[1]
			p:SetAttribute("Appui", CFrame.new(c - Rigs[id].repos[paire[1]] * TAILLE))
			p.Parent = m
		end
	end
	m.PrimaryPart = m:FindFirstChild("bassin") :: BasePart
	return m, "morceaux", nil
end

-- Titan absent : un squelette invisible, pour que le reste du jeu ne plante pas. Aucune forme ne le remplace à l'écran.
local function construireVide(id: string): Model
	local m = Instance.new("Model")
	m.Name = id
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
		p.Transparency = 1
		p.CastShadow = false
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p:SetAttribute("Appui", CFrame.new(v / 2))
		p.Parent = m
	end
	m.PrimaryPart = m:FindFirstChild("bassin") :: BasePart
	return m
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
		if gabarits[id] ~= deja then
			return Modeles.preparer(id) -- rangé pendant qu'on l'attendait
		end
		deja.vu = os.clock()
		-- Il avait été découpé faute de place : dès que personne ne le porte, il a droit à un nouvel essai.
		if not deja.court or deja.vivants > 0 then
			return deja
		end
	end
	local g: Gabarit = { modele = nil, source = "en cours", vivants = 0, vu = os.clock() }
	gabarits[id] = g
	-- Seuls quelques titans restent prêts : la réserve de Roblox est petite, et on n'en porte jamais six à la fois.
	while Atelier.fige and Modeles.gardes() >= CT.Gardes and Modeles.liberer() do
	end
	-- Le serveur range d'abord les modèles importés à leur place.
	local limite = os.clock() + 8
	while not dossier:GetAttribute("Pret") and os.clock() < limite do
		task.wait()
	end
	local importe = dossier:FindFirstChild(id)
	-- Modèle pas encore fourni : on emprunte celui d'un autre titan, le temps que le vrai arrive.
	local emprunt = CT.Modeles[id] and CT.Modeles[id].provisoire
	if emprunt and not importe then
		local p = Modeles.preparer(emprunt)
		g.modele, g.source = p.modele, p.source
		p.vivants += 1 -- il sert aussi ici : on ne le range plus
		return g
	end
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
	local ok, m, source, maille = pcall(construireTitan, id)
	if ok then
		g.modele, g.source, g.maille = m, source, maille
		g.court = source == "morceaux" and voies.os
		return g
	end
	Modeles.raison = tostring(m)
	warn(`VERTIGE : ton titan « {id} » n'est pas chargé : {m}`)
	g.modele, g.source = construireVide(id), "manquant"
	return g
end

-- Combien de titans occupent la réserve en ce moment.
function Modeles.gardes(): number
	local n = 0
	for _, g in gabarits do
		if g.maille then
			n += 1
		end
	end
	return n
end
-- Range le titan qui n'a pas servi depuis le plus longtemps et que personne ne porte : sa place est rendue. Faux s'il n'y en a pas.
-- Il se recharge tout seul la prochaine fois qu'on en a besoin. `sauf` : titans à garder prêts.
function Modeles.liberer(sauf: { [string]: boolean }?): boolean
	local vieux: string? = nil
	for id, g in gabarits do
		if g.maille and g.vivants <= 0 and not (sauf and sauf[id]) and (not vieux or g.vu < gabarits[vieux].vu) then
			vieux = id
		end
	end
	if not vieux then
		return false
	end
	local g = gabarits[vieux] :: Gabarit
	gabarits[vieux] = nil
	if g.modele then
		g.modele:Destroy()
	end
	local maille: any = g.maille
	local famille = familles[maille]
	if famille then
		familles[maille] = nil
		entiers[famille] -= 1
	end
	maille:Destroy()
	return true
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
local function creer(id: string, taille: number): Visuel
	local g = Modeles.preparer(id)
	local m = (g.modele :: Model):Clone()
	g.vivants += 1
	m.Destroying:Once(function()
		g.vivants -= 1
		g.vu = os.clock()
	end)
	local v: Visuel = { modele = m, fins = {}, rig = Rigs[id], transformeFins = {}, pieces = {}, os = {}, repos = {}, relatif = CFrame.identity, bassin = Vector3.zero, appuis = {}, morceaux = g.source == "manquant" or g.source == "morceaux", repere = {}, visibles = {}, transforme = {}, apparences = {}, echelle = taille / TAILLE }
	-- Les pièces cachées que Studio ajoute à l'import doivent le rester.
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(v.visibles, d)
		end
	end
	if v.morceaux then
		m:ScaleTo(taille / TAILLE)
		for i, nom in Modeles.Noms do
			local p = m:FindFirstChild(nom) :: BasePart?
			if p then
				local a = p:GetAttribute("Appui") :: CFrame
				table.insert(v.pieces, p)
				table.insert(v.appuis, CFrame.new(a.Position * (taille / TAILLE)))
				table.insert(v.repere, i)
			end
			local s = p and p:FindFirstChildOfClass("SurfaceAppearance")
			if s then
				table.insert(v.apparences, s)
			end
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
	-- Repère du modèle lu sur les os, comparé au même repère lu sur ses mesures : quel que soit le sens de l'import,
	-- et même si ses épaules ne sont pas parfaitement droites, il regarde exactement devant lui.
	local function repereDe(tete: Vector3, bassin: Vector3, epD: Vector3, epG: Vector3): CFrame
		local haut = (tete - bassin).Unit
		local droite = epD - epG
		droite = (droite - haut * droite:Dot(haut)).Unit
		return CFrame.fromMatrix(Vector3.zero, droite, haut, droite:Cross(haut))
	end
	local repere = repereDe(index.tete.WorldPosition, index.bassin.WorldPosition, index.epauleD.WorldPosition, index.epauleG.WorldPosition)
		* repereDe(rig.tete, rig.bassin, rig.epauleD, rig.epauleG):Inverse()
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
	-- Les os fins manquent parfois dans un modèle importé à la main : le corps bouge quand même, sans les doigts.
	for i, f in Squelette.Fins do
		local b = m:FindFirstChild(f.nom, true)
		if not b or not b:IsA("Bone") then
			v.fins = {}
			break
		end
		v.fins[i] = b
	end
	return v
end

function Modeles.creer(id: string, taille: number): Visuel
	local v = creer(id, taille)
	local teinte = CT.Modeles[id] and CT.Modeles[id].teinte
	if teinte then
		Modeles.teinter(v, teinte)
	end
	return v
end

-- Donne au modèle la pose calculée. `monde` vient de l'Animateur ; `anim`, s'il est là, bouge aussi les doigts et le visage.
function Modeles.poser(v: Visuel, s: any, racine: CFrame, monde: { CFrame }, anim: any?)
	if v.morceaux then
		for i, p in v.pieces do
			local o = v.repere[i]
			v.transforme[i] = monde[o] * s.aligne[o] * v.appuis[i]
		end
		workspace:BulkMoveTo(v.pieces, v.transforme, Enum.BulkMoveMode.FireCFrameChanged)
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
	if anim and #v.fins > 0 then
		Animateur.fins(anim, v.rig, v.transformeFins)
		for i, b in v.fins do
			b.Transform = v.transformeFins[i]
		end
	end
end

function Modeles.transparence(v: Visuel, t: number)
	for _, p in v.visibles do
		p.Transparency = t
	end
end
-- Change la peau du titan (muscles, armure fissurée...). Sans `poser`, il retrouve la sienne.
function Modeles.peau(v: Visuel, poser: ((MeshPart) -> ())?)
	local deja = (v :: any).propres
	local propres: { [MeshPart]: { a: SurfaceAppearance?, t: Content } } = deja or {} :: any
	if not deja then
		(v :: any).propres = propres
		for _, p in v.visibles do
			if p:IsA("MeshPart") then
				propres[p] = { a = p:FindFirstChildOfClass("SurfaceAppearance"), t = p.TextureContent }
			end
		end
	end
	table.clear(v.apparences)
	for p, x in propres do
		local ici = p:FindFirstChildOfClass("SurfaceAppearance")
		if ici and ici ~= x.a then
			ici:Destroy()
		end
		if poser then
			if x.a then
				(x.a :: any).Parent = nil
			end
			poser(p)
		elseif x.a then
			x.a.Parent = p
		else
			p.TextureContent = x.t
		end
		local neuve = p:FindFirstChildOfClass("SurfaceAppearance")
		if neuve then
			table.insert(v.apparences, neuve)
		end
	end
end
function Modeles.teinter(v: Visuel, c: Color3)
	for _, a in v.apparences do
		a.Color = c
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
				local bf, bi = donnees("serum_" .. id)
				local p = pieceFigee((forme(bf, 1)))
				habiller(p, texture(bi))
				return p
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

-- Vrai si Roblox refuse les modèles construits par le code (réglage « Allow Mesh / Image APIs »), et non un simple manque de place.
local function refuse(raison: string): boolean
	local bas = string.lower(raison)
	for _, mot in { "not enabled", "not accessible", "permission", "not allowed" } do
		if string.find(bas, mot, 1, true) then
			return true
		end
	end
	return false
end
Modeles.refuse = refuse

Modeles.occupe = false -- vrai pendant que tes titans se chargent
-- ids : les titans à avoir sous la main tout de suite. Les autres se chargent quand ils servent (l'éclair de la transformation leur en laisse le temps).
function Modeles.precharger(ids: { string }, suivi: ((number, number) -> ())?)
	Modeles.occupe = true
	for i, id in ids do
		Modeles.preparer(id)
		if suivi then
			suivi(i, #ids)
		end
	end
	if not Atelier.fige or Modeles.source(ids[1]) ~= "intégré" then
		-- Roblox refuse de figer : la mémoire va se remplir pour de bon, tous tes titans passent alors avant le reste.
		-- Titans enregistrés sur ton compte, ou découpés : ils ne prennent pas de place dans la réserve, autant les avoir tous.
		-- Titan manquant : on regarde les autres, pour dire lesquels manquent.
		ids = CT.Fournis
		for _, id in ids do
			Modeles.preparer(id)
		end
	end
	-- Un titan a échoué pendant que tout se chargeait en même temps : deuxième essai, au calme.
	for _, id in ids do
		if Modeles.source(id) == "manquant" and not refuse(Modeles.raison) then
			gabarits[id] = nil
			Modeles.preparer(id)
		end
	end
	Modeles.occupe = false
	local manquants: { string } = {}
	for _, id in ids do
		if Modeles.source(id) == "manquant" then
			table.insert(manquants, id)
		end
	end
	-- La partie est bloquée seulement si Roblox refuse les modèles. Un titan de moins n'empêche pas de jouer.
	Contexte.sansTitans = #manquants > 0 and (refuse(Modeles.raison) or #manquants == #ids)
	Contexte.dire("modeles", manquants, Modeles.raison)
	for _, id in require(Vertige.Config.Formes).Ordre do
		if not Atelier.fige then
			break -- tout pèse : un sérum se charge seulement quand on le regarde
		end
		Modeles.serum(id, 1):Destroy()
		task.wait()
	end
end

return Modeles

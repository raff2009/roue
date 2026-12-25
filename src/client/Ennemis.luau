--!strict
-- Assemble les titans ennemis : un corps, une tête et une coiffure, tirés au hasard par le serveur.
-- Chaque pièce existe en deux ou trois versions, de la plus détaillée (de près) à la plus légère (de loin).
-- Les pièces viennent de ReplicatedStorage > Modeles (installées sur ton compte), sinon du fichier de jeu lui-même.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vertige = ReplicatedStorage:WaitForChild("Vertige")
local Rigs = require(Vertige.Commun.Rigs) :: any
local RigsEnnemis = require(Vertige.Commun.RigsEnnemis) :: any
local PiecesEnnemis = require(Vertige.Commun.PiecesEnnemis)
local Squelette = require(Vertige.Commun.Squelette)
local Animateur = require(Vertige.Commun.Animateur)
local C = require(Vertige.Config.Ennemis)
local Contexte = require(script.Parent.Contexte)
local Images = require(script.Parent.Images)
local Modeles = require(script.Parent.Modeles)
local dossier = ReplicatedStorage:WaitForChild("Modeles")
local Ennemis = {}
local TAILLE: number = Modeles.TAILLE
local BLANC = Color3.new(1, 1, 1)

export type Look = { corps: string, visage: string, coiffure: string, peau: number, cheveux: number }
type Gabarit = { etat: "attente" | "pret" | "absent", piece: MeshPart?, centre: Vector3, morceaux: { [number]: MeshPart }? }

local NIVEAUX = { "pres", "moyen", "loin" }
local gabarits: { [string]: Gabarit } = {}
local peaux: { [string]: ((MeshPart) -> ()) | false } = {}
local enPeinture: { [string]: boolean } = {}

-- La peinture est partagée : une image pour tous les corps, une pour toutes les têtes et les cheveux.
local function peau(sorte: string): ((MeshPart) -> ())?
	while enPeinture[sorte] do
		task.wait()
	end
	if peaux[sorte] == nil then
		enPeinture[sorte] = true
		local b = Images.lire(`ennemi_{sorte}_image`)
		local ok, f = pcall(function(): any
			return Modeles.texture(b :: buffer)
		end)
		peaux[sorte] = if ok and f then f else false
		enPeinture[sorte] = nil
	end
	local f = peaux[sorte]
	return if type(f) == "function" then f else nil
end

-- Une pièce déjà installée sur le compte, ou ajoutée à la main.
local function installee(nom: string): (MeshPart?, Vector3?)
	local range = dossier:FindFirstChild("Ennemis")
	local p = range and range:FindFirstChild(nom)
	if p and p:IsA("MeshPart") then
		return p, p:GetAttribute("Centre") :: Vector3? or Vector3.zero
	end
	return nil, nil
end

local function construire(nom: string): Gabarit
	local p, centre = installee(nom)
	if p then
		return { etat = "pret", piece = p, centre = centre :: Vector3 }
	end
	local b = Images.lire(`ennemi_{nom}_forme`)
	if not b then
		error("données absentes", 0)
	end
	local liste = PiecesEnnemis.os(nom)
	local sorte = if string.sub(nom, 1, 5) == "corps" then "corps" else "tete"
	local peindre = peau(sorte)
	local function finir(q: MeshPart)
		Modeles.habiller(q, peindre or function() end)
		q.Name = nom
	end
	if not liste then
		local mesh, c = Modeles.forme(b, TAILLE)
		local q = Modeles.pieceFigee(mesh, 2)
		finir(q)
		return { etat = "pret", piece = q, centre = c }
	end
	local ok, r, c = pcall(Modeles.pieceSouple, b, TAILLE, liste, sorte)
	if ok then
		finir(r)
		Modeles.ajouterOs(r, c, liste)
		return { etat = "pret", piece = r, centre = c }
	end
	-- Roblox refuse les os : la tête reste d'une pièce, le corps est découpé aux articulations.
	if sorte == "tete" then
		local mesh, c0 = Modeles.forme(b, TAILLE)
		local q = Modeles.pieceFigee(mesh, 2)
		finir(q)
		return { etat = "pret", piece = q, centre = c0 }
	end
	-- De loin, une autre version du même corps, d'un seul tenant, vaut mieux que vingt morceaux.
	local corps, niveau = string.match(nom, "^(corps_%w+)_(%w+)$")
	if niveau ~= "pres" then
		for _, n in NIVEAUX do
			local autre = gabarits[`{corps}_{n}`]
			if autre and autre.piece then
				return autre
			end
		end
	end
	local g: Gabarit = { etat = "pret", piece = nil, centre = Vector3.zero, morceaux = {} }
	local porteur: { number } = {}
	for i, o in liste do
		porteur[i] = table.find(Modeles.Noms, if o.nom == "ventre" then "colonne" else o.nom) :: number
	end
	local rig = Rigs["ennemi_" .. string.split(nom, "_")[2]]
	for i, os_ in Modeles.Noms do
		local mesh, c0 = Modeles.morceau(b, TAILLE, i, porteur)
		if mesh then
			local q = Modeles.pieceFigee(mesh, 2)
			finir(q)
			q:SetAttribute("Appui", c0 - rig.repos[os_] * TAILLE)
			local m: any = g.morceaux
			m[i] = q
		end
	end
	return g
end

-- Prépare une pièce. Peut attendre : à lancer dans une tâche à part.
local file: { { nom: string, rang: number } } = {} -- les pièces les plus utiles d'abord
local ouvriers = 0
local manquantes: { string }, raison = {}, ""
local ESSAIS = 3
local function charger(nom: string): Gabarit
	local g = gabarits[nom]
	if g then
		while g.etat == "attente" do
			task.wait()
			g = gabarits[nom]
		end
		return g
	end
	gabarits[nom] = { etat = "attente", centre = Vector3.zero }
	local ok, r
	for essai = 1, ESSAIS do
		ok, r = pcall(construire, nom)
		if ok or not string.find(tostring(r), "mémoire", 1, true) then
			break
		end
		task.wait(0.4 * essai) -- plus de place pour l'instant : on laisse les autres finir
	end
	if not ok then
		table.insert(manquantes, nom)
		raison = tostring(r)
	end
	gabarits[nom] = if ok then r else { etat = "absent", centre = Vector3.zero }
	return gabarits[nom]
end
local function demander(nom: string, rang: number)
	if gabarits[nom] then
		return
	end
	for i, x in file do
		if x.nom == nom then
			if x.rang <= rang then
				return
			end
			table.remove(file, i) -- devenue plus pressée : elle remonte dans la file
			break
		end
	end
	local place = #file + 1
	for i, x in file do
		if x.rang > rang then
			place = i
			break
		end
	end
	table.insert(file, place, { nom = nom, rang = rang })
	if ouvriers < 2 then
		ouvriers += 1
		task.spawn(function()
			while #file > 0 do
				charger((table.remove(file, 1) :: any).nom)
			end
			ouvriers -= 1
			if ouvriers == 0 and #manquantes > 0 then
				warn(`VERTIGE : {#manquantes} pièces des titans ennemis ne sont pas chargées ({raison}).`)
				if not Modeles.refuse(raison) then -- un refus de Roblox est déjà expliqué pour tes titans
					Contexte.dire("modeles", { "titans ennemis" }, raison)
				end
				manquantes = {}
			end
		end)
	end
end

local function noms(look: Look, niveau: number): (string, string, string?)
	return `corps_{look.corps}_{NIVEAUX[niveau]}`, `tete_{look.visage}_{if niveau == 1 then "pres" else "loin"}`, if look.coiffure == "chauve" then nil else `cheveux_{look.coiffure}_{if niveau == 1 then "pres" else "loin"}`
end

-- Prévient qu'on aura besoin de ces titans : tout se prépare pendant l'écran de chargement.
function Ennemis.prevoir(look: Look)
	-- D'abord de quoi montrer tout le monde de loin, puis les versions détaillées, puis celles du milieu.
	for rang, n in { 3, 1, 2 } do
		local a, b, c = noms(look, n)
		demander(a, rang)
		demander(b, rang)
		if c then
			demander(c, rang)
		end
	end
end
function Ennemis.enAttente(): number
	return #file + ouvriers
end

-- Prend la version voulue d'une pièce, sinon la plus proche qui a pu être chargée.
local function choisir(look: Look, niveau: number, quoi: number): Gabarit?
	for _, n in { niveau, niveau + 1, niveau - 1, niveau + 2, niveau - 2 } do
		if n >= 1 and n <= 3 then
			local nom = (select(quoi, noms(look, n))) :: string?
			if not nom then
				return nil
			end
			local g = charger(nom)
			if g.etat == "pret" then
				return g
			end
		end
	end
	return nil
end
function Ennemis.pret(look: Look, niveau: number): boolean
	local a, b, c = noms(look, niveau)
	for _, nom in { a, b, c or a } do
		local g = gabarits[nom]
		if not g or g.etat == "attente" then
			demander(nom, 0)
			return false
		end
	end
	return true
end

-- Sans modèle, l'écran d'accueil prévient (Studio seulement) ; en jeu, le titan est simplement invisible.
local function copier(p: MeshPart, k: number, parent: Instance): MeshPart
	local m = Instance.new("Model")
	local q = p:Clone()
	q.Parent = m
	m.PrimaryPart = q
	m:ScaleTo(k)
	m.Name = p.Name
	m.Parent = parent
	return q
end

-- Un exemplaire à l'écran. À appeler dans une tâche à part : les pièces peuvent encore se charger.
function Ennemis.creer(look: Look, taille: number, niveau: number): any
	local modele = Instance.new("Model")
	modele.Name = "ennemi"
	local rig = Rigs["ennemi_" .. look.corps]
	local visage = RigsEnnemis.Visages[look.visage] or RigsEnnemis.Visages.vide
	local k = taille / TAILLE
	local v: any = {
		modele = modele, look = look, niveau = niveau, taille = taille, k = k, kt = k * rig.tete, ferme = visage.ferme,
		visibles = {}, apparences = {}, transforme = {}, repos = {}, pieces = {}, places = {}, os = {}, visage = {}, morceaux = nil,
	}
	for i = 1, #Squelette.Ordre do
		v.repos[i] = CFrame.identity
	end
	local function noter(p: MeshPart, couleur: Color3)
		table.insert(v.visibles, p)
		local s = p:FindFirstChildOfClass("SurfaceAppearance")
		if s then
			s.Color = couleur
			table.insert(v.apparences, { s = s, c = couleur })
		else
			p.Color = couleur
			table.insert(v.apparences, { s = p, c = couleur })
		end
	end
	local peauC = C.Peaux[look.peau] or BLANC
	local gc = choisir(look, niveau, 1)
	if gc and gc.piece then
		local p = copier(gc.piece, k, modele)
		v.corps = p
		v.bassin = (rig.repos.bassin * TAILLE - gc.centre) * k
		for i, nom in Modeles.Noms do
			local b = p:FindFirstChild(nom, true)
			if b and b:IsA("Bone") then
				v.os[i] = b
			end
		end
		v.ventre = p:FindFirstChild("ventre", true)
		noter(p, peauC)
	elseif gc and gc.morceaux then
		v.morceaux = {}
		for i, q in gc.morceaux do
			local p = copier(q, k, modele)
			table.insert(v.morceaux, { p = p, i = i, a = CFrame.new((q:GetAttribute("Appui") :: Vector3) * k) })
			noter(p, peauC)
		end
	end
	local gt = choisir(look, niveau, 2)
	if gt and gt.piece then
		local p = copier(gt.piece, v.kt, modele)
		v.tete = p
		v.osTete = p:FindFirstChild("tete", true)
		-- Avec des os, la tête est tenue par le cou ; sans os, elle suit directement la tête.
		v.placeTete = CFrame.new((gt.centre - (if v.osTete then visage.os.cou * TAILLE else Vector3.zero)) * v.kt)
		for _, nom in { "machoire", "oeilG", "oeilD", "paupieres" } do
			v.visage[nom] = p:FindFirstChild(nom, true)
		end
		noter(p, peauC)
	end
	local gh = choisir(look, niveau, 3)
	if gh and gh.piece then
		local p = copier(gh.piece, v.kt, modele)
		v.cheveux = p
		v.placeCheveux = CFrame.new(gh.centre * v.kt)
		noter(p, C.Cheveux[look.cheveux] or BLANC)
	end
	v.modele.PrimaryPart = v.corps or v.tete
	return v
end

-- Donne au titan la pose calculée. `anim`, s'il est là, bouge aussi le visage et le ventre.
function Ennemis.poser(v: any, s: any, racine: CFrame, monde: { CFrame }, anim: any?)
	local ic, it = s.index.cou, s.index.tete
	local cou = CFrame.new(monde[ic].Position) * (monde[ic].Rotation * s.aligne[ic])
	local tete = CFrame.new(monde[it].Position) * (monde[it].Rotation * s.aligne[it])
	local n = 0
	local pieces, places = v.pieces, v.places
	if v.corps then
		n += 1
		pieces[n], places[n] = v.corps, CFrame.new(monde[1].Position) * racine.Rotation * CFrame.new(-v.bassin)
		Animateur.transformer(s, racine, monde, v.repos, v.transforme)
		for i, b in v.os do
			b.Transform = v.transforme[i]
		end
		if v.ventre and anim then
			v.ventre.Transform = CFrame.new(0, anim.ventre.valeur * v.taille, 0)
		end
	elseif v.morceaux then
		for _, m in v.morceaux do
			n += 1
			pieces[n], places[n] = m.p, monde[m.i] * s.aligne[m.i] * m.a
		end
	end
	if v.tete then
		n += 1
		pieces[n], places[n] = v.tete, (if v.osTete then cou else tete) * v.placeTete
		if v.osTete then
			v.osTete.Transform = cou.Rotation:Inverse() * tete.Rotation
			local f = v.visage
			if anim and f.machoire then
				-- L'expression ne change jamais : seuls la mâchoire, les yeux et les paupières bougent.
				f.machoire.Transform = CFrame.Angles(-anim.bouche * 0.46, 0, 0)
				local regard = CFrame.Angles(anim.oeilT, anim.oeilL, 0)
				f.oeilG.Transform, f.oeilD.Transform = regard, regard
				f.paupieres.Transform = CFrame.Angles(-(anim.paupiere or 0) * v.ferme, 0, 0)
			end
		end
	end
	if v.cheveux then
		n += 1
		pieces[n], places[n] = v.cheveux, tete * v.placeCheveux
	end
	for i = #pieces, n + 1, -1 do
		pieces[i], places[i] = nil, nil
	end
	workspace:BulkMoveTo(pieces, places, Enum.BulkMoveMode.FireCFrameChanged)
end

function Ennemis.teinter(v: any, c: Color3)
	for _, a in v.apparences do
		local x = a.c
		a.s.Color = Color3.new(x.R * c.R, x.G * c.G, x.B * c.B)
	end
end

-- Quel niveau de détail à cette distance ? `avant` : le niveau actuel, pour ne pas changer sans arrêt à la limite.
function Ennemis.niveau(distance: number, taille: number, avant: number, facteur: number): number
	local d = distance / (math.clamp(taille / 29, 0.55, 1.9) * facteur)
	local D = C.Detail
	local a, b = D.pres * (if avant == 1 then 1 + D.marge else 1), D.moyen * (if avant <= 2 then 1 + D.marge else 1)
	return if d < a then 1 elseif d < b then 2 else 3
end

return Ennemis

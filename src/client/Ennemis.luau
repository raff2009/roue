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
local Atelier = require(script.Parent.Atelier)
local Contexte = require(script.Parent.Contexte)
local Images = require(script.Parent.Images)
local Modeles = require(script.Parent.Modeles)
local dossier = ReplicatedStorage:WaitForChild("Modeles")
local Ennemis = {}
local TAILLE: number = Modeles.TAILLE
local BLANC = Color3.new(1, 1, 1)

export type Look = { corps: string, visage: string, coiffure: string, peau: number, cheveux: number }
-- mailles : ce qui occupe la réserve de Roblox pour cette pièce ; vivants : titans à l'écran qui la portent.
type Gabarit = { etat: "attente" | "pret" | "absent", piece: MeshPart?, centre: Vector3, morceaux: { [number]: MeshPart }?, mailles: { any }?, vivants: number?, vu: number? }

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
		local q, reste = Modeles.pieceFigee(mesh, 1)
		finir(q)
		return { etat = "pret", piece = q, centre = c, mailles = { reste } }
	end
	local ok, r, c, maille = pcall(Modeles.pieceSouple, b, TAILLE, liste, sorte)
	if ok then
		finir(r)
		Modeles.ajouterOs(r, c, liste)
		return { etat = "pret", piece = r, centre = c, mailles = { maille } }
	end
	-- Roblox refuse les os : la tête reste d'une pièce, le corps est découpé aux articulations.
	if sorte == "tete" then
		local mesh, c0 = Modeles.forme(b, TAILLE)
		local q, reste = Modeles.pieceFigee(mesh, 1)
		finir(q)
		return { etat = "pret", piece = q, centre = c0, mailles = { reste } }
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
	local g: Gabarit = { etat = "pret", piece = nil, centre = Vector3.zero, morceaux = {}, mailles = {} }
	local porteur: { number } = {}
	for i, o in liste do
		porteur[i] = table.find(Modeles.Noms, if o.nom == "ventre" then "colonne" else o.nom) :: number
	end
	local rig = Rigs["ennemi_" .. string.split(nom, "_")[2]]
	for i, os_ in Modeles.Noms do
		local mesh, c0 = Modeles.morceau(b, TAILLE, i, porteur)
		if mesh then
			local q, reste = Modeles.pieceFigee(mesh, 1)
			finir(q)
			table.insert(g.mailles :: any, reste)
			q:SetAttribute("Appui", c0 - rig.repos[os_] * TAILLE)
			local m: any = g.morceaux
			m[i] = q
		end
	end
	return g
end

-- Un titan jouable manque de place : la pièce ennemie qui n'a pas servi depuis le plus longtemps, et que personne ne porte, rend la sienne.
-- Elle se recharge toute seule quand un ennemi en a besoin. Il reste toujours une pièce de chaque sorte à prêter.
Modeles.secours = function(): boolean
	local par: { [string]: number } = {}
	for nom, g in gabarits do
		if g.etat == "pret" then
			local sorte = string.split(nom, "_")[1]
			par[sorte] = (par[sorte] or 0) + 1
		end
	end
	local vieux: Gabarit? = nil
	for nom, g in gabarits do
		if g.etat == "pret" and g.mailles and #g.mailles > 0 and (g.vivants or 0) <= 0 and par[string.split(nom, "_")[1]] > 1 then
			if not vieux or (g.vu or 0) < (vieux.vu or 0) then
				vieux = g
			end
		end
	end
	if not vieux then
		return false
	end
	for nom, g in gabarits do
		if g == vieux then
			gabarits[nom] = nil -- la même pièce sert parfois sous deux noms
		end
	end
	if vieux.piece then
		vieux.piece:Destroy()
	end
	if vieux.morceaux then
		for _, q in vieux.morceaux do
			q:Destroy()
		end
	end
	for _, m: any in vieux.mailles :: { any } do
		m:Destroy()
	end
	return true
end

-- Prépare une pièce. Peut attendre : à lancer dans une tâche à part.
local file: { { nom: string, rang: number } } = {} -- les pièces les plus utiles d'abord
local ouvriers = 0
local manquantes: { string }, raison = {}, ""
local ESSAIS = 3
local charger: (string) -> Gabarit
function charger(nom: string): Gabarit
	local g = gabarits[nom]
	if g then
		while g.etat == "attente" do
			task.wait()
			g = gabarits[nom]
			if not g then
				return charger(nom) -- rangée pendant qu'on l'attendait
			end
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
				-- Si Roblox refuse de figer, tout pèse : tes titans passent alors avant les pièces qui ne pressent pas.
				while not Atelier.fige and Modeles.occupe and #file > 0 and file[1].rang > 0 do
					task.wait(0.1)
				end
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
local premiers = { corps = false, tete = false, cheveux = false } -- a-t-on déjà demandé au moins une pièce de chaque sorte ?
function Ennemis.prevoir(look: Look, loinSeulement: boolean?)
	-- D'abord de quoi montrer tout le monde de loin, puis les versions détaillées, puis celles du milieu.
	-- Une pièce de chaque sorte passe avant tout : si la mémoire est pleine, elle se prête à ceux à qui il en manque une.
	local ordre: { number } = if loinSeulement then { 3 } else { 3, 1, 2 }
	for rang, n in ordre do
		local a, b, c = noms(look, n)
		demander(a, if premiers.corps then rang else 0)
		demander(b, if premiers.tete then rang + 0.3 else 0)
		premiers.corps, premiers.tete = true, true
		if c then
			demander(c, if premiers.cheveux then rang + 0.6 else 0)
			premiers.cheveux = true
		end
	end
end
-- Quelques pièces légères prises dès le début, si Roblox refuse de figer : elles se prêtent ensuite, et aucun titan ennemi n'est invisible en mission.
function Ennemis.reserver()
	for i = 1, C.Reserve do
		local function prendre(liste: { string }, d: number): string
			return liste[(i - 1 + d) % #liste + 1]
		end
		Ennemis.prevoir({ corps = prendre(C.Corps, 0), visage = prendre(C.Visages, 0), coiffure = prendre(C.Coiffures, 1), peau = 1, cheveux = 1 }, true)
	end
end
function Ennemis.enAttente(): number
	return #file + ouvriers
end

-- Prend la version voulue d'une pièce, sinon la plus proche qui a pu être chargée.
-- `presse` : sans attendre, avec ce qui est déjà prêt (la pièce est quand même demandée).
local function choisir(look: Look, niveau: number, quoi: number, presse: boolean?): Gabarit?
	for _, n in { niveau, niveau + 1, niveau - 1, niveau + 2, niveau - 2 } do
		if n >= 1 and n <= 3 then
			local nom = (select(quoi, noms(look, n))) :: string?
			if not nom then
				return nil
			end
			local g: Gabarit?
			if presse then
				demander(nom, n)
				g = gabarits[nom]
			else
				g = charger(nom)
			end
			if g and g.etat == "pret" then
				return g
			end
		end
	end
	return nil
end
-- Mémoire pleine : mieux vaut un autre visage ou une autre coiffure, déjà chargés, qu'un titan sans tête ou sans cheveux.
-- Rend la pièce et le nom du visage ou de la coiffure prêtés. Le même titan reçoit toujours la même.
local function preter(sorte: string, liste: { string }, voulu: string, niveau: number): (Gabarit?, string)
	local depart = table.find(liste, voulu) or 1
	local ordre: { string } = if niveau == 1 then { "pres", "loin" } else { "loin", "pres" }
	for _, n in ordre do
		for i = 1, #liste - 1 do
			local nom = liste[(depart + i - 1) % #liste + 1]
			local g = gabarits[`{sorte}_{nom}_{n}`]
			if g and g.piece then
				return g, nom
			end
		end
	end
	return nil, voulu
end
-- Pareil pour un corps, en dernier recours : celui dont le cou est à la hauteur la plus proche. Les gestes tournent les os, ils lui vont donc aussi.
local function preterCorps(voulu: string): (Gabarit?, string)
	local cou = Rigs["ennemi_" .. voulu].repos.cou.Y
	local choix: Gabarit?, qui, ecart = nil, voulu, math.huge
	for _, nom in C.Corps do
		for _, n in NIVEAUX do
			local g = gabarits[`corps_{nom}_{n}`]
			local d = math.abs(Rigs["ennemi_" .. nom].repos.cou.Y - cou)
			if g and g.etat == "pret" and d < ecart then
				choix, qui, ecart = g, nom, d
			end
		end
	end
	return choix, qui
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
	-- Les pièces portées ne sont pas rangées tant que ce titan existe (voir Modeles.secours).
	local portees: { Gabarit } = {}
	local function porter(g: Gabarit?)
		if g then
			g.vivants = (g.vivants or 0) + 1
			table.insert(portees, g)
		end
	end
	modele.Destroying:Once(function()
		for _, g in portees do
			g.vivants = (g.vivants or 1) - 1
			g.vu = os.clock()
		end
	end)
	-- Quand Roblox refuse de figer, tout est long à charger : on emprunte tout de suite ce qui est prêt.
	local presse = not Atelier.fige
	local gc, porte = choisir(look, niveau, 1, presse), rig
	if not gc then
		local nom
		gc, nom = preterCorps(look.corps)
		porte = Rigs["ennemi_" .. nom]
		gc = gc or choisir(look, niveau, 1)
	end
	porter(gc)
	if gc and gc.piece then
		local p = copier(gc.piece, k, modele)
		v.corps = p
		v.bassin = (porte.repos.bassin * TAILLE - gc.centre) * k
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
	local gt = choisir(look, niveau, 2, presse)
	if not gt then
		local nom
		gt, nom = preter("tete", C.Visages, look.visage, niveau)
		gt = gt or choisir(look, niveau, 2)
		visage = RigsEnnemis.Visages[nom] or visage
		v.ferme = visage.ferme
	end
	porter(gt)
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
	local gh = choisir(look, niveau, 3, presse)
	if not gh and look.coiffure ~= "chauve" then
		gh = preter("cheveux", C.Coiffures, look.coiffure, niveau)
	end
	porter(gh)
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

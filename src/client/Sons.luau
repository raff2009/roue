--!strict
-- LE gestionnaire de sons : tout le jeu passe par ici. Il choisit la bonne prise, la place dans le monde, mélange les catégories,
-- fait passer les cris devant le reste, enchaîne les musiques et écrit les sous-titres.
-- Chemin d'un son : lecteur > filtre (il devient sourd avec la distance) > émetteur dans le monde > écoute de sa catégorie > volume général > oreilles.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Vertige = ReplicatedStorage:WaitForChild("Vertige")
local Config = require(Vertige.Config.Sons)
local Cris = require(Vertige.Config.Cris)
local Decoupe = require(Vertige.Config.SonsDecoupe)
local Contexte = require(script.Parent.Contexte)
local Apercu = require(script.Parent.SonsApercu)
local R = Config.Reglages
local Sons = {}

local CATEGORIES = { "musique", "decor", "equipement", "titans", "interface" }
local OPTIONS = { musique = "musique", decor = "sonDecor", equipement = "sonEquipement", titans = "sonTitans", interface = "sonInterface" }
local MARGE = 0.05 -- chaque boucle est précédée de sa fin et suivie de son début dans le fichier

-- ===== La table de mixage
local dossier = Instance.new("Folder")
dossier.Name = "Mixage"
dossier.Parent = SoundService
local function noeud(classe: string, nom: string): any
	local n = Instance.new(classe :: any) :: any
	n.Name = nom
	n.Parent = dossier
	return n
end
local function fil(de: Instance, vers: Instance?): Wire
	local w = Instance.new("Wire")
	w.SourceInstance = de
	w.TargetInstance = vers :: any
	w.Parent = de
	return w
end
local sortie, limite, general, monde = noeud("AudioDeviceOutput", "Oreilles"), noeud("AudioLimiter", "Limite"), noeud("AudioFader", "General"), noeud("AudioEqualizer", "Monde")
sortie.Player = Contexte.joueur
limite.MaxLevel, limite.Release = -1, 0.15 -- rien ne sature, même en pleine bataille
fil(monde, general)
fil(general, limite)
fil(limite, sortie)
local cats: { [string]: { volume: any, baisse: any, ecoute: any } } = {}
for _, c in CATEGORIES do
	local volume, baisse, ecoute = noeud("AudioFader", "Volume " .. c), noeud("AudioFader", "Baisse " .. c), noeud("AudioListener", "Ecoute " .. c)
	ecoute.AudioInteractionGroup = "Vertige_" .. c
	fil(ecoute, baisse)
	fil(baisse, volume)
	fil(volume, if c == "interface" or c == "musique" then general else monde)
	cats[c] = { volume = volume, baisse = baisse, ecoute = ecoute }
end
local camera: Camera? = nil
local function brancherCamera()
	local c = workspace.CurrentCamera
	if c and c ~= camera then
		camera = c
		for _, x in cats do
			x.ecoute.Parent = c
		end
	end
end

-- ===== Où trouver chaque son
type Prise = { id: string?, planche: string, a: number, b: number, place: number, n: number, entier: boolean, vitesse: number }
local memoire: { [string]: { Prise } } = {}
local refusees: { [string]: boolean } = {} -- planches que Roblox n'a pas voulu lire
-- Un grand fichier de sons posé dans le jeu est reconnu à son nom (voir Serveur/Imports) : aucun numéro à recopier.
for nom in Config.Planches do
	local id = ReplicatedStorage:GetAttribute("Planche_" .. nom)
	if type(id) == "string" and id ~= "" then
		Config.Planches[nom] = id
	end
end
local signalees: { [string]: boolean } = {}
local function prevenir(cle: string, texte: string)
	if not signalees[cle] then
		signalees[cle] = true
		warn("[VERTIGE] " .. texte)
	end
end
local function adresse(x: any): string
	local s = tostring(x)
	return if string.match(s, "^%d+$") then "rbxassetid://" .. s else s
end
local function entiere(id: string, vitesse: number): Prise
	return { id = id, planche = "", a = 0, b = 0, place = 0, n = 0, entier = true, vitesse = vitesse }
end
-- Dans l'ordre : ton son glissé dans ReplicatedStorage > Sons, un id dans Config/Sons, le fichier importé, la version légère de Studio, le son de secours.
local function prises(nom: string): { Prise }
	local deja = memoire[nom]
	if deja then
		return deja
	end
	local liste: { Prise } = {}
	local d = Config.Liste[nom]
	if not d then
		prevenir("nom_" .. nom, `le son « {nom} » n'est pas dans Config/Sons.`)
		memoire[nom] = liste
		return liste
	end
	local range = ReplicatedStorage:FindFirstChild("Sons")
	local mien = range and range:FindFirstChild(nom)
	local fiche = Decoupe[nom]
	local planche = if fiche then fiche[1] else ""
	local id = Config.Planches[planche] or ""
	if mien and mien:IsA("Sound") then
		table.insert(liste, entiere(mien.SoundId, 1))
	elseif mien and mien:IsA("AudioPlayer") then
		table.insert(liste, entiere((mien :: any).Asset, 1))
	elseif d.id and d.id ~= "" then
		for _, x in if type(d.id) == "table" then d.id else { d.id } do
			table.insert(liste, entiere(adresse(x), 1))
		end
	elseif Config.AFournir[nom] then
		memoire[nom] = liste -- pas encore fourni : silence, jamais un autre son à la place
		return liste
	elseif fiche and ((id ~= "" and not refusees[planche]) or Apercu.prete(planche)) then
		local importee = id ~= "" and not refusees[planche]
		for i = 3, #fiche do
			local p = fiche[i]
			table.insert(liste, { id = if importee then adresse(id) else nil, planche = planche, a = p[1], b = p[2], place = p[3], n = p[4], entier = false, vitesse = 1 })
		end
	elseif d.secours then
		table.insert(liste, entiere("rbxasset://sounds/" .. d.secours, d.allure or 1))
	elseif not RunService:IsStudio() or id ~= "" then
		prevenir("planche_" .. planche, `le fichier de sons « {planche} » n'est pas encore importé : ses sons sont ignorés (voir Config/Sons).`)
	end
	memoire[nom] = liste
	return liste
end

-- ===== Les voix : des objets réutilisés, jamais recréés à chaque son
type Voix = {
	nom: string, cat: string, lecteur: any, apercu: any, filtre: any, emetteur: any, ancre: Attachment, filSource: Wire, filSortie: Wire,
	occupee: boolean, tenue: boolean, legere: boolean, debut: number, fin: number, prio: number, force: number, volume: number, vitesse: number, ou: any, pos: Vector3?, portee: number, entier: boolean, clair: number,
}
local voix: { Voix } = {}
local compte: { [string]: number } = {}
local function neuve(large: boolean): Voix
	local lecteur, filtre, emetteur = noeud("AudioPlayer", "libre"), noeud("AudioFilter", "Distance"), Instance.new("AudioEmitter")
	filtre.FilterType, filtre.Frequency, filtre.Bypass = Enum.AudioFilterType.Lowpass12dB, 20000, true
	local ancre = Instance.new("Attachment")
	ancre.Name = "Son"
	ancre.Parent = workspace.Terrain
	emetteur.Parent = ancre
	local v: Voix = {
		nom = "", cat = "", lecteur = lecteur, apercu = nil, filtre = filtre, emetteur = emetteur, ancre = ancre, filSource = fil(lecteur, filtre), filSortie = fil(filtre, nil),
		occupee = false, tenue = large, legere = false, debut = 0, fin = 0, prio = 0, force = 0, volume = 0, vitesse = 1, ou = nil, pos = nil, portee = 0, entier = false, clair = 0,
	}
	if not large then
		table.insert(voix, v)
	end
	return v
end
local function arreter(v: Voix)
	if v.occupee then
		v.occupee = false
		compte[v.nom] = math.max(0, (compte[v.nom] or 1) - 1)
	end
	if v.apercu then
		v.apercu.joue = false
	end
	v.lecteur:Stop()
	v.ou = nil
end
local function regler(v: Voix, volume: number, vitesse: number)
	v.volume, v.vitesse = volume, vitesse
	if v.legere then
		v.apercu.volume, v.apercu.vitesse = volume, vitesse
	else
		v.lecteur.Volume, v.lecteur.PlaybackSpeed = volume, vitesse
	end
end

-- La force baisse vite au début, puis doucement jusqu'à zéro au bout de la portée.
local courbes: { [number]: { [number]: number } } = {}
local PALIERS = { { 0.09, 1 }, { 0.18, 0.66 }, { 0.32, 0.38 }, { 0.5, 0.2 }, { 0.75, 0.07 }, { 1, 0 } }
local function courbe(portee: number): { [number]: number }
	local p = math.max(10, math.round(portee / 10) * 10)
	local deja = courbes[p]
	if deja then
		return deja
	end
	local c: { [number]: number } = {}
	for _, x in PALIERS do
		c[x[1] * p] = x[2]
	end
	courbes[p] = c
	return c
end
local function attenuation(d: number, portee: number): number
	local u = d / portee
	local a = PALIERS[1]
	if u <= a[1] then
		return 1
	end
	for i = 2, #PALIERS do
		local b = PALIERS[i]
		if u <= b[1] then
			return a[2] + (b[2] - a[2]) * (u - a[1]) / (b[1] - a[1])
		end
		a = b
	end
	return 0
end

local function position(ou: any): Vector3?
	if typeof(ou) == "Vector3" then
		return ou
	elseif type(ou) == "function" then
		return ou()
	elseif typeof(ou) == "Instance" then
		if ou:IsA("BasePart") then
			return ou.Position
		elseif ou:IsA("Attachment") then
			return ou.WorldPosition
		elseif ou:IsA("Model") then
			return ou:GetPivot().Position
		end
	end
	return nil
end
local function oreille(): Vector3
	local c = camera or workspace.CurrentCamera
	return if c then c.CFrame.Position else Vector3.zero
end
-- Plus c'est loin, plus c'est sourd.
local function assourdir(v: Voix, d: number)
	local f = math.clamp(20000 * math.exp(-math.max(0, d - 60) / R.Etouffe), 420, 20000)
	if math.abs(f - v.clair) > v.clair * 0.06 then
		v.clair = f
		v.filtre.Frequency = f
		v.filtre.Bypass = f > 15000
	end
end

local derniere: { [string]: number } = {}
local function choisir(nom: string, l: { Prise }): Prise
	local n = #l
	if n == 1 then
		return l[1]
	end
	local i = math.random(1, n - 1)
	if i >= (derniere[nom] or n) then
		i += 1 -- jamais deux fois de suite la même prise
	end
	derniere[nom] = i
	return l[i]
end

-- Branche une prise sur une voix et la lance. `quand` : heure exacte du mélangeur, pour que les couches d'une musique partent ensemble.
local function lancer(v: Voix, nom: string, cat: string, p: Prise, boucle: boolean, volume: number, vitesse: number, quand: number?)
	v.nom, v.cat, v.occupee, v.debut, v.entier = nom, cat, true, os.clock(), p.entier
	compte[nom] = (compte[nom] or 0) + 1
	v.legere = p.id == nil
	if v.legere then
		if not v.apercu then
			v.apercu = Apercu.voix(cat == "musique")
			v.apercu.noeud.Parent = dossier
		end
		v.filSource.SourceInstance = v.apercu.noeud
		regler(v, volume, vitesse)
		Apercu.lancer(v.apercu, p.planche, p.place, p.n, boucle)
	else
		local l = v.lecteur
		v.filSource.SourceInstance = l
		l.Name = nom
		if l.Asset ~= p.id then
			l.Asset = p.id
		end
		l.Looping = boucle
		if p.entier then
			l.PlaybackRegion, l.LoopRegion = NumberRange.new(0, 60000), NumberRange.new(0, 60000)
			l.TimePosition = 0
		else
			local m = if boucle then MARGE else 0
			l.PlaybackRegion, l.LoopRegion = NumberRange.new(p.a - m, p.b + m), NumberRange.new(p.a, p.b)
			l.TimePosition = p.a
		end
		regler(v, volume, vitesse)
		if quand then
			l:Play(quand)
		else
			l:Play()
		end
	end
	v.fin = v.debut + (if p.entier then 10 else (p.b - p.a) / math.max(0.05, vitesse) + 0.08)
end
local function placer(v: Voix, pos: Vector3?, portee: number)
	v.pos, v.portee = pos, portee
	if pos and portee > 0 then
		v.ancre.WorldPosition = pos
		v.emetteur.AudioInteractionGroup = "Vertige_" .. v.cat
		v.emetteur:SetDistanceAttenuation(courbe(portee))
		v.filSortie.TargetInstance = v.emetteur
		v.clair = 1
		assourdir(v, (pos - oreille()).Magnitude)
	else
		v.filtre.Bypass = true
		v.clair = 20000
		v.filSortie.TargetInstance = cats[v.cat].baisse
	end
end

local maximum = if UserInputService.TouchEnabled then R.MaxTelephone else R.MaxEnMemeTemps
local function prendre(nom: string, prio: number, force: number): Voix?
	local occupees = 0
	local libre: Voix?, faible: Voix? = nil, nil
	for _, v in voix do
		if not v.occupee then
			-- Une voix qui a déjà le bon fichier démarre plus vite.
			if not libre or v.nom == nom then
				libre = v
			end
		elseif not v.tenue then
			occupees += 1
			if not faible or v.prio < faible.prio or (v.prio == faible.prio and v.force < faible.force) then
				faible = v
			end
		end
	end
	if occupees < maximum then
		return libre or neuve(false)
	end
	-- Tout est pris : on coupe le son le moins important, jamais un cri.
	if faible and (prio > faible.prio or (prio == faible.prio and force > faible.force)) then
		arreter(faible)
		return faible
	end
	return nil
end

local priorite = 0 -- jusqu'à cette heure, la musique et le décor restent bas

-- ===== Les sous-titres
local dits: { [string]: number } = {}
local function sousTitrer(texte: string, pos: Vector3?)
	local maintenant = os.clock()
	if Contexte.options.sousTitres ~= true or maintenant - (dits[texte] or -9) < 2.5 then
		return
	end
	dits[texte] = maintenant
	local c = camera
	if pos and c then
		local d = c.CFrame:PointToObjectSpace(pos)
		local cote = if math.abs(d.X) > math.abs(d.Z) * 0.6 then (if d.X < 0 then " à gauche" else " à droite") elseif d.Z > 0 then " derrière toi" else " devant toi"
		texte ..= cote .. (if d.Magnitude > 600 then ", au loin" else "")
	end
	Contexte.dire("sousTitre", texte)
end

-- ===== Jouer un son
local function maintenant_(nom: string, d: Config.Son, l: { Prise }, ou: any, pos: Vector3?, portee: number, volume: number, vitesse: number)
	local dist = if pos then (pos - oreille()).Magnitude else 0
	local force = volume * (if pos and portee > 0 then attenuation(dist, portee) else 1)
	local prio = d.prio or 1
	local v = prendre(nom, prio, force)
	if not v then
		return
	end
	local p = choisir(nom, l)
	v.prio, v.force = prio, force
	v.ou = if typeof(ou) == "Vector3" then nil else ou
	vitesse *= p.vitesse * (1 + (math.random() * 2 - 1) * R.Varie)
	lancer(v, nom, d.cat, p, false, volume * (1 - math.random() * R.VarieVolume), vitesse)
	placer(v, pos, portee)
	if prio >= 3 and force > 0.08 then
		priorite = math.max(priorite, os.clock() + math.min(4.5, v.fin - v.debut))
	end
	if d.sous and force > 0.02 then
		sousTitrer(d.sous, pos)
	end
end
-- `ou` : une position, un objet que le son suit, ou rien pour un son dans les oreilles. `ampleur` : agrandit la portée (gros titans).
function Sons.jouer(nom: string, ou: any?, volume: number?, vitesse: number?, ampleur: number?)
	local l = prises(nom)
	local d = Config.Liste[nom]
	if #l == 0 or not d or (compte[nom] or 0) >= R.MaxParSon then
		return
	end
	local portee = d.portee * (ampleur or 1)
	local pos = if portee > 0 then position(ou) else nil
	local v = d.volume * (volume or 1)
	if pos then
		local dist = (pos - oreille()).Magnitude
		if dist > portee then
			return -- trop loin : on ne l'entendrait pas
		end
		-- Le son voyage : une explosion lointaine arrive après l'éclair.
		if d.loin and dist > 120 then
			task.delay(math.min(R.RetardMax, dist / R.VitesseDuSon), maintenant_, nom, d, l, ou, pos, portee, v, vitesse or 1)
			return
		end
	end
	maintenant_(nom, d, l, ou, pos, portee, v, vitesse or 1)
end
-- Vrai si ce son est là. Un son à fournir (Config/Sons, AFournir) n'existe pas tant que son numéro est vide.
function Sons.existe(nom: string): boolean
	return Config.Liste[nom] ~= nil and #prises(nom) > 0
end
-- Le son propre à un titan : « effort », « transfo », « pas », « coup » ou « vide ». Un titan sans voix n'a pas d'« effort ».
function Sons.titan(id: string, sorte: string, ou: any?, volume: number?, vitesse: number?, ampleur: number?)
	local x = Config.Titans[id] or Config.Titans.feminin
	if x[sorte] then
		Sons.jouer(x[sorte], ou, volume, vitesse, ampleur)
	end
end

-- ===== Les cris (Config/Cris) : seulement l'Assaillant et le Bestial
local longueurs: { [string]: number } = {} -- durée des sons donnés par un numéro, lue dans le fichier
local cris: { [any]: { voix: Voix, debut: number, fin: number } } = {}
-- Durée du cri de ce titan, lue dans le vrai son. Rien si ce titan ne crie pas, ou si son cri n'est pas dans le jeu.
function Sons.dureeCri(id: string): number?
	local c = Cris.de(id)
	if not c.crie then
		return nil
	end
	local p = prises(c.son)[1]
	if not p then
		return nil
	end
	local d = if p.entier then longueurs[p.id :: string] else p.b - p.a
	return if d and d > 0 then d / c.vitesse else nil
end
-- Lance le cri. `cle` : le titan (jamais deux cris à la fois). Renvoie sa durée, ou rien s'il ne crie pas.
function Sons.crier(id: string, cle: any, ou: any): number?
	local d = Sons.dureeCri(id)
	if not d then
		return nil
	end
	local deja = cris[cle]
	if deja and os.clock() < deja.fin then
		return nil
	end
	local c = Cris.de(id)
	local pos = position(ou)
	local dist = if pos then (pos - oreille()).Magnitude else 0
	if dist <= c.distance then
		local force = c.volume * attenuation(dist, c.distance)
		local v = prendre(c.son, 3, force)
		if v then
			v.prio, v.force = 3, force
			v.ou = if typeof(ou) == "Vector3" then nil else ou
			lancer(v, c.son, "titans", prises(c.son)[1], false, c.volume, c.vitesse)
			placer(v, pos, c.distance)
			v.fin = v.debut + d + 0.1
			cris[cle] = { voix = v, debut = v.debut, fin = v.debut + d }
			priorite = math.max(priorite, os.clock() + d)
			sousTitrer(c.sousTitre, pos)
		end
	end
	return d
end
-- Le titan est mort ou parti : son cri s'éteint proprement.
function Sons.taire(cle: any)
	local x = cris[cle]
	cris[cle] = nil
	if x and x.voix.occupee and x.voix.debut == x.debut then
		local v = x.voix
		task.spawn(function()
			local depart = v.volume
			for i = 9, 0, -1 do
				if not v.occupee or v.debut ~= x.debut then
					return
				end
				regler(v, depart * i / 10, v.vitesse)
				task.wait(0.02)
			end
			arreter(v)
		end)
	end
end
-- Un son un peu à gauche (-1) ou à droite (1) de la caméra.
function Sons.cote(nom: string, cote: number, volume: number?, vitesse: number?)
	Sons.jouer(nom, function(): Vector3?
		local c = camera
		return if c then c.CFrame:PointToWorldSpace(Vector3.new(cote * 5, -1, -3)) else nil
	end, volume, vitesse)
end
-- Animation importée : un marqueur nommé « son » joue le son écrit dans son paramètre, au moment exact du geste.
function Sons.marqueurs(piste: AnimationTrack, ou: any?)
	return piste:GetMarkerReachedSignal("son"):Connect(function(nom: string?)
		if nom and nom ~= "" then
			Sons.jouer(nom, ou)
		end
	end)
end

-- ===== Les sons continus
type Boucle = { nom: string, ou: any, part: number, vitesse: number, voix: Voix?, muette: number, fermee: boolean }
local boucles: { Boucle } = {}
local reserve: { Voix } = {} -- voix déjà faites pour les sons continus et les musiques
local function tenir(): Voix
	return table.remove(reserve) or neuve(true)
end
local function rendre(v: Voix)
	arreter(v)
	table.insert(reserve, v)
end
-- Gaz, vent, pluie : on règle le volume (0 à 1) et la hauteur image par image.
function Sons.boucle(nom: string, ou: any?): any
	local b: Boucle = { nom = nom, ou = ou, part = 0, vitesse = 1, voix = nil, muette = 0, fermee = false }
	table.insert(boucles, b)
	return {
		regler = function(part: number, v: number?)
			b.part, b.vitesse = part, v or 1
		end,
		placer = function(x: any)
			b.ou = x
		end,
		fermer = function()
			b.fermee = true
		end,
	}
end
-- Un son continu qui s'arrête tout seul au bout de `duree` secondes. Il arrive et repart en douceur.
function Sons.pendant(nom: string, ou: any?, duree: number, volume: number?, vitesse: number?): any
	local b = Sons.boucle(nom, ou)
	local t0, v = os.clock(), volume or 1
	local coupee = false
	task.spawn(function()
		while not coupee do
			local t = os.clock() - t0
			if t > duree then
				break
			end
			b.regler(v * math.clamp(t / 0.2, 0, 1) * math.clamp((duree - t) / 0.45, 0, 1), vitesse or 1)
			task.wait()
		end
		b.fermer()
	end)
	return { fermer = function()
		coupee = true
	end }
end
local function avancerBoucles(dt: number)
	for i = #boucles, 1, -1 do
		local b = boucles[i]
		local d = Config.Liste[b.nom]
		local pos = if d and d.portee > 0 then position(b.ou) else nil
		local loin = pos ~= nil and (pos - oreille()).Magnitude > d.portee
		local audible = b.part > 0.012 and not loin and not b.fermee
		b.muette = if audible then 0 else b.muette + dt
		if b.fermee or b.muette > 0.5 then
			if b.voix then
				rendre(b.voix)
				b.voix = nil
			end
			if b.fermee then
				table.remove(boucles, i)
			end
		elseif audible or b.voix then
			local v = b.voix
			local l = prises(b.nom)
			if not v and #l > 0 then
				local neuf: Voix = tenir()
				b.voix, v = neuf, neuf
				lancer(neuf, b.nom, d.cat, l[1], true, 0, b.vitesse * l[1].vitesse)
				placer(neuf, pos, if pos then d.portee else 0)
			end
			if v then
				regler(v, (if audible then b.part else 0) * d.volume, b.vitesse * l[1].vitesse)
				if pos and v.portee > 0 then
					v.ancre.WorldPosition = pos
					assourdir(v, (pos - oreille()).Magnitude)
				end
			end
		end
	end
end

-- ===== Les musiques
type Couche = { nom: string, voix: Voix?, gain: number }
type Piste = { nom: string, def: any, couches: { Couche }, entree: number, sortie: boolean, rang: number, change: number, partie: boolean, puis: string?, duree: number }
local pistes: { Piste } = {}
local courante: Piste? = nil
local danger, dangerVise = 0, 0
local function duree(nom: string): number
	local f = Decoupe[nom]
	return if f then f[3][2] - f[3][1] else 30
end
local function preparer(nom: string, def: any, rang: number, puis: string?): Piste
	local couches: { Couche } = {}
	for _, n in if def.suite then { def.suite[rang] } else def.couches do
		table.insert(couches, { nom = n, voix = nil, gain = 0 })
	end
	local p: Piste = { nom = nom, def = def, couches = couches, entree = 0, sortie = false, rang = rang, change = 0, partie = false, puis = puis, duree = duree(couches[1].nom) }
	table.insert(pistes, p)
	return p
end
function Sons.actuelle(): string?
	return if courante then courante.nom else nil
end
-- Change de musique en fondu. nil : silence. `puis` : la musique qui suit un morceau court (victoire, lancement).
function Sons.musique(nom: string?, puis: string?)
	if courante and courante.nom == nom then
		courante.puis = puis or courante.puis
		return
	end
	if courante then
		courante.sortie = true
		courante = nil
	end
	local def = nom and Config.Musiques[nom]
	if nom and def then
		courante = preparer(nom, def, 1, puis)
	end
end
-- 0 : calme ; 1 : plein combat. Les percussions et les cordes arrivent et repartent toutes seules.
function Sons.danger(x: number)
	dangerVise = math.clamp(x, 0, 1)
end
local function doux(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
local function gainDe(p: Piste, i: number): number
	if p.def.plein or #p.couches == 1 then
		return 1
	elseif i == 1 then
		return 1 - 0.4 * danger
	elseif i == 2 then
		return doux(0.08, 0.5, danger) * (1 - 0.3 * doux(0.6, 1, danger))
	end
	return doux(0.5, 0.95, danger)
end
local function prete(p: Piste): boolean
	for _, c in p.couches do
		local l = prises(c.nom)
		if #l > 0 and l[1].id then
			if not c.voix then
				local v = tenir()
				c.voix = v
				v.lecteur.Asset = l[1].id
			end
			if not (c.voix :: Voix).lecteur.IsReady and p.change < 6 then
				return false
			end
		end
	end
	return true
end
local function avancerMusiques(dt: number)
	danger += math.clamp(dangerVise - danger, -dt / R.DescenteCombat, dt / R.MonteeCombat)
	for i = #pistes, 1, -1 do
		local p = pistes[i]
		p.change += dt
		if not p.partie and not p.sortie then
			if not prete(p) then
				continue
			end
			-- Toutes les couches partent à la même heure du mélangeur : elles restent calées pour toujours.
			p.partie, p.change = true, 0
			local ok, heure = pcall(function()
				return (SoundService :: any):GetMixerTime()
			end)
			for _, c in p.couches do
				local l = prises(c.nom)
				if #l > 0 then
					local v = c.voix or tenir()
					c.voix = v
					lancer(v, c.nom, "musique", l[1], p.def.une ~= true, 0, l[1].vitesse, if ok and l[1].id then heure + 0.08 else nil)
					placer(v, nil, 0)
				end
			end
		end
		p.entree = math.clamp(p.entree + (if p.sortie then -dt else dt) / (if p.def.une and not p.sortie then 0.15 else R.Fondu), 0, 1)
		for k, c in p.couches do
			local v = c.voix
			if v and v.occupee then
				c.gain = gainDe(p, k)
				regler(v, Config.Liste[c.nom].volume * c.gain * math.sin(p.entree * math.pi / 2), v.vitesse)
			end
		end
		if p.partie and not p.sortie then
			if p.def.suite and p.change > p.duree * 2 - R.Fondu then
				p.sortie = true
				local n = preparer(p.nom, p.def, p.rang % #p.def.suite + 1)
				if courante == p then
					courante = n
				end
			elseif p.def.une and p.change > p.duree - 0.4 then
				p.sortie = true
				if courante == p then
					courante = nil
					Sons.musique(p.puis)
				end
			end
		end
		if p.sortie and p.entree <= 0 then
			for _, c in p.couches do
				if c.voix then
					rendre(c.voix)
				end
			end
			table.remove(pistes, table.find(pistes, p) :: number)
		end
	end
end

-- ===== Le mixage
local coupe = false
function Sons.appliquerOptions()
	local o = Contexte.options
	general.Volume = o.volume or 0.8
	for _, c in CATEGORIES do
		local v = o[OPTIONS[c]]
		cats[c].volume.Volume = (if v == nil then 1 else v) * R.Volumes[c] * (if coupe and c ~= "interface" then 0 else 1)
	end
end
-- Silence total pendant un court instant.
function Sons.silence(oui: boolean)
	coupe = oui
	Sons.appliquerOptions()
end
-- Le monde s'étouffe (0 = normal, 1 = très sourd).
function Sons.etouffer(part: number, temps: number)
	TweenService:Create(monde, TweenInfo.new(temps, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { HighGain = -46 * part, MidGain = -16 * part, LowGain = -2 * part }):Play()
end

function Sons.avancer(dt: number)
	brancherCamera()
	local t = os.clock()
	for _, v in voix do
		if v.occupee and not v.tenue then
			local finie = t > v.fin
			if v.entier and t - v.debut > 0.4 and not v.lecteur.IsPlaying then
				finie = true
			end
			if finie then
				arreter(v)
			elseif v.portee > 0 and v.pos then
				local p = if v.ou then position(v.ou) else nil
				if p and p ~= v.pos then
					v.pos = p
					v.ancre.WorldPosition = p
				end
				assourdir(v, ((v.pos :: Vector3) - oreille()).Magnitude)
			end
		end
	end
	avancerBoucles(dt)
	avancerMusiques(dt)
	-- Un cri ou une transformation : la musique et le décor baissent, puis remontent en douceur.
	local bas = t < priorite
	for c, part in { musique = R.BaisseMusique, decor = R.BaisseDecor } :: { [string]: number } do
		local f = cats[c].baisse
		local but = if bas then part else 1
		if f.Volume ~= but then
			f.Volume += math.clamp(but - f.Volume, -dt * 4, dt * 0.5)
		end
	end
	if Apercu.possible then
		Apercu.avancer()
	end
end

-- Une nouvelle source est arrivée : les sons continus et la musique repartent avec elle.
function Sons.recharger()
	table.clear(memoire)
	for _, b in boucles do
		if b.voix then
			rendre(b.voix)
			b.voix = nil
		end
	end
	local c = courante
	if c then
		c.sortie = true
		courante = preparer(c.nom, c.def, c.rang, c.puis)
	end
end

-- Charge les grands fichiers d'avance : sans ça, le premier coup de lame s'entendrait en retard.
function Sons.precharger()
	local lecteurs: { [string]: any } = {}
	local liste: { Instance } = {}
	local vides: { string } = {}
	for nom, id in Config.Planches do
		if id ~= "" then
			local l = noeud("AudioPlayer", "Chargement " .. nom)
			l.Asset = adresse(id)
			lecteurs[nom] = l
			table.insert(liste, l)
		else
			table.insert(vides, nom)
		end
	end
	-- Les sons donnés par leur numéro (cris, sons fournis) : chargés d'avance, et leur vraie durée est lue dans le fichier.
	local seuls: { [string]: any } = {}
	for nom, d in Config.Liste do
		if d.id and d.id ~= "" or (ReplicatedStorage:FindFirstChild("Sons") and ReplicatedStorage.Sons:FindFirstChild(nom)) then
			for _, p in prises(nom) do
				if p.entier and p.id and not seuls[p.id] then
					local l = noeud("AudioPlayer", "Chargement " .. nom)
					l.Asset = p.id
					seuls[p.id] = l
					table.insert(liste, l)
				end
			end
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(liste)
	end)
	for id, l in seuls do
		longueurs[id] = l.TimeLength
	end
	for nom, l in lecteurs do
		local limiteDeTemps = os.clock() + 15
		while not l.IsReady and os.clock() < limiteDeTemps do
			task.wait(0.25)
		end
		if not l.IsReady then
			refusees[nom] = true
			prevenir("refus_" .. nom, `Roblox ne lit pas le fichier de sons « {nom} » ({Config.Planches[nom]}). Vérifie le numéro, et donne l'autorisation à ton jeu dans la page du son.`)
			table.insert(vides, nom)
		end
	end
	if #vides == 0 then
		return
	end
	-- Rien d'importé : dans Studio, on joue la version légère rangée dans le jeu.
	table.sort(vides, function(a, b)
		return (if a == "equipement" then 0 elseif a == "titans" then 1 elseif a == "musique_lobby" then 2 else 3) < (if b == "equipement" then 0 elseif b == "titans" then 1 elseif b == "musique_lobby" then 2 else 3)
	end)
	-- Un fichier en retard est redemandé : les vrais sons finissent toujours par arriver.
	for tour = 1, 3 do
		local reste: { string } = {}
		for _, nom in vides do
			if Apercu.charger(nom) then
				Sons.recharger()
			else
				table.insert(reste, nom)
			end
		end
		vides = reste
		if #vides == 0 or Apercu.refus or not RunService:IsStudio() then
			break
		end
		task.wait(2 * tour)
	end
	if not RunService:IsStudio() then
		return
	elseif Apercu.refus then
		warn("[VERTIGE] Sons : ce Studio ne peut pas jouer la version légère (partie ouverte à plusieurs avec « Team Create »). Les bruits que tu entends sont ceux de Roblox. Pour avoir les vrais, importe les 5 fichiers de sons : tout est dans ServerStorage > LISEZ_SONS.")
	elseif #vides > 0 then
		warn(`[VERTIGE] Sons : la version légère de {table.concat(vides, ", ")} n'est pas arrivée. Arrête l'essai et relance-le.`)
	else
		print("[VERTIGE] Sons : tous les sons sont prêts (version légère de Studio). Avant de publier, importe les 5 fichiers : ServerStorage > LISEZ_SONS.")
	end
end

-- Pour la salle de test : tous les noms, rangés par catégorie.
function Sons.noms(): { { cat: string, noms: { string } } }
	local r = {}
	for _, c in CATEGORIES do
		local noms = {}
		for nom, d in Config.Liste do
			if d.cat == c then
				table.insert(noms, nom)
			end
		end
		table.sort(noms)
		table.insert(r, { cat = c, noms = noms })
	end
	return r
end
function Sons.source(nom: string): string
	local l = prises(nom)
	return if #l == 0 then "à importer" elseif not l[1].id then "version Studio" elseif string.find(l[1].id :: string, "rbxasset://") then "secours Roblox" else "importé"
end

Contexte.sur("options", Sons.appliquerOptions)
Sons.appliquerOptions()
brancherCamera()
return Sons

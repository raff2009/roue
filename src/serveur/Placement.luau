--!strict
-- Tire au hasard les titans d'une mission et les répartit dans toute la map, avant que la mission commence.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local CE = require(Vertige.Config.Ennemis)
local Maths = require(Vertige.Commun.Maths)
local Titans = require(script.Parent.Titans)
local Navigation = require(script.Parent.Navigation)
local Placement = {}
local V = Vector3.new
local h = Maths.hasard(os.time() % 83477)

local function melanger(liste: { any }): { any }
	for i = #liste, 2, -1 do
		local j = Maths.tirerEntier(h, 1, i)
		liste[i], liste[j] = liste[j], liste[i]
	end
	return liste
end

-- 1. LES APPARENCES ---------------------------------------------------------------------------------
-- Comme un paquet de cartes : on ne retire un corps, un visage ou une coiffure qu'une fois tous les autres sortis.
-- Une combinaison déjà prise n'est jamais redonnée : deux titans ne se ressemblent pas.
function Placement.apparences(): any
	return { paquets = {}, prises = {} }
end
local function carte(A: any, quoi: string): any
	local paquet = A.paquets[quoi]
	if not paquet or #paquet == 0 then
		paquet = melanger(table.clone((CE :: any)[quoi]))
		A.paquets[quoi] = paquet
	end
	return table.remove(paquet)
end
function Placement.look(A: any, corps: string?, visage: string?, coiffure: string?): any
	local c, v, x
	for _ = 1, 40 do
		c, v, x = corps or carte(A, "Corps"), visage or carte(A, "Visages"), coiffure or carte(A, "Coiffures")
		if not A.prises[c .. v .. x] then
			break
		end
	end
	A.prises[c .. v .. x] = true
	return { corps = c, visage = v, coiffure = x, peau = Maths.tirerEntier(h, 1, #CE.Peaux), cheveux = Maths.tirerEntier(h, 1, #CE.Cheveux) }
end

-- 2. UN TITAN ---------------------------------------------------------------------------------------
-- `regle` : une ligne de Config/Ennemis > Rangs.
function Placement.fiche(type_: string, regle: any, look: any, taille: string?): any
	local T = CE.Types[type_]
	local nom = taille
	if not nom then
		local x = Maths.tirer(h)
		for _, n in { "petit", "moyen", "grand" } do
			x -= T.tailles[n]
			nom = n
			if x <= 0 then
				break
			end
		end
	end
	local S = CE.Tailles[nom :: string]
	local vite = S.vitesse * (regle.vitesse or 1)
	return {
		modele = "ennemi_" .. look.corps, look = look, type = type_,
		-- Trois crans de taille : presque invisible, mais un groupe n'est jamais aligné au même niveau.
		taille = S.studs * (0.95 + 0.05 * Maths.tirerEntier(h, 0, 2)),
		vie = S.vie * T.vie * regle.vie, degats = T.degats * regle.degats,
		marche = T.calme * vite, course = T.course * vite, rotation = T.rotation * math.clamp((29 / S.studs) ^ 0.35, 0.75, 1.3),
		vue = T.vue + S.studs, delai = T.delai / regle.cadence, attaques = T.attaques,
		style = Maths.choisir(h, T.allures), rythme = 1 + Maths.tirer(h, -CE.Rythmes, CE.Rythmes), regle = regle,
	}
end

-- 3. LES EMPLACEMENTS -------------------------------------------------------------------------------
-- La map est découpée en zones, remplies à tour de rôle : aucun quartier ne reste vide.
local function zones(depart: Vector3): { { Vector3 } }
	local n = CE.Groupes.zones
	local cases = {}
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in Navigation.libres(2) do
		if Maths.plat(p - depart).Magnitude > CE.Depart + CE.Groupes.rayon then
			table.insert(cases, p)
			x0, x1, z0, z1 = math.min(x0, p.X), math.max(x1, p.X), math.min(z0, p.Z), math.max(z1, p.Z)
		end
	end
	local z: { [number]: { Vector3 } } = {}
	for _, p in cases do
		local i = math.min(n - 1, math.floor((p.X - x0) / math.max(1, x1 - x0) * n))
		local j = math.min(n - 1, math.floor((p.Z - z0) / math.max(1, z1 - z0) * n))
		local k = j * n + i
		z[k] = z[k] or {}
		table.insert(z[k], p)
	end
	local liste = {}
	for _, l in z do
		if #l >= 6 then
			table.insert(liste, l)
		end
	end
	return melanger(liste)
end

-- Compose la mission : { o = fiche, position, groupe }. Rien n'est encore créé.
function Placement.composer(regle: any, depart: Vector3): { any }
	local types = {}
	for nom, k in regle.types do
		for _ = 1, k do
			table.insert(types, nom)
		end
	end
	melanger(types)
	local A = Placement.apparences()
	local Z = zones(depart)
	local places: { { p: Vector3, r: number } } = {}
	local centres: { Vector3 } = {}
	local function loin(p: Vector3, liste: any, mini: number): boolean
		for _, q in liste do
			local ici = if typeof(q) == "Vector3" then q else q.p
			local r = if typeof(q) == "Vector3" then 0 else q.r
			if Maths.plat(ici - p).Magnitude < mini + r then
				return false
			end
		end
		return true
	end
	local sortie = {}
	local tour, i = 0, 1
	while i <= #types do
		local G = CE.Groupes
		local n = if Maths.tirer(h) < G.seul then 1 else Maths.tirerEntier(h, G.min, G.max)
		n = math.min(n, #types - i + 1)
		local zone = Z[tour % #Z + 1]
		tour += 1
		-- Un endroit libre, loin des autres groupes.
		local centre = zone[1]
		for essai = 1, 24 do
			centre = Maths.choisir(h, zone)
			if loin(centre, centres, G.ecart * (1 - essai / 40)) then
				break
			end
		end
		table.insert(centres, centre)
		local groupe = if n > 1 then { but = nil, fin = 0, rayon = G.rayon } else nil
		local lacet = Maths.tirer(h, -math.pi, math.pi)
		for k = 1, n do
			local o = Placement.fiche(types[i], regle, Placement.look(A))
			i += 1
			local couche = if o.type == "quatre" or o.taille < 24 then 1 else 2
			local place = centre
			for essai = 1, 30 do
				local a = Maths.tirer(h, 0, math.pi * 2)
				local d = if k == 1 and essai == 1 then 0 else Maths.tirer(h, 0.3, 1) * (G.rayon + o.taille * 0.4) * (1 + essai / 20)
				local p = Navigation.pointLibre(centre + V(math.cos(a) * d, 0, math.sin(a) * d), couche)
				if loin(p, places, o.taille * 0.36) and Maths.plat(p - depart).Magnitude > CE.Depart and not Navigation.bouchee(p.X, p.Z, couche) then
					place = p
					break
				end
			end
			table.insert(places, { p = place, r = o.taille * 0.36 })
			o.position, o.groupe, o.lacet, o.pret = place, groupe, lacet + Maths.tirer(h, -0.7, 0.7), true
			table.insert(sortie, o)
		end
	end
	return sortie
end

-- Crée les titans petit à petit. `avance(fait, total)` : pour l'écran de chargement. Renvoie la liste créée.
function Placement.placer(regle: any, depart: Vector3, avance: (number, number) -> (), continuer: () -> boolean): { any }
	local liste = Placement.composer(regle, depart)
	local crees = {}
	for i, o in liste do
		if not continuer() then
			break
		end
		table.insert(crees, Titans.creer(o))
		if i % CE.ParImage == 0 or i == #liste then
			avance(i, #liste)
			task.wait()
		end
	end
	return crees
end

-- Un seul titan près d'un point : entraînement et commande de test.
function Placement.un(type_: string, regle: any, p: Vector3, A: any?, taille: string?, corps: string?, visage: string?, coiffure: string?): any
	local o = Placement.fiche(type_, regle, Placement.look(A or Placement.apparences(), corps, visage, coiffure), taille)
	o.position = p
	return Titans.creer(o)
end

return Placement

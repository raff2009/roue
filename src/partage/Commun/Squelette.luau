--!strict
-- Squelette commun à tous les titans, réglé sur les vraies mesures de chaque modèle 3D.
-- Il calcule où se trouve chaque os, sans rien afficher : le serveur s'en sert pour vérifier
-- les coups, le client pour animer le modèle.
-- Au repos, le corps est debout, bras le long du corps, et regarde vers -Z.
local Squelette = {}

export type Rig = { repos: { [string]: Vector3 }, bouts: { [string]: Vector3 }, rayons: { [string]: number }, oeil: Vector3, nuque: Vector3, dos: number?, fins: { [string]: Vector3 }? }
export type Os = { nom: string, parent: number, decalage: Vector3 }
export type Squelette = {
	taille: number, os: { Os }, index: { [string]: number }, repos: { CFrame }, longueurs: { [string]: number },
	aligne: { CFrame }, rayons: { number }, nuque: Vector3, oeil: Vector3, bouts: { [string]: Vector3 }, dos: number,
	claviculeG: Vector3?, claviculeD: Vector3?,
}
export type Pose = { [string]: CFrame }

local ORDRE: { { any } } = {
	{ "bassin", nil }, { "colonne", "bassin" }, { "buste", "colonne" }, { "cou", "buste" }, { "tete", "cou" },
	{ "epauleG", "buste" }, { "coudeG", "epauleG" }, { "poignetG", "coudeG" }, { "doigtsG", "poignetG" }, { "phalangeG", "doigtsG" }, { "pouceG", "poignetG" },
	{ "epauleD", "buste" }, { "coudeD", "epauleD" }, { "poignetD", "coudeD" }, { "doigtsD", "poignetD" }, { "phalangeD", "doigtsD" }, { "pouceD", "poignetD" },
	{ "hancheG", "bassin" }, { "genouG", "hancheG" }, { "chevilleG", "genouG" }, { "orteilG", "chevilleG" },
	{ "hancheD", "bassin" }, { "genouD", "hancheD" }, { "chevilleD", "genouD" }, { "orteilD", "chevilleD" },
}
Squelette.Ordre = ORDRE

-- Les os fins, seulement pour l'affichage : clavicules, trois phalanges par doigt, mâchoire, yeux, paupières, sourcils, cheveux.
-- Même ordre que dans outils/squelette/titans.py : les modèles s'y réfèrent par leur numéro.
export type Fin = { nom: string, parent: string, role: string, cote: string, doigt: string?, part: number }
local FINS: { Fin } = {}
for _, c in { "G", "D" } do
	table.insert(FINS, { nom = "clavicule" .. c, parent = "buste", role = "clavicule", cote = c, part = 1 })
	for _, d in { "index", "majeur", "annulaire", "auriculaire", "pouce" } do
		for k = 1, 3 do
			table.insert(FINS, { nom = d .. k .. c, parent = if k == 1 then "poignet" .. c else d .. (k - 1) .. c, role = "doigt", cote = c, doigt = d, part = k })
		end
	end
end
for _, f in { { "machoire", "machoire", "" }, { "oeilG", "oeil", "G" }, { "oeilD", "oeil", "D" }, { "paupieres", "paupieres", "" }, { "sourcils", "sourcils", "" }, { "cheveux", "cheveux", "" } } do
	table.insert(FINS, { nom = f[1], parent = "tete", role = f[2], cote = f[3], part = 1 })
end
Squelette.Fins = FINS
local BAS = Vector3.new(0, -1, 0)

-- Plus petite rotation qui amène la direction a sur la direction b.
function Squelette.tourner(a: Vector3, b: Vector3): CFrame
	local u, v = a.Unit, b.Unit
	local axe = u:Cross(v)
	local m = axe.Magnitude
	if m < 1e-6 then
		return if u:Dot(v) > 0 then CFrame.new() else CFrame.Angles(math.pi, 0, 0)
	end
	return CFrame.fromAxisAngle(axe / m, math.atan2(m, u:Dot(v)))
end

-- Construit le squelette à la taille voulue. Le modèle est en pose « bras écartés » :
-- `aligne` est la rotation qui ramène chaque os vers le repos, bras le long du corps.
function Squelette.creer(taille: number, rig: Rig): Squelette
	local r = rig.repos
	local a: { [string]: CFrame } = {}
	local id = CFrame.new()
	for _, n in { "bassin", "colonne", "buste", "cou", "tete" } do
		a[n] = id
	end
	for _, c in { "G", "D" } do
		a["epaule" .. c] = Squelette.tourner(r["coude" .. c] - r["epaule" .. c], BAS)
		a["coude" .. c] = Squelette.tourner(r["poignet" .. c] - r["coude" .. c], BAS)
		for _, n in { "poignet", "doigts", "phalange", "pouce" } do
			a[n .. c] = a["coude" .. c]
		end
		a["hanche" .. c] = Squelette.tourner(r["genou" .. c] - r["hanche" .. c], BAS)
		a["genou" .. c] = Squelette.tourner(r["cheville" .. c] - r["genou" .. c], BAS)
		a["cheville" .. c] = id
		a["orteil" .. c] = id
	end
	local os: { Os }, index: { [string]: number }, repos: { CFrame }, aligne: { CFrame }, rayons: { number } = {}, {}, {}, {}, {}
	local lg = function(x: string, y: string): number
		return (r[y] - r[x]).Magnitude * taille
	end
	local cheville = (r.chevilleG.Y + r.chevilleD.Y) / 2 * taille
	local hanche = (r.hancheG.Y + r.hancheD.Y) / 2
	local hauteurBassin = cheville + (lg("hancheG", "genouG") + lg("genouG", "chevilleG") + lg("hancheD", "genouD") + lg("genouD", "chevilleD")) / 2 + (r.bassin.Y - hanche) * taille
	for i, paire in ORDRE do
		local nom = paire[1] :: string
		local parent = paire[2]
		index[nom] = i
		aligne[i] = a[nom]
		rayons[i] = (rig.rayons[nom] or 0.04) * taille
		local dec
		if parent then
			dec = a[parent] * ((r[nom] - r[parent]) * taille)
		else
			dec = Vector3.new(0, hauteurBassin, 0)
		end
		os[i] = { nom = nom, parent = if parent then index[parent] else 0, decalage = dec }
		repos[i] = if parent then repos[index[parent]] * CFrame.new(dec) else CFrame.new(dec)
	end
	local fins = rig.fins
	local bouts = {}
	for n, p in rig.bouts do
		bouts[n] = a[n] * ((p - r[n]) * taille)
	end
	return {
		claviculeG = if fins and fins.claviculeG then (r.epauleG - fins.claviculeG) * taille else nil, -- de la clavicule à l'épaule
		claviculeD = if fins and fins.claviculeD then (r.epauleD - fins.claviculeD) * taille else nil,
		taille = taille, os = os, index = index, repos = repos, aligne = aligne, rayons = rayons, bouts = bouts, dos = rig.dos or 0,
		nuque = (rig.nuque - r.cou) * taille, oeil = (rig.oeil - r.tete) * taille,
		longueurs = {
			cuisse = (lg("hancheG", "genouG") + lg("hancheD", "genouD")) / 2, tibia = (lg("genouG", "chevilleG") + lg("genouD", "chevilleD")) / 2,
			pied = cheville, brasG = lg("epauleG", "coudeG"), avantG = lg("coudeG", "poignetG"), brasD = lg("epauleD", "coudeD"), avantD = lg("coudeD", "poignetD"),
			main = lg("poignetG", "doigtsG") * 1.6, bassin = hauteurBassin,
		},
	}
end

-- Place chaque os dans le monde. `racine` est le point au sol, entre les pieds.
-- pose[nom] = rotation locale de l'os (le bassin peut aussi se déplacer).
function Squelette.resoudre(s: Squelette, racine: CFrame, pose: Pose, sortie: { CFrame }): { CFrame }
	for i, o in s.os do
		local base = if o.parent == 0 then racine else sortie[o.parent]
		local r = pose[o.nom]
		if r then
			sortie[i] = base * CFrame.new(o.decalage) * r
		else
			sortie[i] = base * CFrame.new(o.decalage)
		end
	end
	return sortie
end

-- Un os porte souvent plusieurs fils : le bassin continue vers la colonne, le buste vers le cou.
local SUITE: { [string]: string } = { bassin = "colonne", buste = "cou" }
-- Capsule d'un os dans le monde : deux extrémités et un rayon. C'est la zone que l'on touche.
function Squelette.capsule(s: any, monde: { CFrame }, i: number): (Vector3, Vector3, number)
	local bouts = s.capsules
	if not bouts then
		bouts = {}
		for k, o in s.os do
			local fils: number? = nil
			local suite = SUITE[o.nom]
			for n, e in s.os do
				if e.parent == k and (suite == nil or e.nom == suite) then
					fils = n
					break
				end
			end
			bouts[k] = fils or (s.bouts[o.nom] or Vector3.new(0, if o.nom == "tete" then s.taille * 0.04 else -s.taille * 0.015, 0))
		end
		s.capsules = bouts
	end
	local a, b = monde[i], bouts[i]
	return a.Position, if type(b) == "number" then monde[b].Position else a * b, s.rayons[i]
end

-- Calcule seulement un os (utile au serveur, qui n'a pas besoin de tout le corps).
function Squelette.os(s: Squelette, racine: CFrame, pose: Pose, nom: string): CFrame
	local chaine = {}
	local i = s.index[nom]
	while i and i ~= 0 do
		table.insert(chaine, i)
		i = s.os[i].parent
	end
	local cf = racine
	for k = #chaine, 1, -1 do
		local o = s.os[chaine[k]]
		cf = cf * CFrame.new(o.decalage)
		local r = pose[o.nom]
		if r then
			cf = cf * r
		end
	end
	return cf
end

-- Plie un membre de deux os pour que son bout touche `cible`.
-- `pole` : côté vers lequel pointe le coude ou le genou. `avant` : vrai pour un genou.
-- Renvoie l'orientation monde de l'os du haut et de l'os du bas.
function Squelette.plier(origine: Vector3, cible: Vector3, l1: number, l2: number, pole: Vector3, avant: boolean, souple: number?): (CFrame, CFrame, Vector3)
	local vers = cible - origine
	local dist = vers.Magnitude
	local dir = if dist > 1e-4 then vers / dist else Vector3.new(0, -1, 0)
	-- Membre souple : il ralentit avant d'être tendu, au lieu de claquer d'un coup.
	if souple then
		local m = souple * (l1 + l2)
		local debut = (l1 + l2) * 0.999 - m
		if dist > debut then
			dist = debut + m * (1 - math.exp(-(dist - debut) / m))
		end
	end
	dist = math.clamp(dist, math.abs(l1 - l2) + 0.01, (l1 + l2) * 0.999)
	local perp = pole - dir * pole:Dot(dir)
	if perp.Magnitude < 1e-3 then
		perp = Vector3.new(0, 0, -1) - dir * (-dir.Z)
		if perp.Magnitude < 1e-3 then
			perp = Vector3.new(1, 0, 0) - dir * dir.X
		end
	end
	perp = perp.Unit
	local cosA = math.clamp((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1)
	local sinA = math.sqrt(1 - cosA * cosA)
	local coude = origine + dir * (cosA * l1) + perp * (sinA * l1)
	local bout = origine + dir * dist
	local arriere = if avant then -perp else perp
	local function base(a: Vector3, b: Vector3): CFrame
		local haut = (a - b).Unit
		local z = arriere - haut * arriere:Dot(haut)
		if z.Magnitude < 1e-3 then
			z = haut:Cross(Vector3.new(1, 0, 0))
		end
		z = z.Unit
		local x = haut:Cross(z)
		return CFrame.fromMatrix(Vector3.new(0, 0, 0), x, haut, z)
	end
	return base(origine, coude), base(coude, bout), coude
end

return Squelette

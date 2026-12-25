--!strict
-- Les coups de lame côté joueur : le coup part tout de suite, le serveur confirme les dégâts.
-- Aussi : lames neuves, caisses, main d'un titan, dégâts reçus et mort.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Combat)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Contexte = require(script.Parent.Contexte)
local Vol = require(script.Parent.Vol)
local Camera = require(script.Parent.Camera)
local Poses = require(script.Parent.Poses)
local Equipement = require(script.Parent.Equipement)
local Lances = require(script.Parent.Lances)
local RenduTitans = require(script.Parent.RenduTitans)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Combat = {}
local V = Vector3.new
local rgb = Color3.fromRGB

local ZONES: { [string]: number } = { nuque = 0.1, yeux = 0.09, jambeG = 0.13, jambeD = 0.13, brasG = 0.12, brasD = 0.12 }
local PRIORITE: { [string]: number } = { nuque = 3, yeux = 1.6, jambeG = 1, jambeD = 1, brasG = 1, brasD = 1 }

local dernier, sens = -9, 1
local nomCoup = "fauche" -- le coup en cours
local precedent = "" -- jamais deux fois le même coup d'affilée
local fin, touche = 0, true
local debutFenetre = 0 -- la lame ne coupe qu'à partir de l'impact du geste
local avant: Vector3? = nil
local pointe = 0 -- vitesse la plus haute des derniers instants
local rechargeFin = 0
local force = 0 -- charge du coup en cours, de 0 à 1
local murDit = false
-- Clic maintenu : { debut, prete }. Le coup part seulement quand on relâche.
local arme: any = nil
local executions = 0
Combat.cible = nil :: any -- titan fixé pendant la préparation
Combat.charge = 0 -- pour le viseur
-- D'où part l'éclat de coupe, vu du joueur, pour chaque coup.
local TRAIT: { [string]: Vector3 } = { fauche = V(1, 0.1, 0), remontee = V(1, -0.75, 0), descente = V(1, 0.75, 0), croix = V(0.35, 1, 0), marteau = V(0.08, 1, 0), tourbillon = V(1, 0, 0) }

local function avis(texte: string)
	Contexte.dire("avis", texte)
end

-- Le coup suit le mouvement : on tombe -> piqué, on file à gauche -> de droite à gauche, on monte -> remontée.
local function choisir(charge: number): (string, number)
	local v = Vol.moteur.vitesse
	local r = Contexte.racine
	local cote = if r then v:Dot((CFrame.Angles(0, Camera.lacet, 0)).RightVector) else 0
	local vite = v.Magnitude
	-- Sens : celui du déplacement. Tout droit, on alterne.
	local s = if math.abs(cote) > 22 then (if cote > 0 then -1 else 1) else -sens
	if charge >= 0.95 and Vol.mode == "air" and vite > C.VitesseTourbillon then
		return "tourbillon", s
	end
	local noms: { string }
	if Vol.mode == "air" and v.Y < -52 and Maths.plat(v).Magnitude < -v.Y * 1.6 then
		noms = { "marteau", "descente" }
	elseif v.Y > 34 then
		noms = { "remontee", "croix", "fauche" }
	elseif v.Y < -30 then
		noms = { "descente", "croix", "fauche" }
	else
		noms = { "fauche", "croix", "descente", "remontee" }
	end
	for _, n in noms do
		if n ~= precedent then
			return n, s
		end
	end
	return noms[1], s
end

-- Le titan que l'on vise : le soldat garde les yeux sur lui, même en volant.
local function viserCible(r: BasePart): any
	local dir = Camera.regard()
	local mieux, note = nil, 0.55
	for _, t in RenduTitans.liste do
		if not t.mort then
			local p = t.corps:point("nuque")
			local d = p - r.Position
			local n = d.Magnitude
			if n < C.PorteeFixe + t.taille then
				local k = dir:Dot(d / math.max(n, 0.1)) * (1.15 - 0.3 * n / (C.PorteeFixe + t.taille))
				if k > note then
					mieux, note = t, k
				end
			end
		end
	end
	return mieux
end

local function partir(charge: number)
	local r = Contexte.racine :: BasePart
	nomCoup, sens = choisir(charge)
	precedent = nomCoup
	force = charge
	dernier = os.clock()
	local temps = Poses.frapper(Contexte.perso, nomCoup, sens, charge)
	debutFenetre = dernier + temps - 0.07
	fin = debutFenetre + C.FenetreCoup + (if nomCoup == "tourbillon" then 0.35 else 0)
	touche, murDit = false, false
	avant = r.Position
	Poses.arme = 0
	Camera.charge = 0
	Combat.cible, Combat.charge = nil, 0
	task.delay(math.max(0, temps - 0.09), function()
		Sons.jouer(if nomCoup == "tourbillon" then "lame_tourbillon" elseif charge > 0.6 then "lame_lourde" else "lame", r, 1, 0.9 + math.random() * 0.2)
		Camera.recul = if charge > 0.6 then 7 else 3 -- la caméra recule d'un coup à la frappe
	end)
end

local dernierTir = 0
local function tirerLance()
	local r = Contexte.racine :: BasePart
	local a = Contexte.armes
	local t = os.clock()
	if t < rechargeFin or t - dernierTir < C.DelaiLance then
		return
	end
	local cote = if a.D then "D" elseif a.G then "G" else nil
	if not cote then
		if a.lances > 0 then
			Reseau.Action:FireServer("lance", r.Position, Camera.regard()) -- demande la recharge
		else
			avis("PLUS DE LANCES : va te ravitailler")
		end
		Sons.jouer("gaz_vide", nil, 1)
		return
	end
	dernierTir = t
	-- La lance part du bras et vise ce que montre le viseur.
	local origine, dir = Camera.rayon()
	origine += dir * math.max(0, (r.Position - origine):Dot(dir))
	local x = workspace:Raycast(origine, dir * C.PorteeLance, Vol.solide)
	local _, dt = RenduTitans.viser(origine, dir, if x then x.Distance else C.PorteeLance, 2)
	local but = origine + dir * (dt or (if x then x.Distance else C.PorteeLance * 0.7))
	local depart = r.Position + r.CFrame.RightVector * (if cote == "D" then 1.6 else -1.6) + V(0, 1.2, 0)
	local d = Maths.unite(but - depart, dir)
	-- On vise un peu plus haut : la lance retombe en chemin.
	local vol = (but - depart).Magnitude / C.VitesseLance
	d = Maths.unite(d + V(0, 0.5 * C.ChuteLance * vol / C.VitesseLance, 0))
	a[cote] = false
	Poses.lancer(Contexte.perso, cote)
	Reseau.Action:FireServer("lance", depart, d)
	Camera.secouer(0.4)
	Camera.recul = 8
	if Vol.mode == "air" then
		Vol.moteur.vitesse -= d * C.Recul
	end
	Contexte.dire("armes")
end

local function recharger()
	local a = Contexte.armes
	if a.arme == "lances" then
		if a.lances > 0 and not (a.D and a.G) and os.clock() > rechargeFin then
			Reseau.Action:FireServer("lance", (Contexte.racine :: BasePart).Position, Camera.regard())
		end
		return
	end
	if a.paires <= 0 then
		avis("PLUS DE LAMES : va te ravitailler")
	elseif a.lame < C.SoliditeLame and os.clock() > rechargeFin then
		Reseau.Action:FireServer("recharger")
	end
end

-- Clic enfoncé : position d'attaque. Rien ne part encore.
function Combat.appuyer()
	if Contexte.pris then
		local p = Contexte.pris
		p.reste = math.max(0, p.reste - 1)
		Reseau.Action:FireServer("liberer")
		Camera.secouer(0.35)
		Poses.frapperMain(Contexte.perso)
		Contexte.dire("clicPrise")
		return
	end
	if Contexte.armes.arme == "lances" then
		tirerLance()
		return
	end
	if Contexte.armes.lame <= 0 then
		recharger() -- lames cassées : le clic lance directement le changement
		return
	end
	if os.clock() < rechargeFin then
		return
	end
	arme = { debut = os.clock(), prete = false }
	Reseau.Action:FireServer("armer")
end

-- Clic relâché : le coup part. Un clic très court donne quand même une petite préparation.
function Combat.relacher()
	local a = arme
	arme = nil
	if not a then
		return
	end
	Reseau.Action:FireServer("relacher")
	local charge = Maths.plage(os.clock() - a.debut, 0.14, C.TempsCharge)
	local attente = C.Delai - (os.clock() - dernier)
	if attente > 0.16 then
		Poses.arme, Camera.charge = 0, 0
		return
	end
	task.delay(math.max(0, attente), function()
		if Contexte.enJeu() and not Contexte.forme and not Contexte.pris and Contexte.armes.lame > 0 then
			partir(charge)
		end
	end)
end
function Combat.abandonner()
	arme = nil
	Poses.arme, Camera.charge = 0, 0
	Combat.cible, Combat.charge = nil, 0
end

local function chercher(r: BasePart)
	local a, b = avant or r.Position, r.Position
	local ici, vitesse = b, pointe
	local mieux, mt, mz, mp = 0, nil, nil, nil
	local large = if nomCoup == "tourbillon" then 1.35 else 1
	for _, t in RenduTitans.liste do
		if not t.mort and (t.pos - b).Magnitude < t.taille * 1.4 + 40 then
			for zone, rayon in ZONES do
				local p = t.corps:point(zone)
				local d = Maths.distanceSegment(p, a, b)
				local portee = C.Portee * large + rayon * t.taille
				if d < portee then
					local note = PRIORITE[zone] * (1.15 - d / portee * 0.6)
					if note > mieux then
						mieux, mt, mz, mp = note, t, zone, p
					end
				end
			end
			if not mt then
				local _, prof = t.corps:toucher(b, C.Portee * 0.62)
				if prof > 0 then
					mieux, mt, mz, mp = 0.1, t, "corps", b + Maths.unite(Vol.moteur.vitesse, r.CFrame.LookVector) * 4
				end
			end
		end
	end
	avant = b
	if not mt or not mz or not mp then
		-- La lame rencontre un mur : étincelles et un peu d'usure.
		if not murDit then
			local devant = Maths.unite(Vol.moteur.vitesse, r.CFrame.LookVector)
			local x = workspace:Raycast(b, devant * 7, Vol.solide) or workspace:Raycast(b, r.CFrame.RightVector * -sens * 6, Vol.solide)
			if x then
				murDit = true
				Reseau.Action:FireServer("mur")
				Effets.souffle("etincelle", x.Position, 16, 1, x.Normal)
				Sons.jouer("lame_rebond", x.Position, 0.7, 1.1)
				Camera.secouer(0.2)
			end
		end
		return
	end
	local mur = workspace:Raycast(ici, (mp - ici) * 0.94, Vol.solide)
	if mur and mur.Distance < (mp - ici).Magnitude - 4 then
		return
	end
	touche = true
	Reseau.Action:FireServer("frapper", { id = mt.id, zone = mz, position = ici, vitesse = math.min(255, vitesse) })
	-- Effet immédiat, en quatre temps : contact, arrêt sur image, éclat, vapeur.
	Vol.ralenti = if mz == "nuque" then C.ArretNuque elseif force > 0.6 then C.ArretCharge else C.ArretCoup
	mt.corps.anim:figer(Vol.ralenti)
	local trait = TRAIT[nomCoup] or TRAIT.fauche
	local dir = r.CFrame.RightVector * (-sens * trait.X) - V(0, trait.Y, 0)
	Effets.coupe(mp, dir, if mz == "nuque" then 32 else 15 + 8 * force, nil, mz == "nuque" or force > 0.8)
	Effets.souffle("eclat", mp, if mz == "nuque" then 18 else 9, 1)
	Effets.souffle("etincelle", mp, 8, 1, dir)
	Effets.souffle("vapeur", mp, 4, math.clamp(mt.taille / 40, 0.5, 2), dir)
	Camera.recul = if mz == "nuque" then -9 else -4
	Camera.choquer(dir, if mz == "nuque" then 0.7 else 0.35 + 0.25 * force)
	Sons.jouer("lame_touche", mp, 1)
end

-- Position d'attaque : les lames partent en arrière, le regard suit le titan, la caméra se rapproche.
local function preparer(r: BasePart)
	local a = arme
	if not a then
		Combat.cible, Poses.cible = nil, nil
		return
	end
	local depuis = os.clock() - a.debut
	local charge = Maths.plage(depuis, 0.14, C.TempsCharge)
	Poses.arme = Maths.doux(depuis / 0.13)
	Poses.prochain, Poses.sens = choisir(charge)
	Combat.cible = viserCible(r)
	Poses.cible = if Combat.cible then Combat.cible.corps:point("nuque") else nil
	Combat.charge = charge
	if charge > 0 and not a.arme then
		a.arme = true
		Sons.jouer("lame_garde", Contexte.racine, 1) -- il se met en garde, le coup se prépare
	end
	Camera.charge = 0.35 + 0.65 * charge
	if charge >= 1 and not a.prete then
		-- Prête : un reflet court file le long des lames.
		a.prete = true
		Equipement.reflet(Contexte.perso)
		Sons.jouer("lame_prete", r, 0.8)
	end
end

local prochaineCaisse = 0
Combat.caisse = nil :: Vector3? -- point de ravitaillement à portée
Combat.ravitaille = nil :: any -- { debut, duree } pendant qu'on se ravitaille
function Combat.besoin(): boolean
	local a = Contexte.armes
	return a.lame < C.SoliditeLame or a.paires < C.Paires or a.lances + (if a.G then 1 else 0) + (if a.D then 1 else 0) < C.Lances or Vol.moteur.gaz < Contexte.gazMax * 0.98
end
local function caisses(r: BasePart)
	local t = os.clock()
	if t < prochaineCaisse then
		return
	end
	prochaineCaisse = t + 0.2
	local pres, d = nil, C.RayonCaisse
	for _, c in CollectionService:GetTagged("Ravitaillement") do
		local p = if c:IsA("BasePart") then c.Position elseif c:IsA("Model") then c:GetPivot().Position else nil
		if p and (p - r.Position).Magnitude < d then
			pres, d = p, (p - r.Position).Magnitude
		end
	end
	Combat.caisse = pres
	Contexte.ravitaillable = pres ~= nil and Vol.mode == "sol" and Combat.besoin()
end

function Combat.avancer(dt: number)
	local r = Contexte.racine
	local t = os.clock()
	if not Contexte.enJeu() or not r or Contexte.forme or Contexte.enScene then
		touche = true
		Combat.abandonner()
		return
	end
	local vite = (if Vol.mode == "sol" then r.AssemblyLinearVelocity else Vol.moteur.vitesse).Magnitude
	pointe = math.max(vite, pointe - 260 * dt)
	local p = Contexte.pris
	if p then
		-- Le joueur suit la main du titan.
		local tt = RenduTitans.liste[p.id]
		if tt and t < p.fin + 1 then
			local main = tt.corps:main(p.cote)
			local vers = Maths.unite(tt.corps:point("yeux") - main, V(0, 0, 1))
			local plat = Maths.unite(Maths.plat(vers), V(0, 0, 1))
			r.CFrame = r.CFrame:Lerp(CFrame.lookAt(main, main + plat), Maths.lissage(18, dt))
			r.AssemblyLinearVelocity = Vector3.zero
			r.AssemblyAngularVelocity = Vector3.zero
		else
			Contexte.pris = nil
			Vol.reprendre(Vector3.zero)
		end
		return
	end
	if not touche and t < fin and t >= debutFenetre then
		chercher(r)
	end
	preparer(r)
	caisses(r)
	local g = Poses.de(Contexte.perso)
	Vol.occupe = arme ~= nil or (g ~= nil and g.geste ~= nil)
	-- Un titan tout près : la caméra descend pour le montrer immense.
	local pres = 0
	for _, x in RenduTitans.liste do
		if not x.mort then
			local d = (x.corps:point("nuque") - r.Position).Magnitude
			pres = math.max(pres, 1 - Maths.plage(d, x.taille * 0.5, x.taille * 1.4))
		end
	end
	Camera.pres = pres
end

-------------------------------------------------------------- Réponses du serveur
local TEXTES: { [string]: { any } } = {
	nuque = { rgb(255, 226, 150), 40 }, mort = { rgb(255, 214, 110), 58 }, touche = { rgb(236, 236, 236), 26 }, aveugle = { rgb(180, 220, 255), 34 },
	genoux = { rgb(255, 170, 90), 36 }, bras = { rgb(255, 170, 90), 34 }, rebond = { rgb(170, 170, 176), 24 }, fissure = { rgb(255, 200, 120), 34 },
	articulation = { rgb(255, 170, 90), 40 }, titan = { rgb(255, 190, 120), 40 },
}
local MOTS: { [string]: string } = { mort = "NUQUE TRANCHÉE", aveugle = "AVEUGLÉ", genoux = "À GENOUX", bras = "BRAS TRANCHÉ", fissure = "FISSURE", rebond = "TROP DUR" }

-- Changer de lames, vu par tout le monde : on jette, on engage, on sort les neuves.
local function changer(perso: Model?, duree: number)
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	Poses.recharger(perso)
	task.delay(duree * 0.19, function()
		Equipement.jeterLames(perso)
		Sons.jouer("lame_jeter", r, 1)
	end)
	task.delay(duree * 0.52, function()
		Sons.jouer("fourreau", r, 1)
	end)
	task.delay(duree * 0.68, function()
		Sons.jouer("lame_change", r, 1)
	end)
end

local MESSAGES: { [string]: (...any) -> () } = {
	armes = function(d: any)
		local a = Contexte.armes
		local montee = d.jauge >= 0.999 and a.jauge < 0.999
		local casse = d.lame <= 0 and a.lame > 0
		for cle, v in d do
			a[cle] = v
		end
		if casse and Contexte.enJeu() then
			-- La casse : claquement, éclats d'acier, très court ralenti.
			local r = Contexte.racine :: BasePart
			Combat.abandonner()
			Vol.ralenti = math.max(Vol.ralenti, 0.1)
			Effets.souffle("etincelle", r.Position + Camera.regard() * 3, 26, 1.4)
			Sons.jouer("lame_casse", r, 1)
			Camera.secouer(0.5)
			Contexte.dire("lameCassee")
		end
		Contexte.dire("armes")
		if montee then
			Contexte.dire("jaugePleine")
		end
	end,
	coup = function(id: number, zone: string, effet: string, degats: number, point: Vector3)
		local t = RenduTitans.liste[id]
		local style = TEXTES[effet] or TEXTES.touche
		if degats > 0 then
			Effets.nombre(point + V(0, 3, 0), tostring(degats), style[1], style[2])
		end
		local mot = MOTS[effet]
		if mot then
			Effets.nombre(point + V(0, 9, 0), mot, style[1], 24)
		end
		local taille = if t then t.taille else 30
		if effet == "mort" then
			Vol.ralenti = math.max(Vol.ralenti, C.ArretNuque)
			Effets.souffle("eclat", point, 40, math.clamp(taille / 24, 1, 3))
			Effets.souffle("vapeur", point, 16, math.clamp(taille / 22, 1, 4))
			Sons.jouer("nuque_tranchee", point, 1)
			-- Exécution : une des cinq, puis on repart. Le ralenti ne vient qu'une fois sur trois.
			local n = Poses.executer(Contexte.perso, sens)
			executions += 1
			if executions % 3 == 1 and Contexte.options.ralentis ~= false then
				Vol.lent = C.RalentiExecution
				Camera.recul = -14
			end
			if n == 5 then
				Effets.coupe(point, (Contexte.racine :: BasePart).CFrame.RightVector * sens, 26, nil, false)
			end
			if t then
				RenduTitans.voix(t, "mort", 1)
			end
			Contexte.dire("nuque", degats, force, nomCoup)
		elseif effet == "rebond" then
			Effets.souffle("etincelle", point, 22, 1.4)
			Sons.jouer("lame_rebond", point, 1)
			Camera.secouer(0.5)
		elseif effet == "titan" then
			Effets.souffle("eclat", point, 26, 3)
		else
			Effets.souffle("vapeur", point, 6, math.clamp(taille / 34, 0.6, 2.5))
			if t and math.random() < 0.6 then
				Sons.jouer("grognement", t.corps:os("tete").Position, 1, math.clamp(math.sqrt(38 / taille), 0.55, 1.3), taille / 40)
			end
		end
		local _ = zone
	end,
	coupAllie = function(id: number, zone: string, effet: string, point: Vector3, userId: number?)
		Effets.souffle(if effet == "rebond" then "etincelle" else "eclat", point, 8, 1)
		Sons.jouer(if effet == "mort" then "nuque_tranchee" else "lame_touche", point, 0.5)
		local j = userId and Players:GetPlayerByUserId(userId)
		if j then
			if effet == "mort" then
				Poses.executer(j.Character)
			else
				Poses.frapper(j.Character, ({ "fauche", "remontee", "descente", "croix" })[math.random(1, 4)], if math.random() < 0.5 then 1 else -1, 0.3)
			end
		end
		local _, _ = id, zone
	end,
	recharge = function(duree: number)
		rechargeFin = os.clock() + duree
		Combat.abandonner()
		changer(Contexte.perso, duree)
		Contexte.dire("recharge", duree)
	end,
	rechargeLances = function(duree: number)
		rechargeFin = os.clock() + duree
		Poses.rechargerLances(Contexte.perso, duree)
		Sons.jouer("lance_recharge", nil, 1)
	end,
	gesteAllie = function(userId: number, quoi: string)
		local j = Players:GetPlayerByUserId(userId)
		if j and quoi == "recharge" then
			changer(j.Character, C.TempsRechange)
		elseif j then
			Poses.ravitailler(j.Character, C.TempsRavitaillement)
			Equipement.jeterBonbonne(j.Character)
		end
	end,
	ravitaillement = function(oui: boolean, duree: number)
		Contexte.immobile = oui
		if oui then
			Combat.ravitaille = { debut = os.clock(), duree = duree }
			Combat.abandonner()
			Poses.ravitailler(Contexte.perso, duree)
			Sons.jouer("valve", nil, 1)
			Equipement.jeterBonbonne(Contexte.perso)
		else
			Combat.ravitaille = nil
			Poses.ravitailler(Contexte.perso, 0)
		end
		Contexte.dire("ravitaillement", oui)
	end,
	ravitaille = function(etape: number)
		if etape == 1 then
			Vol.moteur.gaz = Contexte.gazMax
			Sons.jouer("gaz_plein", nil, 1)
			local r = Contexte.racine
			if r then
				Effets.souffle("gaz", r.Position - V(0, 1, 0), 18, 1, V(0, 0.3, 1))
			end
		elseif etape < 6 then
			Sons.jouer("fourreau", nil, 1, 0.94 + etape * 0.03)
		else
			Sons.jouer("caisse", nil, 1)
			avis("RAVITAILLÉ")
		end
		Contexte.dire("plein", etape)
	end,
	lance = function(id: number, userId: number, cote: string, origine: Vector3, v: Vector3)
		local j = Players:GetPlayerByUserId(userId)
		Lances.voler(id, origine, v)
		if j and j ~= Contexte.joueur then
			Poses.lancer(j.Character, cote)
		end
	end,
	lancePlante = Lances.planter,
	lanceExplose = Lances.exploser,
	degats = function(degats: number, dir: Vector3, _source: string?)
		Sons.jouer("degats", nil, 1)
		Camera.secouer(0.6 + degats / 70)
		Contexte.dire("degats", degats, dir)
		if not Contexte.forme and Contexte.vivant and typeof(dir) == "Vector3" then
			Combat.abandonner()
			Vol.pousser(Maths.unite(dir) * 58 + V(0, 34, 0))
			Vol.pose, Vol.finPose = "projete", os.clock() + 0.75 -- il tournoie ; un câble le rattrape
		end
	end,
	pris = function(id: number, cote: string, clics: number, temps: number)
		Vol.arreter()
		Contexte.pris = { id = id, cote = cote, clics = clics, reste = clics, fin = os.clock() + temps, temps = temps }
		Camera.secouer(1)
		Contexte.dire("pris")
	end,
	relache = function(broye: boolean, point: Vector3?)
		if Contexte.pris then
			Contexte.pris = nil
			local loin = V(0, 0, 0)
			if not broye then
				-- Il se libère d'un coup de lame, et la main du titan s'ouvre.
				Poses.geste(Contexte.perso, "libere")
				Sons.jouer("lame_lourde", nil, 1)
				task.delay(0.15, function()
					local ici = point or (Contexte.racine and Contexte.racine.Position)
					if ici then
						Vol.ralenti = math.max(Vol.ralenti, C.ArretCharge)
						Effets.coupe(ici, Camera.dernier.RightVector, 16, nil, true)
						Effets.souffle("eclat", ici, 18, 1.6)
						Effets.souffle("vapeur", ici, 10, 2)
						Sons.jouer("lame_touche", ici, 1)
						Camera.secouer(0.8)
					end
				end)
			end
			local r = Contexte.racine
			if r and not broye then
				loin = Camera.regard() * -46 + V(0, 58, 0)
			end
			if r and Contexte.vivant then
				Vol.reprendre(loin)
			end
			Contexte.dire("relachePrise", broye)
		end
	end,
	sauve = function(nom: string)
		avis(`{nom} T'A SAUVÉ`)
	end,
	correction = function(position: Vector3)
		-- Correction douce : on glisse vers la position du serveur en moins de 0,2 seconde.
		local r = Contexte.racine
		if not r or Contexte.pris then
			return
		end
		for _ = 1, 10 do
			if r ~= Contexte.racine or not r.Parent then
				return
			end
			r.CFrame = r.CFrame.Rotation + r.Position:Lerp(position, 0.3)
			task.wait()
		end
		r.CFrame = r.CFrame.Rotation + position
		if Vol.mode ~= "sol" then
			Vol.moteur.position = position
			Vol.moteur.vitesse *= 0.3
		end
	end,
	souffle = function(centre: Vector3, force: number)
		local r = Contexte.racine
		if r and not Contexte.forme and not Contexte.pris and not Contexte.enScene then
			Vol.lacherTout()
			Vol.pousser(Maths.unite(r.Position - centre + V(0, 6, 0)) * force)
			Camera.secouer(0.9)
		end
	end,
	cableAttrape = function(cote: string, delai: number)
		-- Le boss a saisi ce câble : il faut le lâcher avant qu'il tire.
		avis("IL TIENT TON CÂBLE : lâche-le !")
		Vol.cables[cote].danger = os.clock() + delai
		Contexte.dire("danger", cote, delai)
	end,
	cableTire = function(point: Vector3, _id: number)
		local r = Contexte.racine
		if r and not Contexte.pris then
			Vol.lacherTout()
			Vol.pousser((point - r.Position) * 2.2)
			Camera.secouer(1)
		end
	end,
	avis = avis,
}

function Combat.demarrer()
	Reseau.Combat.OnClientEvent:Connect(function(nom: string, ...)
		local f = MESSAGES[nom]
		if f then
			f(...)
		else
			Contexte.dire("combat_" .. nom, ...)
		end
	end)
	Contexte.sur("appui", function(action: string)
		if not Contexte.enJeu() or Contexte.forme or Contexte.enScene or Contexte.bloque then
			return
		end
		if action == "frapper" then
			if not Contexte.immobile then
				Combat.appuyer()
			end
		elseif Contexte.pris then
			return
		elseif action == "recharger" then
			recharger()
		elseif action == "lames" or action == "lances" then
			if Contexte.armes.arme ~= action and os.clock() > rechargeFin then
				Combat.abandonner()
				rechargeFin = os.clock() + C.TempsArme
				Reseau.Action:FireServer("arme", action)
				Poses.changerArme(Contexte.perso, action)
				Sons.jouer(if action == "lames" then "lame_change" else "lance_recharge", nil, 0.8)
			end
		elseif action == "ravitailler" or (action == "serum" and Combat.caisse) then
			if Contexte.ravitaillable then
				Reseau.Action:FireServer("ravitailler", true)
			end
		end
	end)
	Contexte.sur("relache", function(action: string)
		if action == "frapper" then
			Combat.relacher()
		elseif (action == "ravitailler" or action == "serum") and Combat.ravitaille then
			Reseau.Action:FireServer("ravitailler", false)
		end
	end)
	Equipement.demarrer()
end

return Combat

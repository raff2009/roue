--!strict
-- Les coups de lame côté joueur : le coup part tout de suite, le serveur confirme les dégâts.
-- Aussi : lames neuves, caisses, main d'un titan, dégâts reçus et mort.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Combat)
local CV = require(Vertige.Config.Vol)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Contexte = require(script.Parent.Contexte)
local Vol = require(script.Parent.Vol)
local Camera = require(script.Parent.Camera)
local Poses = require(script.Parent.Poses)
local RenduTitans = require(script.Parent.RenduTitans)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Combat = {}
local V = Vector3.new
local rgb = Color3.fromRGB

local ZONES: { [string]: number } = { nuque = 0.1, yeux = 0.09, jambeG = 0.13, jambeD = 0.13, brasG = 0.12, brasD = 0.12 }
local PRIORITE: { [string]: number } = { nuque = 3, yeux = 1.6, jambeG = 1, jambeD = 1, brasG = 1, brasD = 1 }

local dernier, voulu, sens = -9, -9, 1
local nomCoup = "fauche" -- le coup en cours
local suiteCoups = 0 -- combien de coups se sont enchaînés
-- D'où part l'éclat de coupe, vu du joueur, pour chaque coup.
local TRAIT: { [string]: Vector3 } = { fauche = V(1, 0.1, 0), remontee = V(1, -0.75, 0), croix = V(0.35, 1, 0), vrille = V(1, 0, 0), marteau = V(0.08, 1, 0) }
local fin, touche = 0, true
local avant: Vector3? = nil
local pointe = 0 -- vitesse la plus haute des derniers instants
local rechargeFin = 0

local function avis(texte: string)
	Contexte.dire("avis", texte)
end

-- Le coup suivant dépend de l'élan : on tombe -> marteau, on file -> vrille au troisième coup.
local function choisir(): (string, number)
	local n = if os.clock() - dernier > 1.3 then 0 else suiteCoups
	local v = Vol.moteur.vitesse
	if Vol.mode == "air" and v.Y < -58 and Maths.plat(v).Magnitude < -v.Y * 1.5 then
		return "marteau", 1
	end
	local k = n % 3
	if k == 0 then
		return "fauche", 1
	elseif k == 1 then
		return "remontee", 1
	end
	return if Vol.mode == "air" and v.Magnitude > 95 then "vrille" else "croix", if n % 2 == 0 then 1 else -1
end

local function partir()
	local r = Contexte.racine :: BasePart
	if os.clock() - dernier > 1.3 then
		suiteCoups = 0
	end
	nomCoup, sens = choisir()
	suiteCoups += 1
	dernier = os.clock()
	voulu = -9
	fin = dernier + C.FenetreCoup
	touche = false
	avant = r.Position
	Poses.frapper(Contexte.perso, nomCoup, sens)
	Sons.jouer("lame", r, 1, 0.92 + math.random() * 0.16)
end

function Combat.appuyer()
	if Contexte.pris then
		local p = Contexte.pris
		p.reste = math.max(0, p.reste - 1)
		Reseau.Action:FireServer("liberer")
		Camera.secouer(0.35)
		Contexte.dire("clicPrise")
		return
	end
	if Contexte.armes.lame <= 0 then
		avis(if Contexte.armes.paires > 0 then "LAMES BRISÉES : change de lames" else "PLUS DE LAMES : trouve une caisse")
		Sons.jouer("lame_rebond", nil, 0.4)
		return
	end
	voulu = os.clock()
end

local function chercher(r: BasePart)
	local a, b = avant or r.Position, r.Position
	local ici, vitesse = b, pointe
	local mieux, mt, mz, mp = 0, nil, nil, nil
	for _, t in RenduTitans.liste do
		if not t.mort and (t.pos - b).Magnitude < t.taille * 1.4 + 40 then
			for zone, rayon in ZONES do
				local p = t.corps:point(zone)
				local d = Maths.distanceSegment(p, a, b)
				local portee = C.Portee + rayon * t.taille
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
		return
	end
	local mur = workspace:Raycast(ici, (mp - ici) * 0.94, Vol.solide)
	if mur and mur.Distance < (mp - ici).Magnitude - 4 then
		return
	end
	touche = true
	Reseau.Action:FireServer("frapper", { id = mt.id, zone = mz, position = ici, vitesse = math.min(255, vitesse) })
	-- Effet immédiat : arrêt visuel très court, trait de coupe, éclats.
	Vol.ralenti = if mz == "nuque" then C.ArretNuque else C.ArretCoup
	mt.corps.anim:figer(Vol.ralenti)
	local trait = TRAIT[nomCoup]
	local dir = r.CFrame.RightVector * (-sens * trait.X) - V(0, trait.Y, 0)
	Effets.coupe(mp, dir, if mz == "nuque" then 30 else 15, nil, mz == "nuque")
	Effets.souffle("eclat", mp, if mz == "nuque" then 18 else 9, 1)
	Camera.recul = if mz == "nuque" then -9 else -4
	Camera.secouer(if mz == "nuque" then 0.45 else 0.25)
	Sons.jouer("lame_touche", mp, 1)
end

-- À l'approche d'une nuque, le corps s'arme déjà : on voit venir le coup, et il part sans délai.
local prochaineMenace = 0
local function armer(r: BasePart)
	local t = os.clock()
	if t < prochaineMenace then
		return
	end
	prochaineMenace = t + 0.06
	local v = Vol.moteur.vitesse
	local proche = 0
	if Vol.mode == "air" and v.Magnitude > 45 and Contexte.armes.lame > 0 then
		for _, x in RenduTitans.liste do
			if not x.mort and (x.pos - r.Position).Magnitude < 90 + x.taille then
				local d = x.corps:point("nuque") - r.Position
				-- Temps avant d'y être, seulement si on va vraiment vers elle.
				local avance = v:Dot(d) / math.max(1, d.Magnitude)
				if avance > 35 then
					proche = math.max(proche, Maths.plage(d.Magnitude / avance, 0.75, 0.32))
				end
			end
		end
	end
	Poses.arme = proche
	Poses.prochain, Poses.sens = choisir()
end

local prochaineCaisse = 0
local function caisses(r: BasePart)
	local t = os.clock()
	if t < prochaineCaisse then
		return
	end
	prochaineCaisse = t + 0.4
	local pres, d = nil, C.RayonCaisse
	for _, c in CollectionService:GetTagged("Ravitaillement") do
		local p = if c:IsA("BasePart") then c.Position elseif c:IsA("Model") then c:GetPivot().Position else nil
		if p and (p - r.Position).Magnitude < d then
			pres, d = p, (p - r.Position).Magnitude
		end
	end
	Combat.caisse = pres
	if pres and (Contexte.armes.lame < 70 or Contexte.armes.paires < C.Paires or Vol.moteur.gaz < Contexte.gazMax * 0.75) then
		Reseau.Action:FireServer("ravitailler")
		prochaineCaisse = t + 1
	end
end
Combat.caisse = nil :: Vector3?

function Combat.avancer(dt: number)
	local r = Contexte.racine
	local t = os.clock()
	if not Contexte.enJeu() or not r or Contexte.forme or Contexte.enScene then
		voulu, touche = -9, true
		Poses.arme = 0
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
	if t - voulu < CV.MemoireTouche + 0.05 and t - dernier >= C.Delai and t > rechargeFin and Contexte.armes.lame > 0 then
		partir()
	end
	if not touche and t < fin then
		chercher(r)
	end
	armer(r)
	caisses(r)
end

-------------------------------------------------------------- Réponses du serveur
local TEXTES: { [string]: { any } } = {
	nuque = { rgb(255, 226, 150), 40 }, mort = { rgb(255, 214, 110), 58 }, touche = { rgb(236, 236, 236), 26 }, aveugle = { rgb(180, 220, 255), 34 },
	genoux = { rgb(255, 170, 90), 36 }, bras = { rgb(255, 170, 90), 34 }, rebond = { rgb(170, 170, 176), 24 }, fissure = { rgb(255, 200, 120), 34 },
	articulation = { rgb(255, 170, 90), 40 }, titan = { rgb(255, 190, 120), 40 },
}
local MOTS: { [string]: string } = { mort = "NUQUE TRANCHÉE", aveugle = "AVEUGLÉ", genoux = "À GENOUX", bras = "BRAS TRANCHÉ", fissure = "FISSURE", rebond = "TROP DUR" }

local MESSAGES: { [string]: (...any) -> () } = {
	armes = function(lame: number, paires: number, jauge: number)
		local a = Contexte.armes
		local montee = jauge >= 0.999 and a.jauge < 0.999
		a.lame, a.paires, a.jauge = lame, paires, jauge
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
			Vol.moteur.gaz = math.min(Contexte.gazMax, Vol.moteur.gaz + CV.GazNuque)
			Contexte.dire("nuque", degats)
		elseif effet == "rebond" then
			Effets.souffle("etincelle", point, 22, 1.4)
			Sons.jouer("lame_rebond", point, 1)
			Camera.secouer(0.5)
		elseif effet == "titan" then
			Effets.souffle("eclat", point, 26, 3)
		else
			Effets.souffle("vapeur", point, 6, math.clamp(taille / 34, 0.6, 2.5))
		end
		local _ = zone
	end,
	coupAllie = function(id: number, zone: string, effet: string, point: Vector3, userId: number?)
		Effets.souffle(if effet == "rebond" then "etincelle" else "eclat", point, 8, 1)
		Sons.jouer(if effet == "mort" then "nuque_tranchee" else "lame_touche", point, 0.5)
		local j = userId and Players:GetPlayerByUserId(userId)
		if j then
			Poses.frapper(j.Character, ({ "fauche", "remontee", "vrille" })[math.random(1, 3)], if math.random() < 0.5 then 1 else -1)
		end
		local _, _ = id, zone
	end,
	recharge = function(duree: number)
		rechargeFin = os.clock() + duree
		Poses.recharger(Contexte.perso)
		Sons.jouer("lame_change", nil, 1)
	end,
	ravitaille = function()
		Vol.moteur.gaz = Contexte.gazMax
		Sons.jouer("caisse", nil, 1)
		avis("RAVITAILLÉ : gaz et lames")
	end,
	degats = function(degats: number, dir: Vector3, _source: string?)
		Sons.jouer("degats", nil, 1)
		Camera.secouer(0.6 + degats / 70)
		Contexte.dire("degats", degats, dir)
		if not Contexte.forme and Contexte.vivant and typeof(dir) == "Vector3" then
			Vol.pousser(Maths.unite(dir) * 58 + V(0, 34, 0))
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
			local r = Contexte.racine
			if r and not broye then
				loin = Camera.regard() * -46 + V(0, 58, 0)
			end
			if r and Contexte.vivant then
				Vol.reprendre(loin)
			end
			Contexte.dire("relachePrise", broye)
			local _ = point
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
			Combat.appuyer()
		elseif action == "recharger" and not Contexte.pris then
			if Contexte.armes.paires <= 0 then
				avis("PLUS DE LAMES : trouve une caisse")
			elseif Contexte.armes.lame < C.SoliditeLame and os.clock() > rechargeFin then
				Reseau.Action:FireServer("recharger")
			end
		end
	end)
	-- Lames cachées quand elles sont brisées, pour tous les joueurs.
	Contexte.sur("image", function()
		for _, j in Players:GetPlayers() do
			local perso = j.Character
			local eq = perso and perso:FindFirstChild("Equipement")
			if eq and perso then
				local casse = perso:GetAttribute("LameCassee") == true
				if eq:GetAttribute("Cassee") ~= casse then
					eq:SetAttribute("Cassee", casse)
					for _, n in { "LameG", "LameD" } do
						local l = eq:FindFirstChild(n)
						if l then
							for i, q in l:GetChildren() do
								if q:IsA("BasePart") then
									q.Transparency = if casse and i > 4 then 1 else 0
								end
							end
						end
					end
				end
			end
		end
	end)
end

return Combat

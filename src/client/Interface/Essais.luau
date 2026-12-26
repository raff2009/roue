--!strict
-- La salle de test, dans Studio seulement (touche O). On choisit un personnage, on clique une animation,
-- et on la voit à vitesse normale, au ralenti ou image par image. Un deuxième onglet fait écouter tous les sons.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Animations = require(Vertige.Config.Animations)
local Mv = require(Vertige.Config.Mouvements)
local Cris = require(Vertige.Config.Cris)
local Scene = require(Vertige.Config.TransformationConfig)
local Colossal = require(Vertige.Config.ColossalConfig)
local H = require(Vertige.Config.HudConfig)
-- Les touches d'essai de l'affichage en jeu (réglées dans Config/HudConfig).
local HUD = { [H.ToucheGaz] = "gaz", [H.ToucheCarre] = "carre", [H.ToucheLame] = "lame", [H.TouchePlein] = "plein", [H.ToucheAtout] = "atout" } :: { [string]: string }
local Capacites = require(Vertige.Config.CapacitesConfig)
local CV = require(Vertige.Config.Vol)
local CE = require(Vertige.Config.Ennemis)
local ConfigSons = require(Vertige.Config.Sons)
local Formes = require(Vertige.Config.Formes)
local Noms = require(Vertige.Config.Noms)
local Gestes = require(Vertige.Commun.Gestes)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Ambiance = require(script.Parent.Parent.Ambiance)
local Camera = require(script.Parent.Parent.Camera)
local Corps = require(script.Parent.Parent.Corps) :: any
local Ennemis = require(script.Parent.Parent.Ennemis)
local Entrees = require(script.Parent.Parent.Entrees)
local Poses = require(script.Parent.Parent.Poses)
local Soldat = require(script.Parent.Parent.Soldat)
local Sons = require(script.Parent.Parent.Sons)
local Pas = require(script.Parent.Parent.Pas)
local Crier = require(script.Parent.Parent.Crier)
local Transformation = require(script.Parent.Parent.Transformation)
local C = Kit.C
local D2, D, V2, V = UDim2.fromOffset, UDim2.new, Vector2.new, Vector3.new
local Essais = { montrer = function(_id: string) end }

local LIEU = V(0, 6000, 0) -- très haut au-dessus de la carte : rien ne gêne
local PAS = 1 / 30 -- une image, en mode image par image
local TYPES: { { any } } = { { "normal", "TITAN NORMAL", 1 }, { "rapide", "TITAN RAPIDE", 2 }, { "quatre", "À QUATRE PATTES", 3 }, { "deviant", "DÉVIANT", 4 } }
-- Ce que fait le soldat dans chaque position tenue : mode, vitesse, câbles.
local TENUES: { [string]: { mode: string, vite: number, d: boolean?, g: boolean?, pousse: boolean?, mur: boolean? } } = {
	repos = { mode = "sol", vite = 0 }, marche = { mode = "sol", vite = 12 }, course = { mode = "sol", vite = 27 }, sprint = { mode = "sol", vite = CV.VitesseSprint },
	chute = { mode = "air", vite = 40 }, cableD = { mode = "air", vite = 90, d = true }, cableG = { mode = "air", vite = 90, g = true }, duo = { mode = "air", vite = 110, d = true, g = true },
	gaz = { mode = "air", vite = 130, d = true, g = true, pousse = true }, mur = { mode = "air", vite = 0, g = true, mur = true }, glisse = { mode = "glisse", vite = 60 }, pris = { mode = "pris", vite = 0 }, mort = { mode = "mort", vite = 0 },
}

local page: ScreenGui
local ouvert = false
local salle: Model? = nil
local autres: { ScreenGui } = {}
local cameraAvant: any = nil
local flouAvant = false

-- Le personnage montré
local perso = "soldat"
local acteur: any = nil -- soldat : son animation
local modele: Model? = nil
local corps: any = nil
local rythmeTitan = 1
local tour, pose = 0, CFrame.new(LIEU)
local allure = 0 -- vitesse au sol
local choix: { sorte: string, nom: string }? = nil
local attente = 0
-- Lecture
local rythme = 1
local image = false -- avancer d'une image au prochain passage
local boucle, gauche = true, false
local boucleSon: any = nil
-- Caméra
local vue = { lacet = 0.7, tangage = -0.12, recul = 1 }

local function taille(): number
	return if corps then corps.taille else 5.6
end

local function batir()
	local m = Instance.new("Model")
	m.Name = "SalleDeTest"
	local function plaque(dim: Vector3, place: Vector3, couleur: Color3, matiere: Enum.Material)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, true, false, false
		p.Size, p.CFrame, p.Color, p.Material = dim, CFrame.new(place), couleur, matiere
		p.Parent = m
	end
	plaque(V(1600, 4, 1600), LIEU - V(0, 2, 0), Color3.fromRGB(74, 76, 82), Enum.Material.Concrete)
	-- Un quadrillage : on voit si les pieds glissent.
	for i = -10, 10 do
		local c = if i == 0 then Color3.fromRGB(200, 60, 50) else Color3.fromRGB(110, 112, 120)
		plaque(V(1600, 0.1, if i == 0 then 0.8 else 0.4), LIEU + V(0, 0.02, i * 40), c, Enum.Material.SmoothPlastic)
		plaque(V(if i == 0 then 0.8 else 0.4, 0.1, 1600), LIEU + V(i * 40, 0.02, 0), c, Enum.Material.SmoothPlastic)
	end
	m.Parent = workspace
	salle = m
end

function Essais.montre(): any
	return corps
end
local function renvoyer()
	if modele then
		Poses.tous[modele] = nil
		modele:Destroy()
	end
	if corps then
		corps:detruire()
	end
	modele, acteur, corps, choix = nil, nil, nil, nil
end

local function surPas(p: Vector3)
	if rythme == 1 then
		local seuil = corps.anim.style.course
		Pas.poser(p, taille(), pose.LookVector * allure, seuil, false)
		Sons.jouer(Pas.son(taille(), allure, seuil), p, 0.6, math.clamp(1.25 - taille() / 160, 0.6, 1.2))
	end
end

local function venir(id: string)
	renvoyer()
	perso, tour, allure = id, 0, 0
	if id == "soldat" then
		local m = Soldat.equipe()
		if m then
			m:PivotTo(CFrame.new(LIEU))
			m.Parent = workspace
			modele, acteur = m, Poses.jouerActeur(m, "sol")
		end
		rythmeTitan = 1
		return
	end
	local f = Formes.Formes[id]
	if f then
		corps = Corps.nouveau(f.modele, f.taille, 1, CFrame.new(LIEU))
		rythmeTitan = f.rythme
	else
		local i = 1
		for k, x in TYPES do
			if x[1] == id then
				i = k
			end
		end
		local n = (i - 1) * 2 + 1
		local look = { corps = CE.Corps[n], visage = CE.Visages[n], coiffure = CE.Coiffures[n], peau = i, cheveux = i }
		Ennemis.prevoir(look :: any)
		corps = Corps.nouveau("ennemi_" .. look.corps, 29, n, CFrame.new(LIEU), id, look)
		rythmeTitan = 1
	end
	corps.surPas = surPas
end

-- Lance l'animation choisie depuis le début.
local function lancer()
	local c = choix
	attente = 0
	if not c then
		return
	end
	if acteur then
		local m = modele :: Model
		local e = acteur.acteur.entree
		local sens = if gauche then -1 else 1
		acteur.geste, e.forcee = nil, nil
		if c.sorte == "tenue" then
			local t = TENUES[c.nom]
			allure = t.vite
			e.mode, e.droite, e.gauche, e.pousse, e.mur = t.mode, t.d == true, t.g == true, t.pousse == true, t.mur == true
			e.debutGaz = os.clock()
		else
			allure = 0
			local enAir = c.sorte == "coup" or (c.sorte == "figure" and c.nom ~= "heros" and c.nom ~= "roulade")
			if c.nom == "libere" then
				enAir = true
			end
			e.mode = if c.nom == "frappeMain" then "pris" elseif enAir then "air" else "sol"
			e.droite, e.gauche, e.pousse, e.mur = false, false, false, false
			if c.sorte == "figure" then
				Poses.figureActeur(acteur, c.nom)
			elseif c.sorte == "geste" then
				Poses.geste(m, c.nom, gauche)
			elseif string.sub(c.nom, 1, 9) == "execution" then
				Poses.executerNumero(m, tonumber(string.sub(c.nom, 10)) or 1, sens)
			else
				Poses.frapper(m, c.nom, sens, 1)
			end
		end
	elseif corps then
		if c.sorte == "tenue" then
			local f = Formes.Formes[perso]
			local x = CE.Types[if perso == "normal" then "normal" else perso] :: any
			allure = if c.nom == "repos" then 0 elseif f then (if c.nom == "marche" then f.vitesse * 0.7 else f.course) elseif x then (if c.nom == "marche" then x.calme else x.course) else 12
			corps.anim:jouer(nil)
		else
			allure = 0
			local lui = corps
			local cri = Cris.de(perso)
			if cri.crie and cri.geste == c.nom then
				-- Le vrai cri : le geste, la bouche et le son ensemble.
				if rythme == 1 and Crier.lancer({ id = perso, cle = "essais", corps = lui, actif = function(): boolean
					return ouvert and corps == lui
				end }) then
					return
				end
			end
			corps.anim:jouer(if gauche and Gestes.Liste[c.nom .. "_g"] then c.nom .. "_g" else c.nom)
		end
	end
end

-- Où en est l'animation : temps, durée et moment où le coup touche, en secondes vues à l'écran.
local function lecture(): (number, number, number?)
	if acteur then
		local g = acteur.geste
		local e = acteur.acteur.entree
		if g then
			return g.t, g.def.duree, if g.def.impact > 0 then g.def.impact else nil
		elseif e.forcee then
			local d = Mv.Figures[e.forcee].duree
			return d - (e.finForcee - acteur.horloge), d, nil
		end
	elseif corps and corps.anim.geste then
		local d = Gestes.Liste[corps.anim.geste]
		return corps.anim.t / rythmeTitan, d.duree / rythmeTitan, if d.impacts and d.impacts[1] then d.impacts[1] / rythmeTitan else nil
	end
	return 0, 0, nil
end

local surLecture: ((number, number, number?) -> ())? = nil
local function avancer(dt: number)
	if not ouvert then
		return
	end
	local pas = if image then PAS elseif rythme == 0 then 0 else dt * rythme
	image = false
	-- Il marche en rond : le sol défile vraiment sous ses pieds.
	local rayon = math.max(30, taille() * 5)
	if allure > 0 then
		tour += allure * pas / rayon
	end
	local place = LIEU + V(math.cos(tour) * rayon - rayon, 0, -math.sin(tour) * rayon)
	pose = CFrame.new(place) * CFrame.Angles(0, tour, 0)
	local vitesse = pose.LookVector * allure
	if acteur then
		local e = acteur.acteur.entree
		acteur.acteur.pas = pas
		e.vitesse = vitesse
		local haut = if e.mode == "sol" or e.mode == "glisse" then acteur.auSol else acteur.auSol + 1.5
		(modele :: Model):PivotTo(pose * CFrame.new(0, haut, 0))
	elseif corps then
		if corps.look then
			corps:detail(1)
		end
		corps:avancer(pas, pose, vitesse, {
			sol = function(): number
				return LIEU.Y
			end,
			rythme = rythmeTitan, detail = 0,
		})
	end
	local t, d, touche = lecture()
	if choix and choix.sorte ~= "tenue" and pas > 0 then
		local def = corps and corps.anim.geste and Gestes.Liste[corps.anim.geste]
		local fini = d == 0 or (def and def.tenu and t > d + 1.2)
		if fini then
			attente += pas
			if attente > 0.5 and boucle then
				lancer()
			end
		end
	end
	if surLecture then
		surLecture(t, d, touche)
	end
end

local function filmer(): (CFrame, number)
	local h = taille()
	local but = pose.Position + V(0, h * (if corps then 0.52 else 0.5), 0)
	local a = pose * CFrame.Angles(0, vue.lacet + math.pi, 0) * CFrame.Angles(vue.tangage, 0, 0)
	local o = a.Rotation * V(0, 0, h * 1.75 * vue.recul)
	-- Le personnage reste au milieu de la partie libre de l'écran, à gauche des listes.
	return CFrame.lookAt(but + o, but) * CFrame.new(h * 0.34 * vue.recul, 0, 0), 46
end

local function arreterSon()
	if boucleSon then
		boucleSon.fermer()
		boucleSon = nil
	end
end

function Essais.fermer()
	if not ouvert then
		return
	end
	ouvert = false
	page.Enabled = false
	arreterSon()
	renvoyer()
	if salle then
		salle:Destroy()
		salle = nil
	end
	Poses.plancher = nil
	if Camera.libre == filmer then
		Camera.libre = cameraAvant
	end
	Ambiance.flou.Enabled = flouAvant
	for _, g in autres do
		g.Enabled = true
	end
	table.clear(autres)
	Contexte.bloque = false
end

function Essais.ouvrir()
	if ouvert or Contexte.enScene then
		return
	end
	ouvert = true
	Entrees.toutRelacher()
	Contexte.bloque = true
	-- On cache le reste, et on le remettra en partant.
	for _, g in (page.Parent :: Instance):GetChildren() do
		if g:IsA("ScreenGui") and g ~= page and g.Enabled then
			g.Enabled = false
			table.insert(autres, g)
		end
	end
	batir()
	Poses.plancher = salle
	cameraAvant, flouAvant = Camera.libre, Ambiance.flou.Enabled
	Ambiance.flou.Enabled = false
	Camera.libre = filmer
	page.Enabled = true
	Essais.montrer(perso)
end

function Essais.demarrer()
	if not RunService:IsStudio() then
		return
	end
	local racine: Frame
	page, racine = Kit.page("Essais", 60, false)
	-- Zone libre : on y glisse la souris pour tourner autour, la molette rapproche.
	local zone = Kit.cadre(racine, D2(0, 0), D(1, -420, 1, 0), { Name = "Zone", Active = true })
	local glisse: InputObject? = nil
	local avant = V2()
	zone.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			glisse, avant = i, V2(i.Position.X, i.Position.Y)
		end
	end)
	UserInputService.InputChanged:Connect(function(i: InputObject)
		if not ouvert then
			return
		end
		if glisse and (i == glisse or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local p = V2(i.Position.X, i.Position.Y)
			vue.lacet -= (p.X - avant.X) * 0.008
			vue.tangage = math.clamp(vue.tangage - (p.Y - avant.Y) * 0.006, -1.35, 0.35)
			avant = p
		end
	end)
	zone.InputChanged:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseWheel then
			vue.recul = math.clamp(vue.recul * (1 - i.Position.Z * 0.12), 0.35, 3)
		end
	end)
	UserInputService.InputEnded:Connect(function(i: InputObject)
		if i == glisse or i.UserInputType == Enum.UserInputType.MouseButton1 then
			glisse = nil
		end
	end)

	local titre = Kit.texte(racine, "SALLE DE TEST", 30, { titre = true, pos = D2(28, 18), dim = D2(500, 38) })
	titre.Name = "Titre"
	Kit.texte(racine, "Glisse la souris pour tourner autour, molette pour te rapprocher, touche O pour sortir. Titans : 1 repos, 2 marche, 3 course, 4 cri, 5 attaque.", 14, { couleur = C.TexteDoux, pos = D2(28, 54), dim = D(1, -470, 0, 40), plis = true, y = "h" })

	-- En bas : ce que fait l'animation, sa barre de temps et la vitesse.
	local bas = Kit.panneau(racine, D(0, 24, 1, -20), D(1, -468, 0, 158), { AnchorPoint = V2(0, 1), Name = "Lecture", Active = true })
	local nomAnim = Kit.texte(bas, "Choisis une animation", 22, { titre = true, pos = D2(20, 10), dim = D(1, -200, 0, 28), coupe = true })
	local temps = Kit.texte(bas, "", 16, { x = "d", pos = D(1, -180, 0, 14), dim = D2(160, 22) })
	local dit = Kit.texte(bas, "", 15, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(20, 40), dim = D(1, -40, 0, 38) })
	local barre = Kit.barre(bas, D2(20, 84), D(1, -40, 0, 8), C.Or, {})
	local repere = Kit.fond(bas, D2(20, 80), D2(3, 16), C.Rouge, 0, { Name = "Touche", Visible = false })
	local rang = Kit.cadre(bas, D(0, 20, 1, -52), D(1, -40, 0, 40))
	Kit.liste(rang, "x", 8)
	local vitesses: { [string]: Kit.Bouton } = {}
	local function vitesse(nom: string, k: number)
		rythme = k
		for n, b in vitesses do
			b.choisir(n == nom)
		end
	end
	local function petit(nom: string, texte: string, ordre: number, action: () -> ()): Kit.Bouton
		return Kit.bouton(rang, { nom = nom, texte = texte, taille = 14, marge = 11, auto = true, ordre = ordre, dim = D2(0, 36), action = action })
	end
	vitesses.normal = petit("Normal", "NORMAL", 1, function()
		vitesse("normal", 1)
	end)
	vitesses.lent = petit("Ralenti", "RALENTI", 2, function()
		vitesse("lent", 0.25)
	end)
	vitesses.image = petit("Image", "IMAGE PAR IMAGE ›", 3, function()
		if rythme == 0 then
			image = true
		end
		vitesse("image", 0)
	end)
	petit("Rejouer", "RECOMMENCER", 4, lancer)
	local bBoucle: Kit.Bouton
	bBoucle = petit("Boucle", "EN BOUCLE", 5, function()
		boucle = not boucle
		bBoucle.choisir(boucle)
	end)
	bBoucle.choisir(true)
	local bGauche: Kit.Bouton
	bGauche = petit("Gauche", "AUTRE CÔTÉ", 6, function()
		gauche = not gauche
		bGauche.choisir(gauche)
		lancer()
	end)
	surLecture = function(t: number, d: number, touche: number?)
		local u = if d > 0 then math.clamp(t / d, 0, 1) else 0
		barre.mettre(u, true)
		repere.Visible = touche ~= nil and d > 0
		if touche and d > 0 then
			repere.Position = D(touche / d, 20 - 40 * touche / d, 0, 80)
		end
		temps.Text = if d > 0 then (string.gsub(string.format("%.2f / %.2f s", math.min(t, d), d), "%.", ",")) else ""
	end

	-- À droite : personnages et animations, ou les sons.
	local cote = Kit.panneau(racine, D(1, -14, 0.5, 0), D(0, 400, 1, -36), { AnchorPoint = V2(1, 0.5), Name = "Listes", Active = true })
	local pages: { [string]: any } = { animations = Kit.cadre(cote, D2(0, 62), D(1, 0, 1, -72)), sons = Kit.cadre(cote, D2(0, 62), D(1, 0, 1, -72), { Visible = false }) }
	pages.animations.Name, pages.sons.Name = "Animations", "Sons"
	local onglets: Kit.Onglets
	onglets = Kit.onglets(cote, D2(16, 14), D(1, -80, 0, 40), { { "animations", "ANIMATIONS" }, { "sons", "SONS" } }, function(nom: string)
		onglets.choisir(nom)
		arreterSon()
		for n, p in pages do
			p.Visible = n == nom
		end
	end, 16)
	onglets.choisir("animations")
	Kit.bouton(cote, { nom = "Fermer", icone = "croix", tailleIcone = 18, marge = 2, pos = D(1, -14, 0, 16), ancre = V2(1, 0), dim = D2(32, 32), action = Essais.fermer })

	local quiZone = Kit.defile(pages.animations, D2(16, 0), D(1, -32, 0, 38), "x")
	quiZone.Name = "Personnages"
	Kit.liste(quiZone, "x", 6)
	local l = Kit.defile(pages.animations, D2(16, 46), D(1, -32, 1, -46))
	l.Name = "Liste"
	Kit.liste(l, "y", 4)
	local qui: { [string]: Kit.Bouton } = {}
	local lignes: { [string]: Kit.Bouton } = {}
	local lancements: { [string]: () -> () } = {}
	-- Touches 1 à 5 : repos, marche, course, cri (ou son geste muet), attaque.
	UserInputService.InputBegan:Connect(function(i: InputObject, pris: boolean)
		if pris then
			return
		end
		if not ouvert then
			-- En pleine partie : rejouer la transformation sur place, à vitesse normale ou au ralenti.
			local touche = i.KeyCode.Name
			if Contexte.enJeu() and not Contexte.bloque and (touche == Scene.ToucheRelancer or touche == Scene.ToucheRalenti) then
				local p = Contexte.profil
				Transformation.essayer(if p and p.serum then p.serum else "assaillant", if touche == Scene.ToucheRalenti then Scene.Ralenti else 1)
			elseif Contexte.enJeu() and not Contexte.bloque and touche == Colossal.ToucheExplosion then
				Reseau.Reglage:FireServer("Test", "explosion", Camera.lacet) -- la grande explosion du Colossal, devant soi
			elseif Contexte.enJeu() and Contexte.forme and not Contexte.bloque and (touche == Capacites.ToucheLancer or touche == Capacites.ToucheRalenti) then
				Reseau.Reglage:FireServer("Test", "capacite", if touche == Capacites.ToucheRalenti then Capacites.Ralenti else 1) -- les mains qui durcissent, l'arme qui se forme
			elseif Contexte.enJeu() and not Contexte.forme and not Contexte.bloque and HUD[touche] then
				Reseau.Reglage:FireServer("Test", HUD[touche], 0) -- les barres et les cases du bas de l'écran
			elseif Contexte.enJeu() and not Contexte.bloque and touche == Colossal.ToucheNeuf then
				Reseau.Reglage:FireServer("Test", "neuf", 0) -- maisons, arbres, sol et ciel comme au début
			end
			return
		end
		local cri = Cris.de(perso)
		local attaque = if Gestes.Liste.direct and Formes.Formes[perso] then "direct" else "attraper"
		local nom = ({
			[Enum.KeyCode.One] = "repos", [Enum.KeyCode.Two] = "marche", [Enum.KeyCode.Three] = "course",
			[Enum.KeyCode.Four] = if cri.crie then cri.geste elseif Formes.Formes[perso] then "dresser" else "repere", [Enum.KeyCode.Five] = attaque,
		} :: { [Enum.KeyCode]: string })[i.KeyCode]
		local f = nom and lancements[nom]
		if f then
			f()
		end
	end)
	local POINTS = { C.Or, C.Texte, C.Bord }
	local function section(texte: string, ordre: number)
		Kit.texte(l, texte, 15, { titre = true, couleur = C.Or, dim = D(1, -8, 0, 26), ordre = ordre, y = "b" })
	end
	local function ligne(sorte: string, x: Animations.Ligne, ordre: number, duree: number?)
		local cle = sorte .. x.nom
		local function choisirAnim()
			for n, autre in lignes do
				autre.choisir(n == cle)
			end
			choix = { sorte = sorte, nom = x.nom }
			nomAnim.Text = x.nom
			dit.Text = x.texte
			lancer()
		end
		lancements[x.nom] = choisirAnim
		local b = Kit.bouton(l, { nom = "Anim_" .. x.nom, texte = x.nom .. (if duree then string.gsub(string.format("   %.2f s", duree), "%.", ",") else ""), taille = 15, gauche = true, marge = 22, grossir = 1, ordre = ordre, dim = D(1, -8, 0, 32), action = function()
			choisirAnim()
		end })
		Kit.coins(Kit.fond(b.o, D(0, 9, 0.5, 0), D2(7, 7), POINTS[x.groupe] :: Color3, 0, { AnchorPoint = V2(0, 0.5), ZIndex = 3 }), 4)
		lignes[cle] = b
	end
	Essais.montrer = function(id: string)
		for n, b in qui do
			b.choisir(n == id)
		end
		venir(id)
		Kit.vider(l)
		table.clear(lignes)
		table.clear(lancements)
		l.CanvasPosition = Vector2.zero
		nomAnim.Text, dit.Text = "Choisis une animation", "Point doré : indispensable. Point blanc : importante. Point brun : bonus."
		local n = 0
		local function groupe(titreGroupe: string, sorte: string, liste: { Animations.Ligne }, garde: ((Animations.Ligne) -> boolean)?, duree: ((string) -> number)?)
			n += 1
			section(titreGroupe, n)
			for _, x in liste do
				if not garde or garde(x) then
					n += 1
					ligne(sorte, x, n, if duree then duree(x.nom) else nil)
				end
			end
		end
		if id == "soldat" then
			groupe("DÉPLACEMENTS", "tenue", Animations.Tenues)
			groupe("COUPS DE LAMES", "coup", Animations.Coups)
			groupe("FIGURES EN VOL", "figure", Animations.Figures, nil, function(nom: string): number
				return Mv.Figures[nom].duree
			end)
			groupe("GESTES", "geste", Animations.Gestes, nil, function(nom: string): number
				return Mv.Gestes[nom].duree
			end)
			return
		end
		local jouable = Formes.Formes[id] ~= nil
		local function sien(x: Animations.Ligne): boolean
			for _, q in string.split(x.qui or "", " ") do
				if q == "tous" or q == id or (not jouable and q == "ennemi") or (jouable and q == "raid") then
					return true
				end
			end
			return false
		end
		local function duree(nom: string): number
			return Gestes.Liste[nom].duree / rythmeTitan
		end
		groupe("DÉPLACEMENTS", "tenue", Animations.TitansTenues)
		groupe("SES GESTES", "geste", Animations.Titans, sien, duree)
		groupe("LES AUTRES GESTES", "geste", Animations.Titans, function(x: Animations.Ligne): boolean
			return not sien(x)
		end, duree)
	end
	local function choisir(id: string, texte: string, ordre: number)
		qui[id] = Kit.bouton(quiZone, { nom = "Perso_" .. id, texte = texte, taille = 14, marge = 10, auto = true, ordre = ordre, dim = D2(0, 32), action = function()
			Essais.montrer(id)
		end })
	end
	choisir("soldat", "SOLDAT", 1)
	for i, id in Formes.Ordre do
		choisir(id, Kit.maj(Noms.Titans[id].nom), 1 + i)
	end
	for i, x in TYPES do
		choisir(x[1], x[2], 20 + i)
	end

	-- Les sons, rangés par famille.
	local s = Kit.defile(pages.sons, D2(16, 0), D(1, -32, 1, 0))
	s.Name = "Liste"
	Kit.liste(s, "y", 4)
	local n = 0
	for _, famille in Sons.noms() do
		n += 1
		Kit.texte(s, Kit.maj(famille.cat), 15, { titre = true, couleur = C.Or, dim = D(1, -8, 0, 26), ordre = n, y = "b" })
		for _, nom in famille.noms do
			n += 1
			local x = (ConfigSons.Liste :: any)[nom]
			local b
			b = Kit.bouton(s, { nom = "Son_" .. nom, texte = nom, taille = 15, gauche = true, marge = 12, grossir = 1, ordre = n, dim = D(1, -8, 0, 32), action = function()
				local meme = boucleSon and boucleSon.nom == nom
				arreterSon()
				if x.cat == "musique" then
					Sons.musique(nom)
				elseif x.boucle then
					if not meme then
						local q = Sons.boucle(nom)
						q.regler(1, 1)
						boucleSon = { nom = nom, fermer = q.fermer }
					end
				else
					Sons.jouer(nom)
				end
			end })
			local etat = Sons.source(nom)
			Kit.texte(b.o, etat, 13, { x = "d", couleur = if etat == "à importer" then C.Rouge else C.TexteDoux, pos = D(1, -130, 0, 0), dim = D(0, 120, 1, 0) })
		end
	end
	vitesse("normal", 1)

	Contexte.sur("appui", function(action: string)
		if action == "essais" then
			if ouvert then
				Essais.fermer()
			else
				Essais.ouvrir()
			end
		end
	end)
	-- La partie change d'écran : on rend la caméra tout de suite.
	Contexte.sur("ecran", function()
		cameraAvant = nil
		Essais.fermer()
	end)
	RunService:BindToRenderStep("VertigeEssais", Enum.RenderPriority.Camera.Value - 4, function(dt: number)
		avancer(math.min(dt, 0.1))
	end)
end

return Essais

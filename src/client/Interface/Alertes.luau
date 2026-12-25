--!strict
-- Ce qui apparaît puis s'efface : avis, grandes annonces, dégâts, prise par un titan, mort,
-- et le petit guide du terrain d'entraînement.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Entrees = require(script.Parent.Parent.Entrees)
local Camera = require(script.Parent.Parent.Camera)
local Sons = require(script.Parent.Parent.Sons)
local Vol = require(script.Parent.Parent.Vol)
local CC = require(Vertige.Config.Combat)
local CV = require(Vertige.Config.Vol)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Alertes = {}

local avis: any
local annonce: any
local traitAnnonce: any
local bonus: any
local finAvis, finAnnonce, finBonus = 0, 0, 0
local attenteAnnonces: { string } = {}

-------------------------------------------------------------- Messages d'enchaînement, à droite du viseur
local series: { { o: any, zoom: UIScale, trait: any, fin: number } } = {}
local nuques, derniereNuque = 0, 0
local pleine, derniereVitesse = 0, 0
local SERIES = { [2] = "DOUBLE ÉLIMINATION", [3] = "TRIPLE ÉLIMINATION", [4] = "QUADRUPLE ÉLIMINATION" }
local function construireSeries(racine: Frame)
	for i = 1, 3 do
		local o = Kit.texte(racine, "", 27, { titre = true, pos = D(0.5, 150, 0.5, -92 + i * 36), ancre = V2(0, 0.5), dim = D2(360, 34), contour = 0.45, nom = "Serie" })
		local trait = Kit.fond(o, D(0, 0, 1, 0), D2(0, 2), C.Rouge, 1)
		series[i] = { o = o, zoom = Kit.neuf("UIScale", o, {}), trait = trait, fin = 0 }
	end
end
local function crier(texte: string, couleur: Color3, fort: boolean)
	-- La ligne la plus ancienne laisse sa place.
	local s = series[1]
	for _, x in series do
		if x.fin < s.fin then
			s = x
		end
	end
	s.fin = os.clock() + 1.7
	s.o.Text, s.o.TextColor3 = texte, couleur
	s.trait.BackgroundColor3 = couleur
	s.trait.BackgroundTransparency, s.trait.Size = 0, D2(0, 2)
	if game:GetService("GuiService").ReducedMotionEnabled then
		s.zoom.Scale, s.o.Rotation = 1, 0
	else
		s.zoom.Scale, s.o.Rotation = if fort then 2 else 1.5, if fort then -5 else 0
		Kit.anime(s.zoom, { Scale = 1 }, 0.2, Enum.EasingStyle.Quint)
		Kit.anime(s.o, { Rotation = 0 }, 0.24, Enum.EasingStyle.Back)
	end
	Kit.anime(s.trait, { Size = D2(if Kit.compact then 150 else 220, 2) }, 0.3, Enum.EasingStyle.Quint)
	Sons.jouer("ui_double", nil, if fort then 1 else 0.7, 1 + math.min(nuques, 6) * 0.06)
end
local function tranchee(force: number?)
	local t = os.clock()
	nuques = if t - derniereNuque < CC.DelaiSerie then nuques + 1 else 1
	derniereNuque = t
	if nuques >= 2 then
		crier(SERIES[nuques] or `{nuques} ÉLIMINATIONS D'AFFILÉE`, Color3.fromRGB(255, 206, 110), true)
	end
	if (force or 0) >= CC.CoupParfait then
		crier("COUP PARFAIT", C.Texte, nuques < 2)
	end
end
local function suivreVitesse(dt: number, t: number)
	local v = if Vol.mode == "air" and not Contexte.forme then Vol.moteur.vitesse.Magnitude else 0
	pleine = if v > CV.VitesseMax * 0.985 then pleine + dt else 0
	if pleine > 0.45 and t - derniereVitesse > CC.DelaiVitesse then
		derniereVitesse = t
		crier("VITESSE MAXIMALE", Color3.fromRGB(190, 226, 255), false)
	end
end

-------------------------------------------------------------- Bords rouges quand on est touché
local bords: { any } = {}
local douleur = { 0, 0, 0, 0 } -- haut, bas, gauche, droite
local function construireDouleur(racine: Frame)
	for i, b in { { D(0.5, 0, 0, -60), D(1, 200, 0, 220), V2(0.5, 0), 90, 0, 1 }, { D(0.5, 0, 1, 60), D(1, 200, 0, 220), V2(0.5, 1), 90, 1, 0 }, { D(0, -60, 0.5, 0), D(0, 280, 1, 200), V2(0, 0.5), 0, 0, 1 }, { D(1, 60, 0.5, 0), D(0, 280, 1, 200), V2(1, 0.5), 0, 1, 0 } } :: { { any } } do
		local f = Kit.fond(racine, b[1], b[2], Color3.fromRGB(150, 10, 12), 1, { AnchorPoint = b[3], Name = "Douleur" })
		Kit.fondu(f, b[4], b[5], b[6])
		bords[i] = f
	end
end
local function toucher(degats: number, dir: Vector3?)
	local force = math.clamp(0.35 + degats / 70, 0.35, 1) * (if Contexte.options.flashs then 0.45 else 1)
	local r = Contexte.racine
	local cote = 0
	if dir and r then
		-- Le bord le plus fort est du côté d'où vient le coup.
		local l = (Camera.dernier or CFrame.new()):VectorToObjectSpace(-dir)
		cote = if math.abs(l.X) > math.abs(l.Z) then (if l.X > 0 then 4 else 3) else (if l.Z > 0 then 2 else 1)
	end
	for i = 1, 4 do
		douleur[i] = math.max(douleur[i], force * (if i == cote then 1 elseif cote == 0 then 0.8 else 0.4))
	end
end

-------------------------------------------------------------- Prise par un titan
local prise: any
local effort: Kit.Barre
local tempsPrise: Kit.Barre
local consigne: any
local function construirePrise(racine: Frame)
	prise = Kit.cadre(racine, UDim2.fromScale(0.5, 0.7), D2(420, 124), { AnchorPoint = V2(0.5, 0.5), Visible = false, Name = "Prise" })
	consigne = Kit.texte(prise, "DÉBATS-TOI !", 40, { titre = true, x = "c", dim = D(1, 0, 0, 48), contour = 0.4 })
	Kit.texte(prise, "Appuie vite, ou attends qu'un allié tranche son bras", 16, { x = "c", pos = D2(0, 48), dim = D(1, 0, 0, 22), contour = 0.5 })
	effort = Kit.barre(prise, D(0.5, 0, 0, 78), D2(320, 18), C.Texte, { ancre = V2(0.5, 0), rayon = 4 })
	tempsPrise = Kit.barre(prise, D(0.5, 0, 0, 102), D2(320, 8), C.Rouge, { ancre = V2(0.5, 0), rayon = 3 })
end

-------------------------------------------------------------- Mort
local mort: any
local titreMort: any
local texteMort: any
local finMort = 0
local function construireMort(racine: Frame)
	mort = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Kit.NOIR, 1, { Visible = false, Name = "Mort" })
	local c = Kit.cadre(mort, UDim2.fromScale(0.5, 0.5), D2(620, 130), { AnchorPoint = V2(0.5, 0.5) })
	titreMort = Kit.texte(c, "TU ES TOMBÉ", 58, { titre = true, x = "c", dim = D(1, 0, 0, 70), contour = 0.3 })
	local t = Kit.fond(c, D(0.5, 0, 0, 76), D2(300, 2), C.Rouge, 0, { AnchorPoint = V2(0.5, 0) })
	Kit.degrade(t, 0, nil, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }))
	texteMort = Kit.texte(c, "", 20, { x = "c", couleur = Color3.fromRGB(206, 206, 210), pos = D2(0, 88), dim = D(1, 0, 0, 28), contour = 0.5 })
end

local finNoir = 0 -- écran noir après une saisie dont on ne s'est pas libéré

-------------------------------------------------------------- Guide du terrain d'entraînement
local guide: any
local etapes: { { o: any, texte: any, coche: any, fait: boolean } } = {}
local ETAPES = {
	{ "Maintiens {A} : le câble gauche s'accroche où tu regardes", "cableG" },
	{ "Maintiens {A} aussi : avec les deux câbles, tu files tout droit", "cableD" },
	{ "Relâche en plein élan pour partir comme une fronde", "bonus" },
	{ "Maintiens {A} en l'air pour pousser au gaz", "boost" },
	{ "Maintiens le clic gauche, puis relâche sur la nuque d'un titan", "nuque" },
	{ "Appuie sur {A} : les lances. Le clic tire", "lances" },
	{ "Appuie sur {A} pour changer de lames", "recharge" },
	{ "Près d'une caisse, maintiens {A} pour tout recharger", "plein" },
}
local TOUCHE: { [string]: string } = { boost = "espace", recharge = "recharger", plein = "ravitailler" }
local function construireGuide(racine: Frame)
	guide = Kit.fond(racine, D(1, -20, 0.5, -40), D2(300, 48 + #ETAPES * 46), C.Noir, 0.35, { AnchorPoint = V2(1, 0.5), Visible = false, Name = "Guide" })
	Kit.coins(guide, 8)
	Kit.bord(guide, C.Bord, 1, 0.55)
	Kit.texte(guide, "PREMIERS PAS", 18, { titre = true, pos = D2(16, 10), dim = D(1, -32, 0, 24) })
	for i, e in ETAPES do
		local l = Kit.cadre(guide, D2(14, 40 + (i - 1) * 46), D(1, -28, 0, 42))
		local rond = Kit.fond(l, D(0, 0, 0.5, 0), D2(22, 22), C.FondClair, 0, { AnchorPoint = V2(0, 0.5) })
		Kit.coins(rond, 5)
		Kit.bord(rond, C.Bord, 1.2, 0)
		local coche = Kit.icone(rond, "valide", 18, C.Bon, 2.4, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		coche.Visible = false
		local t = Kit.texte(l, e[1], 15, { plis = true, pos = D2(32, 0), dim = D(1, -32, 1, 0) })
		etapes[i] = { o = l, texte = t, coche = coche, fait = false }
	end
end
local function lireGuide()
	for i, e in ETAPES do
		local s = etapes[i]
		s.fait, s.coche.Visible = false, false
		s.texte.TextColor3 = C.Texte
		local touche = TOUCHE[e[2]] or e[2]
		local l = if Entrees.touches[touche] then Entrees.lettre(touche) else ""
		s.texte.Text = string.gsub(e[1], "{A}", if l ~= "" then l else "le bouton") :: any
	end
end
local function reussi(quoi: string)
	if not guide.Visible then
		return
	end
	local tous = true
	for i, e in ETAPES do
		local s = etapes[i]
		if e[2] == quoi and not s.fait then
			s.fait, s.coche.Visible = true, true
			s.texte.TextColor3 = C.TexteDoux
		end
		tous = tous and s.fait
	end
	if tous then
		Contexte.dire("annonce", "TU SAIS VOLER")
		task.delay(3, function()
			guide.Visible = false
		end)
	end
end

local function suivante()
	local t = table.remove(attenteAnnonces, 1)
	if not t then
		return
	end
	annonce.Text = t
	finAnnonce = os.clock() + (if #attenteAnnonces > 0 then 1.1 else 2.4)
	annonce.TextTransparency, annonce.TextStrokeTransparency = 0, 0.45
	traitAnnonce.BackgroundTransparency = 0
	traitAnnonce.Size = D2(0, 2)
	Kit.anime(traitAnnonce, { Size = D2(340, 2) }, 0.35)
	Kit.entrer(annonce, 0, -14)
end

local function avancer(dt: number)
	if Contexte.ecran ~= "jeu" then
		return
	end
	local t = os.clock()
	-- Dégâts : pic bref, puis fondu. Une vie basse garde un voile léger.
	local h = Contexte.humanoide
	local bas = if h and Contexte.vivant and not Contexte.forme then math.clamp(1 - h.Health / math.max(1, h.MaxHealth) / 0.35, 0, 1) * 0.35 else 0
	for i, b in bords do
		douleur[i] = math.max(0, douleur[i] - dt * 1.7)
		b.BackgroundTransparency = 1 - math.max(douleur[i] * 0.85, bas)
		b.Visible = b.BackgroundTransparency < 0.99
	end
	local p = Contexte.pris
	prise.Visible = p ~= nil
	if p then
		effort.mettre(1 - p.reste / math.max(1, p.clics))
		tempsPrise.mettre((p.fin - t) / math.max(0.1, p.temps), true)
	end
	for _, x in { { avis, finAvis }, { bonus, finBonus } } :: { { any } } do
		local k = math.clamp((x[2] - t) / 0.4, 0, 1)
		x[1].TextTransparency = 1 - k
		x[1].TextStrokeTransparency = 1 - 0.5 * k
	end
	suivreVitesse(dt, t)
	for _, s in series do
		local q = math.clamp((s.fin - t) / 0.3, 0, 1)
		s.o.TextTransparency, s.o.TextStrokeTransparency = 1 - q, 1 - 0.55 * q
		s.trait.BackgroundTransparency = 1 - q
	end
	local k = math.clamp((finAnnonce - t) / 0.45, 0, 1)
	annonce.TextTransparency, annonce.TextStrokeTransparency = 1 - k, 1 - 0.55 * k
	traitAnnonce.BackgroundTransparency = 1 - k
	if k <= 0 and #attenteAnnonces > 0 then
		suivante()
	end
	if mort.Visible then
		if Contexte.vivant and t > finNoir then
			mort.Visible = false
		elseif finMort > 0 then
			local reste = math.ceil(finMort - t)
			texteMort.Text = if reste > 0 then `De retour dans {reste} s • {Contexte.vies} {if Contexte.vies > 1 then "essais" else "essai"} en réserve` else "Tu reviens…"
		end
	end
end

function Alertes.demarrer()
	local page, racine = Kit.page("Alertes", 6, false)
	construireDouleur(racine)
	avis = Kit.texte(racine, "", 20, { titre = true, x = "c", pos = UDim2.fromScale(0.5, 0.61), ancre = V2(0.5, 0.5), dim = D2(700, 28), contour = 0.5 })
	bonus = Kit.texte(racine, "DÉCROCHAGE PARFAIT", 17, { titre = true, x = "c", couleur = Color3.fromRGB(255, 214, 130), pos = UDim2.fromScale(0.5, 0.565), ancre = V2(0.5, 0.5), dim = D2(400, 24), contour = 0.5 })
	annonce = Kit.texte(racine, "", 38, { titre = true, x = "c", pos = D(0.5, 0, 0, 118), ancre = V2(0.5, 0), dim = D2(900, 48), contour = 0.45 })
	traitAnnonce = Kit.fond(racine, D(0.5, 0, 0, 170), D2(340, 2), C.Rouge, 1, { AnchorPoint = V2(0.5, 0) })
	construireSeries(racine)
	construirePrise(racine)
	construireGuide(racine)
	local pm, rm = Kit.page("Tombe", 8, false)
	construireMort(rm)

	Contexte.sur("image", avancer)
	Contexte.sur("avis", function(t: string)
		avis.Text = t
		finAvis = os.clock() + 2.4
	end)
	Contexte.sur("annonce", function(t: string)
		if #attenteAnnonces < 3 then
			table.insert(attenteAnnonces, t)
			if finAnnonce - os.clock() < 0.45 then
				suivante()
			end
		end
	end)
	Contexte.sur("bonus", function()
		finBonus = os.clock() + 1
		reussi("bonus")
	end)
	Contexte.sur("gazVide", function()
		Contexte.dire("avis", "PLUS DE GAZ : suis le repère jusqu'à une caisse")
	end)
	Contexte.sur("jaugePleine", function()
		local p = Contexte.profil
		if p and p.serum then
			local l = Entrees.lettre("serum")
			Contexte.dire("avis", if l ~= "" then `SÉRUM PRÊT : appuie sur {l}` else "SÉRUM PRÊT")
		end
	end)
	Contexte.sur("degats", toucher)
	Contexte.sur("clicPrise", function()
		consigne.TextSize = 46
		Kit.anime(consigne, { TextSize = 40 }, 0.12)
	end)
	Contexte.sur("relachePrise", function(broye: boolean)
		if not broye then
			Contexte.dire("avis", "LIBRE !")
			return
		end
		-- La main se referme : l'écran devient noir d'un coup.
		finNoir = os.clock() + 1.1
		mort.Visible = true
		mort.BackgroundTransparency = 0
		titreMort.Text, texteMort.Text = "", ""
	end)
	Contexte.sur("mort", function(vies: number, retour: number)
		mort.Visible = true
		local broye = os.clock() < finNoir
		mort.BackgroundTransparency = if broye then 0 else 1
		task.delay(math.max(0, finNoir - os.clock()), function()
			if mort.Visible then
				Kit.anime(mort, { BackgroundTransparency = 0.45 }, 0.7)
			end
		end)
		if vies > 0 then
			titreMort.Text = if broye then "LE TITAN T'A EU" else "TU ES TOMBÉ"
			finMort = os.clock() + (retour or 4)
		else
			finMort = 0
			titreMort.Text = "HORS DE COMBAT"
			texteMort.Text = if #Players:GetPlayers() > 1 then "Tu suis ton escouade jusqu'à la fin de la partie" else "La mission s'arrête ici"
			-- L'écran s'éclaircit pour regarder les autres jouer.
			task.delay(2.5, function()
				if mort.Visible and finMort == 0 and Contexte.ecran == "jeu" and not Contexte.fini then
					Kit.anime(mort, { BackgroundTransparency = 0.85 }, 0.8)
				end
			end)
		end
	end)
	Contexte.sur("vivant", function()
		mort.Visible = false
	end)
	Contexte.sur("appui", reussi)
	for _, n in { "nuque", "boost", "recharge", "plein" } do
		Contexte.sur(n, function()
			reussi(n)
		end)
	end
	Contexte.sur("nuque", function(_degats: number, force: number?)
		tranchee(force)
	end)
	Contexte.sur("partie_vague", function(n: number, total: number)
		Contexte.dire("annonce", `ASSAUT {n} / {total}`)
	end)
	Contexte.sur("partie_test", function(texte: string)
		Contexte.dire("avis", texte)
	end)
	Contexte.sur("partie_pause", function()
		Contexte.dire("annonce", "ASSAUT REPOUSSÉ")
	end)
	Contexte.sur("phaseBoss", function(_t: any, n: number)
		Contexte.dire("annonce", "PHASE " .. n)
	end)
	Contexte.sur("fin", function(victoire: boolean, raison: string)
		table.clear(attenteAnnonces)
		finAnnonce = 0
		mort.Visible = false
		-- Le mot arrive avec sa scène, après le ralenti du dernier titan.
		local debut = os.clock()
		task.wait()
		while Contexte.cinema and os.clock() - debut < 4 do
			task.wait()
		end
		if Contexte.ecran ~= "jeu" then
			return
		end
		table.insert(attenteAnnonces, if victoire then "VICTOIRE" else "DÉFAITE")
		suivante()
		annonce.TextColor3 = if victoire then Color3.fromRGB(255, 220, 140) else C.RougeClair
		avis.Text = raison
		finAvis = os.clock() + 2.6
	end)
	Contexte.sur("forme", function(oui: boolean, raison: string?)
		if not oui and raison == "vaincu" then
			Contexte.dire("avis", "TON TITAN EST TOMBÉ")
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		page.Enabled, pm.Enabled = nom == "jeu", nom == "jeu"
		if nom ~= "jeu" then
			return
		end
		finAvis, finAnnonce, finBonus = 0, 0, 0
		nuques, pleine = 0, 0
		for _, s in series do
			s.fin = 0
		end
		table.clear(attenteAnnonces)
		douleur = { 0, 0, 0, 0 }
		mort.Visible = false
		annonce.TextColor3 = C.Texte
		local r = Contexte.reglages
		guide.Visible = r.mode == "essai" and not Kit.compact
		if guide.Visible then
			lireGuide()
		end
		Contexte.dire("annonce", if r.mode == "raid" then Kit.maj(Noms.Titans[r.id].nom) else Kit.maj(Noms.Objectifs[r.objectif or "entrainement"].nom))
	end)
end

return Alertes

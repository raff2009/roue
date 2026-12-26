--!strict
-- Titan Marteau d'armes, à l'écran : l'éclair dans la paume, l'arme qui se forme morceau par morceau, l'épée, le marteau, leurs attaques spéciales.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local Client = script.Parent.Parent
local Contexte = require(Client.Contexte)
local Effets = require(Client.Effets)
local Sons = require(Client.Sons)
local Pieces = require(Client.Pieces)
local Commun = require(script.Parent.Commun)
local K = C.Capacites.marteau
local V = Vector3.new
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB
local M = { pouvoirs = {} } :: any
local CC = require(Vertige.Config.CapacitesConfig)
local T = require(Vertige.Config.TransformationConfig)
local Camera = require(Client.Camera)
local BLANC = CC.Arme.Couleur
local ECLAIR = rgb(178, 210, 255)

local A = CC.Arme
local PI = math.pi
-- Les pics de la tête : place (depuis le haut du manche), côté, hauteur et rayon, mesurés sur ton marteau (en part de sa longueur).
local PICS = {
	{ p = V(0.0659, 0.1005, -0.0012), cote = 1, h = 0.0128, r = 0.0062, rang = 12 },
	{ p = V(0.0660, 0.0795, -0.0013), cote = 1, h = 0.0223, r = 0.0075, rang = 2 },
	{ p = V(0.0659, 0.0963, 0.0148), cote = 1, h = 0.0141, r = 0.0057, rang = 18 },
	{ p = V(0.0659, 0.0968, -0.0175), cote = 1, h = 0.0128, r = 0.0054, rang = 20 },
	{ p = V(0.0660, 0.0818, -0.0272), cote = 1, h = 0.0130, r = 0.0051, rang = 16 },
	{ p = V(0.0660, 0.0814, 0.0251), cote = 1, h = 0.0141, r = 0.0057, rang = 14 },
	{ p = V(0.0660, 0.0654, -0.0010), cote = 1, h = 0.0204, r = 0.0070, rang = 0 },
	{ p = V(0.0660, 0.0663, -0.0215), cote = 1, h = 0.0163, r = 0.0063, rang = 8 },
	{ p = V(0.0660, 0.0662, 0.0192), cote = 1, h = 0.0160, r = 0.0065, rang = 4 },
	{ p = V(0.0661, 0.0562, -0.0118), cote = 1, h = 0.0152, r = 0.0052, rang = 10 },
	{ p = V(0.0661, 0.0552, 0.0095), cote = 1, h = 0.0152, r = 0.0057, rang = 6 },
	{ p = V(-0.0561, 0.0898, -0.0008), cote = -1, h = 0.0157, r = 0.0060, rang = 7 },
	{ p = V(-0.0561, 0.0862, -0.0168), cote = -1, h = 0.0137, r = 0.0052, rang = 15 },
	{ p = V(-0.0561, 0.0845, 0.0156), cote = -1, h = 0.0145, r = 0.0055, rang = 13 },
	{ p = V(-0.0560, 0.0699, -0.0096), cote = -1, h = 0.0185, r = 0.0068, rang = 3 },
	{ p = V(-0.0560, 0.0723, -0.0277), cote = -1, h = 0.0106, r = 0.0041, rang = 11 },
	{ p = V(-0.0560, 0.0687, 0.0070), cote = -1, h = 0.0187, r = 0.0071, rang = 1 },
	{ p = V(-0.0560, 0.0700, 0.0259), cote = -1, h = 0.0120, r = 0.0049, rang = 9 },
	{ p = V(-0.0559, 0.0542, -0.0007), cote = -1, h = 0.0137, r = 0.0050, rang = 5 },
	{ p = V(-0.0559, 0.0558, -0.0227), cote = -1, h = 0.0113, r = 0.0042, rang = 21 },
	{ p = V(-0.0559, 0.0542, 0.0194), cote = -1, h = 0.0132, r = 0.0048, rang = 17 },
	{ p = V(-0.0559, 0.0446, -0.0130), cote = -1, h = 0.0089, r = 0.0036, rang = 22 },
	{ p = V(-0.0559, 0.0422, 0.0087), cote = -1, h = 0.0078, r = 0.0033, rang = 19 },
}
local COL, CENTRE = 0.884, 0.957 -- sur le marteau : là où la tête commence, et son milieu
local GARDE, LAME = 0.172, 0.184 -- sur l'épée : la garde, et le bas de la lame
local SEGMENTS = 5 -- le manche est fait de cinq morceaux, pour pouvoir se tordre

-- La prise : le creux de la main, l'arme part vers l'index.
function M.prise(f: any): CFrame
	return f.corps:prise("D")
end
local function reglage(arme: string): (any, number)
	local r = if arme == "epee" then A.Epee else A.Masse
	return r, r.longueur / ((if arme == "epee" then 1 else CENTRE) - r.prise)
end
local function pointe(f: any, part: number): Vector3
	local r = if f.arme == "epee" then A.Epee else A.Masse
	return M.prise(f) * V(0, r.longueur * f.taille * part, 0)
end
local function decharge(p: Vector3, force: number)
	Effets.eclair(p, p + V((math.random() - 0.5) * 30, 90, (math.random() - 0.5) * 30) * force, ECLAIR, 1.6 * force, 0.3)
	Effets.souffle("eclat", p, math.round(16 * force), 2, nil, ECLAIR)
	Effets.souffle("etincelle", p, math.round(14 * force), 2.4)
	Commun.flash(p, 260, 0.14 * force, ECLAIR, 0.2)
	Sons.jouer("serum_eclair", p, 0.5 * force, 1.6)
end

-------------------------------------------------------------- L'arme, morceau par morceau
-- Fabrique les morceaux d'une arme (invisibles). Peut attendre la première fois.
local function fabriquer(arme: string, garde: () -> boolean): any
	local x = { arme = arme, m = {} :: { [string]: any }, pics = {} :: { any }, manche = {} :: { any }, toutes = {} :: { any } }
	local function un(nom: string): any
		local p = Pieces.creer(nom, BLANC, Enum.Material.SmoothPlastic)
		if p then
			p.p.Transparency = 1
			table.insert(x.toutes, p)
		end
		return p
	end
	if arme == "epee" then
		x.m.poignee, x.m.garde, x.m.lame = un("arme_poignee"), un("arme_garde"), un("arme_lame")
	else
		x.m.pommeau, x.m.tete = un("arme_pommeau"), un("arme_tete")
		for i = 1, SEGMENTS do
			x.manche[i] = un("arme_manche")
		end
		for i in PICS do
			x.pics[i] = un("arme_pic")
		end
	end
	if not garde() then
		for _, p in x.toutes do
			p.p:Destroy()
		end
		return nil
	end
	return x
end
local function peindre(p: any, u: number, chaud: number, eclair: Color3)
	p.p.Transparency = if u <= 0.002 then 1 else 0
	p.p.Material = if chaud > 0.4 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.p.Color = A.Couleur:Lerp(eclair:Lerp(rgb(255, 255, 255), 0.6), math.min(1, chaud) * 0.7)
end
-- Pose l'arme dans la main. `u` donne la formation de chaque partie (0 à 1), `chaud` si elle est encore en fusion, `tord` l'angle du manche.
local function poser(x: any, main: CFrame, taille: number, u: { [string]: number }, chaud: { [string]: number }, tord: number, eclair: Color3)
	local r, L = reglage(x.arme)
	L *= taille
	local e = r.finesse * L
	if x.arme == "epee" then
		local function y(a: number): CFrame
			return main * CFrame.new(0, (a - r.prise) * L, 0)
		end
		local m = x.m
		if m.poignee then
			-- Elle pousse depuis la paume, vers le haut et vers le bas.
			local k = Maths.doux(u.poignee)
			Pieces.poser(m.poignee, y(r.prise * (1 - k)), V(e * (0.4 + 0.6 * k), L * math.max(0.02, k), e * (0.4 + 0.6 * k)))
			peindre(m.poignee, u.poignee, chaud.poignee, eclair)
		end
		if m.garde then
			local k = Maths.freine(u.garde)
			Pieces.poser(m.garde, y(GARDE), V(e * math.max(0.03, k), e * (0.4 + 0.6 * k), e * (0.4 + 0.6 * k)))
			peindre(m.garde, u.garde, chaud.garde, eclair)
		end
		if m.lame then
			local k = u.lame
			local g = 0.45 + 0.55 * Maths.plage(k, 0, 0.5)
			Pieces.poser(m.lame, y(LAME), V(L * r.tete * g, L * (1 - LAME) * math.max(0.01, k), L * r.tete * g))
			peindre(m.lame, k, chaud.lame, eclair)
		end
		return
	end
	-- Le marteau : le manche suit une courbe quand il se tord ; la tête et les pics suivent son bout.
	local k = Maths.doux(u.manche)
	local bas, haut = r.prise + (0.03 - r.prise) * k, r.prise + (COL + 0.01 - r.prise) * k
	local cf = main * CFrame.new(0, (bas - r.prise) * L, 0)
	if x.m.pommeau then
		local q = Maths.freine(u.pommeau)
		Pieces.poser(x.m.pommeau, main * CFrame.new(0, -r.prise * L, 0), V(e, e, e) * math.max(0.02, q))
		peindre(x.m.pommeau, u.pommeau, chaud.pommeau, eclair)
	end
	local pas = (haut - bas) * L / SEGMENTS
	local gros = e * (0.35 + 0.65 * k)
	for i, p in x.manche do
		-- Plus on monte vers la tête, plus il plie ; dans la main, il reste droit.
		cf *= CFrame.Angles(0, 0, tord * (if i <= 1 then 0 else (i - 1) / 10))
		Pieces.poser(p, cf * CFrame.new(0, pas / 2, 0), V(gros, pas * 1.03, gros))
		peindre(p, u.manche, chaud.manche, eclair)
		cf *= CFrame.new(0, pas, 0)
	end
	local tete = cf * CFrame.new(0, -0.01 * L, 0)
	local g = L * r.tete
	local t = u.tete
	if x.m.tete then
		-- La matière coule en haut du manche, monte, puis s'élargit en rectangle.
		local large, monte = 0.2 + 0.8 * Maths.doux(math.clamp(t * 1.4 - 0.4, 0, 1)), Maths.freine(math.clamp(t * 1.7, 0, 1))
		Pieces.poser(x.m.tete, tete, V(g * large, g * math.max(0.02, monte), g * large))
		peindre(x.m.tete, t, chaud.tete, eclair)
	end
	for i, p in x.pics do
		local q = PICS[i]
		-- Un par un, en alternant les deux faces.
		local v = math.clamp((u.pics * (#PICS + 2) - q.rang) / 2.2, 0, 1)
		local sort = Maths.freine(v)
		Pieces.poser(p, tete * CFrame.new(q.p * g) * CFrame.Angles(0, 0, -q.cote * PI / 2), V(q.r * g, q.h * g * math.max(0.03, sort), q.r * g))
		peindre(p, v, if v < 1 then 1 else chaud.pics, eclair)
	end
end
local ENTIERE = { manche = 1, pommeau = 1, tete = 1, pics = 1, poignee = 1, garde = 1, lame = 1 }
local FROIDE = { manche = 0, pommeau = 0, tete = 0, pics = 0, poignee = 0, garde = 0, lame = 0 }

-- L'arme tombe en poussière blanche, de la pointe vers la main.
local function effriter(f: any, duree: number, vite: number)
	local x = f.armeVisuel
	f.armeVisuel = nil
	if not x then
		return
	end
	if f.corps.anim.commande == f.poigne then
		f.corps.anim.commande = nil -- les doigts lâchent le manche
	end
	local t0 = os.clock()
	local r, L = reglage(x.arme)
	local miettes = 0
	local corps = f.corps
	Commun.effet(f, nil, function(t: number, dt: number): boolean
		local a = math.clamp((t - t0) * vite / duree, 0, 1)
		local u: any = if x.arme == "epee"
			then { lame = 1 - Maths.plage(a, 0, 0.7), garde = 1 - Maths.plage(a, 0.62, 0.8), poignee = 1 - Maths.plage(a, 0.74, 1) }
			else { pics = 1 - Maths.plage(a, 0, 0.35), tete = 1 - Maths.plage(a, 0.22, 0.6), manche = 1 - Maths.plage(a, 0.52, 1), pommeau = 1 - Maths.plage(a, 0.6, 0.8) }
		local main = corps:prise("D")
		poser(x, main, f.taille, u, FROIDE, 0, BLANC)
		miettes -= dt * vite
		if miettes <= 0 then
			miettes = 0.035
			local bout = if x.arme == "epee" then LAME + (1 - LAME) * u.lame else (if u.manche < 1 then r.prise + (COL - r.prise) * u.manche else COL + 0.1 * math.random())
			local p = main * V((math.random() - 0.5) * L * f.taille * 0.08, (bout - r.prise) * L * f.taille, (math.random() - 0.5) * L * f.taille * 0.06)
			Effets.souffle("poussiere", p, 2, 1.4, V(0, -1, 0), BLANC)
			Effets.gravats(p, 2, f.taille * 0.009, 4, BLANC, Enum.Material.SmoothPlastic)
		end
		return a < 1
	end, function()
		for _, p in x.toutes do
			p.p:Destroy()
		end
	end)
end

local FERME = { "auriculaire", "annulaire", "majeur", "index", "pouce" }
function M.pouvoirs.Forger(f: any, retard: number, arme: string, vite: number?)
	local v = vite or 1
	local t0 = os.clock() - retard
	local corps, H = f.corps, f.taille
	local couleur = T.Titans[f.id].eclair
	local change = f.armeVisuel ~= nil
	Commun.retirer(f, "forge")
	effriter(f, 0.55, v)
	f.arme = arme
	f.charge = { nom = "Forger", mode = "libre", part = A.Marche, debut = t0, fin = t0 + A.Fin / v }
	Commun.jouer(f, "forger", v, retard)
	local E = A.Morceaux[arme]
	local r, L = reglage(arme)
	L *= H
	local x: any = nil
	local fini = false
	task.spawn(function()
		x = fabriquer(arme, function(): boolean
			return not fini
		end)
	end)
	local arcs = Effets.arcs(A.Arcs, 6, couleur:Lerp(rgb(255, 255, 255), 0.75), couleur)
	-- Une lueur dans la paume.
	local lueur = Effets.piece(V(0.2, 0.2, 0.2), CFrame.new(f.pos), couleur, Enum.Material.Neon, 1)
	local lampe = Instance.new("PointLight")
	lampe.Color, lampe.Range, lampe.Brightness, lampe.Shadows = couleur, math.min(60, H * 0.42), 0, false
	lampe.Parent = lueur
	local mains: any = { D = { ecart = 1 } }
	corps.anim.commande = mains
	local ouvre = if change then 0.5 else 0 -- l'ancienne arme s'effrite d'abord
	local faits: { [string]: boolean } = {}
	local rafale = 0
	Commun.effet(f, "forge", function(t: number, dt: number): boolean
		local a = (t - t0) * v
		local main = corps:prise("D")
		-- Les doigts : ouverts, ils bougent autour de l'éclair, puis se referment un par un sur le manche.
		local ouvert = Maths.plage(a, ouvre, ouvre + 0.16)
		for i, d in FERME do
			local s = A.Doigts[1] + (A.Doigts[2] - A.Doigts[1] - 0.3) * (i - 1) / 4
			local k = Maths.doux(Maths.plage(a, s, s + 0.3))
			local vit = Maths.plage(a, A.Ouvre, A.Ouvre + 0.3) * (0.07 + 0.09 * math.sin(a * 7.3 + i * 1.9) + 0.05 * math.sin(a * 13 + i))
			local o = A.Serre + (vit - 0.08 - A.Serre) * ouvert
			mains.D[d] = o + (A.Serre - o) * k
		end
		mains.D.ecart = ouvert * (1 - Maths.plage(a, A.Doigts[1], A.Doigts[2])) * (0.85 + 0.15 * math.sin(a * 5))
		-- Ce qui est déjà formé.
		local u, chaud = {} :: { [string]: number }, {} :: { [string]: number }
		for nom, q in E do
			u[nom] = Maths.plage(a, q[1], q[2])
			chaud[nom] = 1 - Maths.plage(a, q[2] - 0.05, q[2] + 0.4)
		end
		if x then
			poser(x, main, H, u, chaud, 0, couleur)
		end
		-- L'éclair : une petite boule de fils qui s'étire peu à peu le long de la future arme, puis disparaît dedans.
		local debut = math.max(A.Ouvre, ouvre + 0.1)
		local force = Maths.plage(a, debut, debut + 0.18) * (1 - Maths.plage(a, A.Fin - 0.4, A.Fin))
		local etire = Maths.doux(math.clamp((a - debut) / (A.Eclair - debut), 0, 1))
		rafale -= dt * v
		if force > 0 and rafale <= 0 then
			rafale = 0.05
			local cherche = 0.75 + 0.25 * math.sin(a * 4.1)
			local haut = (0.035 + 0.3 * etire * etire * cherche) * L
			local bas = (0.035 + (if arme == "epee" then 0.05 else 0.16) * etire * cherche) * L
			for i = 1, A.Arcs do
				local function autour(g: number): Vector3
					local w = math.random() * 2 * PI
					return V(math.cos(w), 0, math.sin(w)) * g
				end
				local g = L * (0.03 - 0.014 * etire)
				local p, q
				if a < A.Eclair then
					p = main * (V(0, -bas * (0.4 + 0.6 * math.random()), 0) + autour(g))
					q = main * (V(0, haut * (0.4 + 0.6 * math.random()), 0) + autour(g))
				else
					-- Il court le long de ce qui pousse, jusqu'au bout encore en fusion.
					local bout = if arme == "epee" then (if u.lame > 0 then LAME + (1 - LAME) * u.lame else 0.2) else (if u.tete > 0 then CENTRE else r.prise + (COL - r.prise) * u.manche)
					local yb = (bout - r.prise) * L
					p = main * (V(0, yb * math.random() * 0.8, 0) + autour(g * 0.8))
					q = main * (V(0, yb + L * 0.02 * math.random(), 0) + autour(g * 1.6))
				end
				arcs.tracer(i, p, q, if a < A.Eclair then 0.17 else 0.06, A.EpaisseurArc * H * (0.6 + 0.7 * math.random()), 1 - 0.95 * force)
			end
			arcs.poser()
			if math.random() < 0.35 then
				Effets.souffle("etincelle", main * (V(0, haut * math.random(), 0)), 1, 1.2, nil, couleur)
			end
		elseif force <= 0 and faits.eclair and not faits.eteint then
			faits.eteint = true
			arcs.eteindre()
		end
		if force > 0 and not faits.eclair then
			faits.eclair = true
			Sons.pendant(CC.Sons.eclair, function(): Vector3
				return corps:prise("D").Position
			end, (A.Fin - 0.3 - debut) / v, 1)
		end
		lueur.CFrame = main
		lampe.Brightness = force * (1.6 + 0.35 * math.sin(a * 9) + 0.25 * math.sin(a * 23))
		if f.moi then
			Camera.approche = if a < A.Fin then CC.Camera else 0
		end
		if a >= A.Fin and not faits.fin then
			faits.fin = true
			for i = 1, 6 do
				local p = main * V(0, (i / 6 - r.prise) * L, 0)
				Effets.gravats(p, A.Eclats / 6, H * 0.008, 8, BLANC, Enum.Material.SmoothPlastic)
			end
			Effets.souffle("eclat", main * V(0, r.longueur * H * 0.9, 0), 6, 1.4, nil, couleur)
			Sons.jouer(CC.Sons.arme, main.Position, 1)
		end
		return a < A.Fin + 0.45
	end, function()
		fini = true
		arcs.detruire()
		lueur:Destroy()
		if f.moi then
			Camera.approche = 0
		end
		if corps.anim.commande == mains then
			corps.anim.commande = nil
		end
		if x and f.arme == arme and Commun.actif(f) and not f.armeVisuel then
			f.armeVisuel = x -- elle est finie : M.avancer la garde en main
			M.avancer(f, 0, os.clock())
		elseif x then
			for _, p in x.toutes do
				p.p:Destroy()
			end
		end
	end)
end
-- Il range son arme : elle s'effrite dans sa main.
function M.pouvoirs.Ranger(f: any, _retard: number, vite: number?)
	Commun.retirer(f, "forge")
	f.arme = nil
	effriter(f, A.Effrite, vite or 1)
end
-- Encore la même touche, l'arme en main : il la range.
function M.encore(f: any, touche: string): boolean
	if f.armeVisuel and not f.charge and ((touche == "A" and f.arme == "epee") or (touche == "E" and f.arme == "masse")) then
		Commun.F.envoyer(f, touche)
		return true
	end
	return false
end
function M.appui(f: any, touche: string): boolean
	if touche == "R" and not f.arme then
		Contexte.dire("avis", "CRÉE D'ABORD UNE ARME : A OU E")
		return true
	end
	return false
end

-- Son poing frappe le sol : des bouquets de pics blancs jaillissent l'un après l'autre devant lui, puis tombent en éclats.
function M.pouvoirs.Pics(f: any, retard: number, rythme: number)
	local k = K.T
	local dans = Gestes.Liste.marteau.impacts[1] / rythme - retard
	f.charge = { nom = "Pics", mode = "fixe", debut = os.clock(), fin = os.clock() + dans + 0.5 }
	Commun.jouer(f, "marteau", rythme, retard, -1)
	Commun.apres(f, dans, function()
		local de, avant = f.pos, Commun.avant(f)
		local cote = avant:Cross(HAUT)
		Commun.fracas(de + avant * f.taille * 0.32, f.taille * 0.4, 1.5)
		decharge(Commun.sol(de + avant * f.taille * 0.32), 1)
		for i = 1, k.nombre do
			task.delay((i - 1) * k.delai, function()
				local centre = Commun.sol(de + avant * f.taille * (0.35 + k.pas * i))
				local liste: { { p: any, cf: CFrame, h: number, r: number, d: number } } = {}
				for n = 1, 5 do
					local p = Pieces.creer("arme_pic", BLANC, Enum.Material.SmoothPlastic)
					if not p then
						return
					end
					-- Un grand pic au milieu, quatre plus petits qui penchent vers l'extérieur.
					local a = n * math.pi / 2 + i
					local dir = if n == 1 then Vector3.zero else cote * math.cos(a) + avant * math.sin(a)
					local h = f.taille * k.hauteur * (if n == 1 then 0.86 + 0.28 * math.random() else 0.38 + 0.24 * math.random())
					local axe = (HAUT + dir * (0.3 + 0.35 * math.random()) + avant * 0.18).Unit
					local base = centre + dir * f.taille * 0.075 - HAUT * f.taille * 0.02
					local droite = axe:Cross(V(0.31, 0, 0.95)).Unit
					p.p.CastShadow = true
					table.insert(liste, { p = p, cf = CFrame.fromMatrix(base, droite, axe), h = h, r = h * (if n == 1 then 0.17 else 0.2), d = (n - 1) * 0.025 })
				end
				Effets.gravats(centre, 5, f.taille * 0.03, 56, rgb(150, 138, 122))
				Effets.souffle("poussiere", centre, 5, 3, HAUT)
				Effets.souffle("eclat", centre + HAUT * f.taille * 0.12, 6, 2, HAUT, ECLAIR)
				Effets.fissurer(centre, f.taille * 0.16, { duree = 5 })
				if i % 2 == 1 then
					Sons.jouer("cristaux", centre, 0.8, 0.7 + 0.04 * i)
					Contexte.dire("tremble", centre, 0.6, 300)
				end
				local t0 = os.clock()
				while true do
					local age = os.clock() - t0
					if age > k.reste then
						break
					end
					for _, x in liste do
						local u = math.clamp((age - x.d) / 0.13, 0, 1)
						local s = if u >= 1 then 1 else Maths.elastique(u)
						Pieces.poser(x.p, x.cf, V(x.r * (0.5 + 0.5 * s), x.h * math.max(0.02, s), x.r * (0.5 + 0.5 * s)))
					end
					task.wait()
					if age > 0.6 then
						task.wait(k.reste - age) -- ils ne bougent plus : inutile de les reposer à chaque image
					end
				end
				Sons.jouer("cristal_fissure", centre, 0.35, 0.9)
				for _, x in liste do
					Effets.gravats(x.cf.Position + x.cf.UpVector * x.h * 0.4, 3, x.r * 0.5, 14, BLANC)
					x.p.p:Destroy()
				end
			end)
		end
	end)
end
function M.pouvoirs.Special(f: any, retard: number, arme: string)
	local rythme = Commun.F.rythme(f)
	local geste = if arme == "epee" then "epee_tour" else "masse_saut"
	local dans = Gestes.Liste[geste].impacts[1] / rythme - retard
	local t = os.clock()
	decharge(pointe(f, 0.7), 1)
	if arme == "epee" then
		f.charge = { nom = "Special", mode = "fixe", debut = t, fin = t + dans + 0.45 }
		Commun.apres(f, dans - 0.2, function()
			Commun.trainee(f, function()
				return pointe(f, 1), pointe(f, 0.35)
			end, 0.5, ECLAIR, 0.75)
			Sons.jouer("marteau_lame", f.corps:os("buste").Position, 1, 0.8)
		end)
		Commun.apres(f, dans, function()
			-- L'anneau de vent coupe tout autour, à hauteur de poitrine.
			Effets.onde(f.pos + HAUT * f.taille * 0.5, f.taille * 1.1, ECLAIR, 0.45)
			Effets.onde(f.pos, f.taille * 0.9, nil, 0.5)
			for i = 1, 10 do
				local a = i / 10 * math.pi * 2
				local d = V(math.cos(a), 0, math.sin(a))
				Effets.souffle("poussiere", f.pos + d * f.taille * 0.4, 3, 3, d)
				Effets.coupe(f.pos + HAUT * f.taille * 0.5 + d * f.taille * 0.85, d:Cross(HAUT), 16, ECLAIR)
			end
			Contexte.dire("tremble", f.pos, 0.9, 320)
		end)
		return
	end
	-- Le marteau : il saute, l'arme au-dessus de la tête, et retombe de tout son poids.
	local de = f.pos
	local av = Commun.avant(f)
	local depart = 0.55 / rythme - retard
	f.charge = { nom = "Special", mode = "suivre", debut = t, fin = t + dans + 0.5, suivre = function(ici: number): CFrame
		local u = math.clamp((ici - t - depart) / math.max(0.1, dans - depart), 0, 1)
		local p = de + av * f.taille * 0.3 * u
		local s = Commun.sol(p)
		return CFrame.new(V(p.X, s.Y + math.sin(math.pi * u ^ 0.8) * f.taille * 0.62, p.Z)) * CFrame.Angles(0, f.lacet, 0)
	end }
	Commun.apres(f, depart, function()
		Commun.fracas(de, f.taille * 0.3, 1)
	end)
	Commun.apres(f, dans - 0.28, function()
		Commun.trainee(f, function()
			return pointe(f, 1), pointe(f, 0.6)
		end, 0.4, rgb(255, 255, 255), 0.6)
	end)
	Commun.apres(f, dans, function()
		local p = Commun.sol(f.pos + av * f.taille * 0.7)
		M.tordre(f, 1.4)
		Commun.fracas(p, K.R.rayon, 3, { cratere = true })
		decharge(p, 1.6)
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2
			Effets.eclair(p + HAUT * 2, Commun.sol(p + V(math.cos(a), 0, math.sin(a)) * K.R.rayon) + HAUT * 3, ECLAIR, 0.9, 0.35)
		end
	end)
end
-- La trace de l'arme dans l'air.
function M.surCoup(f: any, geste: string, _main: () -> Vector3, dans: number)
	if f.arme and (string.sub(geste, 1, 4) == "epee" or string.sub(geste, 1, 5) == "masse") then
		Commun.apres(f, dans - 0.16, function()
			Commun.trainee(f, function()
				return pointe(f, 1), pointe(f, if f.arme == "epee" then 0.4 else 0.62)
			end, 0.32, BLANC, 0.6)
			Sons.jouer(if f.arme == "epee" then "marteau_lame" else "coup_air", pointe(f, 0.8), 1)
		end)
		if string.find(geste, "masse") then
			Commun.apres(f, dans, function()
				M.tordre(f, 1) -- le choc, même dans le sol
				local p = Commun.sol(pointe(f, 0.85))
				if string.find(geste, "large") then
					Effets.souffle("poussiere", p, 14, 4)
					Contexte.dire("tremble", p, 0.7, 260)
				end
			end)
		end
	end
end
-- Un coup de marteau qui touche : le manche se tord, puis reprend sa forme.
function M.tordre(f: any, force: number)
	if f.arme == "masse" and f.armeVisuel then
		f.tordVitesse = (f.tordVitesse or 0) - A.Souple.raideur * A.Souple.max * force
	end
end
function M.surImpact(f: any, _point: Vector3)
	M.tordre(f, 0.9)
end
function M.avancer(f: any, dt: number, _t: number)
	local x = f.armeVisuel
	if not x then
		return
	end
	-- Les doigts restent fermés sur le manche, dans tous ses gestes.
	local anim = f.corps.anim
	if not anim.commande then
		f.poigne = f.poigne or { D = { index = A.Serre, majeur = A.Serre, annulaire = A.Serre, auriculaire = A.Serre, pouce = A.Serre } }
		anim.commande = f.poigne
	end
	local main = M.prise(f)
	local tord = 0
	if x.arme == "masse" then
		-- Un ressort : l'élan du bras le fait plier dans l'air, le choc le tord d'un coup.
		local S = A.Souple
		local p = main * V(0, A.Masse.longueur * f.taille, 0)
		if dt > 1e-4 then
			local vit = if f.teteAvant then (p - f.teteAvant) / dt else V()
			local acc = if f.vitAvant then main:VectorToObjectSpace(vit - f.vitAvant).X / f.taille else 0
			f.teteAvant, f.vitAvant = p, vit
			local reste = math.min(dt, 0.05)
			while reste > 0 do
				local h = math.min(reste, 1 / 120)
				reste -= h
				local a = -S.raideur * S.raideur * (f.tord or 0) - 2 * S.amorti * S.raideur * (f.tordVitesse or 0)
				f.tordVitesse = (f.tordVitesse or 0) + a * h
				f.tord = math.clamp((f.tord or 0) + f.tordVitesse * h, -S.max, S.max)
			end
			f.tordVitesse += math.clamp(acc * S.gain, -0.5, 0.5) * S.raideur * 0.2
		end
		tord = f.tord or 0
	end
	poser(x, main, f.taille, ENTIERE, FROIDE, tord, BLANC)
end
function M.fin(f: any)
	-- Le titan disparaît : l'arme éclate en poussière blanche au même moment.
	if f.armeVisuel then
		for i = 1, 6 do
			local p = pointe(f, i / 6)
			Effets.gravats(p, 2, f.taille * 0.014, 10, BLANC, Enum.Material.SmoothPlastic)
			Effets.souffle("poussiere", p, 2, 1.6, nil, BLANC)
		end
		for _, p in f.armeVisuel.toutes do
			p.p:Destroy()
		end
		f.armeVisuel = nil
	end
	f.arme = nil
	if f.corps.anim.commande == f.poigne then
		f.corps.anim.commande = nil
	end
end

return M

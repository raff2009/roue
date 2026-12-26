--!strict
-- Le pass de combat : une frise de 50 niveaux, une ligne gratuite en haut, une ligne premium en bas,
-- et le lot du dernier niveau montré en grand.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Noms = require(Vertige.Config.Noms)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Apercu = require(script.Parent.Apercu)
local Lots = require(script.Parent.Lots)
local Achats = require(script.Parent.Parent.Achats)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Passe = {}
local P = Butin.Pass

-- « 12 j 4 h », « 3 h 20 min »…
function Passe.reste(s: number): string
	s = math.max(0, math.floor(s))
	local j, h, m = s // 86400, s % 86400 // 3600, s % 3600 // 60
	return if j > 0 then `{j} j {h} h` elseif h > 0 then `{h} h {m} min` else `{m} min`
end
function Passe.niveau(p: any): number
	return math.min(P.niveaux, 1 + math.floor(p.pass.xp / P.xp))
end
-- Nombre de récompenses à prendre maintenant.
function Passe.aPrendre(p: any): number
	local s = Butin.saison(os.time())
	if not s or p.pass.saison ~= s.numero then
		return 0
	end
	local n = 0
	for i = 1, Passe.niveau(p) do
		n += (if p.pass.gratuits[tostring(i)] then 0 else 1) + (if p.premiums[tostring(s.numero)] and not p.pass.premiums[tostring(i)] then 1 else 0)
	end
	return n
end

-- La case d'une récompense. États : verrou (pas encore le niveau), prendre (à récupérer), pris (déjà récupérée), ferme (premium pas acheté).
local function case(parent: Instance, q: any, premium: boolean, prendre: () -> ()): (string) -> ()
	local o = q.objet and Butin.Objets[q.objet]
	local vide = not o and not q.c and not q.o -- place gardée pour un prochain skin
	local couleur: Color3 = if o then Butin.Couleurs[o.rarete] elseif vide then C.Creux elseif q.c then C.Bleu else C.OrSombre
	local b = Kit.bouton(parent, { nom = if premium then "Premium" else "Gratuit", couleurs = { couleur, couleur:Lerp(Kit.BLANC, 0.2), couleur:Lerp(C.Contour, 0.45) }, rayon = 15, relief = 5, contour = 3.4, dim = UDim2.fromScale(1, 1), grossir = 1.05, action = prendre })
	local p = b.plaque
	Kit.motif(p, 0.88, nil, 15)
	local image: GuiObject
	if o then
		image = Lots.image(p, { genre = "objet", id = q.objet, rarete = o.rarete }, UDim2.fromScale(0.5, 0.43), UDim2.fromScale(0.86, 0.74))
	else
		image = Kit.icone(p, if vide then "vide" elseif q.c then "cristal" else "or_", 60, nil, nil, UDim2.fromScale(0.5, 0.42), V2(0.5, 0.5))
	end
	image.AnchorPoint, image.ZIndex = V2(0.5, 0.5), 2
	if o then
		Kit.neuf("UIAspectRatioConstraint", image, { AspectRatio = 1 })
	end
	Kit.texte(p, if o then o.nom elseif vide then "Bientôt" else Kit.nombre(q.c or q.o), if o then 13 elseif vide then 17 else 23, { x = "c", plis = o ~= nil, pos = D(0, 2, 1, -3), ancre = V2(0, 1), dim = D(1, -4, 0, 30), z = 3 })
	local voile = Kit.fond(p, nil, UDim2.fromScale(1, 1), C.Contour, 0.55, { ZIndex = 4, Name = "Voile" })
	Kit.coins(voile, 15)
	local cadenas = Kit.icone(b.corps, "cadenas", 34, nil, nil, D(1, 5, 0, -5), V2(1, 0))
	local fait = Kit.icone(b.corps, "valide", 58, nil, nil, UDim2.fromScale(0.5, 0.42), V2(0.5, 0.5))
	cadenas.ZIndex, fait.ZIndex = 6, 6
	local avant = ""
	return function(etat: string)
		if etat == avant then
			return
		end
		avant = etat
		voile.Visible = etat == "pris" or etat == "verrou"
		voile.BackgroundTransparency = if etat == "pris" then 0.35 else 0.62
		cadenas.Visible, fait.Visible = etat == "ferme" or (etat == "verrou" and premium), etat == "pris"
		b.choisir(etat == "prendre" and not vide)
		b.o.Active = etat == "prendre"
	end
end

function Passe.construire(parent: Frame): any
	local s = Butin.saison(os.time())
	if not s then
		Kit.rien(parent, "passe", "BIENTÔT", "La prochaine saison du pass de combat arrive.")
		return {}
	end
	local liste = P.recompenses[s.recompenses]
	-- En haut : le niveau, une grosse barre d'XP, la fin de la saison et les deux boutons.
	local tete = Kit.cadre(parent, nil, D(1, 0, 0, 92), { Name = "Tete" })
	local medaille = Kit.cadre(tete, D2(0, 0), D2(92, 92), { Name = "Niveau", ZIndex = 3 })
	Kit.icone(medaille, "etoile", 104, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	local niveau = Kit.texte(medaille, "1", 34, { x = "c", pos = D2(0, 5), dim = UDim2.fromScale(1, 1), z = 4 })
	local nom = Kit.texte(tete, Kit.maj(s.nom), 27, { pos = D2(104, 4), dim = D(1, -104 - 470, 0, 34), coupe = true })
	local reste = Kit.texte(tete, "", 17, { x = "d", couleur = C.TexteDoux, pos = D(1, -446, 0, 8), ancre = V2(1, 0), dim = D2(190, 28) })
	local barre = Kit.barre(tete, D2(72, 44), D(1, -72 - 446, 0, 38), C.Or, { rayon = 14, contour = 3.4 })
	local xp = Kit.texte(barre.o, "", 22, { x = "c", dim = UDim2.fromScale(1, 1), z = 4 })
	local tout = Kit.bouton(tete, { nom = "ToutRecuperer", texte = "TOUT PRENDRE", icone = "cadeau", style = "vert", taille = 19, tailleIcone = 38, marge = 6, rayon = 17, relief = 7, pos = D(1, -218, 0, 10), ancre = V2(1, 0), dim = D2(212, 70), action = function()
		Sons.jouer("ui_recompense")
		Reseau.Demande:FireServer("pass")
	end })
	local premium = Kit.bouton(tete, { nom = "Premium", texte = "PREMIUM", icone = "couronne", style = "or_", taille = 20, tailleIcone = 44, marge = 6, rayon = 17, relief = 7, pos = D(1, 0, 0, 10), ancre = V2(1, 0), dim = D2(208, 70), action = function()
		Achats.robux("pass_" .. s.numero, s.produit)
	end })
	Kit.reflet(premium.plaque, 3.4, 17)

	-- La frise : la ligne gratuite en haut, les niveaux au milieu, la ligne premium en bas.
	local cadre = Kit.carte(parent, D2(0, 102), D(1, -262, 1, -106), C.Fond, { rayon = 22, contour = 4, props = { Name = "Frise", ClipsDescendants = true } })
	local LIGNES = { { "GRATUIT", C.Bleu, "cadeau" }, { "PREMIUM", C.OrSombre, "couronne" } } :: { { any } }
	for i, x in LIGNES do -- les noms des deux lignes, à gauche
		local e = Kit.fond(cadre, D(0, 6, (i - 1) * 0.5, if i == 1 then 6 else 22), D(0, 46, 0.5, -28), x[2], 0, { Name = x[1], ZIndex = 3 })
		Kit.coins(e, 14)
		Kit.bord(e, C.Contour, 3, 0)
		Kit.texte(e, x[1], 21, { x = "c", pos = UDim2.fromScale(0.5, 0.5), ancre = V2(0.5, 0.5), dim = D2(150, 26) }).Rotation = -90
	end
	local LARGEUR = 112
	local z = Kit.defile(cadre, D2(58, 4), D(1, -64, 1, -8), "x")
	-- Le rail, avec la partie déjà faite en or.
	local rail = Kit.fond(z, D(0, 0, 0.5, 0), D2(P.niveaux * LARGEUR, 16), C.Contour, 0.2, { Name = "Rail", AnchorPoint = V2(0, 0.5) })
	Kit.coins(rail, 8)
	local plein = Kit.fond(rail, D2(2, 3), D(0, 0, 1, -6), C.Or, 0, { Name = "Plein" })
	Kit.coins(plein, 5)
	-- « Tu es ici » : une bande claire sur toute la colonne du niveau actuel.
	local ici = Kit.fond(z, D2(0, 0), D(0, LARGEUR, 1, -10), C.OrClair, 0.62, { Name = "Ici", ZIndex = 0 })
	Kit.coins(ici, 18)
	Kit.bord(ici, C.Or, 3, 0.1)

	-- À droite : le lot du dernier niveau.
	local grand = Kit.carte(parent, D(1, 0, 0, 102), D(0, 248, 1, -106), C.Violet, { rayon = 22, contour = 4, props = { AnchorPoint = V2(1, 0), Name = "Grand", ClipsDescendants = true } })
	local dernier = liste[#liste][2].objet -- rien pour l'instant : la place attend un skin
	local od = if dernier then Butin.Objets[dernier] else nil
	if od then
		grand.BackgroundColor3 = Butin.Couleurs[od.rarete]
	end
	Kit.rayons(grand, 420, C.OrClair, 0.55, UDim2.fromScale(0.5, 0.45))
	Kit.motif(grand, 0.9, nil, 22)
	local vue = Apercu.creer(grand, D2(0, 44), D(1, 0, 1, -130))
	if not od then
		Kit.flotter(Kit.icone(grand, "cadeau", 150, nil, nil, UDim2.fromScale(0.5, 0.48), V2(0.5, 0.5)))
	end
	Kit.texte(grand, "NIVEAU " .. P.niveaux, 25, { x = "c", couleur = C.OrClair, pos = D2(0, 10), dim = D(1, 0, 0, 32), z = 3 })
	Kit.texte(grand, if od then od.nom else "BIENTÔT", 25, { x = "c", pos = D(0, 6, 1, -76), dim = D(1, -12, 0, 32), coupe = true, z = 3 })
	Kit.texte(grand, if od then `Skin {Noms.Raretes[od.rarete]} du premium` else "Un skin arrive ici.", 17, { x = "c", couleur = C.TexteDoux, pos = D(0, 6, 1, -42), dim = D(1, -12, 0, 24), z = 3 })

	local cases: { { any } } = {}
	local p: any = nil
	local function peindre()
		p = Contexte.profil
		if not p then
			return
		end
		local n = Passe.niveau(p)
		local a = p.premiums[tostring(s.numero)] == true
		local part = if n >= P.niveaux then 1 else p.pass.xp % P.xp / P.xp
		niveau.Text = tostring(n)
		barre.mettre(part)
		xp.Text = if n >= P.niveaux then "PASS TERMINÉ" else `{Kit.nombre(p.pass.xp % P.xp)} / {P.xp} XP`
		plein.Size = D(0, (n - 0.5 + (if n >= P.niveaux then 0.5 else part)) * LARGEUR, 1, -6)
		ici.Position = D2((n - 1) * LARGEUR, 4)
		premium.activer(not a)
		if a then
			premium.nommer("PREMIUM ACTIF")
		else
			Achats.prix(s.produit, s.robux, function(r: number)
				premium.nommer(Kit.nombre(r) .. " ROBUX")
			end)
		end
		tout.activer(Passe.aPrendre(p) > 0)
		for i, c in cases do
			local cle = tostring(i)
			c[1](if p.pass.gratuits[cle] then "pris" elseif i <= n then "prendre" else "verrou")
			c[2](if p.pass.premiums[cle] then "pris" elseif i <= n and a then "prendre" elseif i <= n then "ferme" else "verrou")
			c[3].BackgroundColor3 = if i == n then C.Rouge elseif i < n then C.Or else C.Creux
			c[3].Size = if i == n then D2(52, 52) else D2(40, 40)
			c[4].TextSize = if i == n then 26 else 20
		end
	end
	-- Les 50 colonnes arrivent par petits groupes : la page s'ouvre sans à-coup.
	task.spawn(function()
		for i, x in liste do
			local col = Kit.cadre(z, D2((i - 1) * LARGEUR, 0), D(0, LARGEUR, 1, 0), { Name = "Niveau" .. i })
			local haut = Kit.cadre(col, D2(8, 10), D(1, -16, 0.5, -42))
			local bas = Kit.cadre(col, D(0, 8, 0.5, 30), D(1, -16, 0.5, -46))
			local rond = Kit.fond(col, UDim2.fromScale(0.5, 0.5), D2(40, 40), C.Creux, 0, { AnchorPoint = V2(0.5, 0.5), ZIndex = 5, Name = "Rond" })
			Kit.coins(rond, 30)
			Kit.bord(rond, C.Contour, 3.4, 0)
			local t = Kit.texte(rond, tostring(i), 20, { x = "c", dim = UDim2.fromScale(1, 1) })
			local function prendre(ligne: boolean): () -> ()
				return function()
					local q = Contexte.profil
					if q and i <= Passe.niveau(q) and (not ligne or q.premiums[tostring(s.numero)]) and not q.pass[if ligne then "premiums" else "gratuits"][tostring(i)] then
						Sons.jouer("ui_recompense")
						Reseau.Demande:FireServer("pass", i, ligne)
					end
				end
			end
			cases[i] = { case(haut, x[1], false, prendre(false)) :: any, case(bas, x[2], true, prendre(true)), rond, t }
			if i % 5 == 0 then
				peindre()
				task.wait()
			end
		end
	end)
	Contexte.sur("profil", peindre)
	Contexte.sur("image", function(dt: number)
		if Contexte.ecran == "menu" and Contexte.pageOuverte == "passe" then
			vue.avancer(dt)
		end
	end)
	Kit.selonEcran(function()
		local c = Kit.compact
		grand.Visible = not c
		local h = if c then 78 else 102
		tete.Size = D(1, 0, 0, h - 10)
		tout.o.Size, premium.o.Size = D2(212, if c then 58 else 70), D2(208, if c then 58 else 70)
		tout.o.Position, premium.o.Position = D(1, -218, 0, if c then 4 else 10), D(1, 0, 0, if c then 4 else 10)
		nom.TextSize, nom.Position = if c then 21 else 27, D2(104, if c then -2 else 4)
		reste.Position = D(1, -446, 0, if c then 0 else 8)
		barre.o.Position, barre.o.Size = D2(72, if c then 32 else 44), D(1, -72 - 446, 0, if c then 32 else 38)
		medaille.Size = D2(92, if c then 74 else 92)
		cadre.Position, cadre.Size = D2(0, h), D(1, if c then 0 else -262, 1, -h - 4)
	end)
	peindre()
	return {
		ouvrir = function()
			reste.Text = "Fin dans " .. Passe.reste(Butin.temps(s.fin) - os.time())
			vue.montrer(dernier)
			if p then -- la frise s'ouvre sur le niveau du joueur
				z.CanvasPosition = V2(math.max(0, (Passe.niveau(p) - 3) * LARGEUR * Kit.e), 0)
			end
			peindre()
		end,
		fermer = function()
			vue.montrer(nil)
		end,
		premier = function(): GuiObject?
			return if p and Passe.aPrendre(p) > 0 then tout.o else premium.o
		end,
	}
end

return Passe

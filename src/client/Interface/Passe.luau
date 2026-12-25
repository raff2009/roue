--!strict
-- Le pass de combat : 50 niveaux, une ligne gratuite en haut, une ligne premium en bas,
-- et le skin mythique du dernier niveau montré en grand.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Noms = require(Vertige.Config.Noms)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Apercu = require(script.Parent.Apercu)
local Vignettes = require(script.Parent.Vignettes)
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

-- La case d'une récompense : verrouillée, à récupérer, ou récupérée.
local function case(parent: Instance, q: any, premium: boolean, prendre: () -> ()): (string) -> ()
	local o = q.objet and Butin.Objets[q.objet]
	local vide = not o and not q.c and not q.o -- place gardée pour un prochain skin
	local couleur: Color3 = if o then Butin.Couleurs[o.rarete] elseif vide then C.TexteDoux elseif q.c then C.Cristal else C.Or
	local b = Kit.bouton(parent, { nom = if premium then "Premium" else "Gratuit", style = "metal", rayon = 7, dim = UDim2.fromScale(1, 1), grossir = 1.05, action = prendre })
	local f = Kit.fond(b.o, D2(3, 3), D(1, -6, 1, -6), couleur, 0, { Name = "Fond" })
	Kit.coins(f, 5)
	Kit.degrade(f, 90, ColorSequence.new(if premium then Color3.new(0.2, 0.18, 0.16) else Color3.new(0.17, 0.17, 0.18), if premium then Color3.new(0.62, 0.58, 0.5) else Color3.new(0.42, 0.42, 0.43)))
	local bord = Kit.bord(f, couleur, 1.4, 0.3)
	if o then
		local v = Vignettes.objet(b.o, q.objet, D2(4, 3), D(1, -8, 1, -24))
		v.ZIndex = 2
	else
		Kit.icone(b.o, if vide then "cadenas" elseif q.c then "cristal" else "or_", 44, couleur, 2.4, D(0.5, 0, 0.5, -11), V2(0.5, 0.5)).ZIndex = 2
	end
	Kit.texte(b.o, if o then o.nom elseif vide then "Bientôt" else Kit.nombre(q.c or q.o), if o or vide then 11 else 17, { titre = true, x = "c", pos = D(0, 4, 1, -25), dim = D(1, -8, 0, 21), coupe = true, contour = 0.5 }).ZIndex = 3
	local voile = Kit.fond(b.o, D2(3, 3), D(1, -6, 1, -6), C.Noir, 0.42, { ZIndex = 4, Name = "Voile" })
	Kit.coins(voile, 5)
	local cadenas = Kit.icone(voile, "cadenas", 22, C.TexteDoux, 1.8, D(1, -5, 0, 5), V2(1, 0))
	local fait = Kit.icone(voile, "valide", 40, C.VertClair, 3.4, UDim2.fromScale(0.5, 0.45), V2(0.5, 0.5))
	local lueur = Kit.cadre(b.o, D2(-1, -1), D(1, 2, 1, 2), { Name = "Lueur" })
	Kit.coins(lueur, 8)
	local halo = Kit.bord(lueur, C.OrClair, 3, 1)
	local avant = ""
	return function(etat: string)
		if etat == avant then
			return
		end
		avant = etat
		voile.Visible = etat ~= "prendre"
		voile.BackgroundTransparency = if etat == "pris" then 0.35 else 0.5
		cadenas.Visible, fait.Visible = etat == "verrou", etat == "pris"
		halo.Transparency = if etat == "prendre" then 0.1 else 1
		bord.Transparency = if etat == "prendre" then 0 else 0.4
		b.activer(etat == "prendre")
	end
end

function Passe.construire(parent: Frame): any
	local s = Butin.saison(os.time())
	if not s then
		local f = Kit.cadre(parent, UDim2.fromScale(0.5, 0.46), D2(460, 150), { AnchorPoint = V2(0.5, 0.5) })
		Kit.icone(f, "passe", 74, C.Or, 3.4, D(0.5, 0, 0, 0), V2(0.5, 0))
		Kit.texte(f, "La prochaine saison arrive bientôt.", 22, { titre = true, x = "c", pos = D2(0, 96) })
		return {}
	end
	local liste = P.recompenses[s.recompenses]
	-- En haut : la saison, le niveau, le temps restant et les deux boutons.
	local tete = Kit.cadre(parent, nil, D(1, 0, 0, 74), { Name = "Tete" })
	Kit.texte(tete, s.nom, 26, { titre = true, couleur = C.OrClair, pos = D2(2, 0), dim = D2(330, 32), coupe = true })
	local reste = Kit.texte(tete, "", 15, { couleur = C.TexteDoux, pos = D2(2, 33), dim = D2(330, 20) })
	local medaille = Kit.fond(tete, D2(340, 6), D2(62, 62), C.OrSombre, 0, { Name = "Niveau" })
	Kit.coins(medaille, 31)
	Kit.bord(medaille, C.Or, 2.4, 0)
	Kit.degrade(medaille, 60, ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.45, 0.4, 0.36)))
	local niveau = Kit.texte(medaille, "1", 28, { titre = true, x = "c", dim = UDim2.fromScale(1, 1) })
	local barre = Kit.barre(tete, D2(416, 28), D(1, -416 - 384, 0, 18), C.Or, { rayon = 6 })
	local xp = Kit.texte(tete, "", 14, { titre = true, pos = D2(418, 6), dim = D(1, -416 - 384, 0, 20) })
	local suivant = Kit.texte(tete, "", 13, { couleur = C.TexteDoux, pos = D2(418, 48), dim = D(1, -416 - 384, 0, 18), coupe = true })
	local tout = Kit.bouton(tete, { nom = "ToutRecuperer", texte = "TOUT RÉCUPÉRER", style = "vert", taille = 16, marge = 4, pos = D(1, -186, 0, 12), ancre = V2(1, 0), dim = D2(176, 50), action = function()
		Reseau.Demande:FireServer("pass")
	end })
	local premium = Kit.bouton(tete, { nom = "Premium", texte = "PREMIUM", icone = "robux", style = "rouge", taille = 18, marge = 4, pos = D(1, 0, 0, 12), ancre = V2(1, 0), dim = D2(176, 50), action = function()
		Achats.robux("pass_" .. s.numero, s.produit)
	end })
	-- À droite : le dernier lot.
	local grand = Kit.fond(parent, D(1, 0, 0, 84), D(0, 236, 1, -84), C.RougeSombre, 0.35, { AnchorPoint = V2(1, 0), Name = "Grand", ClipsDescendants = true })
	Kit.coins(grand, 8)
	local dernier = liste[#liste][2].objet -- rien pour l'instant : la place attend un skin
	local od = if dernier then Butin.Objets[dernier] else nil
	local teinte: Color3 = if od then Butin.Couleurs[od.rarete] else C.OrClair
	Kit.bord(grand, teinte, 2, 0.1)
	Kit.degrade(grand, 90, ColorSequence.new(Color3.new(0.4, 0.4, 0.4), Color3.new(1, 0.9, 0.8)))
	local vue = Apercu.creer(grand, D2(0, 26), D(1, 0, 1, -104))
	Kit.texte(grand, "NIVEAU " .. P.niveaux, 16, { titre = true, x = "c", couleur = C.OrClair, pos = D2(0, 6), dim = D(1, 0, 0, 22) })
	Kit.texte(grand, if od then od.nom else "Bientôt", 21, { titre = true, x = "c", pos = D(0, 6, 1, -72), dim = D(1, -12, 0, 28), coupe = true })
	Kit.texte(grand, if od then `Skin {Noms.Raretes[od.rarete]} du pass premium` else "Un skin arrive ici", 14, { x = "c", couleur = teinte, pos = D(0, 6, 1, -42), dim = D(1, -12, 0, 20) })

	-- La frise
	local cadre = Kit.fond(parent, D2(0, 84), D(1, -250, 1, -84), C.Noir, 0.45, { Name = "Frise", ClipsDescendants = true })
	Kit.coins(cadre, 8)
	Kit.bord(cadre, C.Bord, 1.4, 0.2)
	for i, t in { "GRATUIT", "PREMIUM" } do -- étiquettes à gauche
		local e = Kit.fond(cadre, D(0, 0, (i - 1) * 0.5, if i == 1 then 0 else 18), D(0, 34, 0.5, -18), if i == 1 then C.Cuir else C.OrSombre, 0, { Name = t })
		Kit.matiere(e, "cuir", 0.55, nil, nil, 128)
		local l = Kit.texte(e, t, 16, { titre = true, x = "c", pos = UDim2.fromScale(0.5, 0.5), ancre = V2(0.5, 0.5), dim = D2(130, 24) })
		l.Rotation = -90
	end
	local z = Kit.defile(cadre, D2(38, 0), D(1, -40, 1, 0), "x")
	local LARGEUR = 98
	local jauge = Kit.fond(z, D(0, 0, 0.5, -3), D2(P.niveaux * LARGEUR, 6), C.FondClair, 0, { Name = "Rail" })
	Kit.coins(jauge, 3)
	local plein = Kit.fond(jauge, nil, D(0, 0, 1, 0), C.Or, 0)
	Kit.coins(plein, 3)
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
		suivant.Text = if a then "Premium actif : les deux lignes sont à toi." else "Le premium ouvre la ligne du bas, même pour les niveaux déjà passés."
		plein.Size = D(0, (n - 0.5 + (if n >= P.niveaux then 0.5 else part)) * LARGEUR, 1, 0)
		premium.activer(not a)
		if a then
			premium.nommer("PREMIUM ACTIF")
		else
			Achats.prix(s.produit, s.robux, function(r: number)
				premium.nommer("PREMIUM " .. Kit.nombre(r))
			end)
		end
		local k = Passe.aPrendre(p)
		tout.activer(k > 0)
		for i, c in cases do
			local cle = tostring(i)
			c[1](if p.pass.gratuits[cle] then "pris" elseif i <= n then "prendre" else "verrou")
			c[2](if p.pass.premiums[cle] then "pris" elseif i <= n and a then "prendre" else "verrou")
			c[3].BackgroundColor3 = if i <= n then C.Or else C.FondClair
			c[4].TextColor3 = if i <= n then C.Encre else C.TexteDoux
		end
	end
	-- Les 50 colonnes arrivent par petits groupes : la page s'ouvre sans à-coup.
	task.spawn(function()
		for i, x in liste do
			local col = Kit.cadre(z, D2((i - 1) * LARGEUR, 0), D(0, LARGEUR, 1, 0), { Name = "Niveau" .. i })
			local haut = Kit.cadre(col, D2(5, 8), D(1, -10, 0.5, -30))
			local bas = Kit.cadre(col, D(0, 5, 0.5, 22), D(1, -10, 0.5, -34))
			local rond = Kit.fond(col, UDim2.fromScale(0.5, 0.5), D2(30, 30), C.FondClair, 0, { AnchorPoint = V2(0.5, 0.5), ZIndex = 3, Name = "Rond" })
			Kit.coins(rond, 15)
			Kit.bord(rond, C.Bord, 1.6, 0)
			local t = Kit.texte(rond, tostring(i), 15, { titre = true, x = "c", dim = UDim2.fromScale(1, 1) })
			cases[i] = {
				case(haut, x[1], false, function()
					Sons.jouer("ui_recompense")
					Reseau.Demande:FireServer("pass", i, false)
				end) :: any,
				case(bas, x[2], true, function()
					Sons.jouer("ui_recompense")
					Reseau.Demande:FireServer("pass", i, true)
				end), rond, t,
			}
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
		grand.Visible = not c or Kit.large > 1000
		cadre.Size = D(1, if grand.Visible then -250 else 0, 1, -84)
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
		premier = function()
			return if p and Passe.aPrendre(p) > 0 then tout.o else premium.o
		end,
	}
end

return Passe

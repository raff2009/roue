--!strict
-- TOUT CE QUI SE GAGNE ET S'ACHÈTE est dans ce fichier : objets, prix, potions, packs en Robux, pass de combat, quêtes.
-- LES PRIX SONT PROVISOIRES : change les nombres comme tu veux.
-- LES NUMÉROS DE PRODUITS (« produit = 0 ») sont à remplir avec ceux que tu crées sur le site Roblox. 0 = pas encore créé.
local rgb = Color3.fromRGB
local Skins = require(script.Parent.Skins)
local C = {}

C.Raretes = { "commun", "rare", "epique", "legendaire", "mythique" } -- de la plus simple à la plus rare
C.Couleurs = {
	commun = rgb(150, 166, 196), -- gris clair
	rare = rgb(46, 155, 255), -- bleu vif
	epique = rgb(168, 85, 255), -- violet vif
	legendaire = rgb(255, 176, 28), -- or
	mythique = rgb(255, 51, 85), -- rouge vif
} :: { [string]: Color3 }

-- OBJETS. type : lames, reservoir, bobine (matériel : petit bonus, à gagner en jouant, jamais en vente) et potion.
-- LES SKINS SONT DANS Config/Skins : ils s'ajoutent tout seuls à cette liste, avec le type skin_titan, skin_lames, skin_equipement ou skin_sac.
-- or_ (pièces) ou cristaux : prix.
C.Objets = {
	-- Équipement qui donne un petit bonus
	lames_fer = { nom = "Lames de fer", type = "lames", rarete = "commun", effet = 0.05, texte = "Le modèle réglementaire. Simple et solide." }, -- +5 % de solidité
	reservoir_fonte = { nom = "Réservoir de fonte", type = "reservoir", rarete = "commun", effet = 0.04, texte = "Lourd, mais il ne fuit jamais." }, -- +4 % de gaz
	bobine_chanvre = { nom = "Bobine de chanvre", type = "bobine", rarete = "commun", effet = 0.02, texte = "Une corde de réserve, un peu plus longue." }, -- +2 % de portée
	lames_bleuies = { nom = "Lames bleuies", type = "lames", rarete = "rare", effet = 0.12, texte = "Un acier bleui au feu, qui s'use moins vite." }, -- +12 % de solidité
	reservoir_laiton = { nom = "Réservoir de laiton", type = "reservoir", rarete = "rare", effet = 0.08, texte = "Ses joints de cuivre gardent mieux la pression." }, -- +8 % de gaz
	bobine_acier = { nom = "Bobine d'acier", type = "bobine", rarete = "rare", effet = 0.04, texte = "Un câble tressé plus fin, donc plus long." }, -- +4 % de portée
	lames_trempees = { nom = "Lames trempées", type = "lames", rarete = "epique", effet = 0.20, texte = "Trempées trois fois. Elles chantent en coupant." }, -- +20 % de solidité
	reservoir_double = { nom = "Réservoir jumelé", type = "reservoir", rarete = "epique", effet = 0.13, texte = "Deux chambres au lieu d'une." }, -- +13 % de gaz
	lames_vigie = { nom = "Lames de la Vigie", type = "lames", rarete = "legendaire", effet = 0.32, texte = "Forgées pour ceux qui veillent en haut du mur." }, -- +32 % de solidité
	reservoir_souffle = { nom = "Réservoir Grand Souffle", type = "reservoir", rarete = "legendaire", effet = 0.20, texte = "Assez de gaz pour traverser la ville." }, -- +20 % de gaz
	bobine_fine = { nom = "Bobine de fil d'acier fin", type = "bobine", rarete = "legendaire", effet = 0.08, texte = "Le fil le plus long jamais tiré." }, -- +8 % de portée
	lames_vertige = { nom = "Lames du Vertige", type = "lames", rarete = "mythique", effet = 0.45, texte = "Personne ne sait qui les a forgées." }, -- +45 % de solidité

	-- Potions. effet : "xp" ou "or_". minutes : durée. Deux potions pareilles additionnent leur durée.
	potion_xp_15 = { nom = "Potion d'expérience", type = "potion", rarete = "commun", gain = "xp", minutes = 15, or_ = 300, texte = "XP doublée pendant 15 minutes de jeu.", couleur = rgb(96, 190, 236) },
	potion_xp_30 = { nom = "Grande potion d'expérience", type = "potion", rarete = "rare", gain = "xp", minutes = 30, or_ = 550, texte = "XP doublée pendant 30 minutes de jeu.", couleur = rgb(96, 190, 236) },
	potion_xp_60 = { nom = "Flacon d'expérience", type = "potion", rarete = "epique", gain = "xp", minutes = 60, cristaux = 45, texte = "XP doublée pendant 1 heure de jeu.", couleur = rgb(96, 190, 236) },
	potion_or_15 = { nom = "Potion de pièces", type = "potion", rarete = "commun", gain = "or_", minutes = 15, or_ = 300, texte = "Pièces doublées pendant 15 minutes de jeu.", couleur = rgb(240, 190, 84) },
	potion_or_30 = { nom = "Grande potion de pièces", type = "potion", rarete = "rare", gain = "or_", minutes = 30, or_ = 550, texte = "Pièces doublées pendant 30 minutes de jeu.", couleur = rgb(240, 190, 84) },
	potion_or_60 = { nom = "Flacon de pièces", type = "potion", rarete = "epique", gain = "or_", minutes = 60, cristaux = 45, texte = "Pièces doublées pendant 1 heure de jeu.", couleur = rgb(240, 190, 84) },
} :: { [string]: any }

-- Les quatre catégories de skins, dans l'ordre de l'inventaire.
C.CategoriesSkins = { "titan", "lames", "equipement", "sac" }
for _, s in Skins do
	s.type, s.skin = "skin_" .. s.categorie, true
	C.Objets[s.id] = s
end

C.PrixDoublon = { commun = 20, rare = 60, epique = 180, legendaire = 500, mythique = 1500 } :: { [string]: number } -- pièces données pour un objet déjà possédé (missions, raids, pass)
C.MultiplicateurPotion = 2 -- une potion active multiplie par 2
C.PotionMax = 24 -- heures de potion au plus en réserve active

-- PACKS EN ROBUX. or_ (pièces) ou cristaux : ce que le joueur reçoit. robux : le prix proposé, affiché tant que le produit n'est pas créé.
-- produit : le numéro du produit créé sur le site Roblox (les étapes sont dans docs/GUIDE.md). 0 = pas encore créé.
C.Packs = {
	{ id = "cristaux_10", nom = "10 cristaux", cristaux = 10, robux = 5, produit = 0 },
	{ id = "cristaux_100", nom = "100 cristaux", cristaux = 100, robux = 39, produit = 0 },
	{ id = "cristaux_500", nom = "500 cristaux", cristaux = 500, robux = 169, produit = 0 },
	{ id = "cristaux_1000", nom = "1 000 cristaux", cristaux = 1000, robux = 299, produit = 0 },
	{ id = "cristaux_2500", nom = "2 500 cristaux", cristaux = 2500, robux = 699, produit = 0 },
	{ id = "cristaux_5000", nom = "5 000 cristaux", cristaux = 5000, robux = 1299, produit = 0 },
	{ id = "cristaux_10000", nom = "10 000 cristaux", cristaux = 10000, robux = 2399, produit = 0 },
	{ id = "or_10", nom = "10 pièces", or_ = 10, robux = 5, produit = 0 },
	{ id = "or_100", nom = "100 pièces", or_ = 100, robux = 9, produit = 0 },
	{ id = "or_500", nom = "500 pièces", or_ = 500, robux = 25, produit = 0 },
	{ id = "or_1000", nom = "1 000 pièces", or_ = 1000, robux = 45, produit = 0 },
	{ id = "or_2500", nom = "2 500 pièces", or_ = 2500, robux = 99, produit = 0 },
	{ id = "or_5000", nom = "5 000 pièces", or_ = 5000, robux = 179, produit = 0 },
	{ id = "or_10000", nom = "10 000 pièces", or_ = 10000, robux = 329, produit = 0 },
} :: { any }
C.AchatsTestDansStudio = true -- dans Studio, un produit qui n'existe pas encore est offert, pour essayer

-- À LA UNE : une étiquette rouge sur la carte. pack = un pack, objet = une potion.
-- remise : 0.2 = 20 % moins cher (pour les objets payés en pièces ou en cristaux). Exemple : { objet = "potion_xp_30", remise = 0.2 }
C.ALaUne = {
	{ pack = "cristaux_1000" }, -- étiquette « POPULAIRE » sur ce pack
	{ pack = "or_5000" }, -- et sur celui-ci
} :: { any }

-- OFFRES DU JOUR : des skins vendus directement, sans tirage. Les mêmes pour tout le monde, elles changent chaque jour à minuit (heure de Londres).
-- Le prix vient de Config/Coffres (PrixDirect).
C.Offres = {
	Places = { "titan", "lames", "lames", "lames", "equipement", "equipement" }, -- une offre par place : la catégorie du skin
	remise = 0.3, -- la première offre est à -30 %
}

-- CADEAU DU JOUR : gratuit, un par jour. Après le dernier, on revient au premier. Un jour manqué ne fait rien perdre.
-- o = pièces, c = cristaux, objet = une potion.
C.Cadeaux = {
	{ o = 200 }, -- premier cadeau : 200 pièces
	{ objet = "potion_xp_15" }, -- deuxième : une potion d'expérience
	{ c = 15 }, -- troisième : 15 cristaux
	{ o = 500 }, -- quatrième : 500 pièces
	{ objet = "potion_or_30" }, -- cinquième : une grande potion de pièces
	{ c = 30 }, -- sixième : 30 cristaux
	{ c = 100 }, -- septième, le gros : 100 cristaux
} :: { any }

-- PASS DE COMBAT. Une saison = une ligne. Le Premium s'achète pour UNE saison : crée un nouveau produit à chaque saison.
-- Dates : année, mois, jour (heure de Londres).
C.Saisons = {
	{ numero = 1, nom = "Saison des Braises", debut = { 2026, 12, 1 }, fin = { 2027, 4, 1 }, robux = 449, produit = 0, recompenses = "braises" },
	{ numero = 2, nom = "Saison des Lames", debut = { 2027, 4, 1 }, fin = { 2027, 8, 1 }, robux = 449, produit = 0, recompenses = "braises" },
	{ numero = 3, nom = "Saison des Murs", debut = { 2027, 8, 1 }, fin = { 2027, 12, 1 }, robux = 449, produit = 0, recompenses = "braises" },
} :: { any }
-- Une ligne par niveau : { gratuit, premium }. o = pièces, c = cristaux, objet = un objet du catalogue ou un skin de Config/Skins.
-- { } = case vide : la place est gardée pour tes prochains skins. Écris { objet = "nom_du_skin" } dedans quand tu en as un.
type Lot = { o: number?, c: number?, objet: string? }
local BRAISES: { { Lot } } = {
	{ { o = 100 }, { o = 200 } }, { { o = 100 }, { c = 10 } }, { { c = 5 }, { o = 250 } }, { { o = 120 }, { objet = "potion_xp_15" } }, { { c = 10 }, {} },
	{ { o = 120 }, { o = 300 } }, { { o = 120 }, { c = 15 } }, { { c = 5 }, { o = 300 } }, { { o = 150 }, { objet = "potion_or_15" } }, { { c = 15 }, { c = 40 } },
	{ { o = 150 }, { o = 350 } }, { { o = 150 }, { c = 15 } }, { { c = 5 }, { o = 350 } }, { { o = 150 }, { objet = "potion_xp_30" } }, { { c = 15 }, {} },
	{ { o = 180 }, { o = 400 } }, { { o = 180 }, { c = 20 } }, { { c = 10 }, { o = 400 } }, { { o = 180 }, { objet = "potion_or_30" } }, { { c = 20 }, { c = 60 } },
	{ { o = 200 }, { o = 450 } }, { { o = 200 }, { c = 20 } }, { { c = 10 }, { o = 450 } }, { { o = 200 }, { objet = "potion_xp_30" } }, { { c = 25 }, {} },
	{ { o = 220 }, { o = 500 } }, { { o = 220 }, { c = 25 } }, { { c = 10 }, { o = 500 } }, { { o = 220 }, { objet = "potion_or_30" } }, { { c = 25 }, { c = 70 } },
	{ { o = 250 }, { o = 550 } }, { { o = 250 }, { c = 25 } }, { { c = 10 }, { o = 550 } }, { { o = 250 }, { objet = "potion_xp_60" } }, { { c = 30 }, {} },
	{ { o = 280 }, { o = 600 } }, { { o = 280 }, { c = 30 } }, { { c = 15 }, { o = 600 } }, { { o = 280 }, { objet = "potion_or_60" } }, { { c = 30 }, { c = 80 } },
	{ { o = 300 }, { o = 700 } }, { { o = 300 }, { c = 30 } }, { { c = 15 }, { o = 700 } }, { { o = 300 }, { objet = "potion_xp_60" } }, { { c = 40 }, { c = 100 } },
	{ { o = 350 }, { o = 800 } }, { { o = 350 }, { c = 40 } }, { { c = 20 }, { o = 1000 } }, { { o = 400 }, { objet = "potion_or_60" } }, { { c = 80 }, {} },
}
C.Pass = {
	niveaux = 50, -- niveaux par saison
	xp = 320, -- XP pour passer un niveau du pass
	-- Les listes de récompenses. Pour une nouvelle saison, copie BRAISES sous un autre nom et ajoute-la ici.
	recompenses = {
		braises = BRAISES,
	} :: { [string]: any },
}

-- QUÊTES. compte : titans, aides, missions, raids, missionsB, missionsA, sansChute, transformations, etoiles, degats.
C.Quetes = {
	ParJour = 3, -- quêtes du jour
	ParSemaine = 3, -- quêtes de la semaine
	Jour = {
		{ id = "j_titans", texte = "Abats {n} titans", compte = "titans", but = 12, or_ = 120, xp = 80 },
		{ id = "j_missions", texte = "Réussis {n} missions", compte = "missions", but = 2, or_ = 150, xp = 100 },
		{ id = "j_aides", texte = "Aide {n} fois à abattre un titan", compte = "aides", but = 5, or_ = 100, xp = 70 },
		{ id = "j_chute", texte = "Réussis {n} mission sans tomber", compte = "sansChute", but = 1, or_ = 150, xp = 100 },
		{ id = "j_etoiles", texte = "Gagne {n} étoiles", compte = "etoiles", but = 5, or_ = 140, xp = 90 },
		{ id = "j_forme", texte = "Transforme-toi {n} fois en titan", compte = "transformations", but = 2, or_ = 120, xp = 80 },
		{ id = "j_rangB", texte = "Réussis {n} mission de rang B ou plus", compte = "missionsB", but = 1, or_ = 180, xp = 120 },
		{ id = "j_raid", texte = "Gagne {n} raid", compte = "raids", but = 1, or_ = 200, xp = 130 },
	} :: { any },
	Semaine = {
		{ id = "s_titans", texte = "Abats {n} titans", compte = "titans", but = 90, or_ = 500, xp = 350, cristaux = 20 },
		{ id = "s_missions", texte = "Réussis {n} missions", compte = "missions", but = 12, or_ = 600, xp = 400, cristaux = 25 },
		{ id = "s_raids", texte = "Gagne {n} raids", compte = "raids", but = 4, or_ = 700, xp = 400, cristaux = 30 },
		{ id = "s_etoiles", texte = "Gagne {n} étoiles", compte = "etoiles", but = 24, or_ = 600, xp = 400, cristaux = 25 },
		{ id = "s_chute", texte = "Réussis {n} missions sans tomber", compte = "sansChute", but = 5, or_ = 600, xp = 400, cristaux = 25 },
	} :: { any },
}

-------------------------------------------------------------- Petites aides (ne rien changer en dessous)
-- Le skin que porte ce titan : celui qui lui est réservé, sinon le skin porté par tous.
function C.skinTitan(equipe: { [string]: string }, titan: string): string?
	for _, id in { equipe["skin_" .. titan] or "", equipe.skin_titan or "" } do
		local o = C.Objets[id]
		if o and (o.titan == nil or o.titan == titan) then -- un skin réservé à un titan ne va jamais sur un autre
			return id
		end
	end
	return nil
end
-- La place où un objet s'équipe : un seul skin par catégorie, une seule paire de lames…
function C.place(id: string): string
	local o = C.Objets[id]
	return if o.titan then "skin_" .. o.titan else o.type
end
-- Prix d'un objet, remise de la une comprise : montant et monnaie ("or_" ou "cristaux"), ou nil s'il n'est pas en vente contre de la monnaie.
function C.prix(id: string): (number?, string?, number)
	local o = C.Objets[id]
	if not o or o.exclusif then
		return nil, nil, 0
	end
	local remise = 0
	for _, x in C.ALaUne do
		if x.objet == id and x.remise then
			remise = x.remise
		end
	end
	local monnaie = if o.or_ then "or_" elseif o.cristaux then "cristaux" else nil
	return if monnaie then math.max(1, math.floor(o[monnaie] * (1 - remise) + 0.5)) else nil, monnaie, remise
end
-- Les offres du moment : { id, remise }, dans l'ordre des places. Le même calcul chez le joueur et sur le serveur.
function C.offres(maintenant: number): { { id: string, remise: number } }
	local jour = math.floor(maintenant / 86400)
	local r, pris = {}, {}
	for i, categorie in C.Offres.Places do
		local liste = {}
		for _, s in Skins do
			if s.categorie == categorie and not s.exclusif and not pris[s.id] then
				table.insert(liste, s.id)
			end
		end
		if #liste > 0 then
			local id = liste[(jour * 5 + i * 7 + jour // #liste) % #liste + 1]
			pris[id] = true
			table.insert(r, { id = id, remise = if i == 1 then C.Offres.remise else 0 })
		end
	end
	return r
end
-- Le cadeau du jour : celui qui attend, et vrai s'il peut être pris maintenant.
function C.cadeau(p: { jour: number, rang: number }, maintenant: number): (number, boolean)
	return p.rang % #C.Cadeaux + 1, math.floor(maintenant / 86400) > p.jour
end
function C.temps(d: { number }): number
	return DateTime.fromUniversalTime(d[1], d[2], d[3]).UnixTimestamp
end
-- La saison en cours, ou nil entre deux saisons.
function C.saison(maintenant: number): any?
	for _, s in C.Saisons do
		if maintenant >= C.temps(s.debut) and maintenant < C.temps(s.fin) then
			return s
		end
	end
	return nil
end
-- Les quêtes du moment : les mêmes pour tout le monde, elles changent chaque jour et chaque semaine à minuit (heure de Londres).
function C.quetes(maintenant: number): ({ any }, number, number)
	local jour = math.floor(maintenant / 86400)
	local semaine = math.floor((jour + 3) / 7) -- la semaine commence le lundi
	local r = {}
	local function choisir(liste: { any }, n: number, graine: number, genre: string)
		local reste: { any } = table.clone(liste)
		local x = graine * 7919 % 104729
		for _ = 1, math.min(n, #reste) do
			x = (x * 1103 + 12345) % 104729
			local q: any = table.clone(table.remove(reste, x % #reste + 1) :: any)
			q.genre = genre
			table.insert(r, q)
		end
	end
	choisir(C.Quetes.Jour, C.Quetes.ParJour, jour, "jour")
	choisir(C.Quetes.Semaine, C.Quetes.ParSemaine, semaine, "semaine")
	return r, jour, semaine
end

return C

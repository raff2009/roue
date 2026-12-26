--!strict
-- LES FAMILLES. On en gagne dans les missions : plus la mission est dure, plus on a de chances d'en avoir une bonne.
-- Les chances sont dans Config/Recompenses (ligne « familles » de chaque rang). Une seule famille est active à la fois.
--
--   nom    : ce que le joueur lit
--   grande : true pour les grandes familles (un vrai avantage), rien pour les petites (un petit coup de pouce)
--   rarete : "commun", "rare", "epique", "legendaire" ou "mythique"
--   bonus  : 0.05 = 5 % de plus. Les bonus possibles :
--            vie (points de vie), gaz (taille du réservoir), lames (solidité), degats (force des lames),
--            pieces (pièces gagnées), xp (expérience gagnée), jauge (la transformation se recharge plus vite)
--   couleur et fond : les deux couleurs du blason.  signe : l'icône posée dessus (voir Config/ThemeMenu)
return {
	Ordre = { "ackerman", "valmorg", "eisenhart", "rochefer", "halvard", "tessier", "kestrel", "brandt", "lorme", "dubosc" }, -- ordre d'affichage

	Liste = {
		-- LES 4 GRANDES
		ackerman = { nom = "Ackerman", grande = true, rarete = "mythique", bonus = { degats = 0.20, gaz = 0.12, vie = 0.10 }, couleur = Color3.fromHex("E8283C"), fond = Color3.fromHex("2A0F1E"), signe = "lames", texte = "Une force que personne n'explique." }, -- la plus forte et la plus rare
		valmorg = { nom = "Valmorg", grande = true, rarete = "legendaire", bonus = { jauge = 0.25, vie = 0.12 }, couleur = Color3.fromHex("FFC928"), fond = Color3.fromHex("5A2A8C"), signe = "eclair", texte = "Le sang des titans coule un peu dans leurs veines." }, -- se transforme plus vite
		eisenhart = { nom = "Eisenhart", grande = true, rarete = "epique", bonus = { lames = 0.20, degats = 0.08 }, couleur = Color3.fromHex("C9D6E8"), fond = Color3.fromHex("2B4C86"), signe = "bouclier", texte = "Leurs forges travaillent pour toute l'armée." }, -- des lames très solides
		rochefer = { nom = "Rochefer", grande = true, rarete = "epique", bonus = { gaz = 0.15, xp = 0.10 }, couleur = Color3.fromHex("35C77F"), fond = Color3.fromHex("0E4F3E"), signe = "bobine", texte = "Ils volaient déjà avant que le mur soit fini." }, -- voler plus longtemps

		-- LES 6 PETITES
		halvard = { nom = "Halvard", rarete = "rare", bonus = { degats = 0.05 }, couleur = Color3.fromHex("FF8A2B"), fond = Color3.fromHex("6B2A12"), signe = "lame", texte = "Des bûcherons au bras solide." }, -- frappe un peu plus fort
		tessier = { nom = "Tessier", rarete = "rare", bonus = { lames = 0.08 }, couleur = Color3.fromHex("4FE3FF"), fond = Color3.fromHex("154A78"), signe = "equipement", texte = "Ils aiguisent chaque lame deux fois." }, -- lames un peu plus solides
		kestrel = { nom = "Kestrel", rarete = "rare", bonus = { gaz = 0.06 }, couleur = Color3.fromHex("B2E0FF"), fond = Color3.fromHex("3B4FA8"), signe = "gaz", texte = "Légers comme des oiseaux." }, -- un peu plus de gaz
		brandt = { nom = "Brandt", rarete = "commun", bonus = { vie = 0.05 }, couleur = Color3.fromHex("FF7A86"), fond = Color3.fromHex("7A1238"), signe = "coeur", texte = "Des gens robustes, rarement malades." }, -- un peu plus de vie
		lorme = { nom = "Lorme", rarete = "commun", bonus = { xp = 0.05 }, couleur = Color3.fromHex("9BE36A"), fond = Color3.fromHex("2C5B2E"), signe = "livre", texte = "Ils apprennent plus vite que les autres." }, -- un peu plus d'expérience
		dubosc = { nom = "Dubosc", rarete = "commun", bonus = { pieces = 0.05 }, couleur = Color3.fromHex("FFE08A"), fond = Color3.fromHex("8A5A12"), signe = "or_", texte = "Des marchands : ils trouvent toujours une pièce." }, -- un peu plus de pièces
	} :: { [string]: any },

	-- Comment chaque bonus s'écrit à l'écran. {n} est remplacé par le pourcentage.
	Bonus = {
		degats = { icone = "lames", texte = "+{n} % de dégâts" }, -- force des lames
		vie = { icone = "coeur", texte = "+{n} % de vie" }, -- points de vie
		gaz = { icone = "gaz", texte = "+{n} % de gaz" }, -- réservoir
		lames = { icone = "lame", texte = "+{n} % de solidité des lames" }, -- usure
		jauge = { icone = "eclair", texte = "Transformation {n} % plus rapide à recharger" }, -- jauge de titan
		xp = { icone = "xp", texte = "+{n} % d'expérience" }, -- fin de mission
		pieces = { icone = "or_", texte = "+{n} % de pièces" }, -- fin de mission
	} :: { [string]: { [string]: string } },
	OrdreBonus = { "degats", "vie", "gaz", "lames", "jauge", "xp", "pieces" }, -- ordre d'affichage des bonus

	Doublon = { commun = 60, rare = 150, epique = 500, legendaire = 1500, mythique = 5000 } :: { [string]: number }, -- pièces données si on a déjà la famille
}

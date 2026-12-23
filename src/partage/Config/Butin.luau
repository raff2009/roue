--!strict
-- Objets gagnés en mission. Les effets restent petits : l'adresse compte plus que l'équipement.
-- type : "lames" (solidité), "reservoir" (gaz), "bobine" (portée), "cape" (couleur seulement)
return {
	Raretes = { "commun", "rare", "epique", "legendaire", "mythique" }, -- de la plus simple à la plus rare
	Couleurs = {
		commun = Color3.fromRGB(168, 172, 180), -- gris acier
		rare = Color3.fromRGB(92, 154, 214), -- bleu
		epique = Color3.fromRGB(168, 112, 214), -- violet
		legendaire = Color3.fromRGB(232, 168, 72), -- or
		mythique = Color3.fromRGB(230, 88, 76), -- rouge braise
	},
	Objets = {
		lames_fer = { nom = "Lames de fer", type = "lames", rarete = "commun", effet = 0.05 }, -- +5 % de solidité
		reservoir_fonte = { nom = "Réservoir de fonte", type = "reservoir", rarete = "commun", effet = 0.04 }, -- +4 % de gaz
		bobine_chanvre = { nom = "Bobine de chanvre", type = "bobine", rarete = "commun", effet = 0.02 }, -- +2 % de portée
		cape_suie = { nom = "Cape de suie", type = "cape", rarete = "commun", couleur = Color3.fromRGB(62, 62, 70) }, -- couleur
		lames_bleuies = { nom = "Lames bleuies", type = "lames", rarete = "rare", effet = 0.12 }, -- +12 % de solidité
		reservoir_laiton = { nom = "Réservoir de laiton", type = "reservoir", rarete = "rare", effet = 0.08 }, -- +8 % de gaz
		bobine_acier = { nom = "Bobine d'acier", type = "bobine", rarete = "rare", effet = 0.04 }, -- +4 % de portée
		cape_canal = { nom = "Cape du canal", type = "cape", rarete = "rare", couleur = Color3.fromRGB(44, 92, 120) }, -- couleur
		lames_trempees = { nom = "Lames trempées", type = "lames", rarete = "epique", effet = 0.20 }, -- +20 % de solidité
		reservoir_double = { nom = "Réservoir jumelé", type = "reservoir", rarete = "epique", effet = 0.13 }, -- +13 % de gaz
		cape_pourpre = { nom = "Cape pourpre", type = "cape", rarete = "epique", couleur = Color3.fromRGB(122, 56, 104) }, -- couleur
		lames_vigie = { nom = "Lames de la Vigie", type = "lames", rarete = "legendaire", effet = 0.32 }, -- +32 % de solidité
		reservoir_souffle = { nom = "Réservoir Grand Souffle", type = "reservoir", rarete = "legendaire", effet = 0.20 }, -- +20 % de gaz
		bobine_fine = { nom = "Bobine de fil d'acier fin", type = "bobine", rarete = "legendaire", effet = 0.08 }, -- +8 % de portée
		cape_doree = { nom = "Cape du couchant", type = "cape", rarete = "legendaire", couleur = Color3.fromRGB(196, 126, 48) }, -- couleur
		lames_vertige = { nom = "Lames du Vertige", type = "lames", rarete = "mythique", effet = 0.45 }, -- +45 % de solidité
		cape_braise = { nom = "Cape de braise", type = "cape", rarete = "mythique", couleur = Color3.fromRGB(176, 44, 36) }, -- couleur
	} :: { [string]: { nom: string, type: string, rarete: string, effet: number?, couleur: Color3? } },
	PrixDoublon = { commun = 20, rare = 60, epique = 180, legendaire = 500, mythique = 1500 }, -- or donné pour un objet déjà possédé
}

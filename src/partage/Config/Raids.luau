--!strict
-- Raids. Un nouveau raid = une ligne ici, une forme dans Config/Formes et un module dans Serveur/Boss.
return {
	Ordre = { "belier", "tisseuse", "fondeur", "carrier", "phare" }, -- ordre d'affichage
	Phases = { 0.70, 0.35 }, -- part de vie où commencent les phases 2 et 3
	Garantie = 12, -- raids gagnés sans sérum avant d'en recevoir un à coup sûr
	CristauxDoublon = 150, -- cristaux donnés si on a déjà le sérum
	Rangs = {
		C = { vie = 1, degats = 0.8, or_ = 180, xp = 90, cristaux = 4, chances = { commun = 55, rare = 34, epique = 9, legendaire = 2, mythique = 0 } }, -- raid facile
		B = { vie = 1.9, degats = 1.1, or_ = 600, xp = 300, cristaux = 14, chances = { commun = 20, rare = 45, epique = 25, legendaire = 9, mythique = 1 } }, -- raid moyen
		A = { vie = 3.2, degats = 1.45, or_ = 2000, xp = 950, cristaux = 55, chances = { commun = 0, rare = 30, epique = 40, legendaire = 24, mythique = 6 } }, -- raid difficile
	},
	Boss = {
		belier = { vie = 1500, taille = 89, map = "hautecorde", vitesse = 15, rarete = "epique", serum = { C = 8, B = 20, A = 45 } }, -- 25 m, chances de sérum en %
		tisseuse = { vie = 1300, taille = 64, map = "piliers", vitesse = 24, rarete = "epique", serum = { C = 8, B = 20, A = 45 } }, -- 18 m
		fondeur = { vie = 1700, taille = 79, map = "hautecorde", vitesse = 10, rarete = "legendaire", serum = { C = 4, B = 12, A = 30 } }, -- 22 m
		carrier = { vie = 1600, taille = 82, map = "tourfendue", vitesse = 12, rarete = "legendaire", serum = { C = 4, B = 12, A = 30 } }, -- 23 m
		phare = { vie = 2100, taille = 214, map = "tourfendue", vitesse = 9, rarete = "mythique", serum = { C = 2, B = 6, A = 18 } }, -- 60 m
	},
}

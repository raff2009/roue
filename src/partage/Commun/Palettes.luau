--!strict
-- Les couleurs du décor. Une maison ou un arbre ne garde que le numéro de sa palette :
-- le serveur colore les volumes simples et chaque joueur colore les détails avec les mêmes tons.
local rgb = Color3.fromRGB
local M = Enum.Material
local P = {}

P.Matieres = {
	bois = M.Wood, accent = M.WoodPlanks, pierre = M.Limestone, toit = M.ClayRoofTiles, vitres = M.Glass, enduit = M.Plaster, feuilles = M.LeafyGrass,
	ardoise = M.Slate, brique = M.Brick, chaume = M.Fabric, eau = M.Glass, metal = M.Metal, planches = M.WoodPlanks, roche = M.Rock, tissu = M.Fabric,
	tronc = M.Wood, feuillage = M.LeafyGrass,
} :: { [string]: Enum.Material }

-- Maisons : enduit des murs, bois des poutres, volets et portes, toit, pierre du bas.
local function maison(enduit: Color3, bois: Color3, accent: Color3, toit: Color3, pierre: Color3, couverture: Enum.Material?): any
	return { enduit = enduit, bois = bois, accent = accent, toit = toit, pierre = pierre, couverture = couverture }
end
P.Maisons = {
	-- 1 à 6 : ville à colombages, tuiles rouges
	maison(rgb(236, 222, 196), rgb(88, 60, 42), rgb(112, 52, 40), rgb(172, 76, 52), rgb(186, 174, 152)),
	maison(rgb(226, 206, 174), rgb(74, 52, 38), rgb(62, 88, 74), rgb(158, 66, 48), rgb(176, 164, 144)),
	maison(rgb(242, 232, 214), rgb(98, 70, 48), rgb(52, 74, 104), rgb(182, 90, 58), rgb(194, 184, 164)),
	maison(rgb(222, 188, 142), rgb(70, 48, 36), rgb(116, 78, 44), rgb(148, 60, 46), rgb(170, 158, 140)),
	maison(rgb(206, 196, 176), rgb(82, 62, 48), rgb(98, 40, 38), rgb(166, 82, 60), rgb(180, 170, 154)),
	maison(rgb(230, 212, 186), rgb(58, 44, 36), rgb(72, 96, 60), rgb(142, 72, 54), rgb(166, 156, 140)),
	-- 7 à 10 : quartier pauvre, tons fanés
	maison(rgb(188, 170, 142), rgb(74, 58, 46), rgb(92, 74, 56), rgb(112, 78, 60), rgb(150, 140, 124), M.RoofShingles),
	maison(rgb(172, 156, 134), rgb(66, 52, 44), rgb(74, 82, 78), rgb(96, 84, 74), rgb(142, 134, 122), M.RoofShingles),
	maison(rgb(200, 176, 140), rgb(84, 64, 48), rgb(104, 66, 50), rgb(128, 88, 62), rgb(154, 144, 126), M.RoofShingles),
	maison(rgb(180, 172, 156), rgb(62, 50, 42), rgb(86, 60, 48), rgb(88, 80, 78), rgb(140, 134, 124), M.RoofShingles),
	-- 11 à 15 : ville haute, pierre claire et ardoise
	maison(rgb(234, 228, 212), rgb(206, 196, 174), rgb(58, 72, 92), rgb(76, 88, 106), rgb(212, 204, 186), M.Slate),
	maison(rgb(224, 212, 190), rgb(196, 182, 156), rgb(84, 50, 46), rgb(86, 94, 110), rgb(204, 192, 170), M.Slate),
	maison(rgb(240, 232, 222), rgb(212, 204, 188), rgb(48, 78, 66), rgb(66, 78, 96), rgb(216, 208, 194), M.Slate),
	maison(rgb(216, 206, 190), rgb(188, 176, 154), rgb(70, 62, 58), rgb(148, 76, 56), rgb(200, 190, 172)),
	maison(rgb(228, 216, 200), rgb(202, 190, 168), rgb(44, 54, 70), rgb(94, 100, 114), rgb(208, 198, 180), M.Slate),
	-- 16 à 18 : campagne
	maison(rgb(232, 220, 194), rgb(104, 78, 54), rgb(66, 92, 78), rgb(160, 84, 56), rgb(172, 162, 142)),
	maison(rgb(214, 198, 168), rgb(92, 70, 50), rgb(118, 60, 44), rgb(138, 78, 58), rgb(164, 154, 136)),
	maison(rgb(198, 178, 150), rgb(98, 76, 58), rgb(100, 80, 58), rgb(152, 92, 62), rgb(158, 150, 134)),
	-- 19 et 20 : grands bâtiments (église, caserne)
	maison(rgb(212, 204, 186), rgb(96, 72, 52), rgb(84, 58, 42), rgb(74, 78, 90), rgb(200, 190, 170), M.Slate),
	maison(rgb(216, 204, 180), rgb(88, 62, 44), rgb(96, 40, 38), rgb(164, 70, 50), rgb(188, 176, 154)),
	-- 21 à 23 : brûlées par l'explosion du Titan Colossal
	maison(rgb(104, 94, 86), rgb(36, 31, 29), rgb(42, 35, 32), rgb(84, 56, 46), rgb(98, 91, 85)),
	maison(rgb(88, 80, 74), rgb(32, 28, 27), rgb(36, 31, 30), rgb(70, 50, 43), rgb(84, 79, 75)),
	maison(rgb(118, 106, 94), rgb(42, 35, 31), rgb(48, 38, 34), rgb(96, 60, 48), rgb(110, 102, 94)),
}
-- Les palettes possibles de chaque quartier.
P.Groupes = { ville = { 1, 2, 3, 4, 5, 6 }, pauvre = { 7, 8, 9, 10 }, riche = { 11, 12, 13, 14, 15 }, campagne = { 16, 17, 18 }, brule = { 21, 22, 23 } } :: { [string]: { number } }

-- Feuillages : une teinte par palette d'arbre.
P.Feuillages = {
	rgb(88, 120, 50), rgb(74, 106, 48), rgb(106, 132, 56), rgb(96, 116, 44), rgb(118, 138, 62), rgb(64, 96, 52), -- 1 à 6 : arbres verts
	rgb(168, 134, 50), rgb(184, 112, 44), rgb(150, 82, 40), -- 7 à 9 : tons d'automne
	rgb(52, 80, 50), rgb(44, 72, 48), rgb(60, 88, 58), -- 10 à 12 : sapins et arbres géants
	rgb(120, 136, 76), rgb(108, 128, 70), -- 13 et 14 : saules
}
P.Robes = { rgb(110, 72, 46), rgb(70, 48, 36), rgb(146, 104, 70), rgb(196, 188, 176), rgb(48, 40, 38) } -- chevaux
P.Chats = { rgb(52, 48, 46), rgb(188, 122, 66), rgb(150, 146, 140), rgb(222, 214, 202) }
P.Poules = { rgb(150, 84, 48), rgb(226, 220, 208), rgb(66, 52, 46) }

-- Couleurs nommées : { couleur, matière }.
P.Teintes = {
	chene = { rgb(122, 88, 58), M.Wood }, caisse = { rgb(150, 112, 74), M.WoodPlanks }, foin = { rgb(206, 170, 88), M.Fabric }, buche = { rgb(126, 92, 64), M.Wood },
	gris_bois = { rgb(130, 116, 100), M.Wood }, eau = { rgb(74, 116, 122), M.Glass }, fer = { rgb(58, 56, 58), M.Metal }, toile = { rgb(206, 190, 158), M.Fabric },
	corde = { rgb(170, 146, 108), M.Fabric }, terre_cuite = { rgb(176, 98, 66), M.Concrete }, petale = { rgb(214, 86, 92), M.SmoothPlastic }, bronze = { rgb(136, 98, 58), M.Metal },
	acier = { rgb(188, 194, 202), M.Metal }, coque = { rgb(122, 86, 58), M.WoodPlanks }, mur = { rgb(190, 176, 150), M.Limestone }, ombre = { rgb(38, 34, 32), M.Slate },
	mousse = { rgb(98, 116, 58), M.LeafyGrass }, roche = { rgb(146, 140, 130), M.Rock }, ["or"] = { rgb(204, 164, 84), M.Metal },
	ecorce = { rgb(104, 78, 56), M.Wood }, ecorce_claire = { rgb(138, 124, 106), M.Wood }, ecorce_blanche = { rgb(214, 208, 196), M.Wood }, ecorce_rousse = { rgb(116, 84, 64), M.Wood },
	bois_mort = { rgb(118, 104, 90), M.Wood }, aubier = { rgb(196, 160, 112), M.Wood }, coeur = { rgb(232, 194, 84), M.SmoothPlastic }, ble = { rgb(214, 178, 92), M.Fabric },
	quenouille = { rgb(106, 72, 44), M.Fabric }, laine = { rgb(228, 220, 204), M.Fabric }, museau = { rgb(66, 56, 50), M.SmoothPlastic }, yeux = { rgb(206, 180, 70), M.SmoothPlastic },
	bec = { rgb(220, 160, 62), M.SmoothPlastic }, crete = { rgb(190, 44, 40), M.SmoothPlastic }, criniere = { rgb(48, 38, 34), M.Fabric }, robe = { rgb(110, 72, 46), M.SmoothPlastic },
	chaume = { rgb(168, 140, 92), M.Fabric }, ardoise = { rgb(76, 82, 94), M.Slate }, brule = { rgb(46, 40, 38), M.Wood }, suie = { rgb(14, 12, 12), M.SmoothPlastic },
} :: { [string]: { any } }
P.Petales = { rgb(214, 86, 92), rgb(236, 226, 206), rgb(228, 178, 70), rgb(146, 106, 176), rgb(108, 142, 198) }

-- Couleur et matière d'une couche ou d'un volume. `fiche` : le modèle ; `t` : sa palette ; `mur` : la couleur du mur de cette map.
function P.ton(fiche: any, quoi: string, t: number, mur: Color3?): (Color3, Enum.Material)
	local nom = fiche.teintes and fiche.teintes[quoi]
	if nom == "mur" and mur then
		return mur, M.Limestone
	elseif nom == "petale" then
		return P.Petales[1 + t % #P.Petales], M.SmoothPlastic
	elseif nom then
		local x = P.Teintes[nom]
		return x[1], x[2]
	end
	if fiche.famille == "nature" then
		if quoi == "feuilles" or quoi == "feuillage" then
			return P.Feuillages[1 + (t - 1) % #P.Feuillages], M.LeafyGrass
		elseif quoi == "tronc" then
			return P.ton(fiche, "bois", t)
		elseif quoi == "roche" or quoi == "pierre" then
			return P.Teintes.roche[1], M.Rock
		end
	end
	local p = P.Maisons[1 + (t - 1) % #P.Maisons]
	if quoi == "ardoise" then
		return if p.couverture == M.Slate then p.toit else P.Teintes.ardoise[1], M.Slate
	elseif quoi == "toit" then
		return p.toit, p.couverture or M.ClayRoofTiles
	elseif quoi == "brique" then
		return rgb(150, 92, 70), M.Brick
	elseif quoi == "chaume" then
		return P.Teintes.chaume[1], M.Fabric
	elseif quoi == "planches" or quoi == "tronc" then
		return p.bois:Lerp(rgb(150, 116, 82), 0.5), M.WoodPlanks
	elseif quoi == "metal" then
		return P.Teintes.fer[1], M.Metal
	elseif quoi == "eau" then
		return P.Teintes.eau[1], M.Glass
	elseif quoi == "tissu" then
		return P.Teintes.toile[1], M.Fabric
	elseif quoi == "roche" then
		return P.Teintes.roche[1], M.Rock
	elseif quoi == "vitres" then
		return rgb(52, 62, 76), M.Glass
	elseif quoi == "feuilles" or quoi == "feuillage" then
		return rgb(92, 118, 54), M.LeafyGrass
	end
	return p[quoi] or p.pierre, P.Matieres[quoi] or M.Limestone
end

return P

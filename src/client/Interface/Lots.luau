--!strict
-- Ce qu'on peut gagner : l'image, le nom et la grande carte de chaque récompense. Le même dessin partout : missions, raids, coffres, codes, fin de mission.
-- Les chances écrites sur les cartes viennent de Commun/Chances, la liste que le serveur utilise pour tirer au sort.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Familles = require(Vertige.Config.Familles)
local Noms = require(Vertige.Config.Noms)
local Chances = require(Vertige.Commun.Chances)
local Kit = require(script.Parent.Kit)
local Vignettes = require(script.Parent.Vignettes)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Lots = {}

-- Une récompense : une ligne de Commun/Chances, ou un lot reçu du serveur (alors `id` est rempli).
export type Lot = { genre: string, rarete: string?, nombre: number?, ids: { string }?, id: string? }

local SOMMES = { or_ = { "or_", "pièces" }, cristaux = { "cristal", "cristaux" }, xp = { "xp", "XP" } } :: { [string]: { string } }
local MATERIEL = { lames = "lame", reservoir = "reservoir", bobine = "bobine" } :: { [string]: string }
-- À quoi sert chaque récompense, et où l'utiliser.
local AIDES: { [string]: string } = {
	or_ = "Les pièces servent à acheter des potions dans la boutique.",
	cristaux = "Les cristaux servent à ouvrir les coffres de la boutique et à acheter les grandes potions.",
	xp = "L'expérience te fait monter de niveau et débloque des maps. Elle fait aussi avancer le pass de combat.",
	potion = "Une potion double tes pièces ou ton expérience pendant 15 minutes de jeu. Bois-la dans l'inventaire.",
	materiel = "Du matériel qui donne un petit bonus : des lames plus solides, plus de gaz ou un câble plus long. Équipe-le dans l'inventaire.",
	skin = "Un skin change ton apparence ou celle de ton titan, jamais ta force. Équipe-le dans l'inventaire.",
	famille = "Une famille donne un bonus permanent. Choisis la tienne dans l'onglet Famille.",
	serum = "Un sérum te transforme en titan en pleine mission. Choisis-le dans l'inventaire. Les sérums ne se vendent jamais.",
	passe = "Le pass premium débloque la ligne dorée du pass de combat.",
}
Lots.AIDES = AIDES

-- Le genre d'un lot : un objet du serveur devient un skin, une potion ou du matériel.
local function genre(l: Lot): string
	if l.genre == "objet" and l.id then
		local o = Butin.Objets[l.id]
		return if o.type == "potion" then "potion" elseif o.skin then "skin" else "materiel"
	end
	return l.genre
end
Lots.genre = genre
function Lots.couleur(l: Lot): Color3
	local g = genre(l)
	return if g == "or_" then C.OrSombre elseif g == "xp" then C.Vert:Lerp(Color3.new(0, 0.3, 0.2), 0.25) elseif g == "cristaux" then C.Bleu:Lerp(C.Cristal, 0.35) else Butin.Couleurs[l.rarete or "commun"]
end
-- Le seul objet possible, s'il n'y en a qu'un.
local function seul(l: Lot): string?
	return l.id or (if l.ids and #l.ids == 1 then l.ids[1] else nil)
end
function Lots.nom(l: Lot): string
	local g, id = genre(l), seul(l)
	if SOMMES[g] then
		return if g == "or_" then "Pièces" elseif g == "xp" then "Expérience" else "Cristaux"
	elseif g == "famille" then
		return if id then "Famille " .. Familles.Liste[id].nom else "Famille"
	elseif g == "serum" then
		return if id then "Sérum " .. string.gsub(Noms.Titans[id].nom, "^Titan ", "") else "Sérum de titan"
	elseif id then
		return Butin.Objets[id].nom
	end
	return if g == "potion" then "Potion" elseif g == "materiel" then "Matériel" elseif g == "skin" then "Skin" else "Pass premium"
end
-- « 250 », « x1 » : le nombre écrit sur la carte.
function Lots.quantite(l: Lot): string
	return if SOMMES[genre(l)] then "+" .. Kit.nombre(l.nombre or 0) else "x" .. (l.nombre or 1)
end

-- L'écu d'une famille. `cachee` : une ombre avec un point d'interrogation.
function Lots.blason(parent: Instance, id: string, pos: UDim2, dim: UDim2, cachee: boolean?): Frame
	local f = Familles.Liste[id]
	local o = Kit.cadre(parent, pos, dim, { Name = "Blason" })
	Kit.neuf("UIAspectRatioConstraint", o, { AspectRatio = 128 / 148 })
	Kit.image(o, "blason", nil, nil, { ImageColor3 = if cachee then C.Contour:Lerp(C.Creux, 0.55) else f.fond, ScaleType = Enum.ScaleType.Fit })
	Kit.image(o, "blason_bord", nil, nil, { ImageColor3 = if cachee then C.Contour:Lerp(C.Bord, 0.35) else f.couleur, ScaleType = Enum.ScaleType.Fit, ZIndex = 2 })
	if cachee then
		Kit.texte(o, "?", 40, { x = "c", dim = UDim2.fromScale(1, 0.9), z = 3, couleur = C.Bord }).TextScaled = false
	else
		local s = Kit.icone(o, f.signe, 40, nil, nil, UDim2.fromScale(0.5, 0.46), V2(0.5, 0.5))
		s.Size, s.ZIndex = UDim2.fromScale(0.62, 0.56), 3
		if f.grande then
			local c = Kit.icone(o, "couronne", 30, nil, nil, UDim2.fromScale(0.5, 0.02), V2(0.5, 0.5))
			c.Size, c.ZIndex = UDim2.fromScale(0.42, 0.36), 4
		end
	end
	return o
end

-- L'image d'une récompense, dans la place donnée (carrée de préférence).
function Lots.image(parent: Instance, l: Lot, pos: UDim2, dim: UDim2): GuiObject
	local g = genre(l)
	local id = l.id or (if l.ids then l.ids[1] else nil)
	local function icone(nom: string): GuiObject
		local place = Kit.cadre(parent, pos, dim, { Name = "Vue" })
		local im = Kit.icone(place, nom, 40, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		im.Size = UDim2.fromScale(1, 1)
		return place
	end
	if SOMMES[g] then
		return icone(if g == "or_" and (l.nombre or 0) >= 500 then "pack2" elseif g == "cristaux" and (l.nombre or 0) >= 40 then "packc2" else SOMMES[g][1])
	elseif g == "famille" and id then
		return Lots.blason(parent, id, pos + D2(math.floor(dim.X.Offset * 0.07), 0), dim) :: any -- un écu est plus étroit qu'un carré
	elseif g == "serum" and id then
		return if l.id or (l.ids and #l.ids == 1) then icone("serum_" .. id) else icone("serum")
	elseif g == "potion" and id then
		return icone(if Butin.Objets[id].gain == "xp" then "potion_xp" else "potion_or")
	elseif g == "materiel" and id then
		return icone(MATERIEL[Butin.Objets[id].type] or "equipement")
	elseif g == "skin" and id then
		return Vignettes.objet(parent, id, pos, dim)
	end
	return icone("passe")
end

-- La grande carte d'une récompense : image, nom, quantité, rareté écrite, et la chance en gros (ou « GARANTI »).
-- o : dim, ordre, chance (0 à 1), petit (téléphone), action.
function Lots.carte(parent: Instance, l: Lot, o: { [string]: any }): Kit.Bouton
	local couleur = Lots.couleur(l)
	local rarete = l.rarete or "commun"
	local somme = SOMMES[genre(l)] ~= nil
	local petit = o.petit == true
	local b = Kit.bouton(parent, { nom = o.nom or (l.genre .. "_" .. rarete), couleurs = { couleur, couleur:Lerp(Kit.BLANC, 0.18), couleur:Lerp(C.Contour, 0.45) }, rayon = 16, contour = 3, relief = 5, grossir = 1.04, ordre = o.ordre, dim = o.dim, pos = o.pos, action = o.action })
	local p = b.plaque
	p.ClipsDescendants = true
	Kit.motif(p, 0.88, nil, 16)
	if rarete == "mythique" and not somme then
		Kit.rayons(p, 260, C.OrClair, 0.35, UDim2.fromScale(0.5, 0.4))
	elseif rarete == "legendaire" and not somme then
		Kit.rayons(p, 230, Kit.BLANC, 0.72, UDim2.fromScale(0.5, 0.4))
	end
	-- En haut : la rareté écrite. En bas : la chance.
	local haut, bas = if petit then 18 else 22, if petit then 28 else 36
	if not somme then
		local bande = Kit.fond(p, D2(0, 0), D(1, 0, 0, haut), C.Contour, 0.45, { Name = "Rarete", ZIndex = 2 })
		Kit.coins(bande, 12)
		Kit.texte(bande, Noms.Raretes[rarete], if petit then 13 else 16, { x = "c", dim = UDim2.fromScale(1, 1), couleur = couleur:Lerp(Kit.BLANC, 0.55) })
	end
	local pied = Kit.fond(p, D(0, 5, 1, -5), D(1, -10, 0, bas), if (o.chance or 1) >= 1 then C.Vert:Lerp(C.Contour, 0.2) else C.Contour, if (o.chance or 1) >= 1 then 0 else 0.25, { Name = "Pied", AnchorPoint = V2(0, 1), ZIndex = 3 })
	Kit.coins(pied, 11)
	Kit.texte(pied, if (o.chance or 1) >= 1 then "GARANTI" else Chances.ecrire(o.chance), if (o.chance or 1) >= 1 then (if petit then 17 else 21) else (if petit then 22 else 29), { x = "c", dim = UDim2.fromScale(1, 1), couleur = if (o.chance or 1) >= 1 then nil else C.OrClair }).Name = "Chance"
	local ligne = if petit then 18 else 22
	local nom = Kit.texte(p, Lots.nom(l), if petit then 15 else 18, { x = "c", coupe = true, pos = D(0, 4, 1, -bas - 8), ancre = V2(0, 1), dim = D(1, -8, 0, ligne), z = 4 })
	nom.Name = "Nom"
	local marge = if somme then 4 else haut + 1
	local image = Lots.image(p, l, D(0.5, 0, 0, marge), D(1, -20, 1, -marge - bas - ligne - 8))
	image.AnchorPoint, image.ZIndex = V2(0.5, 0), 2
	if image.Name == "Blason" then
		image.Position = D(0.5, 0, 0, marge + 3)
		image.Size = D(1, -20, 1, -marge - bas - ligne - 14)
	else
		Kit.neuf("UIAspectRatioConstraint", image, { AspectRatio = 1 })
	end
	if somme or (l.nombre or 1) > 1 then
		local q = Kit.texte(p, Lots.quantite(l), if petit then 22 else 28, { x = "d", pos = D(1, -8, 1, -bas - ligne - 4), ancre = V2(1, 1), dim = D2(120, 30), z = 5 })
		q.Name = "Nombre"
	end
	return b
end

return Lots

--!strict
-- Le cadeau du jour : sept cadeaux en rang, un par jour, gratuits. Le serveur décide du jour et du cadeau : ici, on ne fait que demander.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Lots = require(script.Parent.Lots)
local Passe = require(script.Parent.Passe)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Cadeaux = {}

-- Combien de temps avant le prochain cadeau, en secondes. 0 : il attend déjà.
function Cadeaux.attente(p: any): number
	local t = os.time()
	local _, pret = Butin.cadeau(p.cadeau, t)
	return if pret then 0 else (math.floor(t / 86400) + 1) * 86400 - t
end

-- Une ligne de Config/Boutique, sous la forme d'un lot que les menus savent dessiner.
local function lot(x: any): Lots.Lot
	if x.objet then
		return { genre = "potion", id = x.objet, rarete = Butin.Objets[x.objet].rarete }
	end
	return { genre = if x.c then "cristaux" else "or_", nombre = x.c or x.o, rarete = "rare" }
end

function Cadeaux.construire(parent: Frame): any
	Kit.texte(parent, "Un cadeau gratuit chaque jour. Reviens demain pour le suivant !", 20, { x = "c", couleur = C.TexteDoux, pos = D2(0, 0), dim = D(1, 0, 0, 30) })
	local z = Kit.cadre(parent, D2(0, 40), D(1, 0, 1, -40 - 92), { Name = "Rang" })
	local n = #Butin.Cadeaux
	local cases: { any } = {}
	for i, x in Butin.Cadeaux do
		local gros = i == n -- le dernier est plus large et brille
		local part = 1 / (n + 0.7)
		local couleur = if gros then C.Violet else C.Fond
		local f = Kit.carte(z, D((i - 1) * part, 5, 0, 8), D(if gros then 1.7 * part else part, -10, 1, -16), couleur, { rayon = 18, contour = 4, motif = true, props = { Name = "Cadeau" .. i, ClipsDescendants = true } })
		if gros then
			Kit.rayons(f, 320, C.OrClair, 0.45, UDim2.fromScale(0.5, 0.5))
		end
		local bande = Kit.fond(f, D2(0, 0), D(1, 0, 0, 34), C.Contour, 0.45, { ZIndex = 2 })
		Kit.coins(bande, 14)
		Kit.texte(bande, "JOUR " .. i, 19, { x = "c", dim = UDim2.fromScale(1, 1) })
		local l = lot(x)
		local im = Lots.image(f, l, D(0.5, 0, 0.5, -4), D(1, -14, 1, -84))
		im.AnchorPoint, im.ZIndex = V2(0.5, 0.5), 2
		Kit.neuf("UIAspectRatioConstraint", im, { AspectRatio = 1 })
		Kit.texte(f, if x.objet then "Potion" else Lots.quantite(l), if gros then 34 else 23, { x = "c", pos = D(0, 2, 1, -8), ancre = V2(0, 1), dim = D(1, -4, 0, 34), z = 4 })
		local voile = Kit.fond(f, nil, UDim2.fromScale(1, 1), C.Contour, 0.4, { Name = "Pris", ZIndex = 5, Visible = false })
		Kit.coins(voile, 18)
		Kit.icone(voile, "valide", 62, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		cases[i] = { voile = voile, bord = f:FindFirstChildOfClass("UIStroke") }
	end
	local bouton: Kit.Bouton
	bouton = Kit.bouton(parent, { nom = "Prendre", texte = "PRENDRE MON CADEAU", icone = "cadeau", style = "vert", taille = 28, tailleIcone = 54, rayon = 20, relief = 9, pos = D(0.5, 0, 1, -6), ancre = V2(0.5, 1), dim = D2(470, 74), action = function()
		Reseau.Demande:FireServer("cadeau")
	end })
	Kit.reflet(bouton.plaque, 2.2, 20)
	local function peindre()
		local p = Contexte.profil
		if not p then
			return
		end
		local prochain, pret = Butin.cadeau(p.cadeau, os.time())
		-- Déjà pris dans ce tour : tout ce qui est avant le prochain (et le tour entier, le jour du dernier).
		local faits = if not pret and p.cadeau.rang == n then n else prochain - 1
		for i, x in cases do
			x.voile.Visible = i <= faits
			local choix = pret and i == prochain -- celui d'aujourd'hui a un gros contour doré
			x.bord.Color, x.bord.Thickness = if choix then C.OrClair else C.Contour, if choix then 7 else 4
		end
		bouton.activer(pret)
		bouton.nommer(if pret then "PRENDRE MON CADEAU" else "Prochain dans " .. Passe.reste(Cadeaux.attente(p)))
	end
	Contexte.sur("profil", peindre)
	peindre()
	return {
		ouvrir = function()
			peindre()
			Kit.cascade(z)
		end,
		premier = function(): GuiObject?
			return bouton.o
		end,
	}
end

return Cadeaux

--!strict
-- L'écran de chargement : grande image de la map, son nom et un conseil.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Images = require(script.Parent.Parent.Images)
local Ennemis = require(script.Parent.Parent.Ennemis)
local Reseau = require(Vertige.Commun.Reseau)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Chargement = {}

local CONSEILS = {
	"Relâche ton câble juste après le point le plus bas : tu gardes tout l'élan.",
	"Deux câbles accrochés en même temps te tirent entre les deux points : parfait pour filer droit.",
	"La nuque est le seul point mortel. Le reste ralentit le titan, rien de plus.",
	"Tranche les jambes : le titan tombe à genoux et sa nuque descend à ta hauteur.",
	"Un coup aux yeux aveugle un titan pendant 5 secondes. De quoi sauver un allié.",
	"Plus tu arrives vite, plus ta lame entre. Prends de la distance avant de frapper.",
	"Attrapé ? Appuie le plus vite possible. Un allié peut aussi trancher le bras.",
	"Une caisse de ravitaillement rend du gaz et des lames. Un repère te la montre quand tu es à sec.",
	"Cinq nuques remplissent la jauge du sérum. Garde-le pour le pire moment.",
	"Maintiens la touche du sérum pour revoir la grande scène de transformation.",
}

function Chargement.demarrer()
	local page, racine = Kit.page("Chargement", 30, false)
	page.ScreenInsets = Enum.ScreenInsets.None -- couvre vraiment tout l'écran
	Kit.fond(racine, nil, UDim2.fromScale(1, 1), C.Noir, 0)
	local im = Kit.neuf("ImageLabel", racine, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop })
	Kit.fondu(Kit.fond(racine, UDim2.fromScale(0, 0.35), UDim2.fromScale(1, 0.65), Kit.NOIR, 0), 90, 1, 0.05)
	Kit.fondu(Kit.fond(racine, nil, UDim2.fromScale(1, 0.25), Kit.NOIR, 0), 90, 0.35, 1)
	local bas = Kit.cadre(racine, D(0, 64, 1, -54), D(1, -128, 0, 170), { AnchorPoint = V2(0, 1) })
	local titre = Kit.texte(bas, "", 62, { titre = true, dim = D(1, 0, 0, 72), contour = 0.5 })
	local sous = Kit.texte(bas, "", 22, { titre = true, couleur = C.RougeClair, pos = D2(2, 72), dim = D(1, 0, 0, 28), contour = 0.5 })
	local conseil = Kit.texte(bas, "", 18, { plis = true, y = "h", couleur = Color3.fromRGB(210, 210, 214), pos = D2(2, 108), dim = D(1, -240, 0, 44), contour = 0.6 })
	local rail = Kit.fond(bas, D(0, 0, 1, 0), D(1, 0, 0, 3), C.Bord, 0.4, { AnchorPoint = V2(0, 1) })
	local trait = Kit.fond(rail, nil, UDim2.fromScale(0, 1), C.Rouge, 0)
	local etape = Kit.texte(bas, "", 16, { x = "d", couleur = Color3.fromRGB(190, 192, 198), pos = D(1, 0, 1, -10), ancre = V2(1, 1), dim = D2(230, 20), contour = 0.6 })
	-- Tous les titans sont placés pendant cet écran : la mission commence quand ils sont tous là.
	Contexte.sur("partie_prepare", function(fait: number, total: number)
		if Contexte.ecran ~= "chargement" then
			return
		end
		etape.Text = `Titans en place : {fait} / {total}`
		Kit.anime(trait, { Size = UDim2.fromScale(0.35 + 0.35 * fait / total, 1) }, 0.3)
		if fait == total then
			task.spawn(function()
				local debut, plus = os.clock(), math.max(1, Ennemis.enAttente())
				while Ennemis.enAttente() > 0 and Contexte.ecran == "chargement" and os.clock() - debut < 24 do
					plus = math.max(plus, Ennemis.enAttente())
					trait.Size = UDim2.fromScale(0.7 + 0.28 * (1 - Ennemis.enAttente() / plus), 1)
					etape.Text = "Préparation des titans"
					task.wait(0.1)
				end
				Reseau.Demande:FireServer("monde")
			end)
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		if nom == "chargement" then
			local r = Contexte.reglages
			local raid = r.mode == "raid"
			page.Enabled = true
			Images.mettre(im, Contexte.idMap)
			titre.Text = Noms.Maps[Contexte.idMap].nom
			sous.Text = if raid then `RAID • {Kit.maj(Noms.Titans[r.id].nom)} • {Kit.maj(Noms.Rangs[r.rang])}` elseif r.mode == "essai" then "ENTRAÎNEMENT" else `{Kit.maj(Noms.Objectifs[r.objectif].nom)} • {Kit.maj(Noms.Rangs[r.rang])}`
			conseil.Text = if raid then Noms.Raids[r.id] else CONSEILS[math.random(1, #CONSEILS)]
			trait.Size = UDim2.fromScale(0, 1)
			etape.Text = if raid then "Le boss arrive" else "La map se construit"
			-- La barre avance vite puis ralentit : elle finit quand la partie commence vraiment.
			Kit.anime(trait, { Size = UDim2.fromScale(if r.mode == "mission" then 0.35 else 0.92, 1) }, 5, Enum.EasingStyle.Quint)
		elseif page.Enabled then
			trait.Size = UDim2.fromScale(1, 1)
			task.wait(0.12)
			if Contexte.ecran ~= "chargement" then
				page.Enabled = false
			end
		end
	end)
	-- Un voyage vers un autre serveur garde le même écran.
	Contexte.sur("groupe_depart", function(r: any, idMap: string?)
		if Contexte.ecran == "menu" and idMap and Noms.Maps[idMap] then
			page.Enabled = true
			Images.mettre(im, idMap)
			titre.Text = Noms.Maps[idMap].nom
			sous.Text = "DÉPART DE L'ESCOUADE"
			conseil.Text = if r and r.mode == "raid" then Noms.Raids[r.id] else CONSEILS[math.random(1, #CONSEILS)]
			trait.Size = UDim2.fromScale(0, 1)
			Kit.anime(trait, { Size = UDim2.fromScale(0.92, 1) }, 12, Enum.EasingStyle.Quint)
		end
	end)
	Contexte.sur("groupe_erreur", function()
		if Contexte.ecran == "menu" then
			page.Enabled = false
		end
	end)
end

return Chargement

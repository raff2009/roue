--!strict
-- L'écran de chargement : grande image de la map, son nom, son rang, une astuce et une grosse barre.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Images = require(script.Parent.Parent.Images)
local Ennemis = require(script.Parent.Parent.Ennemis)
local Reseau = require(Vertige.Commun.Reseau)
local C, T = Kit.C, Kit.T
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
	Kit.fond(racine, nil, UDim2.fromScale(1, 1), C.Contour, 0)
	-- L'image de la map, qui avance très lentement vers nous.
	local im = Kit.neuf("ImageLabel", racine, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop })
	local function avancer()
		im.Size = UDim2.fromScale(1, 1)
		if not Kit.calme() then
			Kit.anime(im, { Size = UDim2.fromScale(1.12, 1.12) }, 14, Enum.EasingStyle.Linear)
		end
	end
	Kit.fondu(Kit.fond(racine, UDim2.fromScale(0, 0.4), UDim2.fromScale(1, 0.6), C.Contour, 0), 90, 1, 0.1)
	-- En bas à gauche : le rang, le nom de la map et l'objectif.
	local bas = Kit.cadre(racine, D(0, 60, 1, -44), D(1, -120, 0, 250), { AnchorPoint = V2(0, 1), Name = "Bas" })
	local rang = Kit.carte(bas, D2(0, 0), D2(112, 112), C.Bleu, { rayon = 26, contour = 5, motif = true, props = { Name = "Rang" } })
	local lettre = Kit.texte(rang, "C", 76, { x = "c", pos = D2(0, 2), dim = UDim2.fromScale(1, 1), z = 2 })
	local titre = Kit.texte(bas, "", 64, { pos = D2(132, 0), dim = D(1, -140, 0, 72), coupe = true })
	local sous = Kit.texte(bas, "", 26, { couleur = C.OrClair, pos = D2(134, 72), dim = D(1, -140, 0, 34), coupe = true })
	-- L'astuce, dans une bulle.
	local bulle = Kit.carte(bas, D2(0, 128), D(1, 0, 0, 58), Color3.fromHex("2F6BF0"), { rayon = 18, contour = 4, motif = true, props = { Name = "Astuce" } })
	Kit.icone(bulle, "info", 56, nil, nil, D(0, 6, 0.5, 0), V2(0, 0.5)).ZIndex = 2
	local conseil = Kit.texte(bulle, "", 20, { plis = true, pos = D2(72, 0), dim = D(1, -86, 1, 0), z = 2 })
	-- La grosse barre.
	local barre = Kit.barre(bas, D(0, 0, 1, 0), D(1, 0, 0, 44), C.Vert, { rayon = 17, contour = 5, ancre = V2(0, 1), fond = C.Contour, voile = 0 })
	local trait = barre.plein
	local etape = Kit.texte(barre.o, "", 22, { x = "c", dim = UDim2.fromScale(1, 1), z = 4 })
	local function part(x: number): UDim2
		return D(x, -4 * x, 1, -4)
	end
	local function habiller(r: any)
		local l = r.rang
		rang.Visible = l ~= nil and r.mode ~= "essai"
		lettre.Text = l or ""
		rang.BackgroundColor3 = (T.Boutons["rang" .. (l or "C")] or T.Boutons.rangC)[1]
		local x = if rang.Visible then 132 else 4
		titre.Position, titre.Size = D2(x, 0), D(1, -x - 8, 0, 72)
		sous.Position, sous.Size = D2(x + 2, 72), D(1, -x - 8, 0, 34)
	end
	Kit.selonEcran(function()
		local c = Kit.compact
		bas.Position, bas.Size = D(0, if c then 46 else 60, 1, if c then -22 else -44), D(1, if c then -92 else -120, 0, if c then 214 else 250)
		bulle.Position, bulle.Size = D2(0, if c then 112 else 128), D(1, 0, 0, if c then 50 else 58)
		conseil.TextSize = if c then 17 else 20
	end)
	-- Tous les titans sont placés pendant cet écran : la mission commence quand ils sont tous là.
	Contexte.sur("partie_prepare", function(fait: number, total: number)
		if Contexte.ecran ~= "chargement" then
			return
		end
		etape.Text = `Titans en place : {fait} / {total}`
		Kit.anime(trait, { Size = part(0.35 + 0.35 * fait / total) }, 0.3)
		if fait == total then
			task.spawn(function()
				local debut, plus = os.clock(), math.max(1, Ennemis.enAttente())
				while Ennemis.enAttente() > 0 and Contexte.ecran == "chargement" and os.clock() - debut < 24 do
					plus = math.max(plus, Ennemis.enAttente())
					trait.Size = part(0.7 + 0.28 * (1 - Ennemis.enAttente() / plus))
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
			habiller(r)
			avancer()
			sous.Text = if raid then `RAID • {Kit.maj(Noms.Titans[r.id].nom)} • {Kit.maj(Noms.Rangs[r.rang])}` elseif r.mode == "essai" then "ENTRAÎNEMENT" else `{Kit.maj(Noms.Objectifs[r.objectif].nom)} • {Kit.maj(Noms.Rangs[r.rang])}`
			conseil.Text = if raid then Noms.Raids[r.id] else CONSEILS[math.random(1, #CONSEILS)]
			trait.Visible, trait.Size = true, part(0)
			etape.Text = if raid then "Le boss arrive" else "La map se construit"
			-- La barre avance vite puis ralentit : elle finit quand la partie commence vraiment.
			Kit.anime(trait, { Size = part(if r.mode == "mission" then 0.35 else 0.92) }, 5, Enum.EasingStyle.Quint)
		elseif page.Enabled then
			trait.Size = part(1)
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
			habiller(r or {})
			avancer()
			sous.Text = "DÉPART DE L'ESCOUADE"
			conseil.Text = if r and r.mode == "raid" then Noms.Raids[r.id] else CONSEILS[math.random(1, #CONSEILS)]
			trait.Visible, trait.Size = true, part(0)
			Kit.anime(trait, { Size = part(0.92) }, 12, Enum.EasingStyle.Quint)
		end
	end)
	Contexte.sur("groupe_erreur", function()
		if Contexte.ecran == "menu" then
			page.Enabled = false
		end
	end)
end

return Chargement

--!strict
-- Le salon : les membres du groupe, le code à donner aux amis, puis « Prêt » ou « Lancer ».
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Images = require(script.Parent.Parent.Images)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Salon = {}

function Salon.construire(parent: Frame, modifier: () -> ()): any
	local pret, chef = false, false
	local g = Kit.cadre(parent, nil, D(0, 316, 1, 0))
	local im = Kit.neuf("ImageLabel", g, { Size = D2(316, 178), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop })
	Kit.coins(im, 8)
	Kit.bord(im, C.Bord, 1.2, 0.3)
	local titre = Kit.texte(g, "", 25, { titre = true, pos = D2(0, 186), dim = D(1, 0, 0, 32), coupe = true })
	local sous = Kit.texte(g, "", 16, { couleur = C.TexteDoux, pos = D2(0, 217), dim = D(1, 0, 0, 22), coupe = true })
	Kit.texte(g, "CODE DU GROUPE", 13, { titre = true, couleur = C.TexteDoux, pos = D2(0, 250), dim = D(1, 0, 0, 18) })
	local code = Kit.fond(g, D2(0, 270), D(1, 0, 0, 56), C.Noir, 0.1)
	Kit.coins(code, 7)
	Kit.bord(code, C.Rouge, 1.4, 0.3)
	local lettres = Kit.texte(code, "", 36, { titre = true, x = "c", dim = UDim2.fromScale(1, 1) })
	local ouvertB: Kit.Bouton
	local ouvert = true
	ouvertB = Kit.bouton(g, { nom = "Ouvert", texte = "", taille = 15, marge = 6, pos = D2(0, 334), dim = D(1, 0, 0, 38), action = function()
		Reseau.Demande:FireServer("regler", nil, not ouvert)
	end })

	local d = Kit.cadre(parent, D2(338, 0), D(1, -338, 1, 0))
	local compte = Kit.texte(d, "", 13, { titre = true, couleur = C.TexteDoux, dim = D(1, 0, 0, 18) })
	local z = Kit.defile(d, D2(0, 22), D(1, 0, 1, -22 - 64))
	Kit.neuf("UIGridLayout", z, { CellSize = D(0.5, -8, 0, 68), CellPadding = D2(8, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	Kit.marges(z, 2, 2)
	local quitter = Kit.bouton(d, { nom = "Quitter", texte = "QUITTER", taille = 17, pos = D(0, 0, 1, 0), ancre = V2(0, 1), dim = D2(120, 50), action = function()
		Reseau.Demande:FireServer("quitterGroupe")
	end })
	local modif = Kit.bouton(d, { nom = "Modifier", texte = "MODIFIER", taille = 17, pos = D(0, 130, 1, 0), ancre = V2(0, 1), dim = D2(130, 50), action = modifier })
	local go = Kit.bouton(d, { nom = "Lancer", texte = "LANCER", style = "rouge", taille = 24, pos = D(1, 0, 1, 0), ancre = V2(1, 1), dim = D(1, -272, 0, 50), action = function()
		if not Contexte.titansPrets() then
			return
		elseif chef then
			Reseau.Demande:FireServer("lancer")
		else
			Reseau.Demande:FireServer("pret", not pret)
		end
	end })
	local portraits: { [number]: string } = {}
	local function portrait(image: ImageLabel, id: number)
		if portraits[id] then
			image.Image = portraits[id]
			return
		end
		task.spawn(function()
			local ok, url = pcall(function()
				return (Players:GetUserThumbnailAsync(id, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100))
			end)
			if ok then
				portraits[id] = url
				if image.Parent then
					image.Image = url
				end
			end
		end)
	end
	local function montrer(f: any)
		local r = f.reglages
		local raid = r.mode == "raid"
		Images.mettre(im, (if raid then "boss_" else "") .. r.id)
		titre.Text = if raid then Noms.Titans[r.id].nom else Noms.Maps[r.id].nom
		sous.Text = `{if raid then "Raid" else Noms.Objectifs[r.objectif].nom} • {Noms.Rangs[r.rang]}`
		lettres.Text = string.gsub(f.code, "(.)", "%1 ") :: any
		chef, ouvert = f.chef == Contexte.joueur.UserId, f.ouvert
		ouvertB.nommer(if ouvert then "GROUPE OUVERT À TOUS" else "GROUPE PRIVÉ, SUR CODE")
		ouvertB.activer(chef)
		ouvertB.choisir(not ouvert)
		compte.Text = `{Kit.maj(Noms.Escouade)} {#f.membres}/{f.max}`
		Kit.vider(z)
		local tous = true
		for i = 1, f.max do
			local m = f.membres[i]
			local c = Kit.fond(z, nil, nil, C.FondClair, if m then 0.1 else 0.7, { LayoutOrder = i, Name = "Membre" })
			Kit.coins(c, 7)
			local b = Kit.bord(c, C.Bord, 1.2, if m then 0.4 else 0.75)
			if m then
				local ok = m.pret or m.chef
				tous = tous and ok
				if m.id == Contexte.joueur.UserId then
					pret = m.pret
				end
				if ok then
					b.Color, b.Transparency = C.Bon, 0.35
				end
				local tete = Kit.neuf("ImageLabel", c, { Position = D(0, 9, 0.5, 0), AnchorPoint = V2(0, 0.5), Size = D2(50, 50), BackgroundColor3 = C.Noir })
				Kit.coins(tete, 6)
				portrait(tete, m.id)
				Kit.texte(c, m.nom, 18, { titre = true, pos = D2(70, 10), dim = D(1, -106, 0, 24), coupe = true })
				Kit.texte(c, `LVL {m.niveau}{if m.chef then " • Chef" else ""}`, 14, { couleur = C.TexteDoux, pos = D2(70, 35), dim = D(1, -106, 0, 20), coupe = true })
				Kit.icone(c, if ok then "valide" else "temps", 24, if ok then C.Bon else C.TexteDoux, 2, D(1, -10, 0.5, 0), V2(1, 0.5))
			else
				Kit.texte(c, "Place libre", 15, { x = "c", couleur = Color3.fromRGB(104, 107, 114), dim = UDim2.fromScale(1, 1) })
			end
		end
		modif.o.Visible = chef
		go.nommer(if chef then (if tous then "LANCER" else "ON ATTEND L'ESCOUADE…") elseif pret then "PAS PRÊT" else "PRÊT")
		go.activer(not chef or tous)
	end
	local _ = quitter
	return { montrer = montrer, premier = go.o }
end

return Salon

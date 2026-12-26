--!strict
-- Le salon : les membres de l'escouade, le code à donner aux amis, puis PRÊT ou LANCER.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Images = require(script.Parent.Parent.Images)
local C, T = Kit.C, Kit.T
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Salon = {}

function Salon.construire(parent: Frame, modifier: () -> ()): any
	local pret, chef = false, false
	-- À gauche : la partie choisie et le code.
	local g = Kit.cadre(parent, nil, D(0, 350, 1, 0), { Name = "Gauche" })
	local im = Kit.image(g, "rempart", D2(4, 4), D(1, -8, 0.4, 0), { Name = "Image" })
	Kit.coins(im, 18)
	Kit.bord(im, C.Contour, 4, 0)
	local ombre = Kit.fond(im, UDim2.fromScale(0, 0.4), UDim2.fromScale(1, 0.6), C.Contour, 0)
	Kit.coins(ombre, 18)
	Kit.fondu(ombre, 90, 1, 0.1)
	local titre = Kit.texte(im, "", 27, { pos = D(0, 14, 1, -62), dim = D(1, -24, 0, 34), coupe = true, z = 3 })
	local sous = Kit.texte(im, "", 18, { couleur = C.OrClair, pos = D(0, 14, 1, -30), dim = D(1, -24, 0, 24), coupe = true, z = 3 })
	local bas = Kit.carte(g, D(0, 4, 0.4, 16), D(1, -8, 0.6, -74), C.Fond, { rayon = 18, motif = true, props = { Name = "Code" } })
	Kit.texte(bas, "CODE À DONNER À TES AMIS", 18, { x = "c", pos = D2(8, 8), dim = D(1, -16, 0, 26) })
	local code = Kit.fond(bas, D2(14, 38), D(1, -28, 1, -52), C.Papier, 0)
	Kit.coins(code, 16)
	Kit.bord(code, C.Contour, 4, 0)
	local lettres = Kit.texte(code, "", 50, { x = "c", couleur = C.Encre, dim = UDim2.fromScale(1, 1) })
	lettres.Name = "Lettres"
	local ouvert = true
	local ouvertB = Kit.bouton(g, { nom = "Ouvert", texte = "", taille = 17, style = "sombre", marge = 6, rayon = 14, pos = D(0, 4, 1, -4), ancre = V2(0, 1), dim = D(1, -8, 0, 46), action = function()
		Reseau.Demande:FireServer("regler", nil, not ouvert)
	end })

	-- À droite : les membres et les boutons.
	local d = Kit.cadre(parent, D2(366, 0), D(1, -366, 1, 0), { Name = "Membres" })
	local compte = Kit.texte(d, "", 24, { pos = D2(8, 0), dim = D(1, 0, 0, 34) })
	local z = Kit.defile(d, D2(0, 38), D(1, 0, 1, -38 - 86))
	Kit.neuf("UIGridLayout", z, { CellSize = D(0.5, -12, 0, 96), CellPadding = D2(12, 12), SortOrder = Enum.SortOrder.LayoutOrder })
	Kit.marges(z, 6, 6)
	Kit.bouton(d, { nom = "Quitter", texte = "QUITTER", style = "rouge", taille = 20, rayon = 16, pos = D(0, 4, 1, -8), ancre = V2(0, 1), dim = D2(130, 60), action = function()
		Reseau.Demande:FireServer("quitterGroupe")
	end })
	local modif = Kit.bouton(d, { nom = "Modifier", texte = "CHANGER", style = "bleu", taille = 20, rayon = 16, pos = D(0, 146, 1, -8), ancre = V2(0, 1), dim = D2(136, 60), action = modifier })
	local go = Kit.bouton(d, { nom = "Lancer", texte = "LANCER", style = "vert", taille = 34, rayon = 22, contour = 5, relief = 10, pos = D(1, -6, 1, -8), ancre = V2(1, 1), dim = D(1, -306, 0, 76), action = function()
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
		sous.Text = `{if raid then "Raid" else Noms.Objectifs[r.objectif].nom}, rang {r.rang}`
		lettres.Text = f.code
		chef, ouvert = f.chef == Contexte.joueur.UserId, f.ouvert
		ouvertB.nommer(if ouvert then "OUVERTE À TOUS" else "PRIVÉE, SUR CODE")
		ouvertB.activer(chef)
		compte.Text = `{Kit.maj(Noms.Escouade)}  {#f.membres}/{f.max}`
		Kit.vider(z)
		local tous = true
		local t = T.Onglets.rejoindre
		for i = 1, f.max do
			local m = f.membres[i]
			if m then
				local ok = m.pret or m.chef
				tous = tous and ok
				if m.id == Contexte.joueur.UserId then
					pret = m.pret
				end
				local c = Kit.carte(z, nil, nil, if ok then T.Boutons.vert[3] else t.carte, { rayon = 16, motif = true, props = { LayoutOrder = i, Name = "Membre" } })
				local tete = Kit.neuf("ImageLabel", c, { Position = D(0, 10, 0.5, 0), AnchorPoint = V2(0, 0.5), Size = D2(60, 60), BackgroundColor3 = t.creux })
				Kit.coins(tete, 30)
				Kit.bord(tete, if m.chef then C.Or else C.Contour, 3.4, 0)
				portrait(tete, m.id)
				Kit.texte(c, m.nom, 20, { pos = D2(82, 12), dim = D(1, -128, 0, 28), coupe = true })
				Kit.texte(c, `Niveau {m.niveau}{if m.chef then ", chef" else ""}`, 16, { couleur = C.TexteDoux, pos = D2(82, 40), dim = D(1, -128, 0, 24), coupe = true })
				Kit.icone(c, if m.chef then "couronne" elseif ok then "valide" else "temps", 38, nil, nil, D(1, -8, 0.5, 0), V2(1, 0.5))
			else
				local c = Kit.fond(z, nil, nil, t.creux, 0.45, { LayoutOrder = i, Name = "Libre" })
				Kit.coins(c, 16)
				Kit.bord(c, t.bord, 3, 0.55)
				Kit.texte(c, "Place libre", 19, { x = "c", couleur = t.bord, dim = UDim2.fromScale(1, 1) })
			end
		end
		modif.o.Visible = chef
		go.nommer(if chef then (if tous then "LANCER" else "ON ATTEND…") elseif pret then "PAS PRÊT" else "PRÊT")
		go.activer(not chef or tous)
	end
	Kit.selonEcran(function()
		local w = if Kit.compact then 320 else 350
		g.Size, d.Position, d.Size = D(0, w, 1, 0), D2(w + 16, 0), D(1, -w - 16, 1, 0)
		lettres.TextSize = if Kit.compact then 40 else 56
	end)
	return { montrer = montrer, premier = go.o }
end

return Salon

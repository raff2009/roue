--!strict
-- La page REJOINDRE : le code d'une escouade, les amis en jeu, et les escouades ouvertes à tous.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local TeleportService = game:GetService("TeleportService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Rejoindre = {}

-- La fenêtre d'invitation de Roblox.
function Rejoindre.inviter()
	local ok = pcall(function()
		SocialService:PromptGameInvite(Players.LocalPlayer :: Player)
	end)
	if not ok then
		Contexte.dire("avis", "Les invitations marchent une fois le jeu publié.")
	end
end

function Rejoindre.construire(parent: Frame): any
	-- À gauche : le code, puis les amis.
	local g = Kit.cadre(parent, nil, D(0, 380, 1, 0), { Name = "Gauche" })
	local carte = Kit.carte(g, D2(4, 4), D(1, -8, 0, 156), C.Fond, { rayon = 20, motif = true, props = { Name = "Code" } })
	Kit.texte(carte, "CODE D'ESCOUADE", 22, { x = "c", pos = D2(10, 8), dim = D(1, -20, 0, 30) })
	local boite = Kit.fond(carte, D2(14, 44), D(1, -28, 0, 48), C.Papier, 0)
	Kit.coins(boite, 14)
	local bord = Kit.bord(boite, C.Contour, 4, 0)
	local saisie = Kit.neuf("TextBox", boite, {
		Name = "Saisie", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = Kit.TITRE, TextSize = 34, TextColor3 = C.Encre, PlaceholderText = "5 lettres", PlaceholderColor3 = Color3.fromRGB(176, 152, 140), Text = "", ClearTextOnFocus = false,
	})
	saisie:GetPropertyChangedSignal("Text"):Connect(function()
		local t = string.sub(string.gsub(string.upper(saisie.Text), "[^%w]", "") :: any, 1, 5)
		if saisie.Text ~= t then
			saisie.Text = t
		end
	end)
	local function envoyer()
		if #saisie.Text >= 4 then
			Reseau.Demande:FireServer("rejoindre", saisie.Text)
		else
			Contexte.dire("avis", "Un code d'escouade fait 5 caractères.")
		end
	end
	saisie.Focused:Connect(function()
		bord.Color = C.Or
	end)
	saisie.FocusLost:Connect(function(entree: boolean)
		bord.Color = C.Contour
		if entree then
			envoyer()
		end
	end)
	local b = Kit.bouton(carte, { nom = "Rejoindre", texte = "REJOINDRE", style = "vert", taille = 24, rayon = 16, pos = D(0, 14, 1, -10), ancre = V2(0, 1), dim = D(1, -28, 0, 46), action = envoyer })
	local titreAmis = Kit.texte(g, "TES AMIS EN JEU", 22, { pos = D2(8, 168), dim = D(1, -16, 0, 30) })
	local za = Kit.defile(g, D2(0, 200), D(1, 0, 1, -200 - 62))
	Kit.liste(za, "y", 10)
	Kit.marges(za, 6, 4)
	local personne = Kit.texte(g, "Aucun ami dans le jeu pour l'instant.", 18, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(10, 206), dim = D(1, -20, 0, 50) })
	Kit.bouton(g, { nom = "Inviter", texte = "INVITER UN AMI", icone = "amis", style = "bleu", taille = 20, tailleIcone = 38, rayon = 16, pos = D(0, 4, 1, -4), ancre = V2(0, 1), dim = D(1, -8, 0, 54), action = function()
		Rejoindre.inviter()
	end })
	local function amis()
		task.spawn(function()
			local moi = Players.LocalPlayer :: Player
			local ok, l = pcall(function(): { any }
				return (moi :: any):GetFriendsOnlineAsync(50)
			end)
			Kit.vider(za)
			local n = 0
			for _, a in (if ok and type(l) == "table" then l else {}) :: { any } do
				if a.PlaceId == game.PlaceId and a.GameId and a.GameId ~= game.JobId and game.PlaceId ~= 0 then
					n += 1
					local c = Kit.bouton(za, { nom = "Ami", ordre = n, style = "sombre", grossir = 1.02, rayon = 14, dim = D(1, -14, 0, 52), action = function()
						Contexte.dire("avis", `Tu rejoins {a.DisplayName or a.UserName}…`)
						local parti = pcall(function()
							TeleportService:TeleportToPlaceInstance(game.PlaceId, a.GameId, moi)
						end)
						if not parti then
							Contexte.dire("avis", "Impossible de le rejoindre : demande-lui son code.")
						end
					end })
					local point = Kit.fond(c.plaque, D(0, 14, 0.5, 0), D2(16, 16), C.Bon, 0, { AnchorPoint = V2(0, 0.5), ZIndex = 3 })
					Kit.coins(point, 8)
					Kit.bord(point, C.Contour, 2.4, 0)
					Kit.texte(c.plaque, a.DisplayName or a.UserName, 20, { pos = D2(42, 0), dim = D(1, -160, 1, 0), coupe = true, z = 3 })
					Kit.texte(c.plaque, "REJOINDRE", 17, { x = "d", couleur = C.OrClair, pos = D(1, -12, 0, 0), ancre = V2(1, 0), dim = D(0, 120, 1, 0), z = 3 })
				end
			end
			personne.Visible = n == 0
		end)
	end

	-- À droite : les escouades ouvertes.
	local d = Kit.cadre(parent, D2(396, 0), D(1, -396, 1, 0), { Name = "Ouvertes" })
	Kit.texte(d, "ESCOUADES OUVERTES", 24, { pos = D2(8, 6), dim = D(1, -190, 0, 34) })
	local z = Kit.defile(d, D2(0, 54), D(1, 0, 1, -54))
	Kit.liste(z, "y", 12)
	Kit.marges(z, 6, 6)
	local vide = Kit.rien(d, "rejoindre", "PERSONNE POUR L'INSTANT", "Crée ton escouade : JOUER, MISSIONS ou RAIDS, puis AVEC MES AMIS.")
	local function demander()
		Reseau.Demande:FireServer("liste")
		amis()
	end
	Kit.bouton(d, { nom = "Actualiser", texte = "ACTUALISER", icone = "actualiser", style = "sombre", taille = 17, tailleIcone = 22, marge = 8, pos = D(1, -6, 0, 2), ancre = V2(1, 0), dim = D2(164, 44), action = demander })
	Contexte.sur("groupe_liste", function(l: { any })
		Kit.vider(z)
		vide.Visible = #l == 0
		for i, x in l do
			local r = x.reglages
			local raid = r.mode == "raid"
			local c = Kit.bouton(z, { nom = "Groupe", style = "rang" .. r.rang, ordre = i, rayon = 16, grossir = 1.015, dim = D(1, -14, 0, 82), action = function()
				Reseau.Demande:FireServer("rejoindre", x.code)
			end })
			local im = Kit.image(c.plaque, (if raid then "boss_" else "") .. r.id, D2(6, 6), D2(118, 64), { ZIndex = 3 })
			Kit.coins(im, 12)
			Kit.bord(im, C.Contour, 3, 0)
			Kit.texte(c.plaque, if raid then Noms.Titans[r.id].nom else Noms.Maps[r.id].nom, 23, { pos = D2(138, 8), dim = D(1, -260, 0, 30), coupe = true, z = 3 })
			Kit.texte(c.plaque, `{if raid then "Raid" else Noms.Objectifs[r.objectif].nom}, rang {r.rang}. Escouade de {x.nom}`, 16, { pos = D2(138, 40), dim = D(1, -260, 0, 24), coupe = true, z = 3 })
			Kit.icone(c.plaque, "amis", 46, nil, nil, D(1, -116, 0.5, 0), V2(0, 0.5)).ZIndex = 3
			Kit.texte(c.plaque, `{x.n}/{x.max}`, 27, { pos = D(1, -62, 0, 0), dim = D(0, 56, 1, 0), z = 3 })
		end
	end)
	Kit.selonEcran(function()
		local w = if Kit.compact then 350 else 380
		g.Size, d.Position, d.Size = D(0, w, 1, 0), D2(w + 16, 0), D(1, -w - 16, 1, 0)
		titreAmis.TextSize = if Kit.compact then 19 else 22
	end)
	return { premier = b.o, ouvrir = demander }
end

return Rejoindre

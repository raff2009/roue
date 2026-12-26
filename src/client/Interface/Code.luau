--!strict
-- L'onglet CODE : six grosses cases et un bouton VALIDER. Le serveur vérifie le code ; le jeu ne connaît aucun code ici.
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Code = {}
local N = 6 -- chiffres d'un code

function Code.construire(parent: Frame): any
	local z = Kit.cadre(parent, UDim2.fromScale(0.5, 0.5), D2(620, 360), { Name = "Milieu", AnchorPoint = V2(0.5, 0.5) })
	Kit.texte(z, "Écris un code à 6 chiffres pour recevoir une récompense.", 21, { x = "c", plis = true, couleur = C.TexteDoux, dim = D(1, 0, 0, 56) })
	-- Les six cases, et un champ invisible posé dessus : on tape une seule fois, sur clavier comme sur téléphone.
	local rang = Kit.cadre(z, D(0.5, 0, 0, 66), D2(594, 116), { Name = "Cases", AnchorPoint = V2(0.5, 0) })
	Kit.liste(rang, "x", 12)
	local cases: { { f: Frame, t: TextLabel, bord: UIStroke, zoom: UIScale } } = {}
	for i = 1, N do
		local place = Kit.cadre(rang, nil, D2(89, 112), { LayoutOrder = i })
		local f = Kit.fond(place, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), C.Papier, 0, { AnchorPoint = V2(0.5, 0.5) })
		Kit.coins(f, 18)
		local bord = Kit.bord(f, C.Contour, 5, 0)
		Kit.degrade(f, 90, ColorSequence.new(Kit.BLANC, Color3.new(0.84, 0.84, 0.92)))
		cases[i] = { f = f, t = Kit.texte(f, "", 72, { x = "c", dim = UDim2.fromScale(1, 1), couleur = C.Encre }), bord = bord, zoom = Kit.neuf("UIScale", f, {}) }
	end
	local champ: TextBox = Kit.neuf("TextBox", z, { Name = "Champ", BackgroundTransparency = 1, Position = D(0.5, 0, 0, 60), AnchorPoint = V2(0.5, 0), Size = D2(610, 126), Text = "", PlaceholderText = "", TextTransparency = 1, ClearTextOnFocus = false, ZIndex = 5 })
	champ.TextSize = 20
	local message = Kit.texte(z, "", 23, { x = "c", plis = true, pos = D2(0, 194), dim = D(1, 0, 0, 56) })
	message.Name = "Message"
	local function dire(texte: string, couleur: Color3)
		message.Text, message.TextColor3 = texte, couleur
	end
	local attend = false
	local valider: Kit.Bouton
	local function peindre()
		local texte = champ.Text
		for i, c in cases do
			local x = string.sub(texte, i, i)
			if x ~= "" and c.t.Text ~= x then
				Kit.surgir(c.t)
			end
			c.t.Text = x
			c.bord.Color = if champ:IsFocused() and i == math.min(N, #texte + 1) then C.Or else C.Contour
		end
		valider.activer(#texte == N and not attend)
	end
	local function envoyer()
		if #champ.Text == N and not attend then
			attend = true
			dire("On vérifie…", C.TexteDoux)
			Reseau.Demande:FireServer("code", champ.Text)
			peindre()
		end
	end
	valider = Kit.bouton(z, { nom = "Valider", texte = "VALIDER", icone = "valide", style = "vert", taille = 34, tailleIcone = 48, rayon = 22, relief = 10, pos = D(0.5, 0, 1, -6), ancre = V2(0.5, 1), dim = D2(330, 84), action = envoyer })
	champ:GetPropertyChangedSignal("Text"):Connect(function()
		-- Seulement des chiffres, six au plus.
		local propre = string.sub(string.gsub(champ.Text, "%D", ""), 1, N)
		if propre ~= champ.Text then
			champ.Text = propre
			return
		end
		if #propre > 0 and not attend then
			dire("", C.Texte)
		end
		peindre()
	end)
	champ.Focused:Connect(peindre)
	champ.FocusLost:Connect(function(entree: boolean)
		peindre()
		if entree then
			envoyer()
		end
	end)
	local function trembler()
		if Kit.calme() then
			return
		end
		task.spawn(function()
			for i = 5, 0, -1 do
				Kit.anime(rang, { Position = D(0.5, (if i % 2 == 0 then 1 else -1) * i * 4, 0, 66) }, 0.05)
				task.wait(0.05)
			end
		end)
	end
	Contexte.sur("magasin_code", function(reponse: string, x: any)
		attend = false
		if reponse == "bon" then
			dire("BRAVO ! Regarde ce que tu as gagné.", C.VertClair)
			champ.Text = ""
			Kit.confettis(z, 40)
			Sons.jouer("ui_recompense")
		else
			dire(
				if reponse == "deja" then "Tu as déjà utilisé ce code."
					elseif reponse == "expire" then "Ce code est expiré."
					elseif reponse == "pause" then `Trop d'essais. Réessaie dans {Kit.duree(tonumber(x) or 60)}.`
					else "Ce code n'existe pas. Vérifie les chiffres.",
				C.OrClair
			)
			trembler()
			Sons.jouer("ui_refus")
		end
		peindre()
	end)
	peindre()
	return {
		ouvrir = function()
			dire("", C.Texte)
			-- Sur clavier, on peut taper tout de suite.
			if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled and not Kit.manette() then
				task.delay(0.25, function()
					if Contexte.pageOuverte == "code" then
						champ:CaptureFocus()
					end
				end)
			end
		end,
		fermer = function()
			champ:ReleaseFocus()
		end,
		premier = function(): GuiObject
			return champ
		end,
	}
end

return Code

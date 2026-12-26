--!strict
-- « Objet mythique ! » : l'écran devient noir, un éclair tombe, l'objet apparaît en 3D au ralenti, puis son nom claque.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Noms = require(Vertige.Config.Noms)
local Apercu = require(script.Parent.Apercu)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Mythique = {}
Mythique.enCours = false

local tour = 0

-- Un éclair : une ligne brisée du haut de l'écran jusqu'au milieu, avec une branche.
local function eclair(parent: Frame, epais: number, couleur: Color3)
	local f = Kit.cadre(parent, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), { Name = "Eclair", ZIndex = 3 })
	local x, y = 0.5 + (math.random() - 0.5) * 0.3, 0
	for i = 1, 9 do
		local nx, ny = 0.5 + (x - 0.5) * 0.7 + (math.random() - 0.5) * 0.07, i / 9 * 0.52
		local a, b = UDim2.fromScale(x, y), UDim2.fromScale(nx, ny)
		Kit.ligne(f, a, b, couleur, epais * 3)
		Kit.ligne(f, a, b, Color3.new(1, 1, 1), epais)
		if i == 4 or i == 6 then
			Kit.ligne(f, b, UDim2.fromScale(nx + (math.random() - 0.5) * 0.22, ny + 0.12), couleur, epais)
		end
		x, y = nx, ny
	end
	task.delay(0.09, function()
		f.Visible = false
		task.wait(0.05)
		f.Visible = f.Parent ~= nil
		task.wait(0.07)
		f:Destroy()
	end)
end

-- Joue toute la scène, puis rend la main.
function Mythique.jouer(id: string)
	local o = Butin.Objets[id]
	if not o then
		return
	end
	tour += 1
	local moi = tour
	Mythique.enCours = true
	local couleur = Butin.Couleurs[o.rarete]
	local page, racine = Kit.page("Mythique", 70, true)
	local noir = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Kit.NOIR, 1, { Name = "Noir" })
	local rayons = Kit.rayons(racine, math.floor(math.max(Kit.large, Kit.haut) * 1.4), couleur, 1, UDim2.fromScale(0.5, 0.45))
	rayons.ZIndex = 1
	-- La lueur : des ronds de plus en plus petits, presque transparents, qui s'additionnent en douceur.
	local ronds: { Frame } = {}
	for i = 1, 14 do
		local d = 640 * (1 - (i - 1) / 14)
		local r = Kit.fond(racine, UDim2.fromScale(0.5, 0.45), D2(d, d), couleur, 1, { Name = "Lueur", AnchorPoint = V2(0.5, 0.5) })
		Kit.coins(r, 320)
		table.insert(ronds, r)
	end
	local clic = false
	local zone = Kit.neuf("TextButton", racine, { Name = "Zone", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = D(-0.5, 0, -0.5, 0), Size = UDim2.fromScale(2, 2), ZIndex = 1 })
	zone.Activated:Connect(function()
		clic = true
	end)
	Kit.viser(zone)
	local cadre = Kit.cadre(racine, UDim2.fromScale(0.5, 0.45), D2(math.min(620, Kit.large - 40), math.min(470, Kit.haut * 0.72)), { Name = "Objet", AnchorPoint = V2(0.5, 0.5), ZIndex = 4, Visible = false })
	local zoom = Kit.neuf("UIScale", cadre, { Scale = 0.2 })
	local vue = Apercu.creer(cadre, D2(0, 0), D(1, 0, 1, -24))
	vue.o.Active = false -- un clic sur l'objet compte aussi comme « continuer »
	vue.montrer(id)
	local texte = Kit.cadre(racine, UDim2.fromScale(0.5, 0.86), D2(1000, 130), { AnchorPoint = V2(0.5, 0.5), Name = "Texte", ZIndex = 5, Visible = false })
	local zoomTexte = Kit.neuf("UIScale", texte, {})
	Kit.texte(texte, `{Kit.maj(Noms.Raretes[o.rarete])} !`, 30, { x = "c", couleur = couleur:Lerp(Kit.BLANC, 0.35), pos = D2(0, -6), dim = D(1, 0, 0, 36) })
	Kit.texte(texte, Kit.maj(o.nom), math.floor(58 * math.min(1, Kit.large / 1100)), { x = "c", couleur = C.OrClair, pos = D2(0, 28), dim = D(1, 0, 0, 70) })
	local suite = Kit.texte(racine, "Touche pour continuer", 20, { x = "c", couleur = C.TexteDoux, pos = D(0.5, 0, 1, -12), ancre = V2(0.5, 1), dim = D2(300, 26), z = 5 })
	suite.Visible = false
	local blanc = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Color3.new(1, 1, 1), 1, { Name = "Blanc", ZIndex = 8 })

	local reduit = Contexte.options.flashs == true
	Kit.anime(noir, { BackgroundTransparency = 0 }, 0.55, Enum.EasingStyle.Sine)
	Sons.jouer("serum_gronde", nil, 0.7)
	local etapes: { { a: number, f: () -> () } } = {
		{ a = 0.85, f = function()
			eclair(racine, 1.5, couleur)
			Sons.jouer("serum_eclair", nil, 0.5, 1.2)
		end },
		{ a = 1.25, f = function()
			eclair(racine, 3, couleur)
			Sons.jouer("serum_eclair", nil, 1, 0.9)
			blanc.BackgroundTransparency = if reduit then 0.8 else 0.3
			Kit.anime(blanc, { BackgroundTransparency = 1 }, 0.4)
			-- L'objet sort de l'éclair : il tourne vite, puis de plus en plus lentement.
			cadre.Visible = true
			Kit.anime(zoom, { Scale = 1 }, 1.6, Enum.EasingStyle.Quint)
			for _, r in ronds do
				Kit.anime(r, { BackgroundTransparency = 0.965 }, 0.8)
			end
			vue.elancer(9)
			Kit.anime(rayons, { ImageTransparency = 0.45 }, 0.8)
		end },
		{ a = 2.75, f = function()
			texte.Visible = true
			zoomTexte.Scale = 1.5
			Kit.anime(zoomTexte, { Scale = 1 }, 0.3, Enum.EasingStyle.Quint)
			Sons.jouer("serum_trouve")
			Kit.confettis(racine, 70)
		end },
	}
	local t, i, vite = 0, 1, 1
	while moi == tour and page.Parent do
		local dt = math.min(task.wait(), 0.1)
		t += dt * vite
		vue.avancer(dt)
		while etapes[i] and t >= etapes[i].a do
			etapes[i].f()
			i += 1
		end
		if clic then
			clic = false
			if t > 3.3 then
				break
			end
			vite = 2.4 -- un clic accélère, sans rien couper
		end
		if t > 3.6 then
			suite.Visible = true
			Kit.effacer(suite, 0.25 + 0.25 * math.sin(t * 3))
		end
		if t > 14 then
			break
		end
	end
	vue.montrer(nil)
	page:Destroy()
	if moi == tour then
		Mythique.enCours = false
	end
end
function Mythique.arreter()
	tour += 1
	Mythique.enCours = false
end
Contexte.sur("ecran", function(nom: string)
	if nom ~= "resultats" and nom ~= "menu" then
		Mythique.arreter()
	end
end)

return Mythique

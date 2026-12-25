--!strict
-- « Tu as trouvé un sérum » : la mallette en plein écran, puis le nom du titan en grand.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Formes = require(Vertige.Config.Formes)
local Noms = require(Vertige.Config.Noms)
local Butin = require(Vertige.Config.Boutique)
local Config = require(Vertige.Config.Sons)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Camera = require(script.Parent.Parent.Camera)
local Mallette = require(script.Parent.Parent.Mallette)
local Sons = require(script.Parent.Parent.Sons)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Serum = {}

local page: ScreenGui
local vues: { [string]: any } = {}
local tour = 0
local clic = false
Serum.enCours = false

-- Joue toute la scène, puis rend la main. `quantite` : combien de ce sérum le joueur a maintenant.
function Serum.jouer(id: string, quantite: number)
	tour += 1
	local moi = tour
	Serum.enCours, clic = true, false
	local avant = Camera.libre
	local musique = Sons.actuelle()
	page.Enabled = true
	local noir: Frame = vues.noir
	noir.BackgroundTransparency = 1
	vues.texte.Visible, vues.suite.Visible, vues.bandes.Visible = false, false, true
	Kit.viser(vues.zone)
	-- L'écran s'assombrit, la musique se coupe.
	Sons.musique(nil)
	Kit.anime(noir, { BackgroundTransparency = 0 }, 0.7, Enum.EasingStyle.Sine)
	task.wait(0.75)
	local scene = Mallette.creer(id)
	Sons.musique("serum")
	local T = Mallette.TEMPS
	local t, vite = 0, 1
	Camera.libre = function(): (CFrame, number)
		return scene.camera(t)
	end
	Kit.anime(noir, { BackgroundTransparency = 1 }, 0.9, Enum.EasingStyle.Sine)
	local nomme, fin = false, nil :: number?
	while moi == tour do
		local dt = math.min(task.wait(), 0.1)
		if clic then
			clic = false
			if nomme then
				if t > T.nom + 0.9 then
					break
				end
			else
				vite = 2.4 -- un clic accélère la scène, sans la couper
			end
		end
		t += dt * vite
		scene.avancer(t, dt)
		if t >= T.nom and not nomme then
			nomme, vite, fin = true, 1, t + 12
			local rarete = Formes.Formes[id].rarete
			local couleur = Butin.Couleurs[rarete]
			vues.nom.Text = Kit.maj(Noms.Titans[id].nom)
			vues.rare.Text, vues.rare.TextColor3 = `SÉRUM {Kit.maj(Noms.Raretes[rarete])}`, couleur
			vues.combien.Text = if quantite > 1 then `Tu en as maintenant {quantite}` else "Nouveau sérum dans ton inventaire"
			vues.texte.Visible = true
			vues.zoom.Scale = 1.5
			Kit.anime(vues.zoom, { Scale = 1 }, 0.3, Enum.EasingStyle.Quint)
			for _, o in { vues.nom, vues.rare, vues.combien } do
				o.TextTransparency = 1
				Kit.anime(o, { TextTransparency = 0 }, 0.25)
			end
			Sons.jouer("serum_trouve")
			Camera.secouer(1.1)
		end
		if nomme and t > T.nom + 1.2 then
			vues.suite.Visible = true
			vues.suite.TextTransparency = 0.25 + 0.25 * math.sin(t * 3)
		end
		if fin and t > fin then
			break
		end
	end
	if moi == tour then
		Kit.anime(noir, { BackgroundTransparency = 0 }, 0.35)
		task.wait(0.4)
	end
	scene.detruire()
	if Camera.libre and moi == tour then
		Camera.libre = avant
	end
	vues.texte.Visible, vues.suite.Visible, vues.bandes.Visible = false, false, false
	if moi == tour then
		Sons.musique(if musique == nil or Config.Musiques[musique].une then "lobby" else musique)
		Kit.anime(noir, { BackgroundTransparency = 1 }, 0.4)
		task.wait(0.3)
		page.Enabled, Serum.enCours = false, false
	end
end
-- Coupe la scène, par exemple si la partie suivante commence.
function Serum.arreter()
	if Serum.enCours then
		tour += 1
		page.Enabled, Serum.enCours = false, false
	end
end

function Serum.demarrer()
	local racine: Frame
	page, racine = Kit.page("Serum", 70, false)
	vues.bandes = Kit.cadre(racine, D(-0.5, 0, 0, 0), UDim2.fromScale(2, 1), { Name = "Bandes" })
	for i = 0, 1 do -- bandes noires de cinéma
		Kit.fond(vues.bandes, UDim2.fromScale(0, i), D(1, 0, 0.09, 0), Kit.NOIR, 0, { AnchorPoint = V2(0, i) })
	end
	vues.texte = Kit.cadre(racine, UDim2.fromScale(0.5, 0.8), D2(1100, 170), { AnchorPoint = V2(0.5, 0.5), Name = "Texte" })
	vues.zoom = Kit.neuf("UIScale", vues.texte, {})
	vues.rare = Kit.texte(vues.texte, "", 24, { titre = true, x = "c", pos = D2(0, 0), dim = D(1, 0, 0, 30), contour = 0.3 })
	vues.nom = Kit.texte(vues.texte, "", 78, { titre = true, x = "c", couleur = C.OrClair, pos = D2(0, 28), dim = D(1, 0, 0, 92), contour = 0.2 })
	vues.combien = Kit.texte(vues.texte, "", 20, { x = "c", pos = D2(0, 122), dim = D(1, 0, 0, 28), contour = 0.3 })
	vues.suite = Kit.texte(racine, "Continuer", 18, { titre = true, x = "c", couleur = C.TexteDoux, pos = D(0.5, 0, 1, -14), ancre = V2(0.5, 1), dim = D2(300, 26) })
	vues.noir = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Kit.NOIR, 1, { Name = "Noir", ZIndex = 5 })
	-- Tout l'écran est un bouton : clic, doigt ou manette.
	vues.zone = Kit.neuf("TextButton", racine, { Name = "Zone", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = D(-0.5, 0, -0.5, 0), Size = UDim2.fromScale(2, 2), ZIndex = 6 })
	vues.zone.Activated:Connect(function()
		clic = true
	end)
	Kit.selonEcran(function()
		local k = math.min(1, (Kit.large - 40) / 1100)
		vues.nom.TextSize = math.floor(78 * k)
	end)
	Contexte.sur("ecran", function(nom: string)
		if nom ~= "resultats" and nom ~= "menu" then
			Serum.arreter()
		end
	end)
end

return Serum

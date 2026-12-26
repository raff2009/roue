--!strict
-- L'ouverture d'un coffre : il tombe, il tremble de plus en plus fort, puis il s'ouvre et le lot en sort.
-- Plus le lot est rare, plus l'attente est belle : la lumière change de couleur à chaque palier. Un clic accélère tout.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Coffres = require(Vertige.Config.Coffres)
local Noms = require(Vertige.Config.Noms)
local Reseau = require(Vertige.Commun.Reseau)
local Coffre3D = require(script.Parent.Coffre3D)
local Confirmer = require(script.Parent.Confirmer)
local Kit = require(script.Parent.Kit)
local Lots = require(script.Parent.Lots)
local Mythique = require(script.Parent.Mythique)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Ouverture = {}
Ouverture.enCours = false

local tour = 0

-- id : le coffre. lot : ce que le serveur a déjà donné. L'animation ne décide de rien.
function Ouverture.jouer(id: string, lot: any)
	local fiche = Coffres.Liste[id]
	if not fiche or not lot then
		return
	end
	tour += 1
	local moi = tour
	Ouverture.enCours = true
	Kit.teindre("boutique")
	local rang = table.find(Butin.Raretes, lot.rarete or "commun") or 1
	local couleur = Lots.couleur(lot)
	local reduit = Contexte.options.flashs == true
	local page, racine = Kit.page("Ouverture", 62, true)
	local fond = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Color3.fromHex("1B1440"), 1, { Name = "Fond", Active = true })
	Kit.motif(fond, 0.94, nil, 0)
	local halo = Kit.cadre(racine, UDim2.fromScale(0.5, 0.5), D2(10, 10), { Name = "Halo", AnchorPoint = V2(0.5, 0.5) })
	local rayons = Kit.rayons(halo, math.floor(math.max(Kit.large, Kit.haut) * 1.5), Butin.Couleurs.commun, 0.55)
	local clic = false
	local zone = Kit.neuf("TextButton", racine, { Name = "Zone", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = D(-0.5, 0, -0.5, 0), Size = UDim2.fromScale(2, 2), SelectionImageObject = Kit.cadre(nil) })
	zone.Activated:Connect(function()
		clic = true
	end)
	Kit.viser(zone)
	local cote = math.min(560, Kit.haut * 0.86)
	local scene = Kit.cadre(racine, UDim2.fromScale(0.5, 0.52), D2(cote * 1.2, cote), { Name = "Scene", AnchorPoint = V2(0.5, 0.5), ZIndex = 3 })
	local coffre = Coffre3D.creer(scene, id, D2(0, 0), UDim2.fromScale(1, 1))
	coffre.tourner(0)
	local blanc = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Kit.BLANC, 1, { Name = "Blanc", ZIndex = 9 })
	Kit.anime(fond, { BackgroundTransparency = 0.06 }, 0.2)

	-- Il tombe et rebondit.
	Sons.jouer("ui_ouvre")
	scene.Position = UDim2.fromScale(0.5, -0.4)
	Kit.anime(scene, { Position = UDim2.fromScale(0.5, 0.52) }, 0.45, Enum.EasingStyle.Bounce)
	local t, vite, dernier = 0, 1, os.clock()
	-- Avance le temps d'une image. Faux si la scène a été coupée.
	local function image(): boolean
		task.wait()
		local maintenant = os.clock()
		local dt = math.min(maintenant - dernier, 0.1) * vite
		dernier = maintenant
		t += dt
		if clic then
			clic, vite = false, 3
		end
		coffre.avancer(dt)
		return moi == tour and page.Parent ~= nil
	end
	local vivant = true
	while vivant and t < 0.5 do
		vivant = image()
	end
	-- Il tremble : un palier par rareté, jusqu'à celle du lot.
	for palier = 1, rang do
		if not vivant then
			break
		end
		local teinte = Butin.Couleurs[Butin.Raretes[palier]]
		rayons.ImageColor3 = teinte
		rayons.ImageTransparency = 0.62 - palier * 0.07
		Kit.anime(halo, { Size = D2(10, 10) }, 0.1)
		if palier > 1 then
			blanc.BackgroundColor3 = teinte
			blanc.BackgroundTransparency = if reduit then 0.9 else 0.62
			Kit.anime(blanc, { BackgroundTransparency = 1 }, 0.3)
		end
		Sons.jouer("ui_carte", nil, 0.6 + palier * 0.1, 0.8 + palier * 0.14)
		local fin = t + 0.3 + palier * 0.07
		local debut = t
		while vivant and t < fin do
			local u = (t - debut) / (fin - debut)
			coffre.secouer(if Kit.calme() then 0.15 else math.sin(u * math.pi) * (0.3 + palier * 0.16))
			vivant = image()
		end
		coffre.secouer(0)
	end
	-- Il s'ouvre.
	if vivant then
		Sons.jouer("ui_retourne", nil, 1, 0.8)
		blanc.BackgroundColor3 = Kit.BLANC
		blanc.BackgroundTransparency = if reduit then 0.85 else 0.25
		Kit.anime(blanc, { BackgroundTransparency = 1 }, 0.5)
		rayons.ImageColor3 = couleur
		rayons.ImageTransparency = 0.12
		local debut = t
		while vivant and t < debut + 0.4 do
			local u = math.clamp((t - debut) / 0.4, 0, 1)
			local r = 1 + 2.7 * (u - 1) ^ 3 + 1.7 * (u - 1) ^ 2 -- dépasse un peu, puis revient
			coffre.ouvrir(104 * r)
			vivant = image()
		end
	end
	-- Un mythique a droit à sa propre scène.
	if vivant and lot.genre == "objet" and lot.rarete == "mythique" and not lot.doublon then
		page.Enabled = false
		Mythique.jouer(lot.id)
		vivant = moi == tour and page.Parent ~= nil
		page.Enabled = true
	end
	if vivant then
		-- Le lot sort du coffre, sur une grande carte.
		Kit.anime(scene, { Position = UDim2.fromScale(0.5, 0.66) }, 0.35)
		local carte = Kit.carte(racine, UDim2.fromScale(0.5, 0.6), D2(270, 318), couleur, { rayon = 26, contour = 6, motif = true, props = { Name = "Lot", AnchorPoint = V2(0.5, 0.5), ZIndex = 5 } })
		if rang >= 4 then
			Kit.rayons(carte, 330, C.OrClair, 0.4, UDim2.fromScale(0.5, 0.4))
		end
		local zoom = Kit.neuf("UIScale", carte, { Scale = 0.1 })
		Kit.anime(zoom, { Scale = math.min(1, Kit.haut / 640) }, 0.42, Enum.EasingStyle.Back)
		Kit.anime(carte, { Position = UDim2.fromScale(0.5, 0.41) }, 0.42, Enum.EasingStyle.Back)
		local bande = Kit.fond(carte, D2(0, 0), D(1, 0, 0, 42), C.Contour, 0.4, { ZIndex = 2 })
		Kit.coins(bande, 24)
		Kit.texte(bande, Kit.maj(Noms.Raretes[lot.rarete or "commun"]), 25, { x = "c", dim = UDim2.fromScale(1, 1) })
		local nom = Confirmer.lot(carte, lot, D(0.5, -80, 0, 50), D2(160, 160))
		Kit.texte(carte, nom, 25, { x = "c", plis = true, pos = D(0, 10, 1, -100), dim = D(1, -20, 0, 60), z = 3 })
		Kit.texte(carte, if lot.doublon then `Déjà à toi : +{Kit.nombre(lot.doublon)} pièces` elseif lot.genre == "objet" then "NOUVEAU SKIN" elseif lot.genre == "potion" then "Bois-la dans l'inventaire" else "", 18, { x = "c", couleur = C.OrClair, pos = D(0, 6, 1, -40), dim = D(1, -12, 0, 28), z = 3 })
		Sons.jouer(if rang >= 4 then "ui_double" else "ui_recompense")
		if rang >= 3 then
			Kit.confettis(racine, 24 + rang * 12)
		end
		local fini = false
		local bas = Kit.cadre(racine, D(0.5, 0, 1, -22), D2(math.min(620, Kit.large - 40), 78), { Name = "Boutons", AnchorPoint = V2(0.5, 1), ZIndex = 6 })
		local ok = Kit.bouton(bas, { nom = "Super", texte = "SUPER !", style = "vert", taille = 30, rayon = 20, relief = 9, dim = D(0.5, -8, 1, 0), action = function()
			fini = true
		end })
		Kit.bouton(bas, { nom = "Encore", texte = Kit.nombre(fiche.prix), icone = fiche.icone, style = "or_", taille = 27, tailleIcone = 56, rayon = 20, relief = 9, pos = D(0.5, 8, 0, 0), dim = D(0.5, -8, 1, 0), action = function()
			fini = true
			local a = Contexte.profil and Contexte.profil[fiche.monnaie] or 0
			if a < fiche.prix then
				Confirmer.manque(fiche.monnaie, fiche.prix - a)
			else
				Reseau.Demande:FireServer("coffre", id)
			end
		end })
		Kit.surgir(bas)
		Kit.viser(ok.o)
		vite = 1
		while vivant and not fini do
			vivant = image()
			vite = 1
		end
	end
	page:Destroy()
	if moi == tour then
		Ouverture.enCours = false
	end
end
function Ouverture.arreter()
	tour += 1
	Ouverture.enCours = false
end

function Ouverture.demarrer()
	Contexte.sur("magasin_coffre", function(id: string, lot: any)
		if Contexte.ecran == "menu" then
			Ouverture.jouer(id, lot)
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		if nom ~= "menu" then
			Ouverture.arreter()
		end
	end)
end

return Ouverture

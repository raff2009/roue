--!strict
-- L'inventaire : les sérums en 3D, et l'équipement gagné en mission.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Butin = require(Vertige.Config.Boutique)
local Formes = require(Vertige.Config.Formes)
local Raids = require(Vertige.Config.Raids)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Modeles = require(script.Parent.Parent.Modeles) :: any
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Inventaire = {}

local TYPES = { { "lames", "LAMES" }, { "reservoir", "RÉSERVOIR" }, { "bobine", "BOBINES" }, { "cape", "CAPE" } }
local EFFETS = { lames = "de solidité", reservoir = "de gaz", bobine = "de portée des câbles" }
Inventaire.EFFETS = EFFETS

-- Montre un sérum en 3D dans un cadre, il tourne doucement quand la page est ouverte.
local tournants: { [ViewportFrame]: BasePart } = {}
function Inventaire.fiole(parent: Instance, id: string, pos: UDim2, dim: UDim2): ViewportFrame
	local v = Kit.neuf("ViewportFrame", parent, {
		Position = pos, Size = dim, BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 158), LightColor = Color3.fromRGB(255, 240, 224), LightDirection = Vector3.new(-0.6, -0.8, -0.7),
	})
	v:SetAttribute("Vue", "serum_" .. id)
	local cam = Kit.neuf("Camera", v, { FieldOfView = 26, CFrame = CFrame.lookAt(Vector3.new(0, 0, 10.4), Vector3.zero) })
	v.CurrentCamera = cam
	task.spawn(function()
		local p = Modeles.serum(id, 4)
		p.CFrame = CFrame.Angles(0, 0, math.rad(-14))
		p.Parent = v
		tournants[v] = p
		v.Destroying:Connect(function()
			tournants[v] = nil
		end)
	end)
	return v
end

local function serums(parent: Frame): any
	local cartes: { [string]: any } = {}
	local z = Kit.defile(parent, D2(0, 0), D(1, 0, 1, -58), "x")
	Kit.liste(z, "x", 10)
	Kit.marges(z, 2, 2)
	for i, id in Formes.Ordre do
		local f = Formes.Formes[id]
		local existe = f.modele ~= nil
		local c = Kit.fond(z, nil, D(0.2, -10, 1, -8), C.FondClair, 0.1, { LayoutOrder = i, Name = id })
		Kit.neuf("UISizeConstraint", c, { MinSize = V2(176, 0) })
		Kit.coins(c, 8)
		local bord = Kit.bord(c, C.Bord, 1.2, 0.4)
		local rarete = Butin.Couleurs[f.rarete]
		local lueur = Kit.fond(c, D2(0, 0), D(1, 0, 0.56, 0), rarete, 0)
		Kit.coins(lueur, 8)
		Kit.fondu(lueur, 90, 0.78, 1)
		local v = Inventaire.fiole(c, id, D2(6, 6), D(1, -12, 1, -164))
		Kit.texte(c, Noms.Titans[id].nom, 18, { titre = true, x = "c", pos = D(0, 6, 1, -156), dim = D(1, -12, 0, 24), coupe = true })
		Kit.texte(c, Noms.Raretes[f.rarete], 14, { x = "c", couleur = rarete, pos = D(0, 6, 1, -133), dim = D(1, -12, 0, 18) })
		Kit.texte(c, `{Noms.Titans[id].fort}\n{Noms.Titans[id].A}, {Noms.Titans[id].E}`, 14, { x = "c", y = "h", couleur = C.TexteDoux, pos = D(0, 6, 1, -112), dim = D(1, -12, 0, 38) })
		local b = Kit.bouton(c, { nom = "Equiper", texte = "ÉQUIPER", taille = 16, marge = 4, pos = D(0, 8, 1, -8), ancre = V2(0, 1), dim = D(1, -16, 0, 42), action = function()
			Reseau.Demande:FireServer("serum", id)
		end })
		local cadenas = Kit.icone(c, "cadenas", 44, Color3.fromRGB(196, 198, 204), 2.6, D(0.5, 0, 0.5, -82), V2(0.5, 0.5))
		cartes[id] = { bouton = b, bord = bord, vue = v, cadenas = cadenas, existe = existe }
	end
	local pied = Kit.texte(parent, "", 15, { couleur = C.TexteDoux, pos = D(0, 4, 1, -48), dim = D(1, -8, 0, 44), plis = true })
	return {
		peindre = function(p: any)
			for id, c in cartes do
				local a = c.existe and p.serums[id] == true
				local porte = a and p.serum == id
				c.cadenas.Visible = not a
				c.vue.ImageColor3 = if a then Color3.new(1, 1, 1) else Color3.fromRGB(70, 70, 76)
				c.bord.Color = if porte then C.Rouge else C.Bord
				c.bord.Transparency = if porte then 0 else 0.4
				c.bouton.nommer(if not c.existe then "MODÈLE À FOURNIR" elseif porte then "ÉQUIPÉ" elseif a then "ÉQUIPER" else "À GAGNER EN RAID")
				c.bouton.activer(a and not porte)
				c.bouton.choisir(porte)
			end
			pied.Text = `Un sérum se gagne en battant son boss en raid, jamais en l'achetant. Au bout de {Raids.Garantie} raids gagnés sans sérum, le suivant est offert ({p.pitie}/{Raids.Garantie}).`
		end,
	}
end

local function equipement(parent: Frame): any
	local colonnes: { [string]: any } = {}
	for i, t in TYPES do
		local type_ = t[1]
		local c = Kit.cadre(parent, D((i - 1) / 4, (i - 1) * 4, 0, 0), D(0.25, -12, 1, 0))
		Kit.icone(c, type_, 24, C.Rouge, 1.9, D2(2, 0))
		Kit.texte(c, t[2], 17, { titre = true, pos = D2(34, 0), dim = D(1, -34, 0, 24) })
		local z = Kit.defile(c, D2(0, 32), D(1, 0, 1, -32))
		Kit.liste(z, "y", 6)
		Kit.marges(z, 2, 2)
		colonnes[type_] = z
	end
	-- Du plus rare au plus simple.
	local rang: { [string]: number } = {}
	for i, r in Butin.Raretes do
		rang[r] = i
	end
	local ordre = {}
	for id in Butin.Objets do
		table.insert(ordre, id)
	end
	table.sort(ordre, function(a: string, b: string): boolean
		local x, y = rang[Butin.Objets[a].rarete], rang[Butin.Objets[b].rarete]
		return if x == y then a < b else x < y
	end)
	return {
		peindre = function(p: any)
			for _, z in colonnes do
				Kit.vider(z)
			end
			for i, id in ordre do
				local o = Butin.Objets[id]
				local a, porte = p.objets[id] == true, p.equipe[o.type] == id
				local b = Kit.bouton(colonnes[o.type], { nom = id, ordre = i, dim = D(1, -8, 0, 62), action = function()
					Reseau.Demande:FireServer("equiper", id)
				end })
				Kit.coins(Kit.fond(b.o, D2(0, 10), D(0, 4, 1, -20), Butin.Couleurs[o.rarete], if a then 0 else 0.6), 2)
				local x = 14
				if o.couleur then
					local e = Kit.fond(b.o, D(0, 14, 0.5, 0), D2(26, 34), o.couleur, if a then 0 else 0.6, { AnchorPoint = V2(0, 0.5) })
					Kit.coins(e, 4)
					Kit.bord(e, C.Bord, 1, 0.3)
					x = 50
				end
				Kit.texte(b.o, if a then o.nom else "À découvrir", 16, { titre = true, couleur = if a then C.Texte else C.TexteDoux, pos = D2(x, 8), dim = D(1, -x - 28, 0, 22), coupe = true })
				local effet = if o.effet then `+{math.floor(o.effet * 100 + 0.5)} % {EFFETS[o.type]}` else "Couleur de ta cape"
				Kit.texte(b.o, if a then effet else Noms.Raretes[o.rarete], 14, { couleur = if a then C.TexteDoux else Butin.Couleurs[o.rarete], pos = D2(x, 31), dim = D(1, -x - 8, 0, 20), coupe = true })
				if porte then
					Kit.icone(b.o, "valide", 20, C.Bon, 2, D(1, -8, 0, 9), V2(1, 0))
				elseif not a then
					Kit.icone(b.o, "cadenas", 18, C.TexteDoux, 1.6, D(1, -8, 0, 10), V2(1, 0))
				end
				b.choisir(porte)
				b.activer(a and not porte)
			end
		end,
	}
end

function Inventaire.construire(parent: Frame): any
	local t = Kit.cadre(parent, D2(150, -46), D(1, -210, 0, 40), { Name = "Onglets" })
	Kit.liste(t, "x", 8)
	local pages: { [string]: any } = {}
	local boutons: { [string]: Kit.Bouton } = {}
	local actuel = "serums"
	local function montrer(nom: string)
		actuel = nom
		for n, p in pages do
			p.zone.Visible = n == nom
			boutons[n].choisir(n == nom)
		end
	end
	for i, o in { { "serums", "SÉRUMS", "serum" }, { "equipement", "ÉQUIPEMENT", "lames" } } do
		boutons[o[1]] = Kit.bouton(t, { nom = "Onglet_" .. o[1], texte = o[2], icone = o[3], taille = 17, tailleIcone = 22, marge = 12, ordre = i, dim = D2(if i == 1 then 122 else 160, 38), action = function()
			montrer(o[1])
		end })
		local zone = Kit.cadre(parent, D2(0, 6), D(1, 0, 1, -6), { Name = o[1] })
		pages[o[1]] = { zone = zone, vue = if i == 1 then serums(zone) else equipement(zone) }
	end
	local function peindre()
		if Contexte.profil then
			for _, p in pages do
				p.vue.peindre(Contexte.profil)
			end
		end
	end
	Contexte.sur("profil", peindre)
	Contexte.sur("image", function(dt: number)
		if Contexte.ecran == "menu" and parent.Visible and actuel == "serums" then
			for _, p in tournants do
				p.CFrame *= CFrame.Angles(0, dt * 0.7, 0)
			end
		end
	end)
	peindre()
	montrer("serums")
	return { premier = function()
		return boutons[actuel].o
	end }
end

return Inventaire

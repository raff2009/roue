--!strict
-- Titan Cuirassé, à l'écran : l'armure qui se fissure puis casse, la saisie et le lancer, la charge épaule en avant, le blindage.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Client = script.Parent.Parent
local Contexte = require(Client.Contexte)
local Effets = require(Client.Effets)
local Sons = require(Client.Sons)
local Pieces = require(Client.Pieces)
local Commun = require(script.Parent.Commun)
local Assaillant = require(script.Parent.Assaillant) :: any
local K = C.Capacites.cuirasse
local V = Vector3.new
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB
local M = { pouvoirs = {} } :: any
local PLAQUE = rgb(206, 184, 146)
local METAL = rgb(214, 206, 190)

-- Entre ses deux mains : là où pend celui qu'il tient.
local function prise(f: any): Vector3
	local l = f.corps.s.longueurs.main
	return (f.corps:os("poignetD") * V(0, -l * 0.55, 0) + f.corps:os("poignetG") * V(0, -l * 0.55, 0)) / 2
end
-- Celui qu'on tient suit les mains, image par image : la gorge dans les doigts, les pieds qui pendent et se débattent.
local function porter(f: any, x: any)
	local debut = os.clock()
	local de = CFrame.new(x.pos) * CFrame.Angles(0, x.lacet, 0)
	x.attache = function(): CFrame
		local t = os.clock() - debut
		local penche = CFrame.Angles(0.06 * math.sin(t * 7.1), 0, 0.09 * math.sin(t * 5.3))
		local cou = V(0, x.taille * 0.82, -x.taille * 0.03)
		local cf = CFrame.new(prise(f)) * CFrame.Angles(0, f.lacet + math.pi, 0) * penche * CFrame.new(-cou)
		return if t < 0.18 then de:Lerp(cf, Maths.doux(t / 0.18)) else cf
	end
end
M.porter = porter

function M.pouvoirs.Tenir(f: any, retard: number, userId: number, titanId: number, secondes: number)
	local x = Commun.cible(userId, titanId)
	if not x then
		return
	end
	f.tient = x
	porter(f, x)
	f.charge = { nom = "Tenir", mode = "libre", part = K.A.porteur, cap = true, debut = os.clock(), fin = os.clock() + secondes + 0.6 }
	Commun.jouer(f, "tenir_titan", 1, 0)
	local p = prise(f)
	Commun.impact(p, 1.2)
	Sons.titan("cuirasse", "effort", f.corps:os("tete").Position, 1)
	if f.moi then
		Contexte.dire("avis", "APPUIE ENCORE SUR A POUR LE JETER")
	end
	local prochain = 0
	Commun.effet(f, "tenir", function(t: number): boolean
		if f.tient ~= x or not x.attache then
			return false
		end
		if t > prochain then
			prochain = t + 0.4
			Effets.souffle("poussiere", prise(f), 2, 2)
		end
		return t < f.charge.fin
	end, function()
		if f.tient == x then
			f.tient = nil
			x.attache = nil
		end
	end)
	local _ = retard
end
-- A une deuxième fois : il le jette là où regarde la caméra.
function M.encore(f: any, touche: string): boolean
	if touche == "A" and f.tient then
		if f.charge and f.charge.nom == "Tenir" and os.clock() - f.charge.debut > 0.3 then
			Commun.F.envoyer(f, "A")
		end
		return true
	end
	return false
end
function M.pouvoirs.Jeter(f: any, retard: number, lacet: number, _userId: number)
	local rythme = Commun.F.rythme(f)
	local dans = 0.75 / rythme - retard
	f.vise = lacet
	f.charge = { nom = "Jeter", mode = "fixe", debut = os.clock(), fin = os.clock() + dans + 0.35 }
	Commun.jouer(f, "jeter_titan", rythme, retard)
	local x = f.tient
	Commun.retirer(f, "tenir")
	if x then
		porter(f, x)
	end
	-- Il pivote vers sa cible pendant l'élan.
	Commun.effet(f, "jeterTourne", function(_t: number, dt: number): boolean
		f.lacet += math.clamp(Maths.ecartAngle(f.lacet, lacet), -7 * dt, 7 * dt)
		return f.charge ~= nil and f.charge.nom == "Jeter"
	end, nil)
	Commun.apres(f, dans, function()
		local p = prise(f)
		if x then
			x.attache = nil
		end
		f.tient = nil
		Effets.onde(p, f.taille * 0.5, nil, 0.3)
		Effets.souffle("poussiere", p, 12, 3, Commun.avant(f))
		Sons.titan("cuirasse", "effort", f.corps:os("tete").Position, 1)
		Sons.jouer("lancer_bras", p, 1, 0.9)
		Contexte.dire("tremble", p, 0.9, 320)
	end)
end

-- Plaques qui ressortent sur les épaules, la poitrine et les avant-bras.
local function carapace(f: any): { Commun.Plaque }
	local s = f.corps.s
	local H = f.taille
	local liste: { Commun.Plaque } = {}
	local function ajouter(os_: string, cf: CFrame, t: Vector3)
		table.insert(liste, { os = os_, cf = cf, taille = t, depart = #liste * 0.03 })
	end
	for _, c in { "G", "D" } do
		local g = if c == "D" then 1 else -1
		local re, rc, rg = s.rayons[s.index["epaule" .. c]], s.rayons[s.index["coude" .. c]], s.rayons[s.index["genou" .. c]]
		for k = 0, 2 do
			ajouter("epaule" .. c, CFrame.new(g * re * 0.86, -H * (0.012 + 0.036 * k), 0) * CFrame.Angles(0, 0, g * 0.28), V(H * 0.012, H * 0.046, re * (1.7 - 0.3 * k)))
		end
		for k = 0, 2 do
			ajouter("coude" .. c, CFrame.new(g * rc * 0.95, -H * (0.02 + 0.034 * k), 0) * CFrame.Angles(0, 0, g * 0.18), V(H * 0.011, H * 0.042, rc * 1.4))
		end
		for k = 0, 1 do
			ajouter("genou" .. c, CFrame.new(0, -H * (0.02 + 0.05 * k), -rg * 0.92) * CFrame.Angles(0.16, math.pi / 2, 0), V(H * 0.011, H * 0.056, rg * 1.3))
		end
		for k = 0, 1 do
			local rb = s.rayons[s.index.buste]
			ajouter("buste", CFrame.new(g * H * 0.032, H * (0.052 - 0.045 * k), -rb * 0.96) * CFrame.Angles(0.12, math.pi / 2 - g * 0.25, 0), V(H * 0.012, H * 0.044, H * 0.056))
		end
	end
	return liste
end
function M.pouvoirs.Blindage(f: any, retard: number, duree: number)
	Commun.jouer(f, "durcir", 1.2, retard)
	Commun.plaques(f, "blindage", carapace(f), duree, { couleur = METAL, matiere = Enum.Material.Metal, reflet = 0.08, eclats = "etincelle", sons = 3 })
	Commun.halo(f, "blindageHalo", rgb(255, 214, 150), os.clock() + 1.1, function(t: number): number
		return 0.8 * math.clamp((f.tGeste + 1.1 - t) / 1.1, 0, 1)
	end)
	Sons.jouer("plaque", f.corps:os("buste").Position, 0.8, 0.9)
	Commun.apres(f, 0.55, function()
		Commun.ondes(f.pos, f.taille * 0.6, 2, 0.1, rgb(255, 224, 170), 0.5)
		Contexte.dire("tremble", f.pos, 0.6, 240)
	end)
end

function M.pouvoirs.Epaule(f: any, retard: number, duree: number)
	Assaillant.foncer(f, retard, duree, "epaule", K.E.vitesse)
end

-- L'armure : 2 = entière, 1 = fissurée, 0 = cassée.
function M.etat(f: any, cle: string, valeur: any)
	if cle ~= "armure" or valeur == f.stade then
		return
	end
	local pire = valeur < f.stade
	f.stade = valeur
	task.spawn(function()
		local peau = if valeur == 2 then nil elseif valeur == 1 then Pieces.peau("cuirasse_fissure") else Pieces.peau("cuirasse_brise")
		if f.stade == valeur and not f.corps.detruit then
			f.corps:habiller(peau)
		end
	end)
	if not pire then
		return
	end
	for _, nom in { "buste", "epauleG", "epauleD", "coudeG", "coudeD", "hancheG", "hancheD", "genouG", "genouD" } do
		local a, b, r = f.corps:capsule(f.corps.s.index[nom])
		for _ = 1, if valeur == 0 then 4 else 1 do
			local d = Maths.unite(V(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5), HAUT)
			Effets.gravats(a:Lerp(b, math.random()) + d * r, 2, f.taille * (if valeur == 0 then 0.032 else 0.018), 22, PLAQUE, Enum.Material.Slate)
		end
		Effets.souffle("poussiere", a:Lerp(b, 0.5), 2, 2)
	end
	local p = f.corps:os("buste").Position
	Sons.jouer(if valeur == 0 then "plaque" else "cristal_fissure", p, 1)
	if valeur == 0 then
		Sons.jouer("roche_broyee", p, 0.7)
		Effets.onde(p, f.taille * 0.5, PLAQUE, 0.4)
		Contexte.dire("tremble", p, 1, 300)
	end
	if f.moi then
		Contexte.dire("avis", if valeur == 0 then "ARMURE BRISÉE" else "L'ARMURE SE FISSURE")
	end
end
function M.fin(f: any)
	local x = f.tient
	f.tient = nil
	if x then
		x.attache = nil
	end
end

return M

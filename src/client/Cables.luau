--!strict
-- Les câbles à l'écran, pour tous les joueurs : une spirale qui avance, qui se tend d'un coup,
-- qui vibre, puis qui revient en ondulant s'enrouler sur le tambour. Aucune physique ici.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Cables)
local CV = require(Vertige.Config.Vol)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Contexte = require(script.Parent.Contexte)
local RenduTitans = require(script.Parent.RenduTitans)
local Cables = {}
local V = Vector3.new

type Trait = { points: { Attachment }, traits: { Beam }, tete: Model, n: number }
export type Cable = {
	etat: string, -- "vole", "tendu", "revient" ou "rate"
	hanche: () -> Vector3, but: () -> Vector3, bout: Vector3, t0: number, duree: number, tension: number, trait: Trait?, graine: number, chute: number,
	moi: number?, siffle: any, -- nos câbles : -1 à gauche, 1 à droite, et le bruit du grappin qui file
	rate: boolean?, -- parti dans le vide : le son du retour est différent
	sens: number, -- les deux câbles tournent en sens opposés
}
local liste: { [string]: Cable } = {}
Cables.liste = liste

local reserve: { Trait } = {}
local function neuf(): Trait
	local r = table.remove(reserve)
	if r then
		return r
	end
	local points: { Attachment }, traits: { Beam } = {}, {}
	for i = 0, C.SegmentsPres do
		local a = Instance.new("Attachment")
		a.Name = "Maille"
		a.Parent = workspace.Terrain
		points[i + 1] = a
	end
	for i = 1, C.SegmentsPres do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = points[i], points[i + 1]
		b.Width0, b.Width1 = C.Epaisseur, C.Epaisseur
		b.Color = if i % 2 == 0 then ColorSequence.new(C.Couleur, C.Reflet) else ColorSequence.new(C.Reflet, C.Couleur)
		b.Transparency = NumberSequence.new(0)
		b.FaceCamera = true
		b.Segments = C.Courbe
		b.LightInfluence = 0.7
		b.LightEmission = 0.18
		b.Enabled = false
		b.Parent = points[i]
		traits[i] = b
	end
	-- Le grappin : une pointe et deux crochets.
	local tete = Instance.new("Model")
	tete.Name = "Grappin"
	local corps = Effets.piece(V(0.34, 0.34, 1.3), CFrame.identity, Color3.fromRGB(196, 200, 206), Enum.Material.Metal)
	corps.Name = "Corps"
	corps.Parent = tete
	tete.PrimaryPart = corps
	for _, s in { -1, 1 } do
		local q = Effets.piece(V(0.16, 0.16, 0.9), CFrame.new(s * 0.3, 0, 0.1) * CFrame.Angles(0, s * 0.6, 0), Color3.fromRGB(150, 154, 160), Enum.Material.Metal)
		q.Parent = tete
	end
	return { points = points, traits = traits, tete = tete, n = C.SegmentsPres }
end
local function ranger(c: Cable)
	local t = c.trait
	if t then
		for _, b in t.traits do
			b.Enabled = false
		end
		t.tete.Parent = nil
		table.insert(reserve, t)
		c.trait = nil
	end
end

-- Le coup part : une flamme sort du lanceur, et une autre du canon de la poignée.
local function tirer(cle: string, h: Vector3, dir: Vector3)
	Effets.tir(h, dir, 1)
	local j = Players:GetPlayerByUserId(tonumber(string.sub(cle, 1, -2)) or 0)
	local perso = j and j.Character
	local eq = perso and perso:FindFirstChild("Equipement")
	if perso and eq and perso:GetAttribute("Arme") ~= "lances" then
		local cote = string.sub(cle, -1)
		local lame = eq:FindFirstChild("Lame" .. cote)
		local a, b = lame and lame:FindFirstChild("Base", true), lame and lame:FindFirstChild("Pointe", true)
		if a and b then
			local vers = Maths.unite((b :: Attachment).WorldPosition - (a :: Attachment).WorldPosition, dir)
			Effets.tir((a :: Attachment).WorldPosition, vers, 1)
		end
		Contexte.dire("tir", perso, cote)
	end
end

-- Le grappin part vers `but`. `rate` : il ne trouvera rien.
function Cables.lancer(cle: string, hanche: () -> Vector3, but: () -> Vector3, rate: boolean)
	local ancien = liste[cle]
	if ancien then
		if ancien.siffle then
			ancien.siffle.fermer()
		end
		ranger(ancien)
	end
	local d = (but() - hanche()).Magnitude
	liste[cle] = { etat = if rate then "rate" else "vole", hanche = hanche, but = but, bout = hanche(), t0 = os.clock(), duree = math.max(0.03, d / CV.VitesseGrappin), tension = 0, trait = neuf(), graine = math.random() * 6, chute = 0, sens = if string.sub(cle, -1) == "G" then 1 else -1 }
	local h = hanche()
	local c = liste[cle]
	tirer(cle, h, Maths.unite(but() - h, V(0, 0, -1)))
	c.moi = if string.sub(cle, 1, -2) == tostring(Players.LocalPlayer.UserId) then (if string.sub(cle, -1) == "G" then -1 else 1) else nil
	if c.moi then
		-- Les nôtres : la gauche s'entend à gauche, la droite à droite.
		Sons.cote("cable_part", c.moi, 1)
		c.siffle = Sons.boucle("cable_vol", function(): Vector3
			return c.bout
		end)
		c.siffle.regler(1, 1)
	else
		Sons.jouer("cable_part", hanche, 0.6)
	end
end
local function taire(c: Cable)
	if c.siffle then
		c.siffle.fermer()
		c.siffle = nil
	end
end

-- Éclats et son selon ce que le grappin touche.
local MATIERES: { [Enum.Material]: string } = {
	[Enum.Material.Wood] = "bois", [Enum.Material.WoodPlanks] = "bois", [Enum.Material.Metal] = "metal", [Enum.Material.DiamondPlate] = "metal", [Enum.Material.CorrodedMetal] = "metal",
	[Enum.Material.Grass] = "terre", [Enum.Material.LeafyGrass] = "terre", [Enum.Material.Ground] = "terre", [Enum.Material.Mud] = "terre", [Enum.Material.Sand] = "terre",
}
function Cables.matiere(m: Enum.Material?): string
	return m and MATIERES[m] or "pierre"
end
local ECLATS: { [string]: { couleur: Color3, sorte: string, son: string } } = {
	pierre = { couleur = Color3.fromRGB(176, 168, 154), sorte = "etincelle", son = "cable_pierre" },
	bois = { couleur = Color3.fromRGB(132, 92, 58), sorte = "poussiere", son = "cable_bois" },
	metal = { couleur = Color3.fromRGB(190, 194, 200), sorte = "etincelle", son = "cable_accroche" },
	terre = { couleur = Color3.fromRGB(104, 88, 62), sorte = "poussiere", son = "cable_bois" },
	titan = { couleur = Color3.fromRGB(230, 220, 212), sorte = "vapeur", son = "cable_chair" },
}

-- Le grappin se plante : la spirale se resserre, avec des étincelles.
function Cables.accrocher(cle: string, hanche: () -> Vector3, but: () -> Vector3, matiere: string?)
	local c = liste[cle]
	if not c then
		Cables.lancer(cle, hanche, but, false)
		c = liste[cle]
	end
	if c.etat == "tendu" then
		return
	end
	c.etat = "tendu"
	c.but = but
	c.bout = but()
	c.t0 = os.clock()
	local e = ECLATS[matiere or "pierre"] or ECLATS.pierre
	local vers = hanche() - c.bout
	if e.sorte == "etincelle" then
		Effets.souffle("etincelle", c.bout, 14, 1, vers)
	elseif e.sorte == "vapeur" then
		Effets.souffle("vapeur", c.bout, 5, 0.5, vers)
	else
		Effets.souffle("poussiere", c.bout, 3, 0.25, vers, e.couleur)
	end
	if matiere ~= "titan" then
		Effets.gravats(c.bout, 3, 0.35, 16, e.couleur, if matiere == "bois" then Enum.Material.Wood else Enum.Material.Slate)
	end
	taire(c)
	Sons.jouer(e.son, c.bout, if c.moi then 1 else 0.7, 1, if c.moi then 4 else 1)
	if c.moi then
		local cote = c.moi
		task.delay(C.TempsTension, function()
			if c.etat == "tendu" then
				Sons.cote("cable_tendu", cote, 1)
			end
		end)
	end
end

function Cables.lacher(cle: string)
	local c = liste[cle]
	if c and c.etat ~= "revient" then
		c.etat = "revient"
		c.t0 = os.clock()
		taire(c)
		local son = if c.rate then "cable_rate" else "cable_retour"
		if c.moi then
			Sons.cote(son, c.moi, 0.9)
		else
			Sons.jouer(son, c.hanche, 0.5)
		end
	end
end
function Cables.vider()
	for cle, c in liste do
		taire(c)
		ranger(c)
		liste[cle] = nil
	end
end

local GRAV = V(0, -1, 0)
local places: { Vector3 } = {} -- les points du câble en cours de dessin
function Cables.avancer(_dt: number)
	local cam = workspace.CurrentCamera
	local oeil = if cam then cam.CFrame.Position else Vector3.zero
	local t = os.clock()
	for cle, c in liste do
		local h = c.hanche()
		local age = t - c.t0
		local tension, vibre, retour = 0, 0, 0
		if c.etat == "vole" or c.etat == "rate" then
			local u = age / c.duree
			c.bout = h:Lerp(c.but(), math.min(u, 1))
			if c.etat == "rate" and u > 1 then
				-- Rien à portée : le grappin retombe, puis revient.
				c.chute = age - c.duree
				c.rate = true
				c.bout += GRAV * (60 * c.chute * c.chute)
				if c.chute > 0.28 then
					Cables.lacher(cle)
				end
			end
		elseif c.etat == "tendu" then
			c.bout = c.but()
			tension = Maths.freine(age / C.TempsTension)
			local v = math.max(0, age - C.TempsTension * 0.6)
			vibre = if v < C.DureeVibration * 3 then C.Vibration * math.exp(-v / C.DureeVibration * 2.4) * math.sin(v * 95) else 0
		else
			retour = age / C.TempsRetour
			if retour >= 1 then
				ranger(c)
				liste[cle] = nil
				continue
			end
		end
		local trait = c.trait :: Trait
		local bout = if c.etat == "revient" then c.bout:Lerp(h, Maths.doux(retour)) else c.bout
		local axe = bout - h
		local long = axe.Magnitude
		local dir = if long > 0.05 then axe / long else V(0, 0, -1)
		local droite = dir:Cross(V(0, 1, 0))
		droite = if droite.Magnitude > 0.05 then droite.Unit else V(1, 0, 0)
		local haut = droite:Cross(dir)
		local loin = (h - oeil).Magnitude > C.DistanceLoin -- nos câbles restent ronds même très longs
		local n = if loin then C.SegmentsLoin else C.SegmentsPres
		local temps = t + c.graine
		-- Les boucles restent proportionnées sur un câble court.
		local rayon = C.Rayon * math.min(1, long / 60) * (1 - 0.35 * retour)
		if c.etat == "vole" then
			-- Larges au départ, les boucles se resserrent quand le grappin approche.
			rayon *= 1 - (1 - C.Resserre) * math.clamp(age / c.duree, 0, 1)
		elseif c.etat == "tendu" then
			rayon *= C.Resserre
		end
		-- Des boucles vraiment rondes, serrées près de nous : chaque morceau est une courbe, jamais un trait droit.
		local lache = (1 - tension) * rayon
		local tours = math.min(C.Tours, long / 11, n / 4.2)
		for i = 0, n do
			local k = i / n
			local angle = 2 * math.pi * tours * k - C.VitesseSpirale * temps
			local s = if lache > 0.01 then k ^ C.Serre else k
			local ampleur = math.min(1, k * 7) * math.min(1, (1 - k) * 5) * lache
			local q = h + axe * s
			if ampleur > 0.001 then
				q += (droite * (math.cos(angle) * c.sens) + haut * math.sin(angle) - dir * (math.cos(angle) * C.Avance)) * ampleur
			end
			if vibre ~= 0 then
				q += haut * (math.sin(math.pi * k * 3) * vibre)
			end
			places[i + 1] = q
		end
		for i = 1, n + 1 do
			local a, b = places[math.max(1, i - 1)], places[math.min(n + 1, i + 1)]
			local x = Maths.unite(b - a, dir)
			local y = x:Cross(if math.abs(x.Y) > 0.95 then V(1, 0, 0) else V(0, 1, 0)).Unit
			trait.points[i].WorldCFrame = CFrame.fromMatrix(places[i], x, y)
		end
		local large = math.max(C.Epaisseur, (bout - oeil).Magnitude * 0.0011)
		local pres = math.max(C.Epaisseur, (h - oeil).Magnitude * 0.0011)
		for i, b in trait.traits do
			b.Enabled = i <= n
			if i <= n then
				local courbe = (places[i + 1] - places[i]).Magnitude * 0.36
				b.CurveSize0, b.CurveSize1 = courbe, courbe
				b.Width0 = pres + (large - pres) * ((i - 1) / n)
				b.Width1 = pres + (large - pres) * (i / n)
			end
		end
		if trait.tete.Parent == nil then
			trait.tete.Parent = Effets.dossier
		end
		trait.tete:PivotTo(CFrame.lookAt(bout, bout + dir))
	end
end

-- Sortie du câble sur l'équipement d'un joueur.
function Cables.hanche(perso: Model, cote: string): () -> Vector3
	local bec: BasePart? = nil
	return function(): Vector3
		if not bec or not bec.Parent then
			local eq = perso:FindFirstChild("Equipement")
			bec = eq and eq:FindFirstChild("Bec" .. cote) :: BasePart?
		end
		if bec then
			return bec.Position
		end
		local r = perso.PrimaryPart
		return if r then r.Position + V(if cote == "G" then -1 else 1, -0.8, 0) else Vector3.zero
	end
end

-- Câbles des autres joueurs.
function Cables.demarrer()
	Reseau.Cable.OnClientEvent:Connect(function(userId: number, cote: string, quoi: string, point: Vector3?, idTitan: number?, os_: number?)
		local cle = userId .. cote
		if quoi == "lache" then
			Cables.lacher(cle)
			return
		end
		local j = Players:GetPlayerByUserId(userId)
		local perso = j and j.Character
		if not perso or not point then
			return
		end
		local hanche = Cables.hanche(perso, cote)
		if quoi == "lance" then
			Cables.lancer(cle, hanche, function()
				return point
			end, false)
		elseif idTitan and os_ then
			Cables.accrocher(cle, hanche, function(): Vector3
				local t = RenduTitans.liste[idTitan]
				if t and not t.mort then
					return t.corps.monde[os_] * point
				end
				Cables.lacher(cle)
				return liste[cle].bout
			end, "titan")
		else
			Cables.accrocher(cle, hanche, function()
				return point
			end)
		end
	end)
	Players.PlayerRemoving:Connect(function(j: Player)
		Cables.lacher(j.UserId .. "G")
		Cables.lacher(j.UserId .. "D")
	end)
end

return Cables

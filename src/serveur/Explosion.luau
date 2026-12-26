--!strict
--!native
-- L'EXPLOSION DU TITAN COLOSSAL, côté serveur : ce qui est détruit, ce qui brûle, et les dégâts (réglages : Config/ColossalConfig).
-- Rien ne tombe avec la physique : chaque maison est remplacée par une ruine préparée d'avance, à l'instant où l'onde de choc la touche.
-- Restent debout : le grand mur, les limites, les points de départ, les caisses de gaz et de lames, l'objectif, et assez de murs et de troncs pour les câbles.
local CollectionService = game:GetService("CollectionService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.ColossalConfig)
local Fiches = require(Vertige.Commun.PiecesDecor)
local Palettes = require(Vertige.Commun.Palettes)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(Vertige.Maps.Kit) :: any
local Carte = require(script.Parent.Carte)
local Combat = require(script.Parent.Combat)
local Etat = require(script.Parent.Etat)
local Navigation = require(script.Parent.Navigation)
local Titans = require(script.Parent.Titans)
local Explosion = {}
local V = Vector3.new
local M = Enum.Material

local DECOMBRES = { "decombre_a", "decombre_b", "decombre_c" }
local RUINES = { "ruine_a", "ruine_b", "ruine_c" }
local GARDES = { ravitaillement = true, torche = true, pan_mur = true, pan_mur_b = true, fissure = true, mousse_mur = true, chaine = true } -- jamais touchés
local TISSUS = { Linge = true, Tente = true, Banniere = true, Moulin = true, Rotor = true } -- linge, tentes et bannières : soufflés près du centre, noircis plus loin
local HERBES = { [M.Grass] = true, [M.LeafyGrass] = true, [M.Ground] = true, [M.Mud] = true, [M.Sand] = true } :: { [Enum.Material]: boolean }

-- Un nombre toujours identique pour un même endroit : deux ruines voisines ne se ressemblent pas.
local function tirage(p: Vector3, i: number): number
	local n = math.sin(p.X * 12.9898 + p.Z * 78.233 + i * 37.719) * 43758.5453
	return n - math.floor(n)
end

-- Où le Colossal peut-il naître ? Les maisons ne gênent pas. Renvoie la place et le centre de l'explosion, ou nil si le grand mur est trop près.
function Explosion.place(p: Vector3, dir: Vector3): (Vector3?, Vector3?)
	local map = Carte.actuelle
	if not map then
		return nil, nil
	end
	local function libre(q: Vector3, marge: number): boolean
		return Maths.plat(q).Magnitude < map.rayonJeu - marge * 0.5 and Carte.grandMur(q) > marge
	end
	local function auSol(q: Vector3): Vector3
		return V(q.X, Navigation.sol(q.X, q.Z), q.Z)
	end
	local place: Vector3? = nil
	if libre(p, C.MarcheMur) then
		place = auSol(p)
	else
		for r = 20, C.Cherche, 20 do
			for k = 0, 15 do
				local a = k / 16 * math.pi * 2
				local q = p + V(math.cos(a), 0, math.sin(a)) * r
				if libre(q, C.MarcheMur) then
					place = auSol(q)
					break
				end
			end
			if place then
				break
			end
		end
	end
	if not place then
		return nil, nil
	end
	-- Devant lui si possible, sinon un peu sur le côté : jamais dans le grand mur.
	for _, a in { 0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, math.pi } do
		local q = place + (CFrame.Angles(0, a, 0) * dir) * C.Devant
		if libre(q, 34) then
			return place, auSol(q)
		end
	end
	return place, auSol(place + dir * 20)
end

-------------------------------------------------------------- Les remplacements
local compteur: any = nil
local function ruine(m: Model, cf: CFrame, f: any, e: number, niveau: number)
	compteur = compteur or Kit.nouveau("Ruines", 1)
	local nom = (if niveau == 1 then DECOMBRES else RUINES)[1 + math.floor(tirage(cf.Position, 1) * 2.999)]
	local g = Fiches[nom]
	local large, prof = (f.haut[1] - f.bas[1]) * e, (f.haut[3] - f.bas[3]) * e
	local k = math.clamp(math.sqrt(large * prof / ((g.haut[1] - g.bas[1]) * (g.haut[3] - g.bas[3]))), 0.75, 1.9)
	local t = Palettes.Groupes.brule[1 + math.floor(tirage(cf.Position, 2) * 2.999)]
	-- La plus grande largeur de la ruine suit celle de la maison.
	local tour = if (large > prof) == ((g.haut[1] - g.bas[1]) > (g.haut[3] - g.bas[3])) then 0 else math.pi / 2
	local r = Kit.modele(compteur, m.Parent, cf * CFrame.Angles(0, tour, 0), nom, { t = t, k = k }) :: Model
	r:SetAttribute("B", niveau)
	r:SetAttribute("BT", workspace:GetServerTimeNow())
end
local function noircir(m: Instance, part: number, couleur: Color3)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			p.Color = p.Color:Lerp(couleur, part)
		end
	end
end

-- Un modèle du décor est touché par l'onde. d : sa distance, en part du rayon.
local function toucher(m: Model, d: number)
	local nom, cf = m:GetAttribute("D") :: string, m:GetAttribute("C") :: CFrame
	local f = Fiches[nom]
	local e = (m:GetAttribute("E") or 1) :: number
	local niveau = if d < C.Pres then 1 elseif d < C.Milieu then 2 else 3
	if f.famille == "maison" then
		local info = Carte.maisons[m]
		if niveau == 3 and string.sub(nom, 1, 5) ~= "ruine" then
			m:SetAttribute("B", 3)
			m:SetAttribute("BT", workspace:GetServerTimeNow())
			noircir(m, 0.42, C.Bois)
			return
		end
		Carte.maisons[m] = nil
		if info then
			Navigation.liberer(info.cf, info.taille)
		else
			Navigation.liberer(cf, V((f.haut[1] - f.bas[1]) * e, 20, (f.haut[3] - f.bas[3]) * e))
		end
		ruine(m, cf, f, e, math.min(niveau, 2)) -- la ruine est posée avant que la maison ne parte
		m:Destroy()
	elseif f.famille == "nature" then
		local arbre = f.braise == true
		if not arbre and d < C.Marque * 1.3 then
			m:Destroy()
			return
		end
		m:SetAttribute("B", if arbre then 1 else 2)
		m:SetAttribute("BT", workspace:GetServerTimeNow())
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				if arbre and p.Name == "Loin" and nom ~= "souche" then
					p:Destroy() -- plus de feuilles
				else
					p.Color, p.Material = C.Bois, M.Slate
				end
			end
		end
	elseif niveau < 3 then
		m:Destroy() -- tonneaux, étals, clôtures : soufflés
	else
		m:SetAttribute("B", 2)
		noircir(m, 0.6, C.Bois)
	end
end

-------------------------------------------------------------- Le sol
-- Un carré de sol de 64 studs : la grande marque brûlée au centre, l'herbe noircie jusqu'au bord. Aucun trou n'est creusé.
local COTE = 64
local function sol(map: any, x0: number, z0: number, centre: Vector3)
	local bas, haut = math.huge, -math.huge
	for i = 0, 4 do
		for j = 0, 4 do
			local y = map.hauteur(x0 + i * COTE / 4, z0 + j * COTE / 4)
			bas, haut = math.min(bas, y), math.max(haut, y)
		end
	end
	local y0, y1 = math.floor((bas - 10) / 4) * 4, math.ceil((haut + 10) / 4) * 4
	local region = Region3.new(V(x0, y0, z0), V(x0 + COTE, y1, z0 + COTE))
	local T = workspace.Terrain
	local mats, occ = T:ReadVoxels(region, 4)
	local change = false
	for i = 1, #mats do -- (la table porte aussi un champ « Size » : on compte donc les cases)
		local x = x0 + (i - 0.5) * 4
		for j = 1, #mats[i] do
			local rang = mats[i][j]
			for k = 1, #rang do
				local mat = rang[k]
				if occ[i][j][k] > 0 and mat ~= M.Water and mat ~= M.Air then
					local z = z0 + (k - 0.5) * 4
					local d = math.sqrt((x - centre.X) ^ 2 + (z - centre.Z) ^ 2) / C.Rayon + Maths.onde(x, z, 34, 3) * 0.05 + Maths.onde(x, z, 11, 8) * 0.025
					local neuf: Enum.Material? = nil
					if d < C.Marque then
						neuf = if d < C.Marque * 0.45 and Maths.onde(x, z, 13, 21) > 0.35 then M.CrackedLava else M.Basalt
					elseif d < 0.97 and HERBES[mat] then
						neuf = if d < 0.5 and Maths.onde(x, z, 19, 5) > 0.3 then M.Basalt else M.Asphalt
					elseif d < C.Pres and Maths.onde(x, z, 17, 9) > 0.1 then
						neuf = M.Basalt -- des traînées de suie sur les pavés
					end
					if neuf then
						rang[k] = neuf
						change = true
					end
				end
			end
		end
	end
	if change then
		T:WriteVoxels(region, 4, mats, occ)
	end
end

-------------------------------------------------------------- L'explosion
-- Une explosion sans transformation : le boss en raid (si ColossalConfig.EnRaid), ou la zone de test dans Studio.
function Explosion.seule(centre: Vector3)
	local retard = C.Silence + 0.2
	Explosion.lancer(centre, os.clock() + retard, nil)
	Etat.diffuser(Reseau.Forme, "explosion", centre, workspace:GetServerTimeNow() + retard)
end
-- quand : heure de la détonation (os.clock). auteur : celui qui devient le Colossal (nil : le boss). encore : faux si la scène a été interrompue.
-- lieu : les pieds du titan, où aucun arbre ne reste.
function Explosion.lancer(centre: Vector3, quand: number, auteur: Etat.Joueur?, lieu: Vector3?, encore: (() -> boolean)?)
	local map, modele = Carte.actuelle, Carte.modele
	if not map or not modele then
		return
	end
	Carte.explosions += 1
	-- Tout ce qui est dans la zone, du plus proche au plus loin. Trié d'avance : rien à calculer pendant l'explosion.
	local objets: { { m: Model, d: number } } = {}
	for _, m in CollectionService:GetTagged("Detail") do
		local nom, cf = m:GetAttribute("D"), m:GetAttribute("C")
		local f = Fiches[nom :: any]
		if m:IsA("Model") and f and typeof(cf) == "CFrame" and not GARDES[nom :: string] and m:IsDescendantOf(modele) and not (m.Parent and m.Parent.Name == "Caisse") then
			local d = Maths.plat(cf.Position - centre).Magnitude
			if d < C.Rayon * (0.94 + 0.06 * tirage(cf.Position, 4)) then
				table.insert(objets, { m = m, d = d })
			end
		end
	end
	for _, m in modele:GetDescendants() do
		if TISSUS[m.Name] and m:IsA("Model") and not m:GetAttribute("D") then
			local d = Maths.plat(m:GetPivot().Position - centre).Magnitude
			if d < C.Rayon * 0.95 then
				table.insert(objets, { m = m, d = d })
			end
		end
	end
	table.sort(objets, function(a, b)
		return a.d < b.d
	end)
	local carres: { { x: number, z: number, d: number } } = {}
	local n = math.ceil(C.Rayon / COTE) + 1
	local cx, cz = math.floor(centre.X / COTE), math.floor(centre.Z / COTE)
	local demi = math.floor(map.taille / 2 / COTE) * COTE
	for i = -n, n do
		for j = -n, n do
			local x, z = (cx + i) * COTE, (cz + j) * COTE
			local d = Maths.plat(V(x + COTE / 2, 0, z + COTE / 2) - centre).Magnitude
			if d < C.Rayon + COTE * 0.8 and x >= -demi and z >= -demi and x + COTE <= demi and z + COTE <= demi then
				table.insert(carres, { x = x, z = z, d = d })
			end
		end
	end
	table.sort(carres, function(a, b)
		return a.d < b.d
	end)
	task.spawn(function()
		local attente = quand - os.clock()
		if attente > 0 then
			task.wait(attente)
		end
		if Carte.modele ~= modele or (encore and not encore()) then
			Carte.explosions -= 1
			return
		end
		local T = workspace.Terrain
		T:SetMaterialColor(M.Basalt, C.SolBrule)
		T:SetMaterialColor(M.Asphalt, C.HerbeBrulee)
		if lieu then -- la place du titan : plus un arbre
			for _, o in objets do
				if o.m.Parent and o.m:GetAttribute("D") and Maths.plat((o.m:GetAttribute("C") :: CFrame).Position - lieu).Magnitude < 40 then
					Navigation.liberer(o.m:GetAttribute("C") :: CFrame, V(30, 20, 30))
					Carte.maisons[o.m] = nil
					o.m:Destroy()
				end
			end
		end
		local touches: { [any]: boolean } = {}
		local iObjet, iCarre = 1, 1
		while Carte.modele == modele do
			local t = os.clock() - quand
			local front = C.front(t)
			local fait = 0
			while iObjet <= #objets and objets[iObjet].d <= front and fait < C.ParTour do
				local o = objets[iObjet]
				iObjet += 1
				if o.m.Parent then
					if o.m:GetAttribute("D") then
						toucher(o.m, o.d / C.Rayon)
					elseif o.d < C.Rayon * C.Milieu and o.m.Name ~= "Moulin" and o.m.Name ~= "Rotor" then
						o.m:Destroy()
					else
						noircir(o.m, 0.7, C.Bois)
					end
					fait += 1
				end
			end
			fait = 0
			while iCarre <= #carres and carres[iCarre].d - COTE * 0.6 <= front and fait < 8 do
				sol(map, carres[iCarre].x, carres[iCarre].z, centre)
				iCarre += 1
				fait += 1
			end
			-- Les titans prennent de gros dégâts, les alliés sont seulement repoussés.
			for _, x in table.clone(Titans.liste) do
				local v = Maths.plat(x.pos - centre)
				if not x.mort and not touches[x] and front > 0 and v.Magnitude - x.taille * 0.2 < front then
					touches[x] = true
					local part = math.clamp(v.Magnitude / C.Rayon, 0, 1)
					local degats = C.Degats + (C.DegatsBord - C.Degats) * part
					if not Combat.blesser(x, degats * (if x.boss then 0.3 else 1), auteur, true, Maths.unite(v)) and not x.boss then
						Titans.etourdir(x, 2.5, Maths.unite(v) * 60)
					end
				end
			end
			for j, o in Etat.joueurs do
				local r = o.racine
				if o ~= auteur and r and not touches[o] and front > 0 then
					local d = Maths.plat(r.Position - centre).Magnitude
					if d < front then
						touches[o] = true
						if Etat.actif(o) and not o.forme and not o.enScene then
							Reseau.Forme:FireClient(j, "souffle", centre, C.Pousse * (1 - 0.5 * d / C.Rayon))
						end
					end
				end
			end
			if t > C.Duree and iObjet > #objets and iCarre > #carres then
				break
			end
			task.wait(0.1)
		end
	end)
	task.delay(math.max(0, quand - os.clock()) + 0.1, function()
		if Carte.modele == modele and Carte.explosions > 0 then
			-- Lu par tous les joueurs, même ceux qui arrivent plus tard.
			workspace:SetAttribute("BruleCentre", centre)
			workspace:SetAttribute("BruleRayon", C.Rayon)
		end
	end)
	task.delay(math.max(0, quand - os.clock()) + C.CielDebut, function()
		if Carte.modele == modele and workspace:GetAttribute("BruleCentre") then
			workspace:SetAttribute("Ciel", "rouge")
		end
	end)
end

return Explosion

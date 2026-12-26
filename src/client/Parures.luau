--!strict
-- Les vrais modèles portés par tous les soldats : la longue lame à pointe, l'équipement tridimensionnel, et le sac à dos s'il y en a un.
-- Le serveur pose des pièces simples et dit quel skin porte chaque joueur (attributs « Skin_lames », « Skin_equipement », « Skin_sac »).
-- Chaque ordinateur remplace ensuite ces pièces par les modèles, avec le camouflage ou les couleurs du skin. Sans modèle, les pièces simples restent.
--
-- AJOUTER UN SKIN : range ton modèle dans ReplicatedStorage > Modeles, avec le nom donné dans Config/Skins :
--   « lame_… » : debout, pointe vers le haut.  « equipement_… » : le mécanisme du dos, dos vers l'avant.  « sac_… » : debout, bretelles vers l'avant.
--   Tu peux aussi le découper : lame en « poignee », « bas », « haut » ; équipement en « dos », « caisseG », « caisseD », « bonbonneG », « bonbonneD ».
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vertige = ReplicatedStorage:WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Harnais = require(Vertige.Commun.Harnais)
local Liste = require(Vertige.Commun.PiecesTitans)
local Pieces = require(script.Parent.Pieces)
local Camouflages = require(script.Parent.Camouflages)
local dossier = ReplicatedStorage:WaitForChild("Modeles")
local Parures = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

local COTES: { [string]: string } = { G = "Left", D = "Right" }
local LAME = 4.4 -- longueur d'une lame, en studs
local SAC = 2.3 -- hauteur d'un sac à dos
local DOS = 1.25 -- largeur du mécanisme du dos
local CAISSE = 1.2 -- longueur d'un boîtier de cuisse

local function souder(p: BasePart, sur: BasePart, dans: Instance)
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	for _, x in p:GetDescendants() do
		if x:IsA("JointInstance") or x:IsA("WeldConstraint") or x:IsA("LuaSourceContainer") then
			x:Destroy()
		end
	end
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = sur, p, sur.CFrame:ToObjectSpace(p.CFrame)
	w.Parent = p
	p.Anchored = false
	p.Parent = dans
end
local function souderTous(l: { BasePart }?, sur: BasePart, dans: Instance, nom: string?)
	if l then
		for _, p in l do
			p.Name = nom or p.Name
			souder(p, sur, dans)
		end
	end
end
-- Les morceaux d'un skin, posés à `cf` (repère de la pièce `sur`), agrandis de `k`. Rien si le modèle manque.
local function morceau(cle: string, nom: string, sur: BasePart, cf: CFrame, k: number): { BasePart }?
	local importe = dossier:FindFirstChild(cle)
	if importe then
		local range = importe:FindFirstChild(nom)
		if not range or not (range:IsA("BasePart") or range:IsA("Model")) then
			return nil
		end
		-- Modèle découpé à la main : les morceaux gardent leur place les uns par rapport aux autres.
		local boite = importe:Clone()
		local copie = boite:FindFirstChild(nom) :: Instance
		local haut = if boite:IsA("Model") then boite:GetExtentsSize().Y else 1
		if boite:IsA("Model") then
			boite:ScaleTo(boite:GetScale() * k / math.max(haut, 0.01))
			local c = boite:GetBoundingBox()
			boite:PivotTo(sur.CFrame * cf * c:ToObjectSpace(boite:GetPivot()))
		end
		local liste: { BasePart } = {}
		if copie:IsA("BasePart") then
			table.insert(liste, copie)
		end
		for _, d in copie:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(liste, d)
			end
		end
		return liste
	end
	local fiche = (Liste.Parures :: any)[cle]
	local x = fiche and fiche[nom] and Pieces.creer(cle .. "_" .. nom, fiche[nom], Enum.Material.Metal)
	if not x then
		return nil
	end
	Pieces.poser(x, sur.CFrame * cf, V(k, k, k))
	x.p.Reflectance = fiche.reflet or 0
	x.p.CastShadow = true
	return { x.p }
end
-- Un modèle importé d'un seul bloc.
local function entier(cle: string, sur: BasePart, cf: CFrame, hauteur: number): { BasePart }?
	local importe = dossier:FindFirstChild(cle)
	if not importe or not (importe:IsA("Model") or importe:IsA("BasePart")) then
		return nil
	end
	local m: Model
	if importe:IsA("Model") then
		m = importe:Clone()
	else
		m = Instance.new("Model")
		importe:Clone().Parent = m
	end
	m:ScaleTo(m:GetScale() * hauteur / math.max(m:GetExtentsSize().Y, 0.01))
	local c = m:GetBoundingBox()
	m:PivotTo(sur.CFrame * cf * c:ToObjectSpace(m:GetPivot()))
	local liste: { BasePart } = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(liste, d)
		end
	end
	return if #liste > 0 then liste else nil
end
local function reduire(p: Instance?)
	if p and p:IsA("BasePart") then
		p.Size = V(0.02, 0.02, 0.02)
		p.CastShadow = false
	end
end

-- Une lame complète, posée sur `sur` à `g` : { crosse, bas, haut } ou rien si le modèle manque.
type Lame = { poignee: { BasePart }, bas: { BasePart }, haut: { BasePart } }
local function lameSoldat(sur: BasePart, g: CFrame, camo: string): Lame?
	local bas = morceau("lame_soldat", "bas", sur, g, LAME)
	local haut = bas and morceau("lame_soldat", "haut", sur, g, LAME)
	local monture = haut and morceau("lame_soldat", "monture", sur, g, LAME)
	if not bas or not haut or not monture then
		return nil
	end
	local acier: { { BasePart } } = { bas, haut }
	for i, l in acier do
		for _, p in l do
			Camouflages.poser(p, camo)
			Camouflages.habiller(p, camo, i == 1)
		end
	end
	local crosse: { BasePart } = morceau("lame_soldat", "crosse", sur, g, LAME) or {}
	for _, p in crosse do
		p.Material, p.Reflectance = Enum.Material.Leather, 0
		table.insert(monture, p)
	end
	return { poignee = monture, bas = bas, haut = haut }
end

local function lames(perso: Model, eq: Instance, o: any)
	local camo = o and o.camo or "acier"
	eq:SetAttribute("Lueur", Camouflages.trainee(camo)) -- couleur de la traînée
	for c, cote in COTES do
		local main = perso:FindFirstChild(cote .. "Hand") :: BasePart?
		local poignee, lame = eq:FindFirstChild("Poignee" .. c), eq:FindFirstChild("Lame" .. c)
		if main and poignee and lame then
			local g = Harnais.Prise
			-- Un modèle ajouté à la main passe d'abord ; sinon c'est la lame de tous les soldats.
			local m: Lame? = nil
			local seul: { BasePart }? = nil
			if o and o.modele then
				local cle = "lame_" .. o.modele
				local bas, haut, crosse = morceau(cle, "bas", main, g, LAME), morceau(cle, "haut", main, g, LAME), morceau(cle, "poignee", main, g, LAME)
				if bas and haut and crosse then
					m = { bas = bas, haut = haut, poignee = crosse }
				else
					seul = entier(cle, main, g * CF(0, LAME * 0.39, 0), LAME)
				end
			end
			if not m and not seul then
				m = lameSoldat(main, g, camo)
			end
			if m or seul then
				for _, q in poignee:GetChildren() do
					q:Destroy()
				end
				for _, q in lame:GetChildren() do
					if q.Name == "Bout" then
						reduire(q) -- il porte la traînée
					elseif string.sub(q.Name, 1, 6) ~= "Rayure" then -- les rayures d'usure se voient aussi sur le modèle
						q:Destroy()
					end
				end
				-- Mêmes noms que la lame simple : elle s'use, se casse au même endroit et se range pareil.
				if m then
					souderTous(m.poignee, main, poignee)
					souderTous(m.bas, main, lame, "Segment1")
					souderTous(m.haut, main, lame, "Segment" .. (Harnais.Casse + 1))
				else
					souderTous(seul, main, lame, "Segment1")
				end
			else
				for _, q in lame:GetChildren() do
					if q:IsA("BasePart") and string.sub(q.Name, 1, 7) == "Segment" then
						q.Color = Camouflages.couleur(camo)
					end
				end
			end
		end
	end
end

local GARDER = { BecG = true, BecD = true, GrappinG = true, GrappinD = true }
-- Les couleurs d'un skin d'équipement : { metal, clair (bonbonnes), cuir }.
local function teindre(l: { BasePart }?, o: any, quoi: string)
	local c = o and o.teintes and o.teintes[quoi]
	if l and c then
		for _, p in l do
			p.Color = c
			p.Reflectance = o.reflet or p.Reflectance
		end
	end
end
local function equipement(perso: Model, eq: Instance, o: any)
	local bas = perso:FindFirstChild("LowerTorso") :: BasePart?
	if not bas then
		return
	end
	local cle = "equipement_" .. (o and o.modele or "odm")
	local ou = CF(0, 0.14, bas.Size.Z / 2 + 0.19)
	local dos = morceau(cle, "dos", bas, ou, DOS) or entier(cle, bas, ou, 0.95)
	if not dos then
		return
	end
	for _, q in eq:GetChildren() do
		if q:GetAttribute("Groupe") == "mecanisme" and not GARDER[q.Name] then
			q:Destroy()
		elseif q:IsA("BasePart") and q.Material == Enum.Material.Leather and o and o.teintes and o.teintes.cuir then
			q.Color = o.teintes.cuir
		end
	end
	teindre(dos, o, "metal")
	souderTous(dos, bas, eq, "Dos")
	for c, cote in COTES do
		local s = if c == "D" then 1 else -1
		local cuisse = perso:FindFirstChild(cote .. "UpperLeg") :: BasePart?
		if cuisse then
			local b = Harnais.boitier(cuisse, s)
			local caisse = morceau(cle, "caisse" .. c, cuisse, b, CAISSE)
			if caisse then
				for _, q in eq:GetChildren() do
					if q:GetAttribute("Groupe") == "fourreau" .. c and q:IsA("BasePart") then
						if string.sub(q.Name, 1, 8) == "Rechange" then
							-- Dans ce modèle, les lames de rechange sortent par l'avant.
							local w = q:FindFirstChildOfClass("Weld")
							if w then
								w.C0 = b * CF((tonumber(string.sub(q.Name, 10)) :: number) * 0.058 - 0.117, -0.096, -0.81)
							end
						elseif q.Name == "ValveGaz" .. c then
							reduire(q)
						elseif q.Name == "Gaz" .. c then
							q.Transparency = 1
						else
							q:Destroy()
						end
					end
				end
				teindre(caisse, o, "metal")
				souderTous(caisse, cuisse, eq, "Caisse" .. c)
				local bonbonne = morceau(cle, "bonbonne" .. c, cuisse, b, CAISSE)
				teindre(bonbonne, o, "clair")
				souderTous(bonbonne, cuisse, eq, "Bonbonne" .. c)
			end
		end
	end
end

local function sac(perso: Model, eq: Instance, o: any)
	if not o or not o.modele then
		return
	end
	local haut = perso:FindFirstChild("UpperTorso") :: BasePart?
	if not haut then
		return
	end
	souderTous(entier("sac_" .. o.modele, haut, CF(0, haut.Size.Y * 0.05, haut.Size.Z / 2 + 0.45), SAC), haut, eq, "Sac")
end

local POSES: { { any } } = { { "lames", lames }, { "equipement", equipement }, { "sac", sac } }
-- Pose les modèles sur un soldat déjà équipé. `equipe` : { skin_lames = id, skin_equipement = id, skin_sac = id }. Peut attendre les modèles.
function Parures.poser(perso: Model, equipe: { [string]: any })
	local eq = perso:FindFirstChild("Equipement")
	if not eq then
		return
	end
	for _, x in POSES do
		local o = Butin.Objets[equipe["skin_" .. x[1]] or ""]
		local ok, e = pcall(x[2], perso, eq, o)
		if not ok then
			warn(`VERTIGE : le modèle « {if o then o.nom else x[1]} » n'a pas pu être posé ({e}).`)
		end
	end
	eq:SetAttribute("Parure", ((eq:GetAttribute("Parure") :: number?) or 0) + 1) -- client/Equipement relit ses pièces
end

-- Le skin tout seul, posé dans le vide, pour les images des menus. Rien si son modèle n'est pas là.
function Parures.exposer(o: any): Model?
	local m = Instance.new("Model")
	local pied = Instance.new("Part")
	pied.Size, pied.Transparency, pied.Anchored, pied.CanCollide = V(0.2, 0.2, 0.2), 1, true, false
	pied.CFrame = CFrame.identity
	pied.Parent = m
	local n = 0
	local function mettre(l: { BasePart }?)
		if l then
			for _, p in l do
				p.Anchored, p.Parent = true, m
				n += 1
			end
		end
	end
	if o.type == "skin_lames" then
		for _, s in { -1, 1 } do
			local g = CF(-s * 1.28, 0, s * 0.14) * A(0, 0, -s * 0.5) * A(0, math.rad(90 - s * 14), 0)
			local seul = if o.modele then entier("lame_" .. o.modele, pied, g * CF(0, LAME * 0.39, 0), LAME) else nil
			mettre(seul)
			if not seul then
				local x = lameSoldat(pied, g, o.camo or "acier")
				if x then
					mettre(x.poignee)
					mettre(x.bas)
					mettre(x.haut)
				end
			end
		end
	elseif o.type == "skin_equipement" then
		local cle = "equipement_" .. (o.modele or "odm")
		local dos = morceau(cle, "dos", pied, CF(0, 0.35, 0), 2.4)
		teindre(dos, o, "metal")
		mettre(dos or entier(cle, pied, CF(0, 0.35, 0), 1.5))
		if dos then
			for c in COTES do
				local s = if c == "D" then 1 else -1
				local b = CF(s * 1.3, -0.42, -0.1) * A(0, -s * 0.16, 0)
				local caisse, bonbonne = morceau(cle, "caisse" .. c, pied, b, 2.25), morceau(cle, "bonbonne" .. c, pied, b, 2.25)
				teindre(caisse, o, "metal")
				teindre(bonbonne, o, "clair")
				mettre(caisse)
				mettre(bonbonne)
			end
		end
	else
		mettre(entier("sac_" .. o.modele, pied, CF(), SAC))
	end
	if n == 0 then
		m:Destroy()
		return nil
	end
	return m
end

-- Les vrais joueurs : à chaque fois qu'un équipement neuf arrive, et quand le joueur change de skin de lames ou d'équipement.
local function suivre(j: Player)
	local function personnage(perso: Model)
		local function voir(eq: Instance)
			if eq.Name ~= "Equipement" then
				return
			end
			local e = {}
			for _, x in POSES do
				e["skin_" .. x[1]] = j:GetAttribute("Skin_" .. x[1])
			end
			task.defer(Parures.poser, perso, e)
		end
		perso.ChildAdded:Connect(voir)
		local deja = perso:FindFirstChild("Equipement")
		if deja then
			voir(deja)
		end
	end
	j.CharacterAdded:Connect(personnage)
	if j.Character then
		personnage(j.Character)
	end
end
function Parures.demarrer()
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
end

return Parures

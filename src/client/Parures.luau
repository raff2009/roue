--!strict
-- Les skins portés par les soldats : lames, équipement tridimensionnel et sac à dos.
-- Le serveur pose l'équipement normal et dit quel skin porte chaque joueur (attributs « Skin_lames », « Skin_equipement », « Skin_sac »).
-- Chaque ordinateur remplace ensuite les pièces d'origine par le modèle du skin. Sans modèle, l'équipement normal reste.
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
local dossier = ReplicatedStorage:WaitForChild("Modeles")
local Parures = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

local COTES: { [string]: string } = { G = "Left", D = "Right" }
local LAME = 5.2 -- longueur d'une lame avec sa poignée, en studs
local SAC = 2.3 -- hauteur d'un sac à dos
local DOS = 2.4 -- largeur du mécanisme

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

local function lames(perso: Model, eq: Instance, cle: string)
	for c, cote in COTES do
		local main = perso:FindFirstChild(cote .. "Hand") :: BasePart?
		local poignee, lame = eq:FindFirstChild("Poignee" .. c), eq:FindFirstChild("Lame" .. c)
		if main and poignee and lame then
			local g = Harnais.Prise
			local bas = morceau(cle, "bas", main, g, LAME)
			local haut = bas and morceau(cle, "haut", main, g, LAME)
			local crosse = haut and morceau(cle, "poignee", main, g, LAME)
			local seul = if crosse then nil else entier(cle, main, g * CF(0, LAME * 0.39, 0), LAME)
			if crosse or seul then
				for _, q in poignee:GetChildren() do
					q:Destroy()
				end
				for _, q in lame:GetChildren() do
					if q.Name == "Bout" then
						reduire(q) -- il porte la traînée
					else
						q:Destroy()
					end
				end
				-- Mêmes noms que la lame normale : elle s'use, se casse au même endroit et se range pareil.
				if crosse then
					souderTous(crosse, main, poignee)
					souderTous(bas, main, lame, "Segment1")
					souderTous(haut, main, lame, "Segment" .. (Harnais.Casse + 1))
				else
					souderTous(seul, main, lame, "Segment1")
				end
			end
		end
	end
end

local GARDER = { BecG = true, BecD = true, GrappinG = true, GrappinD = true }
local function equipement(perso: Model, eq: Instance, cle: string)
	local bas = perso:FindFirstChild("LowerTorso") :: BasePart?
	if not bas then
		return
	end
	local ou = CF(0, 0.16, bas.Size.Z / 2 + 0.38)
	local dos = morceau(cle, "dos", bas, ou, DOS) or entier(cle, bas, ou, 1.5)
	if not dos then
		return
	end
	for _, q in eq:GetChildren() do
		if q:GetAttribute("Groupe") == "mecanisme" and not GARDER[q.Name] then
			q:Destroy()
		end
	end
	souderTous(dos, bas, eq, "Dos")
	for c, cote in COTES do
		local s = if c == "D" then 1 else -1
		local cuisse = perso:FindFirstChild(cote .. "UpperLeg") :: BasePart?
		if cuisse then
			local b = CF(s * (cuisse.Size.X / 2 + 0.34), 0.24, 0.3) * A(math.rad(13), 0, 0)
			local caisse = morceau(cle, "caisse" .. c, cuisse, b, 2.25)
			if caisse then
				for _, q in eq:GetChildren() do
					if q:GetAttribute("Groupe") == "fourreau" .. c and q:IsA("BasePart") then
						if string.sub(q.Name, 1, 8) == "Rechange" then
							-- Dans ce modèle, les lames de rechange sortent par l'avant.
							local w = q:FindFirstChildOfClass("Weld")
							if w then
								w.C0 = b * CF((tonumber(string.sub(q.Name, 10)) :: number) * 0.11 - 0.22, -0.18, -1.52)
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
				souderTous(caisse, cuisse, eq, "Caisse" .. c)
				souderTous(morceau(cle, "bonbonne" .. c, cuisse, b, 2.25), cuisse, eq, "Bonbonne" .. c)
			end
		end
	end
end

local function sac(perso: Model, eq: Instance, cle: string)
	local haut = perso:FindFirstChild("UpperTorso") :: BasePart?
	if not haut then
		return
	end
	souderTous(entier(cle, haut, CF(0, haut.Size.Y * 0.05, haut.Size.Z / 2 + 0.45), SAC), haut, eq, "Sac")
end

local POSES: { { any } } = { { "lames", "lame_", lames }, { "equipement", "equipement_", equipement }, { "sac", "sac_", sac } }
-- Pose les skins sur un soldat déjà équipé. `equipe` : { skin_lames = id, skin_equipement = id, skin_sac = id }. Peut attendre les modèles.
function Parures.poser(perso: Model, equipe: { [string]: any })
	local eq = perso:FindFirstChild("Equipement")
	if not eq then
		return
	end
	local change = false
	for _, x in POSES do
		local o = Butin.Objets[equipe["skin_" .. x[1]] or ""]
		if o and o.modele then
			local ok, e = pcall(x[3], perso, eq, x[2] .. o.modele)
			if not ok then
				warn(`VERTIGE : le skin « {o.nom} » n'a pas pu être posé ({e}).`)
			end
			change = true
		end
	end
	if change then
		eq:SetAttribute("Parure", ((eq:GetAttribute("Parure") :: number?) or 0) + 1) -- client/Equipement relit ses pièces
	end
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
		local cle = "lame_" .. o.modele
		for _, s in { -1, 1 } do
			local g = CF(-s * 1.28, 0, s * 0.14) * A(0, 0, -s * 0.5) * A(0, math.rad(90 - s * 14), 0)
			local seul = entier(cle, pied, g * CF(0, LAME * 0.39, 0), LAME)
			mettre(seul)
			if not seul then
				for _, nom in { "poignee", "bas", "haut" } do
					mettre(morceau(cle, nom, pied, g, LAME))
				end
			end
		end
	elseif o.type == "skin_equipement" then
		local cle = "equipement_" .. o.modele
		local dos = morceau(cle, "dos", pied, CF(0, 0.35, 0), DOS)
		mettre(dos or entier(cle, pied, CF(0, 0.35, 0), 1.5))
		if dos then
			for c in COTES do
				local s = if c == "D" then 1 else -1
				local b = CF(s * 1.3, -0.42, -0.1) * A(0, -s * 0.16, 0)
				mettre(morceau(cle, "caisse" .. c, pied, b, 2.25))
				mettre(morceau(cle, "bonbonne" .. c, pied, b, 2.25))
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

-- Les vrais joueurs : à chaque fois qu'un équipement neuf arrive.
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
			if next(e) then
				task.defer(Parures.poser, perso, e)
			end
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

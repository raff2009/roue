--!strict
-- Titan Marteau d'armes, à l'écran : l'arme qui pousse dans sa main dans un éclair, l'épée, le grand marteau, leurs attaques spéciales.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local Client = script.Parent.Parent
local Contexte = require(Client.Contexte)
local Effets = require(Client.Effets)
local Sons = require(Client.Sons)
local Pieces = require(Client.Pieces)
local Commun = require(script.Parent.Commun)
local K = C.Capacites.marteau
local V = Vector3.new
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB
local M = { pouvoirs = {} } :: any
local BLANC = rgb(238, 238, 244)
local ECLAIR = rgb(178, 210, 255)

-- La prise : l'arme sort du poing vers l'avant, au-dessus du pouce.
function M.prise(f: any): CFrame
	return f.corps:os("poignetD") * CFrame.new(0, -f.corps.s.longueurs.main * 0.62, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
end
local function pointe(f: any, part: number): Vector3
	local a = C.Formes.marteau.armes[f.arme]
	return M.prise(f) * V(0, (if a then a.longueur else 0.5) * f.taille * part, 0)
end
local function decharge(p: Vector3, force: number)
	Effets.eclair(p, p + V((math.random() - 0.5) * 30, 90, (math.random() - 0.5) * 30) * force, ECLAIR, 1.6 * force, 0.3)
	Effets.souffle("eclat", p, math.round(16 * force), 2, nil, ECLAIR)
	Effets.souffle("etincelle", p, math.round(14 * force), 2.4)
	Commun.flash(p, 260, 0.14 * force, ECLAIR, 0.2)
	Sons.jouer("serum_eclair", p, 0.5 * force, 1.6)
end

-- L'arme en main se brise et tombe en poussière blanche.
local function briser(f: any)
	local x = f.armeVisuel
	f.armeVisuel = nil
	if x then
		for i = 1, 6 do
			local p = x.p.CFrame:PointToWorldSpace(V(0, (i / 6 - 0.5) * x.p.Size.Y, 0))
			Effets.gravats(p, 2, f.taille * 0.018, 10, BLANC, Enum.Material.SmoothPlastic)
			Effets.souffle("poussiere", p, 2, 1.6, nil, BLANC)
		end
		x.p:Destroy()
	end
end

function M.pouvoirs.Forger(f: any, retard: number, arme: string)
	local g = Gestes.Liste.forger
	local rythme = Commun.F.rythme(f)
	local dans = g.impacts[1] / rythme - retard
	briser(f)
	f.arme = arme
	f.charge = { nom = "Forger", mode = "fixe", debut = os.clock(), fin = os.clock() + dans * 0.95 + 0.05 }
	Commun.jouer(f, "forger", rythme, retard)
	local a = C.Formes.marteau.armes[arme]
	local nom = a.objet
	task.spawn(function()
		local x = Pieces.creer(nom, BLANC, Enum.Material.SmoothPlastic)
		if not x or not Commun.actif(f) or f.arme ~= arme then
			if x then
				x.p:Destroy()
			end
			return
		end
		f.armeVisuel = x
		f.armeDebut = os.clock() + math.max(0, 0.16 - retard)
		f.armeFin = f.armeDebut + math.max(0.15, dans - 0.2)
	end)
	Commun.apres(f, 0.12 - retard, function()
		decharge(f.corps:os("poignetD") * V(0, -f.corps.s.longueurs.main * 0.6, 0), 0.8)
	end)
	-- Des filets de lumière tournent autour de la lame pendant qu'elle durcit.
	Commun.effet(f, "forge", function(t: number): boolean
		if f.armeVisuel and t > f.armeDebut then
			local u = math.clamp((t - f.armeDebut) / (f.armeFin - f.armeDebut), 0, 1)
			local p = pointe(f, u * (0.3 + 0.7 * math.random()))
			Effets.souffle("etincelle", p, 2, 1.6, nil)
			if math.random() < 0.3 then
				Effets.eclair(M.prise(f).Position, p + V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 6, ECLAIR, 0.4, 0.1)
			end
		end
		return t < f.charge.fin
	end, nil)
	Commun.apres(f, dans, function()
		if f.arme == arme then
			Effets.souffle("eclat", pointe(f, 0.9), 14, 2, nil, ECLAIR)
			Effets.onde(pointe(f, 0.5), f.taille * 0.25, ECLAIR, 0.3)
			Sons.jouer("marteau_creation", pointe(f, 0.5), 1)
		end
	end)
end
function M.appui(f: any, touche: string): boolean
	if touche == "R" and not f.arme then
		Contexte.dire("avis", "CRÉE D'ABORD UNE ARME : A OU E")
		return true
	elseif (touche == "A" and f.arme == "epee") or (touche == "E" and f.arme == "masse") then
		return true -- déjà en main
	end
	return false
end

function M.pouvoirs.Special(f: any, retard: number, arme: string)
	local rythme = Commun.F.rythme(f)
	local geste = if arme == "epee" then "epee_tour" else "masse_saut"
	local dans = Gestes.Liste[geste].impacts[1] / rythme - retard
	local t = os.clock()
	decharge(pointe(f, 0.7), 1)
	if arme == "epee" then
		f.charge = { nom = "Special", mode = "fixe", debut = t, fin = t + dans + 0.45 }
		Commun.apres(f, dans - 0.2, function()
			Commun.trainee(f, function()
				return pointe(f, 1), pointe(f, 0.35)
			end, 0.5, ECLAIR, 0.75)
			Sons.jouer("marteau_lame", f.corps:os("buste").Position, 1, 0.8)
		end)
		Commun.apres(f, dans, function()
			-- L'anneau de vent coupe tout autour, à hauteur de poitrine.
			Effets.onde(f.pos + HAUT * f.taille * 0.5, f.taille * 1.1, ECLAIR, 0.45)
			Effets.onde(f.pos, f.taille * 0.9, nil, 0.5)
			for i = 1, 10 do
				local a = i / 10 * math.pi * 2
				local d = V(math.cos(a), 0, math.sin(a))
				Effets.souffle("poussiere", f.pos + d * f.taille * 0.4, 3, 3, d)
				Effets.coupe(f.pos + HAUT * f.taille * 0.5 + d * f.taille * 0.85, d:Cross(HAUT), 16, ECLAIR)
			end
			Contexte.dire("tremble", f.pos, 0.9, 320)
		end)
		return
	end
	-- Le marteau : il saute, l'arme au-dessus de la tête, et retombe de tout son poids.
	local de = f.pos
	local av = Commun.avant(f)
	local depart = 0.55 / rythme - retard
	f.charge = { nom = "Special", mode = "suivre", debut = t, fin = t + dans + 0.5, suivre = function(ici: number): CFrame
		local u = math.clamp((ici - t - depart) / math.max(0.1, dans - depart), 0, 1)
		local p = de + av * f.taille * 0.3 * u
		local s = Commun.sol(p)
		return CFrame.new(V(p.X, s.Y + math.sin(math.pi * u ^ 0.8) * f.taille * 0.62, p.Z)) * CFrame.Angles(0, f.lacet, 0)
	end }
	Commun.apres(f, depart, function()
		Commun.fracas(de, f.taille * 0.3, 1)
	end)
	Commun.apres(f, dans - 0.28, function()
		Commun.trainee(f, function()
			return pointe(f, 1), pointe(f, 0.6)
		end, 0.4, rgb(255, 255, 255), 0.6)
	end)
	Commun.apres(f, dans, function()
		local p = Commun.sol(f.pos + av * f.taille * 0.7)
		Commun.fracas(p, K.R.rayon, 3, { cratere = true })
		decharge(p, 1.6)
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2
			Effets.eclair(p + HAUT * 2, Commun.sol(p + V(math.cos(a), 0, math.sin(a)) * K.R.rayon) + HAUT * 3, ECLAIR, 0.9, 0.35)
		end
	end)
end
-- La trace de l'arme dans l'air.
function M.surCoup(f: any, geste: string, _main: () -> Vector3, dans: number)
	if f.arme and (string.sub(geste, 1, 4) == "epee" or string.sub(geste, 1, 5) == "masse") then
		Commun.apres(f, dans - 0.16, function()
			Commun.trainee(f, function()
				return pointe(f, 1), pointe(f, if f.arme == "epee" then 0.4 else 0.62)
			end, 0.32, BLANC, 0.6)
			Sons.jouer(if f.arme == "epee" then "marteau_lame" else "coup_air", pointe(f, 0.8), 1)
		end)
		if string.find(geste, "masse") then
			Commun.apres(f, dans, function()
				local p = Commun.sol(pointe(f, 0.85))
				if string.find(geste, "large") then
					Effets.souffle("poussiere", p, 14, 4)
					Contexte.dire("tremble", p, 0.7, 260)
				end
			end)
		end
	end
end
function M.avancer(f: any, _dt: number, t: number)
	local x = f.armeVisuel
	if not x then
		return
	end
	local a = C.Formes.marteau.armes[f.arme]
	local u = math.clamp((t - f.armeDebut) / math.max(0.05, f.armeFin - f.armeDebut), 0, 1)
	-- Elle sort du poing : d'abord fine et courte, puis elle prend son épaisseur.
	local l = a.longueur * f.taille
	local long, epais = Maths.freine(u), 0.25 + 0.75 * Maths.doux(math.clamp(u * 1.6 - 0.6, 0, 1))
	Pieces.poser(x, M.prise(f), V(l * epais, l * math.max(0.02, long), l * epais))
	x.p.Material = if u < 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	x.p.Color = if u < 1 then ECLAIR:Lerp(BLANC, u) else BLANC
end
function M.fin(f: any)
	briser(f)
	f.arme = nil
end

return M

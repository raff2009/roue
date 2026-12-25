--!strict
-- Titan Mâchoire, à l'écran : bond sur le dos et nuque brisée, détente, rafale de griffes. Toits et murs sont dans Forme.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Client = script.Parent.Parent
local Contexte = require(Client.Contexte)
local Camera = require(Client.Camera)
local Effets = require(Client.Effets)
local Sons = require(Client.Sons)
local Commun = require(script.Parent.Commun)
local K = C.Capacites.machoire
local V = Vector3.new
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB
local M = { pouvoirs = {} } :: any
local TRACE = rgb(255, 214, 150)

function M.appui(f: any, touche: string): boolean
	if touche == "A" and not Commun.F.cible(f, K.A.portee) then
		Contexte.dire("avis", "AUCUN TITAN À PORTÉE")
		return true
	end
	return false
end

-- Il saute sur le dos de sa cible, s'accroche, mord, secoue la tête, puis repart d'un bond.
function M.pouvoirs.Nuque(f: any, retard: number, userId: number, titanId: number, vol: number)
	local x = Commun.cible(userId, titanId)
	if not x then
		return
	end
	local t0 = os.clock() - retard
	local de = f.pos
	local function dos(): CFrame
		local av = CFrame.Angles(0, x.lacet, 0).LookVector
		local n = x.corps:point("nuque")
		-- Ses mâchoires (en haut et devant lui) arrivent sur la nuque.
		local p = n - av * f.taille * 0.24 - HAUT * f.taille * 0.8
		return CFrame.new(V(p.X, math.max(p.Y, Commun.sol(p).Y), p.Z)) * CFrame.Angles(0, x.lacet, 0)
	end
	Commun.jouer(f, "plongeon", 1.4)
	Sons.jouer("coup_air", f.pos, 1, 1.15)
	Sons.titan("machoire", "effort", f.corps:os("tete").Position, 1)
	Commun.fracas(f.pos, f.taille * 0.3, 0.8)
	Commun.trainee(f, function()
		local p = f.corps:os("buste").Position
		return p + HAUT * f.taille * 0.08, p - HAUT * f.taille * 0.08
	end, vol, TRACE, 0.45)
	f.charge = { nom = "Nuque", mode = "suivre", debut = t0, fin = t0 + vol + 1.25, suivre = function(t: number): CFrame
		local cf = dos()
		local u = math.clamp((t - t0) / vol, 0, 1)
		if u >= 1 then
			return cf
		end
		local p = de:Lerp(cf.Position, u) + HAUT * math.sin(u * math.pi) * f.taille * 0.45
		return CFrame.lookAt(p, p + Maths.unite(Maths.plat(cf.Position - de), Commun.avant(f)))
	end }
	Commun.apres(f, vol - retard, function()
		Commun.jouer(f, "mordre_nuque", 1)
		Commun.impact(x.corps:point("nuque"), 0.7)
	end)
	Commun.apres(f, vol + 0.62 - retard, function()
		local n = x.corps:point("nuque")
		Effets.coupe(n, CFrame.Angles(0, x.lacet, 0).RightVector, x.taille * 0.5, rgb(255, 240, 220), true)
		Effets.souffle("vapeur", n, 26, 3, HAUT)
		Effets.gravats(n, 6, x.taille * 0.02, 26, rgb(232, 222, 206))
		Sons.jouer("machoire_claque", n, 1)
		Sons.jouer("machoire_broie", n, 1)
		Contexte.dire("tremble", n, 1.1, 300)
		if f.moi then
			Camera.choquer(HAUT, 0.7)
		end
	end)
	-- Il se dégage vers l'arrière.
	Commun.apres(f, vol + 1.2 - retard, function()
		if f.moi and f.charge and f.charge.nom == "Nuque" then
			f.charge = nil
			f.enAir = true
			f.vit = -Commun.avant(f) * 46
			f.vy = math.sqrt(2 * C.Gravite * f.taille * 0.5)
			Commun.jouer(f, "saut_lourd", 1.6)
		end
	end)
end

function M.pouvoirs.Detente(f: any, retard: number, dir: Vector3, duree: number)
	local t = os.clock()
	f.grimpe = nil
	f.charge = { nom = "Detente", mode = "elan", debut = t, fin = t + duree - retard, vitesse = dir * K.E.vitesse }
	f.sauteMur = t
	Commun.jouer(f, "saut_lourd", 2)
	Effets.onde(f.pos, f.taille * 0.5)
	Effets.souffle("poussiere", f.pos, 12, 3, -dir)
	Sons.jouer("coup_air", f.pos, 1, 1.25)
	Sons.titan("machoire", "effort", f.corps:os("tete").Position, 0.9)
	for _, c in { "G", "D" } do
		Commun.trainee(f, function()
			local p = f.corps:os("coude" .. c).Position
			return p + HAUT * f.taille * 0.03, p - HAUT * f.taille * 0.03
		end, duree, TRACE, 0.5)
	end
	Commun.apres(f, duree - retard, function()
		f.vit = Maths.plat(dir) * C.Formes.machoire.course -- l'élan continue après la détente
	end)
end

-- Trois marques de griffes, en travers.
local function griffes(p: Vector3, avant: Vector3, sens: number, k: number)
	local cote = avant:Cross(HAUT)
	for i = -1, 1 do
		Effets.coupe(p + HAUT * i * k * 0.13 + cote * i * k * 0.04, cote * sens - HAUT * 0.7, k, TRACE)
	end
end
function M.pouvoirs.Rafale(f: any, _retard: number, coups: number, tempo: number)
	f.charge = { nom = "Rafale", mode = "fixe", debut = os.clock(), fin = os.clock() + coups * tempo + 0.2 }
	for i = 1, coups do
		Commun.apres(f, 0.1 + (i - 1) * tempo, function()
			local droite = i % 2 == 1
			Commun.jouer(f, if droite then "griffe" else "griffe_g", 2.6)
			if f.moi then
				f.elan = Commun.avant(f) * f.taille * 0.35
			end
			Commun.apres(f, tempo * 0.7, function()
				local av = Commun.avant(f)
				griffes(f.pos + av * f.taille * 0.55 + HAUT * f.taille * (0.4 + 0.12 * (i % 3)), av, if droite then 1 else -1, f.taille * 0.5)
				Sons.jouer("griffes", f.corps:os("tete").Position, 0.9, 0.95 + i * 0.04)
			end)
		end)
	end
end
function M.surCoup(f: any, geste: string, main: () -> Vector3, dans: number)
	if string.sub(geste, 1, 6) == "griffe" and not (f.charge and f.charge.nom == "Rafale") then
		Commun.apres(f, dans, function()
			griffes(main(), Commun.avant(f), if string.find(geste, "_g") then -1 else 1, f.taille * 0.4)
			Sons.jouer("griffes", main(), 0.7)
		end)
	end
end

return M

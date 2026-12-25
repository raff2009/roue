--!strict
-- Titan Féminin, à l'écran : enchaînement en rythme, projection par-dessus l'épaule, bond et coup de pied, contre.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Client = script.Parent.Parent
local Contexte = require(Client.Contexte)
local Camera = require(Client.Camera)
local Effets = require(Client.Effets)
local Sons = require(Client.Sons)
local Commun = require(script.Parent.Commun)
local K = C.Capacites.feminin
local V = Vector3.new
local HAUT = V(0, 1, 0)
local M = { pouvoirs = {} } :: any
local CLAIR = Color3.fromRGB(255, 240, 214)

function M.pouvoirs.Enchainement(f: any, _retard: number, _coups: number)
	if f.moi then
		Commun.F.serie = { n = 0, parfaits = 0, prochain = os.clock() + 0.3, gestes = K.A.gestes }
		Contexte.dire("rythme", true, 0, false)
	end
	f.serieFin = os.clock() + K.A.coups * 1.2
	for _, c in { "D", "G" } do
		Effets.souffle("eclat", f.corps:os("poignet" .. c).Position, 10, 1.6)
	end
	Commun.halo(f, "serie", CLAIR, os.clock() + 0.7, function(t: number): number
		return 0.6 * math.clamp((f.serieFin - K.A.coups * 1.2 + 0.7 - t) / 0.7, 0, 1)
	end)
	Sons.titan("feminin", "effort", f.corps:os("tete").Position, 1)
end
-- Chaque pied, chaque genou laisse une trace claire dans l'air.
function M.surCoup(f: any, geste: string, main: () -> Vector3, dans: number)
	if string.find(geste, "circulaire") or string.find(geste, "retourne") or string.find(geste, "balayage") or os.clock() < (f.serieFin or 0) then
		Commun.apres(f, dans - 0.16, function()
			Commun.trainee(f, function()
				local p = main()
				return p + HAUT * f.taille * 0.035, p - HAUT * f.taille * 0.035
			end, 0.3, CLAIR, 0.4)
		end)
	end
	-- Le dernier coup de l'enchaînement : le talon touche, puis tout passe au ralenti, seulement sur ton écran.
	if f.moi and geste == "pied_retourne" and os.clock() < (f.serieFin or 0) and Contexte.options.ralentis ~= false then
		Commun.apres(f, dans, function()
			f.lent = os.clock() + 0.5
			f.corps.anim:figer(0.07)
			Camera.choquer(Commun.avant(f), 1)
		end)
	end
end

-- Elle s'efface d'un pas, puis riposte aussitôt.
function M.pouvoirs.Contre(f: any, retard: number)
	Commun.jouer(f, "esquive", 2.1, retard)
	f.charge = { nom = "Contre", mode = "fixe", debut = os.clock(), fin = os.clock() + 0.62 }
	Commun.apres(f, 0.17 - retard, function()
		Commun.jouer(f, "coude", 2.1)
	end)
	local p = f.corps:os("buste").Position
	Effets.onde(p, f.taille * 0.4, CLAIR, 0.3)
	Effets.souffle("poussiere", f.pos, 8, 3)
	Sons.jouer("coup_pied", p, 1, 1.15)
	Sons.titan("feminin", "effort", f.corps:os("tete").Position, 0.8, 1.1)
	if f.moi then
		Contexte.dire("avis", "CONTRE PARFAIT")
		f.elan = Commun.avant(f):Cross(HAUT) * f.taille * 0.9
	end
end

local function mains(f: any): Vector3
	return (f.corps:os("poignetD").Position + f.corps:os("poignetG").Position) / 2
end
-- Celui qu'elle a saisi passe par-dessus son épaule, la tête la première, et finit sur le dos.
function M.pouvoirs.Projeter(f: any, retard: number, userId: number, titanId: number, duree: number)
	local x = Commun.cible(userId, titanId)
	if not x then
		return
	end
	local debut = os.clock() - retard
	local de = CFrame.new(x.pos) * CFrame.Angles(0, x.lacet, 0)
	local face = f.lacet + math.pi
	x.attache = function(): CFrame
		local u = math.clamp((os.clock() - debut) / duree, 0, 1)
		local poitrine = V(0, x.taille * 0.72, -x.taille * 0.05)
		local cf = CFrame.new(mains(f)) * CFrame.Angles(0, face, 0) * CFrame.Angles(-Maths.accelere(u) * 3.6, 0, 0) * CFrame.new(-poitrine)
		return de:Lerp(cf, Maths.doux(math.min(1, u * 3.2)))
	end
	f.charge = { nom = "Projeter", mode = "fixe", debut = os.clock(), fin = os.clock() + duree - retard + 0.35 }
	Commun.apres(f, duree - retard, function()
		x.attache = nil
		Commun.fracas(f.pos - CFrame.Angles(0, face + math.pi, 0).LookVector * f.taille * 0.42, f.taille * 0.6, 2)
	end)
	f.projette = x
end
function M.pouvoirs.Bond(f: any, retard: number, vers: Vector3, duree: number)
	local t = os.clock()
	f.charge = { nom = "Bond", mode = "bond", debut = t - retard, fin = t + duree - retard, de = f.pos, vers = vers, haut = f.taille * 0.55 }
	Commun.jouer(f, "plongeon", 1, retard)
	Effets.onde(f.pos, f.taille * 0.4)
	Effets.souffle("poussiere", f.pos, 14, 3.4)
	Sons.jouer("coup_air", f.pos, 1, 0.85)
	Sons.titan("feminin", "effort", f.corps:os("tete").Position, 1)
	-- Le talon arrive le premier.
	Commun.apres(f, duree * 0.62 - retard, function()
		Commun.jouer(f, "pied_retourne", 0.48 / math.max(0.12, duree * 0.38))
	end)
	Commun.apres(f, duree - retard, function()
		Commun.fracas(vers, K.R.rayon * 1.1, 2)
	end)
end
function M.fin(f: any)
	if f.projette then
		f.projette.attache = nil
	end
end

return M

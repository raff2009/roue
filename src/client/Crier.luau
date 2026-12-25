--!strict
-- Le cri d'un titan (Config/Cris) : il inspire, la bouche s'ouvre pile avec le son et se referme avec lui,
-- la tête tremble, un souffle repousse la poussière et la vapeur devant lui, la caméra vibre plus fort de près.
-- Un titan qui ne crie pas ne fait rien ici : pas de son, pas de bouche ouverte, pas de souffle.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Cris = require(Vertige.Config.Cris)
local Gestes = require(Vertige.Commun.Gestes)
local Contexte = require(script.Parent.Contexte)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Crier = {}
local V = Vector3.new

-- Combien de temps dure ce cri, inspiration comprise. Rien si ce titan ne crie pas.
function Crier.duree(id: string): number?
	local d = Sons.dureeCri(id)
	return if d then Cris.Inspire + d else nil
end

-- `cle` : le titan (jamais deux cris à la fois). `actif` : faux dès qu'il meurt ou s'en va, le cri s'arrête alors proprement.
-- `retard` : temps déjà passé. `geste` = false : la bouche seule, le corps fait autre chose. Renvoie la durée totale, ou rien.
function Crier.lancer(o: { id: string, cle: any, corps: any, actif: () -> boolean, retard: number?, geste: boolean? }): number?
	local d = Sons.dureeCri(o.id)
	if not d then
		return nil
	end
	local c = Cris.de(o.id)
	local retard = o.retard or 0
	local corps = o.corps
	if o.geste ~= false then
		Gestes.reglerCri(c.geste, d)
		corps.anim:jouer(c.geste, retard)
	end
	local function gueule(): (Vector3, Vector3)
		local tete = corps:os("tete") :: CFrame
		return tete * V(0, corps.taille * 0.03, -corps.taille * 0.05), tete.LookVector
	end
	task.spawn(function()
		if Cris.Inspire > retard then
			task.wait(Cris.Inspire - retard)
		end
		if not o.actif() then
			return
		end
		local vrai = Sons.crier(o.id, o.cle, function(): Vector3
			return (gueule())
		end)
		if not vrai then
			return -- il crie déjà
		end
		corps.anim:crier(vrai)
		local t0, anneau, souffle = os.clock(), 0, 0
		while true do
			local t = os.clock() - t0
			if t >= vrai then
				break
			elseif not o.actif() then
				Sons.taire(o.cle)
				corps.anim:taire()
				break
			end
			local force = corps.anim.cri
			local p, dir = gueule()
			if force > 0.2 and t >= anneau then
				anneau = t + 0.42
				Effets.cri(p, dir, corps.taille, nil, 2)
				Contexte.dire("tremble", p, Cris.Camera * (0.55 + 0.45 * force), 260 + corps.taille * 6)
			end
			if force > 0.2 and Cris.Souffle > 0 and t >= souffle then
				souffle = t + 0.1
				local k = math.clamp(corps.taille / 26, 0.6, 5)
				Effets.souffle("vapeur", p, 2, k * 0.7, dir)
				-- La poussière du sol, devant lui, est repoussée.
				local plat = V(dir.X, 0, dir.Z)
				if plat.Magnitude > 0.1 then
					local loin = corps.taille * (0.25 + math.random() * 0.7)
					local cote = (math.random() - 0.5) * corps.taille * 0.6
					local avant = plat.Unit
					local sol = (corps.racine :: CFrame).Position + avant * loin + V(-avant.Z, 0, avant.X) * cote
					Effets.souffle("poussiere", sol + V(0, 1, 0), math.max(1, math.round(2 * Cris.Souffle)), k, avant + V(0, 0.15, 0))
				end
			end
			task.wait()
		end
	end)
	return Cris.Inspire + d
end

return Crier

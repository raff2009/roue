--!strict
-- Atelier : la place que Roblox laisse aux images et aux modèles construits par le code.
-- En jeu, chaque ordinateur n'a qu'une petite réserve (environ 80 Mo) pour TOUT ce qui est « modifiable », images et modèles ensemble.
-- Un modèle neuf en prend près de 10 Mo, même vide : au neuvième, Roblox répond « plus de place » et le titan reste invisible.
-- Règle du jeu : tout passe par ici. On construit peu de choses à la fois, on fige le résultat (il ne prend plus rien), et on jette la copie modifiable.
local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")
local Atelier = {}

local POSTES = { maillage = 3, image = 2 } -- constructions en même temps
local OUBLI = 25 -- secondes : un poste oublié (erreur en cours de route) est rendu
local ENJEU = RunService:IsRunning() -- dans l'éditeur, Roblox ne limite rien

type Sorte = "maillage" | "image"
local travaux: { [any]: { sorte: Sorte, t: number } } = {}

local function occupes(sorte: Sorte?): number
	local n = 0
	for o, x in travaux do
		if os.clock() - x.t > OUBLI then
			travaux[o] = nil
		elseif not sorte or x.sorte == sorte then
			n += 1
		end
	end
	return n
end

-- Réserve un poste, puis crée l'objet. S'il n'y a plus de place, attend que les autres aient fini.
local function creer(sorte: Sorte, faire: () -> any): any
	local fin, seul = os.clock() + OUBLI, os.clock()
	while true do
		if not ENJEU or occupes(sorte) < POSTES[sorte] then
			local o = faire()
			if o then
				if ENJEU then
					travaux[o] = { sorte = sorte, t = os.clock() }
				end
				return o
			end
		end
		-- Personne d'autre ne travaille : attendre plus longtemps ne libérera rien.
		if occupes() > 0 then
			seul = os.clock()
		end
		if os.clock() > fin or os.clock() - seul > 1 then
			return nil
		end
		task.wait(0.03)
	end
end
function Atelier.maillage(): any
	return creer("maillage", function()
		return AssetService:CreateEditableMesh()
	end) or error("mémoire des modèles pleine", 0)
end
function Atelier.image(l: number, h: number): any
	return creer("image", function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(l, h) })
	end) or error("mémoire des images pleine", 0)
end

-- L'objet ne sert plus : sa place est rendue tout de suite.
function Atelier.jeter(o: any)
	travaux[o] = nil
	o:Destroy()
end
-- L'objet reste modifiable pour toujours (dernier recours) : il quitte l'atelier mais garde sa place.
function Atelier.garder(o: any)
	travaux[o] = nil
end

-- Fige un objet : le résultat ne prend plus rien dans la réserve. Il faut ensuite jeter l'original.
-- Un modèle figé perd parfois son squelette : voir Modeles.pieceSouple.
Atelier.fige = true -- faux si Roblox refuse de figer : tout reste alors dans la réserve, donc tout se fait plus petit
function Atelier.figer(o: any): Content?
	local ok, resultat, contenu = pcall(function(): (any, any)
		return (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(o))
	end)
	Atelier.fige = ok and resultat == Enum.CreateContentResult.Success and contenu ~= nil
	return if Atelier.fige then contenu else nil
end
-- Le même modèle, limité à sa taille exacte : il prend dix fois moins de place qu'un modèle neuf et garde son squelette.
function Atelier.reduire(o: any): any
	local ok, petit = pcall(function(): any
		return (AssetService :: any):CreateEditableMeshAsync(Content.fromObject(o), { FixedSize = true })
	end)
	return if ok then petit else nil
end

-- Reste-t-il assez de place pour `n` constructions à la fois (1 si rien n'est dit) ?
-- On essaie pour de vrai : la réserve change d'un ordinateur à l'autre. On n'attend pas les chantiers voisins :
-- attendre garde plus de corps entiers en mémoire, et les derniers titans n'ont alors plus de place.
function Atelier.place(n: number?): boolean
	if not ENJEU then
		return true
	end
	local essais: { any } = {}
	for _ = 1, n or 1 do
		local ok, essai = pcall(function(): any
			return AssetService:CreateEditableMesh()
		end)
		if ok and essai then
			table.insert(essais, essai)
		end
	end
	for _, essai in essais do
		essai:Destroy()
	end
	return #essais == (n or 1)
end

return Atelier

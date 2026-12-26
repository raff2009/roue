--!strict
-- Réserve de pièces du décor : chaque forme n'est préparée qu'une fois, et ses exemplares resservent au lieu d'être recréés.
-- Rien n'attend ici : si une forme n'est pas prête, elle est mise en préparation et on repasse plus tard.
local Pieces = require(script.Parent.Pieces)
local Reserve = {}

local dossier = Instance.new("Folder")
dossier.Name = "Details"
dossier.Parent = workspace
Reserve.dossier = dossier

local GARDE = 90 -- exemplaires gardés de côté par forme
local GARDE_ARBRES = 420 -- pareil pour les arbres des alentours, bien plus nombreux
local rangees: { [string]: { MeshPart } } = {}
local demandes: { [string]: boolean } = {}
local file: { string } = {}
local ouvriers = 0
Reserve.absentes = {} :: { [string]: boolean }
Reserve.sorties = 0 -- pièces posées dans le monde en ce moment

local function travailler()
	ouvriers += 1
	while #file > 0 do
		local nom = table.remove(file, 1) :: string
		local g = Pieces.preparer(nom)
		if not g.p then
			Reserve.absentes[nom] = true
		end
		task.wait()
	end
	ouvriers -= 1
end

-- Vrai si la forme peut servir tout de suite. Sinon elle part en préparation.
function Reserve.prete(nom: string): boolean
	if Pieces.pret(nom) then
		return true
	end
	if not demandes[nom] then
		demandes[nom] = true
		table.insert(file, nom)
		if ouvriers < 2 then
			task.spawn(travailler)
		end
	end
	return false
end
function Reserve.absente(nom: string): boolean
	return Reserve.absentes[nom] == true
end
function Reserve.enAttente(): number
	return #file + ouvriers
end

-- Sort un exemplaire et le règle. `k` : étirement de la forme ; `cf` : la place de son origine.
function Reserve.prendre(nom: string, couleur: Color3, matiere: Enum.Material, cf: CFrame, k: Vector3, ombre: boolean?): MeshPart?
	local g = Pieces.gabarit(nom)
	if not g or not g.p then
		return nil
	end
	local r = rangees[nom]
	local p = if r and #r > 0 then table.remove(r) :: MeshPart else (g.p :: MeshPart):Clone()
	p.Name = nom
	p.Color, p.Material = couleur, matiere
	p.Transparency, p.LocalTransparencyModifier = 0, 0
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = ombre == true
	p.Size = Vector3.new(math.max(0.05, g.taille.X * k.X), math.max(0.05, g.taille.Y * k.Y), math.max(0.05, g.taille.Z * k.Z))
	p.CFrame = cf * CFrame.new(g.centre * k)
	p:SetAttribute("Forme", nom)
	p.Parent = dossier
	Reserve.sorties += 1
	return p
end
-- De l'origine de la forme au milieu de sa pièce.
function Reserve.centre(nom: string, k: Vector3): CFrame
	local g = Pieces.gabarit(nom)
	return if g then CFrame.new(g.centre * k) else CFrame.identity
end
function Reserve.rendre(p: MeshPart)
	Reserve.sorties -= 1
	local nom = p.Name
	local r = rangees[nom]
	if not r then
		r = {}
		rangees[nom] = r
	end
	if #r >= (if string.sub(nom, 1, 5) == "d_al_" then GARDE_ARBRES else GARDE) then
		p:Destroy()
	else
		p.Parent = nil
		table.insert(r, p)
	end
end

return Reserve

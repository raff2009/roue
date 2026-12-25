--!strict
-- L'apparence des titans jouables : la couleur de peau et l'aura du skin équipé par le joueur.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Effets = require(script.Parent.Effets)
local Pieces = require(script.Parent.Pieces)
local Skins = {}

-- Met le skin d'un objet du catalogue sur un corps de titan.
function Skins.habiller(corps: any, objet: string?)
	local o = objet and Butin.Objets[objet]
	if not o or not o.look then
		return
	end
	corps:teinter(o.look.teinte)
	corps.enPeinture = true
	task.spawn(function()
		local peau = Pieces.peau(objet :: string)
		if peau and not corps.detruit then
			corps:repeindre(peau)
		end
		corps.enPeinture = nil
	end)
	local lueur: Color3? = o.look.lueur
	if not lueur then
		return
	end
	task.spawn(function()
		-- Le modèle 3D arrive un court instant plus tard.
		local fin = os.clock() + 8
		while not corps.v and not corps.detruit and os.clock() < fin do
			task.wait()
		end
		if not corps.v or corps.detruit then
			return
		end
		local p: BasePart = corps.v.pieces[1]
		local l = Instance.new("PointLight")
		l.Name = "Aura"
		l.Color, l.Brightness, l.Range, l.Shadows = lueur, 1.1, math.min(60, corps.taille * 0.7), false
		l.Parent = p
		local e = Effets.emetteur("braise", corps.taille * 0.02, p)
		e.Name = "Aura"
		e.Color = ColorSequence.new(lueur)
		e.Rate, e.Enabled = 9, true
	end)
end
-- Le skin du joueur pour ce titan, connu de tous par un attribut posé par le serveur.
function Skins.poser(corps: any, joueur: Player?, titan: string)
	local id = joueur and joueur:GetAttribute("Skin_" .. titan)
	if type(id) == "string" then
		Skins.habiller(corps, id)
	end
end

return Skins

--!strict
-- Reconstruit les images rangées dans le jeu (assets/integres) : textures des titans et images des menus.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Butin = require(ReplicatedStorage:WaitForChild("Vertige").Config.Boutique) :: any
local Images = {}
local dossier = ReplicatedStorage:WaitForChild("Modeles")

local pause = os.clock()
-- Rend la main à Roblox quand le calcul dure trop : le jeu ne se fige jamais.
function Images.souffler()
	if os.clock() - pause > 0.012 then
		task.wait()
		pause = os.clock()
	end
end

-- Remet bout à bout un fichier rangé en plusieurs morceaux, puis le décompresse.
function Images.recoller(range: Instance): buffer
	local morceaux: { string } = {}
	for i = 1, #range:GetChildren() do
		table.insert(morceaux, require(range:FindFirstChild("P" .. i) :: any) :: any)
	end
	local texte = buffer.fromstring(table.concat(morceaux))
	return EncodingService:DecompressBuffer(EncodingService:Base64Decode(texte), Enum.CompressionAlgorithm.Zstd)
end
function Images.lire(nom: string): buffer?
	local integres = dossier:FindFirstChild("Integres")
	local range = integres and integres:FindFirstChild(nom)
	return if range then Images.recoller(range) else nil
end

-- Skins de titan : la peinture d'un skin, prête à appliquer. Reçoit et rend une couleur (0 à 255).
-- Les endroits sombres, moyens et clairs de la peau prennent chacun la couleur donnée par le skin : les détails restent.
function Images.peinture(look: any): (number, number, number) -> (number, number, number)
	local r, v, b = table.create(256, 0), table.create(256, 0), table.create(256, 0)
	local k = 1
	local etapes: { { t: number, c: Color3 } } = look.peinture
	for i = 0, 255 do
		local t = i / 255
		while k < #etapes - 1 and t > etapes[k + 1].t do
			k += 1
		end
		local a, z = etapes[k], etapes[k + 1]
		local c = a.c:Lerp(z.c, math.clamp((t - a.t) / (z.t - a.t), 0, 1))
		r[i + 1], v[i + 1], b[i + 1] = math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)
	end
	return function(x: number, y: number, z: number): (number, number, number)
		local i = Images.clarte(x, y, z) + 1
		return r[i], v[i], b[i]
	end
end
-- Clarté d'une couleur, de 0 à 255. Un rouge vif compte comme une couleur moyenne, pas comme une ombre.
function Images.clarte(r: number, v: number, b: number): number
	return math.round((0.2126 * r + 0.7152 * v + 0.0722 * b) * 0.6 + math.max(r, v, b) * 0.4)
end
-- Ce qui brille tout seul sur un skin : 0 = éteint, 255 = plein éclat.
function Images.braises(look: any): (number, number, number) -> (number, number, number)
	local debut, fin = look.braises[1] * 255, look.braises[2] * 255
	return function(r: number, v: number, b: number): (number, number, number)
		local n = math.round(math.clamp((Images.clarte(r, v, b) - debut) / (fin - debut), 0, 1) * 255)
		return n, n, n
	end
end
-- La même image avec d'autres couleurs : il suffit de changer ses 256 couleurs.
function Images.repeindre(b: buffer, changer: (number, number, number) -> (number, number, number)): buffer
	local copie = buffer.create(buffer.len(b))
	buffer.copy(copie, 0, b)
	local pas = if buffer.readu16(b, 0) >= 32768 then 4 else 3
	for i = 0, 255 do
		local o = 4 + i * pas
		local x, y, z = changer(buffer.readu8(b, o), buffer.readu8(b, o + 1), buffer.readu8(b, o + 2))
		buffer.writeu8(copie, o, x)
		buffer.writeu8(copie, o + 1, y)
		buffer.writeu8(copie, o + 2, z)
	end
	return copie
end
-- Une image des menus. « portrait_ » suivi d'un skin de titan donne le portrait du titan, repeint.
function Images.menu(nom: string): buffer?
	local o = Butin.Objets[string.match(nom, "^portrait_(titan_.+)$") or ""]
	if o then
		local b = Images.lire("image_portrait_" .. o.titan)
		return if b then Images.repeindre(b, Images.peinture(o.look)) else nil
	end
	return Images.lire("image_" .. nom)
end

-- Fichier : largeur, hauteur, 256 couleurs, puis une couleur par point.
function Images.construire(b: buffer): any
	local l, h = buffer.readu16(b, 0), buffer.readu16(b, 2)
	local transparent = l >= 32768 -- la palette donne aussi une transparence
	if transparent then
		l -= 32768
	end
	if h == 0 then
		h = l -- une texture carrée ne donne que sa largeur
	end
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(l, h) })
	if not img then
		error("mémoire des images pleine")
	end
	local couleurs = table.create(256) :: { number }
	local pas = if transparent then 4 else 3
	for i = 0, 255 do
		local o = 4 + i * pas
		local a = if transparent then buffer.readu8(b, o + 3) else 255
		couleurs[i + 1] = bit32.bor(buffer.readu8(b, o), bit32.lshift(buffer.readu8(b, o + 1), 8), bit32.lshift(buffer.readu8(b, o + 2), 16), bit32.lshift(a, 24))
	end
	local bande = 32
	for y = 0, h - 1, bande do
		local k = math.min(bande, h - y)
		local px = buffer.create(l * k * 4)
		local depart = 4 + 256 * pas + y * l
		for i = 0, l * k - 1 do
			buffer.writeu32(px, i * 4, couleurs[buffer.readu8(b, depart + i) + 1])
		end
		img:WritePixelsBuffer(Vector2.new(0, y), Vector2.new(l, k), px)
		Images.souffler()
	end
	return img
end

-- Sans l'autorisation « Allow Mesh / Image APIs », un ciel aux couleurs du lieu remplace l'image.
local FONDS: { [string]: { Color3 } } = {
	rempart = { Color3.fromRGB(176, 120, 78), Color3.fromRGB(52, 40, 38) },
	foret = { Color3.fromRGB(112, 146, 104), Color3.fromRGB(24, 40, 30) },
	quartiers = { Color3.fromRGB(132, 148, 170), Color3.fromRGB(44, 46, 56) },
	villehaute = { Color3.fromRGB(214, 176, 112), Color3.fromRGB(78, 58, 44) },
	chateau = { Color3.fromRGB(120, 116, 150), Color3.fromRGB(32, 30, 44) },
	essai = { Color3.fromRGB(150, 160, 166), Color3.fromRGB(50, 56, 60) },
}
local BOSS = { Color3.fromRGB(150, 34, 30), Color3.fromRGB(26, 12, 14) }
local function fond(label: ImageLabel, nom: string)
	if label.BackgroundTransparency == 1 then
		return
	end
	local c = FONDS[nom] or BOSS
	local g = label:FindFirstChild("Ciel") :: UIGradient?
	local ciel: UIGradient = g or Instance.new("UIGradient")
	ciel.Name = "Ciel"
	ciel.Rotation = 90
	ciel.Color = ColorSequence.new(c[1], c[2])
	ciel.Enabled = true
	ciel.Parent = label
	label.BackgroundColor3 = Color3.new(1, 1, 1)
end
-- L'image est là : elle garde ses propres couleurs.
local function sansFond(label: ImageLabel)
	local g = label:FindFirstChild("Ciel") :: UIGradient?
	if g then
		g.Enabled = false
	end
end

-- Met une image des menus dans un ImageLabel.
local pretes: { [string]: any } = {}
-- « prete » est appelé quand l'image est vraiment affichée.
function Images.mettre(label: ImageLabel, nom: string, prete: (() -> ())?)
	label:SetAttribute("Image", nom)
	-- Image enregistrée sur ton compte par l'installation : rien à reconstruire.
	local menus = dossier:FindFirstChild("Menus")
	local adresse = menus and menus:FindFirstChild(nom)
	if adresse and adresse:IsA("StringValue") then
		pretes[nom] = Content.fromUri(adresse.Value)
	end
	local fini = pretes[nom]
	if fini then
		sansFond(label)
		label.ImageContent = fini
		label.ImageTransparency = 0
		if prete then
			prete()
		end
		return
	end
	label.ImageTransparency = 1
	fond(label, nom)
	task.spawn(function()
		if fini == nil then
			pretes[nom] = false
			local ok, img = pcall(function(): any
				local b = Images.menu(nom)
				return b and Images.construire(b)
			end)
			pretes[nom] = if ok and img then Content.fromObject(img) else nil
		end
		-- Une autre page a peut-être demandé la même image : on attend qu'elle soit prête.
		local fin = os.clock() + 6
		while pretes[nom] == false and os.clock() < fin do
			task.wait()
		end
		if pretes[nom] and label:GetAttribute("Image") == nom then
			sansFond(label)
			label.ImageContent = pretes[nom]
			label.ImageTransparency = 0
			if prete then
				prete()
			end
		end
	end)
end

return Images

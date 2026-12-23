--!strict
-- Reconstruit les images rangées dans le jeu (assets/integres) : textures des titans et images des menus.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
function Images.lire(nom: string): buffer?
	local integres = dossier:FindFirstChild("Integres")
	local range = integres and integres:FindFirstChild(nom)
	if not range then
		return nil
	end
	local morceaux: { string } = {}
	for i = 1, #range:GetChildren() do
		table.insert(morceaux, require(range:FindFirstChild("P" .. i) :: any) :: any)
	end
	local texte = buffer.fromstring(table.concat(morceaux))
	return EncodingService:DecompressBuffer(EncodingService:Base64Decode(texte), Enum.CompressionAlgorithm.Zstd)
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

-- Met une image des menus dans un ImageLabel. Sans l'autorisation « Allow Mesh / Image APIs »,
-- le fond uni du label reste visible.
local pretes: { [string]: any } = {}
-- « prete » est appelé quand l'image est vraiment affichée.
function Images.mettre(label: ImageLabel, nom: string, prete: (() -> ())?)
	label:SetAttribute("Image", nom)
	local fini = pretes[nom]
	if fini then
		label.ImageContent = fini
		label.ImageTransparency = 0
		if prete then
			prete()
		end
		return
	end
	label.ImageTransparency = 1
	task.spawn(function()
		if fini == nil then
			pretes[nom] = false
			local ok, img = pcall(function(): any
				local b = Images.lire("image_" .. nom)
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
			label.ImageContent = pretes[nom]
			label.ImageTransparency = 0
			if prete then
				prete()
			end
		end
	end)
end

return Images

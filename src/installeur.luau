--!strict
-- INSTALLATION DE TES MODÈLES, à lancer une seule fois dans Studio, essai arrêté.
-- Ouvre Fenêtre > Script > Barre de commande, colle cette ligne, puis clique sur Exécuter :
--
--     require(game.ServerStorage.INSTALLER)()
--
-- Elle enregistre tes 6 titans, tes 7 sérums, les titans ennemis, leurs pièces, les images des menus, les habitants
-- et tous les détails du décor (tuiles, volets, arbres, tonneaux…) sur ton compte Roblox, puis les range dans le jeu.
-- Suis l'avancement dans Fenêtre > Sortie. Si ça s'arrête en route, relance la même ligne : elle reprend où elle en était.
local AssetService: any = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Config = ReplicatedStorage.Vertige.Config
local TITANS = (require(Config.Titans) :: any).Fournis
local SERUMS = (require(Config.Formes) :: any).Ordre
local Pieces = require(ReplicatedStorage.Vertige.Commun.PiecesEnnemis) :: any
local PIECES = require(ReplicatedStorage.Vertige.Commun.PiecesTitans)
local DECOR = require(ReplicatedStorage.Vertige.Commun.PiecesDecor) :: any
local Rigs = require(ReplicatedStorage.Vertige.Commun.RigsHabitants) :: any
local TAILLE_HABITANT = (require(Config.Monde) :: any).Habitants.taille
local MENUS = { "logo", "rempart", "foret", "quartiers", "villehaute", "chateau", "essai", "boss_assaillant", "boss_feminin", "boss_cuirasse", "boss_colossal", "metal", "cuir", "parchemin", "portrait_assaillant", "portrait_feminin", "portrait_cuirasse", "portrait_colossal", "portrait_bestial", "portrait_marteau", "portrait_machoire" }

-- Les skins de titan de la boutique : leur peau et leur portrait.
local BUTIN = require(Config.Boutique) :: any
local CT = require(Config.Titans) :: any
local SKINS: { string } = {}
for id, o in BUTIN.Objets do
	if o.type == "skin_titan" then
		table.insert(SKINS, id)
		table.insert(MENUS, "portrait_" .. id)
	end
end
table.sort(SKINS)

local function dire(texte: string)
	print("VERTIGE : " .. texte)
end

-- Envoie un maillage ou une image sur le compte connecté à Studio, et renvoie son adresse.
-- L'adresse est notée ici : une deuxième tentative ne renvoie pas deux fois la même chose.
local function envoyer(construire: () -> any, nom: string, sorte: Enum.AssetType): string
	local deja = script:GetAttribute(nom)
	if type(deja) == "string" then
		return deja
	end
	local objet = construire()
	local dernier = "réponse vide"
	for essai = 1, 6 do
		local adresse: string? = nil
		local attente = 5
		local ok, r = pcall(function(): any
			return AssetService:CreatePlatformContentAsync(objet, sorte, { Name = "VERTIGE " .. nom })
		end)
		if ok and r then
			adresse = string.match(tostring(r.Uri), "^rbxassetid://%d+")
		elseif type(r) == "table" then
			dernier = `{r.Code} : {r.Message}`
			if r.Code == "RateLimited" then
				attente = (r.RetryAfter or 60) + 1
				dire(`Roblox demande une pause de {math.ceil(attente)} secondes, je reprends après.`)
			elseif r.Code ~= "UploadFailed" or not r.Retryable then
				break
			end
		else
			-- Ancienne version de Studio : la même chose sous son ancien nom.
			dernier = tostring(r)
			local bien, resultat, id = pcall(function(): (any, any)
				return AssetService:CreateAssetAsync(objet, sorte, { Name = "VERTIGE " .. nom })
			end)
			if bien and resultat == Enum.CreateAssetResult.Success and id then
				adresse = "rbxassetid://" .. tostring(id)
			else
				dernier ..= " / " .. tostring(if bien then id or resultat else resultat)
			end
		end
		if adresse then
			script:SetAttribute(nom, adresse)
			objet:Destroy()
			return adresse
		end
		if essai < 6 then
			task.wait(attente)
		end
	end
	objet:Destroy()
	error(dernier, 0)
end

-- Relit une texture complète : couches sur 7 bits, chacune prédite par ses voisines.
local function couches(b: buffer, souffler: () -> ()): (number, { buffer })
	local cote, n = buffer.readu16(b, 0), buffer.readu8(b, 2)
	local liste: { buffer } = {}
	local o = 4
	for k = 1, n do
		local c = buffer.create(cote * cote)
		for y = 0, cote - 1 do
			local gauche, coin = 0, 0
			for x = 0, cote - 1 do
				local i = y * cote + x
				local haut = if y > 0 then buffer.readu8(c, i - cote) else 0
				local p = gauche + haut - coin
				local pa, pb, pc = math.abs(p - gauche), math.abs(p - haut), math.abs(p - coin)
				local devine = if pa <= pb and pa <= pc then gauche elseif pb <= pc then haut else coin
				gauche = bit32.band(buffer.readu8(b, o + i) + devine, 255)
				coin = haut
				buffer.writeu8(c, i, gauche)
			end
			souffler()
		end
		o += cote * cote
		liste[k] = c
	end
	return cote, liste
end

local function image(cote: number, couleur: (number) -> number, souffler: () -> ()): any
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(cote, cote) })
	local bande = 32
	for y = 0, cote - 1, bande do
		local px = buffer.create(cote * bande * 4)
		for i = 0, cote * bande - 1 do
			buffer.writeu32(px, i * 4, bit32.bor(couleur(y * cote + i), 0xFF000000))
		end
		img:WritePixelsBuffer(Vector2.new(0, y), Vector2.new(cote, bande), px)
		souffler()
	end
	return img
end
local function plein(v: number): number -- 7 bits vers 8
	return bit32.bor(v * 2, bit32.rshift(v, 6))
end
local function gris(c: buffer): (number) -> number
	return function(i: number): number
		return plein(buffer.readu8(c, i)) * 0x010101
	end
end

return function()
	if RunService:IsRunning() then
		warn("VERTIGE : arrête d'abord l'essai (bouton Stop), puis recolle la ligne.")
		return
	end
	local client = StarterPlayer.StarterPlayerScripts.Vertige
	local Modeles = require(client.Modeles) :: any
	local Images = require(client.Images) :: any
	local dossier = ReplicatedStorage.Modeles
	local textures = (script :: any).Textures
	local permis, refus = pcall(function(): any
		AssetService:CreateEditableMesh():Destroy()
		AssetService:CreateEditableImage({ Size = Vector2.new(1, 1) }):Destroy()
		return nil
	end)
	if not permis then
		warn(`VERTIGE : Roblox refuse ici ({(string.gsub(tostring(refus), "^.-:%d+: ", ""))}). Ferme cette fenêtre, rouvre VERTIGE.rbxl depuis ton ordinateur (Fichier > Open from File), et recolle la ligne.`)
		return
	end

	local rates: { string } = {}
	local ENNEMIS = Pieces.toutes()
	-- Toutes les formes du décor, une par couche de chaque modèle.
	local decor: { string } = {}
	for nom, fiche in DECOR do
		for _, couche in fiche.couches do
			table.insert(decor, `{nom}_{couche}`)
		end
		if fiche.loin then
			table.insert(decor, nom .. "_loin")
		end
	end
	table.sort(decor)
	local fait, total = 0, #TITANS + #SERUMS + #MENUS + #ENNEMIS + #PIECES.Formes + #PIECES.Peaux + #SKINS + 4 + Rigs.Palettes + #decor
	local function etape(nom: string, f: () -> ())
		local ok, e = pcall(function(): any
			f()
			return nil
		end)
		fait += 1
		if ok then
			dire(`{fait} / {total} : {nom}`)
		else
			table.insert(rates, nom)
			warn(`VERTIGE : {nom} n'est pas passé ({e})`)
		end
	end

	-- Les images d'un modèle : couleur, relief, matière. « skin » : les mêmes, avec les couleurs d'un skin de la boutique.
	-- La peau d'un titan sert aussi à ses skins, et la matière donne deux images : elles ne sont relues qu'une fois.
	local relues: { [string]: { any } } = {}
	local derniere = ""
	local function relire(range: Instance): (number, { buffer })
		local x = relues[range.Name]
		if not x then
			local cote, c = couches(Images.recoller(range), Images.souffler)
			if not string.match(derniere, "^titan_.+_couleur$") then
				relues[derniere] = nil
			end
			x = { cote, c }
			relues[range.Name], derniere = x, range.Name
		end
		return x[1], x[2]
	end
	local function cartes(nom: string, skin: string?): { [string]: Content }
		local carte: { [string]: Content } = {}
		local function ajouter(cle: string, suffixe: string, faire: (number, { buffer }) -> any, sous: string?)
			local range = textures:FindFirstChild(nom .. "_" .. suffixe)
			if range then
				carte[cle] = Content.fromUri(envoyer(function(): any
					return faire(relire(range))
				end, (sous or nom) .. "_" .. string.lower(cle), Enum.AssetType.Image))
			end
		end
		local function peindre(changer: ((number, number, number) -> (number, number, number))?): (number, { buffer }) -> any
			return function(cote, c)
				return image(cote, function(i)
					local r, v, b = plein(buffer.readu8(c[1], i)), plein(buffer.readu8(c[2], i)), plein(buffer.readu8(c[3], i))
					if changer then
						r, v, b = changer(r, v, b)
					end
					return r + v * 256 + b * 65536
				end, Images.souffler)
			end
		end
		local look = if skin then BUTIN.Objets[skin].look else nil
		ajouter("ColorMap", "couleur", peindre(if look then Images.peinture(look) else nil), skin and "peau_" .. skin)
		if look and look.braises then
			ajouter("EmissiveMask", "couleur", peindre(Images.braises(look)), "peau_" .. skin :: string)
		end
		ajouter("NormalMap", "relief", function(cote, c)
			return image(cote, function(i)
				local r, g = plein(buffer.readu8(c[1], i)), plein(buffer.readu8(c[2], i))
				local x, y = r / 127.5 - 1, g / 127.5 - 1
				local z = math.sqrt(math.max(0, 1 - x * x - y * y))
				return r + g * 256 + math.round((z + 1) * 127.5) * 65536
			end, Images.souffler)
		end)
		ajouter("RoughnessMap", "matiere", function(cote, c)
			return image(cote, gris(c[1]), Images.souffler)
		end)
		ajouter("MetalnessMap", "matiere", function(cote, c)
			return image(cote, gris(c[2]), Images.souffler)
		end)
		return carte
	end

	-- Un modèle complet : la forme, la couleur, le relief et la matière.
	local function piece(donnees: string, taille: number, os_: any, peau: string?): (MeshPart, Vector3)
		local b = Images.lire(donnees .. "_forme")
		if not b then
			error("données absentes", 0)
		end
		local centre = Vector3.new(buffer.readf32(b, 20), buffer.readf32(b, 24), buffer.readf32(b, 28)) * taille
		local forme = envoyer(function(): any
			return (Modeles.forme(b, taille, os_))
		end, donnees .. "_forme", Enum.AssetType.Mesh)
		local carte = cartes(peau or donnees)
		-- Roblox met parfois quelques secondes à rendre un nouveau modèle disponible.
		local p: MeshPart? = nil
		local raison: any = nil
		for _ = 1, 10 do
			local ok, r = pcall(function(): MeshPart
				return AssetService:CreateMeshPartAsync(Content.fromUri(forme), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
			end)
			if ok then
				p = r
				break
			end
			raison = r
			task.wait(3)
		end
		if not p then
			error(raison, 0)
		end
		if os_ then
			local fin = os.clock() + 6
			while not (p :: any).HasSkinnedMesh and os.clock() < fin do
				task.wait(0.5)
			end
			if not (p :: any).HasSkinnedMesh then
				error(`Roblox n'a pas gardé son squelette : les titans marchent quand même. Pour publier, active « Allow Mesh / Image APIs » dans les paramètres de l'expérience, onglet Sécurité.`, 0)
			end
		end
		if next(carte) then
			AssetService:CreateSurfaceAppearanceAsync(carte).Parent = p
		end
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.DoubleSided = true
		return p, centre
	end

	dire("je commence, ça prend vingt à trente minutes. Laisse Studio ouvert.")
	for _, id in TITANS do
		etape("titan " .. id, function()
			if not dossier:FindFirstChild(id) then
				local p, centre = piece("titan_" .. id, Modeles.TAILLE, Modeles.osDe(id))
				Modeles.monter(id, p, centre).Parent = dossier
			end
		end)
	end
	for _, id in SERUMS do
		etape("sérum " .. id, function()
			if not dossier:FindFirstChild("serum_" .. id) then
				local p = piece("serum_" .. id, 4, nil)
				p.Name = "Seringue"
				local m = Instance.new("Model")
				m.Name = "serum_" .. id
				p.Parent = m
				m.PrimaryPart = p
				m.Parent = dossier
			end
		end)
	end
	-- Les titans ennemis des missions : corps, têtes et coiffures, qui partagent deux peintures.
	local ennemis = dossier:FindFirstChild("Ennemis") or Instance.new("Folder")
	ennemis.Name = "Ennemis"
	ennemis.Parent = dossier
	for _, nom in ENNEMIS do
		etape("titan ennemi " .. string.gsub(nom, "_", " "), function()
			if not ennemis:FindFirstChild(nom) then
				local os_ = Pieces.os(nom)
				local p, centre = piece("ennemi_" .. nom, Modeles.TAILLE, os_, if string.sub(nom, 1, 5) == "corps" then "ennemi_corps" else "ennemi_tete")
				if os_ then
					Modeles.ajouterOs(p, centre, os_)
				end
				p.Name = nom
				p:SetAttribute("Centre", centre)
				p.Parent = ennemis
			end
		end)
	end
	-- Les os de la transformation, les armes du Marteau d'armes, et les autres peaux (muscles, armure fissurée, rage).
	local pieces = dossier:FindFirstChild("Pieces") or Instance.new("Folder")
	pieces.Name = "Pieces"
	pieces.Parent = dossier
	for _, nom in PIECES.Formes do
		etape("pièce " .. string.gsub(nom, "_", " "), function()
			local cle = "objet_" .. nom
			if not pieces:FindFirstChild(cle) then
				local p, centre = piece(cle, PIECES.Taille, nil)
				p.Name = cle
				p:SetAttribute("Centre", centre)
				p.Parent = pieces
			end
		end)
	end
	for _, nom in PIECES.Peaux do
		etape("peau " .. string.gsub(nom, "_", " "), function()
			local cle = "peau_" .. nom
			if not pieces:FindFirstChild(cle) then
				local carte: { [string]: Content } = {}
				for sorte, donnees in { ColorMap = cle, EmissiveMask = if PIECES.Lueurs[nom] then "peau_" .. PIECES.Lueurs[nom] else nil } :: { [string]: string } do
					carte[sorte] = Content.fromUri(envoyer(function(): any
						return Images.construire(Images.lire(donnees .. "_image"))
					end, donnees, Enum.AssetType.Image))
				end
				local boite = Instance.new("Folder")
				boite.Name = cle
				AssetService:CreateSurfaceAppearanceAsync(carte).Parent = boite
				boite.Parent = pieces
			end
		end)
	end
	for _, nom in SKINS do
		etape("skin " .. string.gsub(nom, "_", " "), function()
			local cle = "peau_" .. nom
			if not pieces:FindFirstChild(cle) then
				local titan = BUTIN.Objets[nom].titan
				local source = if textures:FindFirstChild("titan_" .. titan .. "_couleur") then titan else CT.Modeles[titan].provisoire
				local boite = Instance.new("Folder")
				boite.Name = cle
				AssetService:CreateSurfaceAppearanceAsync(cartes("titan_" .. source, nom)).Parent = boite
				boite.Parent = pieces
			end
		end)
	end
	local menus = dossier:FindFirstChild("Menus") or Instance.new("Folder")
	menus.Name = "Menus"
	menus.Parent = dossier
	for _, nom in MENUS do
		etape("image " .. nom, function()
			if not menus:FindFirstChild(nom) then
				local v = Instance.new("StringValue")
				v.Name = nom
				v.Value = envoyer(function(): any
					return Images.construire(Images.menu(nom))
				end, "image_" .. nom, Enum.AssetType.Image)
				v.Parent = menus
			end
		end)
	end

	-- Les habitants : quatre corps, cinq jeux de vêtements.
	local habitants = dossier:FindFirstChild("Habitants") or Instance.new("Folder")
	habitants.Name = "Habitants"
	habitants.Parent = dossier
	for sorte in Rigs.Rigs do
		etape("habitant " .. sorte, function()
			if not habitants:FindFirstChild(sorte) then
				local os_ = Rigs.osDe(sorte)
				local p, centre = piece("habitant_" .. sorte, TAILLE_HABITANT, os_)
				Modeles.ajouterOs(p, centre, os_, TAILLE_HABITANT)
				p.Name = sorte
				p:SetAttribute("Centre", centre)
				p.Parent = habitants
			end
		end)
	end
	for n = 1, Rigs.Palettes do
		etape(`vêtements {n}`, function()
			local cle = "palette_" .. n
			if not habitants:FindFirstChild(cle) then
				local carte: { [string]: Content } = { ColorMap = Content.fromUri(envoyer(function(): any
					return Images.construire(Images.lire(`habitant_{n}_image`))
				end, `habitant_{n}`, Enum.AssetType.Image)) }
				local boite = Instance.new("Folder")
				boite.Name = cle
				AssetService:CreateSurfaceAppearanceAsync(carte).Parent = boite
				boite.Parent = habitants
			end
		end)
	end
	-- Le décor : beaucoup de petites formes, envoyées quatre par quatre.
	dire(`maintenant le décor : {#decor} petites formes.`)
	local suivante, ouvriers = 0, 0
	for _ = 1, 4 do
		ouvriers += 1
		task.spawn(function()
			while suivante < #decor do
				suivante += 1
				local cle = "objet_d_" .. decor[suivante]
				etape("décor " .. string.gsub(decor[suivante], "_", " "), function()
					if not pieces:FindFirstChild(cle) then
						local p, centre = piece(cle, 1, nil)
						p.Name = cle
						p:SetAttribute("Centre", centre)
						p.Parent = pieces
					end
				end)
			end
			ouvriers -= 1
		end)
	end
	while ouvriers > 0 do
		task.wait(0.5)
	end

	if #rates > 0 then
		warn(`VERTIGE : il manque {table.concat(rates, ", ")}. Recolle la même ligne pour réessayer ce qui manque.`)
		return
	end
	-- Tout est sur ton compte : les copies de secours quittent ce que les joueurs téléchargent, mais restent dans ton fichier.
	local integres = dossier:FindFirstChild("Integres")
	if integres then
		integres.Name = "Reserve"
		integres.Parent = ServerStorage
	end
	dire("C'EST PRÊT. Fais Ctrl + S, puis F5 : ce sont tes vrais titans.")
end

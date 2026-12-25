--!nocheck
-- Les skins de titan de la boutique, chacun sur son titan. Dossier donné : écrit aussi leurs images (largeur, puis rouge-vert-bleu).
return function(X, dossier)
	local fs = require("@lune/fs")
	local B, Images = X.Monde.config("Boutique"), X.M("Images")
	local Formes = X.Monde.config("Formes").Formes
	local ids = {}
	for id, o in B.Objets do if o.type == "skin_titan" then table.insert(ids, id) end end
	table.sort(ids)
	for _, id in ids do
		local o = B.Objets[id]
		local modele = if o.titan == "machoire" then "marteau" else o.titan
		if dossier then
			local base = Images.lire("titan_" .. modele .. "_image")
			local function sortir(nom, b)
				local l = buffer.readu16(b, 0) % 32768
				local n = l * l
				local px = buffer.create(n * 3)
				for i = 0, n - 1 do
					local c = 4 + buffer.readu8(b, 4 + 768 + i) * 3
					buffer.writeu16(px, i * 3, buffer.readu16(b, c)); buffer.writeu8(px, i * 3 + 2, buffer.readu8(b, c + 2))
				end
				fs.writeFile(dossier .. "/" .. nom .. "_" .. l .. ".rgb", buffer.tostring(px))
			end
			sortir("peau_" .. id, Images.repeindre(base, Images.peinture(o.look)))
			if o.look.braises then sortir("lueur_" .. id, Images.repeindre(base, Images.braises(o.look))) end
		end
		local r = X.CF.new(0, 3000, 0)
		local corps = X.M("Corps").nouveau(modele, 50, 3, r)
		X.M("Skins").habiller(corps, id)
		table.clear(X.Rendu.liste)
		for _ = 1, 90 do corps:avancer(1 / 60, r, X.V3.new(), { rythme = 1 }); X.Faux.image(1 / 60) end
		table.insert(X.Rendu.liste, { corps = corps })
		if not corps.propre then error("skin non posé : " .. id) end
		corps:habiller(X.M("Pieces").peau(modele .. "_muscle")); corps:habiller(nil)
		if corps.peau ~= corps.propre then error("skin perdu après la transformation : " .. id) end
		local vise = X.V3.new(0, 3000 + 50 * 0.62, 0)
		X.image(id, X.CF.lookAt(vise + X.CF.Angles(0, math.rad(22), 0) * X.V3.new(0, 4, -48), vise))
		table.clear(X.Rendu.liste)
	end
end

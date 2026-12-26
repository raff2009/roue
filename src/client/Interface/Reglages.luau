--!strict
-- Panneau de réglage, dans Studio seulement (touche P) : un curseur par valeur de Config.
-- Il change le jeu en direct. Quand une valeur te plaît, recopie-la dans le fichier Config indiqué.
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Parametres = require(script.Parent.Parametres)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Reglages = {}

local MODULES: { { any } } = { { "Vol", "VOL" }, { "Cables", "CÂBLES" }, { "Camera", "CAMÉRA" }, { "Combat", "COMBAT" }, { "TransformationConfig", "SCÈNE" }, { "Formes", "POUVOIRS" }, { "Gestes", "GESTES" } }

-- Toutes les valeurs chiffrées d'une table, avec leur chemin : { "Pouvoirs", "Jet", "duree" }.
local function nombres(t: any, chemin: { string }, sortie: { any }, profondeur: number)
	local cles = {}
	for cle, v in t do
		if type(cle) == "string" and (type(v) == "number" or type(v) == "table") then
			table.insert(cles, cle)
		end
	end
	table.sort(cles)
	for _, cle in cles do
		local v = t[cle]
		local c = table.clone(chemin)
		table.insert(c, cle)
		if type(v) == "number" then
			table.insert(sortie, { table_ = t, cle = cle, chemin = c, valeur = v })
		elseif profondeur < 3 then
			nombres(v, c, sortie, profondeur + 1)
		end
	end
end
Reglages.nombres = nombres

function Reglages.demarrer()
	if not RunService:IsStudio() then
		return
	end
	local page, racine = Kit.page("Reglages", 40, false)
	local p = Kit.panneau(racine, D(1, -14, 0.5, 0), D(0, 430, 1, -90), { AnchorPoint = V2(1, 0.5), Active = true })
	p.BackgroundTransparency = 0.04
	Kit.texte(p, "RÉGLAGES STUDIO", 22, { titre = true, pos = D2(20, 12), dim = D(1, -80, 0, 30) })
	local fichier = Kit.texte(p, "", 13, { couleur = C.TexteDoux, pos = D2(20, 40), dim = D(1, -40, 0, 18), coupe = true })
	local rang = Kit.defile(p, D2(16, 64), D(1, -32, 0, 38), "x")
	Kit.liste(rang, "x", 6)
	local z = Kit.defile(p, D2(18, 110), D(1, -36, 1, -128))
	Kit.liste(z, "y", 1)
	local boutons: { [string]: Kit.Bouton } = {}
	local function montrer(nom: string)
		Kit.teindre("parametres")
		for n, b in boutons do
			b.choisir(n == nom)
		end
		Kit.vider(z)
		z.CanvasPosition = Vector2.zero
		fichier.Text = `src/partage/Config/{nom}.luau : recopie-y les valeurs qui te plaisent`
		local liste: { any } = {}
		if nom == "Gestes" then
			fichier.Text = "Vitesse des gestes par titan : src/partage/Config/Formes.luau, « rythme » de chaque titan"
			for id, f in (require(Vertige.Config.Formes) :: any).Formes do
				nombres(f, { "Formes", id }, liste, 5) -- vie, vitesse, course, rythme… sans descendre plus bas
			end
		else
			nombres(require(Vertige.Config:FindFirstChild(nom)) :: any, {}, liste, 1)
		end
		for i, x in liste do
			local v = x.valeur
			local max = if v == 0 then 1 else math.abs(v) * 2.5
			local entier = v == math.floor(v) and math.abs(v) >= 20
			Parametres.curseur(z, {
				nom = table.concat(x.chemin, " › "), ordre = i, haut = 30, min = if v < 0 then -max else 0, max = max, valeur = v,
				dire = function(n: number): string
					return if entier then tostring(math.floor(n + 0.5)) else (string.gsub(string.format(if math.abs(v) < 0.1 then "%.4f" else "%.2f", n), "%.", ","))
				end,
				change = function(n: number, fini: boolean)
					n = if entier then math.floor(n + 0.5) else n
					x.table_[x.cle] = n
					if fini then
						-- Le serveur doit connaître la même valeur pour vérifier les coups et le vol.
						Reseau.Reglage:FireServer(if nom == "Gestes" then "Formes" else nom, table.concat(x.chemin, "."), n)
					end
				end,
			})
		end
	end
	for i, m in MODULES do
		boutons[m[1]] = Kit.bouton(rang, { nom = m[1], texte = m[2], taille = 14, marge = 10, auto = true, ordre = i, dim = D2(0, 32), action = function()
			montrer(m[1])
		end })
	end
	Kit.bouton(p, { nom = "Fermer", icone = "croix", tailleIcone = 18, marge = 2, pos = D(1, -14, 0, 14), ancre = V2(1, 0), dim = D2(32, 32), action = function()
		page.Enabled = false
		Contexte.bloque = false
	end })
	Contexte.sur("appui", function(action: string)
		if action == "reglages" then
			page.Enabled = not page.Enabled
			if Contexte.ecran == "jeu" then
				Contexte.bloque = page.Enabled
			end
			if page.Enabled then
				montrer("Vol")
			end
		end
	end)
end

return Reglages

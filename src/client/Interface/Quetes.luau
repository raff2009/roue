--!strict
-- Les quêtes du jour et de la semaine, écrites sur des affiches de parchemin.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Passe = require(script.Parent.Passe)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Quetes = {}

local ICONES: { [string]: string } = { titans = "crane", aides = "amis", missions = "porte", raids = "titan", missionsB = "epee", missionsA = "epee", sansChute = "bouclier", transformations = "serum", etoiles = "etoile", degats = "explosion" }

function Quetes.aPrendre(p: any): number
	local n = 0
	for _, q in Butin.quetes(os.time()) do
		if (p.quetes.progres[q.id] or 0) >= q.but and not p.quetes.prises[q.id] then
			n += 1
		end
	end
	return n
end

function Quetes.construire(parent: Frame): any
	local colonnes: { [string]: any } = {}
	for i, x in { { "jour", "QUÊTES DU JOUR" }, { "semaine", "QUÊTES DE LA SEMAINE" } } do
		local c = Kit.cadre(parent, D((i - 1) * 0.5, (i - 1) * 9, 0, 0), D(0.5, -9, 1, 0), { Name = x[1] })
		Kit.texte(c, x[2], 20, { titre = true, couleur = C.OrClair, pos = D2(2, 0), dim = D(1, -160, 0, 28) })
		local t = Kit.texte(c, "", 15, { x = "d", couleur = C.TexteDoux, pos = D(1, -2, 0, 2), ancre = V2(1, 0), dim = D2(190, 24) })
		local z = Kit.defile(c, D2(0, 36), D(1, 0, 1, -36))
		Kit.liste(z, "y", 12)
		Kit.marges(z, 4, 4)
		colonnes[x[1]] = { zone = z, temps = t }
	end
	local vues: { [string]: any } = {}
	local signature = ""
	local function peindre()
		local p = Contexte.profil
		if not p then
			return
		end
		local liste, jour, semaine = Butin.quetes(os.time())
		local s = jour .. "/" .. semaine
		if s ~= signature then
			signature = s
			vues = {}
			for _, c in colonnes do
				Kit.vider(c.zone)
			end
			for i, q in liste do
				local f = Kit.parchemin(colonnes[q.genre].zone, D2(0, 0), D(1, -10, 0, 128), { LayoutOrder = i, Name = q.id })
				local clou = Kit.fond(f, D(0.5, 0, 0, 9), D2(10, 10), C.Or, 0, { AnchorPoint = V2(0.5, 0.5) })
				Kit.coins(clou, 5)
				Kit.bord(clou, C.Encre, 1.2, 0.2)
				Kit.icone(f, ICONES[q.compte] or "cible", 40, C.RougeSombre, 2.6, D2(16, 22))
				Kit.texte(f, string.gsub(q.texte, "{n}", tostring(q.but)) :: any, 19, { titre = true, couleur = C.Encre, plis = true, pos = D2(72, 16), dim = D(1, -84, 0, 50) })
				local b = Kit.barre(f, D2(16, 70), D(1, -32 - 60, 0, 14), C.Vert, { rayon = 5 })
				local t = Kit.texte(f, "", 15, { titre = true, x = "d", couleur = C.Encre, pos = D(1, -14, 0, 66), ancre = V2(1, 0), dim = D2(70, 20) })
				local r = Kit.cadre(f, D2(16, 97), D(1, -180, 0, 24))
				Kit.liste(r, "x", 5)
				local n = 0
				for _, g in { { "or_", "or_", C.OrSombre }, { "xp", "xp", C.Encre }, { "cristaux", "cristal", Color3.fromHex("5B3FB0") } } :: { { any } } do
					if q[g[1]] then
						n += 2
						Kit.icone(r, g[2], 19, g[3], 1.9).LayoutOrder = n
						Kit.texte(r, Kit.nombre(q[g[1]]) .. "  ", 16, { titre = true, auto = true, couleur = C.Encre, ordre = n + 1 })
					end
				end
				local bouton = Kit.bouton(f, { nom = "Recuperer", texte = "RÉCUPÉRER", style = "vert", taille = 15, marge = 4, pos = D(1, -12, 1, -7), ancre = V2(1, 1), dim = D2(128, 32), action = function()
					Reseau.Demande:FireServer("quete", q.id)
				end })
				vues[q.id] = { q = q, barre = b, texte = t, bouton = bouton }
			end
		end
		for id, v in vues do
			local n = math.min(v.q.but, p.quetes.progres[id] or 0)
			v.barre.mettre(n / v.q.but)
			v.texte.Text = `{n} / {v.q.but}`
			local pris = p.quetes.prises[id] == true
			v.bouton.activer(n >= v.q.but and not pris)
			v.bouton.nommer(if pris then "RÉCUPÉRÉE" elseif n >= v.q.but then "RÉCUPÉRER" else "EN COURS")
		end
		local t = os.time()
		colonnes.jour.temps.Text = "Nouvelles dans " .. Passe.reste((jour + 1) * 86400 - t)
		colonnes.semaine.temps.Text = "Nouvelles dans " .. Passe.reste((semaine * 7 + 4) * 86400 - t)
	end
	Contexte.sur("profil", peindre)
	peindre()
	return { ouvrir = peindre }
end

return Quetes

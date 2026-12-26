--!strict
-- Les quêtes du jour et de la semaine : une ligne par quête, une grosse barre, et un bouton ALLER, puis RÉCUPÉRER, puis FAIT.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Passe = require(script.Parent.Passe)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Quetes = {}

-- Pour chaque sorte de quête : son icône, la couleur de sa case, et la page où l'on va pour la faire.
local SORTES: { [string]: { any } } = {
	titans = { "crane", C.Rouge, "missions" }, aides = { "amis", C.Bleu, "missions" }, missions = { "missions", C.Vert, "missions" }, raids = { "titan", C.RougeSombre, "raids" },
	missionsB = { "epee", C.Bleu, "missions" }, missionsA = { "epee", C.Rouge, "missions" }, sansChute = { "bouclier", C.Violet, "missions" }, transformations = { "serum", C.Or, "missions" },
	etoiles = { "etoile", C.OrSombre, "missions" },
}
Quetes.SORTES = SORTES

-- Combien de quêtes sont finies et pas encore récupérées.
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
	local z = Kit.defile(parent, D2(0, 0), D(1, 0, 1, 0))
	z.Name = "Liste"
	Kit.liste(z, "y", 10)
	Kit.marges(z, 6, 6)
	-- Le titre d'un groupe, et le temps avant les prochaines quêtes.
	local temps: { [string]: TextLabel } = {}
	for i, x in { { "jour", "QUÊTES DU JOUR" }, { "semaine", "QUÊTES DE LA SEMAINE" } } do
		local t = Kit.cadre(z, nil, D(1, -12, 0, 42), { Name = "Titre_" .. x[1], LayoutOrder = i * 100 })
		Kit.texte(t, x[2], 29, { pos = D2(4, 0), dim = D(1, -270, 1, 0), coupe = true })
		local f = Kit.fond(t, D(1, 0, 0.5, 0), D2(0, 34), C.Contour, 0.35, { AnchorPoint = V2(1, 0.5), AutomaticSize = Enum.AutomaticSize.X, Name = "Temps" })
		Kit.coins(f, 12)
		Kit.liste(f, "x", 6)
		Kit.marges(f, 10, 0)
		Kit.icone(f, "temps", 30)
		temps[x[1]] = Kit.texte(f, "", 18, { auto = true, ordre = 2 })
	end
	local vues: { [string]: any } = {}
	local signature = ""

	local function ligne(i: number, q: any): any
		local sorte: { any } = SORTES[q.compte] or { "cible", C.Bleu, "missions" } :: { any }
		local f = Kit.carte(z, nil, D(1, -12, 0, 96), C.Fond, { rayon = 18, contour = 4, props = { Name = q.id, LayoutOrder = (if q.genre == "jour" then 100 else 200) + i } })
		local case = Kit.fond(f, D2(10, 10), D2(76, 76), sorte[2], 0, { Name = "Image" })
		Kit.coins(case, 15)
		Kit.bord(case, C.Contour, 3, 0)
		Kit.motif(case, 0.85, nil, 15)
		Kit.icone(case, sorte[1], 72, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		Kit.texte(f, string.gsub(q.texte, "{n}", tostring(q.but)) :: any, 23, { pos = D2(102, 9), dim = D(1, -102 - 440, 0, 34), coupe = true })
		local barre = Kit.barre(f, D2(102, 50), D(1, -102 - 440, 0, 34), C.Vert, { rayon = 13, contour = 3 })
		local compte = Kit.texte(barre.o, "", 21, { x = "c", dim = UDim2.fromScale(1, 1), z = 4 })
		-- Ce qu'elle donne.
		local r = Kit.cadre(f, D(1, -194, 0.5, 0), D2(230, 80), { Name = "Gains", AnchorPoint = V2(1, 0.5) })
		Kit.liste(r, "x", 7, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
		for k, g in { { "or_", "or_", C.OrSombre }, { "xp", "xp", C.Vert }, { "cristaux", "cristal", C.Bleu } } :: { { any } } do
			if q[g[1]] then
				local c = Kit.fond(r, nil, D2(70, 74), (g[3] :: Color3):Lerp(C.Contour, 0.12), 0, { LayoutOrder = k, Name = g[1] })
				Kit.coins(c, 13)
				Kit.bord(c, C.Contour, 3, 0)
				Kit.icone(c, g[2], 48, nil, nil, D(0.5, 0, 0, 0), V2(0.5, 0)).ZIndex = 2
				Kit.texte(c, "+" .. Kit.nombre(q[g[1]]), 19, { x = "c", pos = D(0, 0, 1, -1), ancre = V2(0, 1), dim = D(1, 0, 0, 26), z = 3 })
			end
		end
		local bouton: Kit.Bouton
		local v: any = { q = q, f = f, barre = barre, compte = compte, r = r, etat = "" }
		bouton = Kit.bouton(f, { nom = "Recuperer", texte = "ALLER", style = "bleu", taille = 22, marge = 4, rayon = 16, relief = 7, pos = D(1, -12, 0.5, 0), ancre = V2(1, 0.5), dim = D2(172, 68), action = function()
			if v.etat == "prendre" then
				Reseau.Demande:FireServer("quete", q.id)
				Sons.jouer("ui_recompense")
				Kit.confettis(f, 18)
			else
				Contexte.dire("page", "jouer", sorte[3])
			end
		end })
		v.bouton = bouton
		local fait = Kit.cadre(f, D(1, -12, 0.5, 0), D2(172, 68), { AnchorPoint = V2(1, 0.5), Name = "Fait", Visible = false })
		Kit.liste(fait, "x", 8, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		Kit.icone(fait, "valide", 46)
		Kit.texte(fait, "FAIT", 26, { auto = true, couleur = C.VertClair, ordre = 2 })
		v.fait = fait
		return v
	end
	local function serrer()
		local compact = Kit.compact
		for _, v in vues do
			v.f.Size = D(1, -12, 0, if compact then 88 else 96)
		end
	end
	local function peindre()
		local p = Contexte.profil
		if not p then
			return
		end
		local liste, jour, semaine = Butin.quetes(os.time())
		local s = jour .. "/" .. semaine
		if s ~= signature then
			signature = s
			for _, v in vues do
				v.f:Destroy()
			end
			vues = {}
			for i, q in liste do
				vues[q.id] = ligne(i, q)
			end
			serrer()
		end
		for id, v in vues do
			local n = math.min(v.q.but, p.quetes.progres[id] or 0)
			v.barre.mettre(n / v.q.but)
			v.compte.Text = `{n} / {v.q.but}`
			local etat = if p.quetes.prises[id] then "fait" elseif n >= v.q.but then "prendre" else "aller"
			if etat ~= v.etat then
				v.etat = etat
				v.bouton.o.Visible, v.fait.Visible = etat ~= "fait", etat == "fait"
				v.bouton.teindre(if etat == "prendre" then "vert" else "bleu")
				v.bouton.nommer(if etat == "prendre" then "RÉCUPÉRER" else "ALLER")
				v.f.BackgroundColor3 = if etat == "prendre" then C.OrSombre elseif etat == "fait" then C.Fond:Lerp(C.Contour, 0.4) else C.Fond
				v.barre.teinter(if etat == "prendre" then C.Or else C.Vert)
				if etat == "prendre" and not v.reflet then
					v.reflet = Kit.reflet(v.bouton.plaque, 2, 16)
				end
			end
		end
		local t = os.time()
		temps.jour.Text = "Nouvelles dans " .. Passe.reste((jour + 1) * 86400 - t)
		temps.semaine.Text = "Nouvelles dans " .. Passe.reste((semaine * 7 + 4) * 86400 - t)
	end
	Kit.selonEcran(serrer)
	Contexte.sur("profil", peindre)
	peindre()
	return {
		ouvrir = function()
			peindre()
			Kit.cascade(z)
		end,
		-- À la manette : d'abord une quête à récupérer.
		premier = function(): GuiObject?
			local choix: any = nil
			for _, v in vues do
				if v.etat == "prendre" or (not choix and v.etat == "aller") then
					choix = v
				end
			end
			return choix and choix.bouton.o
		end,
	}
end

return Quetes

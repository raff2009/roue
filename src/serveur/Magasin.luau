--!strict
-- LA BOUTIQUE, côté serveur : achats en pièces et en cristaux, coffres, codes, produits en Robux, potions.
-- Le joueur demande, le serveur vérifie le prix, l'argent et la possession, puis donne.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Boutique)
local Coffres = require(Vertige.Config.Coffres)
local Chances = require(Vertige.Commun.Chances)
local Reseau = require(Vertige.Commun.Reseau)
local Donnees = require(script.Parent.Donnees)
local Codes = require(script.Parent.Codes)
local Gains = require(script.Parent.Gains)
local Pass = require(script.Parent.Pass)
local Quetes = require(script.Parent.Quetes)
local Magasin = {}
local alea = Random.new()
local ACHATS_GARDES = 200 -- numéros d'achats retenus par joueur, pour ne jamais donner deux fois

local function dire(j: Player, quoi: string, ...: any)
	Reseau.Magasin:FireClient(j, quoi, ...)
end
local function finir(j: Player, lots: { any }?)
	Donnees.envoyer(j)
	if lots then
		dire(j, "gain", lots)
	end
	task.spawn(Donnees.sauver, j)
end

-------------------------------------------------------------- Pièces et cristaux
function Magasin.acheter(j: Player, id: any)
	local p = Donnees.de(j)
	local o = type(id) == "string" and C.Objets[id]
	if not p or not o then
		return
	end
	local prix, monnaie = C.prix(id)
	if not prix or not monnaie then
		dire(j, "refus", "Cet objet ne s'achète pas ici.")
	elseif o.type ~= "potion" and p.objets[id] then
		dire(j, "refus", "Tu as déjà cet objet.")
	elseif (p :: any)[monnaie] < prix then
		dire(j, "manque", monnaie, prix - (p :: any)[monnaie])
	else
		(p :: any)[monnaie] -= prix
		finir(j, { Gains.objet(p, id) })
	end
end

function Magasin.utiliser(j: Player, id: any)
	local p = Donnees.de(j)
	local o = type(id) == "string" and C.Objets[id]
	if not p or not o or o.type ~= "potion" or (p.potions[id] or 0) < 1 then
		return
	end
	local reste = p.actives[o.gain] or 0
	if reste + o.minutes * 60 > C.PotionMax * 3600 then
		dire(j, "refus", `Tu as déjà {C.PotionMax} heures de cette potion en réserve.`)
		return
	end
	p.potions[id] = if p.potions[id] > 1 then p.potions[id] - 1 else nil :: any
	p.actives[o.gain] = reste + o.minutes * 60 -- la durée s'ajoute, jamais le multiplicateur
	finir(j)
	dire(j, "potion", id)
end

function Magasin.pass(j: Player, n: any, premium: any)
	local p = Donnees.de(j)
	local lots = p and Pass.prendre(p, n, premium)
	if lots and #lots > 0 then
		finir(j, lots)
	end
end

function Magasin.quete(j: Player, id: any)
	local p = Donnees.de(j)
	local lots = p and Quetes.prendre(p, id)
	if lots then
		finir(j, lots)
	end
end

-- Il a regardé l'inventaire (ou ses familles) : plus de pastille « nouveau ».
function Magasin.vu(j: Player, quoi: any)
	local p = Donnees.de(j)
	local change = false
	local liste: { [string]: boolean } = if p then p.nouveaux else {}
	for id in liste do
		if (string.sub(id, 1, 8) == "famille_") == (quoi == "famille") then
			liste[id] = nil
			change = true
		end
	end
	if change then
		Donnees.envoyer(j)
	end
end

-- Choisit sa famille active, parmi celles qu'il a gagnées.
function Magasin.famille(j: Player, id: any)
	local p = Donnees.de(j)
	if p and type(id) == "string" and p.familles[id] and p.famille ~= id then
		p.famille = id
		finir(j)
	end
end

-- Un code à 6 chiffres. Tout se vérifie dans Codes, que les joueurs ne peuvent pas lire.
function Magasin.code(j: Player, code: any)
	local p = Donnees.de(j)
	if not p then
		return
	end
	local reponse, x = Codes.essayer(j, p, code)
	if reponse == "bon" then
		finir(j)
	end
	dire(j, "code", reponse, x)
end

-------------------------------------------------------------- Coffres
-- Roblox dit, joueur par joueur, si les tirages au sort payés sont interdits dans son pays.
-- Tant qu'on ne sait pas, on ne vend pas : la question est reposée à chaque essai.
local interdits: { [Player]: boolean } = {}
Players.PlayerRemoving:Connect(function(j)
	interdits[j] = nil
end)
function Magasin.interdit(j: Player): boolean?
	if interdits[j] == nil then
		local ok, r = pcall(function(): any
			return PolicyService:GetPolicyInfoForPlayerAsync(j)
		end)
		if ok and type(r) == "table" and type(r.ArePaidRandomItemsRestricted) == "boolean" and j.Parent then
			interdits[j] = r.ArePaidRandomItemsRestricted
			j:SetAttribute("SansCoffre", r.ArePaidRandomItemsRestricted)
			Donnees.envoyer(j)
		end
	end
	return interdits[j]
end

-- Le joueur dit seulement « je veux ouvrir ce coffre ». Le prix et le tirage viennent d'ici.
function Magasin.coffre(j: Player, id: any)
	local c = type(id) == "string" and Coffres.Liste[id]
	if not c or not Coffres.Ouverts then
		return
	end
	local interdit = Magasin.interdit(j) -- peut attendre la réponse de Roblox : on relit la sauvegarde après
	local p = Donnees.de(j)
	if not p then
		return
	elseif interdit == nil then
		dire(j, "refus", "Roblox ne répond pas. Réessaie dans un instant.")
	elseif interdit then
		dire(j, "refus", "Les coffres ne sont pas disponibles dans ton pays. Tu peux acheter les skins directement.")
	elseif (p :: any)[c.monnaie] < c.prix then
		dire(j, "manque", c.monnaie, c.prix - (p :: any)[c.monnaie])
	else
		(p :: any)[c.monnaie] -= c.prix
		local lot = Chances.tirer(Chances.coffre(id), alea)[1]
		local gain: any
		if lot.id then
			gain = Gains.objet(p, lot.id, Coffres.Doublon)
		elseif lot.ligne.genre == "cristaux" then
			p.cristaux += lot.ligne.nombre or 0
			gain = { genre = "cristaux", nombre = lot.ligne.nombre, rarete = lot.ligne.rarete }
		else
			p.or_ += lot.ligne.nombre or 0
			gain = { genre = "or_", nombre = lot.ligne.nombre, rarete = lot.ligne.rarete }
		end
		finir(j)
		dire(j, "coffre", id, gain)
	end
end

-- Un skin acheté directement, à prix fixe : une offre du jour, ou n'importe lequel pour ceux qui n'ont pas le droit aux coffres.
function Magasin.direct(j: Player, id: any)
	local p = Donnees.de(j)
	local o = type(id) == "string" and C.Objets[id]
	if not p or not o or not o.skin or o.exclusif then
		return
	end
	local prix, _, offre = Chances.direct(id, os.time())
	if not offre and interdits[j] ~= true then
		dire(j, "refus", "Cette offre est terminée. Regarde les nouvelles !")
	elseif p.objets[id] then
		dire(j, "refus", "Tu as déjà ce skin.")
	elseif p.cristaux < prix then
		dire(j, "manque", "cristaux", prix - p.cristaux)
	else
		p.cristaux -= prix
		finir(j, { Gains.objet(p, id) })
	end
end

-- Le cadeau du jour. Le joueur dit « je le prends » : le jour et le cadeau viennent d'ici.
function Magasin.cadeau(j: Player)
	local p = Donnees.de(j)
	if not p then
		return
	end
	local n, pret = C.cadeau(p.cadeau, os.time())
	if not pret then
		dire(j, "refus", "Ton prochain cadeau arrive demain.")
		return
	end
	p.cadeau.jour, p.cadeau.rang = math.floor(os.time() / 86400), n
	local x = C.Cadeaux[n]
	local lot: any
	if x.objet then
		lot = Gains.objet(p, x.objet)
	elseif x.c then
		p.cristaux += x.c
		lot = { genre = "cristaux", nombre = x.c, rarete = "rare" }
	else
		p.or_ += x.o
		lot = { genre = "or_", nombre = x.o, rarete = "commun" }
	end
	finir(j, { lot })
end

-------------------------------------------------------------- Robux
type Produit = { genre: string, x: any }
local produits: { [number]: Produit } = {}
local parCle: { [string]: Produit } = {}
local function ajouter(cle: string, numero: number, q: Produit)
	parCle[cle] = q
	if numero > 0 then
		if produits[numero] then
			warn(`VERTIGE : le produit {numero} est écrit deux fois dans Config/Boutique.`)
		end
		produits[numero] = q
	end
end
for _, x in C.Packs do
	ajouter(x.id, x.produit, { genre = "pack", x = x })
end
for id, o in C.Objets do
	if o.produit then
		ajouter(id, o.produit, { genre = "objet", x = id })
	end
end
for _, s in C.Saisons do
	ajouter("pass_" .. s.numero, s.produit, { genre = "pass", x = s })
end

-- Sert aux essais : associe un numéro de produit à une ligne de Config/Boutique.
function Magasin.connaitre(cle: string, numero: number)
	ajouter(cle, numero, parCle[cle])
end

local function livrer(p: any, q: Produit): { any }
	if q.genre == "pack" then
		if q.x.or_ then
			p.or_ += q.x.or_
			return { { genre = "or_", nombre = q.x.or_, rarete = "legendaire" } }
		end
		p.cristaux += q.x.cristaux
		return { { genre = "cristaux", nombre = q.x.cristaux, rarete = "legendaire" } }
	elseif q.genre == "objet" then
		return { Gains.objet(p, q.x) }
	end
	p.premiums[tostring(q.x.numero)] = true
	return { { genre = "pass", nombre = q.x.numero, rarete = "legendaire" } }
end

-- LE SEUL endroit qui reçoit les achats en Robux. Roblox rappelle tant qu'on n'a pas répondu « donné » :
-- le numéro de l'achat est gardé dans la sauvegarde, avec ce qu'il a donné, pour ne jamais le donner deux fois.
function Magasin.recu(info: any): Enum.ProductPurchaseDecision
	local PAS_ENCORE, DONNE = Enum.ProductPurchaseDecision.NotProcessedYet, Enum.ProductPurchaseDecision.PurchaseGranted
	local j = Players:GetPlayerByUserId(info.PlayerId)
	local q = produits[info.ProductId]
	if not j or not q then
		if not q then
			warn(`VERTIGE : achat du produit {info.ProductId}, inconnu dans Config/Boutique.`)
		end
		return PAS_ENCORE
	end
	local debut = os.clock()
	while not Donnees.de(j) and j.Parent and os.clock() - debut < 20 do
		task.wait(0.25)
	end
	local p = Donnees.de(j)
	if not p or not Donnees.ouverte(j) then
		return PAS_ENCORE
	end
	if not table.find(p.achats, info.PurchaseId) then
		table.insert(p.achats, info.PurchaseId)
		while #p.achats > ACHATS_GARDES do
			table.remove(p.achats, 1)
		end
		local lots = livrer(p, q)
		Donnees.envoyer(j)
		dire(j, "gain", lots)
	end
	-- On ne répond « donné » qu'une fois la sauvegarde vraiment écrite.
	return if Donnees.sauver(j, false, 5) then DONNE else PAS_ENCORE
end

-- Dans Studio, un produit qui n'existe pas encore est offert, pour pouvoir tout essayer.
function Magasin.essayer(j: Player, cle: any)
	local p = Donnees.de(j)
	local q = if type(cle) == "string" then parCle[cle] else nil
	if RunService:IsStudio() and C.AchatsTestDansStudio and p and q then
		finir(j, livrer(p, q))
	end
end

function Magasin.demarrer()
	MarketplaceService.ProcessReceipt = Magasin.recu
	for id, c in Coffres.Liste do
		local total = 0
		for _, l in c.lots do
			total += l[1]
		end
		if math.abs(total - 100) > 0.001 then
			warn(`VERTIGE : les chances du coffre « {id} » font {total} au lieu de 100 (Config/Coffres).`)
		end
	end
	-- Les potions ne s'usent que pendant que le joueur est là.
	task.spawn(function()
		local avant = os.clock()
		while true do
			task.wait(1)
			local dt = os.clock() - avant
			avant = os.clock()
			for _, j in Players:GetPlayers() do
				local p = Donnees.de(j)
				if p then
					for quoi, reste in p.actives do
						if reste > 0 then
							p.actives[quoi] = math.max(0, reste - dt)
							if reste - dt <= 0 then
								Donnees.envoyer(j)
								dire(j, "potionFinie", quoi)
							end
						end
					end
				end
			end
		end
	end)
end

return Magasin

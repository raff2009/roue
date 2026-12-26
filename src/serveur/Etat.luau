--!strict
-- Ce que le serveur sait de chaque joueur en jeu. Partagé par tous les autres fichiers du serveur.
local Etat = {}
export type Forme = {
	id: string, e: any, taille: number, debut: number, fin: number, vie: number, energie: number, armure: number, rythme: number,
	cases: { string }, sort: boolean, veutSortir: boolean, -- ses trois capacités choisies ; vrai pendant qu'il se détransforme
	formation: number?, -- la capacité en cours se forme jusque-là : on peut quand même sortir du titan
	dernierCoup: number, charge: number, attentes: { [string]: number }, -- charge : heure jusqu'à laquelle une capacité l'occupe
	garde: boolean, gardeDebut: number, gardeFin: number, contre: number,
	vite: number, durci: number, rage: number, fatigue: number, reductionFin: number, vapeur: number, hypnose: number, porteFin: number,
	serie: number, serieId: any, tient: any, arme: string?, direction: Vector3?, point: Vector3?,
}
export type Joueur = {
	joueur: Player, numero: number, perso: Model?, racine: BasePart?, humanoide: Humanoid?,
	vivant: boolean, vies: number, protege: number, pris: any, clics: number, forme: Forme?, enScene: boolean,
	jauge: number, lame: number, paires: number, recharge: number, dernierCoup: number, dernierSoin: number, dernierDegat: number, caisse: number,
	cables: { [string]: any }, coupes: number,
	gaz: number, gazMax: number, boost: number?, gazEnvoi: number, gazDit: number, -- le vrai gaz, gardé par le serveur
	arme: string, lances: number, bras: { G: boolean, D: boolean }, dernierTir: number, -- lances
	charge: number?, ravitaille: any, change: number, dernierMur: number,
	stats: { nuques: number, degats: number, gros: number, aides: number, morts: number },
	actif: number, arrivee: number, repere: Vector3?, -- secondes où il a bougé ou agi, heure d'arrivée
	monde: boolean, -- son écran a fini de préparer la mission
	bruit: { t: number, p: Vector3, r: number, vif: boolean }?, -- dernier bruit fait, que les titans peuvent entendre
}
Etat.joueurs = {} :: { [Player]: Joueur }
Etat.mode = "" -- essai, mission ou raid
Etat.economie = 1 -- coût du gaz dans la partie en cours, fixé une seule fois au début de la mission

local numero = 0
function Etat.ajouter(j: Player): Joueur
	numero = numero % 250 + 1
	j:SetAttribute("Numero", numero)
	local e: Joueur = {
		joueur = j, numero = numero, perso = nil, racine = nil, humanoide = nil,
		vivant = false, vies = 0, protege = 0, pris = nil, clics = 0, forme = nil, enScene = false,
		jauge = 0, lame = 100, paires = 3, recharge = 0, dernierCoup = 0, dernierSoin = 0, dernierDegat = 0, caisse = 0,
		cables = {}, coupes = 0,
		gaz = 100, gazMax = 100, boost = nil, gazEnvoi = 0, gazDit = 100,
		arme = "lames", lances = 0, bras = { G = false, D = false }, dernierTir = 0,
		charge = nil, ravitaille = nil, change = 0, dernierMur = 0,
		bruit = nil, monde = false, actif = 0, arrivee = os.clock(), repere = nil,
		stats = { nuques = 0, degats = 0, gros = 0, aides = 0, morts = 0 },
	}
	Etat.joueurs[j] = e
	return e
end

-- Centre du corps et largeur : un joueur, ou le titan qu'il est devenu.
function Etat.corps(e: Joueur): (Vector3, number)
	local r = e.racine
	if not r then
		return Vector3.zero, 0
	end
	if e.forme then
		return r.Position + Vector3.new(0, e.forme.taille * 0.42, 0), e.forme.taille * 0.2
	end
	return r.Position, 2.6
end

-- Un joueur fait du bruit : jet de gaz (vif) ou explosion de lance.
function Etat.faireBruit(e: Joueur, p: Vector3, rayon: number, vif: boolean)
	local b = e.bruit
	if b and os.clock() - b.t < 0.4 and b.r > rayon then
		return -- un bruit plus fort couvre celui-ci
	end
	e.bruit = { t = os.clock(), p = p, r = rayon, vif = vif }
end

function Etat.actif(e: Joueur): boolean
	return e.vivant and e.racine ~= nil and not e.enScene
end

-- Envoie un message à tous les joueurs de la partie, et à eux seulement.
function Etat.diffuser(message: RemoteEvent | UnreliableRemoteEvent, ...: any)
	for j in Etat.joueurs do
		(message :: RemoteEvent):FireClient(j, ...)
	end
end

return Etat

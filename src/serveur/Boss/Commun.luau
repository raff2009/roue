--!strict
-- Ce que tous les boss partagent : phases, suites de coups, poursuite.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Titans)
local Raids = require(Vertige.Config.Raids)
local Gestes = require(Vertige.Commun.Gestes)
local GestesCris = require(Vertige.Commun.GestesCris)
local Cris = require(Vertige.Config.Cris)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Serveur = script.Parent.Parent
local Titans = require(Serveur.Titans)
local Etat = require(Serveur.Etat)
local Commun = {}
local h = Maths.hasard(os.time() % 77777)
Commun.h = h

-- Fabrique la base d'un boss. Chaque module ajoute ensuite ses propres règles.
function Commun.nouveau(): any
	local b: any = { phase = 1, file = {}, t = nil, vitesse = 1, multiNuque = 1 }
	function b.annuler()
		b.file = {}
	end
	function b.surPhase(_phase: number) end
	function b.surCoup(_t: any, zone: string, degats: number, _e: any): (number, string, boolean)
		if zone == "nuque" then
			return degats * b.multiNuque * (if _t.etat == "genoux" then 1.25 else 1), "nuque", false
		end
		return degats, "touche", false
	end
	return b
end

-- Il crie, s'il en a le droit (Config/Cris) ; sinon il se redresse en silence.
function Commun.crier(t: any)
	local c = Cris.de(t.modele)
	if c.crie then
		-- Son geste avance à la vitesse du son, quelle que soit sa taille.
		Titans.montrer(t, c.geste, Cris.Inspire + GestesCris.duree(t.modele) + 0.3, 1 / t.rythmeBase)
	else
		Titans.montrer(t, "defier", 2.1)
	end
end

function Commun.signaler(t: any, quoi: string, ...: any)
	Etat.diffuser(Reseau.Titan, "boss", t.id, quoi, ...)
end

-- Change de phase quand la vie passe un seuil. Renvoie vrai si le boss est occupé à crier.
function Commun.phases(b: any, t: any): boolean
	local part = t.vie / t.vieMax
	local phase = 1
	for i, seuil in Raids.Phases do
		if part <= seuil then
			phase = i + 1
		end
	end
	if phase > b.phase then
		b.phase = phase
		b.file = {}
		Commun.signaler(t, "phase", phase)
		Titans.montrer(t, "defier", 2.1) -- sans cri : seule la rage de l'Assaillant fait hurler un boss en plein combat
		t.attaque.quand = nil
		-- Le souffle repousse sans blesser.
		for _, e in Etat.joueurs do
			if Etat.actif(e) and e.racine and (e.racine.Position - t.pos).Magnitude < t.taille * 2 then
				Reseau.Combat:FireClient(e.joueur, "souffle", t.pos, 70)
			end
		end
		b.surPhase(phase)
		return true
	end
	return false
end

-- Lance une suite de coups : chaque coup part avant la fin du retour du précédent.
function Commun.suite(b: any, t: any, noms: { string }, facteur: number?)
	b.file = table.clone(noms)
	local function suivant()
		local nom = table.remove(b.file, 1)
		local cible = t.cible
		if not nom or t.mort or t.etat ~= "libre" or not cible or not Etat.actif(cible) then
			b.file = {}
			return
		end
		local p = (Etat.corps(cible))
		local q = Titans.attaquer(t, C.Attaques[nom], p, facteur)
		if #b.file > 0 then
			q.fin = math.min(q.fin, q.impact + Gestes.Liste[q.geste].fenetre + 0.12)
		end
		q.apres = suivant
	end
	suivant()
end

-- Comportement de base : approcher, puis frapper avec ce qui peut toucher.
function Commun.chasser(b: any, t: any, dt: number, attaques: { string }, combos: { { string } }?, partCombo: number?)
	local cible = t.cible
	if not cible then
		t.vitesse = Maths.versNombre(t.vitesse, 0, 4, dt)
		return
	end
	local p = (Etat.corps(cible))
	local plat = Maths.plat(p - t.pos)
	if os.clock() >= t.prochaine then
		if combos and Maths.tirer(h) < (partCombo or 0.5) then
			local bons = {}
			for _, combo in combos do
				if #Titans.attaquesPossibles(t, p, { combo[1] }) > 0 then
					table.insert(bons, combo)
				end
			end
			if #bons > 0 then
				Commun.suite(b, t, Maths.choisir(h, bons), b.vitesse)
				return
			end
		end
		local noms = Titans.attaquesPossibles(t, p, attaques)
		if #noms > 0 then
			Titans.attaquer(t, C.Attaques[Titans.tirerAttaque(noms)], p, b.vitesse)
			return
		end
	end
	if plat.Magnitude < t.taille * 0.32 then
		t.vitesse = Maths.versNombre(t.vitesse, 0, 5, dt)
		if plat.Magnitude > 3 then
			Titans.tourner(t, plat, dt)
		end
	else
		Titans.marcher(t, p, t.course * b.vitesse, dt)
	end
end

return Commun

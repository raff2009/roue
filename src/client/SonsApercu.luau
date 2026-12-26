--!strict
--!native
--!optimize 2
-- Dans Studio seulement : joue la version légère des sons, rangée dans le jeu, sans rien avoir à importer.
-- Une fois le jeu publié, Roblox ne permet plus de jouer des sons de cette façon : il faut les 5 fichiers importés (Config/Sons).
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Apercu = {}

local BLOC, OCTETS = 1024, 516 -- échantillons par bloc, et leur poids
local FREQUENCE, SORTIE = 22050, 48000
local PAQUET = 512 -- images de son écrites à la fois
local ECHO = 640 -- décalage qui donne de la largeur aux musiques

local PAS = { 7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767 }
local SAUTS = { -1, -1, -1, -1, 2, 4, 6, 8 }

local planches: { [string]: buffer } = {}
local PATIENCE = 300 -- secondes laissées à Studio pour faire arriver un gros morceau de son
Apercu.possible = false -- vrai si ce Studio accepte de jouer des sons calculés
Apercu.refus = false -- vrai si ce Studio l'interdit (partie ouverte à plusieurs avec Team Create)

export type Voix = {
	noeud: any, large: boolean, source: buffer?, place: number, n: number, pos: number, vitesse: number, volume: number, actuel: number,
	boucle: boolean, joue: boolean, bloc: number, t: buffer, echo: buffer?, e: number,
}
local voix: { Voix } = {}
local sortieG, sortieD = buffer.create(PAQUET * 4), buffer.create(PAQUET * 4)

-- Les gros morceaux arrivent quelques secondes après le début : on les attend, sans jamais abandonner au premier retard.
local function attendre(parent: Instance, nom: string): Instance?
	local fin = os.clock() + PATIENCE
	while true do
		local x = parent:FindFirstChild(nom)
		if x or os.clock() > fin then
			return x
		end
		task.wait(0.1)
	end
end

-- Charge une planche en arrière-plan. Rend vrai quand elle est prête. On peut redemander : rien n'est refusé pour toujours.
function Apercu.charger(nom: string): boolean
	if planches[nom] then
		return true
	end
	if Apercu.refus or not RunService:IsStudio() then
		return false
	end
	if not Apercu.possible then
		Apercu.possible = pcall(function()
			local essai: any = Instance.new("AudioStreamWriter")
			local _ = essai:Space()
			essai:Destroy()
		end)
		if not Apercu.possible then
			Apercu.refus = true
			return false
		end
	end
	local range = attendre(ReplicatedStorage, "SonsApercu")
	local dossier = range and attendre(range, nom)
	if not dossier then
		return false
	end
	local morceaux: { string } = {}
	local total = dossier:GetAttribute("Morceaux") or #dossier:GetChildren()
	for i = 1, total :: number do
		local m = attendre(dossier, "P" .. i)
		if not m then
			return false
		end
		table.insert(morceaux, require(m :: any) :: any)
		if i % 4 == 0 then
			task.wait()
		end
	end
	local ok, b = pcall(function()
		return EncodingService:Base64Decode(buffer.fromstring(table.concat(morceaux)))
	end)
	if ok then
		planches[nom] = b
	end
	return ok
end
function Apercu.prete(nom: string): boolean
	return planches[nom] ~= nil
end

local function tete(source: buffer, place: number, k: number): number
	return buffer.readi16(source, place + k * OCTETS) / 32768
end

-- Décompresse un bloc. On garde un échantillon avant et deux après, pour un son lisse d'un bloc à l'autre.
local function lire(v: Voix, k: number)
	local source, t = v.source :: buffer, v.t
	buffer.writef32(t, 0, if k == v.bloc + 1 then buffer.readf32(t, BLOC * 4) else tete(source, v.place, k))
	local o = v.place + k * OCTETS
	local p, s = buffer.readi16(source, o), buffer.readu8(source, o + 2)
	for i = 0, BLOC // 2 - 1 do
		local double = buffer.readu8(source, o + 4 + i)
		for q = 0, 1 do
			local c = if q == 0 then double % 16 else double // 16
			local pas = PAS[s + 1]
			local d = pas // 8
			if c % 8 >= 4 then
				d += pas
			end
			if c % 4 >= 2 then
				d += pas // 2
			end
			if c % 2 == 1 then
				d += pas // 4
			end
			p = math.clamp(if c >= 8 then p - d else p + d, -32768, 32767)
			s = math.clamp(s + SAUTS[c % 8 + 1], 0, 88)
			buffer.writef32(t, (i * 2 + q + 1) * 4, p / 32768)
		end
	end
	local suivant = 0
	if (k + 1) * BLOC < v.n then
		suivant = tete(source, v.place, k + 1)
	elseif v.boucle then
		suivant = tete(source, v.place, 0)
	end
	-- Après le dernier échantillon : le début de la boucle, ou le silence.
	local fin = math.min(BLOC, v.n - k * BLOC)
	buffer.writef32(t, (fin + 1) * 4, suivant)
	buffer.writef32(t, (fin + 2) * 4, suivant)
	v.bloc = k
end

-- Calcule un paquet de son pour une voix.
local function calculer(v: Voix)
	local pas = v.vitesse * FREQUENCE / SORTIE
	local pos, n, t, echo = v.pos, v.n, v.t, v.echo
	local vol, dv = v.actuel, (v.volume - v.actuel) / PAQUET
	for i = 0, PAQUET - 1 do
		if pos >= n then
			if not v.boucle then
				v.joue = false
				for j = i, PAQUET - 1 do
					buffer.writef32(sortieG, j * 4, 0)
					buffer.writef32(sortieD, j * 4, 0)
				end
				break
			end
			pos -= n
		end
		local e = pos // 1
		local k = e // BLOC
		if k ~= v.bloc then
			lire(v, k)
		end
		local f, q = pos - e, (e - k * BLOC) * 4
		local a, b, c, d = buffer.readf32(t, q), buffer.readf32(t, q + 4), buffer.readf32(t, q + 8), buffer.readf32(t, q + 12)
		local x = ((((d - a) * 0.5 + 1.5 * (b - c)) * f + a - 2.5 * b + 2 * c - d * 0.5) * f + (c - a) * 0.5) * f + b
		vol += dv
		if echo then
			local z = buffer.readf32(echo, v.e * 4) * 0.42
			buffer.writef32(echo, v.e * 4, x)
			v.e = (v.e + 1) % ECHO
			buffer.writef32(sortieG, i * 4, (x + z) * vol)
			buffer.writef32(sortieD, i * 4, (x - z) * vol)
		else
			buffer.writef32(sortieG, i * 4, x * vol)
		end
		pos += pas
	end
	v.pos, v.actuel = pos, v.volume
end

-- Une voix neuve : son « noeud » se branche avec un Wire, comme un AudioPlayer.
function Apercu.voix(large: boolean): Voix?
	if not Apercu.possible then
		return nil
	end
	local w: any = Instance.new("AudioStreamWriter")
	w.Name = "Apercu"
	pcall(function()
		w.WindowSize = Enum.AudioWindowSize.Large
		w.Layout = if large then Enum.AudioChannelLayout.Stereo else Enum.AudioChannelLayout.Mono
	end)
	local v: Voix = {
		noeud = w, large = large, source = nil, place = 0, n = 0, pos = 0, vitesse = 1, volume = 0, actuel = 0,
		boucle = false, joue = false, bloc = -9, t = buffer.create((BLOC + 3) * 4), echo = if large then buffer.create(ECHO * 4) else nil, e = 0,
	}
	table.insert(voix, v)
	return v
end
function Apercu.lancer(v: Voix, planche: string, place: number, n: number, boucle: boolean)
	v.source, v.place, v.n, v.boucle = planches[planche], place, n, boucle
	v.pos, v.bloc, v.actuel, v.joue = 0, -9, v.volume, v.source ~= nil
end
function Apercu.oublier(v: Voix)
	local i = table.find(voix, v)
	if i then
		table.remove(voix, i)
	end
	v.joue = false
	v.noeud:Destroy()
end

function Apercu.avancer()
	for _, v in voix do
		local tours = 0
		while v.joue and tours < 12 and v.noeud:Space() >= PAQUET do
			tours += 1
			calculer(v)
			v.noeud:Write(if v.large then { sortieG, sortieD } else { sortieG })
		end
	end
end

return Apercu

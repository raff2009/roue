--!strict
-- Tous les sons : effets dans le monde, interface, musiques qui se fondent, et le monde qui s'étouffe.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Liste = require(Vertige.Config.Sons)
local Contexte = require(script.Parent.Contexte)
local Sons = {}

local groupes: { [string]: SoundGroup } = {}
for _, nom in { "effets", "interface", "musique" } do
	local g = Instance.new("SoundGroup")
	g.Name = nom
	g.Volume = 1
	g.Parent = SoundService
	groupes[nom] = g
end
local sourdine = Instance.new("EqualizerSoundEffect")
sourdine.HighGain, sourdine.MidGain, sourdine.LowGain = 0, 0, 0
sourdine.Parent = groupes.effets

local MAX = 40 -- sons joués en même temps, au maximum
local actifs = 0

-- Un son glissé dans ReplicatedStorage > Sons, avec le bon nom, remplace celui de Config/Sons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function preparer(nom: string): Sound?
	local d = Liste[nom]
	local range = ReplicatedStorage:FindFirstChild("Sons")
	local mien = range and range:FindFirstChild(nom)
	local id = if mien and mien:IsA("Sound") then mien.SoundId elseif d then d.id else ""
	if not d or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = nom
	s.SoundId = id
	s.Volume = d.volume
	-- Les vitesses de Config/Sons servent à déguiser les sons de remplacement de Roblox.
	s.PlaybackSpeed = if mien then 1 else d.vitesse or 1
	s.Looped = d.boucle == true
	s.SoundGroup = groupes[d.groupe or "effets"]
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = (d.portee or 160) * 0.12
	s.RollOffMaxDistance = d.portee or 160
	return s
end

-- Charge tous les sons d'avance : sans ça, le premier coup de lame s'entendrait en retard.
function Sons.precharger()
	local liste: { Instance } = {}
	for nom in Liste do
		local s = preparer(nom)
		if s then
			table.insert(liste, s)
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(liste)
	end)
	for _, s in liste do
		s:Destroy()
	end
end

-- Joue un son. `ou` : une position, une pièce, ou rien pour un son dans les oreilles.
function Sons.jouer(nom: string, ou: (Vector3 | Instance)?, volume: number?, vitesse: number?)
	if actifs >= MAX then
		return
	end
	local s = preparer(nom)
	if not s then
		return
	end
	s.Volume *= volume or 1
	s.PlaybackSpeed *= (vitesse or 1) * (0.95 + math.random() * 0.1)
	local support: Instance? = nil
	if typeof(ou) == "Vector3" then
		local a = Instance.new("Attachment")
		a.Position = ou
		a.Parent = workspace.Terrain
		support = a
		s.Parent = a
	else
		s.Parent = (ou :: any) or SoundService
	end
	actifs += 1
	local fini = false
	local function fin()
		if fini then
			return
		end
		fini = true
		actifs -= 1
		if support then
			support:Destroy()
		else
			s:Destroy()
		end
	end
	s.Ended:Connect(fin)
	task.delay(8, fin)
	s:Play()
end

-- Son continu (gaz, vent) : on règle son volume image par image.
function Sons.boucle(nom: string, parent: Instance?): any
	local s = preparer(nom)
	local base = if s then s.Volume else 0
	local vitesse = if s then s.PlaybackSpeed else 1
	if s then
		s.Volume = 0
		s.Parent = parent or SoundService
		s:Play()
	end
	return {
		regler = function(part: number, v: number?)
			if s then
				s.Volume = base * part
				s.PlaybackSpeed = vitesse * (v or 1)
			end
		end,
		fermer = function()
			if s then
				s:Destroy()
			end
		end,
	}
end

-- Le monde s'étouffe (0 = normal, 1 = très sourd).
function Sons.etouffer(part: number, duree: number)
	TweenService:Create(sourdine, TweenInfo.new(duree, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { HighGain = -46 * part, MidGain = -16 * part, LowGain = -2 * part }):Play()
end
-- Silence total pendant un court instant.
function Sons.silence(oui: boolean)
	groupes.effets.Volume = if oui then 0 else (Contexte.options.volume or 0.8)
	groupes.musique.Volume = if oui then 0 else (Contexte.options.musique or 0.6)
end

local musique: Sound? = nil
local nomMusique: string? = nil
function Sons.actuelle(): string?
	return nomMusique
end
function Sons.musique(nom: string?)
	if nom == nomMusique then
		return
	end
	nomMusique = nom
	local ancienne = musique
	if ancienne then
		local t = TweenService:Create(ancienne, TweenInfo.new(1.6), { Volume = 0 })
		t:Play()
		task.delay(1.8, function()
			ancienne:Destroy()
		end)
	end
	musique = nil
	local s = nom and preparer(nom)
	if s then
		local v = s.Volume
		s.Volume = 0
		s.Parent = SoundService
		s:Play()
		TweenService:Create(s, TweenInfo.new(2), { Volume = v }):Play()
		musique = s
	end
end

function Sons.appliquerOptions()
	groupes.effets.Volume = Contexte.options.volume or 0.8
	groupes.interface.Volume = Contexte.options.volume or 0.8
	groupes.musique.Volume = Contexte.options.musique or 0.6
end
Contexte.sur("options", Sons.appliquerOptions)
Sons.appliquerOptions()

return Sons

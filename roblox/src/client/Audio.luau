-- Audio : groupes de volume et emplacements de sons (voir AudioSlots.luau).
-- Sans identifiant, play() ne fait rien. Les réglages de volume sont locaux au joueur.
local SoundService = game:GetService("SoundService")

local Slots = require(script.Parent.AudioSlots)

local Audio = {}
local groups = {}
local sounds = {}

local function groupNamed(name)
	local group = groups[name]
	if group == nil then
		group = Instance.new("SoundGroup")
		group.Name = name
		group.Volume = 1
		group.Parent = SoundService
		groups[name] = group
	end
	return group
end

function Audio.init()
	for slotName, slot in pairs(Slots) do
		local sound = Instance.new("Sound")
		sound.Name = slotName
		sound.Looped = slot.looped
		sound.Volume = slot.volume
		sound.SoundId = slot.soundId
		sound.SoundGroup = groupNamed(slot.group)
		sound.Parent = SoundService
		sounds[slotName] = sound
	end
end

function Audio.play(slotName)
	local sound = sounds[slotName]
	if sound == nil or sound.SoundId == "" then
		return
	end
	if sound.Looped then
		if not sound.IsPlaying then
			sound:Play()
		end
	else
		sound:Play()
	end
end

function Audio.setGroupVolume(groupName, value)
	local group = groupNamed(groupName)
	group.Volume = math.clamp(value, 0, 1)
end

return Audio

--!strict
-- Sound effects (list, volumes and uploaded ids: Shared/Config/Sounds), split into SoundGroups
-- (UI, Catch, Reward, Ambience, Music) so Settings can scale them. Ambience is ONE looping channel that
-- crossfades: underwater only during a dive, a soft aquarium hum only inside your own aquarium, and
-- nothing anywhere else (panels and the shop never play water sounds).
-- Music itself is played by Music.luau.
-- shortcut: ambience is still a built-in sound; add loops when we have them.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Sounds"))

type Def = { id: string, volume: number, group: string, pitch: number? }

local AMBIENCE: { [string]: Def } = {
	underwater = { id = "rbxasset://sounds/action_swim.mp3", volume = 0.35, group = "Ambience", pitch = 0.55 },
	aquarium = { id = "rbxasset://sounds/action_swim.mp3", volume = 0.06, group = "Ambience", pitch = 0.4 },
}

local groups: { [string]: SoundGroup } = {}
for _, name in { "UI", "Catch", "Reward", "Ambience", "Music" } do
	local g = Instance.new("SoundGroup")
	g.Name = name
	g.Parent = SoundService
	groups[name] = g
end
groups.Music.Volume = 0 -- silent until the saved setting arrives (setVolumes)

local templates: { [string]: Sound } = {}
local function template(name: string, group: string): Sound
	local sound = Instance.new("Sound")
	sound.Name = `Sfx_{name}`
	sound.SoundGroup = groups[group]
	sound.Parent = SoundService
	templates[name] = sound
	return sound
end

-- The template's PlaybackSpeed is the base pitch: Sfx.play multiplies it.
local function useBuiltIn(name: string)
	local def = Sounds.list[name]
	local stand = Sounds.builtIn[def.like]
	local sound = templates[name]
	sound.SoundId = stand.id
	sound.Volume = math.min(stand.volume, def.volume)
	sound.PlaybackSpeed = def.likePitch or 1
end

for name, b in Sounds.builtIn do
	local sound = template(name, b.group)
	sound.SoundId = b.id
	sound.Volume = b.volume
end
for name, def in Sounds.list do
	local sound = template(name, def.group)
	local id = Sounds.ids[name] or 0
	if id == 0 then
		useBuiltIn(name)
	else
		sound.SoundId = `rbxassetid://{id}`
		sound.Volume = def.volume
	end
end

-- Load everything early, in the background. An upload that can't load (moderation, no permission for this
-- experience) goes back to its built-in stand-in.
task.spawn(function()
	local all: { Instance } = {}
	for _, sound in templates do
		table.insert(all, sound)
	end
	ContentProvider:PreloadAsync(all, function(contentId: string, status: Enum.AssetFetchStatus)
		if status ~= Enum.AssetFetchStatus.Failure then
			return
		end
		for name in Sounds.list do
			if templates[name].SoundId == contentId and (Sounds.ids[name] or 0) ~= 0 then
				warn(`[Sfx] {name} ({contentId}) did not load, playing a built-in sound instead`)
				useBuiltIn(name)
			end
		end
	end)
end)

local lastPlayed: { [string]: number } = {}
local ambient: Sound? = nil
local ambientName: string? = nil

local Sfx = { musicGroup = groups.Music }

function Sfx.play(name: string, pitch: number?)
	local base = templates[name]
	-- the same sound twice in one frame stacks into a loud blast: drop the repeat
	-- by file, not name: several names can share one built-in stand-in
	if base == nil or os.clock() - (lastPlayed[base.SoundId] or 0) < 0.04 then
		return
	end
	lastPlayed[base.SoundId] = os.clock()
	local sound = base:Clone()
	local vary = if Sounds.list[name] then Sounds.list[name].vary or 0 else 0
	sound.PlaybackSpeed = base.PlaybackSpeed * (pitch or 1) * (1 + (math.random() * 2 - 1) * vary)
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	Debris:AddItem(sound, 10) -- Ended may never fire for a sound that failed to load
	sound:Play()
end

-- Crossfade the ambience channel to `name` (nil = silence). Repeated calls with the same name do nothing.
function Sfx.ambience(name: string?)
	if name == ambientName then
		return
	end
	ambientName = name
	local old = ambient
	if old then
		local fade = TweenService:Create(old, TweenInfo.new(0.6), { Volume = 0 })
		fade.Completed:Once(function()
			old:Destroy()
		end)
		fade:Play()
	end
	ambient = nil
	local def = if name then AMBIENCE[name] else nil
	if def then
		local sound = Instance.new("Sound")
		sound.Name = `Ambience_{name}`
		sound.SoundId = def.id
		sound.Looped = true
		sound.PlaybackSpeed = def.pitch or 1
		sound.Volume = 0
		sound.SoundGroup = groups.Ambience
		sound.Parent = SoundService
		sound:Play()
		TweenService:Create(sound, TweenInfo.new(0.8), { Volume = def.volume }):Play()
		ambient = sound
	end
end

function Sfx.ambienceName(): string?
	return ambientName
end

-- Settings: sfx scales effects, music scales music and ambience.
function Sfx.setVolumes(music: number, sfx: number)
	groups.UI.Volume = sfx
	groups.Catch.Volume = sfx
	groups.Reward.Volume = sfx
	groups.Ambience.Volume = music
	groups.Music.Volume = music
end

return Sfx

--!strict
-- Sounds from Roblox's built-in content folder (no uploaded assets needed), split into SoundGroups
-- (UI, Catch, Reward, Ambience) so Settings can scale them. Ambience is ONE looping channel that
-- crossfades: underwater only during a dive, a soft aquarium hum only inside your own aquarium, and
-- nothing anywhere else (panels and the shop never play water sounds).
-- shortcut: built-in sounds are few and generic and there is no music; swap ids for uploaded audio later.

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

type Def = { id: string, volume: number, group: string, pitch: number? }

local SOUNDS: { [string]: Def } = {
	tick = { id = "rbxasset://sounds/volume_slider.ogg", volume = 0.8, group = "UI" }, -- rarity climb step, buttons
	splash = { id = "rbxasset://sounds/impact_water.mp3", volume = 0.6, group = "Catch" },
	catch = { id = "rbxasset://sounds/impact_water.mp3", volume = 0.8, group = "Catch" },
	whoosh = { id = "rbxasset://sounds/swordslash.wav", volume = 0.45, group = "Catch" }, -- the cast whip
	pop = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.7, group = "Reward" },
	boom = { id = "rbxasset://sounds/impact_explosion_03.mp3", volume = 0.35, group = "Reward" }, -- Epic+ reveal
}

local AMBIENCE: { [string]: Def } = {
	underwater = { id = "rbxasset://sounds/action_swim.mp3", volume = 0.35, group = "Ambience", pitch = 0.55 },
	aquarium = { id = "rbxasset://sounds/action_swim.mp3", volume = 0.06, group = "Ambience", pitch = 0.4 },
}

local groups: { [string]: SoundGroup } = {}
for _, name in { "UI", "Catch", "Reward", "Ambience" } do
	local g = Instance.new("SoundGroup")
	g.Name = name
	g.Parent = SoundService
	groups[name] = g
end

local templates: { [string]: Sound } = {}
for name, s in SOUNDS do
	local sound = Instance.new("Sound")
	sound.Name = `Sfx_{name}`
	sound.SoundId = s.id
	sound.Volume = s.volume
	sound.SoundGroup = groups[s.group]
	sound.Parent = SoundService
	templates[name] = sound
end

local lastPlayed: { [string]: number } = {}
local ambient: Sound? = nil
local ambientName: string? = nil

local Sfx = {}

function Sfx.play(name: string, pitch: number?)
	local template = templates[name]
	-- the same sound twice in one frame stacks into a loud blast: drop the repeat
	if template == nil or os.clock() - (lastPlayed[name] or 0) < 0.04 then
		return
	end
	lastPlayed[name] = os.clock()
	local sound = template:Clone()
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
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

-- Settings: sfx scales effects, music scales ambience.
function Sfx.setVolumes(music: number, sfx: number)
	groups.UI.Volume = sfx
	groups.Catch.Volume = sfx
	groups.Reward.Volume = sfx
	groups.Ambience.Volume = music
end

return Sfx

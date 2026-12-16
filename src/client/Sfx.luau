--!strict
-- UI sound effects from Roblox's built-in content folder (no uploaded assets needed).
-- shortcut: built-in sounds are few and generic; swap the ids for uploaded audio when the game has some.

local SoundService = game:GetService("SoundService")

local SOUNDS: { [string]: { id: string, volume: number } } = {
	tick = { id = "rbxasset://sounds/volume_slider.ogg", volume = 0.8 }, -- rarity climb step, buttons
	splash = { id = "rbxasset://sounds/impact_water.mp3", volume = 0.6 },
	catch = { id = "rbxasset://sounds/impact_water.mp3", volume = 0.8 },
	pop = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.7 },
	boom = { id = "rbxasset://sounds/impact_explosion_03.mp3", volume = 0.35 }, -- Epic+ reveal
}

local templates: { [string]: Sound } = {}
for name, s in SOUNDS do
	local sound = Instance.new("Sound")
	sound.Name = `Sfx_{name}`
	sound.SoundId = s.id
	sound.Volume = s.volume
	sound.Parent = SoundService
	templates[name] = sound
end

local Sfx = {}

function Sfx.play(name: string, pitch: number?)
	local template = templates[name]
	if template == nil then
		return
	end
	local sound = template:Clone()
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

return Sfx

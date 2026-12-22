--!strict
-- Background music: the playlist of the season (Config/Sounds `music`), one track after another with a crossfade.
-- Quieter during a dive and an egg hatch. The Music setting scales it through Sfx's Music group.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Christmas = require(Shared.Config.Christmas)
local Sounds = require(Shared.Config.Sounds)
local ChristmasRules = require(Shared.Util.Christmas)
local Sfx = require(script.Parent.Sfx)

local FADE = 4 -- seconds, in, out and across two tracks
local LOAD_SECONDS = 30
local DUCKED = 0.5 -- share of the volume left under a dive or a hatch

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- inside the Music group, so ducking and the setting multiply
local duck = Instance.new("SoundGroup")
duck.Name = "Duck"
duck.Volume = 1
duck.Parent = Sfx.musicGroup

local function fade(object: Instance, volume: number, seconds: number): Tween
	local tween = TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Volume = volume })
	tween:Play()
	return tween
end

local function playlist(): { Sounds.Track }
	local event = ChristmasRules.active(Christmas, Workspace:GetServerTimeNow())
	return if event then Sounds.music.christmas else Sounds.music.normal
end

local at = 0
local failed: { [number]: boolean } = {}

-- The next track of `list` that loads, or nil. Yields. A track that does not load is skipped from then on.
local function nextTrack(list: { Sounds.Track }): Sound?
	for _ = 1, #list do
		at = at % #list + 1
		local track = list[at]
		if failed[track.id] then
			continue
		end
		local sound = Instance.new("Sound")
		sound.Name = `Music_{track.name}`
		sound.SoundId = `rbxassetid://{track.id}`
		sound.Volume = 0
		sound.SoundGroup = duck
		sound.Parent = duck
		local deadline = os.clock() + LOAD_SECONDS
		while not sound.IsLoaded and os.clock() < deadline do
			task.wait(0.25)
		end
		if sound.IsLoaded then
			return sound
		end
		failed[track.id] = true
		sound:Destroy()
		warn(`[Music] "{track.name}" ({track.id}) did not load, skipped. It may not be allowed in this game.`)
	end
	return nil
end

task.spawn(function()
	while true do
		local list = playlist()
		at = if #list > 0 then math.random(#list) else 0
		local sound = nextTrack(list)
		while sound do
			local playing: Sound = sound
			playing:Play()
			fade(playing, Sounds.music.volume, FADE)
			local following = nextTrack(list) -- loaded early, so the crossfade never waits
			repeat
				task.wait(0.5)
			until playlist() ~= list
				or not playing.IsPlaying
				or playing.TimePosition >= playing.TimeLength - FADE
			fade(playing, 0, FADE).Completed:Once(function()
				playing:Destroy()
			end)
			if following and playlist() ~= list then
				following:Destroy()
				following = nil
			end
			sound = following
		end
		-- nothing loaded: a slow connection may be better in a minute. An empty playlist waits for its season.
		local retry = os.clock() + 60
		while playlist() == list and (#list == 0 or os.clock() < retry) do
			task.wait(5)
		end
		table.clear(failed)
	end
end)

-- "Dive" and "Reveal" are the screens of those two scenes. Once down it stays down until the whole cast is over
-- (Casting), so it does not swell between the dive and the egg.
task.spawn(function()
	local down = false
	while true do
		local scene = playerGui:FindFirstChild("Dive") or playerGui:FindFirstChild("Reveal")
		local want = scene ~= nil or (down and player:GetAttribute("Casting") == true)
		if want ~= down then
			down = want
			fade(duck, if down then DUCKED else 1, if down then 0.6 else 2)
		end
		task.wait(0.2)
	end
end)

return {}

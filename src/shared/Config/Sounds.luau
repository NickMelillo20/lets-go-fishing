--!strict
-- Every sound effect. The files are made by tools/sfx/make_sounds.py (assets/sounds/<name>.wav).
-- After uploading one to Roblox, put its asset id in `ids`. While an id is 0 the game plays the built-in
-- sound named in `like` instead, so nothing is ever silent.

export type Def = {
	volume: number,
	group: string, -- UI, Catch, Reward (the sfx setting scales all three)
	vary: number?, -- random pitch change each play (0.05 = up to 5% up or down), for sounds that repeat
	like: string, -- built-in stand-in
	likePitch: number?, -- pitch of the stand-in, times the pitch of the call
}

export type Track = { id: number, name: string }

local Sounds = {}

Sounds.ids = {
	-- panels and buttons
	ui_click = 0,
	ui_open = 0,
	ui_close = 0,
	ui_deny = 0,
	count_tick = 0,
	-- money and rewards
	coin = 0,
	sell = 0,
	buy = 0,
	upgrade = 0,
	afford = 0,
	quest_done = 0,
	milestone = 0,
	-- fishing
	cast_whoosh = 0,
	splash = 0,
	bobber = 0,
	fish_bite = 0,
	catch = 0,
	place_fish = 0,
	reach_up = 0,
	pond_boost = 0,
	rod_equip = 0,
	new_region = 0,
	-- egg
	luck_tick = 0,
	luck_pop = 0,
	luck_total = 0,
	egg_slam = 0,
	egg_wobble = 0,
	egg_rankup = 0,
	egg_charge = 0,
	egg_burst = 0,
	confetti = 0,
	reveal_common = 0,
	reveal_rare = 0,
	reveal_legendary = 0,
	reveal_mythic = 0,
	reveal_secret = 0,
} :: { [string]: number }

-- All files have the same loudness: `volume` is the mix.
Sounds.list = {
	ui_click = { volume = 0.35, group = "UI", vary = 0.04, like = "tick", likePitch = 1.05 },
	ui_open = { volume = 0.3, group = "UI", vary = 0.02, like = "tick", likePitch = 1.3 },
	ui_close = { volume = 0.25, group = "UI", vary = 0.02, like = "tick", likePitch = 0.8 },
	ui_deny = { volume = 0.4, group = "UI", like = "pop", likePitch = 0.55 },
	count_tick = { volume = 0.25, group = "UI", like = "tick", likePitch = 1.3 },

	coin = { volume = 0.3, group = "Reward", vary = 0.05, like = "tick", likePitch = 1.6 },
	sell = { volume = 0.5, group = "Reward", vary = 0.02, like = "pop", likePitch = 1.15 },
	buy = { volume = 0.4, group = "Reward", vary = 0.02, like = "pop", likePitch = 1.3 },
	upgrade = { volume = 0.45, group = "Reward", like = "pop", likePitch = 1.25 },
	afford = { volume = 0.35, group = "Reward", like = "tick", likePitch = 1.6 },
	quest_done = { volume = 0.5, group = "Reward", like = "pop", likePitch = 1.25 },
	milestone = { volume = 0.55, group = "Reward", like = "boom", likePitch = 1.4 },

	cast_whoosh = { volume = 0.5, group = "Catch", vary = 0.06, like = "whoosh" },
	splash = { volume = 0.5, group = "Catch", vary = 0.06, like = "water" },
	bobber = { volume = 0.4, group = "Catch", vary = 0.05, like = "tick", likePitch = 0.9 },
	fish_bite = { volume = 0.55, group = "Catch", vary = 0.04, like = "pop", likePitch = 0.9 },
	catch = { volume = 0.6, group = "Catch", like = "water" },
	place_fish = { volume = 0.5, group = "Catch", vary = 0.03, like = "water", likePitch = 1.2 },
	reach_up = { volume = 0.45, group = "Reward", like = "tick", likePitch = 1.4 },
	pond_boost = { volume = 0.55, group = "Reward", like = "pop" },
	rod_equip = { volume = 0.45, group = "Reward", vary = 0.03, like = "pop", likePitch = 1.1 },
	new_region = { volume = 0.6, group = "Reward", like = "boom", likePitch = 1.1 },

	luck_tick = { volume = 0.4, group = "Reward", like = "tick" },
	luck_pop = { volume = 0.5, group = "Reward", like = "pop", likePitch = 1.2 },
	luck_total = { volume = 0.6, group = "Reward", like = "boom", likePitch = 1.3 },
	egg_slam = { volume = 0.65, group = "Reward", like = "boom", likePitch = 0.9 },
	egg_wobble = { volume = 0.45, group = "Reward", vary = 0.05, like = "pop", likePitch = 0.6 },
	egg_rankup = { volume = 0.55, group = "Reward", like = "pop", likePitch = 1.4 },
	egg_charge = { volume = 0.5, group = "Reward", like = "whoosh", likePitch = 0.5 },
	egg_burst = { volume = 0.65, group = "Reward", like = "boom" },
	confetti = { volume = 0.45, group = "Reward", vary = 0.04, like = "pop", likePitch = 1.5 },
	reveal_common = { volume = 0.5, group = "Reward", like = "pop", likePitch = 1.1 },
	reveal_rare = { volume = 0.55, group = "Reward", like = "pop", likePitch = 1.3 },
	reveal_legendary = { volume = 0.6, group = "Reward", like = "boom", likePitch = 1.2 },
	reveal_mythic = { volume = 0.65, group = "Reward", like = "boom", likePitch = 1.1 },
	reveal_secret = { volume = 0.7, group = "Reward", like = "boom" },
} :: { [string]: Def }

-- Roblox's own content folder: always there, no upload. Their names can be played too.
Sounds.builtIn = {
	tick = { id = "rbxasset://sounds/volume_slider.ogg", volume = 0.8, group = "UI" },
	water = { id = "rbxasset://sounds/impact_water.mp3", volume = 0.7, group = "Catch" },
	whoosh = { id = "rbxasset://sounds/action_jump.mp3", volume = 0.45, group = "Catch" },
	pop = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.7, group = "Reward" },
	boom = { id = "rbxasset://sounds/impact_explosion_03.mp3", volume = 0.35, group = "Reward" },
} :: { [string]: { id: string, volume: number, group: string } }

-- Background music (client/Music): free Creator Store tracks, played in this order from a random start.
-- An empty list is silence. `volume` is before the player's Music setting.
Sounds.music = {
	volume = 0.7,
	-- only while the event runs (Config/Christmas startsAt / endsAt)
	christmas = {
		{ id = 124240216710502, name = "Christmas Moonlight Winter Calm" },
		{ id = 100034989050519, name = "Calm Christmas Evening" },
		{ id = 75473366681983, name = "Winter Christmas Candle Melody" },
		{ id = 74212633384127, name = "Music in Snow Crystals" },
		{ id = 90826071764573, name = "Christmas Music of Snow Lanterns" },
		{ id = 122482306714358, name = "Calm Christmas Reading Time" },
	} :: { Track },
	-- the rest of the year
	normal = {} :: { Track },
}

return Sounds

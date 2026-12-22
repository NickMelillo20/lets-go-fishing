local Funnel = require("../src/shared/Util/Funnel")
local Economy = require("../src/shared/Config/Economy")
local Eggs = require("../src/shared/Config/Eggs")
local fs = require("@lune/fs")

-- Roblox limits: see the top of src/shared/Util/Funnel.luau
local MAX_EVENTS, MAX_FUNNELS, MAX_STEPS, MAX_COMBINATIONS = 100, 10, 100, 8000

local function validName(name: string): boolean
	return name ~= "" and #name <= 50 and Funnel.clean(name) == name
end

return function(test)
	test("funnel: step index is the list position, unknown is nil", function()
		assert(Funnel.stepIndex("joined") == 1)
		assert(Funnel.stepIndex("one_hour_played") == #Funnel.STEPS)
		assert(Funnel.stepIndex("nope") == nil)
		local seen = {}
		for _, n in Funnel.STEPS do
			assert(not seen[n], n)
			seen[n] = true
		end
	end)

	test("funnel: steps are in the order players reach them", function()
		local order = {
			"first_coins_earned",
			"first_playtime_gift_claimed",
			"first_quest_claimed",
			"first_upgrade_bought",
			"first_rod_bought",
			"first_pond_upgrade",
			"reached_region_2",
			"reached_region_3",
			"ten_minutes_played",
			"reached_region_5",
			"thirty_minutes_played",
			"reached_region_8",
			"one_hour_played",
		}
		for i = 2, #order do
			assert(Funnel.stepIndex(order[i]) == Funnel.stepIndex(order[i - 1]) + 1, order[i])
		end
		assert(#Funnel.STEPS == 19)
	end)

	test("funnel: timeBand edges", function()
		assert(Funnel.timeBand(0) == "0-1m" and Funnel.timeBand(59) == "0-1m")
		assert(Funnel.timeBand(60) == "1-5m" and Funnel.timeBand(300) == "5-15m")
		assert(Funnel.timeBand(900) == "15-60m" and Funnel.timeBand(3599) == "15-60m")
		assert(Funnel.timeBand(3600) == "1h+")
	end)

	test("funnel: regionIndex counts unlocked depths", function()
		local depths = { 0, 250, 1000, 2500 }
		assert(Funnel.regionIndex(0, depths) == 1)
		assert(Funnel.regionIndex(1000, depths) == 3)
		assert(Funnel.regionIndex(9e9, depths) == 4)
	end)

	test("funnel: fields sorted, at most 3, strings", function()
		local f = Funnel.fields({ b = 2, a = "x", c = 3, d = 4 })
		assert(#f == 3 and f[1] == "x" and f[2] == "2" and f[3] == "3")
		assert(#Funnel.fields(nil) == 0)
	end)

	test("funnel: limiter allows the burst, then refills", function()
		local s = { tokens = 2, at = 0 }
		assert(Funnel.allow(s, 0, 6, 2))
		assert(Funnel.allow(s, 0, 6, 2))
		assert(not Funnel.allow(s, 0, 6, 2))
		assert(Funnel.allow(s, 10, 6, 2)) -- 6/min = 1 token per 10 s
	end)

	test("funnel: events fit the Roblox limits", function()
		local events, combinations = 0, 0
		for name, n in Funnel.EVENTS do
			assert(validName(name), name)
			events += 1
			combinations += n
		end
		assert(events <= MAX_EVENTS, `{events} events`)
		-- 600: the fields of the funnels, the economy levels and the onboarding bands
		assert(combinations + 600 <= MAX_COMBINATIONS, `{combinations} combinations`)
		for name in Funnel.PASSIVE do
			assert(Funnel.EVENTS[name], name)
		end
	end)

	test("funnel: funnels fit the Roblox limits", function()
		local funnels = 1 + #Funnel.GROWING -- 1: onboarding
		for name, steps in Funnel.FUNNELS do
			funnels += 1
			assert(validName(name) and #steps >= 2 and #steps <= MAX_STEPS, name)
			for _, step in steps do
				assert(validName(step), step)
			end
		end
		assert(funnels <= MAX_FUNNELS, `{funnels} funnels`)
		assert(#Funnel.STEPS <= MAX_STEPS)
		for _, step in Funnel.STEPS do
			assert(validName(step), step)
		end
	end)

	test("funnel: every rod, region and upgrade track has steps", function()
		local seen = {}
		assert(#Economy.rods - 1 == Economy.upgrades.rod.maxLevel and #Economy.rods - 1 <= MAX_STEPS)
		for _, rod in Economy.rods do
			assert(validName(rod.name) and not seen[rod.name], rod.name)
			seen[rod.name] = true
		end
		assert(#Eggs <= MAX_STEPS)
		for _, egg in Eggs do
			assert(validName(egg.name) and not seen[egg.name], egg.name)
			seen[egg.name] = true
		end
		local tracks = 0
		for id, upgrade in Economy.upgrades do
			if id ~= "rod" then
				local track = Funnel.TRACKS[id]
				assert(track and validName(track) and not seen[track], `no track for {id}`)
				seen[track] = true
				tracks += 1
				assert(upgrade.maxLevel <= MAX_STEPS, id)
			end
		end
		assert(tracks <= 10, "Roblox keeps the 10 latest funnel sessions of a player")
	end)

	-- the names the services and panels really use
	test("funnel: every logged event and panel name is listed, and every listed one is used", function()
		local used, dir = {}, "src/server/Services"
		for _, file in fs.readDir(dir) do
			local source = fs.readFile(`{dir}/{file}`)
			for _, call in { "count%(%s*player,%s*", "log%(%s*player,%s*", "tally%(st%.batch,%s*" } do
				for name in string.gmatch(source, call .. '"([%w_]+)"') do
					assert(Funnel.EVENTS[name], `{file}: {name} is not in Funnel.EVENTS`)
					used[name] = true
				end
			end
		end
		for name in Funnel.EVENTS do
			assert(used[name], `{name} is never logged`)
		end
		local panels = {}
		for _, file in fs.readDir("src/client") do
			local source = if fs.isFile(`src/client/{file}`) then fs.readFile(`src/client/{file}`) else ""
			if file ~= "Ui.luau" and string.find(source, "Ui.panel(", 1, true) then
				local name = string.match(source, 'Ui%.screen%("(%w+)"')
				assert(name and Funnel.PANELS[name], `{file}: panel {name} is not in Funnel.PANELS`)
				panels[name] = true
			end
		end
		for name in Funnel.PANELS do
			assert(panels[name], `no panel {name}`)
		end
	end)

	test("funnel: every player action has a funnel, in at most 10 areas", function()
		local areas, n, counted = {}, 0, {}
		for _, area in Funnel.AREAS do
			n += if areas[area] then 0 else 1
			areas[area] = true
		end
		assert(n <= 10, "Roblox keeps the 10 latest funnel sessions of a player")
		assert(#Funnel.FUNNELS.Actions == #Funnel.TIMES)
		local dir = "src/server/Services"
		for _, file in fs.readDir(dir) do
			for name in string.gmatch(fs.readFile(`{dir}/{file}`), 'count%(%s*player,%s*"([%w_]+)"') do
				counted[name] = true
				assert(Funnel.PASSIVE[name] or Funnel.AREAS[name], `{file}: {name} has no area`)
			end
		end
		local source = fs.readFile(`{dir}/AnalyticsService.luau`)
		for name in Funnel.AREAS do
			assert(counted[name] or string.find(source, `"{name}"`, 1, true), `{name} never happens`)
		end
		for panel, list in Funnel.PANELS do
			for _, area in list do
				assert(areas[area], `{panel}: {area}`)
			end
		end
	end)

	test("funnel: clean drops what Roblox refuses", function()
		assert(Funnel.clean("a,b\"c'd\r\ne") == "abcde")
		assert(#Funnel.clean(string.rep("x", 80)) == 50)
	end)

	test("funnel: tally adds up per name and fields", function()
		local batch: any = {}
		Funnel.tally(batch, "cast", { a = "GOOD" }, 1)
		Funnel.tally(batch, "cast", { a = "GOOD" }, 2)
		Funnel.tally(batch, "cast", { a = "OK" }, 1)
		local n, good = 0, 0
		for _, e in batch do
			n += 1
			good += if e.fields[1] == "GOOD" then e.value else 0
		end
		assert(n == 2 and good == 3)
	end)

	test("funnel: presence enters once and leaves after the grace", function()
		local s = {}
		assert(Funnel.presence(s, false, 0, 6) == nil)
		assert(Funnel.presence(s, true, 2, 6) == "enter")
		assert(Funnel.presence(s, true, 4, 6) == nil)
		assert(Funnel.presence(s, false, 6, 6) == nil) -- a short step outside
		assert(Funnel.presence(s, true, 8, 6) == nil)
		assert(Funnel.presence(s, false, 14, 6) == "leave")
		assert(Funnel.presence(s, false, 16, 6) == nil)
	end)

	test("funnel: spend may go below zero, then allow waits", function()
		local s = { tokens = 0, at = 0 }
		Funnel.spend(s, 0, 60, 5)
		assert(s.tokens == -1)
		assert(not Funnel.allow(s, 1, 60, 5))
		assert(Funnel.allow(s, 2, 60, 5))
	end)

	test("funnel: bands and sampling", function()
		assert(Funnel.gapBand(0) == "0-15s" and Funnel.gapBand(15) == "15-30s" and Funnel.gapBand(300) == "5m+")
		local logged = 0
		for i = 1, 20 do
			logged += if Funnel.sampled(i) then 1 else 0
		end
		assert(logged == 7) -- 1, 2, 3, 5, 10, 15, 20
	end)
end

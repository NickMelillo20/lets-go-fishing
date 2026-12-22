-- Runs the real LureBuilder.build on Lune's Roblox datatypes: every lure is cheap, centered, inert and has colors.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local IDS = { "Jig", "Spoon", "Spinner", "Crankbait", "Popper", "Squid", "RainbowLure", "VoidLure", "GlitchLure" }

return function(test: (string, () -> ()) -> ())
	local LureBuilder = luau.load(luau.compile(fs.readFile("src/shared/Visual/LureBuilder.luau")), {
		debugName = "LureBuilder",
		environment = {
			Instance = roblox.Instance,
			CFrame = roblox.CFrame,
			Vector3 = roblox.Vector3,
			Color3 = roblox.Color3,
			Enum = roblox.Enum,
		} :: any,
	})()

	test("every lure builds within the part cap, inert and centered", function()
		assert(table.concat(LureBuilder.order, ",") == table.concat(IDS, ","), "ids, weakest to best")
		for _, id in IDS do
			local model = LureBuilder.build(id, 4)
			assert(model.Name == id, id)
			local parts = model:GetChildren()
			local cap = if string.find(id, "Lure") then 64 else 16 -- the Rods panel shows many of the common ones at once
			assert(#parts >= 5 and #parts <= cap, `{id} has {#parts} parts`)
			local low, high = { math.huge, math.huge }, { -math.huge, -math.huge }
			for _, part in parts do
				assert(part.Anchored and not (part.CanCollide or part.CanTouch or part.CanQuery), `{id} {part.Name}`)
				local cf, half = part.CFrame, part.Size / 2
				local ball = part:FindFirstChildOfClass("SpecialMesh") ~= nil
				for axis, name in { "X", "Y" } do
					local a = math.abs(cf.RightVector[name]) * half.X
					local b = math.abs(cf.UpVector[name]) * half.Y
					local c = math.abs(cf.LookVector[name]) * half.Z -- a wedge lies on its side
					local reach = if ball then math.sqrt(a * a + b * b) else a + b + c
					low[axis] = math.min(low[axis], cf.Position[name] - reach)
					high[axis] = math.max(high[axis], cf.Position[name] + reach)
				end
			end
			for axis = 1, 2 do
				local off = (low[axis] + high[axis]) / 8
				assert(math.abs(off) < 0.05, `{id} is {off} off center on axis {axis}`)
			end
			local longest = math.max(high[1] - low[1], high[2] - low[2]) / 4
			assert(longest > 0.88 and longest < 1.08, `{id} is {longest} of its size`)
		end
	end)

	test("the lure profile faces -Z", function()
		local eye = LureBuilder.build("Crankbait", 1):GetChildren()[7]
		assert(eye.CFrame.Z < 0 and eye.CFrame.X > 0, `{eye.Name} at {eye.CFrame}`)
	end)

	test("the halves of a spike meet in its middle", function()
		-- a wedge is highest at its +Z side: the void crown's first spike points up, so both tall sides look at its center
		local wedges = {}
		for _, part in LureBuilder.build("VoidLure", 1):GetChildren() do
			if part.ClassName == "WedgePart" then
				table.insert(wedges, part)
			end
		end
		assert(#wedges == 32, `{#wedges} wedges`)
		local a, b = wedges[3], wedges[4]
		local toB = (b.CFrame.Position - a.CFrame.Position).Unit
		assert(-a.CFrame.LookVector:Dot(toB) > 0.99 and b.CFrame.LookVector:Dot(toB) > 0.99, "tall sides apart")
	end)

	test("every lure has UI colors and an unknown id is a Jig", function()
		for _, id in IDS do
			for _, key in { "main", "dark" } do
				assert(string.match(LureBuilder.colors[id][key], "^#%x%x%x%x%x%x$"), `{id} {key}`)
			end
		end
		assert(LureBuilder.build("Nope", 1).Name == "Jig")
	end)

	test("every lure and luck source has a place for its picture", function()
		local IconArt = require("../src/shared/Config/IconArt")
		for _, id in IDS do
			assert(table.find(IconArt.order, id), id)
		end
		local seen: { [string]: boolean } = {}
		for _, id in IconArt.order do
			assert(not seen[id], id)
			seen[id] = true
		end
		for _, image in IconArt.sheets do
			assert(image == "" or string.match(image, "^rbxassetid://%d+$"), image)
		end
		assert(#IconArt.order <= #IconArt.sheets * IconArt.columns ^ 2, "every icon needs a cell")
		local old = IconArt.sheets
		IconArt.sheets = { "a", "b" }
		local image, x, y = IconArt.find("reachPack2") -- 21st: second sheet, second row, first column
		assert(image == "b" and x == 0 and y == 256, `{image} {x} {y}`)
		assert(IconArt.find("Nope") == nil)
		IconArt.sheets = { "", "" }
		assert(IconArt.find("depth") == nil, "not uploaded yet: the 3D model shows")
		IconArt.sheets = old
	end)
end

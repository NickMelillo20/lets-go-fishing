-- Tank fish move in one BulkMoveTo (Swim.body, flex, place): every box must end where PivotTo + Swim.pose put it.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Kit = require("../src/shared/Visual/Blocks/Kit")
local Species = require("../src/shared/Config/Species")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local boxesOf: { [string]: () -> () } = {}
for _, group in
	{
		require("../src/shared/Visual/Blocks/Regions01to04")(Kit),
		require("../src/shared/Visual/Blocks/Regions05to08")(Kit),
		require("../src/shared/Visual/Blocks/Regions09to12")(Kit),
		require("../src/shared/Visual/Blocks/Regions13to16")(Kit),
		require("../src/shared/Visual/Blocks/Regions17to20")(Kit),
	}
do
	for id, model in group do
		boxesOf[id] = model
	end
end

-- Not a real Model: Lune hands out a new object for the same Instance on every call, so it can't be a table key.
local function build(id: string, home: any): any
	local root = roblox.Instance.new("Part")
	root.Name, root.CFrame = "Root", home
	local list = { root }
	for _, b in Kit.build(boxesOf[id]) do
		local p = roblox.Instance.new("Part")
		p.Name = b.name
		p.Size = Vector3.new(b.w, b.h, b.l)
		p.CFrame = home * CFrame.new(b.x, b.y, b.z) * CFrame.Angles(math.rad(b.rx), math.rad(b.ry), math.rad(b.rz))
		table.insert(list, p)
	end
	local function all()
		return list
	end
	return { PrimaryPart = root, GetChildren = all, GetDescendants = all }
end

local function near(a: any, b: any): boolean
	local x, y = { a:GetComponents() }, { b:GetComponents() }
	for i = 1, 12 do
		if math.abs(x[i] - y[i]) > 1e-3 then
			return false
		end
	end
	return true
end

return function(test: (string, () -> ()) -> ())
	local Swim = luau.load(luau.compile(fs.readFile("src/shared/Visual/Swim.luau")), {
		debugName = "Swim",
		environment = { CFrame = CFrame, Vector3 = Vector3 } :: any,
	})()

	-- the first species of every swim plan
	local plans: { [string]: string } = {}
	for _, sp in Species do
		if boxesOf[sp.id] and plans[sp.look.plan] == nil then
			plans[sp.look.plan] = sp.id
		end
	end

	test("tank fish: bulk frames match PivotTo and Swim.pose", function()
		local home = CFrame.new(20, 3, -40) * CFrame.Angles(0, 0.7, 0)
		local checked, bent = 0, 0
		for plan, id in plans do
			local old, new = build(id, home), build(id, home)
			local oldRig, rig = Swim.attach(old, plan), Swim.attach(new, plan)
			assert(rig and oldRig, `{id} does not bend`)
			local body = Swim.body(new, new.PrimaryPart, rig)
			local rests = {}
			for i, p in old:GetChildren() do
				rests[i] = home:ToObjectSpace(p.CFrame)
			end
			for i, phase in { 0, 0.4, 2.1, 5, 47.3 } do
				local at = CFrame.new(i * 7, 5, -30 - i) * CFrame.Angles(0.2, i, -0.1 * i)
				local power = 0.7 + 0.1 * i
				for j, p in old:GetChildren() do -- what PivotTo does
					p.CFrame = at * rests[j]
				end
				Swim.pose(oldRig, phase, power)
				local parts, frames = {}, {}
				Swim.flex(body, rig, phase, power)
				Swim.place(body, at, parts, frames)
				assert(#parts == #rests and #frames == #rests, `{id}: {#parts} of {#rests} parts`)
				for j, p in old:GetChildren() do
					assert(near(p.CFrame, frames[j]), `{id} {p.Name} at phase {phase}`)
					checked += 1
				end
			end
			bent += #rig.blocks
		end
		assert(checked > 1000 and bent > 100, `{checked} checked, {bent} bent`)
	end)

	test("tank fish: a body that is not flexed keeps its last bend", function()
		local id = plans.fish
		local model = build(id, CFrame.new())
		local rig = Swim.attach(model, "fish")
		local body = Swim.body(model, model.PrimaryPart, rig)
		local parts, first, later = {}, {}, {}
		Swim.flex(body, rig, 2, 1)
		Swim.place(body, CFrame.new(), parts, first)
		Swim.place(body, CFrame.new(0, 9, 0), parts, later)
		for i, cf in first do
			assert(near(CFrame.new(0, 9, 0) * cf, later[i]), tostring(i))
		end
	end)

	test("tank fish: a ball counts as in view until all of it is off screen", function()
		local wide, high = 1.2, 0.7
		assert(Swim.inView(Vector3.new(0, 0, -20), 3, wide, high), "ahead")
		assert(not Swim.inView(Vector3.new(0, 0, 20), 3, wide, high), "behind")
		assert(Swim.inView(Vector3.new(0, 0, 5), 20, wide, high), "Gigantic, its center just behind the camera")
		assert(Swim.inView(Vector3.new(26, 0, -20), 3, wide, high), "sticks in from the side")
		assert(not Swim.inView(Vector3.new(30, 0, -20), 3, wide, high), "past the side")
		assert(not Swim.inView(Vector3.new(0, 19, -20), 3, wide, high), "over the top")
	end)

	test("swim: boxes of one limb keep together (a glowing tip stays on its wing)", function()
		local a, b = 0, 0
		for id in boxesOf do
			local m = build(id, CFrame.new())
			local rig = Swim.attach(m, "fish")
			local first: { [string]: any } = {}
			for _, block in if rig then rig.blocks else {} do
				if block.part.Name == "Body" or block.side == 0 then
					continue
				end
				local key = tostring(block.hinge)
				local lead = first[key]
				first[key] = lead or block
				if lead then
					local rest = (block.rest.Position - lead.rest.Position).Magnitude
					Swim.pose(rig, 1.2, 1.1)
					local now = (block.part.CFrame.Position - lead.part.CFrame.Position).Magnitude
					assert(math.abs(now - rest) < 1e-2, `{id}: a limb came apart by {now - rest}`)
					a += 1
				end
			end
			b += 1
		end
		assert(a > 500 and b == 160, `{a} pairs in {b} fish`)
	end)
end

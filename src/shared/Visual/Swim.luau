--!strict
-- Makes an animal model swim: bends its bones, or moves the boxes of a block animal (Visual/Blocks) the same way.
-- tools/blender/rig.py builds the bones and holds the same motion for previews: keep both the same.
-- Bone.Transform is local to each client, so only call this from the client.

local Swim = {}

type Wave = { deg: number, lag: number, axis: Vector3 }
type Joint = {
	bone: Bone,
	rot: CFrame,
	inv: CFrame,
	axis: Vector3,
	shift: Vector3,
	deg: number,
	rest: number,
	lag: number,
}
-- Block animals have no bones: every box is moved a little instead (t = 0 at the middle of the body, 1 at the tail tip)
-- z: where the box rides the tail wave; boxes that touch (a wing, an antler, a fan) share one, so they stay together
type Block = { part: BasePart, rest: CFrame, t: number, z: number, side: number, hinge: Vector3 }
export type Rig = {
	joints: { Joint },
	rate: number,
	blocks: { Block }?,
	root: BasePart?,
	length: number?, -- studs from the middle to the tail tip
	updown: boolean?, -- whales and birds beat up and down
}
-- Every part of a model whose parts are all anchored: `now` is its last pose, both relative to the root
export type Body = { { part: BasePart, rest: CFrame, now: CFrame, block: Block? } }

local SIDE, UPDOWN = Vector3.yAxis, Vector3.xAxis

-- Degrees per spine joint and the delay between joints
local WAVE: { [string]: Wave } = {
	fish = { deg = 10, lag = 0.7, axis = SIDE },
	tang = { deg = 11, lag = 0.7, axis = SIDE },
	puffer = { deg = 13, lag = 0.7, axis = SIDE },
	lionfish = { deg = 8, lag = 0.7, axis = SIDE },
	shark = { deg = 7, lag = 0.6, axis = SIDE },
	ray = { deg = 5, lag = 0.7, axis = SIDE },
	serpent = { deg = 11, lag = 0.85, axis = SIDE },
	eel = { deg = 11, lag = 0.85, axis = SIDE },
	squid = { deg = 6, lag = 0.7, axis = UPDOWN },
	whale = { deg = 5, lag = 0.5, axis = UPDOWN },
	angler = { deg = 10, lag = 0.7, axis = SIDE },
	seahorse = { deg = 5, lag = 0.8, axis = UPDOWN },
	quadruped = { deg = 7, lag = 0.7, axis = SIDE },
	bird = { deg = 7, lag = 0.7, axis = UPDOWN },
	dragon = { deg = 9, lag = 0.75, axis = SIDE },
	skeleton = { deg = 10, lag = 0.7, axis = SIDE },
	humanoid = { deg = 9, lag = 0.8, axis = UPDOWN },
}
-- Limb degrees at the body and at the middle of the limb; "<plan><limb>" overrides "<limb>"
local FLAP: { [string]: { number } } = {
	Fin = { 14, 10 },
	rayFin = { 16, 20 },
	whaleFin = { 9, 7 },
	sharkFin = { 5, 4 },
	turtleFin = { 20, 18 },
	squidFin = { 14, 12 },
	Back = { 10, 6 },
	Ear = { 16, 10 },
	Leg = { 22, 14 },
	Hind = { 22, 14 },
	Wing = { 26, 18 },
	birdWing = { 34, 22 },
	Hand = { 16, 14 },
}
-- Legs swing forward and back instead of flapping; front and hind legs in opposite phase (a trot)
local SWING: { [string]: number } = { Leg = 0, Hind = math.pi }
local FLAP_LAG = 0.9
-- Swim beats in radians per second at cruising speed
local RATE: { [string]: number } = {
	fish = 8,
	tang = 8,
	puffer = 9,
	lionfish = 4.5,
	shark = 5,
	ray = 2.8,
	serpent = 3.5,
	eel = 4.5,
	squid = 3.2,
	whale = 2.2,
	angler = 5.5,
	seahorse = 3,
	turtle = 2.6,
	octopus = 2.4,
	jelly = 2.6,
	quadruped = 4,
	bird = 4.5,
	dragon = 3,
	skeleton = 6,
	humanoid = 3,
	tentacled = 2.4,
}

type Placed = { part: BasePart, rest: CFrame }

-- Do two boxes touch, or nearly (gap up to `slack`)? Separating axes of two turned boxes.
local function touching(a: Placed, b: Placed, slack: number): boolean
	local ha, hb = a.part.Size / 2, b.part.Size / 2
	local d = b.rest.Position - a.rest.Position
	if d.Magnitude > ha.Magnitude + hb.Magnitude + slack then
		return false
	end
	local A = { a.rest.XVector, a.rest.YVector, a.rest.ZVector }
	local B = { b.rest.XVector, b.rest.YVector, b.rest.ZVector }
	local function apart(axis: Vector3): boolean
		local ra = math.abs(A[1]:Dot(axis)) * ha.X + math.abs(A[2]:Dot(axis)) * ha.Y + math.abs(A[3]:Dot(axis)) * ha.Z
		local rb = math.abs(B[1]:Dot(axis)) * hb.X + math.abs(B[2]:Dot(axis)) * hb.Y + math.abs(B[3]:Dot(axis)) * hb.Z
		return math.abs(d:Dot(axis)) > ra + rb + slack
	end
	for i = 1, 3 do
		if apart(A[i]) or apart(B[i]) then
			return false
		end
	end
	for _, x in A do
		for _, y in B do
			local n = x:Cross(y)
			if n.Magnitude > 1e-3 and apart(n.Unit) then
				return false
			end
		end
	end
	return true
end

-- Boxes behind the middle and the side fins of a block animal; nil when nothing would move (the Christmas Tree).
local function attachBlocks(model: Model, root: BasePart, plan: string): Rig?
	if plan == "tree" then
		return nil
	end
	local parts: { { part: BasePart, rest: CFrame } } = {}
	local tail, wide = 0, 0
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d ~= root then
			local rest = root.CFrame:ToObjectSpace(d.CFrame)
			tail, wide = math.max(tail, rest.Position.Z), math.max(wide, math.abs(rest.Position.X))
			table.insert(parts, { part = d, rest = rest })
		end
	end
	-- limbs: boxes that are not Body and touch each other. Each limb moves as one piece, held where it meets the body.
	local slack = 0.01 * math.max(wide, tail)
	local limbs: { [number]: { number } } = {}
	local limbOf: { [number]: number } = {}
	for i, p in parts do
		if p.part.Name == "Body" then
			continue
		end
		limbs[i], limbOf[i] = { i }, i
		for j = 1, i - 1 do
			local mine, other = limbOf[i], limbOf[j]
			if other and mine ~= other and touching(p, parts[j], slack) then
				for _, k in limbs[other] do
					limbOf[k] = mine
					table.insert(limbs[mine], k)
				end
				limbs[other] = nil
			end
		end
	end
	local side: { number }, hold: { [number]: Vector3 } = table.create(#parts, 0), {}
	for _, limb in limbs do
		local anchor: Vector3?, anchorOnBody = nil, false
		local flaps, left, right = false, false, false
		for _, i in limb do
			local p = parts[i]
			local at = p.rest.Position
			flaps = flaps or p.part.Name == "Fin" and math.abs(at.X) > 0.35 * wide
			left, right = left or at.X < 1e-3, right or at.X > -1e-3
			local onBody = false
			for _, q in parts do
				if q.part.Name == "Body" and touching(p, q, slack) then
					onBody = true
					break
				end
			end
			if
				anchor == nil
				or (onBody and not anchorOnBody)
				or (onBody == anchorOnBody and math.abs(at.X) < math.abs(anchor.X))
			then
				anchor, anchorOnBody = at, onBody
			end
		end
		for _, i in limb do
			hold[i] = anchor :: Vector3
			side[i] = if flaps and left ~= right then (if right then 1 else -1) else 0
		end
	end
	local blocks: { Block } = {}
	for i, p in parts do
		local z = (hold[i] or p.rest.Position).Z
		local t = if tail > 0 then math.max(z / tail, 0) else 0
		if side[i] ~= 0 or t > 0.05 then
			table.insert(blocks, {
				part = p.part,
				rest = p.rest,
				t = t,
				z = z,
				side = side[i],
				hinge = if side[i] ~= 0 then hold[i] * Vector3.new(0.8, 1, 1) else Vector3.zero,
			})
		end
	end
	return if #blocks > 0
		then {
			joints = {},
			rate = RATE[plan] or 5,
			blocks = blocks,
			root = root,
			length = tail,
			updown = WAVE[plan] ~= nil and WAVE[plan].axis == UPDOWN,
		}
		else nil
end

-- Finds the bones of a model and works out how each one moves. Returns nil for a model without bones.
function Swim.attach(model: Model, plan: string): Rig?
	local root = model.PrimaryPart
	if root == nil then
		return nil
	end
	local bones, spine = {}, 0
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			table.insert(bones, d)
			spine = math.max(spine, tonumber(string.match(d.Name, "^Spine(%d+)$")) or 0)
		end
	end
	local joints: { Joint } = {}
	for _, bone in bones do
		local at = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		local head, num = string.match(bone.Name, "^(%a+)(%d+)$")
		if head == nil or num == nil then
			continue -- Base and importer helpers stay still
		end
		local j: Joint = {
			bone = bone,
			rot = at.Rotation,
			inv = at.Rotation:Inverse(),
			axis = SIDE,
			shift = Vector3.zero,
			deg = 0,
			rest = 0,
			lag = 0,
		}
		local n = tonumber(num) :: number
		local out = Vector3.new(at.X, 0, at.Z)
		local lift = if out.Magnitude > 1e-3 then out.Unit:Cross(Vector3.yAxis) else UPDOWN -- turns the tip upward
		if head == "Spine" then
			local w = WAVE[plan] or WAVE.fish
			j.axis, j.lag = w.axis, (n - 1) * w.lag
			j.deg = w.deg * (0.45 + 0.55 * (n - 1) / math.max(spine - 1, 1))
		elseif head == "Arm" then -- Arm<arm><segment>
			local arm, second = n // 10, n % 10 == 2
			j.axis, j.lag = lift, arm * 0.8 + (if second then 0.9 else 0)
			j.deg, j.rest = if second then 15 else 8, if second then 0 else 6
		elseif head == "Rim" then
			j.shift = -out * 0.2 - Vector3.new(0, 0.12 * out.Magnitude, 0)
		elseif head == "Tent" then
			j.axis, j.deg, j.lag = lift, 9, 1.1
		elseif head == "Tip" then
			j.axis, j.deg, j.lag = lift, 14, 2.1
		elseif head == "Core" then
			j.axis, j.deg, j.lag = UPDOWN, 5, n
		else -- FinL1, BackR2, EarL1 ...
			local limb, side = string.match(head, "^(%a+)([LR])$")
			local flap = limb and (FLAP[plan .. limb] or FLAP[limb])
			if flap == nil then
				continue
			end
			local swing = SWING[limb :: string]
			j.axis, j.lag = if swing then Vector3.xAxis else Vector3.zAxis, (n - 1) * FLAP_LAG + (swing or 0)
			j.deg = flap[n] * (if side == "R" then 1 else -1)
		end
		table.insert(joints, j)
	end
	return if #joints > 0 then { joints = joints, rate = RATE[plan] or 5 } else attachBlocks(model, root, plan)
end

-- One box of a block animal at `phase` radians of the swim beat, relative to the root
local function bend(rig: Rig, b: Block, length: number, phase: number, power: number): CFrame
	local cf = b.rest
	if b.side ~= 0 then -- side fins and wings flap around their inner end
		local flap = CFrame.Angles(0, 0, b.side * math.rad(12) * math.sin(phase) * power)
		cf = CFrame.new(b.hinge) * flap * CFrame.new(-b.hinge) * cf
	end
	if b.t > 0 then -- a wave runs to the tail: each box shifts and turns along it
		local wave = phase - 2 * b.t
		local reach = 0.16 * length * power
		local shift = reach * b.t ^ 2 * math.sin(wave)
		local slope = 0.16 * power * (2 * b.t * math.sin(wave) - 2 * b.t ^ 2 * math.cos(wave))
		local z = b.z
		local turn = if rig.updown
			then CFrame.Angles(-math.atan(slope), 0, 0)
			else CFrame.Angles(0, math.atan(slope), 0)
		local move = if rig.updown then Vector3.new(0, shift, z) else Vector3.new(shift, 0, z)
		cf = CFrame.new(move) * turn * CFrame.new(0, 0, -z) * cf
	end
	return cf
end

-- Poses the model at `phase` radians of its swim beat. power scales the size of the bends.
function Swim.pose(rig: Rig, phase: number, power: number)
	for _, j in rig.joints do
		local wave = math.sin(phase - j.lag)
		local turn = CFrame.fromAxisAngle(j.axis, math.rad(j.rest + j.deg * wave * power))
		j.bone.Transform = j.inv * (turn + j.shift * (0.5 + 0.5 * wave)) * j.rot
	end
	local root, length = rig.root, rig.length
	if root == nil or length == nil then
		return
	end
	local at = root.CFrame
	for _, b in rig.blocks or {} do
		b.part.CFrame = at * bend(rig, b, length, phase, power)
	end
end

-- For many animals at once (AquariumLife): the parts of a model in its rest pose, root included.
function Swim.body(model: Model, root: BasePart, rig: Rig?): Body
	local blocks: { [BasePart]: Block } = {}
	for _, b in rig and rig.blocks or {} do
		blocks[b.part] = b
	end
	local body: Body = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local rest = root.CFrame:ToObjectSpace(d.CFrame)
			table.insert(body, { part = d, rest = rest, now = rest, block = blocks[d] })
		end
	end
	return body
end

-- Bends the boxes of a body like Swim.pose does, but moves nothing yet: Swim.place does.
function Swim.flex(body: Body, rig: Rig, phase: number, power: number)
	local length = rig.length
	if length == nil then
		return
	end
	for _, e in body do
		if e.block then
			e.now = bend(rig, e.block, length, phase, power)
		end
	end
end

-- Adds every part of a body, with the root at `at`, to the lists for Workspace:BulkMoveTo.
function Swim.place(body: Body, at: CFrame, parts: { BasePart }, frames: { CFrame })
	for _, e in body do
		table.insert(parts, e.part)
		table.insert(frames, at * e.now)
	end
end

-- Whether a ball touches the camera's view. p: its center in camera space; wide, high: tangents of the half angles.
-- Not WorldToViewportPoint: a Gigantic fish can fill the screen while its center is behind the camera.
function Swim.inView(p: Vector3, radius: number, wide: number, high: number): boolean
	local depth = -p.Z
	return depth > -radius
		and math.abs(p.X) <= depth * wide + radius * math.sqrt(1 + wide * wide)
		and math.abs(p.Y) <= depth * high + radius * math.sqrt(1 + high * high)
end

return Swim

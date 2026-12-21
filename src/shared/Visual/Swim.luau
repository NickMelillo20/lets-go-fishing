--!strict
-- Bends the bones of an animal model so it swims: tail waves, wing flaps, arm curls, jellyfish pulses.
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
export type Rig = { joints: { Joint }, rate: number }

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
	return if #joints > 0 then { joints = joints, rate = RATE[plan] or 5 } else nil
end

-- Poses the model at `phase` radians of its swim beat. power scales the size of the bends.
function Swim.pose(rig: Rig, phase: number, power: number)
	for _, j in rig.joints do
		local wave = math.sin(phase - j.lag)
		local turn = CFrame.fromAxisAngle(j.axis, math.rad(j.rest + j.deg * wave * power))
		j.bone.Transform = j.inv * (turn + j.shift * (0.5 + 0.5 * wave)) * j.rot
	end
end

return Swim

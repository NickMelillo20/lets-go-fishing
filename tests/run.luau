-- Run: lune run tests/run.luau
-- Tests the pure modules (no Roblox APIs). Roblox-side services are tested in Studio: see docs/TESTING.md.

local process = require("@lune/process")

local passed, failed = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		failed += 1
		print(`FAIL {name}: {err}`)
	end
end

require("./config.spec")(test)
require("./genetics.spec")(test)
require("./formulas.spec")(test)
require("./numberformat.spec")(test)
require("./migrations.spec")(test)
require("./playtime.spec")(test)
require("./pondboost.spec")(test)
require("./starter.spec")(test)
require("./luckwords.spec")(test)
require("./board.spec")(test)
require("./offers.spec")(test)
require("./funnel.spec")(test)
require("./sounds.spec")(test)
require("./music.spec")(test)
require("./rodfx.spec")(test)
require("./swim.spec")(test)
require("./eggs.spec")(test)
require("./lurebuilder.spec")(test)
require("./invariants.spec")(test)
require("./lures.spec")(test)
require("./christmas.spec")(test)
require("./christmasegg.spec")(test)
require("./progression.spec")(test)

print(`{passed} passed, {failed} failed`)
if failed > 0 then
	process.exit(1)
end

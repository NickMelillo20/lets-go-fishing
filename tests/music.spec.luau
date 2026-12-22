local Christmas = require("../src/shared/Config/Christmas")
local Sounds = require("../src/shared/Config/Sounds")
local ChristmasRules = require("../src/shared/Util/Christmas")

return function(test)
	test("music: playlists hold real, different tracks at a quiet volume", function()
		local seen = {}
		for _, list in { Sounds.music.christmas, Sounds.music.normal } do
			for _, track in list do
				assert(track.id > 0 and track.id % 1 == 0 and #track.name > 0, `bad track {track.name}`)
				assert(not seen[track.id], `{track.name} is listed twice`)
				seen[track.id] = true
			end
		end
		assert(#Sounds.music.christmas >= 2, "one track would repeat back to back")
		assert(Sounds.music.volume > 0 and Sounds.music.volume <= 0.7, "music must stay behind the effects")
	end)

	test("music: no Christmas track outside the event", function()
		for _, track in Sounds.music.normal do
			assert(not track.name:lower():find("christmas"), track.name)
		end
		assert(ChristmasRules.active(Christmas, Christmas.startsAt), "starts with the event")
		assert(not ChristmasRules.active(Christmas, Christmas.endsAt), "ends with the event")
	end)
end

local NumberFormat = require("../src/shared/Util/NumberFormat")

return function(test)
	test("short format", function()
		local cases = {
			{ 0, "0" },
			{ 0.9, "0.9" },
			{ 0.25, "0.25" },
			{ 0.001, "0.01" },
			{ 1, "1" },
			{ 2.5, "2.5" },
			{ 9.99, "9.9" },
			{ 10.7, "10" },
			{ 999, "999" },
			{ 1000, "1K" },
			{ 1234, "1.23K" },
			{ 1500, "1.5K" },
			{ 999_999, "999.99K" },
			{ 1e6, "1M" },
			{ 2.5e9, "2.5B" },
			{ 1.5e33, "1.5Dc" },
			{ 1e36, "1.00e+36" },
			{ -2500, "-2.5K" },
		}
		for _, c in cases do
			local got = NumberFormat.short(c[1])
			assert(got == c[2], `{c[1]} -> {got}, want {c[2]}`)
		end
	end)
end

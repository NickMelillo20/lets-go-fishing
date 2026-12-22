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
			{ 1e15, "1Qa" },
			{ 3.5e20, "350Qi" },
			{ 1e33, "1Dc" },
			{ 1.5e33, "1.5Dc" },
			{ 1e36, "1.00e+36" },
			{ -2500, "-2.5K" },
		}
		for _, c in cases do
			local got = NumberFormat.short(c[1])
			assert(got == c[2], `{c[1]} -> {got}, want {c[2]}`)
		end
	end)

	test("meters: whole metres with commas, never K or M", function()
		for n, want in
			{ [0] = "0m", [999.9] = "999m", [1000] = "1,000m", [50000] = "50,000m", [1234567] = "1,234,567m" }
		do
			assert(NumberFormat.meters(n) == want, `{n} -> {NumberFormat.meters(n)}`)
		end
	end)

	test("odds are whole numbers", function()
		for n, want in
			{
				[0.4] = "1",
				[3] = "3",
				[3.4] = "3",
				[14.6] = "15",
				[12400] = "12,400",
				[400] = "400",
				[4096000] = "4,096,000",
				[2500000000] = "2.5B",
			}
		do
			assert(NumberFormat.odds(n) == want, `{n} -> {NumberFormat.odds(n)}`)
		end
	end)
end

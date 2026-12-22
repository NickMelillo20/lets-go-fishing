--!strict
-- 1234 -> "1.23K". Floors (never rounds up) so a value never displays above what it is.
-- Doubles are exact to 2^53 (~9e15); beyond that the low digits are noise, which this display hides.

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

local NumberFormat = {}

function NumberFormat.short(n: number): string
	if n ~= n then
		return "NaN"
	end
	if n == math.huge then
		return "inf"
	elseif n == -math.huge then
		return "-inf"
	end
	local sign = if n < 0 then "-" else ""
	n = math.abs(n)
	if n < 10 and n > 0 then -- small rates keep decimals ("2.5", "0.25") so a positive value never reads "0"
		local d = if n < 1 then 100 else 10
		local s = (string.format("%.2f", math.max(math.floor(n * d) / d, 0.01)):gsub("%.?0+$", ""))
		return sign .. s
	elseif n < 1000 then
		return sign .. tostring(math.floor(n))
	end
	local tier = math.floor(math.log10(n) / 3)
	local v = n / 10 ^ (tier * 3)
	if v >= 1000 then -- log10 rounding at exact powers of 1000
		tier += 1
		v /= 1000
	elseif v < 1 then
		tier -= 1
		v *= 1000
	end
	if tier >= #SUFFIXES then
		return sign .. string.format("%.2e", n)
	end
	v = math.floor(v * 100 + 1e-9) / 100 -- epsilon: 2.3M / 1000 / 1000 * 100 = 229.999..., not 2.29M
	local s = (string.format("%.2f", v):gsub("%.?0+$", ""))
	return sign .. s .. SUFFIXES[tier + 1]
end

-- Depths and Reach always read in whole metres, never shortened: 12345.6 -> "12,345m"
function NumberFormat.meters(n: number): string
	local digits = string.format("%d", math.floor(n))
	return (digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) .. "m"
end

-- "1 in X" odds: always whole numbers ("3", "12,400"), short only from a billion up.
function NumberFormat.odds(n: number): string
	n = math.max(1, math.floor(n + 0.5))
	if n >= 1e9 then
		return NumberFormat.short(n)
	end
	return (string.format("%d", n):reverse():gsub("%d%d%d", "%0,"):reverse():gsub("^,", ""))
end

return NumberFormat

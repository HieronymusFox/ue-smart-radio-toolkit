-- DisplayFilter.lua - leaves out of every label and text area the characters the radio's two fonts cannot draw (Chinese, Japanese, Korean, Arabic, emoji and the like), which the screen shows as empty squares
--
-- The radio has FreeSans and FreeSans Bold only. Neither holds any character whose UTF-8 form starts with the
-- bytes E3 to EE (U+3000 to U+EFFF: CJK symbols, kana, the Chinese characters, Hangul), D8 to DB, DE, DF (Arabic,
-- Syriac, Thaana, NKo), or, in the bold font, F0 to F4 (everything past U+FFFF, emoji among it); of the EF group
-- (U+F000 to U+FFFF) they hold only the Latin, Armenian and Hebrew ligatures (EF AC, EF AD) and U+FFFD.
-- Those groups are removed. Every other character is left alone, covered or not (the E0 and E2 groups are
-- partly covered; a missing one there still shows as a square).
-- A text that would be empty afterward is shown as it was, squares and all: a row must not be blank.
-- Switch: the file /mnt/storage/standalonebase/show-all-characters at boot leaves everything as it was.
local M = {}
local type, find, gsub = type, string.find, string.gsub

local ANY = "[\216-\219\222\223\227-\244]"            -- a first test: one find for a text that needs nothing
local GROUPS = {
	"[\227-\238][\128-\191][\128-\191]",              -- E3..EE, three bytes
	"[\240-\244][\128-\191][\128-\191][\128-\191]",   -- F0..F4, four bytes
	"[\216-\219\222\223][\128-\191]",                 -- D8..DB, DE, DF, two bytes
	"\239[\128-\171\174-\190][\128-\191]",            -- EF, but not EF AC, EF AD (ligatures) or EF BF (U+FFFD)
}

function M.clean(value)
	if type(value) ~= "string" or not find(value, ANY) then return value end
	local text = value
	for i = 1, #GROUPS do text = gsub(text, GROUPS[i], "") end
	if text == value then return value end
	-- what the removal leaves behind: doubled spaces, a separator with nothing after or before it
	text = gsub(text, "[ \t][ \t]+", " ")
	text = gsub(text, "%s+[%-|/:,]+%s*$", "")
	text = gsub(text, "^%s*[%-|/:,]+%s+", "")
	text = gsub(gsub(text, "^%s+", ""), "%s+$", "")
	if not find(text, "[^%s%p]") then return value end
	return text
end

-- what the firmware's own Label and Textarea (jive/ui/Label.lua, Textarea.lua) call for every text they are
-- given; the switch file is read once, at the first text
local switchedOff
function M.filter(value)
	if switchedOff == nil then
		local f = io.open("/mnt/storage/standalonebase/show-all-characters", "r")
		switchedOff = f ~= nil
		if f then f:close() end
	end
	if switchedOff then return value end
	return M.clean(value)
end


return M

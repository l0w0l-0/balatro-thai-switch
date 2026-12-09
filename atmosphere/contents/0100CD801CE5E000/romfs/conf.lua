_RELEASE_MODE = true
_DEMO = false

function love.conf(t)
	t.console = not _RELEASE_MODE
	t.title = 'Balatro'
	t.window.width = 0
	t.window.height = 0
	t.window.minwidth = 100
	t.window.minheight = 100
end

-- Balatro Thai (Switch) loader -------------------------------------------
-- Applies the Thai UI patches to the game's own Lua files in memory, the way
-- Lovely does on PC. No game files are shipped; a patch whose line is not
-- found is skipped, and any error falls back to the unmodified file.
do
	local ok, patches = pcall(function()
		return assert(loadstring(love.filesystem.read('thai/patches.lua'), '@thai/patches.lua'))()
	end)
	if ok and type(patches) == 'table' then
		local by_file = {}
		for _, p in ipairs(patches) do
			by_file[p[1]] = by_file[p[1]] or {}
			table.insert(by_file[p[1]], p)
		end

		local function trim(s) return (s:gsub('^%s+', ''):gsub('%s+$', '')) end

		local function apply(src, list)
			local lines, tl, have = {}, {}, {}
			for ln in (src .. '\n'):gmatch('(.-)\r?\n') do
				lines[#lines + 1] = ln
				local t = trim(ln)
				tl[#tl + 1] = t
				have[t] = true
			end
			for _, p in ipairs(list) do
				local pat = trim(p[2])
				local pay, inserts = {}, false
				for pl in (p[3] .. '\n'):gmatch('(.-)\r?\n') do
					pay[#pay + 1] = trim(pl)
					if pay[#pay] == pat then inserts = true end
				end
				-- an insert patch (payload keeps the pattern line) is skipped if its new lines already exist
				local already = false
				if inserts then
					for _, t in ipairs(pay) do
						if t ~= pat and t ~= '' and have[t] then already = true end
					end
				end
				if not already then
					for i = 1, #lines do
						if tl[i] == pat then
							local indent = lines[i]:match('^%s*')
							local out = {}
							for j, t in ipairs(pay) do out[j] = (t ~= '' and indent or '') .. t end
							lines[i] = table.concat(out, '\n')
							tl[i] = false -- replaced; never match again
						end
					end
				end
			end
			return table.concat(lines, '\n')
		end

		THAI_PATCH_SOURCE = function(name)
			local path = name:gsub('%.', '/') .. '.lua'
			local list = by_file[path]
			if not list then return nil end
			local src = love.filesystem.read(path)
			if not src then return nil end
			return apply(src, list), path
		end

		table.insert(package.loaders, 2, function(name)
			local ok2, src, path = pcall(THAI_PATCH_SOURCE, name)
			if not ok2 or not src then return nil end
			local chunk = loadstring(src, '@' .. path)
			if not chunk then return nil end -- fall back to the original file
			return chunk
		end)
	end
end

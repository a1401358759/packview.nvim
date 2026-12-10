-- Plugins come from vim.pack. Load reasons come from the optional provider.

local M = {}

local function src_key(src)
	return (src or ""):gsub("%.git$", ""):gsub("/+$", "")
end

-- vim.pack adopts every directory under its pack path. After a plugin is
-- renamed, the old directory stays and is the same repository: same commits,
-- second row. Keep the copy this session actually uses.
local function collapse(plugins)
	local function in_use(plugin)
		return plugin.active or plugin.loaded or plugin.why ~= ""
	end

	local function keep(a, b)
		if in_use(a) ~= in_use(b) then
			return in_use(a)
		end
		local repo = src_key(a.src):match("([^/]+)$")
		if repo and (a.name == repo) ~= (b.name == repo) then
			return a.name == repo
		end
		return false
	end

	local at = {}
	local out = {}
	for _, plugin in ipairs(plugins) do
		local key = src_key(plugin.src)
		if key == "" then
			out[#out + 1] = plugin
		else
			local i = at[key]
			if not i then
				out[#out + 1] = plugin
				at[key] = #out
			elseif keep(plugin, out[i]) then
				out[i] = plugin
			end
		end
	end
	return out
end

function M.list()
	local extra = {}
	local provider = require("packview.config").provider
	if provider then
		for _, row in ipairs(provider()) do
			extra[row.name] = row
		end
	end

	local plugins = {}
	for _, pack in ipairs(vim.pack.get(nil, { info = false })) do
		local name = pack.spec.name
		local row = extra[name] or {}
		plugins[#plugins + 1] = {
			name = name,
			src = pack.spec.src,
			path = pack.path,
			version = pack.spec.version,
			active = pack.active,
			loaded = row.loaded == true,
			why = row.why or "",
			status = "idle",
			phase = nil,
			commits = {},
		}
	end
	plugins = collapse(plugins)
	table.sort(plugins, function(a, b)
		return a.name < b.name
	end)
	return plugins
end

return M

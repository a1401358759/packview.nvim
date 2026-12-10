-- Every change goes through vim.pack. The view only displays the result.

local M = {}

local function names(plugins)
	return vim.tbl_map(function(plugin)
		return plugin.name
	end, plugins)
end

local function run(fn)
	local ok, err = pcall(fn)
	if not ok then
		vim.notify(err, vim.log.levels.ERROR)
	end
end

-- A newer check drops results from the one it replaced, so a refresh
-- after an update cannot be stuck behind the check that was already running.
local check_gen = 0

function M.check()
	check_gen = check_gen + 1
	local gen = check_gen
	local view = require("packview.view")
	local git = require("packview.git")
	local plugins = view.plugins()
	local left = #plugins
	local next_i = 1
	local active = 0
	view.pending(left)

	local function pump()
		while active < 16 and next_i <= #plugins and gen == check_gen do
			local plugin = plugins[next_i]
			next_i = next_i + 1
			active = active + 1
			git.check(plugin, true, function()
				if gen ~= check_gen then
					return
				end
				active = active - 1
				left = left - 1
				view.pending(left)
				pump()
			end)
		end
	end

	if #plugins > 0 then
		pump()
	end
end

local updating = false
local batch = 5

function M.update(all)
	if updating then
		return
	end
	local view = require("packview.view")
	local plugins = all and vim.tbl_filter(function(plugin)
		return plugin.status == "update"
	end, view.plugins()) or view.marked()
	if #plugins == 0 then
		return
	end
	updating = true
	for _, plugin in ipairs(plugins) do
		plugin.phase = "queued"
	end
	local index = 1

	local function finish()
		updating = false
		view.pending(0)
		vim.schedule(function()
			require("packview.git").recheck(plugins, function()
				view.draw()
			end)
		end)
	end

	local function step()
		local group = vim.list_slice(plugins, index, index + batch - 1)
		if #group == 0 then
			finish()
			return
		end
		for _, plugin in ipairs(group) do
			plugin.phase = "updating"
		end
		view.pending(0)
		vim.schedule(function()
			local notify = vim.notify
			vim.notify = function()
				return 0
			end
			local ok, err = pcall(vim.pack.update, names(group), { force = true })
			vim.notify = notify
			if not ok then
				vim.notify(err, vim.log.levels.ERROR)
			end
			for _, plugin in ipairs(group) do
				plugin.phase = ok and "updated" or "error"
			end
			index = index + #group
			step()
		end)
	end

	step()
end

function M.delete()
	local view = require("packview.view")
	local plugins = view.marked()
	if #plugins == 0 then
		return
	end
	local label = table.concat(names(plugins), ", ")
	if vim.fn.confirm("Delete " .. label .. "?", "&Yes\n&No", 2) ~= 1 then
		return
	end
	run(function()
		vim.pack.del(names(plugins))
	end)
	view.show(require("packview.state").list())
end

-- Installed plugins that this session did not vim.pack.add(). A renamed plugin
-- leaves the old directory there, and the list hides that copy.
function M.clean()
	local remove = {}
	for _, pack in ipairs(vim.pack.get(nil, { info = false })) do
		if not pack.active then
			remove[#remove + 1] = pack.spec.name
		end
	end
	if #remove == 0 then
		vim.notify("No plugins to delete")
		return
	end
	table.sort(remove)
	local prompt = ("Delete %d plugin(s) not added in this session?\n\n%s"):format(#remove, table.concat(remove, "\n"))
	if vim.fn.confirm(prompt, "&Yes\n&No", 2) ~= 1 then
		return
	end
	run(function()
		vim.pack.del(remove)
	end)
	require("packview.view").show(require("packview.state").list())
end

function M.detail()
	local plugin = require("packview.view").current()
	if not plugin then
		return
	end
	local url = plugin.src:gsub("%.git$", "")
	if plugin.head and plugin.tip and plugin.head ~= plugin.tip then
		url = url .. "/compare/" .. plugin.head:sub(1, 12) .. "..." .. plugin.tip:sub(1, 12)
	end
	vim.ui.open(url)
end

return M

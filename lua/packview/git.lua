-- Read-only git. vim.pack owns clone, checkout, and the lockfile.

local M = {}

local function git(args, cwd, cb)
	vim.system({ "git", "-c", "gc.auto=0", unpack(args) }, { cwd = cwd, text = true }, function(res)
		cb(res.code == 0, (res.stdout or ""):gsub("%s+$", ""))
	end)
end

-- `rev-parse --verify` rejects more than one revision, so the two hashes come
-- back without it and are checked here instead. `^{commit}` peels an annotated
-- tag down to the commit it points at.
local function two(out)
	local head, tip = out:match("^(%x+)\n(%x+)$")
	if head and #head == 40 and #tip == 40 then
		return head, tip
	end
end

local function log(plugin, head, tip, finish)
	plugin.head, plugin.tip = head, tip
	if head == tip then
		plugin.status = "ok"
		plugin.commits = {}
		return finish()
	end
	git(
		{ "log", "--no-merges", "--max-count=4", "--pretty=format:%h%x09%s%x09%cr", head .. ".." .. tip },
		plugin.path,
		function(ok, text)
			plugin.commits = {}
			if ok then
				for line in vim.gsplit(text, "\n", { trimempty = true }) do
					local sha, subject, when = line:match("^(.-)\t(.*)\t(.*)$")
					if sha then
						plugin.commits[#plugin.commits + 1] = { sha = sha, subject = subject, when = when }
					end
				end
			end
			plugin.status = "update"
			finish()
		end
	)
end

-- One rev-parse for HEAD and the ref vim.pack would check out. Tags are only
-- needed for a version range; everything else tracks a branch or a commit.
local function compare(plugin, finish)
	local version = plugin.version
	if version == nil then
		git({ "rev-parse", "HEAD^{commit}", "origin/HEAD^{commit}" }, plugin.path, function(ok, out)
			local head, tip = two(ok and out or "")
			if not head then
				plugin.status = "unknown"
				return finish()
			end
			log(plugin, head, tip, finish)
		end)
	elseif type(version) == "string" then
		git({ "rev-parse", "HEAD^{commit}", "origin/" .. version .. "^{commit}" }, plugin.path, function(ok, out)
			local head, tip = two(ok and out or "")
			if head then
				return log(plugin, head, tip, finish)
			end
			git({ "rev-parse", "HEAD^{commit}", version .. "^{commit}" }, plugin.path, function(ok_commit, commit_out)
				local head_commit, tip_commit = two(ok_commit and commit_out or "")
				if not head_commit then
					plugin.status = "unknown"
					return finish()
				end
				log(plugin, head_commit, tip_commit, finish)
			end)
		end)
	else
		git({ "tag", "--list", "--sort=-v:refname" }, plugin.path, function(ok, out)
			if not ok then
				plugin.status = "unknown"
				return finish()
			end
			local tag
			for name in vim.gsplit(out, "\n", { trimempty = true }) do
				local parsed = vim.version.parse(name)
				if parsed and version:has(parsed) then
					tag = name
					break
				end
			end
			if not tag then
				plugin.status = "unknown"
				return finish()
			end
			git({ "rev-parse", "HEAD^{commit}", tag .. "^{commit}" }, plugin.path, function(ok_tag, tag_out)
				local head, tip = two(ok_tag and tag_out or "")
				if not head then
					plugin.status = "error"
					return finish()
				end
				log(plugin, head, tip, finish)
			end)
		end)
	end
end

-- Fill status and the log. `done` runs from the scheduler.
function M.check(plugin, fetch, done)
	plugin.status = "checking"

	local function finish()
		vim.schedule(done)
	end

	if not fetch then
		return compare(plugin, finish)
	end
	local args = { "fetch", "--quiet", "--prune", "--no-tags", "origin" }
	if plugin.version ~= nil and type(plugin.version) ~= "string" then
		args = { "fetch", "--quiet", "--prune", "--tags", "origin" }
	end
	git(args, plugin.path, function()
		compare(plugin, finish)
	end)
end

-- Look again at plugins that were just updated, without fetching the others.
function M.recheck(plugins, done)
	local left = #plugins
	if left == 0 then
		return vim.schedule(done)
	end
	for _, plugin in ipairs(plugins) do
		plugin.phase = nil
		compare(plugin, function()
			left = left - 1
			if left == 0 then
				vim.schedule(done)
			end
		end)
	end
end

return M

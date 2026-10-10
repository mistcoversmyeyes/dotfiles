local root = assert(vim.env.NVIM_IME_TEST_ROOT)
package.path = root .. "/dot_config/nvim/lua/?.lua;" .. root .. "/tests/nvim/?.lua;" .. package.path
local H = require("helpers")
local ok, ime = pcall(require, "config.ime")
assert(ok and type(ime.new) == "function", "config.ime.new must exist")
local function fresh(held)
	local backend, notices = H.fake(held), {}
	local c = ime.new({
		backend = backend,
		notify = function(msg)
			notices[#notices + 1] = msg
		end,
	})
	return c, backend, notices
end
local function boot(held)
	local c, b, n = fresh(held)
	c:start()
	b:flush()
	H.eq(b.current, "english", "startup normal")
	return c, b, n
end
H.run({
	{
		"initial_before_english",
		function()
			local c, b = fresh(true)
			c:start()
			H.eq(b.calls, { { op = "read" } })
			b:reply()
			H.eq(b.calls[2], { op = "set", state = "english" })
			b:reply()
			c:enter("insert", 1)
			b:flush()
			H.eq(b.current, "chinese")
		end,
	},
	{
		"enter_during_initial_read",
		function()
			local c, b = fresh(true)
			c:start()
			c:enter("insert", 1)
			H.eq(#b.calls, 1)
			b:flush()
			H.eq(b.current, "chinese")
			H.eq(b.calls[2], { op = "set", state = "chinese" })
		end,
	},
	{
		"per_buffer_insert_search",
		function()
			local c, b = boot()
			c:enter("insert", 1)
			c:leave("insert", 1)
			c:enter("insert", 2)
			b.current = "english"
			c:leave("insert", 2)
			c:enter("search", 1)
			H.eq(b.current, "chinese", "first search inherits insert")
			b.current = "english"
			c:leave("search", 1)
			c:enter("insert", 1)
			H.eq(b.current, "chinese", "search does not overwrite insert")
			c:leave("insert", 1)
			c:enter("search", 1)
			H.eq(b.current, "english", "search remembers actual state")
			c:leave("search", 1)
			c:enter("insert", 2)
			H.eq(b.current, "english", "B remains english")
		end,
	},
	{
		"owner_and_forget",
		function()
			local c, b = boot(true)
			c:enter("insert", 1)
			b:flush()
			b.current = "english"
			c:leave("insert", 1)
			c:enter("insert", 2)
			H.eq(b.calls[#b.calls].op, "read", "save precedes B restore")
			b:flush()
			H.eq(b.current, "chinese", "A save does not update B")
			c:leave("insert", 2)
			b:flush()
			c:enter("insert", 1)
			b:flush()
			H.eq(b.current, "english", "A saved state survives delayed read")
			c:leave("insert", 1)
			c:forget(1)
			c:enter("insert", 1)
			b:flush()
			H.eq(b.current, "chinese", "deleted/reopened A ignores late save")
		end,
	},
	{
		"ex_does_not_overwrite",
		function()
			local c, b = boot()
			c:enter("insert", 1)
			c:leave("insert", 1)
			c:enter("ex", 1)
			H.eq(b.current, "english")
			b.current = "chinese"
			c:leave("ex", 1)
			H.eq(b.current, "english")
			c:enter("insert", 1)
			H.eq(b.current, "chinese")
			c:leave("insert", 1)
			c:enter("search", 1)
			H.eq(b.current, "chinese")
		end,
	},
	{
		"stale_completion",
		function()
			local c, b = boot(true)
			c:enter("insert", 1)
			c:leave("insert", 1)
			b:flush()
			H.eq(b.current, "english", "last intent wins after old restore")
			c:enter("insert", 1)
			local before = #b.calls
			c:stop()
			b:flush()
			c:leave("insert", 1)
			H.eq(#b.calls, before, "stopped controller never schedules again")
		end,
	},
	{
		"disable_once",
		function()
			for _, err in ipairs({ "missing command", "timeout", "set failure" }) do
				local c, b, notices = fresh(true)
				c:start()
				if err == "set failure" then
					b:reply()
				end
				b.error = err
				b:reply()
				local count = #b.calls
				c:enter("insert", 1)
				c:leave("insert", 1)
				c:focus_changed(true)
				H.eq(#notices, 1)
				H.eq(#b.calls, count)
			end
			local c, b, notices = fresh(true)
			b.current = "unrecognized output"
			c:start()
			b:reply()
			H.eq(#notices, 1)
			H.eq(#b.calls, 1)
		end,
	},
	{
		"throwing_backend_disables",
		function()
			local notices = {}
			local c = ime.new({
				backend = {
					read = function()
						error("spawn failure")
					end,
				},
				notify = function(msg)
					notices[#notices + 1] = msg
				end,
			})
			c:start()
			c:enter("insert", 1)
			H.eq(#notices, 1)
		end,
	},
	{
		"shared_and_temporary_buffers",
		function()
			local c, b = boot()
			c:enter("insert", 10)
			b.current = "english"
			c:leave("insert", 10)
			c:enter("insert", 11)
			H.eq(b.current, "chinese", "other temporary buffer is independent")
			c:leave("insert", 11)
			c:enter("insert", 10)
			H.eq(b.current, "english", "same file/buffer shares memory")
			c:leave("insert", 10)
			c:forget(10)
			c:enter("insert", 10)
			H.eq(b.current, "chinese", "forget resets lifetime")
		end,
	},
	{
		"focus_pauses_and_invalidates",
		function()
			local c, b = boot(true)
			c:enter("insert", 1)
			b:flush()
			c:leave("insert", 1)
			c:focus_changed(false)
			b.current = "english"
			b:flush()
			local count = #b.calls
			c:enter("insert", 1)
			H.eq(#b.calls, count, "unfocused event cannot spawn")
			c:focus_changed(true)
			b:flush()
			H.eq(b.current, "chinese", "lost focus read did not poison memory")
		end,
	},
	{
		"terminal_passthrough",
		function()
			local c, b = boot()
			local count = #b.calls
			c:enter("terminal", 2)
			b.current = "chinese"
			c:focus_changed(false)
			c:focus_changed(true)
			H.eq(#b.calls, count, "terminal input remains manual")
			c:enter("normal", 1)
			H.eq(b.current, "english")
		end,
	},
}, "NVIM_IME_STATE_OK")

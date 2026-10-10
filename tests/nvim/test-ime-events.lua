local root = assert(vim.env.NVIM_IME_TEST_ROOT)
package.path = root .. "/dot_config/nvim/lua/?.lua;" .. root .. "/tests/nvim/?.lua;" .. package.path
local H = require("helpers")
local ime = require("config.ime")
assert(type(ime.setup) == "function", "config.ime.setup must exist")
vim.o.hidden = true
local function keys(seq)
	vim.v.errmsg = ""
	local k = vim.api.nvim_replace_termcodes(seq, true, false, true)
	local ok, err = pcall(vim.api.nvim_feedkeys, k, "xt", false)
	if vim.v.errmsg ~= "" and not vim.v.errmsg:find("Interrupt", 1, true) then
		error(vim.v.errmsg)
	end
	if not ok and not tostring(err):find("Interrupt", 1, true) then
		error(err)
	end
end
local function fresh(held)
	vim.cmd("enew!")
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "中文第一行", "第二行", "第三行" })
	local b, notices = H.fake(held), {}
	local c = ime.setup({
		backend = b,
		notify = function(msg)
			notices[#notices + 1] = msg
		end,
	})
	b:flush()
	H.eq(b.current, "english")
	local checks = 0
	local function check(expected)
		return function()
			H.eq(b.current, expected, "actual mode input state")
			checks = checks + 1
			return ""
		end
	end
	vim.keymap.set({ "i", "c" }, "<F5>", check("chinese"), { expr = true })
	vim.keymap.set({ "i", "c" }, "<F8>", check("english"), { expr = true })
	vim.keymap.set({ "i", "c" }, "<F6>", function()
		b.current = "english"
		return ""
	end, { expr = true })
	vim.keymap.set("c", "<F9>", function()
		b.current = "chinese"
		return ""
	end, { expr = true })
	vim.keymap.set("n", "<F7>", function()
		H.eq(b.current, "english")
		vim.cmd("normal! j")
		checks = checks + 1
	end)
	return c, b, notices, function()
		return checks
	end
end
H.run({
	{
		"real_i_a_o_and_escape",
		function()
			local c, b, _, checks = fresh()
			for _, key in ipairs({ "i", "a", "o" }) do
				keys(key .. "<F5>x<Esc>")
				H.eq(b.current, "english")
			end
			H.eq(checks(), 3)
			c:stop()
		end,
	},
	{
		"real_ctrl_c_and_ctrl_o",
		function()
			local c, b, _, checks = fresh()
			local modes = {}
			local id = vim.api.nvim_create_autocmd("ModeChanged", {
				callback = function()
					modes[#modes + 1] = vim.v.event.new_mode
				end,
			})
			keys("i<F5><C-o><F7><F5><Esc>")
			H.eq(checks(), 3)
			assert(vim.tbl_contains(modes, "niI"), "Ctrl+O normal submode was not observed")
			H.eq(b.current, "english")
			keys("i<F5><C-c>")
			H.eq(b.current, "english", "Ctrl+C leaves actual Insert mode")
			vim.api.nvim_del_autocmd(id)
			print("CTRL_O_MODE_TRACE " .. table.concat(modes, ","))
			c:stop()
		end,
	},
	{
		"real_search_accept_cancel_and_insert_isolation",
		function()
			local c, b, _, checks = fresh()
			keys("/<F5>中文<F6><CR>")
			H.eq(b.current, "english")
			keys("i<F5><Esc>")
			keys("/<F8>第一<Esc>")
			keys("?<F8>第二<CR>")
			H.eq(checks(), 4)
			H.eq(b.current, "english")
			c:stop()
		end,
	},
	{
		"real_ex_and_nested_search_owner",
		function()
			local c, b, _, checks = fresh()
			keys(":<F8><F9><Esc>")
			H.eq(b.current, "english")
			keys("i<F5><Esc>")
			keys("/<F5><C-r>=<F8>1<CR><F5><Esc>")
			H.eq(checks(), 5)
			H.eq(b.current, "english")
			c:stop()
		end,
	},
	{
		"buffer_lifetime_and_shared_windows",
		function()
			local c, b = fresh()
			local owner = vim.api.nvim_get_current_buf()
			keys("i<F6><Esc>")
			vim.cmd("split")
			keys("i<F8><Esc>")
			vim.cmd("close")
			keys("i<F8><Esc>")
			vim.cmd("enew")
			keys("i<F5><Esc>")
			vim.api.nvim_set_current_buf(owner)
			keys("i<F8><Esc>")
			vim.api.nvim_buf_delete(owner, { force = true })
			vim.cmd("enew!")
			keys("i<F5><Esc>")
			c:stop()
		end,
	},
	{
		"focus_events_do_not_poison_memory",
		function()
			local c, b = fresh()
			vim.api.nvim_exec_autocmds("FocusLost", {})
			b.current = "chinese"
			local count = #b.calls
			keys("i<Esc>")
			H.eq(#b.calls, count, "unfocused input cannot spawn")
			vim.api.nvim_exec_autocmds("FocusGained", {})
			H.eq(b.current, "english")
			keys("i<F5><Esc>")
			c:stop()
		end,
	},
	{
		"repeat_setup_stops_old_controller",
		function()
			local c, b = fresh()
			local old_count = #b.calls
			local other = H.fake()
			local next_c = ime.setup({
				backend = other,
				notify = function()
					error("unexpected failure")
				end,
			})
			keys("ix<Esc>")
			assert(vim.tbl_contains(
				vim.tbl_map(function(call)
					return call.state
				end, other.calls),
				"chinese"
			))
			H.eq(#b.calls, old_count, "old listener stopped")
			H.eq(other.current, "english")
			H.eq(#vim.api.nvim_get_autocmds({ group = "config_ime", event = "ModeChanged" }), 1)
			next_c:stop()
			c:stop()
		end,
	},
	{
		"no_exit_event_means_no_english_request",
		function()
			local c, b = fresh()
			vim.keymap.set("i", "<F10>", function()
				assert(vim.api.nvim_get_mode().mode:sub(1, 1) == "i")
				-- An IME-consumed physical key never reaches this Neovim event stream.
				H.eq(b.current, "chinese")
				return ""
			end, { expr = true })
			keys("i<F10><Esc>")
			H.eq(b.current, "english")
			c:stop()
		end,
	},
	{
		"cmdwin_normal_and_insert_use_original_search_owner",
		function()
			local c, b = fresh()
			vim.keymap.set("n", "<F4>", function()
				assert(vim.fn.getcmdwintype() == "/")
				H.eq(vim.api.nvim_get_mode().mode, "n")
				H.eq(b.current, "english", "search history normal navigation")
			end)
			keys("q/<Esc><F4>i<F5><F6><Esc><C-c><Esc>")
			keys("i<F5><Esc>")
			keys("/<F8><Esc>")
			H.eq(b.current, "english")
			c:stop()
		end,
	},
	{
		"deleted_cmdline_owner_does_not_recreate_memory",
		function()
			local c, b = fresh()
			local owner = vim.api.nvim_get_current_buf()
			local replacement = vim.api.nvim_create_buf(true, false)
			vim.api.nvim_buf_set_lines(replacement, 0, -1, false, { "replacement" })
			vim.keymap.set("c", "<F11>", function()
				vim.cmd("bdelete! " .. owner)
				b.current = "english"
			end)
			keys("/<F11><Esc>")
			vim.cmd("buffer " .. owner)
			keys("/<F5><Esc>")
			H.eq(b.current, "english")
			c:stop()
		end,
	},
	{
		"setup_during_insert_preserves_manual_choice",
		function()
			local c, b = fresh()
			local before, after
			vim.keymap.set("i", "<F12>", function()
				b.current = "english"
				before = #b.calls
				c = ime.setup({
					backend = b,
					notify = function()
						error("unexpected notification")
					end,
				})
				after = #b.calls
				H.eq(b.current, "english", "reload may not overwrite manual choice")
				return ""
			end, { expr = true })
			keys("i<F12><Esc>")
			H.eq(after, before, "adopt settled input without external restore")
			keys("i<F8><Esc>")
			c:stop()
		end,
	},
	{
		"failed_process_stays_disabled_after_setup",
		function()
			local c, b, notices = fresh(true)
			keys("ix<Esc>")
			b.error = "backend failed"
			b:reply()
			local count = #b.calls
			local next_c = ime.setup({
				backend = b,
				notify = function(msg)
					notices[#notices + 1] = msg
				end,
			})
			b:flush()
			keys("ix<Esc>")
			H.eq(#b.calls, count, "setup cannot re-enable failed process")
			H.eq(#notices, 1, "failure notified once across setup")
			c:stop()
			next_c:stop()
		end,
	},
}, "NVIM_IME_EVENTS_OK")

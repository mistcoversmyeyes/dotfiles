local root = assert(vim.env.NVIM_IME_TEST_ROOT)
package.path = root .. "/dot_config/nvim/lua/?.lua;" .. root .. "/tests/nvim/?.lua;" .. package.path
local H = require("helpers")
local ok, Backend = pcall(require, "config.ime_backend")
assert(ok and type(Backend.new) == "function", "config.ime_backend.new must exist")
local dir = assert(vim.env.NVIM_IME_TEST_TMP)
local sequence = 0
local function command(script)
	sequence = sequence + 1
	local path = dir .. "/fixture with spaces " .. sequence
	vim.fn.writefile({ "#!/bin/sh", script }, path)
	assert(vim.fn.setfperm(path, "rwx------") == 1)
	return path
end
local function read(b)
	local done, state, err = false
	b.read(function(s, e)
		state, err, done = s, e, true
	end)
	assert(
		vim.wait(3000, function()
			return done
		end),
		"read callback never arrived"
	)
	return state, err
end
local function set(b, state)
	local done, err = false
	b.set(state, function(e)
		err, done = e, true
	end)
	assert(
		vim.wait(3000, function()
			return done
		end),
		"set callback never arrived"
	)
	return err
end
H.run({
	{
		"normalize_actual_mspy_output",
		function()
			H.eq(read(Backend.new({ command = command("printf '中文模式\\r\\n'") })), "chinese")
			H.eq(read(Backend.new({ command = command("printf '英语模式\\r\\n'") })), "english")
		end,
	},
	{
		"verify_actual_state_after_set",
		function()
			local statefile = dir .. "/fake-mode.txt"
			vim.fn.writefile({ "中文模式" }, statefile)
			local path = command(
				'if [ "$#" = 1 ]; then printf "%s\\n" "$1" > "' .. statefile .. '"; else cat "' .. statefile .. '"; fi'
			)
			local b = Backend.new({ command = path })
			H.eq(set(b, "english"), nil)
			H.eq(read(b), "english")
			H.eq(set(b, "chinese"), nil)
			H.eq(read(b), "chinese")
		end,
	},
	{
		"successful_exit_without_switch_is_error",
		function()
			local b = Backend.new({ command = command("printf '中文模式\\n'") })
			assert(set(b, "english"), "exit zero alone does not prove mode changed")
		end,
	},
	{
		"unknown_output_is_error",
		function()
			local state, err = read(Backend.new({ command = command("printf '2052\\n'") }))
			H.eq(state, nil)
			assert(err, "layout ID cannot be treated as a Pinyin mode")
		end,
	},
	{
		"process_failure_and_missing_command",
		function()
			local state, err = read(Backend.new({ command = command("echo unavailable >&2; exit 7") }))
			H.eq(state, nil)
			assert(err and err:find("unavailable", 1, true))
			state, err = read(Backend.new({ command = dir .. "/does-not-exist" }))
			H.eq(state, nil)
			assert(err)
		end,
	},
	{
		"bounded_timeout",
		function()
			local state, err = read(Backend.new({ command = command("exec sleep 3"), timeout = 30 }))
			H.eq(state, nil)
			assert(err)
		end,
	},
	{
		"argv_is_literal",
		function()
			local path = command(
				'if [ "$#" != 1 ] || [ "$1" != "literal;$(echo SAFE)" ]; then exit 9; fi; printf "中文模式\\n"'
			)
			local b = Backend.new({ command = { path, "literal;$(echo SAFE)" } })
			-- No shell expansion of the argument; the fixture compares a literal value.
			local lines = vim.fn.readfile(path)
			lines[2] =
				[[if [ "$#" != 1 ] || [ "$1" != 'literal;$(echo SAFE)' ]; then exit 9; fi; printf '中文模式\n']]
			vim.fn.writefile(lines, path)
			H.eq(read(b), "chinese")
		end,
	},
}, "NVIM_IME_BACKEND_OK")

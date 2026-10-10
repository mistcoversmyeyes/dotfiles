local H = {}
function H.eq(actual, expected, label)
	assert(
		vim.deep_equal(actual, expected),
		(label or "equality") .. ": expected " .. vim.inspect(expected) .. ", got " .. vim.inspect(actual)
	)
end
function H.fake(held)
	local b = { current = "chinese", calls = {}, pending = {}, held = held, active = 0 }
	local function enqueue(op, state, callback)
		b.active = b.active + 1
		assert(b.active == 1, "backend requests must be serialized")
		b.calls[#b.calls + 1] = { op = op, state = state }
		local function finish()
			b.active = b.active - 1
			local err = b.error
			b.error = nil
			if op == "set" then
				if not err then
					b.current = state
				end
				callback(err)
			else
				callback(err and nil or b.current, err)
			end
		end
		if b.held then
			b.pending[#b.pending + 1] = finish
		else
			finish()
		end
	end
	b.read = function(callback)
		enqueue("read", nil, callback)
	end
	b.set = function(state, callback)
		enqueue("set", state, callback)
	end
	function b:reply()
		assert(#self.pending > 0, "no pending request")
		table.remove(self.pending, 1)()
	end
	function b:flush()
		local count = 0
		while #self.pending > 0 do
			count = count + 1
			assert(count < 100, "unbounded requests")
			self:reply()
		end
	end
	return b
end
function H.run(tests, marker)
	local count = 0
	for _, test in ipairs(tests) do
		if not vim.env.NVIM_IME_TEST_CASE or vim.env.NVIM_IME_TEST_CASE == test[1] then
			local ok, err = pcall(test[2])
			if not ok then
				error("FAIL " .. test[1] .. ": " .. tostring(err), 0)
			end
			count = count + 1
			print("PASS " .. test[1])
		end
	end
	assert(count > 0, "No matching test case")
	print(marker .. " " .. count)
end
return H

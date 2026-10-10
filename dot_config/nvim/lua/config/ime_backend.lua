local M = {}
function M.new(opts)
  opts = opts or {}
  local command = opts.command or vim.g.ime_command or "im-select-mspy.exe"
  local argv = type(command) == "table" and vim.deepcopy(command) or { command }
  local labels = { english = opts.english_mode or "英语模式", chinese = opts.chinese_mode or "中文模式" }
  local timeout = opts.timeout or 1500
  local b = {}
  local function run(args, callback)
    local ok, err = pcall(vim.system, args, { text = true, timeout = timeout }, function(result)
      vim.schedule(function()
        if result.code ~= 0 then
          local detail = vim.trim((result.stderr or "") .. "\n" .. (result.stdout or ""))
          if detail == "" then
            detail = "exit " .. tostring(result.code)
          end
          callback(nil, "mspy: " .. detail)
        else
          callback(result.stdout or "", nil)
        end
      end)
    end)
    if not ok then
      vim.schedule(function()
        callback(nil, tostring(err))
      end)
    end
  end
  function b.read(callback)
    run(argv, function(stdout, err)
      if err then
        callback(nil, err)
        return
      end
      local label = vim.trim(stdout)
      for state, value in pairs(labels) do
        if label == value then
          callback(state, nil)
          return
        end
      end
      callback(nil, "无法识别 mspy 输出：" .. label)
    end)
  end
  function b.set(state, callback)
    if not labels[state] then
      callback("无效输入法状态")
      return
    end
    local args = vim.list_extend(vim.deepcopy(argv), { labels[state] })
    run(args, function(_, err)
      if err then
        callback(err)
        return
      end
      -- SendInput success/exit zero does not prove the configured hotkey worked.
      b.read(function(actual, read_err)
        if read_err then
          callback(read_err)
        elseif actual ~= state then
          callback("mspy 未切换到预期模式：" .. state)
        else
          callback(nil)
        end
      end)
    end)
  end
  return b
end
return M

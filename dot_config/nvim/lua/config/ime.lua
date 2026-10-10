local M = {}
local Controller = {}
Controller.__index = Controller
local function valid(state)
  return state == "english" or state == "chinese"
end
function M.new(opts)
  assert(opts and opts.backend, "IME backend is required")
  return setmetatable({
    backend = opts.backend,
    notify = opts.notify or function(msg)
      vim.schedule(function()
        vim.notify(msg, vim.log.levels.WARN, { title = "Input method" })
      end)
    end,
    memory = {},
    saves = {},
    intent = { kind = "normal" },
    revision = 0,
    completed = -1,
    focus_epoch = 0,
    focused = true,
    busy = false,
    started = false,
    disabled = false,
  }, Controller)
end
function Controller:_fail(err)
  if self.disabled then
    return
  end
  self.disabled = true
  self.failed = true
  self.saves = {}
  pcall(self.notify, "输入法自动切换已停用：" .. tostring(err))
end
function Controller:_memory(bufnr)
  if not self.memory[bufnr] then
    self.memory[bufnr] = {}
  end
  return self.memory[bufnr]
end
function Controller:_call(op, state, callback)
  local replied = false
  local function done(...)
    if replied then
      return
    end
    replied = true
    callback(...)
    if not self.busy and self._on_idle then
      local ready = self._on_idle
      self._on_idle = nil
      ready()
    end
  end
  local ok, err
  if op == "read" then
    ok, err = pcall(self.backend.read, done)
  else
    ok, err = pcall(self.backend.set, state, done)
  end
  if not ok and not replied then
    if op == "read" then
      done(nil, err)
    else
      done(err)
    end
  end
end
function Controller:_pump()
  if self.disabled or not self.started or not self.focused or self.busy then
    return
  end
  local epoch = self.focus_epoch
  if not self.initial then
    self.busy = true
    self:_call("read", nil, function(state, err)
      self.busy = false
      if self.disabled then
        return
      end
      if epoch == self.focus_epoch and self.focused then
        if err or not valid(state) then
          self:_fail(err or "无法识别输入法状态")
          return
        end
        self.initial = state
      end
      self:_pump()
    end)
    return
  end
  -- Reads preserve the departing input's owner before the latest restore is dispatched.
  while #self.saves > 0 do
    local save = table.remove(self.saves, 1)
    if self.memory[save.bufnr] == save.memory then
      self.busy = true
      self:_call("read", nil, function(state, err)
        self.busy = false
        if self.disabled then
          return
        end
        if epoch == self.focus_epoch and self.focused and self.memory[save.bufnr] == save.memory then
          if err or not valid(state) then
            self:_fail(err or "无法识别输入法状态")
            return
          end
          save.memory[save.kind] = state
        end
        self:_pump()
      end)
      return
    end
  end
  if self.completed == self.revision then
    return
  end
  local intent, revision = self.intent, self.revision
  if intent.kind == "terminal" then
    self.completed = revision
    return
  end
  local state = "english"
  if intent.kind == "insert" or intent.kind == "search" then
    local memory = self:_memory(intent.bufnr)
    memory.insert = memory.insert or self.initial
    if intent.kind == "search" then
      memory.search = memory.search or memory.insert
    end
    state = memory[intent.kind]
  end
  self.busy = true
  self:_call("set", state, function(err)
    self.busy = false
    if self.disabled then
      return
    end
    if epoch == self.focus_epoch and self.focused then
      if err then
        self:_fail(err)
        return
      end
      self.completed = revision
    end
    self:_pump()
  end)
end
function Controller:_capture()
  local intent = self.intent
  if self.focused and (intent.kind == "insert" or intent.kind == "search") then
    self.saves[#self.saves + 1] = { kind = intent.kind, bufnr = intent.bufnr, memory = self:_memory(intent.bufnr) }
  end
end
function Controller:start()
  if self.started then
    return
  end
  self.started = true
  self:_pump()
end
function Controller:enter(kind, bufnr)
  if self.disabled then
    return
  end
  assert(
    kind == "insert" or kind == "search" or kind == "ex" or kind == "normal" or kind == "terminal",
    "Unknown input kind"
  )
  if self.intent.kind == kind and self.intent.bufnr == bufnr then
    return
  end
  self:_capture()
  self.intent = { kind = kind, bufnr = bufnr }
  self.revision = self.revision + 1
  self:_pump()
end
function Controller:leave(kind, bufnr)
  if self.disabled or self.intent.kind ~= kind or self.intent.bufnr ~= bufnr then
    return
  end
  self:_capture()
  self.intent = { kind = "normal", bufnr = bufnr }
  self.revision = self.revision + 1
  self:_pump()
end
function Controller:forget(bufnr)
  self.memory[bufnr] = nil
  if self.intent.bufnr == bufnr then
    self.intent = { kind = "normal" }
    self.revision = self.revision + 1
  end
  self:_pump()
end
function Controller:focus_changed(focused)
  if self.focused == focused then
    return
  end
  self.focused = focused
  self.focus_epoch = self.focus_epoch + 1
  self.saves = {}
  self.revision = self.revision + 1
  self:_pump()
end
function Controller:stop()
  self.disabled = true
  self.saves = {}
end

local active, draining
function M.setup(opts)
  opts = opts or {}
  local previous = active
  if previous then
    previous:stop()
    if previous.busy then
      draining = previous
    end
  end
  local controller = M.new({
    backend = opts.backend or require("config.ime_backend").new(opts),
    notify = opts.notify,
  })
  if previous then
    controller.initial = previous.initial
    controller.memory = previous.memory
    if previous.failed then
      controller.failed = true
      controller.disabled = true
    end
  end
  active = controller
  local group = vim.api.nvim_create_augroup("config_ime", { clear = true })
  local commandlines = previous and previous._commandlines or {}
  controller._commandlines = commandlines
  local function sync()
    local mode = vim.api.nvim_get_mode().mode
    local frame = commandlines[#commandlines]
    local in_cmdwin = vim.fn.getcmdwintype() ~= ""
    local typing = mode:sub(1, 1) == "i" or mode:sub(1, 1) == "R"
    if frame then
      if frame.invalid then
        controller:enter(
          (mode == "c" or (in_cmdwin and typing)) and "terminal" or "normal",
          vim.api.nvim_get_current_buf()
        )
      else
        controller:enter((not in_cmdwin or typing) and frame.kind or "normal", frame.bufnr)
      end
      return
    end
    local kind = "normal"
    if mode:sub(1, 1) == "i" or mode:sub(1, 1) == "R" then
      kind = "insert"
    elseif mode:sub(1, 1) == "t" then
      kind = "terminal"
    end
    controller:enter(kind, vim.api.nvim_get_current_buf())
  end
  local function on(event, callback)
    vim.api.nvim_create_autocmd(event, { group = group, callback = callback })
  end
  on("ModeChanged", sync)
  on("BufEnter", sync)
  on("CmdlineEnter", function(ev)
    commandlines[#commandlines + 1] = {
      kind = (ev.match == "/" or ev.match == "?") and "search" or "ex",
      bufnr = vim.api.nvim_get_current_buf(),
    }
    sync()
  end)
  on("CmdlineLeave", function()
    local frame = table.remove(commandlines)
    if frame then
      controller:leave(frame.kind, frame.bufnr)
    end
    sync()
  end)
  on({ "BufDelete", "BufWipeout" }, function(ev)
    for _, frame in ipairs(commandlines) do
      if frame.bufnr == ev.buf then
        frame.invalid = true
      end
    end
    controller:forget(ev.buf)
  end)
  on({ "CmdwinEnter", "CmdwinLeave" }, sync)
  on("FocusLost", function()
    controller:focus_changed(false)
  end)
  on("FocusGained", function()
    sync()
    controller:focus_changed(true)
  end)
  on("VimLeavePre", function()
    controller:stop()
  end)
  sync()
  if
    previous
    and not previous.busy
    and previous.completed == previous.revision
    and controller.intent.kind == previous.intent.kind
    and controller.intent.bufnr == previous.intent.bufnr
    and (controller.intent.kind == "insert" or controller.intent.kind == "search" or controller.intent.kind == "ex")
  then
    -- Already in a settled input session: preserve a user's unsaved manual switch.
    controller.completed = controller.revision
  end
  if draining and draining.busy then
    -- The old external operation must finish before the replacement can issue one.
    draining._on_idle = function()
      draining = nil
      if active == controller then
        controller:start()
      end
    end
  else
    draining = nil
    controller:start()
  end
  return controller
end
return M

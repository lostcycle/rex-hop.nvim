local directions = { h = "left", j = "down", k = "up", l = "right" }
local bindings, current, moves = {}, nil, {}
local mock_rex = {
  bind = function(key, fn)
    assert(not bindings[key], "Duplicate Rex binding for " .. key)
    bindings[key] = fn
  end,
  block = function()
    if not current then
      error("non-terminal block")
    end
    return {
      process = function()
        return current
      end,
    }
  end,
  session = {
    focus_direction = function(opts)
      table.insert(moves, opts.direction)
    end,
  },
}
local configure = assert(loadfile("rex.lua"), "Cannot load rex.lua")
setfenv(configure, { rex = mock_rex, pairs = pairs, pcall = pcall })
configure()
assert(vim.tbl_count(bindings) == 4, "Expected four Rex bindings")
for key, direction in pairs(directions) do
  local press = bindings["ctrl+" .. key]
  current = { foreground = { name = "nvim" } }
  assert(press() == false and #moves == 0, "Rex should pass Ctrl-" .. key .. " through to Neovim")
  for _, state in ipairs({ { foreground = { name = "fish" } }, {}, false }) do
    current = state
    assert(
      press() == true and #moves == 1 and table.remove(moves) == direction,
      "Expected exactly one Rex move " .. direction
    )
  end
end

local function load_plugin(block)
  vim.env.REX_BLOCK = block
  dofile("plugin/rex-hop.lua")
end
vim.keymap.set("n", "<C-h>", ":echo 42<CR>")
load_plugin(nil)
load_plugin("")
assert(vim.fn.maparg("<C-h>", "n") == ":echo 42<CR>", "Plugin replaced Ctrl-h outside Rex")
load_plugin("test-block")
local dir = vim.fn.tempname()
vim.fn.mkdir(dir)
vim.env.PATH = dir
vim.env.LOG = dir .. "/log"
vim.fn.writefile({
  "#!/bin/sh",
  'echo "$@" >> "$LOG"',
  'if [ "$FAIL" = yes ]; then echo unavailable >&2; exit 1; fi',
}, dir .. "/rex")
assert(vim.fn.setfperm(dir .. "/rex", "rwx------") == 1, "Could not make the Rex stub executable")
local warnings = {}
vim.notify = function(msg, level)
  assert(level == vim.log.levels.WARN, "Unexpected notification level for " .. msg)
  table.insert(warnings, msg)
end
local function press(key)
  vim.api.nvim_feedkeys(vim.keycode("<C-" .. key .. ">"), "xt", false)
end
local expected = {}
for key, direction in pairs(directions) do
  vim.cmd("silent only!")
  local target = vim.api.nvim_get_current_win()
  vim.cmd(({
    h = "rightbelow vsplit",
    l = "leftabove vsplit",
    j = "aboveleft split",
    k = "belowright split",
  })[key])
  assert(vim.api.nvim_get_current_win() ~= target, "Failed to create split for " .. direction)
  press(key)
  assert(
    vim.api.nvim_get_current_win() == target,
    "Ctrl-" .. key .. " did not focus the adjacent split"
  )
  press(key)
  table.insert(expected, "focus " .. direction .. " -s test-block")
  assert(
    vim.wait(2000, function()
      return vim.fn.filereadable(vim.env.LOG) == 1
        and vim.deep_equal(vim.fn.readfile(vim.env.LOG), expected)
    end),
    "Unexpected Rex command sequence at the " .. direction .. " edge"
  )
end
assert(#warnings == 0, "Unexpected warning: " .. tostring(warnings[1]))
vim.cmd("only!")
vim.env.FAIL = "yes"
press("l")
assert(
  vim.wait(2000, function()
    return #warnings == 1
  end),
  "Timed out waiting for Rex stderr"
)
assert(warnings[1] == "rex-hop: unavailable", "Expected the Rex error to include stderr")
vim.fn.writefile({ "#!/bin/sh", "exit 1" }, dir .. "/rex")
press("h")
assert(
  vim.wait(2000, function()
    return #warnings == 2
  end),
  "Timed out waiting for a fallback warning"
)
assert(warnings[2] == "rex-hop: focus failed", "Expected a fallback message for empty stderr")
vim.fn.delete(dir, "rf")
press("l")
assert(
  #warnings == 3 and warnings[3]:find("rex%-hop"),
  "Missing Rex executable should trigger a rex-hop warning"
)
print("Navigation tests passed")

local directions = { h = "left", j = "down", k = "up", l = "right" }
local bindings, current, moves = {}, nil, {}
_G.rex = {
  bind = function(key, fn)
    assert(not bindings[key])
    bindings[key] = fn
  end,
  block = function()
    if not current then error("non-terminal block") end
    return { process = function() return current end }
  end,
  session = { focus_direction = function(opts) table.insert(moves, opts.direction) end },
}
dofile("rex.lua")
assert(vim.tbl_count(bindings) == 4)
for key, direction in pairs(directions) do
  local press = bindings["ctrl+" .. key]
  current = { foreground = { name = "nvim" } }
  assert(press() == false and #moves == 0)
  for _, state in ipairs({ { foreground = { name = "fish" } }, {}, false }) do
    current = state
    assert(press() == true and #moves == 1 and table.remove(moves) == direction)
  end
end

local function load_plugin(block)
  vim.env.REX_BLOCK = block
  dofile("plugin/rex-hop.lua")
end
vim.keymap.set("n", "<C-h>", ":echo 42<CR>")
load_plugin(nil)
load_plugin("")
assert(vim.fn.maparg("<C-h>", "n") == ":echo 42<CR>")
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
assert(vim.fn.setfperm(dir .. "/rex", "rwx------") == 1)
local warnings = {}
vim.notify = function(msg, level)
  assert(level == vim.log.levels.WARN)
  table.insert(warnings, msg)
end
local function press(key) vim.api.nvim_feedkeys(vim.keycode("<C-" .. key .. ">"), "xt", false) end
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
  assert(vim.api.nvim_get_current_win() ~= target)
  press(key)
  assert(vim.api.nvim_get_current_win() == target)
  press(key)
  table.insert(expected, "focus " .. direction .. " -s test-block")
  assert(
    vim.wait(
      2000,
      function()
        return vim.fn.filereadable(vim.env.LOG) == 1
          and vim.deep_equal(vim.fn.readfile(vim.env.LOG), expected)
      end
    ),
    direction
  )
end
assert(#warnings == 0)
vim.cmd("only!")
vim.env.FAIL = "yes"
press("l")
assert(vim.wait(2000, function() return #warnings == 1 end))
assert(warnings[1] == "rex-hop: unavailable")
vim.fn.writefile({ "#!/bin/sh", "exit 1" }, dir .. "/rex")
press("h")
assert(vim.wait(2000, function() return #warnings == 2 end))
assert(warnings[2] == "rex-hop: focus failed")
vim.fn.delete(dir, "rf")
press("l")
assert(#warnings == 3 and warnings[3]:find("rex%-hop"))
print("Navigation tests passed")

local block = vim.env.REX_BLOCK
if not block or block == "" then
  return
end

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  vim.keymap.set("n", "<C-" .. key .. ">", function()
    local before = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(key)
    if vim.api.nvim_get_current_win() ~= before then
      return
    end

    local args = { "rex", "focus", direction, "-s", block }
    local ok, err = pcall(
      vim.system,
      args,
      { text = true },
      vim.schedule_wrap(function(result)
        if result.code == 0 then
          return
        end
        local message = vim.trim(result.stderr or "")
        vim.notify(
          "rex-hop: " .. (message ~= "" and message or "focus failed"),
          vim.log.levels.WARN
        )
      end)
    )
    if not ok then
      vim.notify("rex-hop: " .. tostring(err), vim.log.levels.WARN)
    end
  end, { desc = "Focus split or Rex pane " .. direction })
end

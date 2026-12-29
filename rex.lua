for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, function()
    local ok, process = pcall(function()
      return rex.block():process()
    end)
    local foreground = ok and process and process.foreground
    if foreground and foreground.name == "nvim" then
      return false
    end

    rex.session.focus_direction({ direction = direction })
    return true
  end)
end

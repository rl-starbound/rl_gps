function update(dt, fireMode, shifting)
  if self.lastFireMode ~= fireMode then
    if fireMode == "primary" then
      animator.playSound("activate")
      player.interact("ScriptPane", "/interface/scripted/rl_gps/rl_gpsgui.config", player.id())
    end
    self.lastFireMode = fireMode
  end
end

require "/interface/cockpit/cockpitutil.lua"

function init()
  self.defaultStrings = config.getParameter("defaultStrings")
  self.errorStrings = config.getParameter("errorStrings")
  self.instanceWorldConfigs = config.getParameter("instanceWorldConfigs")
  self.timeOfDayNotAvailable = config.getParameter("timeOfDayNotAvailable")

  resetWorld(player.worldId())
end

function update(dt)
  local worldId = player.worldId()
  if worldId ~= self.worldId then
    pane.dismiss()
  elseif worldId == player.ownShipWorldId() then
    if celestial.skyInHyperspace() and not self.hasWarped then
      self.hasWarped = true
      clearCelestial()
    elseif self.hasWarped and not celestial.skyInHyperspace() then
      self.hasWarped = nil
      resetWorld(worldId)
    end
  end

  if self.planetNameCheckTTL > 0 then
    local celestialParameters = celestial.planetParameters(self.celestialCoordinate)
    if celestialParameters then
      self.planetNameCheckTTL = 0
      local planetName = celestial.planetName(self.celestialCoordinate)
      if planetName then
        widget.setText("celestialName", planetName)
      end
    else
      self.planetNameCheckTTL = self.planetNameCheckTTL - 1
    end
  end

  local pos = world.entityPosition(self.playerId)
  if pos then
    widget.setText("terrestrialX", string.format("%d", world.xwrap(math.floor(pos[1]))))
    widget.setText("terrestrialY", string.format("%d", math.floor(pos[2])))
  else
    widget.setText("terrestrialX", self.errorStrings.terrestrialX)
    widget.setText("terrestrialY", self.errorStrings.terrestrialY)
  end

  local timeOfDay = world.timeOfDay()
  if type(timeOfDay) == "number" then
    -- This is more complicated than it should be because the core
    -- engine may return NaN, which Lua recognizes as a numeric type,
    -- but `string.format` crashes if given a NaN for an integer.
    local status, formattedTime = pcall(function()
        return string.format("%02d:%02d",
          math.floor(timeOfDay * 100), math.floor(timeOfDay * 10000 % 100)
        )
      end)

    if status then
      local lastTimeOfDay = self.lastTimeOfDay
      self.lastTimeOfDay = timeOfDay
      if timeOfDay == 0 and lastTimeOfDay == timeOfDay then
        widget.setText("timeOfDay", self.timeOfDayNotAvailable)
      elseif not self.useTimeOfDay then
        widget.setText("timeOfDay", self.timeOfDayNotAvailable)
      else
        widget.setText("timeOfDay", formattedTime)
      end
    else
      self.lastTimeOfDay = nil
      widget.setText("timeOfDay", self.errorStrings.timeOfDay)
    end
  else
    self.lastTimeOfDay = nil
    widget.setText("timeOfDay", self.errorStrings.timeOfDay)
  end
end

function clearCelestial()
  widget.setText("celestialCoord", self.defaultStrings.celestialCoord)
  widget.setText("celestialName", self.defaultStrings.celestialName)
end

function resetWorld(worldId)
  self.lastTimeOfDay = nil
  self.planetNameCheckTTL = 0
  self.playerId = player.id()
  self.useTimeOfDay = nil
  self.worldId = worldId

  clearCelestial()
  widget.setText("terrestrialX", self.defaultStrings.terrestrialX)
  widget.setText("terrestrialXMax", self.defaultStrings.terrestrialXMax)
  widget.setText("terrestrialY", self.defaultStrings.terrestrialY)
  widget.setText("terrestrialYMax", self.defaultStrings.terrestrialYMax)
  widget.setText("timeOfDay", self.defaultStrings.timeOfDay)

  self.celestialCoordinate = worldIdCoordinate(self.worldId)
  if self.celestialCoordinate then
    -- A standard terrestrial world (includes asteroid belts).
    widget.setText("celestialCoord", string.format("%s, %s",
      self.celestialCoordinate.location[1],
      self.celestialCoordinate.location[2]
    ))
    self.planetNameCheckTTL = 60
    self.useTimeOfDay = true
  elseif self.worldId == player.ownShipWorldId() then
    -- The player's ship world. Return the star system in which the ship
    -- currently resides.
    self.celestialCoordinate = celestial.currentSystem()
    if self.celestialCoordinate then
      widget.setText("celestialCoord", string.format("%s, %s",
        self.celestialCoordinate.location[1],
        self.celestialCoordinate.location[2]
      ))
      self.planetNameCheckTTL = 60
    end
    self.useTimeOfDay = true
  else
    local worldInfo = parseWorldId(self.worldId)
    if worldInfo.instanceWorld then
      -- An instance world.
      local worldConfig = self.instanceWorldConfigs[worldInfo.instanceWorld] or {}
      local planetName = worldConfig.name or ""
      if planetName then
        widget.setText("celestialName", planetName)
      end
      self.useTimeOfDay = not not worldConfig.useTimeOfDay
    elseif worldInfo.playerShipWorld then
      -- Another player's ship world. We don't have permission to query
      -- where this ship currently resides.
      self.useTimeOfDay = true
    else
      logWarn("unknown world id: %s", self.worldId)
    end
  end

  local worldSize = world.size()
  if worldSize then
    widget.setText("terrestrialXMax", string.format("%d", worldSize[1]))
    widget.setText("terrestrialYMax", string.format("%d", worldSize[2]))
  end
end

function parseWorldId(worldId)
  local parts = {}
  local retval = {}
  for p in string.gmatch(worldId, "-?[%a%d_]+") do
    table.insert(parts, p)
  end
  if parts[1] == "InstanceWorld" then
    retval.instanceWorld = parts[2]
  elseif parts[1] == "ClientShipWorld" then
    retval.playerShipWorld = parts[2]
  end
  return retval
end

------------------------------------------------------------------------
-- Utility functions
------------------------------------------------------------------------

function logError(fmt, ...)
  sb.logError(
    "rl_gpsgui: %s", string.format(fmt, table.unpack({...}))
  )
end

function logWarn(fmt, ...)
  sb.logWarn(
    "rl_gpsgui: %s", string.format(fmt, table.unpack({...}))
  )
end

function logInfo(fmt, ...)
  sb.logInfo(
    "rl_gpsgui: %s", string.format(fmt, table.unpack({...}))
  )
end

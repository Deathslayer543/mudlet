-- The Abandoned Flame (AoD) user interface for Mudlet.
--
-- A panel down the right of the screen holds, top to bottom:
--   * Mudlet's automapper for normal areas (the wilderness map stays in the
--     main window, where you can click a square to walk there)
--   * chat tabs: All, Channels and Tells
--   * a status line and health / mana / movement / experience / enemy gauges
--
-- Everything is driven by MSDP, which the game sends.  Type "aod" in Mudlet
-- for the package's own commands.

AoD = AoD or {}
AoD.version = "1.4"
AoD.config = AoD.config or {
  fontSize = 9,      -- text size in the panel
  gagChat  = false,  -- true: channel/tell lines only appear in the chat tabs
}

local cfg = AoD.config

------------------------------------------------------------------------------
-- tidy up anything left from an earlier load of this script
------------------------------------------------------------------------------
for _, id in ipairs(AoD.handlerIDs or {}) do killAnonymousEventHandler(id) end
for _, id in ipairs(AoD.triggerIDs or {}) do killTrigger(id) end
for _, id in ipairs(AoD.aliasIDs or {}) do killAlias(id) end
AoD.handlerIDs, AoD.triggerIDs, AoD.aliasIDs = {}, {}, {}

local function on(event, fn)
  table.insert(AoD.handlerIDs, registerAnonymousEventHandler(event, fn))
end

local function num(v) return tonumber(v) or 0 end

------------------------------------------------------------------------------
-- MSDP: ask the game for the values we use
------------------------------------------------------------------------------
local REPORT = {
  "CHARACTER_NAME", "LEVEL", "MONEY", "ALIGNMENT", "HITROLL", "DAMROLL",
  "HEALTH", "HEALTH_MAX", "MANA", "MANA_MAX", "MOVEMENT", "MOVEMENT_MAX",
  "EXPERIENCE", "EXPERIENCE_MAX", "EXPERIENCE_TNL",
  "OPPONENT_NAME", "OPPONENT_HEALTH", "OPPONENT_HEALTH_MAX", "OPPONENT_LEVEL",
  "ROOM",
}

function AoD.requestMSDP()
  for _, var in ipairs(REPORT) do sendMSDP("REPORT", var) end
end

-- Mudlet only talks MSDP when it's switched on (Settings > Game protocols).
if setConfig then pcall(setConfig, "enableMSDP", true) end

on("sysProtocolEnabled", function(_, protocol)
  if protocol == "MSDP" then AoD.requestMSDP() end
end)
if msdp then AoD.requestMSDP() end

------------------------------------------------------------------------------
-- layout
------------------------------------------------------------------------------
-- An update installs over the old copy without restarting Mudlet.  Take the
-- old copy's panel (and the map box older versions had) off the screen and
-- out of Geyser, or it keeps resizing and hiding the windows we reuse below.
for _, key in ipairs({ "panel", "wildMap" }) do
  local old = AoD[key]
  if old then
    pcall(function() old:hide() end)
    pcall(function() Geyser:remove(old) end)
  end
end
AoD.wildMap = nil
pcall(hideWindow, "AoDWildMap")

local charW = calcFontSize(cfg.fontSize)
local PANEL = charW * 60 + 16

setBorderRight(PANEL)

AoD.panel = Geyser.VBox:new({ name = "AoD.panel", x = -PANEL, y = 0, width = PANEL, height = "100%" })

-- map slot: the automapper (normal rooms only)
AoD.mapSlot = Geyser.Container:new({ name = "AoD.mapSlot", v_stretch_factor = 4 }, AoD.panel)
AoD.mapper = Geyser.Mapper:new({ name = "AoD.mapper", x = 0, y = 0, width = "100%", height = "100%" }, AoD.mapSlot)

-- chat: a row of tabs over the chat windows
local TABS = { "All", "Channels", "Tells" }
AoD.tabBar = Geyser.HBox:new({ name = "AoD.tabBar", height = 22, v_policy = Geyser.Fixed }, AoD.panel)
AoD.chatBox = Geyser.Container:new({ name = "AoD.chatBox", v_stretch_factor = 3 }, AoD.panel)
AoD.tabs, AoD.chat = {}, {}

local TAB_ON  = [[background-color: #3a3a4a; color: white; font-weight: bold; border: 1px solid #555;]]
local TAB_OFF = [[background-color: #1b1b22; color: #999; border: 1px solid #333;]]

function AoD.showTab(name)
  for tab, con in pairs(AoD.chat) do
    if tab == name then con:show() else con:hide() end
    AoD.tabs[tab]:setStyleSheet(tab == name and TAB_ON or TAB_OFF)
  end
  AoD.currentTab = name
end

for _, name in ipairs(TABS) do
  AoD.tabs[name] = Geyser.Label:new({ name = "AoD.tab." .. name, message = "<center>" .. name .. "</center>" }, AoD.tabBar)
  AoD.tabs[name]:setClickCallback(AoD.showTab, name)
  AoD.chat[name] = Geyser.MiniConsole:new({
    name = "AoDChat" .. name, x = 0, y = 0, width = "100%", height = "100%",
    color = "black", fontSize = cfg.fontSize, autoWrap = true,
  }, AoD.chatBox)
end

AoD.showTab(AoD.currentTab or "All")

-- status line
AoD.status = Geyser.Label:new({ name = "AoD.status", height = 22, v_policy = Geyser.Fixed }, AoD.panel)
AoD.status:setStyleSheet([[background-color: #1b1b22; color: #d8d8e0; padding-left: 6px; font-family: monospace;]])

-- gauges
local function gauge(name, front, back)
  local g = Geyser.Gauge:new({ name = "AoD.gauge." .. name, height = 20, v_policy = Geyser.Fixed }, AoD.panel)
  g.front:setStyleSheet(string.format([[background-color: %s; border: 1px solid #111; border-radius: 3px;]], front))
  g.back:setStyleSheet(string.format([[background-color: %s; border: 1px solid #111; border-radius: 3px;]], back))
  g.text:setStyleSheet([[color: white; font-weight: bold; qproperty-alignment: 'AlignCenter';]])
  return g
end

AoD.hp    = gauge("hp",    "#b3262e", "#3a0e11")
AoD.mana  = gauge("mana",  "#2f5fc4", "#0f1c3a")
AoD.move  = gauge("move",  "#2f9e4f", "#0e2a17")
AoD.xp    = gauge("xp",    "#c9a227", "#352b0c")
AoD.enemy = gauge("enemy", "#8e2fb0", "#24102c")

-- make sure everything is on screen, even windows an older copy had hidden
AoD.panel:show()
AoD.mapper:show()
AoD.showTab(AoD.currentTab or "All")

------------------------------------------------------------------------------
-- status and gauges
------------------------------------------------------------------------------
local function setGauge(g, cur, max, label)
  if max <= 0 then max = 1 end
  g:setValue(math.max(0, math.min(cur, max)), max, string.format("<center>%s</center>", label))
end

function AoD.updateStatus()
  if not msdp then return end
  local name = msdp.CHARACTER_NAME or ""
  AoD.status:echo(string.format("%s  Lvl %d   Gold %d   Hit %d  Dam %d   Align %d",
    name, num(msdp.LEVEL), num(msdp.MONEY), num(msdp.HITROLL), num(msdp.DAMROLL), num(msdp.ALIGNMENT)))

  local hp, hpMax = num(msdp.HEALTH), num(msdp.HEALTH_MAX)
  local mn, mnMax = num(msdp.MANA), num(msdp.MANA_MAX)
  local mv, mvMax = num(msdp.MOVEMENT), num(msdp.MOVEMENT_MAX)
  setGauge(AoD.hp,   hp, hpMax, string.format("Health %d / %d", hp, hpMax))
  setGauge(AoD.mana, mn, mnMax, string.format("Mana %d / %d", mn, mnMax))
  setGauge(AoD.move, mv, mvMax, string.format("Move %d / %d", mv, mvMax))

  -- experience through the current level
  local per, tnl = num(msdp.EXPERIENCE_MAX), num(msdp.EXPERIENCE_TNL)
  setGauge(AoD.xp, per - tnl, per, string.format("%d exp to level", math.max(0, tnl)))

  local foe = msdp.OPPONENT_NAME or ""
  if foe ~= "" then
    setGauge(AoD.enemy, num(msdp.OPPONENT_HEALTH), 100,
      string.format("%s (lvl %d)  %d%%", foe, num(msdp.OPPONENT_LEVEL), num(msdp.OPPONENT_HEALTH)))
  else
    setGauge(AoD.enemy, 0, 100, "No enemy")
  end
end

for _, var in ipairs(REPORT) do
  if var ~= "ROOM" then on("msdp." .. var, AoD.updateStatus) end
end

------------------------------------------------------------------------------
-- automapper (normal areas; the wilderness has its own map)
------------------------------------------------------------------------------
local WILD_VNUM = 1000000
local SHORT  = { north = "n", south = "s", east = "e", west = "w", up = "up", down = "down" }
local OFFSET = { north = { 0, 1, 0 }, south = { 0, -1, 0 }, east = { 1, 0, 0 },
                 west = { -1, 0, 0 }, up = { 0, 0, 1 }, down = { 0, 0, -1 } }

-- room colours by terrain (custom environment ids 300+)
local TERRAIN = {
  inside = { 150, 150, 150 }, city = { 200, 60, 60 }, field = { 80, 170, 60 },
  forest = { 30, 110, 40 }, hills = { 170, 130, 60 }, mountain = { 140, 140, 140 },
  swim = { 60, 150, 210 }, noswim = { 30, 60, 160 }, air = { 200, 220, 255 },
  desert = { 230, 210, 120 }, road = { 140, 90, 40 }, inn = { 230, 160, 60 },
  shop = { 230, 200, 60 }, temple = { 240, 240, 240 }, guild = { 180, 100, 220 },
  swamp = { 80, 100, 70 }, jungle = { 20, 140, 60 }, dungeon = { 90, 90, 90 },
  garden = { 120, 220, 120 }, cavern = { 120, 90, 60 }, dock = { 120, 100, 80 },
  bridge = { 150, 120, 90 }, dirtpath = { 160, 120, 70 },
}
-- sorted, so each terrain keeps the same id from one session to the next
AoD.envID = {}
local names = {}
for name in pairs(TERRAIN) do names[#names + 1] = name end
table.sort(names)
for i, name in ipairs(names) do
  local rgb = TERRAIN[name]
  setCustomEnvColor(300 + i, rgb[1], rgb[2], rgb[3], 255)
  AoD.envID[name] = 300 + i
end

local function areaID(name)
  name = (name and name ~= "") and name or "Unknown"
  local id = getAreaTable()[name]
  if not id then id = addAreaName(name) end
  return id
end

local function saveExits(vnum, exits)
  local list = {}
  for dir, to in pairs(exits) do list[#list + 1] = dir .. "=" .. to end
  setRoomUserData(vnum, "aod_exits", table.concat(list, ","))
end

local function loadExits(vnum)
  local exits = {}
  for dir, to in string.gmatch(getRoomUserData(vnum, "aod_exits") or "", "(%a+)=(%d+)") do
    exits[dir] = tonumber(to)
  end
  return exits
end

function AoD.onRoom()
  local room = msdp and msdp.ROOM
  if type(room) ~= "table" then return end
  local vnum = tonumber(room.VNUM)
  if not vnum then return end

  -- the wilderness, caves and dungeons draw their own map in the main window
  if vnum >= WILD_VNUM then
    AoD.lastRoom = nil
    return
  end
  AoD.mapper:show()

  local exits = {}
  for dir, to in pairs(type(room.EXITS) == "table" and room.EXITS or {}) do
    if SHORT[dir] and tonumber(to) then exits[dir] = tonumber(to) end
  end

  local area = areaID(room.AREA)
  if not roomExists(vnum) then
    addRoom(vnum)
    setRoomArea(vnum, area)
    local x, y, z = 0, 0, 0
    local prev = AoD.lastRoom
    if prev and roomExists(prev) and getRoomArea(prev) == area then
      local px, py, pz = getRoomCoordinates(prev)
      x, y, z = px, py, pz
      for dir, to in pairs(loadExits(prev)) do
        if to == vnum then
          x, y, z = px + OFFSET[dir][1], py + OFFSET[dir][2], pz + OFFSET[dir][3]
          break
        end
      end
    end
    setRoomCoordinates(vnum, x, y, z)
  end

  setRoomName(vnum, room.NAME or "")
  if AoD.envID[room.TERRAIN or ""] then setRoomEnv(vnum, AoD.envID[room.TERRAIN]) end
  saveExits(vnum, exits)

  -- link up with rooms already on the map, both ways
  for dir, to in pairs(exits) do
    if roomExists(to) then
      setExit(vnum, to, SHORT[dir])
      for back, target in pairs(loadExits(to)) do
        if target == vnum then setExit(to, vnum, SHORT[back]) end
      end
    else
      setExitStub(vnum, SHORT[dir], true)
    end
  end

  AoD.lastRoom = vnum
  centerview(vnum)
end
on("msdp.ROOM", AoD.onRoom)

-- double-clicking a room on the map walks there
function doSpeedWalk()
  for _, dir in ipairs(speedWalkDir or {}) do send(dir, false) end
end

on("sysDisconnectionEvent", function() saveMap() end)
on("sysExitEvent", function() saveMap() end)

------------------------------------------------------------------------------
-- triggers: make the wilderness map clickable, copy chat into the tabs
------------------------------------------------------------------------------
local function moveLineTo(console)
  selectCurrentLine()
  copy()
  appendBuffer(console)
end

-- The wilderness map stays in the main window.  Every square on it becomes a
-- link: clicking one sends "walkto x y" and the game walks you there.  The map
-- sits between two "  ++===...++" borders; your own x,y is on its first line,
-- e.g. "Plains (175, 180)".  Map rows start with "  || " and hold 39 squares;
-- you are in the middle one (19 across, 7 down).  (Games with MXP switched on
-- send these links themselves; this does the same for everyone else.)
local MAP_LEFT, MAP_HALF_W, MAP_HALF_H = 5, 19, 7
AoD.inMap, AoD.mapLines, AoD.mapRows, AoD.mapX, AoD.mapY = false, 0, 0, nil, nil

local function mapLine()
  local border = line:find("^  %+%+=+%+%+") ~= nil
  if not AoD.inMap then
    if border then AoD.inMap, AoD.mapLines, AoD.mapRows, AoD.mapX, AoD.mapY = true, 0, 0, nil, nil end
    return border
  end
  AoD.mapLines = AoD.mapLines + 1
  if border or AoD.mapLines > 30 then   -- bottom edge (or something went wrong)
    AoD.inMap = false
    return true
  end

  if not AoD.mapX then
    local x, y = line:match("%((%d+), (%d+)")
    if x then AoD.mapX, AoD.mapY = tonumber(x), tonumber(y) end
  elseif line:sub(1, MAP_LEFT) == "  || " and setLink then
    local ty = AoD.mapY + AoD.mapRows - MAP_HALF_H
    for c = 0, MAP_HALF_W * 2 do
      local tx = AoD.mapX + c - MAP_HALF_W
      if tx >= 0 and ty >= 0 then
        selectSection(MAP_LEFT + c, 1)
        setLink(string.format([[send("walkto %d %d", false)]], tx, ty),
                string.format("Walk to %d, %d", tx, ty))
      end
    end
    deselect()
    AoD.mapRows = AoD.mapRows + 1
  end
  return true
end

local CHANNELS = { "GOSSIP", "ASK", "ANSWER", "BARTER", "CGOSSIP", "flame", "OOC", "GRATS",
                   "HERO", "IC", "QGOSSIP", "QUOTE", "RACE", "MUSIC", "ImmChat", "IMP-Talk" }
local channelSet = {}
for _, c in ipairs(CHANNELS) do channelSet[c] = true end

local function chatLine()
  local tab
  local tag = line:match("^%[([%w%-]+)%] ")
  if tag and channelSet[tag] then
    tab = "Channels"
  elseif line:find(" tells you '", 1, true) or line:find("^You tell ") then
    tab = "Tells"
  end
  if not tab then return end

  moveLineTo("AoDChatAll")
  moveLineTo("AoDChat" .. tab)
  if cfg.gagChat then deleteLine() end
end

table.insert(AoD.triggerIDs, tempRegexTrigger("^", function()
  if not mapLine() then chatLine() end
end))

------------------------------------------------------------------------------
-- the "aod" command
------------------------------------------------------------------------------
table.insert(AoD.aliasIDs, tempAlias("^aod(?: (.+))?$", function()
  local arg = (matches[2] or ""):lower()
  if arg == "gag on" then
    cfg.gagChat = true
    cecho("\n<gold>[AoD]<reset> Chat now only shows in the chat tabs.\n")
  elseif arg == "gag off" then
    cfg.gagChat = false
    cecho("\n<gold>[AoD]<reset> Chat shows in the main window and the chat tabs.\n")
  elseif arg == "msdp" then
    AoD.requestMSDP()
    cecho("\n<gold>[AoD]<reset> Asked the game for status updates again.\n")
  else
    cecho("\n<gold>[AoD]<reset> The Abandoned Flame UI v" .. AoD.version .. "\n"
      .. "  aod gag on|off   show chat only in the tabs, or in both places\n"
      .. "  aod msdp         re-request status updates if the gauges are stuck\n"
      .. "  Click a square on the wilderness map to walk there (typing anything stops you).\n"
      .. "  Double-click a room on the town map to walk there.\n")
  end
end))

AoD.updateStatus()
cecho("\n<gold>[AoD]<reset> The Abandoned Flame UI loaded. Type <white>aod<reset> for options.\n")

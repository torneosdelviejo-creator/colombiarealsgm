sw, sh = guiGetScreenSize()

pickerTable = {}

colorPicker = {}
colorPicker.__index = colorPicker

local ASSET = {
  blank = "modules/colorblender/blank.png",
  sv = "modules/colorblender/sv.png",
  h = "modules/colorblender/h.png",
  cursor = "modules/colorblender/cursor.png",
}

local function normalizeStartColor(start)
  if type(start) ~= "string" or start == "" then
    return nil
  end
  if not getColorFromString(start) then
    return nil
  end
  return start
end

function openPicker(id, start, title)
  if not id then
    return false
  end
  if pickerTable[id] then
    return false
  end
  local cp = colorPicker.create(id, normalizeStartColor(start), title)
  if not cp then
    return false
  end
  pickerTable[id] = cp
  pickerTable[id]:updateColor()
  showCursor(true)
  pcall(function()
    triggerEvent("onCursor", localPlayer)
  end)
  guiSetInputMode("no_binds_when_editing")
  if isElement(cp.gui.window) then
    guiBringToFront(cp.gui.window)
    guiSetVisible(cp.gui.window, true)
  end
  return true
end

function isPickerOpened(id)
  if id and pickerTable[id] then
    return true
  end
  return false
end

function isAnyPickerOpened()
  return areThereAnyPickers()
end

function closePicker(id)
  if id and pickerTable[id] then
    pickerTable[id]:destroy(true) -- true = cancelado
    return true
  end
  return false
end


function colorPicker.create(id, start, title)
  local cp = {}
  setmetatable(cp, colorPicker)
  cp.id = id
  cp.color = {}
  cp.color.h, cp.color.s, cp.color.v, cp.color.r, cp.color.g, cp.color.b, cp.color.hex = 0, 1, 1, 255, 0, 0, "#FF0000"
  cp.color.white = tocolor(255,255,255,255)
  cp.color.black = tocolor(0,0,0,255)
  cp.color.current = tocolor(255,0,0,255)
  cp.color.huecurrent = tocolor(255,0,0,255)
  if start then
    cp.color.h, cp.color.s, cp.color.v = rgb2hsv(getColorFromString(start))
  end
  cp.gui = {}
  cp.gui.width = 416
  cp.gui.height = 304
  cp.gui.snaptreshold = 0.02
  cp.gui.window = guiCreateWindow((sw-cp.gui.width)/2, (sh-cp.gui.height)/2, cp.gui.width, cp.gui.height, tostring(title or "Colorblender"), false)
  if not cp.gui.window then
    return nil
  end
  cp.gui.svmap = guiCreateStaticImage(16, 32, 256, 256, ASSET.blank, false, cp.gui.window)
  cp.gui.hbar = guiCreateStaticImage(288, 32, 32, 256, ASSET.blank, false, cp.gui.window)
  cp.gui.blank = guiCreateStaticImage(336, 32, 64, 64, ASSET.blank, false, cp.gui.window)
  cp.gui.edith = guiCreateLabel(338, 106, 64, 20, "H: 0°", false, cp.gui.window)
  cp.gui.edits = guiCreateLabel(338, 126, 64, 20, "S: 100%", false, cp.gui.window)
  cp.gui.editv = guiCreateLabel(338, 146, 64, 20, "V: 100%", false, cp.gui.window)
  cp.gui.editr = guiCreateLabel(338, 171, 64, 20, "R: 255", false, cp.gui.window)
  cp.gui.editg = guiCreateLabel(338, 191, 64, 20, "G: 0", false, cp.gui.window)
  cp.gui.editb = guiCreateLabel(338, 211, 64, 20, "B: 0", false, cp.gui.window)
  cp.gui.okb = guiCreateButton(336, 235, 64, 24, "OK", false, cp.gui.window)
  cp.gui.closeb = guiCreateButton(336, 265, 64, 24, "Cancel", false, cp.gui.window)
  cp.gui.focus = true
  guiWindowSetSizable(cp.gui.window, false)

  cp.handlers = {}
  cp.handlers.mouseDown = function() cp:mouseDown() end
  cp.handlers.mouseSnap = function() cp:mouseSnap() end
  cp.handlers.mouseUp = function(b,s) cp:mouseUp(b,s) end
  cp.handlers.mouseMove = function(x,y) cp:mouseMove(x,y) end
  cp.handlers.render = function() cp:render() end
  cp.handlers.guiFocus = function() cp:guiFocus() end
  cp.handlers.guiBlur = function() cp:guiBlur() end
  cp.handlers.pickColor = function() cp:pickColor() end
  cp.handlers.cancelColor = function() cp:cancelColor() end
  
  addEventHandler("onClientGUIMouseDown", cp.gui.svmap, cp.handlers.mouseDown, false)
  addEventHandler("onClientMouseLeave", cp.gui.svmap, cp.handlers.mouseSnap, false)
  addEventHandler("onClientMouseMove", cp.gui.svmap, cp.handlers.mouseMove, false)
  addEventHandler("onClientGUIMouseDown", cp.gui.hbar, cp.handlers.mouseDown, false)
  addEventHandler("onClientMouseMove", cp.gui.hbar, cp.handlers.mouseMove, false)
  addEventHandler("onClientClick", root, cp.handlers.mouseUp)
  addEventHandler("onClientGUIMouseUp", root, cp.handlers.mouseUp)
  addEventHandler("onClientRender", root, cp.handlers.render)
  addEventHandler("onClientGUIFocus", cp.gui.window, cp.handlers.guiFocus, false)
  addEventHandler("onClientGUIBlur", cp.gui.window, cp.handlers.guiBlur, false)
  addEventHandler("onClientGUIClick", cp.gui.okb, cp.handlers.pickColor, false)
  addEventHandler("onClientGUIClick", cp.gui.closeb, cp.handlers.cancelColor, false)
  return cp
end

function colorPicker:render()
  if not self.gui or not isElement(self.gui.window) then
    return
  end
  -- Siempre dibujar encima del GUI (postGUI=true); el blur solo baja alpha
  local postGUI = true
  local x,y = guiGetPosition(self.gui.window, false)
  dxDrawRectangle(x+16, y+32, 256, 256, self.color.huecurrent, postGUI)
  dxDrawImage(x+16, y+32, 256, 256, ASSET.sv, 0, 0, 0, self.color.white, postGUI)
  dxDrawImage(x+288, y+32, 32, 256, ASSET.h, 0, 0, 0, self.color.white, postGUI)
  dxDrawImageSection(x+8+math.floor(256*self.color.s), y+24+(256-math.floor(256*self.color.v)), 16, 16, 0, 0, 16, 16, ASSET.cursor, 0, 0, 0, self.color.white, postGUI)
  dxDrawImageSection(x+280, y+24+(256-math.floor(256*self.color.h)), 48, 16, 16, 0, 48, 16, ASSET.cursor, 0, 0, 0, self.color.huecurrent, postGUI)
  dxDrawRectangle(x+336, y+32, 64, 64, self.color.current, postGUI)
  dxDrawText(self.color.hex, x+336, y+32, x+400, y+96, self.color.v < 0.5 and self.color.white or self.color.black, 1, "default", "center", "center", true, true, postGUI)
end

function colorPicker:mouseDown()
  if source == self.gui.svmap or source == self.gui.hbar then
    self.gui.track = source
    local cx, cy = getCursorPosition()
    self:mouseMove(sw*cx, sh*cy)
  end  
end
           
function colorPicker:mouseUp(button, state)
  if not state or state ~= "down" then
    if self.gui.track then 
	  triggerEvent("onColorPickerPreOK", root, self.id, self.color.hex, self.color.r, self.color.g, self.color.b)
      triggerEvent("onColorPickerChange", root, self.id, self.color.hex, self.color.r, self.color.g, self.color.b) 
    end
    self.gui.track = false 
  end  
end

function colorPicker:mouseMove(x,y)
  if self.gui.track and source == self.gui.track then
    local gx,gy = guiGetPosition(self.gui.window, false)
    if source == self.gui.svmap then
      local offsetx, offsety = x - (gx + 16), y - (gy + 32)
      self.color.s = offsetx/255
      self.color.v = (255-offsety)/255
    elseif source == self.gui.hbar then
      local offset = y - (gy + 32)
      self.color.h = (255-offset)/255
    end 
    self:updateColor()
  end
end

function colorPicker:mouseSnap()
  if self.gui.track and source == self.gui.track then
    if self.color.s < self.gui.snaptreshold or self.color.s > 1-self.gui.snaptreshold then self.color.s = math.round(self.color.s) end
    if self.color.v < self.gui.snaptreshold or self.color.v > 1-self.gui.snaptreshold then self.color.v = math.round(self.color.v) end
    self:updateColor()
  end
end

function colorPicker:updateColor()
  self.color.r, self.color.g, self.color.b = hsv2rgb(self.color.h, self.color.s, self.color.v)
  self.color.current = tocolor(self.color.r, self.color.g, self.color.b,255)
  self.color.huecurrent = tocolor(hsv2rgb(self.color.h, 1, 1))
  self.color.hex = string.format("#%02X%02X%02X", self.color.r, self.color.g, self.color.b)
  guiSetText(self.gui.edith, "H: "..tostring(math.round(self.color.h*360)).."°")
  guiSetText(self.gui.edits, "S: "..tostring(math.round(self.color.s*100)).."%")
  guiSetText(self.gui.editv, "V: "..tostring(math.round(self.color.v*100)).."%")
  guiSetText(self.gui.editr, "R: "..tostring(self.color.r))
  guiSetText(self.gui.editg, "G: "..tostring(self.color.g))
  guiSetText(self.gui.editb, "B: "..tostring(self.color.b))
end


function colorPicker:guiFocus()
  self.gui.focus = true
  guiSetAlpha(self.gui.window, 1)
end

function colorPicker:guiBlur()
  self.gui.focus = false
  guiSetAlpha(self.gui.window, 0.5)
end

local function forceHideCursor()
  if areThereAnyPickers() then
    return
  end
  showCursor(false)
  setElementData(localPlayer, "nocursor", nil, false)
  guiSetInputEnabled(false)
  guiSetInputMode("allow_binds")
  pcall(function()
    triggerEvent("offCursor", localPlayer)
  end)
  -- Por si otro script re-muestra el cursor en el mismo frame / click
  setTimer(function()
    if areThereAnyPickers() then
      return
    end
    if isCursorShowing() then
      showCursor(false)
      pcall(function()
        triggerEvent("offCursor", localPlayer)
      end)
    end
    guiSetInputMode("allow_binds")
  end, 50, 1)
  setTimer(function()
    if not areThereAnyPickers() and isCursorShowing() then
      showCursor(false)
    end
  end, 150, 1)
end

function colorPicker:pickColor()
  if self._closing then
    return
  end
  local id, hex, r, g, b = self.id, self.color.hex, self.color.r, self.color.g, self.color.b
  -- Cerrar primero y liberar cursor; luego avisar OK
  self:destroy(false)
  triggerEvent("onColorPickerOK", root, id, hex, r, g, b)
  forceHideCursor()
end

function colorPicker:cancelColor()
  if self._closing then
    return
  end
  local id = self.id
  self:destroy(true)
  triggerEvent("onColorPickerCancel", root, id)
  forceHideCursor()
end

function colorPicker:destroy(wasCancel)
  if self._closing then
    return
  end
  self._closing = true
  if not self.gui or not self.handlers then
    local pid = self.id
    if pid then
      pickerTable[pid] = nil
    end
    forceHideCursor()
    return
  end

  -- Quitar del registro YA (offCursor de chat comprueba isAnyPickerOpened)
  local pid = self.id
  if pid then
    pickerTable[pid] = nil
  end

  local h = self.handlers
  local g = self.gui
  pcall(function()
    if isElement(g.svmap) then
      removeEventHandler("onClientGUIMouseDown", g.svmap, h.mouseDown)
      removeEventHandler("onClientMouseLeave", g.svmap, h.mouseSnap)
      removeEventHandler("onClientMouseMove", g.svmap, h.mouseMove)
    end
    if isElement(g.hbar) then
      removeEventHandler("onClientGUIMouseDown", g.hbar, h.mouseDown)
      removeEventHandler("onClientMouseMove", g.hbar, h.mouseMove)
    end
    removeEventHandler("onClientClick", root, h.mouseUp)
    removeEventHandler("onClientGUIMouseUp", root, h.mouseUp)
    removeEventHandler("onClientRender", root, h.render)
    if isElement(g.window) then
      removeEventHandler("onClientGUIFocus", g.window, h.guiFocus)
      removeEventHandler("onClientGUIBlur", g.window, h.guiBlur)
    end
    if isElement(g.okb) then
      removeEventHandler("onClientGUIClick", g.okb, h.pickColor)
    end
    if isElement(g.closeb) then
      removeEventHandler("onClientGUIClick", g.closeb, h.cancelColor or h.destroy)
    end
    if isElement(g.window) then
      destroyElement(g.window)
    end
  end)

  self.gui = nil
  self.handlers = nil
  setmetatable(self, nil)
  forceHideCursor()
end

function areThereAnyPickers()
  for _ in pairs(pickerTable) do
    return true
  end
  return false
end

function hsv2rgb(h, s, v)
  local r, g, b
  local i = math.floor(h * 6)
  local f = h * 6 - i
  local p = v * (1 - s)
  local q = v * (1 - f * s)
  local t = v * (1 - (1 - f) * s)
  local switch = i % 6
  if switch == 0 then
    r = v g = t b = p
  elseif switch == 1 then
    r = q g = v b = p
  elseif switch == 2 then
    r = p g = v b = t
  elseif switch == 3 then
    r = p g = q b = v
  elseif switch == 4 then
    r = t g = p b = v
  elseif switch == 5 then
    r = v g = p b = q
  end
  return math.floor(r*255), math.floor(g*255), math.floor(b*255)
end

function rgb2hsv(r, g, b)
  r, g, b = r/255, g/255, b/255
  local max, min = math.max(r, g, b), math.min(r, g, b)
  local h, s 
  local v = max
  local d = max - min
  s = max == 0 and 0 or d/max
  if max == min then 
    h = 0
  elseif max == r then 
    h = (g - b) / d + (g < b and 6 or 0)
  elseif max == g then 
    h = (b - r) / d + 2
  elseif max == b then 
    h = (r - g) / d + 4
  end
  h = h/6
  return h, s, v
end

function math.round(v)
  return math.floor(v+0.5)
end

addEvent("onColorPickerOK", true)
addEvent("onColorPickerChange", true)
addEvent("onColorPickerPreOK", true)
addEvent("onColorPickerCancel", true)

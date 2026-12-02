local addonName, FK = ...

local defaults = {
  language = nil,
  doubleClick = true,
  doubleClickSpeed = 0.45,
  bindingKey = "",
  showButton = true,
  showMinimap = true,
  minimapAngle = 225,
  locked = false,
  biteFlash = false,
  catchSound = false,
  splashBoost = false,
  point = "CENTER",
  relativePoint = "CENTER",
  x = 0,
  y = -120,
  casts = 0,
  catches = 0,
}

local FISHING_IDS = {
  [7620] = true,
  [7731] = true,
  [7732] = true,
  [18248] = true,
  [33095] = true,
  [51294] = true,
  [88868] = true,
  [110410] = true,
  [131474] = true,
  [131490] = true,
  [131476] = true,
}

local eventFrame = CreateFrame("Frame")
local castButton
local optionsFrame
local minimapButton
local toggleOptions
local refreshOptions
local mouseOwner = CreateFrame("Frame")
local keyOwner = CreateFrame("Frame")
local lastWorldClick
local lastDoubleAction = 0
local mouseSequence = 0
local mouseArmed = false
local fishingName
local lineOut = false
local lootUntil = 0
local countedLoot = false
local focusActive = false
local focusSequence = 0
local interactCache = {}

-- Optional catch feedback; splash volume is independent of catch feedback.
local biteOverlay, biteElapsed

local function stopBiteFlash()
  if biteOverlay then biteOverlay:Hide() end
end
local function showBiteFlash()
  if not biteOverlay then
    biteOverlay = CreateFrame("Frame", nil, UIParent)
    biteOverlay:SetAllPoints(UIParent)
    biteOverlay:SetFrameStrata("FULLSCREEN_DIALOG")
    biteOverlay:EnableMouse(false)
    for _, edge in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
      local t = biteOverlay:CreateTexture(nil, "OVERLAY")
      t:SetTexture("Interface\\AddOns\\RexFishing\\Assets\\BiteGlow")
      t:SetVertexColor(1, 0.72, 0.18)
      if edge == "TOP" or edge == "BOTTOM" then
        t:SetPoint(edge .. "LEFT"); t:SetPoint(edge .. "RIGHT"); t:SetHeight(85)
        if edge == "BOTTOM" then t:SetTexCoord(0, 1, 1, 0) end
      else
        t:SetPoint("TOP" .. edge); t:SetPoint("BOTTOM" .. edge); t:SetWidth(85)
        if edge == "LEFT" then t:SetTexCoord(0,0,1,0,0,1,1,1)
        else t:SetTexCoord(0,1,1,1,0,0,1,0) end
      end
    end
    biteOverlay:SetScript("OnUpdate", function(self, dt)
      biteElapsed = biteElapsed + dt
      if biteElapsed >= 0.9 then self:Hide(); return end
      self:SetAlpha(math.min(1, biteElapsed / 0.10, (0.9 - biteElapsed) / 0.55))
    end)
  end
  biteElapsed = 0
  biteOverlay:SetAlpha(0)
  biteOverlay:Show()
end

local INTERACT_CVARS = {
  "SoftTargetInteract", "SoftTargetInteractArc", "SoftTargetInteractRange",
}
local function copyDefaults()
  -- Keep settings from FischKlick 1.x on the first RexFishing start.
  RexFishingDB = RexFishingDB or FischKlickDB or {}
  FischKlickDB = RexFishingDB
  for key, value in pairs(defaults) do
    if FischKlickDB[key] == nil then FischKlickDB[key] = value end
  end
  -- Removed in RexFishing 1.0; discard legacy FischKlick settings.
  FischKlickDB.soundFocus = nil
  FischKlickDB.soundVolume = nil
  FischKlickDB.autoLoot = nil
  FischKlickDB.hideNames = nil
  FischKlickDB.allowMounted = nil
  FischKlickDB.warnPole = nil
  if FischKlickDB.language ~= "de" and FischKlickDB.language ~= "en" then
    FischKlickDB.language = GetLocale() == "deDE" and "de" or "en"
  end
end

local function safeSpellName(id)
  if C_Spell and C_Spell.GetSpellName then
    local ok, name = pcall(C_Spell.GetSpellName, id)
    if ok and type(name) == "string" and name ~= "" then return name end
  end
  if GetSpellInfo then
    local name = GetSpellInfo(id)
    if type(name) == "string" and name ~= "" then return name end
  end
end

local function resolveFishingName()
  for id in pairs(FISHING_IDS) do
    local name = safeSpellName(id)
    if name then
      fishingName = name
      return name
    end
  end
  fishingName = FischKlickDB.language == "de" and "Angeln" or "Fishing"
  return fishingName
end

local function isFishingSpell(name, spellID)
  if spellID and FISHING_IDS[spellID] then return true end
  return name and fishingName and name == fishingName
end

local function isFishingChannel()
  local name, _, _, _, _, _, _, spellID = UnitChannelInfo("player")
  return isFishingSpell(name, spellID)
end

local function getCVarSafe(name)
  local ok, value = pcall(GetCVar, name)
  if ok then return value end
end

local function setCVarSafe(name, value)
  if value ~= nil then pcall(SetCVar, name, tostring(value)) end
end

local savedSFX
local function restoreSplashVolume()
  if savedSFX ~= nil then
    setCVarSafe("Sound_SFXVolume", savedSFX)
    savedSFX = nil
  end
end
local function boostSplashVolume()
  if not FischKlickDB.splashBoost or savedSFX ~= nil then return end
  savedSFX = getCVarSafe("Sound_SFXVolume")
  if savedSFX ~= nil then setCVarSafe("Sound_SFXVolume", 1) end
end
local function playCatchSound()
  if PlaySound then pcall(PlaySound, 878, "Master") end
end

local function beginFishingFocus()
  focusSequence = focusSequence + 1
  boostSplashVolume()
  if focusActive then return end
  focusActive = true

  for _, name in ipairs(INTERACT_CVARS) do interactCache[name] = getCVarSafe(name) end
  setCVarSafe("SoftTargetInteract", 3)
  setCVarSafe("SoftTargetInteractArc", 2)
  setCVarSafe("SoftTargetInteractRange", 60)

end

local function endFishingFocus()
  restoreSplashVolume()
  focusSequence = focusSequence + 1
  if not focusActive then return end
  focusActive = false
  for name, value in pairs(interactCache) do setCVarSafe(name, value) end
  wipe(interactCache)
end

local function scheduleFocusEnd()
  focusSequence = focusSequence + 1
  local sequence = focusSequence
  C_Timer.After(2.5, function()
    if focusSequence == sequence and not lineOut then endFishingFocus() end
  end)
end

local function updateCastMacro()
  if not castButton or InCombatLockdown() then return end
  local macro = "/cast " .. resolveFishingName()
  castButton:SetAttribute("macrotext1", macro)
end

local function displayKey(key)
  if not key or key == "" then return FK:T("KEY_NONE") end
  if GetBindingText then
    local shown = GetBindingText(key, "KEY_")
    if shown and shown ~= "" then return shown end
  end
  return key
end

local function clearKeyOverride()
  pcall(ClearOverrideBindings, keyOwner)
end

local function applyKeyOverride()
  clearKeyOverride()
  local key = FischKlickDB and FischKlickDB.bindingKey
  if InCombatLockdown() or not lineOut or not key or key == "" then return end
  pcall(SetOverrideBinding, keyOwner, true, key, "INTERACTTARGET")
end

local function setFishingBinding(key)
  if InCombatLockdown() or not castButton then
    print("|cff33ccffRexFishing:|r " .. FK:T("KEY_COMBAT"))
    return false
  end
  local old = FischKlickDB.bindingKey
  if old and old ~= "" then pcall(SetBinding, old) end
  FischKlickDB.bindingKey = key or ""
  if key and key ~= "" then
    local ok, result
    if SetBindingClick then
      ok, result = pcall(SetBindingClick, key, castButton:GetName(), "LeftButton")
    else
      ok, result = pcall(SetBinding, key, "CLICK " .. castButton:GetName() .. ":LeftButton")
    end
    if not ok or result == false then
      FischKlickDB.bindingKey = ""
      return false
    end
  end
  if SaveBindings and GetCurrentBindingSet then pcall(SaveBindings, GetCurrentBindingSet()) end
  applyKeyOverride()
  if refreshOptions then refreshOptions() end
  return true
end

local function restoreFishingBinding()
  local key = FischKlickDB and FischKlickDB.bindingKey
  if key and key ~= "" and castButton and not InCombatLockdown() then
    if SetBindingClick then pcall(SetBindingClick, key, castButton:GetName(), "LeftButton")
    else pcall(SetBinding, key, "CLICK " .. castButton:GetName() .. ":LeftButton") end
  end
end

local function canStartFishing()
  if InCombatLockdown() or (IsFlying and IsFlying()) or (IsFalling and IsFalling())
    or (IsSwimming and IsSwimming()) or (IsSubmerged and IsSubmerged())
    or (IsPlayerMoving and IsPlayerMoving()) then
    print("|cff33ccffRexFishing:|r " .. FK:T("CANNOT_CAST"))
    return false
  end
  if IsMounted and IsMounted() then
    print("|cff33ccffRexFishing:|r " .. FK:T("MOUNTED_BLOCK"))
    return false
  end
  return true
end

local function clearMouseBinding()
  mouseSequence = mouseSequence + 1
  mouseArmed = false
  pcall(ClearOverrideBindings, mouseOwner)
end

local function armMouse(target, gameBinding)
  if InCombatLockdown() then return end
  if IsMouselooking and IsMouselooking() then pcall(MouselookStop) end
  clearMouseBinding()
  local ok
  if gameBinding then
    ok = pcall(SetOverrideBinding, mouseOwner, true, "BUTTON1", target)
  else
    ok = pcall(SetOverrideBindingClick, mouseOwner, true, "BUTTON1", target, "LeftButton")
  end
  if not ok then return end
  mouseArmed = true
  mouseSequence = mouseSequence + 1
  local sequence = mouseSequence
  C_Timer.After(0.15, function()
    if mouseSequence == sequence then clearMouseBinding() end
  end)
end

local function onWorldMouseDown(_, button)
  if button ~= "LeftButton" or not FischKlickDB.doubleClick or InCombatLockdown() then return end
  local now = GetTime()
  if now - lastDoubleAction < 0.5 then
    lastWorldClick = nil
    return
  end
  local gap = lastWorldClick and (now - lastWorldClick)
  if gap and gap > 0.03 and gap < (FischKlickDB.doubleClickSpeed or 0.45) then
    lastWorldClick = nil
    if isFishingChannel() or lineOut then
      armMouse("INTERACTTARGET", true)
      lastDoubleAction = now
    else
      if canStartFishing() then
        armMouse(castButton:GetName(), false)
        lastDoubleAction = now
      end
    end
  else
    lastWorldClick = now
  end
end

local function savePosition()
  local point, _, relativePoint, x, y = castButton:GetPoint(1)
  FischKlickDB.point = point or "CENTER"
  FischKlickDB.relativePoint = relativePoint or "CENTER"
  FischKlickDB.x = math.floor((x or 0) + 0.5)
  FischKlickDB.y = math.floor((y or 0) + 0.5)
end

local function placeButton()
  castButton:ClearAllPoints()
  castButton:SetPoint(FischKlickDB.point, UIParent, FischKlickDB.relativePoint, FischKlickDB.x, FischKlickDB.y)
end

local function refreshButton()
  if not castButton then return end
  castButton.label:SetText(FK:T("FISH"))
  if FischKlickDB.showButton then castButton:Show() else castButton:Hide() end
end

local function minimapPoint()
  if not minimapButton then return end
  local angle = math.rad(FischKlickDB.minimapAngle or 225)
  local radius = 80
  minimapButton:ClearAllPoints()
  minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function refreshMinimap()
  if not minimapButton then return end
  minimapPoint()
  if FischKlickDB.showMinimap then minimapButton:Show() else minimapButton:Hide() end
end

local function cursorAngleFromMinimap()
  local scale = UIParent:GetEffectiveScale()
  local cursorX, cursorY = GetCursorPosition()
  cursorX, cursorY = cursorX / scale, cursorY / scale
  local centerX, centerY = Minimap:GetCenter()
  local dx, dy = cursorX - centerX, cursorY - centerY
  if math.atan2 then return math.deg(math.atan2(dy, dx)) end
  if dx == 0 then return dy >= 0 and 90 or -90 end
  local angle = math.deg(math.atan(dy / dx))
  if dx < 0 then angle = angle + 180 end
  return angle
end

local function createMinimapButton()
  local button = CreateFrame("Button", "FischKlickMinimapButton", Minimap)
  button:SetSize(26, 26)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")

  local background = button:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints()
  background:SetColorTexture(0.02, 0.05, 0.08, 0.92)

  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(24, 24)
  icon:SetPoint("CENTER")
  icon:SetTexture("Interface\\Icons\\Trade_Fishing")
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

  local highlight = button:CreateTexture(nil, "HIGHLIGHT")
  highlight:SetAllPoints()
  highlight:SetColorTexture(0.20, 0.75, 1, 0.22)
  button:SetScript("OnClick", function(_, mouseButton)
    if mouseButton == "RightButton" then
      FischKlickDB.showButton = not FischKlickDB.showButton
      refreshButton()
      if optionsFrame and optionsFrame:IsShown() then refreshOptions() end
    else
      toggleOptions()
    end
  end)
  button:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      FischKlickDB.minimapAngle = cursorAngleFromMinimap()
      minimapPoint()
    end)
  end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(FK:T("ADDON"))
    GameTooltip:AddLine(FK:T("MINIMAP_LEFT"), 1, 1, 1)
    GameTooltip:AddLine(FK:T("MINIMAP_RIGHT"), 1, 1, 1)
    GameTooltip:AddLine(FK:T("MINIMAP_DRAG"), 0.3, 0.9, 1)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", GameTooltip_Hide)
  minimapButton = button
  refreshMinimap()
end

local function createCastButton()
  castButton = CreateFrame("Button", "FischKlickCastButton", UIParent, "SecureActionButtonTemplate")
  castButton:SetSize(58, 58)
  castButton:SetClampedToScreen(true)
  castButton:SetMovable(true)
  local useKeyDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
  castButton:RegisterForClicks(useKeyDown and "LeftButtonDown" or "LeftButtonUp")
  castButton:RegisterForDrag("RightButton")
  castButton:SetAttribute("type1", "macro")
  castButton:SetAttribute("macrotext1", "/cast " .. resolveFishingName())
  updateCastMacro()

  local background = castButton:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints()
  background:SetColorTexture(0.03, 0.08, 0.12, 0.92)

  local icon = castButton:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", 5, -5)
  icon:SetPoint("BOTTOMRIGHT", -5, 5)
  icon:SetTexture("Interface\\Icons\\Trade_Fishing")

  local border = castButton:CreateTexture(nil, "OVERLAY")
  border:SetAllPoints()
  border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
  castButton.border = border

  local label = castButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  label:SetPoint("TOP", castButton, "BOTTOM", 0, -2)
  castButton.label = label

  castButton:SetScript("OnDragStart", function(self)
    if not FischKlickDB.locked and not InCombatLockdown() then self:StartMoving() end
  end)
  castButton:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    savePosition()
  end)
  castButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(FK:T("ADDON"))
    GameTooltip:AddLine(FK:T("CLICK_HINT"), 1, 1, 1)
    GameTooltip:AddLine(FK:T("DRAG_HINT"), 0.8, 0.8, 0.8)
    GameTooltip:AddLine(FK:T("WORLD_HINT"), 0.3, 0.9, 1)
    GameTooltip:AddLine(FK:T("CASTS") .. ": " .. FischKlickDB.casts .. "   " .. FK:T("CATCHES") .. ": " .. FischKlickDB.catches, 1, 0.82, 0)
    GameTooltip:Show()
  end)
  castButton:SetScript("OnLeave", GameTooltip_Hide)
  castButton:HookScript("PostClick", function()
    if mouseArmed then clearMouseBinding() end
  end)

  placeButton()
  refreshButton()
end

local function makeButton(parent, width, text)
  local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
  button:SetSize(width, 26)
  button:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
  local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  label:SetPoint("LEFT", 5, 0); label:SetPoint("RIGHT", -5, 0)
  button:SetFontString(label)
  button:SetText(text)
  function button:Paint()
    local active = self.selected
    self:SetBackdropColor(active and 0.24 or 0.09, active and 0.17 or 0.10, active and 0.07 or 0.12, 1)
    self:SetBackdropBorderColor(0.48, 0.36, 0.18, 1)
    label:SetTextColor(0.95, 0.85, 0.65)
  end
  function button:SetSelected(value) self.selected = value; self:Paint() end
  local hover = button:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints(); hover:SetColorTexture(0.65, 0.48, 0.2, 0.18)
  button:Paint()
  return button
end
FK.MakeButton = makeButton

local function makeCheck(parent, y, text, getter, setter, x)
  local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  for _, method in ipairs({"GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetCheckedTexture", "GetDisabledCheckedTexture"}) do
    local texture = check[method] and check[method](check)
    if texture then texture:SetTexture(nil); texture:SetAlpha(0) end
  end
  check:SetSize(42, 22)
  check:SetPoint("TOPLEFT", x or 20, y)
  local track = check:CreateTexture(nil, "ARTWORK")
  track:SetSize(34, 18); track:SetPoint("CENTER"); track:SetTexture("Interface\\AddOns\\RexFishing\\Assets\\pill_fill")
  local knob = check:CreateTexture(nil, "OVERLAY")
  knob:SetSize(14, 14); knob:SetTexture("Interface\\AddOns\\RexFishing\\Assets\\knob")
  check.text = check:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  check.text:SetPoint("LEFT", check, "RIGHT", 4, 1)
  check.text:SetText(text)
  local function paint(self)
    local on = self:GetChecked() and true or false
    track:SetVertexColor(on and 0.62 or 0.23, on and 0.49 or 0.23, on and 0.27 or 0.25)
    knob:SetVertexColor(on and 0.90 or 0.55, on and 0.87 or 0.56, on and 0.80 or 0.58)
    knob:ClearAllPoints(); knob:SetPoint(on and "RIGHT" or "LEFT", track, on and "RIGHT" or "LEFT", on and -2 or 2, 0)
  end
  check:SetScript("OnClick", function(self) setter(self:GetChecked() and true or false); paint(self) end)
  check.refresh = function(self)
    self:SetChecked(getter())
    self.text:SetText(text)
    paint(self)
  end
  check:HookScript("OnShow", function(self) paint(self) end)
  return check
end

local function makeSlider(parent, name, x, y, width, minimum, maximum, step, setter)
  local slider = CreateFrame("Slider", name, parent, "OptionsSliderTemplate")
  slider:SetPoint("TOPLEFT", x, y)
  slider:SetWidth(width)
  slider:SetMinMaxValues(minimum, maximum)
  slider:SetValueStep(step)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  if _G[name .. "Low"] then _G[name .. "Low"]:SetText(tostring(minimum)) end
  if _G[name .. "High"] then _G[name .. "High"]:SetText(tostring(maximum)) end
  slider:SetScript("OnValueChanged", function(_, value) setter(value) end)
  return slider
end

refreshOptions = function()
  if not optionsFrame then return end
  optionsFrame.title:SetText(FK:T("OPTIONS"))
  optionsFrame.doubleCheck.text:SetText(FK:T("DOUBLE_CLICK"))
  optionsFrame.showCheck.text:SetText(FK:T("SHOW_BUTTON"))
  optionsFrame.minimapCheck.text:SetText(FK:T("SHOW_MINIMAP"))
  optionsFrame.lockCheck.text:SetText(FK:T("LOCK_BUTTON"))
  optionsFrame.biteCheck.text:SetText(FK:T("BITE_FLASH"))
  optionsFrame.biteCheck:SetChecked(FischKlickDB.biteFlash)
  optionsFrame.biteTest:SetText(FK:T("BITE_TEST"))
  optionsFrame.biteHint:SetText(FK:T("BITE_UNSUPPORTED"))
  optionsFrame.soundCheck:SetChecked(FischKlickDB.catchSound)
  optionsFrame.soundCheck.text:SetText(FK:T("CATCH_SOUND"))
  optionsFrame.splashCheck:SetChecked(FischKlickDB.splashBoost)
  optionsFrame.splashCheck.text:SetText(FK:T("SPLASH_BOOST"))
  optionsFrame.doubleCheck:SetChecked(FischKlickDB.doubleClick)
  optionsFrame.showCheck:SetChecked(FischKlickDB.showButton)
  optionsFrame.minimapCheck:SetChecked(FischKlickDB.showMinimap)
  optionsFrame.lockCheck:SetChecked(FischKlickDB.locked)
  optionsFrame.bindingLabel:SetText(FK:T("KEY_BINDING"))
  if not optionsFrame.bindingButton.capturing then optionsFrame.bindingButton:SetText(displayKey(FischKlickDB.bindingKey)) end
  optionsFrame.speedLabel:SetText(FK:T("DOUBLE_SPEED") .. ": " .. string.format("%.2f s", FischKlickDB.doubleClickSpeed))
  optionsFrame.speedSlider:SetValue(FischKlickDB.doubleClickSpeed)
  optionsFrame.languageLabel:SetText(FK:T("LANGUAGE"))
  optionsFrame.deButton:SetText(FK:T("GERMAN"))
  optionsFrame.enButton:SetText(FK:T("ENGLISH"))
  optionsFrame.deButton:SetSelected(FischKlickDB.language == "de")
  optionsFrame.enButton:SetSelected(FischKlickDB.language == "en")
  optionsFrame.positionButton:SetText(FK:T("RESET_POSITION"))
  optionsFrame.statsButton:SetText(FK:T("RESET_STATS"))
  optionsFrame.hintTitle:SetText(FK:T("QUICK_START"))
  optionsFrame.hint:SetText(FK:T("QUICK_STEPS"))
  optionsFrame.status:SetText(FK:T("STATUS") .. ": |cffffffff" .. (lineOut and FK:T("LINE_OUT") or FK:T("READY")) .. "|r")
  optionsFrame.stats:SetText(FK:T("CASTS") .. ": |cffffffff" .. FischKlickDB.casts .. "|r    " .. FK:T("CATCHES") .. ": |cffffffff" .. FischKlickDB.catches .. "|r")
  if optionsFrame.RefreshTabs then optionsFrame:RefreshTabs() end
  refreshButton()
end

local function createOptions()
  local frame = CreateFrame("Frame", "FischKlickOptionsFrame", UIParent, "BackdropTemplate")
  frame:SetSize(940, 650)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("DIALOG")
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 16, edgeSize = 28,
    insets = { left = 8, right = 8, top = 8, bottom = 8 },
  })
  frame:SetBackdropColor(0.018, 0.024, 0.032, 1)

  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
  title:SetPoint("TOPLEFT", 24, -18)
  title:SetTextColor(0.20, 0.80, 1)
  frame.title = title

  local close = makeButton(frame, 26, "×")
  close:SetScript("OnClick", function() frame:Hide() end)
  close:SetPoint("TOPRIGHT", -7, -7)

  local nav = CreateFrame("Frame", nil, frame, "BackdropTemplate")
  nav:SetPoint("TOPLEFT", 18, -52); nav:SetPoint("BOTTOMLEFT", 18, 22); nav:SetWidth(172)
  nav:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=14, insets={left=3,right=3,top=3,bottom=3}})
  nav:SetBackdropColor(0.035, 0.040, 0.050, 1); nav:SetBackdropBorderColor(0.45, 0.34, 0.16, 0.9)

  local navTitle = nav:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  navTitle:SetPoint("TOPLEFT", 14, -16); navTitle:SetText("RexFishing"); navTitle:SetTextColor(1, 0.82, 0)
  local navSub = nav:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  navSub:SetPoint("TOPLEFT", 14, -40); navSub:SetText("WoW Forever")

  local host = CreateFrame("Frame", nil, frame, "BackdropTemplate")
  host:SetPoint("TOPLEFT", nav, "TOPRIGHT", 12, 0); host:SetPoint("BOTTOMRIGHT", -18, 22)
  host:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=14, insets={left=3,right=3,top=3,bottom=3}})
  host:SetBackdropColor(0.025, 0.030, 0.038, 1); host:SetBackdropBorderColor(0.45, 0.34, 0.16, 0.9)
  if host.SetClipsChildren then host:SetClipsChildren(true) end

  local general = CreateFrame("Frame", nil, host)
  general:SetPoint("TOPLEFT", 12, -12); general:SetPoint("BOTTOMRIGHT", -12, 12)
  local settings = CreateFrame("Frame", nil, host)
  settings:SetPoint("TOPLEFT", 12, -12); settings:SetPoint("BOTTOMRIGHT", -12, 12)
  local bindings = CreateFrame("Frame", nil, host)
  bindings:SetPoint("TOPLEFT", 12, -12); bindings:SetPoint("BOTTOMRIGHT", -12, 12)
  frame.pages = { general = general, settings = settings, bindings = bindings }

  local heading = general:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  heading:SetPoint("TOPLEFT", 12, -10); heading:SetText("Allgemein"); heading:SetTextColor(1, 0.82, 0)
  frame.generalHeading = heading
  local line = general:CreateTexture(nil, "ARTWORK")
  line:SetPoint("TOPLEFT", 12, -36); line:SetPoint("TOPRIGHT", -12, -36); line:SetHeight(1); line:SetColorTexture(0.55, 0.40, 0.15, 0.8)

  local settingsHeading = settings:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  settingsHeading:SetPoint("TOPLEFT", 12, -10); settingsHeading:SetText("Einstellungen"); settingsHeading:SetTextColor(1, 0.82, 0)
  frame.settingsHeading = settingsHeading
  local settingsLine = settings:CreateTexture(nil, "ARTWORK")
  settingsLine:SetPoint("TOPLEFT", 12, -36); settingsLine:SetPoint("TOPRIGHT", -12, -36); settingsLine:SetHeight(1); settingsLine:SetColorTexture(0.55, 0.40, 0.15, 0.8)

  local bindingsHeading = bindings:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  bindingsHeading:SetPoint("TOPLEFT", 12, -10); bindingsHeading:SetText("Tastenbelegung"); bindingsHeading:SetTextColor(1, 0.82, 0)
  frame.bindingsHeading = bindingsHeading
  local bindingsLine = bindings:CreateTexture(nil, "ARTWORK")
  bindingsLine:SetPoint("TOPLEFT", 12, -36); bindingsLine:SetPoint("TOPRIGHT", -12, -36); bindingsLine:SetHeight(1); bindingsLine:SetColorTexture(0.55, 0.40, 0.15, 0.8)

  local settingsCard = CreateFrame("Frame", nil, settings, "BackdropTemplate")
  settingsCard:SetPoint("TOPLEFT", 12, -52); settingsCard:SetPoint("BOTTOMRIGHT", -12, 12)
  settingsCard:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=12, insets={left=3,right=3,top=3,bottom=3}})
  settingsCard:SetFrameLevel(settings:GetFrameLevel())
  settingsCard:EnableMouse(false)
  settingsCard:SetBackdropColor(0.040, 0.045, 0.055, 1); settingsCard:SetBackdropBorderColor(0.50, 0.38, 0.18, 0.9)
  local controlsHeading = settings:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  controlsHeading:SetPoint("TOPLEFT", 28, -70); controlsHeading:SetText("Steuerung"); controlsHeading:SetTextColor(1, 0.82, 0)
  frame.controlsHeading = controlsHeading

  frame.doubleCheck = makeCheck(settings, -98, "", function() return FischKlickDB.doubleClick end, function(value)
    FischKlickDB.doubleClick = value
    if not value then clearMouseBinding() end
  end)

  frame.showCheck = makeCheck(settings, -133, "", function() return FischKlickDB.showButton end, function(value)
    FischKlickDB.showButton = value
    refreshButton()
  end)
  frame.minimapCheck = makeCheck(settings, -168, "", function() return FischKlickDB.showMinimap end, function(value)
    FischKlickDB.showMinimap = value
    refreshMinimap()
  end)
  frame.lockCheck = makeCheck(settings, -203, "", function() return FischKlickDB.locked end, function(value)
    FischKlickDB.locked = value
  end)

  frame.biteCheck = makeCheck(settings, -238, "", function() return FischKlickDB.biteFlash end, function(value)
    FischKlickDB.biteFlash = value
    if not value then stopBiteFlash() end
  end)
  frame.biteTest = makeButton(settings, 110, "")
  frame.biteTest:SetPoint("TOPLEFT", 440, -236)
  frame.biteTest:SetScript("OnClick", function() showBiteFlash(); playCatchSound() end)
  frame.biteHint = settings:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  frame.soundCheck = makeCheck(settings, -273, "", function() return FischKlickDB.catchSound end, function(value)
    FischKlickDB.catchSound = value
  end)
  frame.splashCheck = makeCheck(settings, -308, "", function() return FischKlickDB.splashBoost end, function(value)
    FischKlickDB.splashBoost = value
    if not value then restoreSplashVolume() elseif lineOut then boostSplashVolume() end
  end)
  frame.biteHint:SetPoint("TOPLEFT", 28, -340)
  frame.biteHint:SetWidth(580); frame.biteHint:SetJustifyH("LEFT")

  local bindingLabel = bindings:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  bindingLabel:SetPoint("TOPLEFT", 40, -105)
  frame.bindingLabel = bindingLabel
  local bindingButton = makeButton(bindings, 240, "")
  bindingButton:SetPoint("TOPLEFT", 40, -132)
  bindingButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local modifierKeys = { LSHIFT=true, RSHIFT=true, LCTRL=true, RCTRL=true, LALT=true, RALT=true }
  local function stopCapture(self)
    self.capturing = nil
    self:EnableKeyboard(false)
    if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
    self:SetScript("OnKeyDown", nil)
    self:SetText(displayKey(FischKlickDB.bindingKey))
  end
  local function captureKey(self, key)
    if key == "ESCAPE" then stopCapture(self); return end
    if key == "BACKSPACE" or key == "DELETE" then setFishingBinding(nil); stopCapture(self); return end
    if modifierKeys[key] then return end
    local prefix = ""
    if IsControlKeyDown and IsControlKeyDown() then prefix = prefix .. "CTRL-" end
    if IsShiftKeyDown and IsShiftKeyDown() then prefix = prefix .. "SHIFT-" end
    if IsAltKeyDown and IsAltKeyDown() then prefix = prefix .. "ALT-" end
    setFishingBinding(prefix .. key)
    stopCapture(self)
  end
  bindingButton:SetScript("OnClick", function(self, mouseButton)
    if mouseButton == "RightButton" then
      setFishingBinding(nil)
      if self.capturing then stopCapture(self) else self:SetText(displayKey(FischKlickDB.bindingKey)) end
      return
    end
    if self.capturing then return end
    if InCombatLockdown() then print("|cff33ccffRexFishing:|r " .. FK:T("KEY_COMBAT")); return end
    self.capturing = true
    self:SetText(FK:T("KEY_CAPTURE"))
    self:EnableKeyboard(true)
    if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(false) end
    self:SetScript("OnKeyDown", captureKey)
  end)
  bindingButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(FK:T("KEY_BINDING"))
    GameTooltip:AddLine(FK:T("KEY_CLEAR_HINT"), 1, 1, 1, true)
    GameTooltip:Show()
  end)
  bindingButton:SetScript("OnLeave", GameTooltip_Hide)
  bindings:SetScript("OnHide", function() if bindingButton.capturing then stopCapture(bindingButton) end end)
  frame.bindingButton = bindingButton
  local bindingHelp = bindings:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bindingHelp:SetPoint("TOPLEFT", 40, -180); bindingHelp:SetWidth(570); bindingHelp:SetJustifyH("LEFT"); bindingHelp:SetWordWrap(true)
  frame.bindingHelp = bindingHelp


  local speedLabel = settings:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  speedLabel:SetPoint("TOPLEFT", 28, -382)
  frame.speedLabel = speedLabel
  frame.speedSlider = makeSlider(settings, "FischKlickSpeedSlider", 28, -410, 400, 0.15, 0.8, 0.05, function(value)
    FischKlickDB.doubleClickSpeed = math.floor(value * 100 + 0.5) / 100
    if optionsFrame then optionsFrame.speedLabel:SetText(FK:T("DOUBLE_SPEED") .. ": " .. string.format("%.2f s", FischKlickDB.doubleClickSpeed)) end
  end)

  local languageLabel = settings:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  languageLabel:SetPoint("TOPLEFT", 28, -465)
  frame.languageLabel = languageLabel

  local deButton = makeButton(settings, 100, "Deutsch")
  deButton:SetPoint("TOPLEFT", 112, -455)
  deButton:SetScript("OnClick", function()
    FischKlickDB.language = "de"
    refreshOptions()
    if FK.RefreshGuide then FK:RefreshGuide() end
  end)
  frame.deButton = deButton

  local enButton = makeButton(settings, 100, "English")
  enButton:SetPoint("LEFT", deButton, "RIGHT", 8, 0)
  enButton:SetScript("OnClick", function()
    FischKlickDB.language = "en"
    refreshOptions()
    if FK.RefreshGuide then FK:RefreshGuide() end
  end)
  frame.enButton = enButton

  local stats = general:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  stats:SetPoint("TOPLEFT", 32, -92)
  frame.stats = stats

  local status = general:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  status:SetPoint("TOPLEFT", 32, -124)
  frame.status = status

  local positionButton = makeButton(settings, 180, "")
  positionButton:SetPoint("TOPLEFT", 28, -505)
  positionButton:SetScript("OnClick", function()
    FischKlickDB.point, FischKlickDB.relativePoint = "CENTER", "CENTER"
    FischKlickDB.x, FischKlickDB.y = 0, -120
    placeButton()
  end)
  frame.positionButton = positionButton

  local statsButton = makeButton(general, 165, "")
  statsButton:SetPoint("TOPLEFT", 32, -165)
  statsButton:SetScript("OnClick", function()
    FischKlickDB.casts, FischKlickDB.catches = 0, 0
    refreshOptions()
    print("|cff33ccffRexFishing:|r " .. FK:T("RESET_DONE"))
  end)
  frame.statsButton = statsButton

  local help = CreateFrame("Frame", nil, general, "BackdropTemplate")
  help:SetPoint("TOPLEFT", 24, -215)
  help:SetSize(350, 235)
  help:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
  help:SetBackdropColor(0.065, 0.065, 0.075, 1)
  help:SetBackdropBorderColor(0.50, 0.38, 0.18, 1)
  local hintTitle = help:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  hintTitle:SetPoint("TOPLEFT", 14, -14)
  frame.hintTitle = hintTitle
  local hint = help:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  hint:SetPoint("TOPLEFT", 14, -45)
  hint:SetWidth(322)
  hint:SetJustifyH("LEFT")
  hint:SetJustifyV("TOP")
  hint:SetWordWrap(true)
  if hint.SetSpacing then hint:SetSpacing(3) end
  frame.hint = hint

  local info = CreateFrame("Frame", nil, general, "BackdropTemplate")
  info:SetPoint("TOPRIGHT", -12, -52); info:SetSize(255, 500)
  info:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=12, insets={left=3,right=3,top=3,bottom=3}})
  info:SetBackdropColor(0.045, 0.050, 0.060, 1); info:SetBackdropBorderColor(0.50, 0.38, 0.18, 0.9)
  local infoTitle = info:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  infoTitle:SetPoint("TOPLEFT", 14, -18); infoTitle:SetText("RexFishing"); infoTitle:SetTextColor(0.20, 0.80, 1)
  local version = info:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  version:SetPoint("TOPLEFT", 14, -54); version:SetText("Version 1.2.a")
  local family = info:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  family:SetPoint("TOPLEFT", 14, -92); family:SetWidth(225); family:SetJustifyH("LEFT"); family:SetWordWrap(true)
  family:SetText("WoW Forever\n\nRexUI  |  RexHeal  |  RexTools\n\nAngelsteuerung, Levelguide, Lehrer und Forever-Vorteile in einem Addon.")
  frame.infoText = family
  local license = info:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  license:SetPoint("BOTTOMLEFT", 14, 14); license:SetText("GPL-3.0-or-later")

  if FK.CreateGuidePages then
    local extra = FK:CreateGuidePages(host)
    for key, page in pairs(extra or {}) do frame.pages[key] = page end
  end

  frame.navButtons = {}
  local function navButton(key, label, y)
    local b = CreateFrame("Button", nil, nav)
    b:SetPoint("TOPLEFT", 10, y); b:SetSize(152, 36)
    local off = b:CreateTexture(nil, "BACKGROUND"); off:SetAllPoints(); off:SetColorTexture(0.07, 0.075, 0.085, 1)
    local active = b:CreateTexture(nil, "BACKGROUND", nil, 1); active:SetAllPoints(); active:SetColorTexture(0.22, 0.15, 0.06, 1); active:Hide(); b.active = active
    local hover = b:CreateTexture(nil, "HIGHLIGHT"); hover:SetAllPoints(); hover:SetColorTexture(0.35, 0.25, 0.08, 0.35)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("LEFT", 14, 0); fs:SetText(label); b.label = fs
    b:SetScript("OnClick", function() frame:ShowTab(key) end)
    frame.navButtons[key] = b
  end
  navButton("general", "Allgemein", -72); navButton("settings", "Einstellungen", -114)
  navButton("bindings", "Tastenbelegung", -156); navButton("guide", "Guide", -198)
  navButton("trainers", "Lehrer", -240); navButton("forever", "Forever", -282)

  function frame:ShowTab(key)
    if not self.pages[key] then key = "general" end
    self.activeTab = key
    for pageKey, page in pairs(self.pages) do page:SetShown(pageKey == key) end
    for buttonKey, button in pairs(self.navButtons) do
      button.active:SetShown(buttonKey == key)
      button.label:SetTextColor(buttonKey == key and 1 or 0.85, buttonKey == key and 0.82 or 0.85, buttonKey == key and 0.2 or 0.85)
    end
  end

  function frame:RefreshTabs()
    local de = FischKlickDB.language == "de"
    self.generalHeading:SetText(de and "Allgemein" or "General")
    self.controlsHeading:SetText(de and "Steuerung" or "Controls")
    self.settingsHeading:SetText(de and "Einstellungen" or "Settings")
    self.bindingsHeading:SetText(de and "Tastenbelegung" or "Key Binding")
    self.bindingHelp:SetText(FK:T("KEY_HELP"))
    self.infoText:SetText(de and "WoW Forever\n\nRexUI  |  RexHeal  |  RexTools\n\nAngelsteuerung, Levelguide, Lehrer und Forever-Vorteile in einem Addon." or "WoW Forever\n\nRexUI  |  RexHeal  |  RexTools\n\nFishing controls, leveling guide, trainers and Forever benefits in one addon.")
    self.navButtons.general.label:SetText(de and "Allgemein" or "General")
    self.navButtons.settings.label:SetText(de and "Einstellungen" or "Settings")
    self.navButtons.bindings.label:SetText(de and "Tastenbelegung" or "Key Binding")
    self.navButtons.guide.label:SetText("Guide")
    self.navButtons.trainers.label:SetText(de and "Lehrer" or "Trainers")
    self.navButtons.forever.label:SetText("Forever")
  end
  frame:ShowTab("general")

  frame:Hide()
  optionsFrame = frame
  refreshOptions()
end

function FK:HideOptions()
  if optionsFrame then optionsFrame:Hide() end
end

toggleOptions = function()
  if not optionsFrame then createOptions() end
  if optionsFrame:IsShown() then optionsFrame:Hide() else refreshOptions(); optionsFrame:Show() end
end

function RexFishing_OnAddonCompartmentClick(_, mouseButton)
  if mouseButton == "RightButton" then
    FischKlickDB.showButton = not FischKlickDB.showButton
    refreshButton()
    if optionsFrame and optionsFrame:IsShown() then refreshOptions() end
  else
    toggleOptions()
  end
end

function RexFishing_OnAddonCompartmentEnter()
  -- The addon compartment passes the add-on name here, not a UI region.
  GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
  GameTooltip:SetText(FK:T("ADDON"))
  GameTooltip:AddLine(FK:T("MINIMAP_LEFT"), 1, 1, 1)
  GameTooltip:AddLine(FK:T("MINIMAP_RIGHT"), 0.8, 0.8, 0.8)
  GameTooltip:Show()
end

function RexFishing_OnAddonCompartmentLeave()
  GameTooltip:Hide()
end

local function slashHandler(message)
  local command = (message or ""):lower():match("^%s*(.-)%s*$")
  if command == "de" or command == "en" then
    FischKlickDB.language = command
    refreshOptions()
    if FK.RefreshGuide then FK:RefreshGuide() end
  elseif command == "show" then
    FischKlickDB.showButton = true
    refreshButton()
  elseif command == "hide" then
    FischKlickDB.showButton = false
    refreshButton()
  elseif command == "reset" then
    FischKlickDB.casts, FischKlickDB.catches = 0, 0
    refreshOptions()
    print("|cff33ccffRexFishing:|r " .. FK:T("RESET_DONE"))
  elseif command == "guide" then
    if not optionsFrame then createOptions() end
    if not optionsFrame:IsShown() then optionsFrame:Show() end
    if optionsFrame.ShowTab then optionsFrame:ShowTab("guide") end
  elseif command == "help" then
    print("|cff33ccffRexFishing:|r " .. FK:T("HELP"))
  else
    toggleOptions()
  end
end

local function recordCatch()
  if countedLoot then return end
  countedLoot = true
  FischKlickDB.catches = FischKlickDB.catches + 1
  if FischKlickDB.biteFlash then showBiteFlash() end
  if FischKlickDB.catchSound then playCatchSound() end
  refreshOptions()
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
  if event == "ADDON_LOADED" then
    local loaded = ...
    if loaded ~= addonName then return end
    copyDefaults()
  elseif event == "PLAYER_LOGIN" then
    createCastButton()
    restoreFishingBinding()
    createMinimapButton()
    createOptions()
    if WorldFrame and WorldFrame.HookScript then WorldFrame:HookScript("OnMouseDown", onWorldMouseDown) end
    SLASH_FISCHKLICK1 = "/rex"
    SLASH_FISCHKLICK2 = "/rexfishing"
    SLASH_FISCHKLICK3 = "/fk"
    SLASH_FISCHKLICK4 = "/fischklick"
    SlashCmdList.FISCHKLICK = slashHandler
    print("|cff33ccffRexFishing|r 1.2.a - " .. FK:T("HELP"))
  elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
    local unit, _, spellID = ...
    if unit == "player" then
      local name = UnitChannelInfo("player")
      if isFishingSpell(name, spellID) then
        lineOut = true
        countedLoot = false
        lootUntil = 0
        beginFishingFocus()
        applyKeyOverride()
        FischKlickDB.casts = FischKlickDB.casts + 1
        if castButton then castButton.border:SetVertexColor(0.2, 1, 0.4) end
        refreshOptions()
      end
    end
  elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
    local unit = ...
    if unit == "player" and lineOut then
      lineOut = false
      lootUntil = GetTime() + 2.0
      applyKeyOverride()
      scheduleFocusEnd()
      if castButton then castButton.border:SetVertexColor(1, 1, 1) end
    end
  elseif event == "LOOT_READY" then
    if lineOut or GetTime() <= lootUntil then
      if GetNumLootItems and GetNumLootItems() > 0 then recordCatch() end
    end
  elseif event == "LOOT_OPENED" then
    if not countedLoot and (lineOut or GetTime() <= lootUntil) then
      recordCatch()
    end
  elseif event == "PLAYER_REGEN_DISABLED" then
    clearMouseBinding()
    clearKeyOverride()
    lastWorldClick = nil
  elseif event == "PLAYER_REGEN_ENABLED" then
    clearMouseBinding()
    updateCastMacro()
    restoreFishingBinding()
    applyKeyOverride()
  elseif event == "CVAR_UPDATE" then
    local name = ...
    if name == "ActionButtonUseKeyDown" and castButton and not InCombatLockdown() then
      castButton:RegisterForClicks(GetCVarBool("ActionButtonUseKeyDown") and "LeftButtonDown" or "LeftButtonUp")
    end
  elseif event == "PLAYER_LOGOUT" then
    endFishingFocus()
  end
end)

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
eventFrame:RegisterEvent("LOOT_OPENED")
eventFrame:RegisterEvent("LOOT_READY")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("CVAR_UPDATE")
eventFrame:RegisterEvent("PLAYER_LOGOUT")



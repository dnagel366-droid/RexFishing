local _, FK = ...

-- Standalone fishing data adapted from OneForAll 6.6.0 for WoW Forever.
local steps = {
  {1, 75, {"Raw Brilliant Smallfish", "Raw Longjaw Mud Snapper", "Raw Slitherskin Mackerel"}, {6291, 6289, 6303}, 6529,
    "Elwynn Forest, Dun Morogh, Teldrassil, Durotar, Mulgore, Tirisfal Glades, Zephras Isle",
    "Fish in any lake or river of a starting zone. Keep the fish for Cooking.",
    "Angle in einem See oder Fluss eines Startgebiets. Behalte die Fische für Kochkunst."},
  {75, 130, {"Raw Brilliant Smallfish", "Raw Longjaw Mud Snapper", "Raw Bristle Whisker Catfish"}, {6291, 6289, 6308}, 6530,
    "Capital cities, The Barrens, Loch Modan, Darkshore, Westfall, Silverpine Forest",
    "Learn Journeyman Fishing at 50 (level 10). Cook Brilliant Smallfish, Longjaw Mud Snapper and Bristle Whisker Catfish.",
    "Lerne Geselle im Angeln mit 50 (Stufe 10). Koche glänzende Kleinfische, Matschschnapper und Stoppelfühlerwelse."},
  {130, 205, {"Raw Longjaw Mud Snapper", "Raw Bristle Whisker Catfish"}, {6289, 6308}, 6530,
    "Stonetalon Mountains, Ashenvale",
    "Expert Fishing (from 125, level 20) is the book sold by Old Man Heming in Booty Bay. Read the Expert Cookbook at Cooking 125.",
    "Experte im Angeln (ab 125, Stufe 20) ist das Buch vom alten Heming in Beutebucht. Lies bei Kochkunst 125 das Expertenkochbuch."},
  {205, 255, {"Raw Mithril Head Trout", "Raw Bristle Whisker Catfish"}, {8365, 6308}, 6530,
    "Dustwallow Marsh",
    "Fish the swamp water, not the sea. At 225, Nat Pagle gives the Artisan quest; the Artisan Cooking quest is in Gadgetzan.",
    "Angle im Sumpfwasser, nicht im Meer. Mit 225 gibt Nat Pagle die Meister-Quest; die Kochkunst-Quest gibt es in Gadgetzan."},
  {255, 300, {"Raw Redgill", "Raw Nightfin Snapper"}, {13758, 13759}, 6532,
    "Feralas, Tanaris, The Hinterlands, Felwood, Un'Goro Crater, Western Plaguelands",
    "Use Bright Baubles or many fish get away. Nightfin Snappers do not bite between 12:00 and 18:00 game time.",
    "Nutze Helle Schmuckstücke, sonst entkommen viele Fische. Nachtflossenschnapper beißen zwischen 12:00 und 18:00 Spielzeit nicht."},
}

local trainers = {
  {"Astaia", "A", "Darnassus", 47.9, 56.7, 1457}, {"Paxton Ganter", "A", "Dun Morogh", 35.5, 40.2, 1426},
  {"Lee Brown", "A", "Elwynn Forest", 47.6, 62.3, 1429}, {"Brannock", "A", "Feralas", 32.3, 41.6, 1444},
  {"Donald Rabonne", "A", "Hillsbrad Foothills", 50.8, 61.0, 1424}, {"Hunter Moore", "A", "Hillsbrad Foothills", 54.1, 80.3, 1424},
  {"Grimnur Stonebrand", "A", "Ironforge", 48.1, 6.9, 1455}, {"Warg Deepwater", "A", "Loch Modan", 40.6, 39.7, 1432},
  {"Matthew Hooper", "A", "Redridge Mountains", 21.9, 51.1, 1433}, {"Arnold Leland", "A", "Stormwind City", 55.0, 69.7, 1453},
  {"Androl Oakhand", "A", "Teldrassil", 55.9, 93.5, 1438}, {"Harold Riggs", "A", "Wetlands", 8.1, 58.6, 1437},
  {"Kil'Hiwana", "H", "Ashenvale", 10.8, 33.7, 1440}, {"Lui'Mala", "H", "Desolace", 22.7, 72.4, 1443},
  {"Lau'Tiki", "H", "Durotar", 53.3, 81.6, 1411}, {"Uthan Stillwater", "H", "Mulgore", 44.2, 63.8, 1412},
  {"Lumak", "H", "Orgrimmar", 69.8, 29.2, 1454}, {"Katoom the Angler", "H", "The Hinterlands", 80.3, 81.5, 1425},
  {"Kah Mistrunner", "H", "Thunder Bluff", 56.1, 46.4, 1456}, {"Clyde Kellen", "H", "Tirisfal Glades", 67.2, 51.0, 1420},
  {"Armand Cromwell", "H", "Undercity", 80.7, 31.3, 1458},
  {"Myizz Luckycatch", "AH", "Stranglethorn Vale", 27.5, 77.1, 1434}, {"Krix", "AH", "Riverglades", 79.3, 54.8, 2548},
  {"Baelann Swiftcurrent", "AH", "Zephras Isle", 63.2, 75.6, 2521}, {"Fenn Fairweather", "AH", "Zephras Isle", 45.0, 48.4, 2521},
}

local function isDE()
  return FischKlickDB and FischKlickDB.language == "de"
end

local germanItems = {
 [6291]="Roher glänzender Kleinfisch", [6289]="Roher Matschschnapper", [6303]="Rohe Stoppelschuppenmakrele", [6308]="Roher Stoppelfühlerwels", [8365]="Rohe Mithrilkopfforelle", [13758]="Roher Rotkiemen", [13759]="Roher Nachtflossenschnapper", [6529]="Glänzendes Schmuckstück", [6530]="Nachtkriecher", [6532]="Helles Schmuckstück", [3371]="Leeres Fläschchen", [4470]="Einfaches Holz", [8925]="Kristallphiole", [14048]="Runenstoffballen", [279967]="Fischglas", [279965]="Angelständer", [279966]="Angelhütte",
}
local zones = { [1429]="Wald von Elwynn", [1426]="Dun Morogh", [1438]="Teldrassil", [1411]="Durotar", [1412]="Mulgore", [1420]="Tirisfal", [1457]="Darnassus", [1444]="Feralas", [1424]="Vorgebirge des Hügellands", [1455]="Eisenschmiede", [1432]="Loch Modan", [1433]="Rotkammgebirge", [1453]="Sturmwind", [1437]="Sumpfland", [1440]="Eschental", [1443]="Desolace", [1454]="Orgrimmar", [1425]="Hinterland", [1456]="Donnerfels", [1458]="Unterstadt", [1434]="Schlingendorntal" }
local germanRoutes = {"Wald von Elwynn, Dun Morogh, Teldrassil, Durotar, Mulgore, Tirisfal, Zephras Isle", "Hauptstädte, Brachland, Loch Modan, Dunkelküste, Westfall, Silberwald", "Steinkrallengebirge, Eschental", "Marschen von Dustwallow", "Feralas, Tanaris, Hinterland, Teufelswald, Krater von Un'Goro, Westliche Pestländer"}
local function zoneName(t) return isDE() and (zones[t[6]] or t[3]) or t[3] end

local function fishingSkill()
  if GetProfessions and GetProfessionInfo then
    local p = {GetProfessions()}
    for i = 1, 6 do
      if p[i] then
        local ok, name, _, rank, maxRank = pcall(GetProfessionInfo, p[i])
        if ok and (name == "Fishing" or name == "Angeln") then return tonumber(rank), tonumber(maxRank) end
      end
    end
  end
  if GetNumSkillLines and GetSkillLineInfo then
    for i = 1, GetNumSkillLines() or 0 do
      local name, header, _, rank, _, _, maxRank = GetSkillLineInfo(i)
      if not header and (name == "Fishing" or name == "Angeln") then return tonumber(rank), tonumber(maxRank) end
    end
  end
end

local function text(parent, template, x, y, width, value, color)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetWidth(width)
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(true)
  if color then fs:SetTextColor(color[1], color[2], color[3]) end
  fs:SetText(value or "")
  return fs
end

local ItemIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon

local function iconForItem(id)
  if ItemIcon then
    local ok, icon = pcall(ItemIcon, id)
    if ok and icon then return icon end
  end
  if GetItemInfo then
    local ok, icon = pcall(function() return select(10, GetItemInfo(id)) end)
    if ok and icon then return icon end
  end
  return "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function itemButton(parent, x, y, id, label, count, fallbackIcon, wide)
  local b = CreateFrame("Button", nil, parent)
  b:SetPoint("TOPLEFT", x, y)
  b:SetSize(wide or 160, 32)
  b.id = id
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetSize(28, 28); icon:SetPoint("LEFT", 1, 0)
  icon:SetTexture(id and iconForItem(id) or fallbackIcon); icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.icon = icon
  local itemName = id and GetItemInfo and GetItemInfo(id)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetPoint("LEFT", icon, "RIGHT", 7, 0); b.label:SetWidth((wide or 160)-38); b.label:SetJustifyH("LEFT")
  b.label:SetText(label); b.label:SetTextColor(0.35, 0.8, 1)
  local highlight = b:CreateTexture(nil, "HIGHLIGHT")
  highlight:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1); highlight:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
  highlight:SetColorTexture(0.3, 0.8, 1, 0.22)
  local function update()
    local sameLocale = GetLocale and ((isDE() and GetLocale()=="deDE") or (not isDE() and GetLocale():sub(1,2)=="en"))
    local name = (sameLocale and id and GetItemInfo and GetItemInfo(id)) or (isDE() and germanItems[id]) or label
    b.label:SetText((count and (count .. " × ") or "") .. name)
    icon:SetTexture(id and iconForItem(id) or fallbackIcon)
  end
  update()
  b:SetScript("OnShow", update)
  local elapsed = 0
  b:SetScript("OnUpdate", function(_, dt) elapsed=elapsed+dt; if elapsed>=1 then elapsed=0; update() end end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if self.id then GameTooltip:SetHyperlink("item:" .. self.id) else GameTooltip:SetText(b.label:GetText()) end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

local showTrainerMap
local routeZones = {
  {{1429,1426,1438,2521},{1411,1412,1420,2521},{}},
  {{1453,1455,1457},{1454,1456,1458},{1413,1432,1439,1436,1421}},
  {{},{},{1442,1440}}, {{},{},{1445}}, {{},{},{1444,1446,1425,1448,1449,1422}},
}
local zoneLabels = {
 [1429]={"Elwynn Forest","Wald von Elwynn"},[1426]={"Dun Morogh","Dun Morogh"},[1438]={"Teldrassil","Teldrassil"},[2521]={"Zephras Isle","Insel Zephras"},[1411]={"Durotar","Durotar"},[1412]={"Mulgore","Mulgore"},[1420]={"Tirisfal Glades","Tirisfal"},[1453]={"Stormwind City","Sturmwind"},[1455]={"Ironforge","Eisenschmiede"},[1457]={"Darnassus","Darnassus"},[1454]={"Orgrimmar","Orgrimmar"},[1456]={"Thunder Bluff","Thunder Bluff"},[1458]={"Undercity","Undercity"},[1413]={"The Barrens","Das Brachland"},[1432]={"Loch Modan","Loch Modan"},[1439]={"Darkshore","Dunkelküste"},[1436]={"Westfall","Westfall"},[1421]={"Silverpine Forest","Silberwald"},[1442]={"Stonetalon Mountains","Steinkrallengebirge"},[1440]={"Ashenvale","Ashenvale"},[1445]={"Dustwallow Marsh","Marschen von Dustwallow"},[1444]={"Feralas","Feralas"},[1446]={"Tanaris","Tanaris"},[1425]={"The Hinterlands","Hinterland"},[1448]={"Felwood","Teufelswald"},[1449]={"Un'Goro Crater","Un'Goro-Krater"},[1422]={"Western Plaguelands","Westliche Pestländer"},
}
local keep = {{45,30,70},{20,60,30},{95,145},{},{}}
local cooking = {{},{{6290,1,50,45,"Brilliant Smallfish","Glänzender Kleinfisch"},{787,1,50,70,"Slitherskin Mackerel","Glitschhautmakrele"},{4592,50,100,30,"Longjaw Mud Snapper","Langzahniger Matschschnapper"}},{{4593,100,175,145,"Bristle Whisker Catfish","Stoppelfühlerwels"}},{{4593,150,175,nil,"Bristle Whisker Catfish","Stoppelfühlerwels"},{8364,175,250,nil,"Mithril Head Trout","Mithrilkopfforelle"}},{{13930,250,285,nil,"Filet of Redgill","Rotkiemenfilet"},{13931,285,300,nil,"Nightfin Soup","Nachtflossensuppe",true}}}
local rankNPCs = {{},{},{{"Old Man Heming","AH","Stranglethorn Vale",27.4,77.2,1434},{"Shandrina","A","Ashenvale",49.5,67.1,1440},{"Wulan","H","Desolace",26.2,69.7,1443}},{{"Nat Pagle","AH","Dustwallow Marsh",58.6,60.1,1445},{"Dirge Quikcleave","AH","Tanaris",52.6,28.1,1446},{"Kelsey Yance","AH","Stranglethorn Vale",28.2,74.3,1434}},{{"Gikkix","AH","Tanaris",66.6,22.1,1446}}}
local function compactIcon(parent,x,y,id,count,size)
  local b=CreateFrame("Button",nil,parent); b:SetPoint("TOPLEFT",x,y); b:SetSize(size,size)
  local tex=b:CreateTexture(nil,"ARTWORK"); tex:SetAllPoints(); tex:SetTexture(iconForItem(id))
  if count then local n=b:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall"); n:SetPoint("BOTTOMRIGHT",-1,1); n:SetText(count) end
  b:SetScript("OnEnter",function(self) GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:"..id); GameTooltip:Show() end)
  b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  return b
end
local function makeGuidePage(parent)
  local c=CreateFrame("Frame",nil,parent); c:SetWidth(660)
  local de=isDE(); local faction=UnitFactionGroup and UnitFactionGroup("player"); local fac=faction=="Horde" and "H" or "A"
  text(c,"GameFontNormalLarge",8,-8,640,de and "Wo du leveln kannst" or "Where to level",{1,0.82,0})
  local skillText=text(c,"GameFontHighlight",8,-36,640,"")
  local y=-68; local cards={}
  for index,s in ipairs(steps) do
    local bg=c:CreateTexture(nil,"BACKGROUND"); bg:SetPoint("TOPLEFT",4,y)
    local heading=text(c,"GameFontNormalLarge",14,y-8,90,s[1].." - "..s[2],{1,0.82,0})
    local status=text(c,"GameFontHighlightSmall",14,y-30,90,"")
    local ix=110
    for i,id in ipairs(s[4]) do compactIcon(c,ix,y-8,id,keep[index][i],25); ix=ix+29 end
    text(c,"GameFontDisableSmall",ix+5,y-14,45,de and "Köder:" or "Lure:"); compactIcon(c,ix+49,y-8,s[5],nil,25)
    local yy=y-39; local x=110
    local function mapButton(label,target)
      local measure=c:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); measure:SetText(label); local w=math.max(65,math.ceil(measure:GetStringWidth())+22); measure:Hide()
      if x+w>648 then x=110; yy=yy-24 end
      local button=FK.MakeButton(c,w,label); button:SetSize(w,21); button:SetPoint("TOPLEFT",x,yy); button:SetText(label); button:SetScript("OnClick",function() showTrainerMap(target) end); x=x+w+5
    end
    for _,group in ipairs({routeZones[index][fac=="H" and 2 or 1],routeZones[index][3]}) do
      for _,id in ipairs(group) do local z=zoneLabels[id]; mapButton(z[de and 2 or 1],{z[1],"AH",z[1],nil,nil,id}) end
    end
    yy=yy-27; x=110
    for _,r in ipairs(cooking[index]) do
      compactIcon(c,110,yy,r[1],nil,17)
      local label=(de and "Kochen " or "Cooking ")..r[2].."-"..r[3]..": |cffffd66b"..r[de and 6 or 5].."|r"
      if r[4] then label=label..(de and " (etwa " or " (about ")..r[4]..")" end
      if r[7] then label=label..(de and " (je +1 Erfrischendes Quellwasser)" or " (+1 Refreshing Spring Water each)") end
      text(c,"GameFontHighlightSmall",132,yy-2,510,label); yy=yy-21
    end
    local note=de and s[8] or s[7]
    if index==2 then note=de and "Lerne Geselle im Angeln mit 50 (Stufe 10) bei deinem Angellehrer." or "Learn Journeyman Fishing at 50 (level 10) at your fishing trainer." end
    local n=text(c,"GameFontDisableSmall",110,yy,530,note); yy=yy-math.max(15,n:GetStringHeight())-7
    local any=false
    for _,t in ipairs(rankNPCs[index]) do if t[2]=="AH" or t[2]==fac then mapButton(t[1],t); any=true end end
    if any then yy=yy-25 end
    bg:SetSize(648,y-yy+6); cards[index]={bg,heading,s,status}; y=yy-12
  end
  local function updateSkill()
    local rank,cap=fishingSkill(); skillText:SetText(rank and string.format(de and "Deine Fertigkeit: %d / %d" or "Your skill: %d / %d",rank,cap or rank) or (de and "Angeln noch nicht gelernt" or "Fishing not learned yet"))
    for i,card in ipairs(cards) do local a=rank and rank>=card[3][1] and (rank<card[3][2] or i==#cards); local done=rank and rank>=card[3][2] and not a
      card[1]:SetColorTexture(a and 0.22 or 0.035,a and 0.15 or 0.035,a and 0.045 or 0.035,0.9)
      card[4]:SetText(a and (de and "du bist hier" or "you are here") or done and (de and "erledigt" or "completed") or ""); card[4]:SetTextColor(done and 0.45 or 1,done and 0.8 or 0.75,done and 0.45 or 0.25)
    end
  end
  local elapsed=0; c:SetScript("OnShow",updateSkill); c:SetScript("OnUpdate",function(_,dt) elapsed=elapsed+dt; if elapsed>=0.5 then elapsed=0; updateSkill() end end); updateSkill(); c:SetHeight(-y+10); return c
end

local trainerMarker
showTrainerMap = function(t)
  local de = isDE()
  local function fail()
    print("RexFishing: " .. (de and "Die Weltkarte konnte nicht geöffnet oder das Gebiet nicht ausgewählt werden." or "Could not open the world map or select the zone."))
  end
  if InCombatLockdown and InCombatLockdown() then
    print("RexFishing: " .. (de and "Bitte öffne die Karte außerhalb des Kampfes." or "Please open the map outside combat."))
    return
  end
  if not (WorldMapFrame and WorldMapFrame:IsShown()) then
    if C_Map and C_Map.OpenWorldMap then pcall(C_Map.OpenWorldMap, t[6]) end
    if not (WorldMapFrame and WorldMapFrame:IsShown()) and ToggleWorldMap then pcall(ToggleWorldMap) end
  end
  local map = WorldMapFrame
  if not map or not map:IsShown() or not map.SetMapID or not map.GetMapID then fail(); return end
  pcall(map.SetMapID, map, t[6])
  if map:GetMapID() ~= t[6] then fail(); return end
  if not t[4] or not t[5] then
    if trainerMarker then trainerMarker.trainer=nil; trainerMarker:Hide() end
    if FK.HideOptions then FK:HideOptions() end
    return
  end
  local canvas = map.ScrollContainer and map.ScrollContainer.Child
  if not canvas then fail(); return end
  if not trainerMarker then
    local pin = CreateFrame("Button", nil, map)
    pin:SetFrameStrata("TOOLTIP")
    pin:SetSize(30, 30)
    pin:SetFrameLevel(1000)
    local icon = pin:CreateTexture(nil, "OVERLAY")
    icon:SetAllPoints()
    icon:SetTexture("Interface\\Minimap\\POIIcons")
    -- Use a familiar, self-contained quest marker texture.
    icon:SetColorTexture(1, 0.78, 0.12, 1)
    icon:ClearAllPoints(); icon:SetPoint("CENTER"); icon:SetSize(12, 12)
    local ring = pin:CreateTexture(nil, "ARTWORK")
    ring:SetAllPoints(); ring:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    ring:SetVertexColor(1, 0.78, 0.12)
    pin:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(self.trainer[1])
      GameTooltip:AddLine(string.format("%s  %.1f, %.1f", zoneName(self.trainer), self.trainer[4], self.trainer[5]), 1, 1, 1)
      GameTooltip:AddLine(isDE() and "Klick: Markierung entfernen" or "Click: remove marker", 0.4, 0.8, 1)
      GameTooltip:Show()
    end)
    pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pin:SetScript("OnClick", function(self) self.trainer = nil; self:Hide(); GameTooltip:Hide() end)
    trainerMarker = pin
    local watcher = CreateFrame("Frame", nil, map)
    watcher:SetScript("OnUpdate", function()
      local target = pin.trainer
      if not target or map:GetMapID() ~= target[6] then pin:Hide(); return end
      local w, h = canvas:GetWidth(), canvas:GetHeight()
      if w <= 0 or h <= 0 then pin:Hide(); return end
      pin:ClearAllPoints()
      pin:SetPoint("CENTER", canvas, "TOPLEFT", w * target[4] / 100, -h * target[5] / 100)
      local scroll = map.ScrollContainer
      local l,r,b,top = scroll:GetLeft(),scroll:GetRight(),scroll:GetBottom(),scroll:GetTop()
      local x,y = pin:GetCenter()
      if l and r and b and top and x and y and (x < l or x > r or y < b or y > top) then pin:Hide(); return end
      pin:Show()
    end)
  end
  trainerMarker.trainer = t
  -- Hide the settings dialog so it does not cover the world map.
  if FK.HideOptions then FK:HideOptions() end
end

local function makeTrainerPage(parent)
  local c = CreateFrame("Frame", nil, parent)
  c:SetWidth(660)
  local de = isDE()
  text(c, "GameFontNormalLarge", 8, -8, 640, de and "Ränge und Angellehrer" or "Ranks and fishing trainers", {1, 0.82, 0})
  local ranks = de and {
    "Lehrling: 1-75, 1 Silber, ab Stufe 5", "Geselle: 50-150, 5 Silber",
    "Experte: 125-225, Buch für 1 Gold bei Alter Mann Heming in Beutebucht (ab Stufe 20)",
    "Meister: 225-300, Quest bei Nat Pagle im Marschland von Dustwallow (ab Stufe 35)",
  } or {
    "Apprentice: 1-75, 1 silver, level 5", "Journeyman: 50-150, 5 silver",
    "Expert: 125-225, 1 gold book from Old Man Heming in Booty Bay (level 20)",
    "Artisan: 225-300, quest from Nat Pagle in Dustwallow Marsh (level 35)",
  }
  local y = -40
  for _, r in ipairs(ranks) do text(c, "GameFontHighlight", 14, y, 630, "- " .. r); y = y - 24 end
  y = y - 10
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  local fac = faction == "Alliance" and "A" or faction == "Horde" and "H" or nil
  text(c, "GameFontNormal", 8, y, 640, de and "Lehrer deiner Fraktion (Forever-Koordinaten)" or "Your faction's trainers (Forever coordinates)", {1, 0.82, 0})
  y = y - 28
  for _, t in ipairs(trainers) do
    if not fac or t[2] == fac or t[2] == "AH" then
      text(c, "GameFontHighlight", 18, y, 220, t[1])
      text(c, "GameFontHighlightSmall", 250, y, 280, string.format("%s  %.1f, %.1f", zoneName(t), t[4], t[5]), {0.72, 0.72, 0.72})
      local target = t
      local button = FK.MakeButton(c, 82, de and "Karte" or "Map")
      button:SetSize(82, 21); button:SetPoint("TOPLEFT", 548, y + 3)
      button:SetText(de and "Karte" or "Map")
      button:SetScript("OnClick", function() showTrainerMap(target) end)
      y = y - 25
    end
  end
  c:SetHeight(-y + 10)
  return c
end

local function makeForeverPage(parent)
  local c = CreateFrame("Frame", nil, parent)
  c:SetWidth(660)
  local de = isDE()
  text(c, "GameFontNormalLarge", 8, -8, 640, de and "WoW-Forever-Angelvorteile" or "WoW Forever fishing benefits", {1, 0.82, 0})
  local perks = {
    {279967, "Fish Bowl", 20, "8% mehr Attribute beim Ausruhen; nicht mit Segen der Könige kombinierbar.", "8% increased stats while resting; exclusive with Blessing of Kings.", {{6291,1,"Raw Brilliant Smallfish"},{3371,1,"Empty Vial"}}},
    {279965, "Fishing Rack", 140, "Eine Stunde lang ungewöhnliche Fische; liefert Angelköder und enthält den Fischglas-Vorteil.", "Catch uncommon fish for one hour; provides lures and includes Fish Bowl.", {{4470,2,"Simple Wood"},{8925,1,"Crystal Vial"},{8365,2,"Raw Mithril Head Trout"}}},
    {279966, "Fishing Hut", 300, "Eine Stunde lang seltene Fische; liefert Angelköder und enthält den Fischglas-Vorteil.", "Catch rare fish for one hour; provides lures and includes Fish Bowl.", {{4470,5,"Simple Wood"},{14048,2,"Bolt of Runecloth"},{nil,1,de and "Saisonale Fischsteaks" or "Seasonal Fish Steaks","Interface\\Icons\\INV_Misc_Fish_01"}}},
  }
  local y = -44
  for _, p in ipairs(perks) do
    local h = 160 + #p[6]*36
    local bg = c:CreateTexture(nil,"BACKGROUND"); bg:SetPoint("TOPLEFT",4,y); bg:SetSize(648,h); bg:SetColorTexture(0.10,0.11,0.12,0.85)
    local recipe = itemButton(c,18,y-12,p[1],p[2],nil,nil,610)
    recipe:SetHeight(44)
    recipe.icon:SetSize(40,40)
    recipe.label:SetWidth(550)
    recipe.label:SetFontObject(GameFontNormalLarge)
    recipe.label:SetTextColor(0.35,0.8,1)
    text(c,"GameFontNormal",18,y-64,610,string.format(de and "Benötigte Angelfertigkeit: %d" or "Required fishing skill: %d",p[3]),{1,0.82,0})
    text(c,"GameFontHighlight",18,y-86,610,de and p[4] or p[5])
    text(c,"GameFontNormal",18,y-128,610,de and "Benötigte Materialien" or "Required materials",{1,0.82,0})
    for i,m in ipairs(p[6]) do
      local material = itemButton(c,18,y-150-(i-1)*36,m[1],m[3],m[2],m[4],580)
      material.label:SetFontObject(GameFontHighlight)
      material.label:SetTextColor(0.95,0.95,0.95)
    end
    y=y-h-12
  end
  c:SetHeight(-y + 34)
  return c
end

local embeddedPages

local function makeEmbeddedPage(parent, builder)
  local page = CreateFrame("Frame", nil, parent)
  page:SetPoint("TOPLEFT", 10, -10); page:SetPoint("BOTTOMRIGHT", -10, 10)
  if page.SetClipsChildren then page:SetClipsChildren(true) end

  local scroll = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 4, -4); scroll:SetPoint("BOTTOMRIGHT", -26, 4)
  if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
  page.scroll = scroll

  function page:Refresh()
    if self.child then self.child:Hide() end
    local child = builder(self.scroll)
    child:SetPoint("TOPLEFT", self.scroll, "TOPLEFT", 0, 0)
    self.scroll:SetScrollChild(child)
    self.scroll:SetVerticalScroll(0)
    self.child = child
  end
  page:Refresh()
  page:Hide()
  return page
end

function FK:CreateGuidePages(parent)
  embeddedPages = {
    guide = makeEmbeddedPage(parent, makeGuidePage),
    trainers = makeEmbeddedPage(parent, makeTrainerPage),
    forever = makeEmbeddedPage(parent, makeForeverPage),
  }
  return embeddedPages
end

function FK:RefreshGuide()
  for _, page in pairs(embeddedPages or {}) do page:Refresh() end
end

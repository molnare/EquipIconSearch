-- Equip Icon Search: a searchable icon window beside the Equipment Manager's create / edit set popup.
-- Picking an icon selects it in Blizzard's popup; Blizzard's Okay button then saves the set as usual.
local _, ns = ...

local ICON_SIZE, ICON_GAP, COLS, ROWS = 36, 4, 7, 8
local ROW_HEIGHT = ICON_SIZE + ICON_GAP

local win, toggleButton
local allIcons      -- every icon fileID the game offers for sets, in Blizzard's order
local results = {}  -- allIcons filtered by the current search
local query = ""

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99EquipIconSearch|r: " .. tostring(msg))
end

local function GetPopup()
    return _G.GearManagerPopupFrame
end

local function IsWanted()
    return not (EquipIconSearchDB and EquipIconSearchDB.hidden)
end

local function ToFileID(texture)
    if type(texture) == "number" then return texture end
    if type(texture) ~= "string" then return nil end
    local n = tonumber(texture)
    if n then return n end
    local path = texture:find("[\\/]") and texture or ("Interface\\Icons\\" .. texture)
    return GetFileIDFromPath and GetFileIDFromPath(path)
end

local function IconName(fileID)
    return ns.IconNames[fileID]
end

---------------------------------------------------------------------------
-- Icon list and search
---------------------------------------------------------------------------

local function BuildIconList()
    allIcons = {}
    local seen = {}
    local function add(list)
        for _, tex in ipairs(list) do
            local id = ToFileID(tex)
            if id and not seen[id] then
                seen[id] = true
                allIcons[#allIcons + 1] = id
            end
        end
    end
    local t = {}
    if GetMacroIcons then GetMacroIcons(t); add(t) end
    t = {}
    if GetMacroItemIcons then GetMacroItemIcons(t); add(t) end
end

-- Every word of the search must appear in the icon's name (or be its file ID).
local function Matches(fileID, words)
    local name = IconName(fileID)
    for _, word in ipairs(words) do
        if fileID ~= tonumber(word) and not (name and name:find(word, 1, true)) then
            return false
        end
    end
    return true
end

local function RunSearch()
    if not allIcons then BuildIconList() end
    wipe(results)
    local words = {}
    for word in query:lower():gmatch("%S+") do
        -- each word is matched on its own: "holy aura" finds spell_holy_devotionaura
        words[#words + 1] = word
    end
    for _, id in ipairs(allIcons) do
        if #words == 0 or Matches(id, words) then
            results[#results + 1] = id
        end
    end
end

---------------------------------------------------------------------------
-- Applying the chosen icon to Blizzard's popup
---------------------------------------------------------------------------

local function SelectedIconButton(popup)
    local area = popup.BorderBox and popup.BorderBox.SelectedIconArea
    return area and area.SelectedIconButton
end

local function CurrentIcon(popup)
    local button = SelectedIconButton(popup)
    return button and button.GetIconTexture and button:GetIconTexture()
end

local function ApplyIcon(popup, fileID)
    local button = SelectedIconButton(popup)
    if not (button and button.SetIconTexture) then
        Print("couldn't set the icon on this client's popup.")
        return
    end
    -- Also select it in Blizzard's own grid when that grid contains it.
    if popup.GetIndexOfIcon and popup.IconSelector and popup.IconSelector.SetSelectedIndex then
        local ok, index = pcall(popup.GetIndexOfIcon, popup, fileID)
        if ok and index then
            popup.IconSelector:SetSelectedIndex(index)
            if popup.IconSelector.ScrollToSelectedIndex then
                popup.IconSelector:ScrollToSelectedIndex()
            end
        end
    end
    button:SetIconTexture(fileID)
    if popup.SetSelectedIconText then popup:SetSelectedIconText() end
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------

local function UpdateGrid()
    local scroll = win.scroll
    local totalRows = math.ceil(#results / COLS)
    FauxScrollFrame_Update(scroll, totalRows, ROWS, ROW_HEIGHT)
    local offset = FauxScrollFrame_GetOffset(scroll)
    local current = CurrentIcon(GetPopup())
    for i, button in ipairs(win.buttons) do
        local id = results[offset * COLS + i]
        button.fileID = id
        if id then
            button.icon:SetTexture(id)
            button:SetChecked(id == current)
            button:Show()
        else
            button:Hide()
        end
    end
    win.count:SetText(#results .. " icons")
end

local function OnIconEnter(button)
    if not button.fileID then return end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:AddLine(IconName(button.fileID) or "?", 1, 1, 1)
    GameTooltip:AddLine(button.fileID, 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

local function OnIconClick(button)
    if button.fileID then
        ApplyIcon(GetPopup(), button.fileID)
        UpdateGrid()
    end
end

local SetSearchShown

local function CreateWindow(popup)
    win = CreateFrame("Frame", "EquipIconSearchWindow", popup, "BackdropTemplate")
    win:SetSize(COLS * ROW_HEIGHT + 70, ROWS * ROW_HEIGHT + 100)
    win:SetPoint("TOPLEFT", popup, "TOPRIGHT", 4, 0)
    win:SetFrameStrata("DIALOG")
    win:SetToplevel(true)
    win:EnableMouse(true)
    win:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = false, edgeSize = 32,
        insets = { left = 11, right = 11, top = 11, bottom = 10 },
    })

    local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOP", 0, -16)
    title:SetText("Search Icons")

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() SetSearchShown(false) end)

    local scroll = CreateFrame("ScrollFrame", "EquipIconSearchScroll", win, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 20, -38)
    scroll:SetSize(COLS * ROW_HEIGHT, ROWS * ROW_HEIGHT)
    scroll:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, UpdateGrid)
    end)
    win.scroll = scroll

    win.buttons = {}
    for i = 1, COLS * ROWS do
        local b = CreateFrame("CheckButton", nil, win)
        b:SetSize(ICON_SIZE, ICON_SIZE)
        local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
        b:SetPoint("TOPLEFT", scroll, "TOPLEFT", col * ROW_HEIGHT, -row * ROW_HEIGHT)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        b:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight")
        -- This texture is a glow on black; drawn normally the black hides the icon, so blend it additively.
        b:GetCheckedTexture():SetBlendMode("ADD")
        b:SetScript("OnEnter", OnIconEnter)
        b:SetScript("OnLeave", GameTooltip_Hide)
        b:SetScript("OnClick", OnIconClick)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel", function(_, delta)
            local bar = scroll.ScrollBar or _G[scroll:GetName() .. "ScrollBar"]
            if bar then bar:SetValue(bar:GetValue() - delta * ROW_HEIGHT * 2) end
        end)
        win.buttons[i] = b
    end

    local label = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("BOTTOMLEFT", 20, 20)
    label:SetText(SEARCH .. ":")

    win.count = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    win.count:SetPoint("BOTTOMRIGHT", -20, 25)

    local box = CreateFrame("EditBox", "EquipIconSearchBox", win, "InputBoxTemplate")
    box:SetAutoFocus(false)
    box:SetHeight(22)
    box:SetPoint("LEFT", label, "RIGHT", 10, 0)
    box:SetPoint("RIGHT", win.count, "LEFT", -10, 0)
    box:SetScript("OnTextChanged", function(self)
        query = self:GetText()
        RunSearch()
        FauxScrollFrame_SetOffset(scroll, 0)
        local bar = scroll.ScrollBar or _G[scroll:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(0) end
        UpdateGrid()
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    win.searchBox = box

    RunSearch()
end

---------------------------------------------------------------------------
-- Toggle button and hooks
---------------------------------------------------------------------------

local function UpdateToggle()
    if toggleButton then
        toggleButton:SetText(IsWanted() and "Hide Search" or "Search Icons")
    end
end

SetSearchShown = function(show)
    EquipIconSearchDB = EquipIconSearchDB or {}
    EquipIconSearchDB.hidden = not show
    local popup = GetPopup()
    if show and popup and popup:IsShown() then
        if not win then CreateWindow(popup) end
        win:Show()
        UpdateGrid()
        win.searchBox:SetFocus()
    elseif win then
        win:Hide()
    end
    UpdateToggle()
end

local function CreateToggle(popup)
    local borderBox = popup.BorderBox
    local okay = (borderBox and borderBox.OkayButton) or popup.OkayButton
    -- Parent to the same frame as Okay so the popup's border art doesn't draw over it.
    local parent = (okay and okay:GetParent()) or borderBox or popup
    toggleButton = CreateFrame("Button", "EquipIconSearchToggle", parent, "UIPanelButtonTemplate")
    toggleButton:SetSize(100, 22)
    if okay then
        toggleButton:SetPoint("RIGHT", okay, "LEFT", -6, 0)
        toggleButton:SetFrameStrata(okay:GetFrameStrata())
        toggleButton:SetFrameLevel(okay:GetFrameLevel() + 1)
    else
        toggleButton:SetPoint("BOTTOMLEFT", popup, "BOTTOMLEFT", 12, 12)
        toggleButton:SetFrameLevel(parent:GetFrameLevel() + 10)
    end
    toggleButton:SetScript("OnClick", function() SetSearchShown(not IsWanted()) end)
    UpdateToggle()
end

local function Hook()
    local popup = GetPopup()
    if not popup then return false end
    CreateToggle(popup)
    popup:HookScript("OnShow", function() SetSearchShown(IsWanted()) end)
    popup:HookScript("OnHide", function() if win then win:Hide() end end)
    return true
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self)
    if Hook() then
        self:UnregisterAllEvents()
    else
        Print("Equipment Manager popup not found on this client.")
    end
end)

SLASH_EQUIPICONSEARCH1 = "/eis"
SlashCmdList.EQUIPICONSEARCH = function()
    SetSearchShown(not IsWanted())
    Print("search window " .. (IsWanted() and "on" or "off"))
end

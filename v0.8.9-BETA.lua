-- Hexagon / Puppyware UI

local Library, Options, Toggles = (function()
    local puppy = loadstring(game:HttpGet("https://raw.githubusercontent.com/imagoodpersond/puppyware/main/lib"))()
    local notifier = loadstring(game:HttpGet("https://raw.githubusercontent.com/imagoodpersond/puppyware/main/notify"))()
    local options, toggles = {}, {}
    local lib = {Unloaded = false, Options = options, Toggles = toggles}
    local window, firstPage, scale
    local cleanup = {}
    local function asMap(v)
        local result = {}
        if type(v) == "table" then
            for k, item in pairs(v) do
                if type(k) == "number" then result[item] = true
                elseif item == true then result[k] = true end
            end
        end
        return result
    end
    local function asList(v)
        local result = {}
        for k in pairs(asMap(v)) do table.insert(result, k) end
        table.sort(result)
        return result
    end
    function lib:Notify(p)
        if not self.Unloaded then notifier.Notify({Title=p.Title, Description=p.Description, Duration=p.Time}) end
    end
    function lib:OnUnload(fn)
        if self.Unloaded then pcall(fn) else table.insert(cleanup, fn) end
    end
    function lib:Connect(signal, fn)
        local connection = signal:Connect(function(...)
            if not self.Unloaded then fn(...) end
        end)
        self:OnUnload(function() connection:Disconnect() end)
        return connection
    end
    function lib:Unload()
        if self.Unloaded then return end
        self.Unloaded = true
        for _, fn in ipairs(cleanup) do
            local ok, err = pcall(fn)
            if not ok then warn("[Hexagon] Cleanup:", err) end
        end
        table.clear(cleanup)
        window.screen.Enabled = false
        window.key = Enum.KeyCode.Unknown
    end
    function lib:SetDPIScale(v) scale.Scale = v/100 end
    local function group(section)
        local g = {}
        local function add(kind, id, p)
            local obj = {Value = p.Multi and asMap(p.Default) or p.Default, Values = p.Values or {}}
            options[id] = obj
            if kind == "toggle" then toggles[id] = obj end
            local native, updating, holder, order
            local function changed(v)
                if updating or lib.Unloaded then return end
                if kind == "slider" then
                    local factor = 10^(p.Rounding or 0)
                    v = math.round(tonumber(v)*factor)/factor
                end
                obj.Value = p.Multi and asMap(v) or v
                if p.Callback then p.Callback(obj.Value) end
            end
            local function build()
                local previous = {}
                for _, child in ipairs(section.content:GetChildren()) do previous[child] = true end
                local props = {name=p.Text, def=p.Multi and asList(obj.Value) or obj.Value,
                    options=obj.Values, max=kind == "slider" and p.Max or 6, min=p.Min,
                    rounding=(p.Rounding or 0)==0, placeholder=p.Placeholder, callback=changed}
                updating = true
                native = section[kind](section, props)
                updating = false
                for _, child in ipairs(section.content:GetChildren()) do
                    if not previous[child] and child:IsA("GuiObject") then
                        holder = child
                        if order then child.LayoutOrder = order else order = child.LayoutOrder end
                        break
                    end
                end
            end
            function obj:SetValue(v)
                updating = true
                self.Value = p.Multi and asMap(v) or v
                if native and native.set then native:set(p.Multi and asList(v) or v) end
                updating = false
                if p.Callback and not lib.Unloaded then p.Callback(self.Value) end
            end
            function obj:SetValues(values)
                if lib.Unloaded then return end
                self.Values = table.clone(values)
                if p.Multi then
                    local selected = {}
                    for _, v in ipairs(values) do if self.Value[v] then selected[v] = true end end
                    self.Value = selected
                elseif not table.find(values, self.Value) then self.Value = values[1] or "" end
                -- Puppyware has no public refresh API: rebuild only this control.
                if native then
                    for _, list in ipairs({window.dropdowns, window.multiboxes}) do
                        local i = table.find(list, native)
                        if i then table.remove(list, i) end
                    end
                end
                if holder then holder:Destroy() end
                build()
            end
            build()
            return obj
        end
        function g:AddToggle(id,p) return add("toggle",id,p) end
        function g:AddSlider(id,p) return add("slider",id,p) end
        function g:AddDropdown(id,p) return add(p.Multi and "multibox" or "dropdown",id,p) end
        function g:AddInput(id,p) return add("textbox",id,p) end
        function g:AddButton(name,fn) return section:button({name=name,callback=fn}) end
        function g:AddKeybind(id,p)
            local obj = {Value = p.Default}
            local native
            local changedAt = -math.huge
            native = section:keybind({name=p.Text, def=Enum.KeyCode[p.Default], allowed=2,
                callback=function(key)
                    if typeof(key) == "EnumItem" then
                        obj.Value = key.Name
                        changedAt = os.clock()
                    end
                end})
            function obj:SetValue(v)
                local ok, key = pcall(function() return Enum.KeyCode[v] end)
                if not ok or not key then return end
                native:set(key)
                self.Value = v
                changedAt = os.clock()
            end
            function obj:Matches(key)
                return not native.down and native.current[1] == "KeyCode"
                    and native.current[2] == key.Name and os.clock() - changedAt > 0.2
            end
            function obj:GetValue()
                return native.current[2] or "Unknown"
            end
            options[id] = obj
            return obj
        end
        function g:AddDivider() end
        return g
    end
    function lib:CreateWindow(p)
        window = puppy:new({name=p.Title.." | "..p.Footer, accent=Color3.fromRGB(225,58,81), textsize=13})
        window.outline.Size = UDim2.fromOffset(713,635)
        window.key = Enum.KeyCode.RightControl
        scale = Instance.new("UIScale",window.outline)
        local w = {}
        function w:AddTab(name)
            local page = window:page({name=name})
            if not firstPage then firstPage=page end
            local t = {}
            function t:AddLeftGroupbox(label,size) return group(page:section({name=label,side="left",size=size or 220})) end
            function t:AddRightGroupbox(label,size) return group(page:section({name=label,side="right",size=size or 220})) end
            return t
        end
        return w
    end
    function lib:Open() if firstPage then firstPage:openpage() end end
    function lib:SetKey(key) window.key = key end
    return lib, options, toggles
end)()

-- Shared callback/state table keeps feature implementations out of the main
-- chunk's local-register namespace.
local Hooks = {}

local function notify(title: string, description: string, icon: string?)
	pcall(function()
		Library:Notify({
			Title = title,
			Description = description,
			Time = 4,
			Icon = icon,
		})
	end)

	-- Error notifications are also forwarded to the Discord webhook.
	if icon == "x" and Hooks.sendWebhookEvent then
		Hooks.sendWebhookEvent("error", title, description)
	end
end

-- local FISHING_GAMEPASS_ID = 0

Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true

local Window = Library:CreateWindow({
	Title = "Hexagon",
	Footer = "version: 0.8.8-BETA",
	Icon = "hexagon",
	NotifySide = "Right",
	ShowCustomCursor = true,
})

local Tabs = {
  ["Lobby"] = Window:AddTab("Lobby", "house"),
  ["Auto Farm"] = Window:AddTab("Auto Farm", "sword"),
  ["Fishing"] = Window:AddTab("Fishing", "fish"),
  ["Merchant"] = Window:AddTab("Merchant", "shopping-cart"),
  ["Sea Events"] = Window:AddTab("Sea Events", "ship"),
  ["World"] = Window:AddTab("World", "globe"),
  ["Local Player"] = Window:AddTab("Local Player", "user"),
  ["Misc"] = Window:AddTab("Misc", "wrench"),
  ["UI Settings"] = Window:AddTab("UI Settings", "settings"),
}

-- ==========================================
-- Traveling Merchant
-- ==========================================
local MerchantGroupBox = Tabs["Merchant"]:AddLeftGroupbox("Traveling Merchant", 240)
local MerchantGroupBoxAutoBuy = Tabs["Merchant"]:AddRightGroupbox("Auto Buy", 89)

MerchantGroupBox:AddDropdown("MerchantMethod", {
	Values = { "Travel", "Snail Phone" },
	Default = "Travel",
	Text = "Method",
	Tooltip = "Choose how to reach the merchant. Use the phone option if you prefer not to travel there.",
})

MerchantGroupBox:AddToggle("MerchantAutoGo", {
	Text = "Auto Go To Merchant",
	Tooltip = "Automatically goes to the Traveling Merchant when it appears and waits nearby. Turn on Auto Buy as well if you want it to purchase your selected items.",
	Default = false,
	Callback = function(value)
		notify("Auto Go", value and "Enabled - waiting for the merchant." or "Disabled.", "navigation")

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Auto Go To Merchant", value and "Enabled" or "Disabled")
		end
	end,
})

MerchantGroupBoxAutoBuy:AddToggle("MerchantAutoBuy", {
	Text = "Auto Buy",
	Tooltip = "Automatically buys the items you selected while the merchant is nearby. Pair it with Auto Go To Merchant to have your character travel there too.",
	Default = false,
	Callback = function(value)
		notify("Auto Buy", value and "Enabled - buys when you are near the merchant." or "Disabled.", "shopping-cart")

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Merchant Auto Buy", value and "Enabled" or "Disabled")
		end
	end,
})

MerchantGroupBoxAutoBuy:AddDropdown("MerchantTargetItem", {
	Values = {
		"Race Reroll",
		"SP Reset Essence",
		"Dark Root",
		"Spirit Color Essence",
		"Rare Fish Bait",
		"Legendary Fish Bait",
		"Spare Bag",
		"Hoverboard",
		"Striker",
		"Coffin Boat",
		"Merchants Banana Rod",
		"Traveling Merchant Snail Phone",
		"Mythical Fruit Chest",
		"Legendary Fruit Chest",
		"Rare Fruit Chest"
		-- Add the other items here, for example:
		-- "Item Name",
	},
	Default = { "Race Reroll" },
	Multi = true,
	Searchable = true,
	Text = "Target Item",
	Tooltip = "Choose one or more items for Auto Buy to purchase when they are available.",
})

MerchantGroupBox:AddSlider("MerchantExtraHeight", {
	Text = "Travel Height",
	Default = 240,
	Min = 20,
	Max = 500,
	Rounding = 0,
	Compact = false,
	Tooltip = "Choose how high your character travels while going to the merchant.",
})

MerchantGroupBox:AddSlider("MerchantUpSpeed", {
	Text = "Climb Speed",
	Default = 45,
	Min = 10,
	Max = 200,
	Rounding = 0,
	Compact = false,
	Tooltip = "Adjust how quickly your character climbs to the travel height.",
})

MerchantGroupBox:AddSlider("MerchantMoveSpeed", {
	Text = "Travel Speed",
	Default = 60,
	Min = 10,
	Max = 250,
	Rounding = 0,
	Compact = false,
	Tooltip = "Adjust how quickly your character moves toward the merchant.",
})

MerchantGroupBox:AddSlider("MerchantDownSpeed", {
	Text = "Descent Speed",
	Default = 45,
	Min = 10,
	Max = 200,
	Rounding = 0,
	Compact = false,
	Tooltip = "Adjust how quickly your character descends near the merchant.",
})

MerchantGroupBox:AddSlider("MerchantBuyDelay", {
	Text = "Purchase Pace (s)",
	Default = 0.35,
	Min = 0.05,
	Max = 2.0,
	Rounding = 2,
	Compact = false,
	Tooltip = "Choose the pause between purchase attempts. A longer pause may make shopping feel less rushed.",
})

-- ==========================================
-- Auto Fishing
-- ==========================================
local FishingGroupBox = Tabs["Fishing"]:AddLeftGroupbox("Auto Fishing", 240)
local FishingGroupBoxAutoBuy = Tabs["Fishing"]:AddRightGroupbox("Auto Buy", 110)
local FishingGroupBoxAutoSell = Tabs["Fishing"]:AddLeftGroupbox("Auto Sell", 150)
local FishingGroupBoxAutoCraft = Tabs["Fishing"]:AddRightGroupbox("Auto Craft", 150)

do
    local stats = Tabs["Fishing"]:AddRightGroupbox("Fishing Statistics", 130)
    stats:AddButton("Session Summary", function() if Hooks.fishSummary then notify("Fishing Statistics", Hooks.fishSummary(), "info") end end)
    stats:AddButton("Reset Statistics", function() if Hooks.fishReset then Hooks.fishReset() end end)
    local session = Tabs["Fishing"]:AddLeftGroupbox("Session Settings", 150)
    session:AddToggle("FishAutoTitle", {Text="Auto Equip Best Title", Default=false, Callback=function(v) if v and Toggles.AutoFish.Value and Hooks.equipBestFishingTitle then task.spawn(Hooks.equipBestFishingTitle) end end})
    session:AddToggle("FishStopGoal", {Text="Stop on Goal", Default=false})
    session:AddDropdown("FishGoalType", {Text="Goal Type", Values={"Fish", "Legendary", "Minutes"}, Default="Fish"})
    session:AddInput("FishGoalAmount", {Text="Goal Amount", Default="100"})
    stats:AddToggle("FishWebhookSummary", {Text="Webhook Summary", Default=false})
    stats:AddSlider("FishSummaryInterval", {Text="Summary Interval (min)", Default=10, Min=1, Max=60, Rounding=0})
end
local fishDenied = false

FishingGroupBox:AddToggle("AutoFish", {
	Text = "Auto Fish",
	Tooltip = "Automatically fishes with your equipped rod. Choose the method that best suits how you want fishing to work.",
	Default = false,
	Callback = function(value)
		if value then
			local allowed = true

			if allowed ~= true then
				fishDenied = true
				Options.AutoFish:SetValue(false)

				notify(
					"Auto Fish",
					allowed == nil
						and "Could not check the gamepass - try again."
						or "You need the gamepass to use Auto Fishing.",
					"lock"
				)

				return
			end

			if Hooks.fishActive then Hooks.fishActive(true) end
            if Toggles.FishAutoTitle and Toggles.FishAutoTitle.Value and Hooks.equipBestFishingTitle then task.spawn(Hooks.equipBestFishingTitle) end
            notify("Auto Fish", "Enabled - looking for your fishing rod.", "fish")

			if Hooks.sendWebhookEvent then
				Hooks.sendWebhookEvent("features", "Auto Fish", "Enabled")
			end
		else
			if fishDenied then
				fishDenied = false
				return
			end

			if Hooks.fishActive then Hooks.fishActive(false) end
            notify("Auto Fish", "Disabled.", "fish")

			if Hooks.sendWebhookEvent then
				Hooks.sendWebhookEvent("features", "Auto Fish", "Disabled")
			end
		end
	end,
})

FishingGroupBox:AddToggle("AutoFishStoreFruit", {
    Text = "Auto Store Fruit",
    Default = false,
    Tooltip = "Stores unowned fruits after each completed fishing cycle.",
    Callback = function(value)
        notify("Auto Store Fruit", value and "Enabled." or "Disabled.", "info")
        if Hooks.sendWebhookEvent then
            Hooks.sendWebhookEvent("features", "Auto Store Fruit", value and "Enabled" or "Disabled")
        end
    end,
})

FishingGroupBox:AddButton("Equip Best Title", function()
    if Hooks.equipBestFishingTitle then Hooks.equipBestFishingTitle() end
end)

Hooks.baitPriority = {"Common Fish Bait"}
FishingGroupBox:AddDropdown("AutoFishBait", {
    Values = {"Legendary Fish Bait", "Rare Fish Bait", "Common Fish Bait"},
    Default = {"Common Fish Bait"},
    Multi = true,
    Text = "Bait Priority",
    Tooltip = "Select baits in priority order. Deselect all to reset the order.",
    Callback = function(selected)
        local order = {}
        for _, name in ipairs(Hooks.baitPriority) do
            if selected[name] then table.insert(order, name) end
        end
        for _, name in ipairs({"Legendary Fish Bait", "Rare Fish Bait", "Common Fish Bait"}) do
            if selected[name] and not table.find(order, name) then table.insert(order, name) end
        end
        Hooks.baitPriority = order
        notify("Bait Priority", #order > 0 and table.concat(order, " > ") or "No bait selected.", "info")
    end,
})

FishingGroupBox:AddDropdown("AutoFishMethod", {
	Values = { "Quick (Recommended)", "Minigame" },
	Default = "Quick (Recommended)",
	Text = "Method",
	Tooltip = "Choose Quick for a simpler experience, or Minigame if you prefer to follow the on-screen fishing challenge.",
})

FishingGroupBox:AddSlider("AutoFishBiteTimeout", {
	Text = "Wait for Bite (s)",
	Default = 30,
	Min = 10,
	Max = 90,
	Rounding = 0,
	Compact = false,
	Tooltip = "How long to wait for a fish to bite before trying again.",
})

FishingGroupBox:AddSlider("AutoFishRemoteReelDelay", {
	Text = "Quick Reel Delay (s)",
	Default = 5.5,
	Min = 5.5,
	Max = 6,
	Rounding = 1,
	Compact = false,
	Tooltip = "Choose how long the Quick option waits after a bite before reeling in.",
})

FishingGroupBoxAutoBuy:AddToggle("AutoFishAutoBuy", {
	Text = "Auto Buy Common Bait",
	Tooltip = "Buys Common Fish Bait only, when selected and all selected baits run out.",
	Default = false,
	Callback = function(value)
		notify("Auto Buy Bait", value and "Successfully enabled!" or "Successfully disabled!", "fishing-rod")

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Auto Buy Bait", value and "Enabled" or "Disabled")
		end
	end,
})

FishingGroupBoxAutoBuy:AddSlider("AutoFishAutoBuyQuantity", {
	Text = "Purchase Quantity",
	Tooltip = "Choose how much bait to buy each time you restock.",
	Default = 10,
	Min = 1,
	Max = 300,
	Rounding = 0,
	Compact = false,
})

FishingGroupBoxAutoSell:AddToggle("AutoFishAutoSell", {
	Text = "Auto Sell Fish",
	Tooltip = "When enabled, your character visits the fish shop, sells the rarities you selected, then returns to fishing. Turn it on while at the shop so the script knows where to go.",
	Default = false,
	Callback = function(value)
		if value and Hooks.captureFishSellPoint then
			Hooks.captureFishSellPoint()
		end

		notify(
			"Auto Sell Fish",
			value
				and "Enabled - sells the selected rarities at the fish shop."
				or "Disabled.",
			"shopping-cart"
		)

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Auto Sell Fish", value and "Enabled" or "Disabled")
		end
	end,
})

FishingGroupBoxAutoSell:AddDropdown("AutoFishAutoSellFishes", {
	Values = {
		"Common",
		"Rare",
		"Epic",
		"Legendary",
		-- Add the other items here, for example:
		-- "Item Name",
	},
	Default = { "Common" },
	Multi = true,
	Searchable = true,
	Text = "Fish Rarities to Sell",
	Tooltip = "Choose which fish types to sell. You can select more than one rarity.",
})

FishingGroupBoxAutoSell:AddSlider("AutoFishAutoSellQuantity", {
	Text = "Quantity",
	Tooltip = "Choose how many fish to sell on each visit. Set to 0 to sell all eligible fish.",
	Default = 0,
	Min = 0,
	Max = 500,
	Rounding = 0,
	Compact = false,
})

FishingGroupBoxAutoSell:AddSlider("AutoFishAutoSellDelay", {
	Text = "Time Between Sales (s)",
	Tooltip = "How long to wait before making another selling trip.",
	Default = 60,
	Min = 10,
	Max = 600,
	Rounding = 0,
	Compact = false,
})

FishingGroupBoxAutoCraft:AddToggle("AutoFishAutoCraft", {
	Text = "Auto Craft Bait",
	Tooltip = "Automatically visits the blacksmith to craft the baits you selected when you have enough materials.",
	Default = false,
	Callback = function(value)
		notify("Auto Craft Bait", value and "Enabled - crafts once you have materials." or "Disabled.", "hammer")

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Auto Craft Bait", value and "Enabled" or "Disabled")
		end
	end,
})

FishingGroupBoxAutoCraft:AddDropdown("AutoFishAutoCraftBait", {
	Values = {
        "Common Fish Bait",
		"Rare Fish Bait",
		"Legendary Fish Bait",
	},
	Default = { "Legendary Fish Bait" },
	Multi = true,
	Searchable = true,
	Text = "Baits to Craft",
	Tooltip = "Choose Common, Rare or Legendary Fish Bait to craft.",
})

FishingGroupBoxAutoCraft:AddSlider("AutoFishAutoCraftQuantity", {
	Text = "Craft Amount",
	Tooltip = "Choose how many of each selected bait to make on each trip.",
	Default = 25,
	Min = 1,
	Max = 300,
	Rounding = 0,
	Compact = false,
})

FishingGroupBoxAutoCraft:AddSlider("AutoFishAutoCraftCooldown", {
	Text = "Time Between Trips (s)",
	Tooltip = "How long to wait before making another crafting trip.",
	Default = 60,
	Min = 10,
	Max = 600,
	Rounding = 0,
	Compact = false,
})


-- ==========================================
-- Sea Events -> Sea Beast
-- ==========================================
local SeaBeastGroupBox = Tabs["Sea Events"]:AddLeftGroupbox("Sea Beast", 280)

SeaBeastGroupBox:AddToggle("SeaBeastEnabled", {
	Text = "Auto Sea Beast",
	Tooltip = "Automatically takes part in Sea Beast encounters using the role and attack method you choose below.",
	Default = false,
	Callback = function(value)
		notify("Sea Beast", value and "Enabled - waiting for a sea beast." or "Disabled.", "skull")

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Auto Sea Beast", value and "Enabled" or "Disabled")
		end
	end,
})



SeaBeastGroupBox:AddDropdown("SeaBeastRole", {
	Values = { "Attacker", "Anchor" },
	Default = "Attacker",
	Text = "Account Role",
	Tooltip = "Attacker takes on the Sea Beast. Anchor stays nearby to help keep the encounter available and does not attack. The attack method below is only for Attacker.",
	Callback = function(value)
		if value == "Anchor" then
			notify("Sea Beast", "Anchor mode - staying at the hold. The Attacker account runs the hunt.", "anchor")
		else
			notify("Sea Beast", "Attacker mode - this account hunts and kills.", "sword")
		end

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Sea Beast role", value == "Anchor"
				and "Anchor - stays at the hold and never attacks."
				or "Attacker - flies, summons and kills.")
		end
	end,
})

SeaBeastGroupBox:AddDropdown("SeaBeastKillMode", {
	Values = { "Zushi (Fruit)" },
	Default = "Zushi (Fruit)",
	Text = "Kill Method",
	Tooltip = "Choose your preferred attack style for the Megalodon. This setting is for the future encounter feature.",
	Callback = function(value)
		notify("Sea Beast", ("Kill method set to %s."):format(value), value == "Kraken Blade (Sword)" and "sword" or "zap")
	end,
})

SeaBeastGroupBox:AddSlider("SeaBeastSpeed", {
	Text = "Travel Speed",
	Tooltip = "Adjust how quickly your character travels. Higher values move faster.",
	Default = 50,
	Min = 0,
	Max = 100,
	Rounding = 0,
	Compact = false,
})

SeaBeastGroupBox:AddSlider("SeaBeastSpawnTimeout", {
	Text = "Spawn Wait (s)",
	Tooltip = "Choose how long to wait for a Sea Beast before starting another attempt.",
	Default = 30,
	Min = 1,
	Max = 60,
	Rounding = 0,
	Compact = false,
})

SeaBeastGroupBox:AddSlider("SeaBeastRenderTimeout", {
	Text = "Load Wait (s)",
	Tooltip = "Choose how long to wait for the Sea Beast to appear before continuing.",
	Default = 30,
	Min = 1,
	Max = 120,
	Rounding = 0,
	Compact = false,
})

SeaBeastGroupBox:AddSlider("SeaBeastGoneDelay", {
	Text = "Confirmation Wait (s)",
	Tooltip = "Choose how long to wait before treating a missing Sea Beast as gone.",
	Default = 10,
	Min = 1,
	Max = 120,
	Rounding = 0,
	Compact = false,
})

SeaBeastGroupBox:AddSlider("SeaBeastCooldown", {
	Text = "Wait Between Attempts (s)",
	Tooltip = "Choose how long to pause before starting another Sea Beast attempt.",
	Default = 5,
	Min = 1,
	Max = 120,
	Rounding = 0,
	Compact = false,
})

-- ==========================================
-- Sea Events -> Kraken
-- ==========================================
local KrakenGroupBox = Tabs["Sea Events"]:AddRightGroupbox("Kraken", 280)

KrakenGroupBox:AddToggle("KrakenEnabled", {
	Text = "Auto Kraken",
	Tooltip = "Automatically takes part in Kraken encounters using the role and attack method you choose below.",
	Default = false,
	Callback = function(value)
		notify("Kraken", value and "Enabled - waiting for a kraken." or "Disabled.", "skull")

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Auto Kraken", value and "Enabled" or "Disabled")
		end
	end,
})



KrakenGroupBox:AddDropdown("KrakenRole", {
	Values = { "Attacker", "Anchor" },
	Default = "Attacker",
	Text = "Account Role",
	Tooltip = "Attacker takes on the Kraken. Anchor stays nearby to help keep the encounter available and does not attack. The attack method below is only for Attacker.",
	Callback = function(value)
		if value == "Anchor" then
			notify("Kraken", "Anchor mode - staying in the ocean to keep the Kraken loaded.", "anchor")
		else
			notify("Kraken", "Attacker mode - this account hunts and kills.", "sword")
		end

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Kraken role", value == "Anchor"
				and "Anchor - stays in the ocean and never attacks."
				or "Attacker - flies, summons and kills.")
		end
	end,
})

KrakenGroupBox:AddDropdown("KrakenKillMode", {
	Values = { "Cyborg" },
	Default = "Cyborg",
	Text = "Kill Method",
	Tooltip = "Uses the Cyborg \"Missle Shower\" skill on the Kraken's position while the Attacker waits at the hold.",
	Callback = function(value)
		notify("Kraken", ("Kill method set to %s."):format(value), "zap")
	end,
})

KrakenGroupBox:AddSlider("KrakenSpeed", {
	Text = "Travel Speed",
	Tooltip = "Adjust how quickly your character travels. Higher values move faster.",
	Default = 50,
	Min = 0,
	Max = 100,
	Rounding = 0,
	Compact = false,
})

KrakenGroupBox:AddSlider("KrakenSpawnTimeout", {
	Text = "Spawn Wait (s)",
	Tooltip = "Choose how long to wait for a Kraken before starting another attempt.",
	Default = 30,
	Min = 1,
	Max = 60,
	Rounding = 0,
	Compact = false,
})

KrakenGroupBox:AddSlider("KrakenRenderTimeout", {
	Text = "Load Wait (s)",
	Tooltip = "Choose how long to wait for the Kraken to appear before continuing.",
	Default = 30,
	Min = 1,
	Max = 120,
	Rounding = 0,
	Compact = false,
})

KrakenGroupBox:AddSlider("KrakenGoneDelay", {
	Text = "Confirmation Wait (s)",
	Tooltip = "Choose how long to wait before treating a missing Kraken as gone.",
	Default = 10,
	Min = 1,
	Max = 120,
	Rounding = 0,
	Compact = false,
})

KrakenGroupBox:AddSlider("KrakenCooldown", {
	Text = "Wait Between Attempts (s)",
	Tooltip = "Choose how long to pause before starting another Kraken attempt.",
	Default = 5,
	Min = 1,
	Max = 120,
	Rounding = 0,
	Compact = false,
})

-- ==========================================
-- World
-- ==========================================
local WorldEspGroupBox = Tabs["World"]:AddLeftGroupbox("Islands", 120)

WorldEspGroupBox:AddToggle("WorldIslandEspEnabled", {
	Text = "Island ESP",
	Tooltip = "Shows the names and distances of islands you select below. Turn this on to see markers in the world.",
	Default = false,
	Callback = function(value)
		notify("Island ESP", value and "Enabled - selected islands will show a waypoint." or "Disabled.", "map-pin")

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Island ESP", value and "Enabled" or "Disabled")
		end

		if Hooks.refreshIslandEsp then
			Hooks.refreshIslandEsp()
		end
	end,
})

WorldEspGroupBox:AddDropdown("WorldIslandEspList", {
	Values = {},
	Default = {},
	Multi = true,
	Searchable = true,
	Text = "Islands",
	Tooltip = "Choose which islands you want to see markers for. Newly available islands are added to the list automatically.",
	Callback = function()
		if Hooks.refreshIslandEsp then
			Hooks.refreshIslandEsp()
		end
	end,
})

WorldEspGroupBox:AddSlider("WorldIslandEspHeight", {
	Text = "Marker Height",
	Default = 20,
	Min = 0,
	Max = 200,
	Rounding = 0,
	Compact = false,
	Tooltip = "Adjust how high the island marker appears above the island.",
})


do
local teleportGroup = Tabs["World"]:AddRightGroupbox("Teleport", 180)
teleportGroup:AddDropdown("WorldIslandTeleportTarget", {
    Values = {},
    Default = "",
    Text = "Select Island",
})
teleportGroup:AddSlider("WorldTeleportHeight", {
    Text = "Travel Height", Default = 240, Min = 20, Max = 500, Rounding = 0,
})
teleportGroup:AddSlider("WorldTeleportSpeed", {
    Text = "Travel Speed", Default = 60, Min = 10, Max = 250, Rounding = 0,
})
teleportGroup:AddButton("Teleport", function()
    if Hooks.teleportIsland then Hooks.teleportIsland() end
end)
teleportGroup:AddButton("Stop Teleport", function()
    if Hooks.stopIslandTeleport then Hooks.stopIslandTeleport() end
end)
end


-- ==========================================
-- Local Player
-- ==========================================
local LocalPlayerGroupBox = Tabs["Local Player"]:AddLeftGroupbox("Haki", 47)

LocalPlayerGroupBox:AddToggle("AutoHaki", {
	Text = "Auto Buso",
	Tooltip = "Automatically activates Buso Haki when it is ready to use.",
	Default = false,
	Callback = function(value)
		notify("Auto Buso", value and "Enabled - watching Buso bar." or "Disabled.", "shield")

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Auto Buso", value and "Enabled" or "Disabled")
		end
	end,
})

do
    local movement = Tabs["Local Player"]:AddRightGroupbox("Speed", 100)
    movement:AddToggle("CFrameSpeedEnabled", {Text = "Speed Hack", Default = false,
        Callback = function(value)
            if not value and Hooks.stopCFrameSpeed then Hooks.stopCFrameSpeed() end
        end})
    movement:AddKeybind("CFrameSpeedKey", {Text = "Keybind", Default = "V"})
    movement:AddSlider("CFrameSpeedValue", {Text = "Speed", Default = 100,
        Min = 0, Max = 1000, Rounding = 0})
end

do
    local g = Tabs["Local Player"]:AddLeftGroupbox("Movement", 130)
    g:AddToggle("LPAutoSprint", {Text="Auto Sprint", Default=false})
    g:AddSlider("LPSprintSpeed", {Text="Sprint Speed", Default=24, Min=16, Max=100, Rounding=0})
    g:AddToggle("LPJumpEnabled", {Text="Custom Jump", Default=false})
    g:AddSlider("LPJumpPower", {Text="Jump Power", Default=50, Min=10, Max=150, Rounding=0})
    local f = Tabs["Local Player"]:AddRightGroupbox("Flight", 120)
    f:AddToggle("LPFly", {Text="Fly", Default=false})
    f:AddSlider("LPFlySpeed", {Text="Fly Speed", Default=50, Min=10, Max=150, Rounding=0})
    f:AddToggle("LPNoClip", {Text="No Clip", Default=false})
    f:AddButton("Stop Movement", function()
        for _, id in ipairs({"LPFly", "LPNoClip", "LPAutoSprint", "LPJumpEnabled", "CFrameSpeedEnabled"}) do
            Toggles[id]:SetValue(false)
        end
    end)
end

do
    local healing = Tabs["Local Player"]:AddLeftGroupbox("Healing", 80)
    healing:AddToggle("LPAutoHeal", {Text="Auto Heal (Cyborg)", Default=false,
        Callback=function(v)
            if v and Hooks.validateAutoHeal and not Hooks.validateAutoHeal() then
                Toggles.LPAutoHeal:SetValue(false)
                notify("Auto Heal", "Cyborg fighting style required.", "info")
                return
            end
            notify("Auto Heal", v and "Enabled." or "Disabled.", "info")
        end})
    healing:AddSlider("LPHealInterval", {Text="Heal Interval (s)", Default=5, Min=5, Max=60, Rounding=0})
end

-- ==========================================
-- Misc
-- ==========================================
local MiscWebhookGroupBox = Tabs["Misc"]:AddLeftGroupbox("Discord Webhook", 230)
local MiscAntiAfkGroupBox = Tabs["Misc"]:AddRightGroupbox("Anti-AFK", 100)

MiscWebhookGroupBox:AddInput("MiscWebhookUrl", {
	Text = "Webhook URL",
	Default = "",
	Placeholder = "https://discord.com/api/webhooks/...",
	Finished = true,
	ClearTextOnFocus = false,
	Tooltip = "Paste your Discord webhook link here to receive the events you enable below.",
})

MiscWebhookGroupBox:AddToggle("MiscWebhookEnabled", {
	Text = "Enable Webhook",
	Default = false,
	Tooltip = "Turn this on to send selected event updates to your Discord channel.",
	Callback = function(value)
		notify("Webhook", value and "Enabled - events will be sent." or "Disabled.", "webhook")

		if value then
			local url = Options.MiscWebhookUrl and Options.MiscWebhookUrl.Value or ""
			if type(url) ~= "string" or url == "" then
				notify("Webhook", "Set the webhook URL first.", "info")
			end
		end
	end,
})

MiscWebhookGroupBox:AddDivider()

MiscWebhookGroupBox:AddToggle("MiscWebhookFeatures", {
	Text = "Feature Toggles",
	Default = true,
	Tooltip = "Receive a message when a feature is turned on or off.",
})

MiscWebhookGroupBox:AddToggle("MiscWebhookFishing", {
	Text = "Fishing",
	Default = true,
	Tooltip = "Receive updates about catches, fish sales, bait restocks, and crafted bait.",
})

MiscWebhookGroupBox:AddToggle("MiscWebhookFruits", {
	Text = "Fruits",
	Default = true,
	Tooltip = "Receive updates when fruits are collected, leave your inventory, or appear nearby.",
})

MiscWebhookGroupBox:AddToggle("MiscWebhookSeaEvents", {
	Text = "Sea Events",
	Default = true,
	Tooltip = "Receive updates when a Sea Beast or Kraken appears or disappears.",
})

MiscWebhookGroupBox:AddToggle("MiscWebhookMerchant", {
	Text = "Merchant",
	Default = true,
	Tooltip = "Receive updates when the Traveling Merchant appears and when items are bought.",
})

MiscWebhookGroupBox:AddToggle("MiscWebhookErrors", {
	Text = "Errors",
	Default = true,
	Tooltip = "Receive a Discord message when the script shows an error notification.",
})

MiscWebhookGroupBox:AddButton("Send Test Message", function()
	if Hooks.sendWebhookTest then
		Hooks.sendWebhookTest()
	end
end)

MiscAntiAfkGroupBox:AddToggle("MiscAntiAfk", {
	Text = "Anti-AFK",
	Default = true,
	Tooltip = "Helps keep your session active while this option is on.",
	Callback = function(value)
		notify("Anti-AFK", value and "Enabled - activity will be sent automatically." or "Disabled.", "activity")

		if Hooks.sendWebhookEvent then
			Hooks.sendWebhookEvent("features", "Anti-AFK", value and "Enabled" or "Disabled")
		end
	end,
})

MiscAntiAfkGroupBox:AddSlider("MiscAntiAfkInterval", {
	Text = "Time Between Reminders (s)",
	Default = 240,
	Min = 30,
	Max = 900,
	Rounding = 0,
	Compact = false,
	Tooltip = "Choose how often the session activity reminder is sent.",
})

MiscAntiAfkGroupBox:AddButton("Do Activity Now", function()
	if Hooks.triggerAntiAfkActivity then
		Hooks.triggerAntiAfkActivity()
	end
end)

-- ==========================================
-- Implementations
-- ==========================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer

Hooks.isCyborg = function()
    local folder = ReplicatedStorage:FindFirstChild("Stats" .. player.Name)
    local stats = folder and folder:FindFirstChild("Stats")
    local style = stats and stats:FindFirstChild("FightingStyle")
    return style ~= nil and style:IsA("StringValue") and style.Value == "Cyborg"
end


-- Auto Store Fruit: called synchronously between fishing cycles.
do
    local busy = false
    local function enabled()
        return not Library.Unloaded and Toggles.AutoFishStoreFruit.Value
            and Toggles.AutoFish.Value
    end
    Hooks.storeFishingFruits = function(rod)
        if busy or not enabled() then return end
        busy = true
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local backpack = player:FindFirstChild("Backpack")
        local ok, err = pcall(function()
            if not humanoid or humanoid.Health <= 0 or not backpack then return end
            local stats = ReplicatedStorage:FindFirstChild("Stats" .. player.Name)
            local folder = stats and stats:FindFirstChild("Inventory")
            local inv = folder and folder:FindFirstChild("Inventory")
            local events = ReplicatedStorage:FindFirstChild("Events")
            local remote = events and events:FindFirstChild("FruitStorage")
            if not inv or not inv:IsA("StringValue") or not remote or not remote:IsA("RemoteFunction") then return end
            local attempted = {}
            for _, tool in ipairs(backpack:GetChildren()) do
                if not enabled() or player.Character ~= character or humanoid.Health <= 0 then break end
                if tool.Parent ~= backpack or not tool:IsA("Tool") or not tool:FindFirstChild("FruitEater") then continue end
                local name = tool.Name
                local inventory = HttpService:JSONDecode(inv.Value)
                if type(inventory) ~= "table" then return end
                if (tonumber(inventory[name]) or 0) > 0 or attempted[name] then continue end
                attempted[name] = true
                humanoid:EquipTool(tool)
                task.wait(0.3)
                if not enabled() or player.Character ~= character or tool.Parent ~= character then break end
                local sent, result = pcall(function() return remote:InvokeServer(true) end)
                if not sent or result == false then
                    warn("[Auto Store Fruit]", name, result)
                else
                    local deadline = os.clock() + 2
                    repeat
                        local updated = HttpService:JSONDecode(inv.Value)
                        if type(updated) == "table" and (tonumber(updated[name]) or 0) > 0 then
                            notify("Auto Store Fruit", "Stored: " .. name, "check")
                            if Hooks.sendWebhookEvent then Hooks.sendWebhookEvent("fruits", "Fruit stored", name) end
                            break
                        end
                        task.wait(0.1)
                    until not enabled() or os.clock() >= deadline or player.Character ~= character
                end
            end
        end)
        if not Library.Unloaded and player.Character == character and humanoid and humanoid.Health > 0 and rod and rod.Parent == backpack then
            pcall(function() humanoid:EquipTool(rod) end)
        end
        busy = false
        if not ok then warn("[Auto Store Fruit]", err) end
    end
end

-- Fishing title selection (on demand, no polling).
do
    local priority = {"Godly Fisherman", "Master Fisherman", "Skilled Fisherman", "Novice Fisherman"}
    local busy = false
    Hooks.equipBestFishingTitle = function()
        if busy or Library.Unloaded then return end
        busy = true
        local ok, err = pcall(function()
            local stats = ReplicatedStorage:FindFirstChild("Stats" .. player.Name)
            local titles = stats and stats:FindFirstChild("Titles")
            local all = titles and titles:FindFirstChild("AllTitles")
            if not all or not all:IsA("StringValue") then
                error("Title data is unavailable.")
            end
            local owned = HttpService:JSONDecode(all.Value)
            if type(owned) ~= "table" then error("Invalid title data.") end
            local best
            for _, name in ipairs(priority) do
                if type(owned[name]) == "number" and owned[name] > 0 then
                    best = name
                    break
                end
            end
            if not best then
                notify("Fishing Title", "No fishing title unlocked.", "info")
                return
            end
            local events = ReplicatedStorage:FindFirstChild("Events")
            local remote = events and events:FindFirstChild("Titles")
            if not remote or not remote:IsA("RemoteFunction") then
                error("Titles remote is unavailable.")
            end
            if Library.Unloaded then return end
            local result = remote:InvokeServer(best, false)
            if result == false then error("Title request rejected.") end
            if not Library.Unloaded then
                notify("Fishing Title", "Equip requested: " .. best, "check")
            end
        end)
        busy = false
        if not ok and not Library.Unloaded then
            notify("Fishing Title", tostring(err), "x")
        end
    end
end

-- Cyborg Self Repair (Local Player)
do
    local function hasCyborg()
        local folder = ReplicatedStorage:FindFirstChild("Stats" .. player.Name)
        local stats = folder and folder:FindFirstChild("Stats")
        local style = stats and stats:FindFirstChild("FightingStyle")
        return style ~= nil and style:IsA("StringValue") and style.Value == "Cyborg"
    end
    Hooks.validateAutoHeal = hasCyborg
    local nextHeal = 0
    task.spawn(function()
        while not Library.Unloaded do
            if Toggles.LPAutoHeal.Value then
                if not hasCyborg() then
                    Toggles.LPAutoHeal:SetValue(false)
                    notify("Auto Heal", "Cyborg fighting style required.", "info")
                elseif os.clock() >= nextHeal then
                    local char = player.Character
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    local root = char and char:FindFirstChild("HumanoidRootPart")
                    if hum and root and root:IsA("BasePart") and hum.Health > 0 and hum.Health < hum.MaxHealth then
                        local events = ReplicatedStorage:FindFirstChild("Events")
                        local remote = events and events:FindFirstChild("Skill")
                        nextHeal = os.clock() + math.clamp(tonumber(Options.LPHealInterval.Value) or 3, 2, 30)
                        if remote and remote:IsA("RemoteFunction") then
                            local ok, result = pcall(function()
                                return remote:InvokeServer("Self Repair", {cf = root.CFrame})
                            end)
                            if not ok or result == false then
                                nextHeal = math.max(nextHeal, os.clock() + 10)
                            end
                        else
                            Toggles.LPAutoHeal:SetValue(false)
                            notify("Auto Heal", "Skill remote unavailable.", "info")
                        end
                    end
                end
            end
            task.wait(0.25)
        end
    end)
end

-- CFrame Speed (Local Player)
do
    local input = game:GetService("UserInputService")
    local active = false
    Hooks.stopCFrameSpeed = function() active = false end
    local keyConnection = input.InputBegan:Connect(function(key, processed)
        if processed or input:GetFocusedTextBox() or Library.Unloaded then return end
        if Toggles.CFrameSpeedEnabled.Value and Options.CFrameSpeedKey:Matches(key.KeyCode) and key.KeyCode ~= Enum.KeyCode.Unknown then
            active = not active
            notify("Speed Hack", active and "Active" or "Inactive", "info")
        end
    end)
    local speedConnection = RunService.Heartbeat:Connect(function(dt)
        if Library.Unloaded or not Toggles.CFrameSpeedEnabled.Value or not active then return end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not root or humanoid.Health <= 0 or root.Anchored or humanoid.SeatPart then return end
        if humanoid.MoveDirection.Magnitude == 0 then return end
        root.CFrame += humanoid.MoveDirection * (Options.CFrameSpeedValue.Value / 100) * math.min(dt * 60, 3)
    end)
    Library:OnUnload(function()
        active = false
        keyConnection:Disconnect()
        speedConnection:Disconnect()
    end)
end

-- Local Player movement: restore owned changes on disable, respawn and unload.
do
    local input = game:GetService("UserInputService")
    local saved = {}
    local collisions = {}
    local current
    local flyingRoot
    local function restoreProperty(obj, key)
        local entry = saved[key]
        if entry then
            if entry.obj.Parent and entry.obj[key] == entry.applied then
                entry.obj[key] = entry.original
            end
            saved[key] = nil
        end
    end
    local function apply(obj, key, value)
        local entry = saved[key]
        if not entry then
            entry = {obj=obj, original=obj[key]}
            saved[key] = entry
        elseif obj[key] ~= entry.applied then
            entry.original = obj[key]
        end
        entry.applied = value
        if obj[key] ~= value then obj[key] = value end
    end
    local function stopFlight()
        if flyingRoot and flyingRoot.Parent then flyingRoot.AssemblyLinearVelocity = Vector3.zero end
        flyingRoot = nil
    end
    local function restoreCollision()
        for part, original in pairs(collisions) do
            if part.Parent and not part.CanCollide then part.CanCollide = original end
        end
        table.clear(collisions)
    end
    local function reset()
        stopFlight()
        for _, key in ipairs({"WalkSpeed", "JumpPower", "JumpHeight"}) do restoreProperty(nil, key) end
        restoreCollision()
        current = nil
    end
    local function on(id) return Toggles[id] and Toggles[id].Value == true end
    local function blocked()
        for _, id in ipairs({"AutoFish", "AutoFishAutoSell", "AutoFishAutoCraft", "MerchantAutoGo", "MerchantAutoBuy", "SeaBeastEnabled", "KrakenEnabled", "CFrameSpeedEnabled"}) do
            if on(id) then return true end
        end
        return false
    end
    Library:Connect(player.CharacterRemoving, reset)
    Library:Connect(RunService.Heartbeat, function()
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if current ~= char then reset(); current = char end
        if not hum or not root or hum.Health <= 0 or hum.SeatPart or root.Anchored or blocked() then reset(); return end
        if on("LPAutoSprint") and hum.MoveDirection.Magnitude > 0 then
            apply(hum, "WalkSpeed", math.clamp(tonumber(Options.LPSprintSpeed.Value) or 24,16,100))
        else restoreProperty(hum, "WalkSpeed") end
        if on("LPJumpEnabled") then
            local power = math.clamp(tonumber(Options.LPJumpPower.Value) or 50,10,150)
            if hum.UseJumpPower then restoreProperty(hum,"JumpHeight"); apply(hum,"JumpPower",power)
            else restoreProperty(hum,"JumpPower"); apply(hum,"JumpHeight",power^2/(2*math.max(workspace.Gravity,1))) end
        else restoreProperty(hum,"JumpPower"); restoreProperty(hum,"JumpHeight") end
        if on("LPNoClip") then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then collisions[part] = true; part.CanCollide = false end
            end
        elseif next(collisions) then restoreCollision() end
        if on("LPFly") then
            flyingRoot = root
            local direction = Vector3.zero
            if not input:GetFocusedTextBox() then
                direction = hum.MoveDirection
                if input:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
                if input:IsKeyDown(Enum.KeyCode.LeftControl) then direction -= Vector3.yAxis end
            end
            root.AssemblyLinearVelocity = (direction.Magnitude > 1 and direction.Unit or direction) * math.clamp(tonumber(Options.LPFlySpeed.Value) or 50,10,150)
        else stopFlight() end
    end)
    Library:OnUnload(reset)
end

-- ==========================================
-- Discord Webhook
-- ==========================================
local WEBHOOK_COLORS = {
	features = 0x7D55FF,
	fishing = 0x1ABC9C,
	fruits = 0x9B59B6,
	sea = 0xE74C3C,
	merchant = 0xF1C40F,
	error = 0xED4245,
	test = 0x57F287,
}

local WEBHOOK_QUEUE_LIMIT = 80
local WEBHOOK_SEND_INTERVAL = 2.1

local webhookQueue = {}
local webhookProcessing = false
Library:OnUnload(function() table.clear(webhookQueue) end)

local function getExecutorValue(name: string): any
	if typeof(getgenv) == "function" then
		local ok, env = pcall(getgenv)

		if ok and env and env[name] ~= nil then
			return env[name]
		end
	end

	local ok, value = pcall(function()
		return _G[name]
	end)

	if ok and value ~= nil then
		return value
	end

	return nil
end

local function resolveWebhookRequest(): ((table) -> any)?
	local direct = getExecutorValue("request")

	if typeof(direct) == "function" then
		return direct
	end

	local httpRequest = getExecutorValue("http_request") or getExecutorValue("httprequest")

	if typeof(httpRequest) == "function" then
		return httpRequest
	end

	local syn = getExecutorValue("syn")

	if typeof(syn) == "table" and typeof(syn.request) == "function" then
		return syn.request
	end

	local fluxus = getExecutorValue("fluxus")

	if typeof(fluxus) == "table" and typeof(fluxus.request) == "function" then
		return fluxus.request
	end

	local http = getExecutorValue("http")

	if typeof(http) == "table" and typeof(http.request) == "function" then
		return http.request
	end

	return nil
end

local webhookRequest = resolveWebhookRequest()

local function getWebhookUrl(): string
	local input = Options.MiscWebhookUrl
	local value = input and input.Value

	if typeof(value) == "string" then
		return (value:gsub("%s+", ""))
	end

	return ""
end

local function isWebhookEnabled(): boolean
	return not Library.Unloaded
		and Toggles.MiscWebhookEnabled ~= nil
		and Toggles.MiscWebhookEnabled.Value == true
		and getWebhookUrl() ~= ""
end

local function isWebhookCategoryOn(category: string): boolean
	local categoryToggles = {
		features = "MiscWebhookFeatures",
		fishing = "MiscWebhookFishing",
		fruits = "MiscWebhookFruits",
		sea = "MiscWebhookSeaEvents",
		merchant = "MiscWebhookMerchant",
		error = "MiscWebhookErrors",
		test = "MiscWebhookEnabled",
	}

	local toggle = Toggles[categoryToggles[category] or ""]

	return toggle == nil or toggle.Value == true
end

local function buildWebhookPayload(title: string, description: string, color: number, fields: { any }?)
	local embed = {
		title = title,
		description = description,
		color = color,
		timestamp = DateTime.now():ToIsoDate(),
		footer = {
			text = string.format("%s • %s", player.Name, tostring(game.JobId)),
		},
	}

	if fields and #fields > 0 then
		embed.fields = fields
	end

	return {
		username = "Hexagon",
		embeds = { embed },
	}
end

local function enqueueWebhook(payload: table)
	if #webhookQueue >= WEBHOOK_QUEUE_LIMIT then
		table.remove(webhookQueue, 1)
	end

	table.insert(webhookQueue, payload)

	if webhookProcessing then
		return
	end

	webhookProcessing = true

	task.spawn(function()
		while #webhookQueue > 0 and not Library.Unloaded do
			local nextPayload = table.remove(webhookQueue, 1)
			local url = getWebhookUrl()

			if url ~= "" and webhookRequest then
				local ok, result = pcall(function()
					return webhookRequest({
						Url = url,
						Method = "POST",
						Headers = {
							["Content-Type"] = "application/json",
						},
						Body = HttpService:JSONEncode(nextPayload),
					})
				end)

				if not ok then
                    warn("[Webhook] Request failed:", result)
                elseif type(result) == "table" then
                    local status = tonumber(result.StatusCode or result.Status)
                    if status and (status < 200 or status >= 300) then
                        warn("[Webhook] HTTP status:", status)
                    end
                end
			end

			task.wait(WEBHOOK_SEND_INTERVAL)
		end

		webhookProcessing = false
	end)
end

Hooks.sendWebhookEvent = function(category: string, title: string, description: string, fields: { any }?)
	if not isWebhookEnabled() then
		return
	end

	if not isWebhookCategoryOn(category) then
		return
	end

	local color = WEBHOOK_COLORS[category] or WEBHOOK_COLORS.features

	enqueueWebhook(buildWebhookPayload(title, description, color, fields))
end

Hooks.sendWebhookTest = function()
	local url = getWebhookUrl()

	if url == "" then
		notify("Webhook", "Set the webhook URL first.", "info")
		return
	end

	if not webhookRequest then
		notify("Webhook", "Your executor does not expose a request function.", "x")
		return
	end

	enqueueWebhook(buildWebhookPayload(
		"Webhook test",
		("Connected as **%s**."):format(player.Name),
		WEBHOOK_COLORS.test
	))

	notify("Webhook", "Test message queued.", "check")
end

-- ==========================================
-- Anti-AFK (Misc)
-- ==========================================
local function isAntiAfkOn(): boolean
	return not Library.Unloaded
		and Toggles.MiscAntiAfk ~= nil
		and Toggles.MiscAntiAfk.Value == true
end

local antiAfkVirtualUser: any = nil

pcall(function()
	antiAfkVirtualUser = game:GetService("VirtualUser")
end)

local lastAfkTick = -math.huge
local function performAntiAfkActivity(): boolean
	if not player or not player.Parent then
		return false
	end

	if not antiAfkVirtualUser then
		return false
	end

	local now = os.clock()


	if now - lastAfkTick < 1 then
		return false
	end

	lastAfkTick = now

	local ok = pcall(function()
		antiAfkVirtualUser:Button2Down(Vector2.new(0, 0))
		task.wait(0.05)
		antiAfkVirtualUser:Button2Up(Vector2.new(0, 0))
	end)

	if ok then
		print("[Anti-AFK] Activity registered via VirtualUser")
	end

	return ok
end

Hooks.triggerAntiAfkActivity = function()
	if performAntiAfkActivity() then
		notify("Anti-AFK", "Activity sent.", "activity")
	else
		notify("Anti-AFK", "Activity could not be sent right now.", "info")
	end
end

-- Use Roblox's idle event and a periodic VirtualUser input fallback.
Library:Connect(player.Idled, function()
	if isAntiAfkOn() then
		performAntiAfkActivity()
	end
end)

if antiAfkVirtualUser then
	pcall(function()
		antiAfkVirtualUser:CaptureController()
	end)
end

task.spawn(function()
	while not Library.Unloaded do
		if isAntiAfkOn() then
			local interval = Options.MiscAntiAfkInterval and Options.MiscAntiAfkInterval.Value or 240
			interval = math.max(30, math.floor(interval))

			local deadline = os.clock() + interval
			while os.clock() < deadline and isAntiAfkOn() and not Library.Unloaded do
				task.wait(math.clamp(deadline - os.clock(), 0.1, 1))
			end

			if isAntiAfkOn() and not Library.Unloaded then
				performAntiAfkActivity()
			end
		else
			task.wait(0.5)
		end
	end
end)

-- ==========================================
-- Island ESP (World)
-- ==========================================
local ISLAND_ESP_PREFIX = "HexagonIslandESP_"
local islandEspEntries: { [string]: any } = {}

local function isIslandEspOn(): boolean
	return not Library.Unloaded
		and Toggles.WorldIslandEspEnabled ~= nil
		and Toggles.WorldIslandEspEnabled.Value == true
end

local function getIslandEspHeightOffset(): number
	local slider = Options.WorldIslandEspHeight

	if slider and typeof(slider.Value) == "number" then
		return math.max(0, slider.Value)
	end

	return 20
end

local function getIslandCenterCFrame(obj: Instance): CFrame
	if obj:IsA("Model") then
		local ok, cf = pcall(function()
			return obj:GetBoundingBox()
		end)

		if ok and cf then
			return cf
		end

		return obj:GetPivot()
	elseif obj:IsA("PVInstance") then
		return obj:GetPivot()
	end

	-- Folders and other containers: average the positions of the descendants.
	local totalPos = Vector3.zero
	local count = 0

	for _, descendant in ipairs(obj:GetDescendants()) do
		if descendant:IsA("PVInstance") then
			totalPos += descendant:GetPivot().Position
			count += 1
		end
	end

	if count > 0 then
		return CFrame.new(totalPos / count)
	end

	return CFrame.identity
end

local function getSelectedIslandNames(): { [string]: boolean }
	local result = {}
	local dropdown = Options.WorldIslandEspList

	if not dropdown then
		return result
	end

	local selected = dropdown.Value

	if typeof(selected) == "table" then
		for name, active in next, selected do
			if active == true and typeof(name) == "string" then
				result[name] = true
			end
		end
	elseif typeof(selected) == "string" and selected ~= "" then
		result[selected] = true
	end

	return result
end

local function destroyIslandEspEntry(name: string)
	local entry = islandEspEntries[name]

	if not entry then
		return
	end

	islandEspEntries[name] = nil

	if entry.anchor and entry.anchor.Parent then
		entry.anchor:Destroy()
	end
end

local function createIslandEspEntry(name: string, island: Instance)
	local anchor = Instance.new("Part")
	anchor.Name = ISLAND_ESP_PREFIX .. name
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = getIslandCenterCFrame(island)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Parent = workspace

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "IslandWaypointESP"
	billboard.Adornee = anchor
	billboard.Size = UDim2.new(0, 185, 0, 52)
	billboard.StudsOffset = Vector3.new(0, getIslandEspHeightOffset(), 0)
	billboard.AlwaysOnTop = true
	billboard.ResetOnSpawn = false
	billboard.MaxDistance = math.huge
	billboard.Parent = anchor

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(0, 4, 0.6, 0)
	accentBar.Position = UDim2.new(0, 8, 0.2, 0)
	accentBar.BackgroundColor3 = Color3.fromRGB(225, 65, 85)
	accentBar.BorderSizePixel = 0
	accentBar.Parent = frame

	local accentCorner = Instance.new("UICorner")
	accentCorner.CornerRadius = UDim.new(1, 0)
	accentCorner.Parent = accentBar

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "IslandName"
	titleLabel.Size = UDim2.new(1, -24, 0.52, 0)
	titleLabel.Position = UDim2.new(0, 18, 0.06, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = name
	titleLabel.TextColor3 = Color3.fromRGB(245, 245, 250)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 15
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = frame

	local distLabel = Instance.new("TextLabel")
	distLabel.Name = "DistanceText"
	distLabel.Size = UDim2.new(1, -24, 0.38, 0)
	distLabel.Position = UDim2.new(0, 18, 0.54, 0)
	distLabel.BackgroundTransparency = 1
	distLabel.Text = "0 studs"
	distLabel.TextColor3 = Color3.fromRGB(185, 190, 205)
	distLabel.Font = Enum.Font.GothamMedium
	distLabel.TextSize = 12
	distLabel.TextXAlignment = Enum.TextXAlignment.Left
	distLabel.Parent = frame

	islandEspEntries[name] = {
		island = island,
		anchor = anchor,
		billboard = billboard,
		distanceLabel = distLabel,
		lastCenterUpdate = 0,
	}
end

Hooks.refreshIslandEsp = function()
	if not isIslandEspOn() then
		for name in pairs(islandEspEntries) do
			destroyIslandEspEntry(name)
		end

		return
	end

	local folder = workspace:FindFirstChild("Islands")

	if not folder then
		for name in pairs(islandEspEntries) do
			destroyIslandEspEntry(name)
		end

		return
	end

	local selected = getSelectedIslandNames()

	for name in pairs(islandEspEntries) do
		if not selected[name] then
			destroyIslandEspEntry(name)
		end
	end

	for name in pairs(selected) do
		local island = folder:FindFirstChild(name)

		if island and not islandEspEntries[name] then
			createIslandEspEntry(name, island)
		end
	end
end

-- Clean up anchors left behind by a previous execution.
for _, child in ipairs(workspace:GetChildren()) do
	if child.Name:sub(1, #ISLAND_ESP_PREFIX) == ISLAND_ESP_PREFIX then
		child:Destroy()
	end
end

local function syncIslandEspDropdown()
	local folder = workspace:FindFirstChild("Islands")
	local dropdown = Options.WorldIslandEspList

	if not folder or not dropdown then
		return
	end

	local values = {}

	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") or child:IsA("Folder") or child:IsA("BasePart") then
			table.insert(values, child.Name)
		end
	end

	table.sort(values)

	local current = dropdown.Values or {}
	local changed = #current ~= #values

	if not changed then
		for index = 1, #values do
			if current[index] ~= values[index] then
				changed = true
				break
			end
		end
	end

	if changed then
		dropdown:SetValues(values)
	end
    local target = Options.WorldIslandTeleportTarget
    if target and (changed or #target.Values ~= #values) then
        target:SetValues(values)
    end
end

task.spawn(function()
	local folder = workspace:WaitForChild("Islands", 60)

	if not folder then
		notify("Island ESP", "workspace.Islands was not found - ESP will stay empty.", "info")
		return
	end

	syncIslandEspDropdown()

	Library:Connect(folder.ChildAdded, syncIslandEspDropdown)
	Library:Connect(folder.ChildRemoved, syncIslandEspDropdown)

	-- Refresh the list and the entries when islands load slowly.
	while not Library.Unloaded do
		syncIslandEspDropdown()

		if isIslandEspOn() then
			Hooks.refreshIslandEsp()
		end

		task.wait(2)
	end
end)

task.spawn(function()
	while not Library.Unloaded do
		if not isIslandEspOn() then
			task.wait(0.5)
			continue
		end

		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		local heightOffset = getIslandEspHeightOffset()
		local now = os.clock()

		for name, entry in pairs(islandEspEntries) do
			if not entry.island or not entry.island.Parent or not entry.anchor.Parent then
				destroyIslandEspEntry(name)
			else
				if now - entry.lastCenterUpdate >= 1 then
					entry.lastCenterUpdate = now
					entry.anchor.CFrame = getIslandCenterCFrame(entry.island)
				end

				if entry.lastHeight ~= heightOffset then
                    entry.lastHeight = heightOffset
                    entry.billboard.StudsOffset = Vector3.new(0, heightOffset, 0)
                end

				if rootPart then
					local distance = (rootPart.Position - entry.anchor.Position).Magnitude
					local label = string.format("%d studs", math.floor(distance))
                    if entry.distanceLabel.Text ~= label then entry.distanceLabel.Text = label end
				else
					entry.distanceLabel.Text = "---"
				end
			end
		end

		task.wait(0.15)
	end
end)

-- ==========================================
-- Fruit logger (webhook)
-- ==========================================
local fruitCounts: { [string]: number }? = nil
local fruitDropGuard: { [string]: number } = {}

local function isFruitName(name: string): boolean
	local lower = string.lower(tostring(name))

	if not string.find(lower, "fruit", 1, true) then
		return false
	end

	for _, blocked in ipairs({ "chest", "dealer", "shop", "npc", "bowl", "basket", "crate" }) do
		if string.find(lower, blocked, 1, true) then
			return false
		end
	end

	return true
end

local function isFruitTool(instance: Instance): boolean
	return (instance:IsA("Tool") or instance:IsA("Model") or instance:IsA("BasePart"))
		and isFruitName(instance.Name)
end

local function countFruits(): { [string]: number }
	local counts = {}
	local containers = { player:FindFirstChild("Backpack"), player.Character }

	for _, container in ipairs(containers) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("Tool") and isFruitName(child.Name) then
					counts[child.Name] = (counts[child.Name] or 0) + 1
				end
			end
		end
	end

	return counts
end

local function isFruitLoggingOn(): boolean
	return not Library.Unloaded
		and Toggles.MiscWebhookEnabled ~= nil
		and Toggles.MiscWebhookEnabled.Value == true
		and Toggles.MiscWebhookFruits ~= nil
		and Toggles.MiscWebhookFruits.Value == true
end

task.spawn(function()
	while not Library.Unloaded do
		if not isFruitLoggingOn() then
			fruitCounts = nil
			task.wait(1)
			continue
		end

		local counts = countFruits()

		if fruitCounts then
			for name, amount in pairs(counts) do
				local previous = fruitCounts[name] or 0

				if amount > previous then
					Hooks.sendWebhookEvent("fruits", "Fruit obtained", ("**%s** x%d"):format(name, amount - previous))
				end
			end

			for name, previous in pairs(fruitCounts) do
				local amount = counts[name] or 0

				if amount < previous then
					local recentDrop = fruitDropGuard[name]

					if recentDrop and os.clock() - recentDrop <= 3 then
						Hooks.sendWebhookEvent("fruits", "Fruit dropped", ("**%s** x%d removed from inventory and dropped."):format(name, previous - amount))
						fruitDropGuard[name] = nil
					else
						Hooks.sendWebhookEvent("fruits", "Fruit stored/removed", ("**%s** x%d left the inventory; it may have been stored."):format(name, previous - amount))
					end
				end
			end
		end

		fruitCounts = counts
		task.wait(1)
	end
end)

-- Watches fruits that appear on the ground near the player.
Library:Connect(workspace.DescendantAdded, function(instance)
	if not isFruitLoggingOn() or not isFruitTool(instance) then
		return
	end

	task.defer(function()
		if Library.Unloaded or not isFruitLoggingOn() or not instance.Parent then
			return
		end

		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")

		if not rootPart then
			return
		end

		local position = nil

		if instance:IsA("BasePart") then
			position = instance.Position
		elseif instance:IsA("Model") then
			position = instance:GetPivot().Position
		elseif instance:IsA("Tool") then
			local handle = instance:FindFirstChildWhichIsA("BasePart", true)
			position = handle and handle.Position
		end

		if not position then
			return
		end

		local distance = (position - rootPart.Position).Magnitude

		if distance > 1500 then
			return
		end

		fruitDropGuard[instance.Name] = os.clock()

		Hooks.sendWebhookEvent("fruits", "Fruit on the ground", ("**%s** dropped %.0f studs away."):format(instance.Name, distance))
	end)
end)

-- ==========================================
-- Traveling Merchant implementation
-- ==========================================
local skillEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Skill")
local merchantRemote = ReplicatedStorage:WaitForChild("Events"):WaitForChild("TravelingMerchentRemote")
local compassGuider = ReplicatedStorage:WaitForChild("CompassGuider")
local merchantValue = compassGuider:WaitForChild("Traveling Merchant") :: Vector3Value

-- Settings (default values - overwritten by the UI)
local EXTRA_HEIGHT = 240
local UP_SPEED = 45
local MOVE_SPEED = 60
local DOWN_SPEED = 45
local BUY_DELAY = 0.35

-- Constants
local SKILL_DELAY = 2
local ARRIVE_TOLERANCE = 2.5
local CHECK_DELAY = 0.5
local BUY_RANGE = 30 -- horizontal distance needed to open the shop
local SAME_MERCHANT_DISTANCE = 5 -- tolerance to consider it the same merchant
local MAX_MERCHANT_Y = 500 -- never travel to a merchant above this height

-- True while a merchant flight is in progress (going to it or returning).
-- The fishing loop stays completely paused during the whole flight.
local merchantFlying = false
local merchantFlyDeadline = 0

-- Safety net: if a flight hangs, do not keep fishing blocked forever.
local MERCHANT_FLY_SAFETY_TIMEOUT = 300

local function isMerchantFlying(): boolean
	return merchantFlying and os.clock() < merchantFlyDeadline
end

local function syncMerchantSettings()
	if Options.MerchantExtraHeight then
		EXTRA_HEIGHT = Options.MerchantExtraHeight.Value
	end

	if Options.MerchantUpSpeed then
		UP_SPEED = Options.MerchantUpSpeed.Value
	end

	if Options.MerchantMoveSpeed then
		MOVE_SPEED = Options.MerchantMoveSpeed.Value
	end

	if Options.MerchantDownSpeed then
		DOWN_SPEED = Options.MerchantDownSpeed.Value
	end

	if Options.MerchantBuyDelay then
		BUY_DELAY = Options.MerchantBuyDelay.Value
	end
end

-- Returns the selected dropdown items (multi-select), in dropdown order.
local function getSelectedItems(): { string }
	local items = {}
	local dropdown = Options.MerchantTargetItem

	if not dropdown then
		return items
	end

	local selected = dropdown.Value

	if type(selected) == "table" then
		for _, itemName in ipairs(dropdown.Values or {}) do
			if type(itemName) == "string" and selected[itemName] then
				table.insert(items, itemName)
			end
		end

		-- Keep values that are not in the list anymore.
		for itemName, isSelected in next, selected do
			if isSelected and type(itemName) == "string" and not table.find(items, itemName) then
				table.insert(items, itemName)
			end
		end
	elseif type(selected) == "string" and selected ~= "" then
		table.insert(items, selected)
	end

	return items
end

local function isAutoGoOn(): boolean
	return not Library.Unloaded
		and Toggles.MerchantAutoGo ~= nil
		and Toggles.MerchantAutoGo.Value == true
end

local function isAutoBuyOn(): boolean
	return not Library.Unloaded
		and Toggles.MerchantAutoBuy ~= nil
		and Toggles.MerchantAutoBuy.Value == true
end

local function isMerchantModuleOn(): boolean
	return isAutoGoOn() or isAutoBuyOn()
end

local function getMerchantPos(): Vector3?
	if not merchantValue or not merchantValue.Parent then
		return nil
	end

	local value = merchantValue.Value

	if typeof(value) ~= "Vector3" or value == Vector3.zero then
		return nil
	end

	return value
end

local function getPlayerCFrameWithComponents(rootPart: BasePart): CFrame
	local pos = rootPart.Position
	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = rootPart.CFrame:GetComponents()

	return CFrame.new(
		pos.X, pos.Y, pos.Z,
		r00, r01, r02,
		r10, r11, r12,
		r20, r21, r22
	)
end

local function isAlive(character: Model?, humanoid: Humanoid?, rootPart: BasePart?): boolean
	return character ~= nil
		and character.Parent ~= nil
		and rootPart ~= nil
		and rootPart.Parent ~= nil
		and humanoid ~= nil
		and humanoid.Health > 0
end

local function getCharacterParts()
	local character = player.Character

	if not character then
		return nil
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")

	if not isAlive(character, humanoid, rootPart) then
		return nil
	end

	return character, humanoid, rootPart
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function getMerchantGui(): GuiObject?
	local playerGui = player:FindFirstChild("PlayerGui")
	if not playerGui then return nil end

	local compassOuter = playerGui:FindFirstChild("Compass")
	local compassInner = compassOuter and compassOuter:FindFirstChild("Compass")
	local guiders = compassInner and compassInner:FindFirstChild("Guiders")
	local guiItem = guiders and guiders:FindFirstChild("Traveling Merchant")

	if guiItem and guiItem:IsA("GuiObject") then
		return guiItem :: GuiObject
	end

	return nil
end

local function isMerchantGuiVisible(): boolean
	local guiItem = getMerchantGui()

	if not guiItem or not guiItem.Visible then
		return false
	end

	local current: Instance? = guiItem.Parent

	while current and current ~= player:FindFirstChild("PlayerGui") do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		end

		if current:IsA("ScreenGui") and not current.Enabled then
			return false
		end

		current = current.Parent
	end

	return true
end

-- Rotates the camera without changing its distance from the character
local function aimCameraAtVector3(targetPos: Vector3)
	local camera = workspace.CurrentCamera
	if not camera then return end

	local cameraPos = camera.CFrame.Position

	camera.CFrame = CFrame.lookAt(
		cameraPos,
		targetPos
	)
end

local function createBodyVelocity(rootPart: BasePart): BodyVelocity
	local existing = rootPart:FindFirstChildOfClass("BodyVelocity")

	if existing then
		existing:Destroy()
	end

	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
	bv.Velocity = Vector3.zero
	bv.Parent = rootPart

	return bv
end

local function cleanupBodyVelocity(bv: BodyVelocity?, rootPart: BasePart?)
	if bv and bv.Parent then
		bv:Destroy()
	end

	if rootPart and rootPart.Parent then
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.AssemblyAngularVelocity = Vector3.zero
	end
end

-- Keeps track of a root part anchored by us, so we only unanchor what we anchored.
local anchoredRootPart: BasePart? = nil

local function anchorCharacter(rootPart: BasePart?)
	if not rootPart or not rootPart.Parent then
		return
	end

	if not rootPart.Anchored then
		rootPart.Anchored = true
		anchoredRootPart = rootPart
	end
end

local function unanchorCharacter()
	local rootPart = anchoredRootPart
	anchoredRootPart = nil

	if rootPart and rootPart.Parent then
		rootPart.Anchored = false
	end
end

local function startSkillLoop(
	character: Model,
	humanoid: Humanoid,
	rootPart: BasePart,
	flag: { active: boolean },
	keepGoing: () -> boolean,
	useSkyWalk2: boolean?
)
	task.spawn(function()
		while flag.active and keepGoing() and isAlive(character, humanoid, rootPart) do
			local cfPayload = getPlayerCFrameWithComponents(rootPart)
            local useSkyWalk2 = Hooks.isCyborg()

			pcall(function()
				skillEvent:InvokeServer(useSkyWalk2 and "Sky Walk2" or "Sky Walk", {
					char = character,
					cf = useSkyWalk2 and CFrame.new(
        -3691.209716796875, 24.644231796264648, 442.32296752929688,
        0, 1, -0,
        0, -0, -1,
        -1, 0, -0
    ) or cfPayload
				})
			end)

			task.wait(1)
		end
	end)
end

-- Movement to a position
local function flyToPosition(
	character: Model,
	humanoid: Humanoid,
	rootPart: BasePart,
	getGoalPos: () -> Vector3?,
	keepGoing: (() -> boolean)?,
	useSkyWalk2: boolean?,
	travelHeight: number?,
	travelSpeed: number?
): boolean
	syncMerchantSettings()

	-- Fishing is fully disabled for the whole flight. The fishing task watches
	-- isMerchantFlying(), cancels its session and pauses.
	merchantFlying = true
	merchantFlyDeadline = os.clock() + MERCHANT_FLY_SAFETY_TIMEOUT

	-- Release the character before flying (it may be anchored at the merchant).
	unanchorCharacter()

	-- Wait for the fishing task to cancel any active cast. The hook is removed
	-- once Cancel is processed, so wait until it is gone before flying.
	do
		local effects = workspace:FindFirstChild("Effects")
		local idleDeadline = os.clock() + 2

		while os.clock() < idleDeadline do
			local hook = effects and effects:FindFirstChild(player.Name .. "'s hook")

			if not hook then
				break
			end

			RunService.Heartbeat:Wait()
		end
	end

	-- Make sure no fishing rod is left in hand while flying.
	pcall(function()
		humanoid:UnequipTools()
	end)

	local bv = createBodyVelocity(rootPart)
	local skillFlag = { active = true }

	-- keepGoing overrides the Auto Go check (used by Auto Buy Bait), but the
	-- character must stay alive for the flight to continue.
	local function canContinue(): boolean
		local active = isAutoGoOn()

		if keepGoing then
			active = keepGoing()
		end

		return active and isAlive(character, humanoid, rootPart)
	end

	startSkillLoop(character, humanoid, rootPart, skillFlag, canContinue, useSkyWalk2)

	local startY = rootPart.Position.Y
	local targetY = startY + (travelHeight or EXTRA_HEIGHT)

	-- 1. Ascend vertically
	while canContinue() do
		if rootPart.Position.Y >= targetY then
			break
		end

		bv.Velocity = Vector3.new(0, UP_SPEED, 0)
		RunService.Heartbeat:Wait()
	end

	-- 2. Horizontal movement
	while canContinue() do
		local goalPos = getGoalPos()

		if not goalPos then
			break
		end

		local currentPos = rootPart.Position

		local flatDiff = Vector3.new(
			goalPos.X - currentPos.X,
			0,
			goalPos.Z - currentPos.Z
		)

		if flatDiff.Magnitude <= ARRIVE_TOLERANCE then
			break
		end

		local horizDir = flatDiff.Unit

		bv.Velocity = Vector3.new(
			horizDir.X * (travelSpeed or MOVE_SPEED),
			0,
			horizDir.Z * (travelSpeed or MOVE_SPEED)
		)

		RunService.Heartbeat:Wait()
	end

	-- 3. Adjust final position
	while canContinue() do
		local goalPos = getGoalPos()

		if not goalPos then
			break
		end

		local currentPos = rootPart.Position

		local dx = goalPos.X - currentPos.X
		local dy = goalPos.Y - currentPos.Y
		local dz = goalPos.Z - currentPos.Z

		if Vector3.new(dx, dy, dz).Magnitude <= ARRIVE_TOLERANCE then
			break
		end

		local vx = math.clamp(dx * 5, -(travelSpeed or MOVE_SPEED), (travelSpeed or MOVE_SPEED))
		local vz = math.clamp(dz * 5, -(travelSpeed or MOVE_SPEED), (travelSpeed or MOVE_SPEED))

		local vy = 0

		if math.abs(dy) > 0.25 then
			vy = math.sign(dy) * math.min(DOWN_SPEED, math.abs(dy) * 8)
		end

		bv.Velocity = Vector3.new(vx, vy, vz)

		RunService.Heartbeat:Wait()
	end

	skillFlag.active = false
	cleanupBodyVelocity(bv, rootPart)

	merchantFlying = false

	return isAlive(character, humanoid, rootPart)
end

-- Island teleport: reuse the Merchant flight without requiring Auto Go.
do
    local busy, active = false, false
    local function conflictingFeature()
        for _, id in ipairs({"MerchantAutoGo", "MerchantAutoBuy", "AutoFish",
            "AutoFishAutoBuy", "AutoFishAutoSell", "AutoFishAutoCraft",
            "SeaBeastEnabled", "KrakenEnabled", "CFrameSpeedEnabled"}) do
            if Toggles[id] and Toggles[id].Value then return true end
        end
        return false
    end
    Hooks.stopIslandTeleport = function()
        active = false
    end
    Library:OnUnload(Hooks.stopIslandTeleport)
    Hooks.teleportIsland = function()
        if Library.Unloaded or busy then return end
        if merchantFlying or conflictingFeature() then
            notify("Teleport", "Disable other movement and automation features first.", "info")
            return
        end
        local name = Options.WorldIslandTeleportTarget.Value
        local folder = workspace:FindFirstChild("Islands")
        local island = folder and type(name) == "string" and folder:FindFirstChild(name)
        local character, humanoid, rootPart = getCharacterParts()
        if not island or not rootPart then
            notify("Teleport", "Select a loaded island and wait for your character.", "info")
            return
        end
        local islandCFrame = island:GetAttribute("islandCFrame")
        if typeof(islandCFrame) ~= "CFrame" then
            notify("Teleport", "Selected island has no valid islandCFrame attribute.", "info")
            return
        end
        local goal = islandCFrame.Position
        local statsFolder = ReplicatedStorage:FindFirstChild("Stats" .. player.Name)
        local stats = statsFolder and statsFolder:FindFirstChild("Stats")
        local style = stats and stats:FindFirstChild("FightingStyle")
        local useSkyWalk2 = style ~= nil and style.Value == "Cyborg"
        busy, active = true, true
        local deadline = os.clock() + 300
        notify("Teleport", "Traveling to " .. name .. ".", "navigation")
        task.spawn(function()
            local ok, err = pcall(function()
                flyToPosition(character, humanoid, rootPart, function()
                    return goal
                end, function()
                    return active and not Library.Unloaded and not conflictingFeature()
                        and island.Parent == folder and os.clock() < deadline
                        and player.Character == character
                end, useSkyWalk2, Options.WorldTeleportHeight.Value, Options.WorldTeleportSpeed.Value)
            end)
            local arrived = ok and active and isAlive(character, humanoid, rootPart)
                and (rootPart.Position - goal).Magnitude <= ARRIVE_TOLERANCE
            active, busy = false, false
            if not ok then
                merchantFlying = false
                cleanupBodyVelocity(rootPart:FindFirstChildOfClass("BodyVelocity"), rootPart)
                warn("[Island Teleport]", err)
            end
            if not Library.Unloaded then
                notify("Teleport", arrived and ("Arrived at " .. name .. ".") or "Travel stopped or destination not reached.", arrived and "check" or "info")
            end
        end)
    end
end

local function openMerchantShop(): Instance?
	pcall(function()
		merchantRemote:InvokeServer("OpenShop")
	end)

	local playerGui = player:WaitForChild("PlayerGui")
	local deadline = os.clock() + 5

	while os.clock() < deadline do
		local shopGui = playerGui:FindFirstChild("MerchentShop")

		if shopGui
			and shopGui:GetAttribute("Seed")
			and shopGui:GetAttribute("SessionKey") then

			return shopGui
		end

		task.wait(0.1)
	end

	return playerGui:FindFirstChild("MerchentShop")
end

local function closeMerchantShop(shopGui: Instance?, seed: any, sessionKey: any)
	pcall(function()
		merchantRemote:InvokeServer("Close", seed, sessionKey)
	end)

	if shopGui and shopGui.Parent then
		shopGui:Destroy()
	end
end

-- Buy every selected item until its stock runs out
local function buySelectedItems(
	items: { string },
	character: Model,
	humanoid: Humanoid,
	rootPart: BasePart,
	shopGuiOverride: Instance?
)
	syncMerchantSettings()

	local shopGui: Instance? = shopGuiOverride or openMerchantShop()

	if not shopGui then
		warn("Could not open MerchentShop.")
		notify("Auto Buy", "Could not open the merchant shop.", "x")
		return
	end

	local seed = shopGui:GetAttribute("Seed")
	local sessionKey = shopGui:GetAttribute("SessionKey")
	local pricesAttr = shopGui:GetAttribute("Prices")
	local prices: { [string]: any } = {}

	if pricesAttr then
		local okDecode, decoded = pcall(function()
			return HttpService:JSONDecode(pricesAttr)
		end)

		if not okDecode or type(decoded) ~= "table" then
			warn("Failed to decode Prices.")
			notify("Auto Buy", "Failed to read the shop prices.", "x")
			closeMerchantShop(shopGui, seed, sessionKey)
			return
		end

		prices = decoded
	else
		-- The Snail Phone shop may not expose Prices. Buy the selected items
		-- anyway and let the server return values drive the stock.
		for _, itemName in ipairs(items) do
			prices[itemName] = {}
		end
	end

	local results = {}
	local totalBought = 0

	for _, itemName in ipairs(items) do
		if not isAutoBuyOn() or not isAlive(character, humanoid, rootPart) then
			break
		end

		local itemData = prices[itemName]

		if not itemData then
			warn("Item not found:", itemName)
			notify("Auto Buy", ("Item not found: %s"):format(itemName), "search")
			table.insert(results, ("%s: not found"):format(itemName))
			continue
		end

		local remainingStock: number? = tonumber(itemData.remaining)

		if remainingStock ~= nil and remainingStock <= 0 then
			warn("Item out of stock:", itemName)
			notify("Auto Buy", ("%s is out of stock."):format(itemName), "package")
			table.insert(results, ("%s: out of stock"):format(itemName))
			continue
		end

		local stockText = remainingStock ~= nil
			and ("%d left in stock"):format(math.floor(remainingStock))
			or "unknown stock"

		notify("Auto Buy", ("Buying %s (%s)..."):format(itemName, stockText), "shopping-cart")

		local bought = 0

		while isAutoBuyOn() and isAlive(character, humanoid, rootPart) do
			if remainingStock ~= nil and remainingStock <= 0 then
				print("Stock depleted:", itemName)
				break
			end

			local ok, result1, result2 = pcall(function()
				return merchantRemote:InvokeServer(itemName, seed, sessionKey)
			end)

			if not ok then
				warn("Purchase error:", result1)
				notify("Auto Buy", ("Purchase error (%s): %s"):format(itemName, tostring(result1)), "x")
				break
			end

			if result1 == true then
				bought = bought + 1
				totalBought = totalBought + 1

				if typeof(result2) == "number" then
					remainingStock = result2

					print(("Bought %s | stock left: %d"):format(
						itemName,
						math.floor(remainingStock)
					))

					if remainingStock <= 0 then
						break
					end
				else
					if remainingStock ~= nil then
						remainingStock = math.max(0, remainingStock - 1)

						if remainingStock <= 0 then
							break
						end
					else
						break
					end
				end
			else
				warn("Purchase stopped:", result2 or result1)
				notify("Auto Buy", ("Purchase stopped (%s): %s"):format(itemName, tostring(result2 or result1)), "x")
				break
			end

			task.wait(BUY_DELAY)
		end

		table.insert(results, ("%s: %d"):format(itemName, bought))
	end

	closeMerchantShop(shopGui, seed, sessionKey)

	if #results > 0 then
		local summary = table.concat(results, " | ")

		if totalBought > 0 then
			notify("Auto Buy", ("Done - bought %d item(s) (%s)."):format(totalBought, summary), "check")

			Hooks.sendWebhookEvent("merchant", "Merchant purchase", ("Bought **%d** item(s): %s"):format(totalBought, summary))
		else
			notify("Auto Buy", ("Nothing bought (%s)."):format(summary), "info")
		end
	end
end

-- ==========================================
-- Merchant camera aim: always on while any
-- merchant function is enabled (no toggle)
-- ==========================================
task.spawn(function()
	while not Library.Unloaded do
		if isMerchantModuleOn() then
			local merchantPos = getMerchantPos()

			if merchantPos then
				aimCameraAtVector3(merchantPos)
			end
		end

		RunService.RenderStepped:Wait()
	end
end)

-- ==========================================
-- Main loop (Auto Go + Auto Buy)
-- ==========================================
task.spawn(function()
	local handledPos: Vector3? = nil -- merchant from this spawn already handled
	local originPos: Vector3? = nil -- position we were at before traveling
	local traveled = false -- whether Auto Go already moved us to the merchant
	local farNotified = false -- avoid spamming the "too far" notification
	local noItemsNotified = false -- avoid spamming the "no item selected" notification
	local highNotified = false -- avoid spamming the "merchant too high" notification

	-- ==========================================
	-- Snail Phone method (no flying)
	--
	-- The Traveling Merchant Snail Phone is a tool that opens the merchant
	-- shop remotely. Equipping and activating it makes the server spawn the
	-- MerchentShop GUI; we then buy from that GUI and close it.
	-- ==========================================
	local SNAIL_PHONE_TOOL = "Traveling Merchant Snail Phone"
	local SNAIL_RETRY_DELAY = 4

	local snailHandledSpawn = false
	local snailHandledPos: Vector3? = nil
	local snailNoToolNotified = false
	local snailNoBuyNotified = false
	local snailNoItemsNotified = false
	local snailOpenFailNotified = false
	local lastSnailAttempt = 0

	local function getSnailPhone(): Tool?
		local character = player.Character
		local backpack = player:FindFirstChild("Backpack")
		local tool = character and character:FindFirstChild(SNAIL_PHONE_TOOL)

		if tool and tool:IsA("Tool") then
			return tool
		end

		tool = backpack and backpack:FindFirstChild(SNAIL_PHONE_TOOL)

		if tool and tool:IsA("Tool") then
			return tool
		end

		return nil
	end

	-- Waits for the fishing task to cancel a Caught hook (it watches
	-- isMerchantFlying()). Prevents equipping the phone mid-cast.
	local function waitForFishingIdle(timeout: number)
		local effects = workspace:FindFirstChild("Effects")
		local deadline = os.clock() + timeout

		while os.clock() < deadline do
			local hook = effects and effects:FindFirstChild(player.Name .. "'s hook")

			if not hook then
				return
			end

			RunService.Heartbeat:Wait()
		end
	end

	local function buyWithSnailPhone(
		phone: Tool,
		items: { string },
		character: Model,
		humanoid: Humanoid,
		rootPart: BasePart
	): boolean
		local backpack = player:FindFirstChild("Backpack")
		local originalParent = phone.Parent

		-- Pause fishing while the phone is equipped, using the same flag the
		-- fishing task watches.
		merchantFlying = true
		merchantFlyDeadline = os.clock() + MERCHANT_FLY_SAFETY_TIMEOUT

		-- Wait for the fishing task to cancel any active cast, then take the rod
		-- out of hand before equipping the snail phone.
		waitForFishingIdle(2)

		pcall(function()
			humanoid:UnequipTools()
		end)

		local okEquip = pcall(function()
			phone.Parent = character
		end)

		if not okEquip then
			merchantFlying = false
			return false
		end

		task.wait(0.2)

		local okActivate = pcall(function()
			phone:Activate()
		end)

		if not okActivate then
			phone.Parent = backpack or originalParent
			merchantFlying = false
			return false
		end

		local playerGui = player:FindFirstChild("PlayerGui")
		local shopGui: Instance? = nil
		local deadline = os.clock() + 10

		while os.clock() < deadline and playerGui do
			local gui = playerGui:FindFirstChild("MerchentShop")

			if gui
				and gui:GetAttribute("Seed")
				and gui:GetAttribute("SessionKey") then
				shopGui = gui
				break
			end

			task.wait(0.1)
		end

		local bought = false

		if shopGui then
			buySelectedItems(items, character, humanoid, rootPart, shopGui)
			bought = true
		end

		pcall(function()
			phone.Parent = backpack or originalParent
		end)

		merchantFlying = false

		return bought
	end

	while not Library.Unloaded do
		-- If Auto Go is off, never keep the character anchored.
		if not isAutoGoOn() then
			unanchorCharacter()
		end

		if not isMerchantModuleOn() then
			handledPos = nil
			originPos = nil
			traveled = false
			farNotified = false
			noItemsNotified = false
			highNotified = false
			task.wait(CHECK_DELAY)
			continue
		end

		syncMerchantSettings()

		local character, humanoid, rootPart = getCharacterParts()

		-- Dead/respawning: clear the state so we do not fly back to an old spot.
		if not character or not humanoid or not rootPart then
			unanchorCharacter()
			handledPos = nil
			originPos = nil
			traveled = false
			farNotified = false
			noItemsNotified = false
			highNotified = false
			task.wait(CHECK_DELAY)
			continue
		end

		local merchantMethod = Options.MerchantMethod and Options.MerchantMethod.Value or "Travel"

		-- Snail Phone: buy without flying. The phone is equipped and activated
		-- to open the shop GUI, then the selected items are bought and it is
		-- returned to the backpack.
		if merchantMethod == "Snail Phone" then
			if not isAutoBuyOn() then
				if not snailNoBuyNotified then
					snailNoBuyNotified = true
					notify("Auto Buy", "Snail Phone method needs Auto Buy enabled.", "info")
				end

				task.wait(CHECK_DELAY)
				continue
			end

			snailNoBuyNotified = false

			local phone = getSnailPhone()

			if not phone then
				if not snailNoToolNotified then
					snailNoToolNotified = true
					notify("Auto Buy", "Traveling Merchant Snail Phone not found in your inventory.", "search")
				end

				task.wait(CHECK_DELAY)
				continue
			end

			snailNoToolNotified = false

			-- The shop may already be open (opened by the user with the phone).
			-- In that case buy straight from it instead of activating again.
			local playerGui = player:FindFirstChild("PlayerGui")
			local openShop = playerGui and playerGui:FindFirstChild("MerchentShop")

			local openShopReady = openShop ~= nil
				and openShop:GetAttribute("Seed") ~= nil
				and openShop:GetAttribute("SessionKey") ~= nil

			-- Availability is not gated on the ToolTip (it is often stale).
			-- An existing shop GUI, the compass position or the visible compass
			-- marker all mean the merchant is reachable right now.
			local merchantPos = getMerchantPos()

			if not openShop and not merchantPos and not isMerchantGuiVisible() then
				snailHandledSpawn = false
				snailHandledPos = nil
				snailOpenFailNotified = false
				task.wait(CHECK_DELAY)
				continue
			end

			-- A different spawn: allow buying again.
			if snailHandledSpawn and merchantPos and snailHandledPos
				and (merchantPos - snailHandledPos).Magnitude > SAME_MERCHANT_DISTANCE then
				snailHandledSpawn = false
			end

			if not snailHandledSpawn and os.clock() - lastSnailAttempt >= SNAIL_RETRY_DELAY then
				local items = getSelectedItems()

				if #items == 0 then
					if not snailNoItemsNotified then
						snailNoItemsNotified = true
						notify("Auto Buy", "No target item selected in the dropdown.", "info")
					end
				else
					snailNoItemsNotified = false
					lastSnailAttempt = os.clock()

					if openShopReady then
						-- Already open: buy directly, then close it.
						merchantFlying = true
						merchantFlyDeadline = os.clock() + MERCHANT_FLY_SAFETY_TIMEOUT

						buySelectedItems(items, character, humanoid, rootPart, openShop)

						-- Put the phone back in the backpack if it was in hand.
						if phone.Parent == character then
							local backpack = player:FindFirstChild("Backpack")

							if backpack then
								pcall(function()
									phone.Parent = backpack
								end)
							end
						end

						merchantFlying = false
						snailHandledSpawn = true
						snailHandledPos = merchantPos
						snailOpenFailNotified = false
					else
						local okBuy, bought = pcall(buyWithSnailPhone, phone, items, character, humanoid, rootPart)

						-- Safety net: never leave fishing paused if the phone flow errored.
						merchantFlying = false

						if phone.Parent == character then
							local backpack = player:FindFirstChild("Backpack")

							if backpack then
								pcall(function()
									phone.Parent = backpack
								end)
							end
						end

						if okBuy and bought then
							snailHandledSpawn = true
							snailHandledPos = merchantPos
							snailOpenFailNotified = false
						elseif not snailOpenFailNotified then
							snailOpenFailNotified = true
							notify("Auto Buy", "Snail Phone could not open the shop - retrying.", "x")
						end
					end
				end
			end

			task.wait(CHECK_DELAY)
			continue
		end

		local merchantPos = getMerchantPos()

		-- No merchant: release the character and, if Auto Go had moved us to it,
		-- fly back to the origin.
		if not merchantPos then
			unanchorCharacter()

			if isAutoGoOn()
				and traveled
				and originPos
				and flatDistance(originPos, rootPart.Position) > ARRIVE_TOLERANCE then

				notify("Auto Go", "Merchant is gone - returning to your start position.", "map-pin")

				flyToPosition(character, humanoid, rootPart, function()
					return originPos
				end)
			end

			handledPos = nil
			originPos = nil
			traveled = false
			farNotified = false
			noItemsNotified = false
			highNotified = false
			task.wait(CHECK_DELAY)
			continue
		end

		local sameMerchant = handledPos ~= nil
			and (merchantPos - handledPos).Magnitude <= SAME_MERCHANT_DISTANCE

		local distToMerchant = flatDistance(merchantPos, rootPart.Position)

		if distToMerchant <= BUY_RANGE then
			farNotified = false
		end

		-- Merchant above the height limit: never travel to it nor buy from it.
		if merchantPos.Y > MAX_MERCHANT_Y then
			if not highNotified then
				highNotified = true
				notify("Auto Go", ("Merchant is above Y %d - ignoring it."):format(MAX_MERCHANT_Y), "info")
			end

			task.wait(CHECK_DELAY)
			continue
		end

		highNotified = false

		-- 1. Auto Go To Merchant: detect and fly to the merchant.
		if isAutoGoOn() and not sameMerchant and distToMerchant > ARRIVE_TOLERANCE then
			-- The camera loop keeps the merchant in view, so the compass
			-- marker is visible whenever the merchant really exists.
			if isMerchantGuiVisible() then
				if not originPos then
					originPos = rootPart.Position
				end

				if not traveled then
					traveled = true
					notify("Auto Go", "Merchant detected - flying to it.", "navigation")
					Hooks.sendWebhookEvent("merchant", "Merchant detected", ("Flying to the merchant at `%s`."):format(tostring(merchantPos)))
				end

				flyToPosition(character, humanoid, rootPart, getMerchantPos)

				character, humanoid, rootPart = getCharacterParts()

				if not character or not humanoid or not rootPart then
					task.wait(CHECK_DELAY)
					continue
				end

				merchantPos = getMerchantPos()

				if not merchantPos then
					task.wait(CHECK_DELAY)
					continue
				end

				distToMerchant = flatDistance(merchantPos, rootPart.Position)
			end
		end

		-- 2. Auto Buy: buy every selected item, then release the character.
		if isAutoBuyOn() and not sameMerchant and distToMerchant <= BUY_RANGE then
			if isMerchantGuiVisible() then
				local items = getSelectedItems()

				if #items == 0 then
					if not noItemsNotified then
						noItemsNotified = true
						notify("Auto Buy", "No target item selected in the dropdown.", "info")
					end
				else
					noItemsNotified = false

					-- Keep fishing fully disabled while we land, buy and return.
					merchantFlying = true
					merchantFlyDeadline = os.clock() + MERCHANT_FLY_SAFETY_TIMEOUT

					-- Give the character a moment to land, then anchor while buying.
					for _ = 1, 20 do
						if humanoid.FloorMaterial ~= Enum.Material.Air then
							break
						end

						RunService.Heartbeat:Wait()
					end

					if humanoid.FloorMaterial ~= Enum.Material.Air then
						anchorCharacter(rootPart)
					end

					buySelectedItems(items, character, humanoid, rootPart)

					unanchorCharacter()
					handledPos = merchantPos

					-- Finished buying: go back to where we came from.
					if isAutoGoOn() and traveled and originPos then
						if flatDistance(originPos, rootPart.Position) > ARRIVE_TOLERANCE then
							notify("Auto Go", "Done buying - returning to your start position.", "map-pin")

							character, humanoid, rootPart = getCharacterParts()

							if character and humanoid and rootPart then
								flyToPosition(character, humanoid, rootPart, function()
									return originPos
								end)
							end
						end

						traveled = false
						originPos = nil
					end

					-- Trip is over: let fishing resume.
					merchantFlying = false
				end
			end
		elseif isAutoBuyOn() and not isAutoGoOn() and distToMerchant > BUY_RANGE and not farNotified then
			farNotified = true
			notify("Auto Buy", "Too far from the merchant - move closer or enable Auto Go To Merchant.", "info")
		end

		task.wait(CHECK_DELAY)
	end
end)

-- ==========================================
-- Auto Fishing implementation
--
-- Two methods are available:
--   * Blatant: talks to ReplicatedStorage.Fishing.Remotes.Action directly
--     (Throw -> Landed -> Reel -> HookReturning -> Cancel). No UI and no
--     mouse aim; the hook is placed on the water automatically.
--   * UI: drives the game's fishing client like a player would: equips the
--     rod, picks a bait, casts and plays the minigame.
-- ==========================================
local function isAutoFishOn(): boolean
	return not Library.Unloaded
		and Toggles.AutoFish ~= nil
		and Toggles.AutoFish.Value == true
end

local function isAutoBuyBaitOn(): boolean
	return not Library.Unloaded
		and Toggles.AutoFishAutoBuy ~= nil
		and Toggles.AutoFishAutoBuy.Value == true
end

local function isAutoSellOn(): boolean
	return not Library.Unloaded
		and Toggles.AutoFishAutoSell ~= nil
		and Toggles.AutoFishAutoSell.Value == true
end

local function isAutoCreaftOn(): boolean
	return not Library.Unloaded
		and Toggles.AutoFishAutoCraft ~= nil
		and Toggles.AutoFishAutoCraft.Value == true
end

local function getPlayerGui(): Instance?
	return player:FindFirstChild("PlayerGui")
end

-- The minigame UI is cloned into PlayerGui while a fish is on the line.
local function getMinigameGui(): Instance?
	local playerGui = getPlayerGui()
	if not playerGui then
		return nil
	end

	local gui = playerGui:FindFirstChild("FishingUIBill")

	if gui and gui:FindFirstChild("Frame") then
		return gui
	end

	return nil
end

-- The bait list only exists in PlayerGui while the rod is equipped.
local function getBaitList(): Instance?
	local playerGui = getPlayerGui()
	if not playerGui then
		return nil
	end

	local baitGui = playerGui:FindFirstChild("FishingBaitGui")
	if not baitGui then
		return nil
	end

	local main = baitGui:FindFirstChild("Main")
	local list = main and main:FindFirstChild("List")

	return list
end

local function isFishingTool(instance: Instance): boolean
	if not instance:IsA("Tool") then
		return false
	end

	if instance:GetAttribute("Acceleration") ~= nil then
		return true
	end

	return instance:FindFirstChild("BobbleSpawn", true) ~= nil
end

-- Equips the fishing rod (from the character or the backpack).
local function ensureFishingTool(humanoid: Humanoid): Tool?
	local character = humanoid.Parent
	if not character then
		return nil
	end

	for _, child in ipairs(character:GetChildren()) do
		if isFishingTool(child) then
			return child
		end
	end

	local backpack = player:FindFirstChild("Backpack")

	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if isFishingTool(child) then
				pcall(function()
					humanoid:EquipTool(child)
				end)

				task.wait(0.3)

				if child.Parent == character then
					return child
				end
			end
		end
	end

	return nil
end

-- Clicks a GUI button. The bait list is handled by the game's own LocalScript,
-- so the click has to go through the executor's signal helpers.
local function executorClickButton(button: GuiButton): boolean
	local sharedGlobals = nil

	if typeof(getgenv) == "function" then
		local ok, env = pcall(getgenv)
		if ok then
			sharedGlobals = env
		end
	end

	local fireSignal = nil

	if typeof(firesignal) == "function" then
		fireSignal = firesignal
	elseif sharedGlobals and typeof(sharedGlobals.firesignal) == "function" then
		fireSignal = sharedGlobals.firesignal
	end

	if fireSignal then
		if pcall(fireSignal, button.MouseButton1Click) then
			return true
		end
	end

	local getConnections = nil

	if typeof(getconnections) == "function" then
		getConnections = getconnections
	elseif sharedGlobals and typeof(sharedGlobals.getconnections) == "function" then
		getConnections = sharedGlobals.getconnections
	end

	if getConnections then
		local ok, connections = pcall(getConnections, button.MouseButton1Click)

		if ok and type(connections) == "table" and #connections > 0 then
			for _, connection in ipairs(connections) do
				pcall(function()
					connection:Fire()
				end)
			end

			return true
		end
	end

	-- Last resort: some executors can move/click the real mouse.
	if typeof(mousemoveabs) == "function" and typeof(mouse1click) == "function" then
		local position = button.AbsolutePosition
		local size = button.AbsoluteSize

		pcall(mousemoveabs, position.X + size.X * 0.5, position.Y + size.Y * 0.5)
		task.wait(0.05)
		pcall(mouse1click)

		return true
	end

	return false
end

local function getBaitCount(button: Instance): number
	local label = button:FindFirstChild("ItemCount")

	if label and label:IsA("TextLabel") then
		local amount = tonumber((label.Text or ""):match("%d+"))
		return amount or 0
	end

	return 0
end

local function isBaitSelected(button: Instance): boolean
	local marker = button:FindFirstChild("backGroundSelect")

	return marker ~= nil and marker:IsA("GuiObject") and marker.Visible
end

-- Fixed choices preserve priority even when stock disappears.
local function ensureBaitSelected(list: Instance): boolean
    for _, name in ipairs(Hooks.baitPriority) do
        local child = list:FindFirstChild(name)
        if child and child:IsA("GuiButton") and getBaitCount(child) > 0 then
            return isBaitSelected(child) or executorClickButton(child)
        end
    end
    return false
end

-- Returns how many of the currently selected bait the player still has.
local function getSelectedBaitCount(list: Instance): number?
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("GuiButton") and isBaitSelected(child) then
			return getBaitCount(child)
		end
	end

	return nil
end

-- Waits until the rod starts charging (the game forces WalkSpeed to 4).
local function waitForCharge(humanoid: Humanoid, timeout: number): boolean
	local deadline = os.clock() + timeout

	while os.clock() < deadline do
		if humanoid.Health <= 0 then
			return false
		end

		if math.abs(humanoid.WalkSpeed - 4) < 0.01 then
			return true
		end

		task.wait(0.05)
	end

	return false
end

-- Keeps the minigame bar on the target until the UI closes.
-- Holding the click moves the bar down, releasing moves it up.
local function runMinigame(tool: Tool, gui: Instance)
	local frame = gui:FindFirstChild("Frame")
	local bar = frame and frame:FindFirstChild("Player")
	local goal = frame and frame:FindFirstChild("Goal")

	if not bar or not bar:IsA("GuiObject") or not goal or not goal:IsA("GuiObject") then
		return
	end

	local pressing = false

	-- The cast left the tool in the "activated" state, so release it first to
	-- make sure the next Activate() really fires Tool.Activated.
	pcall(function()
		tool:Deactivate()
	end)

	local function setPress(state: boolean)
		if state == pressing then
			return
		end

		pressing = state

		pcall(function()
			if state then
				tool:Activate()
			else
				tool:Deactivate()
			end
		end)
	end

	while not Library.Unloaded and isAutoFishOn() and not isMerchantFlying() and gui.Parent ~= nil do
		local character = player.Character

		if not character or tool.Parent ~= character then
			break
		end

		local difference = goal.Position.Y.Scale - bar.Position.Y.Scale

		setPress(difference < -0.01)

		RunService.RenderStepped:Wait()
	end

	setPress(false)
end

-- ==========================================
-- Auto Buy Bait (restock at the bait shop)
-- ==========================================
local BAIT_SHOP_POSITION = Vector3.new(-1343, 4, -4985)
local BAIT_SHOP_POSITION_2 = Vector3.new(-3657, 18, 301)
local BAIT_CRAFT_POSITION = Vector3.new(-1377, 4, -5060)
local BAIT_PIER_POSITION = Vector3.new(-1328, 4, -4966)
local BAIT_LOW_STOCK = 100 -- fallback when the "Buy At" slider is missing
local BAIT_TRAVEL_TIMEOUT = 20 -- seconds to reach each point
local RESTOCK_COOLDOWN = 15 -- seconds between restock attempts

-- Restock threshold chosen in the UI ("Buy At" slider).
local function isMegalodonEnabled(): boolean
	return Toggles.MegalodonEnabled ~= nil and Toggles.MegalodonEnabled.Value == true
end

local function getBuyAtThreshold(): number
	local slider = Options.AutoFishAutoBuyAt

	if slider then
		return math.max(1, math.floor(slider.Value))
	end

	return BAIT_LOW_STOCK
end

-- Walks to a position with Humanoid:MoveTo and stops when it gets there.
-- keepGoing is optional: when it returns false, the walk is aborted.
local function walkToPosition(
	humanoid: Humanoid,
	rootPart: BasePart,
	goal: Vector3,
	timeout: number,
	keepGoing: (() -> boolean)?
): boolean
	local function stop()
		pcall(function()
			humanoid:MoveTo(rootPart.Position)
		end)
	end

	local deadline = os.clock() + timeout
	local bestDistance = flatDistance(goal, rootPart.Position)
	local lastProgress = os.clock()

	humanoid:MoveTo(goal)

	while os.clock() < deadline do
		if Library.Unloaded or not isAutoFishOn() or isMerchantFlying() then
			stop()
			return false
		end

		if keepGoing and not keepGoing() then
			stop()
			return false
		end

		if not rootPart.Parent or humanoid.Health <= 0 then
			return false
		end

		local distance = flatDistance(goal, rootPart.Position)

		if distance <= ARRIVE_TOLERANCE then
			stop()
			return true
		end

		if distance < bestDistance - 0.5 then
			bestDistance = distance
			lastProgress = os.clock()
		elseif os.clock() - lastProgress >= 2.5 then
			-- Stuck on something small: hop once and keep going.
			if humanoid.FloorMaterial ~= Enum.Material.Air then
				humanoid.Jump = true
			end

			bestDistance = distance
			lastProgress = os.clock()
		end

		humanoid:MoveTo(goal)
		task.wait(0.1)
	end

	stop()
	return false
end

-- Normalizes a bait name so different spellings still match: lowercase,
-- letters/digits only, and "Fish Bait" folded into "Bait" (so that
-- "Common Fish Bait" and "Common Bait" end up with the same key).
local function normalizeBaitName(value: string): string
	local key = string.lower(tostring(value))
	key = string.gsub(key, "[^%a%d]", "")
	key = string.gsub(key, "fishbait", "bait")
	return key
end

-- Every name a buyable entry may use for the bait: its own name, likely
-- attributes and any StringValue that holds the displayed item name.
local function getBuyableNames(item: Instance): { string }
	local names = { item.Name }

	for _, attribute in ipairs({ "Name", "ItemName", "Item", "Bait", "BaitName", "DisplayName" }) do
		local value = item:GetAttribute(attribute)

		if type(value) == "string" and value ~= "" then
			table.insert(names, value)
		end
	end

	for _, descendant in ipairs(item:GetDescendants()) do
		if descendant:IsA("StringValue") and descendant.Value ~= "" then
			table.insert(names, descendant.Value)
		elseif descendant:IsA("ProximityPrompt") and descendant.ObjectText ~= "" then
			table.insert(names, descendant.ObjectText)
		end
	end

	return names
end

-- Scores how well a buyable entry matches the bait (0 = no match).
local function baitNameScore(names: { string }, baitKey: string): number
	local baitBase = string.gsub(baitKey, "bait$", "")
	local best = 0

	for _, name in ipairs(names) do
		local key = normalizeBaitName(name)

		if key ~= "" and key == baitKey then
			best = math.max(best, 2)
		elseif baitBase ~= "" and key == baitBase then
			best = math.max(best, 1)
		end
	end

	return best
end

-- Index of workspace.BuyableItems that the shop uses. The game expects the
-- child instance itself, so the purchase is done exactly like:
--   workspace.BuyableItems:GetChildren()[index]
local DEFAULT_BAIT_ITEM_INDEX = 32

local function getBaitItemIndex(): number
	local slider = Options.AutoFishAutoBuyItemIndex

	if slider then
		return math.max(1, math.floor(slider.Value))
	end

	return DEFAULT_BAIT_ITEM_INDEX
end

-- Returns the BuyableItems child instance used for the purchase. The shop
-- remote needs the instance itself (not the name), so this mirrors
-- workspace.BuyableItems:GetChildren()[index]. Name matching is only a
-- fallback for when that index does not exist.
-- Cache de baitKey -> index. Invalidado quando o item naquele índice deixa de
-- casar com o nome (o shop reordena / o jogo recria o folder).
local baitIndexCache: { [string]: number } = {}

-- Descobre o índice em workspace.BuyableItems a partir do nome da bait.
-- O remote do shop espera a instância, então o fluxo é:
--   workspace.BuyableItems:GetChildren()[index]
-- Resolve a instância da bait em workspace.BuyableItems. O caminho normal é o
-- lookup direto pelo nome (equivalente a workspace.BuyableItems["Common Fish Bait"]);
-- a busca fuzzy só cobre grafias diferentes, e o índice do slider é o último recurso.

-- Descobre o índice numérico da bait em workspace.BuyableItems. O shop espera a
-- instância posicional, então o fluxo final é:
--   workspace.BuyableItems:GetChildren()[index]
-- A busca usa o nome da bait: match exato primeiro, depois grafias parecidas.
local function findBaitItemIndex(baitName: string): number?
    local buyableItems = workspace:FindFirstChild("BuyableItems")

    if not buyableItems then
        return nil
    end

    local baitKey = normalizeBaitName(baitName)

    if baitKey == "" then
        return nil
    end

    local children = buyableItems:GetChildren()
    local bestIndex = nil
    local bestScore = 0

    for index, item in ipairs(children) do
        -- Valida ShopPart.ProximityPrompt diretamente
        local shopPart = item:FindFirstChild("ShopPart")
        local prompt = shopPart and shopPart:FindFirstChild("ProximityPrompt")

        if prompt and prompt:IsA("ProximityPrompt") then
            local names = getBuyableNames(item)

            if item.Name == baitName then
                return index
            end

            local score = baitNameScore(names, baitKey)

            if score > bestScore then
                bestScore = score
                bestIndex = index
            end
        end
    end

    return bestIndex
end

local function findBuyableBait(baitName: string): Instance?
    local index = findBaitItemIndex(baitName)

    if not index then
        return nil
    end

    return workspace.BuyableItems:GetChildren()[index]
end

local function buyBaits(baitName: string, quantity: number): boolean
    if baitName ~= "Common Fish Bait" then return false end
    local events = ReplicatedStorage:FindFirstChild("Events")
    local shopEvent = events and events:FindFirstChild("Shop")

    if not shopEvent then
        notify("Auto Buy Bait", "Shop remote not found.", "x")
        return false
    end

    quantity = math.max(1, math.floor(quantity))

    local buyableItems = workspace:FindFirstChild("BuyableItems")

    if not buyableItems then
        notify("Auto Buy Bait", "BuyableItems not found.", "x")
        return false
    end

    local index = findBaitItemIndex(baitName)

    if not index then
        notify("Auto Buy Bait", "Could not find bait: " .. baitName, "x")
        return false
    end

    -- Referência exatamente no formato desejado
    local item = workspace.BuyableItems:GetChildren()[index]

    if not item then
        return false
    end

    print("Bait:", baitName)
    print("Index:", index)
    print("Reference: workspace.BuyableItems:GetChildren()[" .. index .. "]")
    print("Found item:", item:GetFullName())

    local stats = ReplicatedStorage:FindFirstChild("Stats" .. player.Name)
    local balance = stats and stats:FindFirstChild("Peli", true)
    local before = balance and balance:IsA("IntValue") and balance.Value or nil
    local ok, result = pcall(function()
        return shopEvent:InvokeServer(item, quantity)
    end)

    if not ok then
        notify("Auto Buy Bait", "Purchase failed: " .. tostring(result), "x")
        return false
    end

    task.wait(0.75)
    if Hooks.fishMoney then Hooks.fishMoney(before and balance.Parent and balance.Value-before or nil, true) end
    if result == false then
        notify("Auto Buy Bait", "Could not buy " .. baitName, "info")
        return false
    end

    return true
end

local function resetAndWaitForRecovery(timeout: number?): (Model?, Humanoid?, BasePart?)
	local player = game:GetService("Players").LocalPlayer
	if not player then
		return nil, nil, nil
	end

	local playerName = player.Name
	local knockedOutEvent = game:GetService("ReplicatedStorage").Events:FindFirstChild("KnockedOut")
	local ragdollsFolder = workspace:FindFirstChild("Ragdolls")
	local playerCharsFolder = workspace:FindFirstChild("PlayerCharacters")

	if knockedOutEvent then
		knockedOutEvent:FireServer("self")
	end

	local maxWait = timeout or 15
	local startTime = tick()

	-- 1. Aguarda o personagem ir para workspace.Ragdolls (até 2s, caso já tenha ido/voltado rápido)
	if ragdollsFolder then
		while tick() - startTime < 2 do
			if not isAutoBuyBaitOn() then
				return nil, nil, nil
			end
			if ragdollsFolder:FindFirstChild(playerName) then
				break
			end
			task.wait(0.05)
		end
	end

	-- 2. Aguarda sair de Ragdolls e voltar válido em workspace.PlayerCharacters
	while tick() - startTime < maxWait do
		if not isAutoBuyBaitOn() then
			return nil, nil, nil
		end

		local inRagdoll = ragdollsFolder and ragdollsFolder:FindFirstChild(playerName) ~= nil
		local activeChar = playerCharsFolder and playerCharsFolder:FindFirstChild(playerName)

		if not inRagdoll and activeChar then
			local newChar, newHum, newRoot = getCharacterParts()
			if newChar and newChar == activeChar and newHum and newHum.Health > 0 and newRoot then
				task.wait(0.15) -- pequena margem para estabilizar física/estados pós-ragdoll
				return newChar, newHum, newRoot
			end
		end

		task.wait(0.1)
	end

	return nil, nil, nil
end

-- Stops fishing and restocks the bait, then returns to the fishing spot.
-- With Auto Megalodon on, it uses the same Sky Walk flight as the Traveling
-- Merchant; otherwise it still walks to the shop and back.
-- forcedBait is used by the remote method, which knows the bait without
-- selecting it in the bait list UI.
local function restockBaits(): boolean
	local character, humanoid, rootPart = getCharacterParts()

	if not character or not humanoid or not rootPart then
		return false
	end

    local baitName = "Common Fish Bait"
    if not isAutoBuyBaitOn() or not table.find(Hooks.baitPriority, baitName) then
        return false
    end

	local quantity = 10

	if Options.AutoFishAutoBuyQuantity then
		quantity = math.max(1, math.floor(Options.AutoFishAutoBuyQuantity.Value))
	end

	notify("Auto Buy Bait", ("Bait low - buying %d x %s."):format(quantity, baitName), "shopping-cart")

	-- With Auto Megalodon on, fly to the shop and back (same flight as the
	-- Traveling Merchant); otherwise keep the normal walking restock.
	local megalodonFlight = isMegalodonEnabled()
	local originPos: Vector3? = nil

	if megalodonFlight then
local recoveredChar, recoveredHum, recoveredRoot = resetAndWaitForRecovery(15)
		if not recoveredChar or not recoveredHum or not recoveredRoot then
			notify("Auto Buy Bait", "Character did not recover after reset.", "x")
			return false
		end

		character, humanoid, rootPart = recoveredChar, recoveredHum, recoveredRoot
		originPos = rootPart.Position

		local reachedShop = flyToPosition(character, humanoid, rootPart, function()
			return BAIT_SHOP_POSITION_2
		end, isAutoBuyBaitOn)

		if not reachedShop then
			notify("Auto Buy Bait", "Could not reach the bait shop.", "x")
			return false
		end
	elseif not walkToPosition(humanoid, rootPart, BAIT_SHOP_POSITION, BAIT_TRAVEL_TIMEOUT, isAutoBuyBaitOn) then
		-- 1. Walk to the bait shop.
		notify("Auto Buy Bait", "Could not reach the bait shop.", "x")
		return false
	end

	-- 2. Buy the baits.
	local bought = isAutoBuyBaitOn() and table.find(Hooks.baitPriority, baitName) ~= nil and buyBaits(baitName, quantity)

	if megalodonFlight then
		if originPos then
			flyToPosition(character, humanoid, rootPart, function()
				return originPos
			end, isAutoBuyBaitOn)
		end
	elseif not walkToPosition(humanoid, rootPart, BAIT_PIER_POSITION, BAIT_TRAVEL_TIMEOUT, isAutoBuyBaitOn) then
		-- 3. Walk back to the fishing spot.
		notify("Auto Buy Bait", "Could not go back to the pier.", "x")
		return false
	end

	if bought then
		notify("Auto Buy Bait", ("Bought %d x %s - back to fishing."):format(quantity, baitName), "check")
		Hooks.sendWebhookEvent("fishing", "Bait restocked", ("Bought **%d x %s**."):format(quantity, baitName))
	end

	return bought
end

-- ==========================================
-- Auto Craft (crafts fish bait at the blacksmith)
--
-- The crafting UI builds a payload and sends it to ReplicatedStorage.CraftingRemote:
--   { Method = "Craft", BlueprintItem = <blueprint>, ExtraData = <materials>, Count = <n> }
-- ExtraData only carries the "base item" requirements (a legendary fish, etc.),
-- where the key is the base item and the value is the variant to consume. With
-- AllowMultiple the key/value swap and several variants may be listed.
--
-- The game modules are required from a detached thread: requiring them from the
-- main chunk drops the Plugin capability of every thread created afterwards,
-- which makes Library:Notify fail on Instance.new.
-- ==========================================
local CRAFT_TRAVEL_TIMEOUT = 40

local CRAFTING_REMOTE = ReplicatedStorage:WaitForChild("CraftingRemote")

local craftModules: {
	Blueprints: { [string]: any },
	ToolDesc: { [string]: any },
	InventorySnapshotManager: any,
}? = nil

local craftModulesFailed = false

task.spawn(function()
	local ModulesFolder = ReplicatedStorage:WaitForChild("Modules")
	local ok, result = pcall(function()
		return {
			Blueprints = require(ModulesFolder:WaitForChild("Blueprints")),
			ToolDesc = require(ModulesFolder:WaitForChild("ToolDesc")),
			InventorySnapshotManager = require(
				ModulesFolder:WaitForChild("Client"):WaitForChild("Managers"):WaitForChild("InventorySnapshotManager")
			),
		}
	end)

	if ok and type(result) == "table" then
		craftModules = result
	else
		craftModulesFailed = true
		warn("Auto Craft: could not load the crafting modules.", result)
	end
end)

local function craftCooldown(): number
	local slider = Options.AutoFishAutoCraftCooldown
	return slider and slider.Value or 60
end

local function getInventorySnapshot(): { [string]: number }
	local modules = craftModules

	if not modules then
		return {}
	end

	local ok, snapshot = pcall(function()
		return modules.InventorySnapshotManager:GetSnapshot()
	end)

	if ok and type(snapshot) == "table" then
		return snapshot
	end

	return {}
end

-- Items that increased between two snapshots (used by the webhook).
local function diffInventory(before: { [string]: number }, after: { [string]: number }): { string }
	local gained = {}

	for name, amount in pairs(after) do
		local previous = before[name] or 0

		if amount > previous then
			table.insert(gained, ("%s x%d"):format(name, amount - previous))
		end
	end

	table.sort(gained)

	return gained
end

-- Returns the payload the UI would send plus how many crafts the materials
-- allow. nil, 0 means the blueprint cannot be crafted right now.
local function buildCraftPlan(blueprintName: string): (table?, number)
	local modules = craftModules

	if not modules then
		return nil, 0
	end

	local blueprint = modules.Blueprints[blueprintName]
	local toolDesc = modules.ToolDesc

	if type(blueprint) ~= "table" or type(blueprint.Requirements) ~= "table" then
		return nil, 0
	end

	local snapshot = getInventorySnapshot()
	local extraData = {}
	local maxCraftable = math.huge

	for requirementName, requirementAmount in pairs(blueprint.Requirements) do
		local description = toolDesc[requirementName]
		local baseItem = description and description.BaseItem

		if not description and not baseItem and blueprint.UseRequiredItem then
			baseItem = requirementName
		end

		if blueprint.IgnoreBaseItem then
			baseItem = nil
		end

		if not baseItem then
			maxCraftable = math.min(
				maxCraftable,
				math.floor((snapshot[requirementName] or 0) / requirementAmount)
			)
		else
			local requirementExtra = blueprint.RequirementsExtra and blueprint.RequirementsExtra[requirementName]
			local allowMultiple = requirementExtra and requirementExtra.AllowMultiple

			-- Owned variants of this base item, most plentiful first.
			local owned = {}

			for itemName, amount in pairs(snapshot) do
				local itemDescription = toolDesc[itemName]

				if itemDescription and itemDescription.BaseItem == baseItem and amount > 0 then
					table.insert(owned, { name = itemName, amount = amount })
				end
			end

			if (snapshot[baseItem] or 0) > 0 then
				table.insert(owned, { name = baseItem, amount = snapshot[baseItem] })
			end

			table.sort(owned, function(a, b)
				return a.amount > b.amount
			end)

			if #owned == 0 then
				return nil, 0
			end

			if allowMultiple then
				local total = 0

				for _, entry in ipairs(owned) do
					extraData[entry.name] = baseItem
					total = total + entry.amount
				end

				maxCraftable = math.min(maxCraftable, math.floor(total / requirementAmount))
			else
				local chosen = owned[1]
				extraData[baseItem] = chosen.name
				maxCraftable = math.min(maxCraftable, math.floor(chosen.amount / requirementAmount))
			end
		end
	end

	if maxCraftable == math.huge then
		return nil, 0
	end

	-- Respect the stack limit of the crafted item and the server's own cap.
	local givenDescription = toolDesc[blueprint.GivenItem]

	if givenDescription and type(givenDescription.Max) == "number" then
		maxCraftable = math.min(maxCraftable, givenDescription.Max - (snapshot[blueprint.GivenItem] or 0))
	end

	return extraData, math.max(0, math.floor(math.min(maxCraftable, 1000)))
end

local function getSelectedCraftBlueprints(): { string }
    local names = {}
    local dropdown = Options.AutoFishAutoCraftBait
    local selected = dropdown and dropdown.Value
    for _, name in ipairs({"Legendary Fish Bait", "Rare Fish Bait", "Common Fish Bait"}) do
        if (type(selected) == "table" and selected[name]) or selected == name then
            table.insert(names, name)
        end
    end
    return names
end

local function craftBaitAtBlacksmith(): number
	if not craftModules then
		if craftModulesFailed then
			notify("Auto Craft", "The crafting modules could not be loaded.", "x")
		else
			notify("Auto Craft", "Crafting modules are still loading - try again in a moment.", "info")
		end

		return 0
	end

	local character, humanoid, rootPart = getCharacterParts()

	if not character or not humanoid or not rootPart then
		return 0
	end

	local blueprintNames = getSelectedCraftBlueprints()

	if #blueprintNames == 0 then
		notify("Auto Craft", "No bait selected to craft.", "info")
		return 0
	end

	local amountPerRecipe = 25

	if Options.AutoFishAutoCraftQuantity then
		amountPerRecipe = math.max(1, math.floor(Options.AutoFishAutoCraftQuantity.Value))
	end

	notify("Auto Craft", "Walking to the blacksmith.", "hammer")

	if not walkToPosition(humanoid, rootPart, BAIT_CRAFT_POSITION, CRAFT_TRAVEL_TIMEOUT, isAutoCreaftOn) then
		notify("Auto Craft", "Could not reach the blacksmith.", "x")
		return 0
	end

	-- The remote does not need the UI, but it is opened so the client side stays
	-- in the state the game expects while crafting.
	local playerGui = getPlayerGui()
	local craftingGui = playerGui and playerGui:FindFirstChild("Crafting")
	local wasOpen = craftingGui ~= nil and craftingGui:IsA("ScreenGui") and craftingGui.Enabled

	if craftingGui and craftingGui:IsA("ScreenGui") then
		craftingGui.Enabled = true
	end

	local crafted = 0

	for _, blueprintName in ipairs(blueprintNames) do
		if Library.Unloaded or not isAutoCreaftOn() or not isAutoFishOn() then
			break
		end

		local extraData, maxCraftable = buildCraftPlan(blueprintName)

		if not extraData or maxCraftable <= 0 then
			notify("Auto Craft", ("Not enough materials for %s."):format(blueprintName), "info")
			continue
		end

		local count = math.min(maxCraftable, amountPerRecipe)

		notify("Auto Craft", ("Crafting %d x %s..."):format(count, blueprintName), "hammer")

		local ok, result = pcall(function()
			return CRAFTING_REMOTE:InvokeServer({
				Method = "Craft",
				BlueprintItem = blueprintName,
				ExtraData = extraData,
				Count = count,
			})
		end)

		if ok and result == true then
			crafted = crafted + count
			notify("Auto Craft", ("Crafted %d x %s."):format(count, blueprintName), "check")
		else
			notify("Auto Craft", ("Could not craft %s (%s)."):format(blueprintName, tostring(result)), "x")
		end

		task.wait(0.4)
	end

	if craftingGui and craftingGui:IsA("ScreenGui") and not wasOpen then
		craftingGui.Enabled = false
	end

	if not walkToPosition(humanoid, rootPart, BAIT_PIER_POSITION, CRAFT_TRAVEL_TIMEOUT, isAutoCreaftOn) then
		notify("Auto Craft", "Could not go back to the pier.", "x")
		return crafted
	end

	if crafted > 0 then
		notify("Auto Craft", ("Crafted %d bait - back to fishing."):format(crafted), "check")
		Hooks.sendWebhookEvent("fishing", "Bait crafted", ("Crafted **%d bait**."):format(crafted))
	end

	return crafted
end

-- ==========================================
-- Auto Sell (sells fish by rarity at the fish shop)
-- ==========================================
-- Set this to a fixed Vector3 to skip the "stand at the shop and enable" step.
local FISH_SELL_POSITION: Vector3? = nil
local MONEY_GOAL = 1000000 -- stop selling once the player reaches this amount
local SELL_TRAVEL_TIMEOUT = 40 -- seconds to reach each point
local SELL_COOLDOWN = 60 -- seconds between selling trips

-- Every fish the shop buys, grouped by rarity.
local FISH_DATA = {
	["Blue-Lip Grouper"] = "Common",
	["Tigerfin"] = "Common",

	["Candy Corn Squid"] = "Rare",
	["Crimson Polka Puffer"] = "Rare",
	["Crimson Snapper"] = "Rare",
	["Exotic Tigerfin"] = "Rare",
	["Fangfish"] = "Rare",
	["Zebra Ribbon Angelfish"] = "Rare",

	["Skeletal Shark"] = "Epic",

	["Anglerfish"] = "Legendary",
	["Dark Skeletal Shark"] = "Legendary",
	["Jack-O'-Bite"] = "Legendary",
	["Swordfish"] = "Legendary",
	["Golden Polka Puffer"] = "Legendary",
	["Golden Ribbon Angelfish"] = "Legendary",
	["Golden Tigerfin"] = "Legendary",
}

do
    local state, started, lastSummary
    local rank = {Common=1, Rare=2, Epic=3, Legendary=4}
    local function elapsed() return state.seconds + (started and os.clock()-started or 0) end
    Hooks.fishReset = function()
        state = {seconds=0, fish=0, attempts=0, confirmed=0, unknown=0, income=0, spent=0, moneyUnknown=false, rarity={Common=0,Rare=0,Epic=0,Legendary=0}, best="None", bestRank=0}
        started = Toggles.AutoFish.Value and os.clock() or nil
        lastSummary = 0
    end
    Hooks.fishReset()
    Hooks.fishActive = function(on)
        if on and not started then started=os.clock()
        elseif not on and started then state.seconds += os.clock()-started; started=nil end
    end
    Hooks.fishMoney = function(delta, expense)
        if delta == nil then state.moneyUnknown=true; return end
        if expense then state.spent += math.max(0,-delta) else state.income += math.max(0,delta) end
    end
    Hooks.fishCatch = function(before, after, delta)
        state.attempts += 1
        local count=0
        for name, rarity in pairs(FISH_DATA) do
            local n=math.max(0,(after[name] or 0)-(before[name] or 0))
            if n>0 then
                count += n; state.rarity[rarity] += n
                if rank[rarity]>state.bestRank then state.bestRank=rank[rarity]; state.best=name end
            end
        end
        state.fish += count
        if count>0 then state.confirmed += 1 else state.unknown += 1 end
        Hooks.fishMoney(delta,false)
    end
    Hooks.fishSummary = function()
        local t=elapsed()
        return ("Time: %dm %ds | Fish: %d | Fish/h: %.1f\nC/R/E/L: %d/%d/%d/%d | Best: %s\nConfirmed attempts: %d/%d (%.1f%%) | Unconfirmed: %d\nObserved income: %d | Bait cost: %d | Net: %d%s"):format(math.floor(t/60),math.floor(t%60),state.fish,t>0 and state.fish*3600/t or 0,state.rarity.Common,state.rarity.Rare,state.rarity.Epic,state.rarity.Legendary,state.best,state.confirmed,state.attempts,state.attempts>0 and state.confirmed*100/state.attempts or 0,state.unknown,state.income,state.spent,state.income-state.spent,state.moneyUnknown and " (incomplete)" or " (balance deltas)")
    end
    Hooks.fishTick = function()
        local t=elapsed()
        if Toggles.FishWebhookSummary.Value and t-lastSummary >= Options.FishSummaryInterval.Value*60 then
            lastSummary=t; Hooks.sendWebhookEvent("fishing","Fishing session",Hooks.fishSummary())
        end
        if Toggles.FishStopGoal.Value then
            local goal=tonumber(Options.FishGoalAmount.Value)
            local kind=Options.FishGoalType.Value
            local value=({Fish=state.fish,Legendary=state.rarity.Legendary,Minutes=t/60,["Net Coins"]=state.income-state.spent})[kind]
            if goal and goal>0 and value and value>=goal and not (kind=="Net Coins" and state.moneyUnknown) then
                Options.AutoFish:SetValue(false); notify("Fishing Goal",Hooks.fishSummary(),"check")
            end
        end
    end
end
local fishSellPosition: Vector3? = FISH_SELL_POSITION

Hooks.captureFishSellPoint = function()
	fishSellPosition = Vector3.new(-1328, 4, -4978)
end

-- The player's coins live in a folder named "Stats" + player name.
local peliValue: IntValue? = nil
local peliWarned = false

local function resolvePeliValue(): IntValue?
	if peliValue and peliValue.Parent then
		return peliValue
	end

	local statsName = "Stats" .. player.Name
	local containers = {}

	local function addContainer(instance: Instance?)
		if instance then
			table.insert(containers, instance)
		end
	end

	addContainer(ReplicatedStorage:FindFirstChild(statsName, true))
	addContainer(ReplicatedStorage:FindFirstChild(statsName))
	addContainer(ReplicatedStorage:FindFirstChild("Stats"))

	for _, container in ipairs(containers) do
		local peli = container:FindFirstChild("Peli", true)

		if peli and peli:IsA("IntValue") then
			peliValue = peli
			return peli
		end
	end

	return nil
end

local function getMoney(): number
	local value = resolvePeliValue()
	return value and value.Value or 0
end

local function getSelectedSellRarities(): { [string]: boolean }
	local result = {}
	local dropdown = Options.AutoFishAutoSellFishes

	if not dropdown then
		return result
	end

	local selected = dropdown.Value

	if type(selected) == "table" then
		for rarity, isSelected in next, selected do
			if isSelected and type(rarity) == "string" then
				result[rarity] = true
			end
		end
	elseif type(selected) == "string" and selected ~= "" then
		result[selected] = true
	end

	return result
end

-- Returns how many fish to sell per trip (0 = all of them).
local function getSellQuantity(): number
	local slider = Options.AutoFishAutoSellQuantity

	if slider then
		return math.max(0, math.floor(slider.Value))
	end

	return 0
end

local function sellCooldown(): number
	local slider = Options.AutoFishAutoSellDelay
	return slider and math.max(1, slider.Value) or SELL_COOLDOWN
end

-- Sells every fish of the given rarities until the money goal is reached
-- (or there is nothing left to sell). quantity 0 sells everything.
-- Returns how many requests went through.
local function sellFishOfRarities(
	rarities: { [string]: boolean },
	quantity: number
): number
	local remote = ReplicatedStorage:FindFirstChild("FishingShopRemote")

	if not remote or not remote:IsA("RemoteFunction") then
		notify("Auto Sell", "Fishing shop remote not found.", "x")
		return 0
	end

	local names = {}

	for fishName, rarity in pairs(FISH_DATA) do
		if rarities[rarity] then
			table.insert(names, fishName)
		end
	end

	table.sort(names)

	if #names == 0 then
		return 0
	end

	local sellAll = quantity <= 0
	local sold = 0

	for _ = 1, 100 do
		if Library.Unloaded or not isAutoFishOn() or not isAutoSellOn() then
			break
		end

		if getMoney() >= MONEY_GOAL then
			break
		end

		if not sellAll and sold >= quantity then
			break
		end

		local moneyBeforePass = getMoney()

		for _, fishName in ipairs(names) do
			if getMoney() >= MONEY_GOAL then
				break
			end

			if not sellAll and sold >= quantity then
				break
			end

			local payload = {
				Fish = fishName,
				All = sellAll,
				Method = "SellFish",
			}

			if not sellAll then
				payload.Count = 1
			end

			local ok, result = pcall(function()
				return remote:InvokeServer(payload)
			end)

			if ok and result ~= nil and result ~= false then
				sold = sold + 1
			end

			task.wait(0.15)
		end

		-- Let the money value replicate before the next pass.
		task.wait(0.75)

		if getMoney() <= moneyBeforePass then
			break
		end

		if not sellAll and sold >= quantity then
			break
		end
	end

	return sold
end

-- Stops fishing, walks to the fish shop, sells the selected rarities, then
-- walks back to the pier.
local function sellFishAtShop(): number
	local character, humanoid, rootPart = getCharacterParts()

	if not character or not humanoid or not rootPart then
		return 0
	end

	local rarities = getSelectedSellRarities()

	if next(rarities) == nil then
		notify("Auto Sell", "No fish rarity selected in the dropdown.", "info")
		return 0
	end

	local destination = fishSellPosition

	if not destination then
		notify("Auto Sell", "Enable Auto Sell while standing at the fish shop so its position is saved.", "info")
		return 0
	end

	notify("Auto Sell", "Walking to the fish shop to sell.", "shopping-cart")

	if not walkToPosition(humanoid, rootPart, destination, SELL_TRAVEL_TIMEOUT, isAutoSellOn) then
		notify("Auto Sell", "Could not reach the fish shop.", "x")
		return 0
	end

	local moneyBefore = getMoney()
    local balanceKnown = resolvePeliValue() ~= nil

	if not resolvePeliValue() and not peliWarned then
		peliWarned = true
		notify("Auto Sell", "Could not find your coin value - selling whatever is available.", "info")
	end

	local sold = sellFishOfRarities(rarities, getSellQuantity())
    Hooks.fishMoney(balanceKnown and resolvePeliValue() and getMoney()-moneyBefore or nil, false)

	if not walkToPosition(humanoid, rootPart, BAIT_PIER_POSITION, SELL_TRAVEL_TIMEOUT, isAutoSellOn) then
		notify("Auto Sell", "Could not go back to the pier.", "x")
		return sold
	end

	if sold > 0 then
		notify("Auto Sell", ("Sold your fish for %d coins (total: %d)."):format(getMoney() - moneyBefore, getMoney()), "check")

		Hooks.sendWebhookEvent("fishing", "Fish sold", ("Sold **%d** fish for **%d coins** (total: %d)."):format(
			sold,
			getMoney() - moneyBefore,
			getMoney()
		))
	else
		notify("Auto Sell", "No fish of the selected rarities to sell.", "info")
	end

	return sold
end

local lastSellAttempt = -math.huge
local sellGoalNotified = false
local caughtSinceSell = 0
local caughtSinceCraft = 0

local lastCraftAttempt = -math.huge

local activeFishingTool: Tool? = nil
local lastRestockAttempt = -math.huge

task.spawn(function()
	local noToolNotified = false
	local baitFailNotified = false
	local remoteBaitNotified = false
	local chargeFailures = 0

	-- ==========================================
	-- Auto Fishing - remote method
	--
	-- The game's own fishing client drives everything through
	-- ReplicatedStorage.Fishing.Remotes.Action. This method talks to that
	-- remote directly, so it does not need the minigame UI or a mouse aim.
	-- ==========================================
	local FishingRemote = {}

	FishingRemote.lastSession = nil
	FishingRemote.lastAction = nil

	function FishingRemote.getRemote(): RemoteFunction?
		local fishing = ReplicatedStorage:FindFirstChild("Fishing")
		local remotes = fishing and fishing:FindFirstChild("Remotes")
		local action = remotes and remotes:FindFirstChild("Action")

		if action and action:IsA("RemoteFunction") then
			return action
		end

		return nil
	end

	function FishingRemote.invoke(payload: { [string]: any }): table?
		local remote = FishingRemote.getRemote()

		if not remote then
			return nil
		end

		local ok, result = pcall(function()
			return remote:InvokeServer(payload)
		end)

		if ok and typeof(result) == "table" then
			return result
		end

		return nil
	end

	function FishingRemote.getWaterY(): number
		local env = workspace:FindFirstChild("Env")
		local water = env and env:FindFirstChild("WaterStuff")
		local falls = water and water:FindFirstChild("Falls")

		if falls then
			if falls:IsA("BasePart") then
				return falls.Position.Y
			elseif falls:IsA("Model") then
				return falls:GetPivot().Position.Y
			end
		end

		return -math.huge
	end

	-- Picks a water point in front of the character. The user never has to
	-- aim: the goal is only used to place the hook, and Landed is reported
	-- through the remote.
	function FishingRemote.findWaterGoal(rootPart: BasePart): Vector3
	local origin = rootPart.Position
	local look = rootPart.CFrame.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)

	if forward.Magnitude < 0.01 then
		forward = Vector3.new(0, 0, -1)
	else
		forward = forward.Unit
	end

	local oceanModel = workspace:FindFirstChild("Ocean")
	local character = player.Character

	local directions = {
		forward,
		-forward,
		Vector3.new(forward.Z, 0, -forward.X),
		Vector3.new(-forward.Z, 0, forward.X),
	}

	-- 1. Se existir workspace.Ocean, faz raycast focado apenas nele
	if oceanModel and oceanModel:IsA("Model") then
		local includeParams = RaycastParams.new()
		includeParams.FilterType = Enum.RaycastFilterType.Include
		includeParams.FilterDescendantsInstances = { oceanModel }

		for _, direction in ipairs(directions) do
			for distance = 15, 75, 15 do
				local probe = Vector3.new(origin.X, 0, origin.Z) + direction * distance + Vector3.new(0, 600, 0)
				local result = workspace:Raycast(probe, Vector3.new(0, -1200, 0), includeParams)

				if result and result.Instance and result.Instance:IsDescendantOf(oceanModel) then
					return result.Position
				end
			end
		end

		-- Fallback usando o bounding box / partes do Ocean (evita usar origin.Y quando Y está alto)
		local cf, size = oceanModel:GetBoundingBox()
		local surfaceY = cf.Y + (size.Y * 0.5)

		if surfaceY == surfaceY and math.abs(surfaceY) < 1e6 then
			local goalPos = Vector3.new(origin.X, 0, origin.Z) + forward * 30
			return Vector3.new(goalPos.X, surfaceY, goalPos.Z)
		end
	end

	-- 2. Fallback geral (sem Ocean ou sem bounding box válido)
	local excludeParams = RaycastParams.new()
	excludeParams.FilterType = Enum.RaycastFilterType.Exclude
	if character then
		excludeParams.FilterDescendantsInstances = { character }
	end

	for _, direction in ipairs(directions) do
		for distance = 15, 75, 15 do
			local probe = origin + direction * distance + Vector3.new(0, 500, 0)
			local result = workspace:Raycast(probe, Vector3.new(0, -1000, 0), excludeParams)

			if result and result.Instance then
				local instance = result.Instance
				local lowerName = string.lower(instance.Name)

				if instance.Material == Enum.Material.Water
					or string.find(lowerName, "water", 1, true)
					or string.find(lowerName, "ocean", 1, true) then
					return result.Position
				end
			end
		end
	end

	local waterY = FishingRemote.getWaterY()
	local y = (waterY and waterY ~= -math.huge) and waterY or 0

	return Vector3.new(origin.X + forward.X * 30, y, origin.Z + forward.Z * 30)
end

	function FishingRemote.findHook(): Instance?
		local effects = workspace:FindFirstChild("Effects")

		if not effects then
			return nil
		end

		local hook = effects:FindFirstChild(player.Name .. "'s hook")

		if hook and (hook:IsA("BasePart") or hook:IsA("Model")) then
			return hook
		end

		return nil
	end

	function FishingRemote.getHookPart(hook: Instance?): BasePart?
		if not hook then
			return nil
		end

		if hook:IsA("BasePart") then
			return hook
		end

		if hook:IsA("Model") then
			return hook.PrimaryPart or hook:FindFirstChildWhichIsA("BasePart")
		end

		return nil
	end

	function FishingRemote.waitForHook(timeout: number): Instance?
		local deadline = os.clock() + timeout

		while os.clock() < deadline do
			local hook = FishingRemote.findHook()

			if hook then
				return hook
			end

			task.wait(0.05)
		end

		return FishingRemote.findHook()
	end

	function FishingRemote.waitForCatch(hook: Instance?, timeout: number): boolean
		local deadline = os.clock() + timeout

		while os.clock() < deadline do
			if Library.Unloaded or not isAutoFishOn() or isMerchantFlying() then
				return false
			end

			if hook and hook.Parent then
				if hook:GetAttribute("Caught") == true then
					return true
				end
			else
				hook = FishingRemote.findHook()
			end

			task.wait(0.1)
		end

		return false
	end

	-- Keeps the hook on the water surface, like the game's own bobble does.
	function FishingRemote.moveHookTo(hook: Instance, goal: Vector3)
		local part = FishingRemote.getHookPart(hook)

		if not part then
			return
		end

		for _, child in ipairs(part:GetChildren()) do
			if child:IsA("BodyPosition") then
				child:Destroy()
			end
		end

		pcall(function()
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end)

		if hook:IsA("Model") then
			pcall(function()
				hook:PivotTo(CFrame.new(goal))
			end)
		else
			pcall(function()
				part.CFrame = CFrame.new(goal)
			end)
		end

		pcall(function()
			local bodyPosition = Instance.new("BodyPosition")
			bodyPosition.MaxForce = Vector3.new(0, 2000000000, 0)
			bodyPosition.Position = goal
			bodyPosition.Parent = part
		end)
	end

	function FishingRemote.countBait(name: string): number
		local list = getBaitList()

		if list then
			for _, child in ipairs(list:GetChildren()) do
				if child:IsA("GuiButton") and child.Name == name then
					return getBaitCount(child)
				end
			end
		end

		local snapshot = getInventorySnapshot()
		return snapshot[name] or 0
	end

	-- Returns the bait the Throw payload should use. Prefers the bait list
	-- counts and falls back to the inventory snapshot.
    function FishingRemote.resolveBait(): string?
        for _, name in ipairs(Hooks.baitPriority) do
            if FishingRemote.countBait(name) > 0 then return name end
        end
        return nil
    end

    function FishingRemote.getWantedBait(): string?
        return FishingRemote.resolveBait() or Hooks.baitPriority[1]
    end

	function FishingRemote.runCast(tool: Tool, baitName: string, biteTimeout: number): boolean
		local remote = FishingRemote.getRemote()

		if not remote then
			return false
		end

		local character, humanoid, rootPart = getCharacterParts()

		if not character or not humanoid or not rootPart then
			return false
		end

		if tool.Parent ~= character then
			return false
		end

		-- Clear a session left over from a previous failed cast.
		if FishingRemote.lastSession and FishingRemote.lastAction then
			FishingRemote.invoke({
				Action = "Cancel",
				SessionKey = FishingRemote.lastSession,
				ActionKey = FishingRemote.lastAction,
			})

			FishingRemote.lastSession = nil
			FishingRemote.lastAction = nil
		end

		local goal = FishingRemote.findWaterGoal(rootPart)
		local throwResult = FishingRemote.invoke({
			Action = "Throw",
			Goal = goal,
			Bait = baitName,
		})

		if not throwResult
			or throwResult.Accepted ~= true
			or typeof(throwResult.SessionKey) ~= "string"
			or typeof(throwResult.ActionKey) ~= "string" then
			return false
		end

		local sessionKey = throwResult.SessionKey
		local actionKey = throwResult.ActionKey

		FishingRemote.lastSession = sessionKey
		FishingRemote.lastAction = actionKey

		local function send(action: string): table?
			local result = FishingRemote.invoke({
				Action = action,
				SessionKey = sessionKey,
				ActionKey = actionKey,
			})

			if result and typeof(result.ActionKey) == "string" then
				actionKey = result.ActionKey
				FishingRemote.lastAction = actionKey
			end

			return result
		end

		-- The client bobble normally moves the hook to the water. Move it here
		-- so Landed is accepted even without the UI.
		local hook = FishingRemote.waitForHook(2)

		if hook then
			FishingRemote.moveHookTo(hook, goal)
		end

		task.wait(0.35)

		-- A merchant trip started mid-cast: cancel instead of landing the hook.
		if Library.Unloaded or not isAutoFishOn() or isMerchantFlying() then
			send("Cancel")
			FishingRemote.lastSession = nil
			FishingRemote.lastAction = nil
			return false
		end

		local landedResult = send("Landed")

		if not landedResult or landedResult.Accepted ~= true then
			send("Cancel")
			FishingRemote.lastSession = nil
			FishingRemote.lastAction = nil
			return false
		end

		if not FishingRemote.waitForCatch(hook, biteTimeout) then
			send("HookReturning")
			task.wait(0.4)
			send("Cancel")
			FishingRemote.lastSession = nil
			FishingRemote.lastAction = nil
			return false
		end

		local delay = Options.AutoFishRemoteReelDelay and Options.AutoFishRemoteReelDelay.Value or 5.5

		if delay > 0 then
			local reelDeadline = os.clock() + delay

			while os.clock() < reelDeadline do
				if Library.Unloaded or not isAutoFishOn() or isMerchantFlying() then
					break
				end

				task.wait(0.1)
			end
		end

		if Library.Unloaded or not isAutoFishOn() or isMerchantFlying() or tool.Parent ~= player.Character then
			send("HookReturning")
			task.wait(0.4)
			send("Cancel")
			FishingRemote.lastSession = nil
			FishingRemote.lastAction = nil
			return false
		end

		local success = false

		for _ = 1, 3 do
			if Library.Unloaded or not isAutoFishOn() or isMerchantFlying() then
				break
			end

			local reelResult = send("Reel")

			if reelResult and reelResult.Accepted == true then
				success = true
				break
			end

			task.wait(0.35)
		end

		send("HookReturning")
		task.wait(0.8)
		send("Cancel")

		FishingRemote.lastSession = nil
		FishingRemote.lastAction = nil

		return success
	end

	while not Library.Unloaded do
		if not isAutoFishOn() then
			chargeFailures = 0
			noToolNotified = false
			baitFailNotified = false
			remoteBaitNotified = false
			task.wait(0.25)
			continue
		end

		Hooks.fishTick()
        if not isAutoFishOn() then continue end

        -- A merchant flight (going or returning) is in progress: fishing stays
		-- completely paused until it is over.
		if isMerchantFlying() then
			task.wait(0.25)
			continue
		end

		local character, humanoid = getCharacterParts()

		if not character then
			task.wait(0.5)
			continue
		end

		-- Only fish while standing on the ground.
		if humanoid.FloorMaterial == Enum.Material.Air then
			task.wait(0.2)
			continue
		end

		local tool = ensureFishingTool(humanoid)

		if not tool then
			if not noToolNotified then
				noToolNotified = true
				notify("Auto Fish", "No fishing rod found - equip one to start.", "fish")
			end

			task.wait(1)
			continue
		end

		noToolNotified = false

		local method = Options.AutoFishMethod and Options.AutoFishMethod.Value or "Quick (Recommended)"
		local baitList = getBaitList()

		-- A fish may already be on the line.
		local minigame = getMinigameGui()

		if minigame then
			activeFishingTool = tool
			runMinigame(tool, minigame)
			activeFishingTool = nil
			task.wait(1.2)
            if minigame.Parent == nil then Hooks.storeFishingFruits(tool) end
			continue
		end

        local availableBait = FishingRemote.resolveBait()
        -- Craft before the empty-stock wait, including when no fish was caught yet.
        if isAutoCreaftOn() and (caughtSinceCraft > 0 or not availableBait)
            and os.clock() - lastCraftAttempt >= craftCooldown() and craftModules then
            lastCraftAttempt = os.clock()
            local canCraft = false
            for _, name in ipairs(getSelectedCraftBlueprints()) do
                local plan, count = buildCraftPlan(name)
                if plan and count > 0 then canCraft = true; break end
            end
            if canCraft then
                caughtSinceCraft = 0
                craftBaitAtBlacksmith()
                task.wait(0.5)
                continue
            end
        end

        -- Only Common can be bought; never block crafting during buy cooldown.
        if isAutoBuyBaitOn() and not availableBait
            and table.find(Hooks.baitPriority, "Common Fish Bait")
            and os.clock() - lastRestockAttempt >= RESTOCK_COOLDOWN then
            lastRestockAttempt = os.clock()
            restockBaits()
            task.wait(0.5)
            continue
        end
        if method ~= "Quick (Recommended)" and (not baitList or not ensureBaitSelected(baitList)) then
            task.wait(1)
            continue
        end

		-- Auto Sell: stop fishing and sell the selected rarities at the fish shop.
		if isAutoSellOn() then
			local money = getMoney()

			if money >= MONEY_GOAL then
				if not sellGoalNotified then
					sellGoalNotified = true
					notify("Auto Sell", "Goal reached (1,000,000 coins) - stopped selling.", "check")
				end
			elseif caughtSinceSell > 0 and os.clock() - lastSellAttempt >= sellCooldown() then
				lastSellAttempt = os.clock()
				caughtSinceSell = 0
				sellFishAtShop()
				task.wait(0.5)
				continue
			end
		end

		-- Quick method: cast and reel through the fishing system directly.
		if method == "Quick (Recommended)" then
			local baitName = FishingRemote.resolveBait()

			if not baitName then
				if not remoteBaitNotified then
					remoteBaitNotified = true
					notify("Auto Fish", "Could not find a bait for Quick mode - choose one in the Bait dropdown.", "info")
				end

				task.wait(1)
				continue
			end

			remoteBaitNotified = false

			local inventoryBefore = getInventorySnapshot()
			local moneyBeforeCatch = getMoney()
            local balanceKnown = resolvePeliValue() ~= nil
			local biteTimeout = Options.AutoFishBiteTimeout and Options.AutoFishBiteTimeout.Value or 30

			activeFishingTool = tool
			local success = FishingRemote.runCast(tool, baitName, biteTimeout)
			activeFishingTool = nil
            Hooks.fishCatch(inventoryBefore, getInventorySnapshot(), balanceKnown and resolvePeliValue() and getMoney()-moneyBeforeCatch or nil)
            Hooks.fishTick()

			if success then
				caughtSinceSell = caughtSinceSell + 1
				caughtSinceCraft = caughtSinceCraft + 1

				local gained = diffInventory(inventoryBefore, getInventorySnapshot())
				local coins = math.max(0, getMoney() - moneyBeforeCatch)
				local gainedText = #gained > 0 and table.concat(gained, ", ") or "unknown catch"

				Hooks.sendWebhookEvent("fishing", "Fish caught", ("Caught: **%s** (+%d coins)."):format(gainedText, coins))

				task.wait(0.8)
                Hooks.storeFishingFruits(tool)
			else
				task.wait(0.4)
			end

			continue
		end

		-- Snapshot used by the webhook catch log.
		local inventoryBefore = getInventorySnapshot()
		local moneyBeforeCatch = getMoney()
        local balanceKnown = resolvePeliValue() ~= nil

		-- Cast. Deactivate first so the tool is not stuck in an "activated" state.
		activeFishingTool = tool
		pcall(function()
			tool:Deactivate()
			tool:Activate()
		end)

		if not waitForCharge(humanoid, 0.7) then
			chargeFailures = chargeFailures + 1

			if chargeFailures >= 8 then
				chargeFailures = 0
				notify("Auto Fish", "The rod is not charging - check your bait.", "info")
				task.wait(1)
			else
				task.wait(0.3)
			end

			continue
		end

		chargeFailures = 0

		-- Wait for the bite (the minigame UI shows up when a fish bites).
		local timeout = Options.AutoFishBiteTimeout and Options.AutoFishBiteTimeout.Value or 30
		local deadline = os.clock() + timeout
		local played = false
        Hooks.lastFishingMinigameCompleted = false

		while os.clock() < deadline do
			if not isAutoFishOn() or Library.Unloaded then
				break
			end

			local biteGui = getMinigameGui()

			if biteGui then
				runMinigame(tool, biteGui)
				played = true
                Hooks.lastFishingMinigameCompleted = biteGui.Parent == nil
				break
			end

			local currentCharacter = player.Character

			if not getCharacterParts() or tool.Parent ~= currentCharacter then
				break
			end

			task.wait(0.1)
		end

		activeFishingTool = nil
        Hooks.fishCatch(inventoryBefore, getInventorySnapshot(), balanceKnown and resolvePeliValue() and getMoney()-moneyBeforeCatch or nil)
        Hooks.fishTick()

		if played then
			caughtSinceSell = caughtSinceSell + 1
			caughtSinceCraft = caughtSinceCraft + 1

			local gained = diffInventory(inventoryBefore, getInventorySnapshot())
			local coins = math.max(0, getMoney() - moneyBeforeCatch)
			local gainedText = #gained > 0 and table.concat(gained, ", ") or "unknown catch"

			Hooks.sendWebhookEvent("fishing", "Fish caught", ("Caught: **%s** (+%d coins)."):format(gainedText, coins))

			-- Let the catch animation finish before casting again.
			task.wait(1.2)
            if Hooks.lastFishingMinigameCompleted then Hooks.storeFishingFruits(tool) end
		else
			-- No bite: reel in so the next cast can start.
			pcall(function()
				tool:Deactivate()
				tool:Activate()
			end)

			task.wait(0.8)
		end
	end
end)

-- ==========================================
-- Kraken Blade (Sword) helpers (Sea Events)
-- ==========================================
local combatVirtualUser = nil

pcall(function()
	combatVirtualUser = game:GetService("VirtualUser")
end)

local MELEE_KEYWORDS = {
	"sword",
	"blade",
	"cutlass",
	"katana",
	"saber",
	"axe",
	"melee",
	"combat",
	"fist",
	"fighting",
	"trident",
	"spear",
	"club",
	"scythe",
	"dagger",
}

local function looksLikeMeleeTool(tool: Instance): boolean
	local lower = string.lower(tool.Name)

	for _, keyword in ipairs(MELEE_KEYWORDS) do
		if string.find(lower, keyword, 1, true) then
			return true
		end
	end

	return false
end

local function findMeleeTool(): Tool?
	local character = player.Character

	if not character then
		return nil
	end

	local equipped = character:FindFirstChildOfClass("Tool")

	if equipped and looksLikeMeleeTool(equipped) then
		return equipped
	end

	local backpack = player:FindFirstChild("Backpack")

	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if child:IsA("Tool") and looksLikeMeleeTool(child) then
				return child
			end
		end
	end

	return equipped
end

local function equipMeleeTool(humanoid: Humanoid): Tool?
	local character = humanoid.Parent

	if not character then
		return nil
	end

	local tool = findMeleeTool()

	if not tool then
		return nil
	end

	if tool.Parent == character then
		return tool
	end

	pcall(function()
		humanoid:EquipTool(tool)
	end)

	task.wait(0.25)

	if tool.Parent == character then
		return tool
	end

	return character:FindFirstChildOfClass("Tool")
end

local function performMeleeAttack(character: Model, humanoid: Humanoid)
	local tool = character:FindFirstChildOfClass("Tool")

	if tool then
		pcall(function()
			tool:Activate()
		end)
	end

	if combatVirtualUser then
		pcall(function()
			combatVirtualUser:CaptureController()
			combatVirtualUser:Button1Down(Vector3.zero)
			combatVirtualUser:Button1Up(Vector3.zero)
		end)
	end
end

-- ==========================================
-- Sea Beast (Sea Events)
--
-- Sea serpent hunting loop (port of the working logic):
--   * anchors at HOLD, flies to SPAWN, summons the ship and anchors again
--     while waiting for the boss
--   * the boss is detected in workspace.NPCs ("sea beast" / "sea serpent")
--   * after the spawn check the character flies back to HOLD and anchors,
--     then waits until the boss is rendered and casts the kill skills
--     (Meteor Fury 45s, Meteor Strike 15s) on its RootPart until it dies
-- ==========================================

local BEAST_HOLD = Vector3.new(-6426, 530, -11988)
local BEAST_SPAWN = Vector3.new(-7348, 20, -13081)

local BEAST_ARRIVE_TOLERANCE = 3
local BEAST_HOLD_CHECK_RADIUS = 15
local BEAST_SKY_WALK_INTERVAL = 2

local BEAST_TARGET_NAMES = {
	"sea beast",
	"sea serpent",
}

-- Finds the NPCs folder (where the sea bosses live).
local function getBeastNpcsFolder(): Instance?
	local folder = workspace:FindFirstChild("NPCs")

	if folder and folder.Parent then
		return folder
	end

	return nil
end

local function isSeaBeastOn(): boolean
	return not Library.Unloaded
		and Toggles.SeaBeastEnabled ~= nil
		and Toggles.SeaBeastEnabled.Value == true
end

local function getSeaBeastRole(): string
	local option = Options.SeaBeastRole
	local value = option and option.Value

	if value == "Anchor" then
		return "Anchor"
	end

	return "Attacker"
end

local function getSeaBeastKillMode(): string
	local option = Options.SeaBeastKillMode
	local value = option and option.Value

	if value == "Kraken Blade (Sword)" or value == "M1" then
		return "Kraken Blade (Sword)"
	end

	return "Zushi"
end

local function beastSetting(name: string, fallback: number): number
	local option = Options[name]
	local value = option and option.Value

	if type(value) == "number" then
		return value
	end

	return fallback
end

-- How long to wait at the hold before checking (or declaring) that the
-- serpent is gone.
local function getGoneDelay(): number
	return math.max(1, beastSetting("SeaBeastGoneDelay", 10))
end

-- Fly speed (20 to 180 studs/s).
local function getBeastSpeed(): number
	local value = math.clamp(beastSetting("SeaBeastSpeed", 60), 0, 100)
	return 20 + (value / 100) * 160
end

local function getShipSpawnEvent(): RemoteEvent?
	local events = ReplicatedStorage:FindFirstChild("Events")
	local shipEvents = events and events:FindFirstChild("ShipEvents")
	local spawn = shipEvents and shipEvents:FindFirstChild("Spawn")

	if spawn then
		return spawn
	end

	return nil
end

local function updateShipSpawn(value: string): boolean
	local event = getShipSpawnEvent()

	if not event then
		return false
	end

	local ok = pcall(function()
		event:InvokeServer(value)
	end)

	return ok
end

local function beastUseSkyWalk(character: Model, humanoid: Humanoid, rootPart: BasePart)
	if not isAlive(character, humanoid, rootPart) then
		return
	end

	pcall(function()
		local cyborg = Hooks.isCyborg()
        skillEvent:InvokeServer(cyborg and "Sky Walk2" or "Sky Walk", {
			char = character,
			cf = cyborg and CFrame.new(-3691.209716796875, 24.644231796264648, 442.32296752929688, 0, 1, 0, 0, 0, -1, -1, 0, 0) or rootPart.CFrame,
		})
	end)
end

-- Anchors the character at the given position (the merchant code only releases
-- parts it anchored itself, so this is tracked separately).
local function beastAnchorAt(rootPart: BasePart?, position: Vector3)
	if not rootPart or not rootPart.Parent then
		return
	end

	rootPart.AssemblyLinearVelocity = Vector3.zero
	rootPart.AssemblyAngularVelocity = Vector3.zero
	rootPart.CFrame = CFrame.new(position)
	rootPart.Anchored = true
end

local function beastUnanchor(rootPart: BasePart?)
	if rootPart and rootPart.Parent then
		rootPart.Anchored = false
	end
end

-- Flies to a position while keeping Sky Walk active.
local function beastFlyTo(
	character: Model,
	humanoid: Humanoid,
	rootPart: BasePart,
	target: Vector3
): boolean
	beastUnanchor(rootPart)

	local bv = createBodyVelocity(rootPart)
	local speed = getBeastSpeed()
	local flying = true

	local skyWalkThread = task.spawn(function()
		while flying and isSeaBeastOn() and isAlive(character, humanoid, rootPart) do
			beastUseSkyWalk(character, humanoid, rootPart)
			task.wait(BEAST_SKY_WALK_INTERVAL)
		end
	end)

	while flying and isSeaBeastOn() and isAlive(character, humanoid, rootPart) do
		local difference = target - rootPart.Position

		if difference.Magnitude <= BEAST_ARRIVE_TOLERANCE then
			break
		end

		bv.Velocity = difference.Unit * speed

		RunService.Heartbeat:Wait()
	end

	flying = false

	if coroutine.status(skyWalkThread) == "suspended" then
		task.cancel(skyWalkThread)
	end

	cleanupBodyVelocity(bv, rootPart)

	return isSeaBeastOn() and isAlive(character, humanoid, rootPart)
end

local function isTargetSeaBossName(name: string): boolean
	local lower = string.lower(tostring(name))

	for _, target in ipairs(BEAST_TARGET_NAMES) do
		if string.find(lower, target, 1, true) then
			return true
		end
	end

	return false
end

local function findSeaBossModel(): Model?
	local folder = getBeastNpcsFolder()

	if not folder then
		return nil
	end

	for _, child in ipairs(folder:GetChildren()) do
		if isTargetSeaBossName(child.Name) then
			if child:IsA("Model") then
				return child
			elseif child:IsA("Humanoid") and child.Parent and child.Parent:IsA("Model") then
				return child.Parent
			end
		end
	end

	for _, descendant in ipairs(folder:GetDescendants()) do
		if isTargetSeaBossName(descendant.Name) then
			if descendant:IsA("Model") then
				return descendant
			elseif descendant:IsA("Humanoid") and descendant.Parent and descendant.Parent:IsA("Model") then
				return descendant.Parent
			end
		end
	end

	return nil
end

local function getBossHumanoid(model: Model?): Humanoid?
	if not model then
		return nil
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")

	if humanoid then
		return humanoid
	end

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("Humanoid") then
			return descendant
		end
	end

	return nil
end

-- Waits for the sea beast/serpent to spawn (spawn timeout slider).
local function waitForSeaBossSpawn(timeout: number): (Model?, Humanoid?)
	local bossModel = findSeaBossModel()
	local deadline = os.clock() + timeout

	while not bossModel and os.clock() < deadline and isSeaBeastOn() do
		bossModel = findSeaBossModel()
		task.wait(0.25)
	end

	if not bossModel then
		return nil, nil
	end

	return bossModel, getBossHumanoid(bossModel)
end

local function isBossRendered(bossModel: Model?): boolean
	if not bossModel or not bossModel.Parent then
		return false
	end

	local folder = getBeastNpcsFolder()

	if folder and not bossModel:IsDescendantOf(folder) then
		return false
	end

	local humanoid = getBossHumanoid(bossModel)

	if humanoid and humanoid.Health <= 0 then
		return false
	end

	for _, descendant in ipairs(bossModel:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Parent then
			return true
		end
	end

	return false
end

-- Waits for the boss to render after the character is back at the hold
-- (render timeout slider).
local function waitForBossRender(timeout: number, currentBoss: Model?): (Model?, Humanoid?)
	local deadline = os.clock() + timeout

	while os.clock() < deadline and isSeaBeastOn() do
		local boss = findSeaBossModel() or currentBoss

		if boss and isBossRendered(boss) then
			return boss, getBossHumanoid(boss)
		end

		task.wait(0.25)
	end

	return currentBoss, getBossHumanoid(currentBoss)
end

local function isBossStillActive(bossModel: Model?, bossHumanoid: Humanoid?): boolean
	if not bossModel or not bossModel.Parent then
		return false
	end

	local folder = getBeastNpcsFolder()

	if folder and not bossModel:IsDescendantOf(folder) then
		return false
	end

	if bossHumanoid then
		if not bossHumanoid.Parent or bossHumanoid.Health <= 0 then
			return false
		end
	end

	return true
end

local function waitUntilBossGone(bossModel: Model?, bossHumanoid: Humanoid?)
	if not bossModel then
		return
	end

	while isBossStillActive(bossModel, bossHumanoid) and isSeaBeastOn() do
		task.wait(0.5)
	end
end

-- Kill skills used at the hold. Each one has its own cooldown and receives
-- the CFrame of the serpent's RootPart.
local BEAST_SKILLS = {
	{ name = "Meteor Fury", cooldown = 45 },
	{ name = "Meteor Strike", cooldown = 15 },
}

local function getBossRootPart(bossModel: Model?): BasePart?
	if not bossModel then
		return nil
	end

	local rootPart = bossModel:FindFirstChild("RootPart")

	if rootPart and rootPart:IsA("BasePart") then
		return rootPart
	end

	local humanoidRootPart = bossModel:FindFirstChild("HumanoidRootPart")

	if humanoidRootPart and humanoidRootPart:IsA("BasePart") then
		return humanoidRootPart
	end

	local primaryPart = bossModel.PrimaryPart

	if primaryPart then
		return primaryPart
	end

	for _, child in ipairs(bossModel:GetChildren()) do
		if child:IsA("BasePart") then
			return child
		end
	end

	return nil
end

local function castBeastSkill(skillName: string, targetCFrame: CFrame)
	pcall(function()
		skillEvent:InvokeServer(skillName, {
			cf = targetCFrame,
		})
	end)
end

-- Keeps track of the current boss: reuses it while alive, looks it up again
-- when the reference dies/despawns, and only declares it gone after the
-- configured delay with no boss found.
local function resolveActiveBoss(
	currentModel: Model?,
	currentHumanoid: Humanoid?,
	findBoss: () -> Model?,
	goneDelay: () -> number,
	isActive: () -> boolean
): (Model?, Humanoid?, boolean)
	if isBossStillActive(currentModel, currentHumanoid) then
		return currentModel, currentHumanoid, true
	end

	local freshBoss = findBoss()

	if not freshBoss then
		local deadline = os.clock() + goneDelay()

		while os.clock() < deadline and isActive() do
			task.wait(0.5)
			freshBoss = findBoss()

			if freshBoss then
				break
			end
		end

		if not freshBoss then
			return nil, nil, false
		end
	end

	return freshBoss, getBossHumanoid(freshBoss), true
end

-- Flies to the serpent and attacks it with the equipped sword/melee.
local function attackBossWithCombat(
	character: Model,
	humanoid: Humanoid,
	rootPart: BasePart,
	bossModel: Model?,
	bossHumanoid: Humanoid?
)
	local MELEE_RANGE = 14
	local ATTACK_INTERVAL = 0.25
	local speed = getBeastSpeed()

	beastUnanchor(rootPart)
	equipMeleeTool(humanoid)

	local bv = createBodyVelocity(rootPart)
	local currentModel = bossModel
	local currentHumanoid = bossHumanoid
	local lastAttack = 0

	while isSeaBeastOn() and isAlive(character, humanoid, rootPart) do
		local activeModel, activeHumanoid, stillActive = resolveActiveBoss(
			currentModel,
			currentHumanoid,
			findSeaBossModel,
			getGoneDelay,
			isSeaBeastOn
		)

		if not stillActive or not activeModel then
			break
		end

		currentModel = activeModel
		currentHumanoid = activeHumanoid

		local bossRoot = getBossRootPart(currentModel)
		local bossPosition = bossRoot and bossRoot.Position or currentModel:GetPivot().Position
		local difference = bossPosition - rootPart.Position
		local distance = difference.Magnitude

		if distance > MELEE_RANGE then
			bv.Velocity = difference.Unit * speed
		else
			bv.Velocity = Vector3.zero

			if os.clock() - lastAttack >= ATTACK_INTERVAL then
				lastAttack = os.clock()
				performMeleeAttack(character, humanoid)
			end
		end

		RunService.Heartbeat:Wait()
	end

	cleanupBodyVelocity(bv, rootPart)
end

-- Spams the kill skills on the serpent until it dies or despawns. If the
-- current model reference stops being valid the serpent is looked up again,
-- and it only counts as gone after the "Gone Delay" passes with no serpent.
local function attackBoss(
	character: Model,
	humanoid: Humanoid,
	rootPart: BasePart,
	bossModel: Model?,
	bossHumanoid: Humanoid?
)
	if getSeaBeastKillMode() == "Kraken Blade (Sword)" then
		attackBossWithCombat(character, humanoid, rootPart, bossModel, bossHumanoid)
		return
	end

	local lastUsed = {}

	for _, skill in ipairs(BEAST_SKILLS) do
		lastUsed[skill.name] = -math.huge
	end

	local currentModel = bossModel
	local currentHumanoid = bossHumanoid

	while isSeaBeastOn() do
		local activeModel, activeHumanoid, stillActive = resolveActiveBoss(
			currentModel,
			currentHumanoid,
			findSeaBossModel,
			getGoneDelay,
			isSeaBeastOn
		)

		if not stillActive or not activeModel then
			return
		end

		currentModel = activeModel
		currentHumanoid = activeHumanoid

		local bossRoot = getBossRootPart(currentModel)
		local targetCFrame = bossRoot and bossRoot.CFrame or currentModel:GetPivot()

		local now = os.clock()

		for _, skill in ipairs(BEAST_SKILLS) do
			if now - lastUsed[skill.name] >= skill.cooldown then
				lastUsed[skill.name] = now
				castBeastSkill(skill.name, targetCFrame)
			end
		end

		task.wait(0.25)
	end
end

local function isKrakenOn(): boolean
	return not Library.Unloaded
		and Toggles.KrakenEnabled ~= nil
		and Toggles.KrakenEnabled.Value == true
end

-- Main hunting loop.
task.spawn(function()
	local shipWarned = false
	local lastAnchorSkyWalk = 0
	local anchorNotified = false

	while not Library.Unloaded do
	if not isSeaBeastOn() then
		if not isKrakenOn() then
			local _, _, rootPart = getCharacterParts()

			if rootPart and rootPart.Anchored then
				beastUnanchor(rootPart)
			end
		end

		task.wait(0.5)
		continue
	end

		-- Anchor account: stay at the hold keeping the boss loaded.
		if getSeaBeastRole() == "Anchor" then
			if not anchorNotified then
				anchorNotified = true
				notify("Sea Beast", "Anchor mode - staying at the hold. The Attacker account runs the hunt.", "anchor")
				Hooks.sendWebhookEvent("sea", "Sea Beast role", "Anchor mode - staying at the hold.")
			end

			local anchorCharacter, anchorHumanoid, anchorRootPart = getCharacterParts()

			if anchorCharacter and anchorHumanoid and anchorRootPart then
				beastAnchorAt(anchorRootPart, BEAST_HOLD)

				if os.clock() - lastAnchorSkyWalk >= BEAST_SKY_WALK_INTERVAL then
					lastAnchorSkyWalk = os.clock()
					beastUseSkyWalk(anchorCharacter, anchorHumanoid, anchorRootPart)
				end
			end

			task.wait(0.5)
			continue
		end

		anchorNotified = false

		local character, humanoid, rootPart = getCharacterParts()

		if not character or not humanoid or not rootPart then
			task.wait(0.5)
			continue
		end

		local cycleWait = math.max(1, beastSetting("SeaBeastCooldown", 5))

		-- Wait at the hold before starting a cycle when already there.
		if (rootPart.Position - BEAST_HOLD).Magnitude <= BEAST_HOLD_CHECK_RADIUS then
			beastAnchorAt(rootPart, BEAST_HOLD)
			task.wait(cycleWait)
		end

		if not isSeaBeastOn() or Library.Unloaded then
			continue
		end

		-- 1. Fly to the spawn point.
		if not beastFlyTo(character, humanoid, rootPart, BEAST_SPAWN) then
			task.wait(0.5)
			continue
		end

		beastAnchorAt(rootPart, BEAST_SPAWN)
		notify("Sea Beast", "At the spawn point - summoning the ship.", "navigation")

		if not updateShipSpawn("true") and not shipWarned then
			shipWarned = true
			notify("Sea Beast", "ShipEvents.Spawn was not found - summon the ship yourself.", "info")
		end

		-- 2. Wait for the boss to spawn.
		local spawnTimeout = math.max(1, beastSetting("SeaBeastSpawnTimeout", 30))
		local bossModel, bossHumanoid = waitForSeaBossSpawn(spawnTimeout)

		if Library.Unloaded or not isSeaBeastOn() then
			beastUnanchor(rootPart)
			continue
		end

		if not bossModel then
			notify("Sea Beast", "No sea beast/serpent spawned in time.", "info")
			updateShipSpawn("true")
		end

		-- 3. Fly back to the hold.
		local newCharacter, newHumanoid, newRootPart = getCharacterParts()

		if not newCharacter or not newHumanoid or not newRootPart then
			task.wait(0.5)
			continue
		end

		if not beastFlyTo(newCharacter, newHumanoid, newRootPart, BEAST_HOLD) then
			task.wait(0.5)
			continue
		end

		beastAnchorAt(newRootPart, BEAST_HOLD)

		-- 4. Wait at the hold, then attack until the serpent dies.
		if bossModel then
			notify("Sea Beast", "Boss detected - waiting at the hold.", "skull")

			Hooks.sendWebhookEvent("sea", "Sea Beast detected", ("Role: **%s** | Kill method: **%s**."):format(
				getSeaBeastRole(),
				getSeaBeastKillMode()
			))

			local renderTimeout = math.max(1, beastSetting("SeaBeastRenderTimeout", 20))
			waitForBossRender(renderTimeout, bossModel)

			-- The serpent can take a moment to show up at the hold, so wait the
			-- custom delay before checking anything.
			task.wait(getGoneDelay())

			local holdBoss = findSeaBossModel() or bossModel

			notify(
				"Sea Beast",
				getSeaBeastKillMode() == "Kraken Blade (Sword)"
					and "Sea serpent is alive - attacking with your sword/melee."
					or "Sea serpent is alive - casting the kill skills.",
				"sword"
			)

			local huntStartedAt = os.clock()

			attackBoss(newCharacter, newHumanoid, newRootPart, holdBoss, getBossHumanoid(holdBoss))

			notify("Sea Beast", "Boss is gone - starting the next cycle.", "check")

			Hooks.sendWebhookEvent("sea", "Sea Beast gone", ("Kill method: **%s** | Duration: **%ds**."):format(
				getSeaBeastKillMode(),
				math.floor(os.clock() - huntStartedAt)
			))
		end

		task.wait(cycleWait)
	end
end)

-- ==========================================
-- Kraken (Sea Events)
--
-- Kraken hunting loop (same logic as Sea Beast):
--   * anchors at HOLD, flies to SPAWN, summons the ship, and anchors while
--     waiting for the boss
--   * detects the boss in workspace.NPCs.Kraken
--   * returns to HOLD, anchors, waits for rendering, and uses the skills
--     (Meteor Fury 45s, Meteor Strike 15s) on RootPart until it dies/despawns
-- ==========================================

local KRAKEN_HOLD_UP = Vector3.new(-3599, 1000, 4622)
local KRAKEN_HOLD = Vector3.new(-3526, 203, 983)
local KRAKEN_SPAWN = Vector3.new(-3599, 40, 4622)

local KRAKEN_ARRIVE_TOLERANCE = 3
local KRAKEN_HOLD_CHECK_RADIUS = 15
local KRAKEN_SKY_WALK_INTERVAL = 2

local function krakenSetting(name: string, fallback: number): number
	local option = Options[name]
	local value = option and option.Value

	if type(value) == "number" then
		return value
	end

	return fallback
end

local function getKrakenRole(): string
	local roleOpt = Options.KrakenRole
	local val = roleOpt and roleOpt.Value

	if val == "Anchor" or val == "Stationary" then
		return "Anchor"
	end

	return "Attacker"
end

local function isKrakenAnchor(): boolean
	return getKrakenRole() == "Anchor"
end

local function getKrakenKillMode(): string
	return "Cyborg"
end

local function getKrakenGoneDelay(): number
	return math.max(1, krakenSetting("KrakenGoneDelay", 10))
end

local function getKrakenSpeed(): number
	local value = math.clamp(krakenSetting("KrakenSpeed", 60), 0, 100)
	return 20 + (value / 100) * 160
end

-- ==========================================
-- Sky Walk movement based on current fighting style.
local function krakenUseSkyWalk(character: Model, humanoid: Humanoid, rootPart: BasePart)
	if not isAlive(character, humanoid, rootPart) then
		return
	end

	pcall(function()
		local cyborg = Hooks.isCyborg()
        skillEvent:InvokeServer(cyborg and "Sky Walk2" or "Sky Walk", {
			char = character,
			cf = cyborg and CFrame.new(
        -3691.209716796875, 24.644231796264648, 442.32296752929688,
        0, 1, -0,
        0, -0, -1,
        -1, 0, -0
    ) or rootPart.CFrame,
		})
	end)
end

local function findKrakenModel(): Model?
	local folder = getBeastNpcsFolder()
	if not folder then
		return nil
	end

	local kraken = folder:FindFirstChild("Kraken")
	if kraken and kraken:IsA("Model") then
		return kraken
	end

	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") and string.find(string.lower(child.Name), "kraken", 1, true) then
			return child
		end
	end

	for _, descendant in ipairs(folder:GetDescendants()) do
		if descendant:IsA("Model") and string.find(string.lower(descendant.Name), "kraken", 1, true) then
			return descendant
		end
	end

	return nil
end

-- New Kraken helpers live in one table so they only take a single local
-- register in the main chunk (Luau allows 200 locals per chunk).
local KrakenExtras = {}

KrakenExtras.findMegalodonModel = function(): Model?
	local folder = getBeastNpcsFolder()
	if not folder then
		return nil
	end

	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") and string.find(string.lower(child.Name), "megalodon", 1, true) then
			return child
		end
	end

	for _, descendant in ipairs(folder:GetDescendants()) do
		if descendant:IsA("Model") and string.find(string.lower(descendant.Name), "megalodon", 1, true) then
			return descendant
		end
	end

	return nil
end

KrakenExtras.isMegalodonActive = function(): boolean
	local megalodon = KrakenExtras.findMegalodonModel()

	if not megalodon then
		return false
	end

	return isBossStillActive(megalodon, getBossHumanoid(megalodon))
end

KrakenExtras.anchorSpawn = Vector3.new(-3599, 55, 4638)
KrakenExtras.anchorShipRetryAt = 0
KrakenExtras.ensureAnchorShip = function()
	if not isKrakenOn() or not isKrakenAnchor() or Library.Unloaded then return end
	local ships = workspace:FindFirstChild("Ships")
	if not ships or ships:FindFirstChild(player.Name .. "Ship") then return end
	if os.clock() < KrakenExtras.anchorShipRetryAt then return end
	KrakenExtras.anchorShipRetryAt = os.clock() + 5
	updateShipSpawn("true")
end

-- Keep Sky Walk running independently during Anchor encounter waits.
KrakenExtras.startAnchorSkyWalk = function()
	return task.spawn(function()
		while isKrakenOn() and isKrakenAnchor() and not Library.Unloaded do
			local character, humanoid, rootPart = getCharacterParts()
			if character and humanoid and rootPart then
				krakenUseSkyWalk(character, humanoid, rootPart)
				KrakenExtras.ensureAnchorShip()
			end
			task.wait(KRAKEN_SKY_WALK_INTERVAL)
		end
	end)
end

KrakenExtras.waitForMegalodonGone = function(timeout: number, keepWaiting: (() -> boolean)?): boolean
	local deadline = os.clock() + timeout

	while os.clock() < deadline and isKrakenOn() and not Library.Unloaded do
		if keepWaiting and not keepWaiting() then
			return false
		end

		if not KrakenExtras.isMegalodonActive() then
			return true
		end

		task.wait(0.5)
	end

	return not KrakenExtras.isMegalodonActive()
end


local function waitForKrakenSpawn(timeout: number): (Model?, Humanoid?, boolean)
	local krakenModel = findKrakenModel()
	local deadline = os.clock() + timeout

	while not krakenModel and os.clock() < deadline and isKrakenOn() do
		krakenModel = findKrakenModel()

		if krakenModel then
			break
		end

		-- A Megalodon spawned instead of the Kraken. Stop waiting so the
		-- caller can leave the area and let it despawn.
		if KrakenExtras.isMegalodonActive() then
			return nil, nil, true
		end

		task.wait(0.25)
	end

	if not krakenModel then
		return nil, nil, false
	end

	return krakenModel, getBossHumanoid(krakenModel), false
end

local function isKrakenRendered(krakenModel: Model?): boolean
	if not krakenModel or not krakenModel.Parent then
		return false
	end

	local folder = getBeastNpcsFolder()
	if folder and not krakenModel:IsDescendantOf(folder) then
		return false
	end

	local humanoid = getBossHumanoid(krakenModel)
	if humanoid and humanoid.Health <= 0 then
		return false
	end

	local rootPart = krakenModel:FindFirstChild("RootPart")
	if rootPart and rootPart:IsA("BasePart") and rootPart.Parent then
		return true
	end

	for _, descendant in ipairs(krakenModel:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Parent then
			return true
		end
	end

	return false
end

local function waitForKrakenRender(timeout: number, currentKraken: Model?): (Model?, Humanoid?)
	local deadline = os.clock() + timeout

	while os.clock() < deadline and isKrakenOn() do
		local kraken = findKrakenModel() or currentKraken

		if kraken and isKrakenRendered(kraken) then
			return kraken, getBossHumanoid(kraken)
		end

		task.wait(0.25)
	end

	return currentKraken, getBossHumanoid(currentKraken)
end

local function getKrakenTargetPart(krakenModel: Model?): BasePart?
	if not krakenModel then
		return nil
	end

	local rootPart = krakenModel:FindFirstChild("RootPart")
	if rootPart and rootPart:IsA("BasePart") then
		return rootPart
	end

	return getBossRootPart(krakenModel)
end

local function krakenFlyTo(
	character: Model,
	humanoid: Humanoid,
	rootPart: BasePart,
	target: Vector3
): boolean
	beastUnanchor(rootPart)

	local bv = createBodyVelocity(rootPart)
	local speed = getKrakenSpeed()
	local flying = true

	local skyWalkThread = nil

	do
		skyWalkThread = task.spawn(function()
			while flying and isKrakenOn() and isKrakenAnchor() and isAlive(character, humanoid, rootPart) do
				krakenUseSkyWalk(character, humanoid, rootPart)
				task.wait(KRAKEN_SKY_WALK_INTERVAL)
			end
		end)
	end

	while flying and isKrakenOn() and isAlive(character, humanoid, rootPart) do
		local difference = target - rootPart.Position

		if difference.Magnitude <= KRAKEN_ARRIVE_TOLERANCE then
			break
		end

		bv.Velocity = difference.Unit * speed

		RunService.Heartbeat:Wait()
	end

	flying = false

	if skyWalkThread and coroutine.status(skyWalkThread) == "suspended" then
		task.cancel(skyWalkThread)
	end

	cleanupBodyVelocity(bv, rootPart)

	local arrived = isKrakenOn() and isAlive(character, humanoid, rootPart)
		and (rootPart.Position - target).Magnitude <= KRAKEN_ARRIVE_TOLERANCE
	if arrived then
		beastAnchorAt(rootPart, target)
	end
	return arrived
end


-- Cyborg kill method: casts "Missle Shower" on the Kraken's current CFrame
-- while the character waits anchored at the hold.
local KRAKEN_CYBORG_INTERVAL = 2

local function attackKrakenWithCyborg(
	character: Model,
	humanoid: Humanoid,
	rootPart: BasePart,
	krakenModel: Model?,
	krakenHumanoid: Humanoid?
)
	local currentModel = krakenModel
	local currentHumanoid = krakenHumanoid

	while isKrakenOn() and isAlive(character, humanoid, rootPart) do
		local activeModel, activeHumanoid, stillActive = resolveActiveBoss(
			currentModel,
			currentHumanoid,
			findKrakenModel,
			getKrakenGoneDelay,
			isKrakenOn
		)

		if not stillActive or not activeModel then
			return
		end

		currentModel = activeModel
		currentHumanoid = activeHumanoid

		local targetPart = getKrakenTargetPart(currentModel)
		local targetCFrame = targetPart and targetPart.CFrame or currentModel:GetPivot()

		pcall(function()
			skillEvent:InvokeServer("Missle Shower", targetCFrame)
		end)

		task.wait(KRAKEN_CYBORG_INTERVAL)
	end
end

local function attackKraken(
	character: Model,
	humanoid: Humanoid,
	rootPart: BasePart,
	krakenModel: Model?,
	krakenHumanoid: Humanoid?
)
	attackKrakenWithCyborg(character, humanoid, rootPart, krakenModel, krakenHumanoid)
end

-- Resolve the nearest rendered, living Kraken by its actual model.
KrakenExtras.nearby = function(position: Vector3): Model?
	local folder = getBeastNpcsFolder()
	local best, distance = nil, 1000
	if not folder then return nil end
	for _, model in ipairs(folder:GetDescendants()) do
		if model:IsA("Model") and string.find(string.lower(model.Name), "kraken", 1, true) then
			local hum = getBossHumanoid(model)
			local part = getKrakenTargetPart(model)
			if hum and hum.Health > 0 and part and isBossStillActive(model, hum) then
				local d = (part.Position - position).Magnitude
				if d <= distance then best, distance = model, d end
			end
		end
	end
	return best
end

-- Keep Attacker Sky Walk active independently of travel and combat.
task.spawn(function()
	while not Library.Unloaded do
		if isKrakenOn() and not isKrakenAnchor() then
			local character, humanoid, rootPart = getCharacterParts()
			if character and humanoid and rootPart and isAlive(character, humanoid, rootPart) then
				krakenUseSkyWalk(character, humanoid, rootPart)
			end
			task.wait(KRAKEN_SKY_WALK_INTERVAL)
		else
			task.wait(0.25)
		end
	end
end)

-- Main Kraken hunting loop.
task.spawn(function()
	local shipWarned = false

	while not Library.Unloaded do
		if not isKrakenOn() then


			if not isSeaBeastOn() then
				local _, _, rootPart = getCharacterParts()

				if rootPart and rootPart.Anchored then
					beastUnanchor(rootPart)
				end
			end

			task.wait(0.5)
			continue
		end

		local character, humanoid, rootPart = getCharacterParts()

		if not character or not humanoid or not rootPart then
			task.wait(0.5)
			continue
		end

		local cycleWait = math.max(1, krakenSetting("KrakenCooldown", 5))

		-- ==========================================
		-- ANCHOR MODE: travels to KrakenExtras.anchorSpawn and waits; when a Kraken is
		-- detected, moves to KRAKEN_HOLD_UP and waits; when it disappears,
		-- returns to KrakenExtras.anchorSpawn and repeats until disabled. Anchor never attacks.
		-- ==========================================
				if isKrakenAnchor() then
					-- 1. Travel to KrakenExtras.anchorSpawn if not already there.
					if (rootPart.Position - KrakenExtras.anchorSpawn).Magnitude > KRAKEN_HOLD_CHECK_RADIUS then
						notify("Kraken", "Anchor mode - flying to Kraken Hold.", "navigation")
						if not krakenFlyTo(character, humanoid, rootPart, KrakenExtras.anchorSpawn) then
							task.wait(0.5)
							continue
						end
					end

					character, humanoid, rootPart = getCharacterParts()
					if not character or not humanoid or not rootPart then
						task.wait(0.5)
						continue
					end

					beastAnchorAt(rootPart, KrakenExtras.anchorSpawn)
					KrakenExtras.ensureAnchorShip()

					-- Stay anchored while waiting for a Kraken, keeping Sky Walk active.
					local krakenModel = findKrakenModel()
					local lastSkyWalk = 0
					local megalodonWarned = false

					while isKrakenOn() and isKrakenAnchor() and not Library.Unloaded and not krakenModel do
						-- Do not stay at the spawn while a Megalodon is there: move
						-- up so it can despawn, then return and keep waiting.
						if KrakenExtras.isMegalodonActive() then
							if not megalodonWarned then
								megalodonWarned = true
								notify("Kraken", "Megalodon detected - moving up until it despawns.", "alert-triangle")
							end

							local megaCharacter, megaHumanoid, megaRootPart = getCharacterParts()
							if megaCharacter and megaHumanoid and megaRootPart then
								krakenFlyTo(megaCharacter, megaHumanoid, megaRootPart, KRAKEN_HOLD_UP)

								local _, _, upRootPart = getCharacterParts()
								if upRootPart then
									beastAnchorAt(upRootPart, KRAKEN_HOLD_UP)
								end
							end

							local megalodonTimeout = math.max(30, krakenSetting("KrakenMegalodonTimeout", 120))
							local skyThread = KrakenExtras.startAnchorSkyWalk()
							KrakenExtras.waitForMegalodonGone(megalodonTimeout, isKrakenAnchor)
							if coroutine.status(skyThread) ~= "dead" then
								task.cancel(skyThread)
							end
							lastSkyWalk = os.clock()

							local backCharacter, backHumanoid, backRootPart = getCharacterParts()
							if backCharacter and backHumanoid and backRootPart and isKrakenAnchor() and isKrakenOn() then
								krakenFlyTo(backCharacter, backHumanoid, backRootPart, KrakenExtras.anchorSpawn)

								local _, _, spawnRootPart = getCharacterParts()
								if spawnRootPart then
									beastAnchorAt(spawnRootPart, KrakenExtras.anchorSpawn)
								end
							end

							lastSkyWalk = 0
						else
							megalodonWarned = false
						end

						local curChar, curHum, curRoot = getCharacterParts()
						if curChar and curHum and curRoot then
							beastAnchorAt(curRoot, KrakenExtras.anchorSpawn)
							KrakenExtras.ensureAnchorShip()

							if os.clock() - lastSkyWalk >= KRAKEN_SKY_WALK_INTERVAL then
								lastSkyWalk = os.clock()
								krakenUseSkyWalk(curChar, curHum, curRoot)
							end
						end

						krakenModel = findKrakenModel()
						task.wait(0.25)
					end

					if not isKrakenOn() or Library.Unloaded then


						local _, _, curRoot = getCharacterParts()
						if curRoot and not isSeaBeastOn() then
							beastUnanchor(curRoot)
						end
						continue
					end

					if not isKrakenAnchor() then
						continue
					end

					-- 2. Kraken detected: move up to KRAKEN_HOLD_UP.
					character, humanoid, rootPart = getCharacterParts()
					if not character or not humanoid or not rootPart then
						task.wait(0.5)
						continue
					end

					notify("Kraken", "Kraken detected - moving up to Kraken Hold Up.", "arrow-up")

					if not krakenFlyTo(character, humanoid, rootPart, KRAKEN_HOLD_UP) then
						task.wait(0.5)
						continue
					end

					character, humanoid, rootPart = getCharacterParts()
					if not character or not humanoid or not rootPart then
						task.wait(0.5)
						continue
					end

					beastAnchorAt(rootPart, KRAKEN_HOLD_UP)

					-- 3. Wait for rendering / gone delay while maintaining the anchor and Sky Walk.
					local renderTimeout = math.max(1, krakenSetting("KrakenRenderTimeout", 20))
					local skyThread = KrakenExtras.startAnchorSkyWalk()
					waitForKrakenRender(renderTimeout, krakenModel)
					if coroutine.status(skyThread) ~= "dead" then
						task.cancel(skyThread)
					end
					lastSkyWalk = os.clock()

					local goneDeadline = os.clock() + getKrakenGoneDelay()
					while os.clock() < goneDeadline and isKrakenOn() and isKrakenAnchor() do
						local waitChar, waitHum, waitRoot = getCharacterParts()
						if waitChar and waitHum and waitRoot then
							beastAnchorAt(waitRoot, KRAKEN_HOLD_UP)
							KrakenExtras.ensureAnchorShip()

							if os.clock() - lastSkyWalk >= KRAKEN_SKY_WALK_INTERVAL then
								lastSkyWalk = os.clock()
								krakenUseSkyWalk(waitChar, waitHum, waitRoot)
							end
						end
						task.wait(0.25)
					end

					-- Anchor never attacks; it only keeps the Kraken loaded.
					local holdKraken = findKrakenModel() or krakenModel
					if holdKraken and isBossStillActive(holdKraken, getBossHumanoid(holdKraken)) then
						Hooks.sendWebhookEvent("sea", "Kraken detected", "Anchor mode - staying anchored while the Attacker attacks.")
					end

					-- 4. Kraken sumiu: volta para KrakenExtras.anchorSpawn.
					if isKrakenOn() and not Library.Unloaded then
						local retChar, retHum, retRoot = getCharacterParts()
						if retChar and retHum and retRoot then
							notify("Kraken", "Kraken gone - returning to Kraken Hold.", "corner-down-left")
							if krakenFlyTo(retChar, retHum, retRoot, KrakenExtras.anchorSpawn) then
								local _, _, finalRoot = getCharacterParts()
								if finalRoot then
									beastAnchorAt(finalRoot, KrakenExtras.anchorSpawn)
								end
							end
						end
					end

					task.wait(0.25)
					continue
				end

		-- ==========================================
		-- STANDARD MODE (Attacker): complete cycle traveling to the spawn,
		-- returning to the hold, and attacking.
		-- ==========================================
		if not krakenFlyTo(character, humanoid, rootPart, KRAKEN_HOLD) then continue end
		task.wait(cycleWait)
		if not isKrakenOn() or isKrakenAnchor() then continue end
		if not krakenFlyTo(character, humanoid, rootPart, KRAKEN_SPAWN) then continue end
		notify("Kraken", "At SPAWN - summoning boat.", "navigation")
		if not updateShipSpawn("true") then
			task.wait(1)
			continue
		end
		local krakenModel, _, megalodonBlocked = waitForKrakenSpawn(math.max(1, krakenSetting("KrakenSpawnTimeout", 30)))
		-- Same trigger toggles the boat off, including failed spawn attempts.
		updateShipSpawn("true")
		task.wait(2)
		updateShipSpawn("true")
		if not isKrakenOn() or isKrakenAnchor() then continue end
		local newCharacter, newHumanoid, newRootPart = getCharacterParts()
		if not newRootPart or not krakenFlyTo(newCharacter, newHumanoid, newRootPart, KRAKEN_HOLD) then continue end
		if megalodonBlocked then
			KrakenExtras.waitForMegalodonGone(120)
			continue
		end
		if not krakenModel then continue end
		local deadline = os.clock() + math.max(1, krakenSetting("KrakenRenderTimeout", 30))
		local target = nil
		while isKrakenOn() and not isKrakenAnchor() and os.clock() < deadline do
			target = KrakenExtras.nearby(newRootPart.Position)
			if target then break end
			task.wait(0.25)
		end
		if not target or not isKrakenOn() or isKrakenAnchor() then continue end
		newCharacter, newHumanoid, newRootPart = getCharacterParts()
		if not newRootPart then continue end
		target = KrakenExtras.nearby(newRootPart.Position)
		if target and isKrakenOn() and not isKrakenAnchor() then
			attackKraken(newCharacter, newHumanoid, newRootPart, target, getBossHumanoid(target))
		end

		task.wait(cycleWait)
	end
end)

-- ==========================================
-- LocalPlayer implementation
-- ==========================================
-- Keep this implementation inside the spawned closure so its locals do not
-- consume registers in the already-large top-level chunk.
task.spawn(function()
	local hakiEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Haki")
	local busoBarCache: IntConstrainedValue? = nil
	local lastTrigger = 0
	local triggerCooldown = 1.5

	local function isAutoHakiOn(): boolean
		return not Library.Unloaded
			and Toggles.AutoHaki ~= nil
			and Toggles.AutoHaki.Value == true
	end

	local function getBusoBar(): IntConstrainedValue?
		if busoBarCache and busoBarCache.Parent then
			return busoBarCache
		end

		local statsFolder = ReplicatedStorage:FindFirstChild("Stats" .. player.Name)
		local bar = statsFolder and statsFolder:FindFirstChild("BusoBar")

		if bar and bar:IsA("IntConstrainedValue") then
			busoBarCache = bar
			return bar
		end

		return nil
	end

	while not Library.Unloaded do
		if not isAutoHakiOn() then
			task.wait(0.3)
			continue
		end

		local character, humanoid = getCharacterParts()
		local busoBar = getBusoBar()

		if character and humanoid and busoBar
			and busoBar.MaxValue > 0
			and busoBar.Value >= busoBar.MaxValue
			and os.clock() - lastTrigger >= triggerCooldown then
			lastTrigger = os.clock()
			pcall(function()
				hakiEvent:FireServer("Buso")
			end)
		end

		task.wait(0.25)
	end
end)

Library:OnUnload(function()
	unanchorCharacter()

	for name in pairs(islandEspEntries) do
		destroyIslandEspEntry(name)
	end

	if activeFishingTool then
		pcall(function()
			activeFishingTool:Deactivate()
		end)

		activeFishingTool = nil
	end

	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rootPart then
		local bv = rootPart:FindFirstChildOfClass("BodyVelocity")
		if bv then
			bv:Destroy()
		end
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.AssemblyAngularVelocity = Vector3.zero
	end
	print("Unloaded!")
end)

-- Misc and UI Settings additions
 do
    local misc = Tabs["Misc"]:AddRightGroupbox("Performance", 130)
    local lighting = game:GetService("Lighting")
    local original = {}
    local overlay
    local function restore()
        for obj, props in pairs(original) do
            for key, value in pairs(props) do pcall(function() obj[key] = value end) end
        end
        table.clear(original)
    end
    local function change(obj, key, value)
        local ok, old = pcall(function() return obj[key] end)
        if not ok then return end
        original[obj] = original[obj] or {}
        if original[obj][key] == nil then original[obj][key] = old end
        pcall(function() obj[key] = value end)
    end
    misc:AddToggle("MiscFPSBoost", {Text="FPS Boost", Default=false, Callback=function(v)
        if not v then restore(); return end
        change(lighting, "GlobalShadows", false)
        for _, obj in ipairs(lighting:GetChildren()) do
            if obj:IsA("PostEffect") then change(obj, "Enabled", false) end
        end
    end})
    local function clearOverlay()
        if overlay then overlay:Destroy(); overlay = nil end
    end
    misc:AddDropdown("MiscScreenMode", {Text="Screen Mode", Values={"Normal","White Screen","Black Screen"}, Default="Normal", Callback=function(v)
        clearOverlay()
        if v == "Normal" then return end
        local gui = player:FindFirstChildOfClass("PlayerGui")
        if not gui then return end
        overlay = Instance.new("ScreenGui")
        overlay.Name = "HexagonScreenOverlay"
        overlay.IgnoreGuiInset = true
        overlay.ResetOnSpawn = false
        overlay.DisplayOrder = -1
        local frame = Instance.new("Frame")
        frame.Size = UDim2.fromScale(1,1)
        frame.BorderSizePixel = 0
        frame.BackgroundColor3 = v == "White Screen" and Color3.new(1,1,1) or Color3.new(0,0,0)
        frame.Parent = overlay
        overlay.Parent = gui
    end})
    local monitor
    local frames, elapsed, fps = 0, 0, 0
    misc:AddToggle("MiscPerformanceMonitor", {Text="Performance Monitor", Default=false, Callback=function(v)
        if monitor then monitor:Disconnect(); monitor = nil end
        if not v then return end
        frames, elapsed, fps = 0, 0, 0
        monitor = RunService.Heartbeat:Connect(function(dt)
            frames += 1; elapsed += dt
            if elapsed >= 1 then fps = math.floor(frames / elapsed + 0.5); frames, elapsed = 0, 0 end
        end)
    end})
    misc:AddButton("Performance Snapshot", function()
        local ok, memory = pcall(function() return game:GetService("Stats"):GetTotalMemoryUsageMb() end)
        notify("Performance", string.format("FPS: %s | Memory: %s", fps > 0 and tostring(fps) or "N/A", ok and string.format("%.1f MB", memory) or "N/A"), "info")
    end)
    Library:OnUnload(function() restore(); clearOverlay(); if monitor then monitor:Disconnect() end end)
end

do
    local menu = Tabs["UI Settings"]:AddLeftGroupbox("Menu", 160)
    menu:AddDropdown("DPIDropdown", {Text="DPI Scale", Values={"50%","75%","100%","125%"}, Default="100%", Callback=function(v) Library:SetDPIScale(tonumber(v:gsub("%%", ""))) end})
    menu:AddDropdown("MenuKeybind", {Text="Menu Key", Values={"RightControl","RightShift","Insert"}, Default="RightControl", Callback=function(v) Library:SetKey(Enum.KeyCode[v]) end})
    local function stop()
        for id, toggle in pairs(Toggles) do
            if toggle.Value == true then pcall(function() toggle:SetValue(false) end) end
        end
        if Hooks.stopIslandTeleport then pcall(Hooks.stopIslandTeleport) end
        if Hooks.stopCFrameSpeed then pcall(Hooks.stopCFrameSpeed) end
        if Options.MiscScreenMode then Options.MiscScreenMode:SetValue("Normal") end
    end
    menu:AddButton("Emergency Stop / Unload", function() stop(); Library:Unload() end)
    menu:AddButton("Unload", function() Library:Unload() end)
    local config = Tabs["UI Settings"]:AddRightGroupbox("Configuration", 160)
    local defaults = {}
    for id, option in pairs(Options) do
        defaults[id] = type(option.Value) == "table" and table.clone(option.Value) or option.Value
    end
    config:AddDropdown("ConfigProfile", {Text="Profile", Values={"Default","Profile 2","Profile 3"}, Default="Default"})
    local function path()
        local profile = Options.ConfigProfile.Value
        return profile == "Default" and "Hexagon-Puppyware.json" or "Hexagon-" .. profile:gsub(" ", "-") .. ".json"
    end
    local function apply(data)
        assert(type(data) == "table", "Invalid configuration")
        for id, value in pairs(data) do
            local option = Options[id]
            if option and not Toggles[id] and id ~= "MiscWebhookUrl" and id ~= "ConfigProfile" and type(value) == type(option.Value) then
                pcall(function() option:SetValue(value) end)
            end
        end
        -- Do not automatically start gameplay tasks from saved profiles.
    end
    config:AddButton("Save Config", function()
        local ok, err = pcall(function()
            local data = {}
            for id, option in pairs(Options) do
                if id ~= "MiscWebhookUrl" and id ~= "ConfigProfile" and not Toggles[id] then data[id] = option.GetValue and option:GetValue() or option.Value end
            end
            writefile(path(), HttpService:JSONEncode(data))
        end)
        notify("Configuration", ok and "Saved." or tostring(err), ok and "check" or "x")
    end)
    local function load()
        local ok, err = pcall(function() apply(HttpService:JSONDecode(readfile(path()))) end)
        notify("Configuration", ok and "Loaded settings." or tostring(err), ok and "check" or "x")
    end
    config:AddButton("Load Config", load)
    config:AddButton("Reset Settings", function() stop(); apply(defaults); notify("Configuration", "Settings reset.", "check") end)
    config:AddToggle("ConfigAutoLoad", {Text="Auto Load Config", Default=false, Callback=function(v)
        local ok = pcall(function() writefile("Hexagon-autoload.json", HttpService:JSONEncode({enabled=v, profile=Options.ConfigProfile.Value})) end)
        if not ok then notify("Configuration", "Could not save auto-load preference.", "x") end
    end})
    pcall(function()
        local data = HttpService:JSONDecode(readfile("Hexagon-autoload.json"))
        if data.enabled == true then
            if table.find(Options.ConfigProfile.Values, data.profile) then Options.ConfigProfile:SetValue(data.profile) end
            Options.ConfigAutoLoad:SetValue(true)
            load()
        end
    end)
end
Library:Open()

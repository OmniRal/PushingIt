-- OmniRal

local MainMenuUI = {}

-- main comment

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Services
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
--local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Modules
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local Remotes = require(ReplicatedStorage.Source.Pronghorn.Remotes)
local PlayerInfo = require(StarterPlayer.StarterPlayerScripts.Source.Other.PlayerInfo)

local SharedGlobalValues = require(ReplicatedStorage.Source.SharedModules.Top.SharedGlobalValues)
local BasicInteractions = require(ReplicatedStorage.Source.ClientModules.UI.Components.BasicInteractions)
local ToggleSwitch = require(ReplicatedStorage.Source.ClientModules.UI.Components.ToggleSwitch)
local DragSlider = require(ReplicatedStorage.Source.ClientModules.UI.Components.DragSlider)
local ColorPalette = require(ReplicatedStorage.Source.SharedModules.Info.ColorPalette)
local UI_Info = require(ReplicatedStorage.Source.ClientModules.UI.UI_Info)
local Utility = require(ReplicatedStorage.Source.SharedModules.General.Utility)
local Util_UI = require(ReplicatedStorage.Source.SharedModules.General.Utility.UI)

local TrophyInfo = require(ReplicatedStorage.Source.SharedModules.Info.TrophyInfo)
local StickerInfo = require(ReplicatedStorage.Source.SharedModules.Info.StickerInfo)
local NPCInfo

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Constants
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local MENU_ON_POSITION = UDim2.fromScale(0.5, 0.5)
local MENU_OFF_POSITION = UDim2.fromScale(0.5, 0.7)

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Types & Remotes
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

type TabType = "Shop" | "Stats" | "Skills" | "Settings"

local DataService = Remotes.Client.DataService
local ShopService = Remotes.Client.ShopService

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Variables
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--local LocalPlayer = Players.LocalPlayer

local CurrentTab = "Shop"

local Menu: any?
local Base: any?
local MenuButton: any?
local Tabs: {[string]: ImageButton} = {}

local Assets = ReplicatedStorage.Assets
local UISounds = Assets.Sounds.UISounds

local AnimTime = UI_Info.BaseAnimTime

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Private Functions
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function UpdateStuffItemVisuals(Item: ImageButton, Icon: GuiLabel, BaseSize: UDim2, ItemDestination: {string})
	local Hover, Pressed = Item:GetAttribute("Hover") :: boolean, Item:GetAttribute("Pressed") :: boolean
	
	if not Hover or not Pressed then
		Icon.Size = BaseSize
		
	elseif Hover and not Pressed then
		Icon.Size = UDim2.fromScale(BaseSize.X.Scale * 1.1, BaseSize.Y.Scale * 1.1)

	elseif Hover and Pressed then
		Icon.Size = UDim2.fromScale(BaseSize.X.Scale * 0.75, BaseSize.Y.Scale * 0.75)

	end

	if not Item:GetAttribute("New") then return end
	Item:SetAttribute("New", false)
	DataService:RequestNotNew(ItemDestination)
end

local function UpdateBase()
	if not Tabs[CurrentTab] then return end
	local Tab = Tabs[CurrentTab]
	local Color = Tab.BackgroundColor3
	local Num = Tab:GetAttribute("TabNum")

	-- Figure out the length of the black bar below the tabs
	local LeftLength = 0.25 * (Num - 1)
	local RightLength = 1 - (0.25 * Num)

	if LeftLength <= 0 then
		Base.LeftBar.Visible = false
	else
		Base.LeftBar.Visible = true
		Base.LeftBar.Size = UDim2.new(LeftLength, -3 + (Num - 2), 0, 0)
	end

	if RightLength <= 0. then
		Base.RightBar.Visible = false
	else
		Base.RightBar.Visible = true
		Base.RightBar.Size = UDim2.new(RightLength, -1 - (Num - 1), 0, 0)
	end

	-- Update the background color
	Base.Gradient.Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color),
		ColorSequenceKeypoint.new(0.5, ColorPalette.JetWhite.RGB),
		ColorSequenceKeypoint.new(1, ColorPalette.JetWhite.RGB)
	}

	-- Update which window is open
	for _, Window in Base.Tabs:GetChildren() do
		if not Window then continue end
		Window.Visible = Window.Name == CurrentTab
	end
end

-- Set all tabs to OFF, except a specific one; can also use a different dictionary
local function TurnOffTabs(Except: ImageButton, List: {[string]: any}?)
	local ThisList = List or Tabs

	for _, Tab in ThisList do
		if not Tab then continue end
		if Tab == Except then continue end
		Tab:SetAttribute("On", false)
	end
end

local function UpdateMenuButtonVisuals()
	if not Menu or not MenuButton then return end
	local Hover, Pressed, On, Locked = MenuButton.Button:GetAttribute("Hover"), MenuButton.Button:GetAttribute("Pressed"), MenuButton.Button:GetAttribute("On"), MenuButton.Button:GetAttribute("Locked")

	if not Locked then
		if not Hover and not Pressed then
			MenuButton.Container.Icon.Size = UDim2.fromScale(0.7, 0.7)
		elseif Hover and not Pressed then
			MenuButton.Container.Icon.Size = UDim2.fromScale(0.8, 0.8)
			UISounds.Hover:Play()
		elseif Pressed then
			MenuButton.Container.Icon.Size = UDim2.fromScale(0.5, 0.5)
			UISounds.Pressed:Play()
		end
	end

	if not On then
		for x = 1, 3 do MenuButton.Container.Icon["Line" .. x].BackgroundColor3 = ColorPalette.DarkGrey.RGB end
	else
		MenuButton.Container.Icon.Line1.BackgroundColor3 = ColorPalette.OmniBlotGreen2.RGB
		MenuButton.Container.Icon.Line2.BackgroundColor3 = ColorPalette.OmniBlotBlue2.RGB
		MenuButton.Container.Icon.Line3.BackgroundColor3 = ColorPalette.OmniBlotRed2.RGB
	end

	Menu:SetAttribute("On", MenuButton.Button:GetAttribute("On"))
end

-- Hover, Pressed and On changes for the tab buttons
local function UpdateTabVisuals(Tab: ImageButton, CopyTab: ImageButton)
	if not Tab or not CopyTab then return end

	local Cover = Tab:FindFirstChild("Cover")
	if not Cover then return end

	local On, Hover, Pressed = Tab:GetAttribute("On"), Tab:GetAttribute("Hover"), Tab:GetAttribute("Pressed")
	
	Cover.Visible = false

	if On then
		CurrentTab = Tab.Name

		Tab.Size = UDim2.new(0.25, -3, 1, 0)
		Cover.Visible = false

		UpdateBase()
		TurnOffTabs(Tab)

	else
		Cover.Visible = true

		if not Hover and not Pressed then
			Tab.Size = UDim2.new(0.25, -3, 0.8, 0)
			Cover.BackgroundTransparency = 0.75
			
		elseif Hover and not Pressed then
			Tab.Size = UDim2.new(0.25, -3, 0.9, 0)
			Cover.BackgroundTransparency = 0.85
			UISounds.Hover:Play()

		else -- Hover and Pressed
			Tab.Size = UDim2.new(0.25, -3, 0.6, 0)
			Cover.BackgroundTransparency = 0.65
			UISounds.Pressed:Play()
		end
	end

	CopyTab.Size = Tab.Size
end

local function UpdateSubTabVisuals(_, Tab: any, Window: any?)
	local On, Hover, Pressed = Tab.Click:GetAttribute("On"), Tab.Click:GetAttribute("Hover"), Tab.Click:GetAttribute("Pressed")
	
	Tab.Frame.BackgroundTransparency = if On then 0.25 else 0.75
	Tab.Frame.Label.TextTransparency = if On then 0.5 else 0.75
	Tab.Frame.Stroke.Transparency = if On then 0.5 else 0.75

	if not Hover and not Pressed then
		Tab.Frame.Label.Size = UDim2.fromScale(0.9, 0.9)

	elseif Hover and not Pressed then
		Tab.Frame.Label.Size = UDim2.fromScale(1, 1)
		UISounds.Hover:Play()

	elseif Pressed then
		Tab.Frame.Label.Size = UDim2.fromScale(0.6, 0.6)
		UISounds.Pressed:Play()
	end

	-- Update which window is opened
	if not Window then return end
	Window.Visible = On
end

-- Hover, Pressed, Locked and On changes for the plus button that adds a skill point to the respective skill
local function UpdatePlusSkillButtonVisuals(Plus: any)
	local Hover, Pressed, Locked = Plus:GetAttribute("Hover"), Plus:GetAttribute("Pressed"), Plus:GetAttribute("Locked")
	
	if not Locked then
		Plus.Icon.ImageTransparency = 0
		Plus.Icon.ImageColor3 = ColorPalette.OmniBlotDarkRed.RGB

		if not Hover and not Pressed then
			Plus.Icon.Size = UDim2.fromScale(0.9, 0.9)

		elseif Hover and not Pressed then
			Plus.Icon.Size = UDim2.fromScale(1, 1)

		else
			Plus.Icon.Size = UDim2.fromScale(0.6, 0.6)
		end

	else
		Plus.Icon.ImageTransparency = 0.75
		Plus.Icon.Size = UDim2.fromScale(0.9, 0.9)
		Plus.Icon.ImageColor3 = ColorPalette.JetBlack.RGB
	end
end

local function TestViewportDummy()
	if not Menu then return end

	local Frame = Menu.Base.Tabs.Stuff:FindFirstChild("Frame")
	if not Frame then return end

	local Dummy = ReplicatedStorage.Assets.Other.AnimDummy:Clone()
	Dummy:PivotTo(CFrame.new(0, 0, 0))
	Dummy.Parent = Frame.Viewport.WorldModel

	local NewCam = Instance.new("Camera")
	NewCam.CFrame = CFrame.new(0, 0, 10)
	NewCam.Parent = Frame.Viewport

	local NewAnim = Instance.new("Animation")
	NewAnim.AnimationId = "rbxassetid://" .. 136393663879299
	local NewTrack = Dummy.AnimationController.Animator:LoadAnimation(NewAnim)
	NewTrack.Looped = true
	NewTrack:Play()

	Frame.Viewport.CurrentCamera = NewCam
end

local function SetupBasics()
	if not Menu then return end

	Menu:SetAttribute("On", false)
	local MenuTween: any

	Menu:GetAttributeChangedSignal("On"):Connect(function()
		local GoalPosition, GoalTransparency, Direction = MENU_ON_POSITION, 0, Enum.EasingDirection.Out

		if not Menu:GetAttribute("On") then
			GoalPosition = MENU_OFF_POSITION
			GoalTransparency = 1
			Direction = Enum.EasingDirection.In
			UISounds.Close:Play()
		else
			Menu.Visible = true
			UISounds.Open:Play()
		end

		MenuTween = TweenService:Create(Menu, TweenInfo.new(AnimTime, Enum.EasingStyle.Back, Direction), {Position = GoalPosition, GroupTransparency = GoalTransparency})
		MenuTween.Completed:Connect(function()
			if Menu:GetAttribute("On") then return end
			Menu.Visible = false
		end)
		MenuTween:Play()
	end)
	Menu.Position = MENU_OFF_POSITION
	Menu.GroupTransparency = 1
	Menu.Visible = false

	-- Set up top tab buttons
	for _, Tab in Menu.Tabs:GetChildren() do
		if not Tab then continue end
		if not Tab:IsA("ImageButton") then continue end

		local CopyTab = Menu.BackTabs:FindFirstChild(Tab.Name)
		if not CopyTab then return end

		BasicInteractions.AddButton(Tab)
		BasicInteractions.ConnectFXInteractionsFN(Tab, UpdateTabVisuals, false, false, false, true, CopyTab)
		
		if Tab.Name == "Shop" then Tab:SetAttribute("On", true) end

		Tabs[Tab.Name] = Tab
	end
end

-- Stuff window
local function SetupStuff()
	if not Menu then return end
	local Stuff = Base.Tabs.Stuff
	
	-- Wire sub tabs
	local SubTabs: {[string]: any} = {}
	for _, Button in Stuff.Tabs:GetChildren() do
		if not Button:IsA("CanvasGroup") then continue end
		
		BasicInteractions.AddButton(Button.Click, true, true)
		BasicInteractions.ConnectFXInteractionsFN(Button.Click, UpdateSubTabVisuals, nil, nil, nil, nil, Button, Stuff[Button.Name])
		Button.Click.Activated:Connect(function()
			Button.Click:SetAttribute("On", true)
			TurnOffTabs(Button.Click, SubTabs)
		end)

		SubTabs[Button.Name] = Button.Click

		-- Have this be the starting tab open
		if Button.Name == "Noobs" then Button.Click:SetAttribute("On", true) end

		UpdateSubTabVisuals(nil, Button, Stuff[Button.Name])
	end

	Stuff.Noobs.Scroller.OG.Visible = false
	Stuff.Stickers.Scroller.OG.Visible = false
	Stuff.Trophies.Scroller.OG.Visible = false

	task.delay(3, function()
		MainMenuUI.UpdateStuff()
	end)
end

-- Skills window
local function SetupSkills()
	-- Wire tab buttosn
	for _, Frame in Base.Tabs.Skills.List:GetChildren() do
		if not Frame:IsA("Frame") then continue end

		Frame.Right.Plus.AutoButtonColor = false
		BasicInteractions.AddButton(Frame.Right.Plus)
		BasicInteractions.ConnectFXInteractionsFN(Frame.Right.Plus, UpdatePlusSkillButtonVisuals, false, false, true, false)

		Frame.Right.Plus.Activated:Connect(function()
			if Frame.Right.Plus:GetAttribute("Locked") then return end
			local Result = DataService:RequestUpgradeSkill(Frame.Name)
			if Result == 1 then
				print("Success!")
			else
				print(Result)
			end
		end)
	end
end

-- Settings window
local function SetupSettings()
	if not Menu then return end
	local Settings = Base.Tabs.Settings

	local TimerFormatSwitch = Settings.Box.Scroller.TimerFormat.Switch

	local MusicVolumeSlider = Settings.Box.Scroller.MusicVolume.Slider
	local VoiceoversVolumeSlider = Settings.Box.Scroller.VoiceoversVolume.Slider
	local SoundFXVolumeSlider = Settings.Box.Scroller.SoundFXVolume.Slider

	ToggleSwitch.AddSwitch(TimerFormatSwitch, function() 
		local Success, Result = DataService:RequestChangeSetting("DisplayMinutes", not TimerFormatSwitch.Button:GetAttribute("On"))
		if not Success then return end
		PlayerInfo.Data.Settings.DisplayMinutes = Result
		TimerFormatSwitch.Button:SetAttribute("On", not TimerFormatSwitch.Button:GetAttribute("On"))
	end, true)

	DragSlider.Set(MusicVolumeSlider, function() 
		DataService:RequestChangeSetting("MusicVolume", MusicVolumeSlider:GetAttribute("CurrentVal"))
		SoundService.Music.Volume = MusicVolumeSlider:GetAttribute("CurrentVal")
	end, NumberRange.new(0, 1), 10, 1)

	DragSlider.Set(VoiceoversVolumeSlider, function() 
		DataService:RequestChangeSetting("VoiceoversVolume", VoiceoversVolumeSlider:GetAttribute("CurrentVal"))
		SoundService.Voiceovers.Volume = VoiceoversVolumeSlider:GetAttribute("CurrentVal")
	end, NumberRange.new(0, 1), 10, 1)

	DragSlider.Set(SoundFXVolumeSlider, function() 
		DataService:RequestChangeSetting("SoundFXVolume", SoundFXVolumeSlider:GetAttribute("CurrentVal"))
		SoundService.SoundFX.Volume = SoundFXVolumeSlider:GetAttribute("CurrentVal")
	end, NumberRange.new(0, 1), 10, 1)

	task.delay(3, function()
		while true do
			task.wait(0.1)
			if not PlayerInfo then continue end
			if not PlayerInfo.Data then continue end
			if not PlayerInfo.Data.Settings then continue end
			break
		end

		warn("Settings Data: ", PlayerInfo.Data.Settings)

		TimerFormatSwitch.Button:SetAttribute("On", PlayerInfo.Data.Settings.DisplayMinutes)
		MusicVolumeSlider:SetAttribute("SetVal", PlayerInfo.Data.Settings.MusicVolume)
		VoiceoversVolumeSlider:SetAttribute("SetVal", PlayerInfo.Data.Settings.VoiceoversVolume)
		SoundFXVolumeSlider:SetAttribute("SetVal", PlayerInfo.Data.Settings.SoundFXVolume)

		--warn("Music: ", PlayerInfo.Data.Settings.MusicVolume)
		--warn("Voiceover: ", PlayerInfo.Data.Settings.VoiceoversVolume)
		--warn("Sound FX: ", PlayerInfo.Data.Settings.SoundFXVolume)

		SoundService.Music.Volume = PlayerInfo.Data.Settings.MusicVolume
		SoundService.Voiceovers.Volume = PlayerInfo.Data.Settings.VoiceoversVolume
		SoundService.SoundFX.Volume = PlayerInfo.Data.Settings.SoundFXVolume
	end)
end

local function SetupShop()
	if not Menu then return end
	local Shop = Base.Tabs.Shop

	Shop.All.Scroller.RainBananaPeels.Button.Activated:Connect(function()
		ShopService:RequestBuyGlobalEvent("RainBananaPeels")
	end)
end

-- Update which menu pings should be visible
local function UpdateNew()
	if not Menu then return end

	local SomethingIsNew = false

	-- First reset all the main tab pings
	Menu.Tabs.Stuff.Frame.Label.Ping.Visible = false

	-- Check each Stuff tab to see which item has its New attribute to true
	for _, StuffTabWindow in Menu.Base.Tabs.Stuff:GetChildren() do
		local Scroller = StuffTabWindow:FindFirstChild("Scroller") :: ScrollingFrame?
		if not Scroller then continue end

		local StuffTabButton = Menu.Base.Tabs.Stuff.Tabs:FindFirstChild(StuffTabWindow.Name)
		if not StuffTabButton then continue end

		local TabNew = false
		for _, Item in Scroller:GetChildren() do
			if not Item:GetAttribute("New") then continue end
			TabNew = true
			break
		end

		StuffTabButton.Frame.Label.Ping.Visible = TabNew

		if not TabNew then continue end

		Menu.Tabs.Stuff.Frame.Label.Ping.Visible = TabNew
		SomethingIsNew = true
	end

	MenuButton.Container.Ping.Visible = SomethingIsNew
end

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Public API
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function MainMenuUI.UpdateStuff_NPC()
	local PData = PlayerInfo.Data
	if not PData then return end

	local Stuff = Base.Tabs.Stuff

	local TotalCells = 0
	for Name, Data in PData.NPCs do
		local Frame = Stuff.Noobs.Scroller:FindFirstChild(Name)
		if Frame then
			Frame.Container.Info.Amount.Text = Data.Pushes

		else
			Frame = Stuff.Noobs.Scroller.OG:Clone()
			Frame.Name = Name

			-- Find the correct NPC info
			local Info = NPCInfo.Common.JohnDink
			local ThisRarity = "Common"
			for _, Rarity in SharedGlobalValues.Rarities do
				if not NPCInfo[Rarity] then continue end
				if not NPCInfo[Rarity][Name] then continue end
				Info = NPCInfo[Rarity][Name]
				ThisRarity = Rarity
				break
			end

			-- Make the NPC
			local NewNPC = if not SharedGlobalValues.NPC_Use_R6 then Assets.Other.BaseNPC:Clone() else Assets.Other.BaseNPC_R6:Clone()
			
			local Description = Instance.new("HumanoidDescription")
			Description.HeadColor = Info.HeadColor or Info.SkinColor
			Description.TorsoColor = Info.TorsoColor or Info.SkinColor
			Description.LeftArmColor = Info.LeftArmColor or Info.SkinColor
			Description.RightArmColor = Info.RightArmColor or Info.SkinColor
			Description.LeftLegColor = Info.LeftLegColor or Info.SkinColor
			Description.RightLegColor = Info.RightLegColor or Info.SkinColor
			
			Description.Face = Info.FaceID

			Description.HatAccessory = Info.Hat or 0
			Description.HairAccessory = Info.Hair or 0
			Description.FaceAccessory = Info.Face or 0
			Description.NeckAccessory = Info.Neck or 0
			Description.ShouldersAccessory = Info.Shoulder or 0
			Description.FrontAccessory = Info.Front or 0
			Description.BackAccessory = Info.Back or 0
			Description.WaistAccessory = Info.Waist or 0
			
			Description.Shirt = Info.Shirt or 0
			Description.Pants = Info.Pants or 0

			Description.Parent = NewNPC

			Frame.Container.Title.NoobName.Text = Info.DisplayName
			Frame.Container.Title.RarityName.Text = ThisRarity
			Frame.Container.Title.BackgroundColor3 = ColorPalette[ThisRarity].RGB

			-- Setup the viewport stuff
			local Ratio = 0.8
			local WorldModel = Instance.new("WorldModel")
			WorldModel.Parent = Frame.Container.Main.Viewport
			NewNPC.Parent = WorldModel
			NewNPC:PivotTo(CFrame.new(0, 0.5, 0) * CFrame.Angles(0, math.pi, 0))
			local NewCam = Instance.new("Camera")
			NewCam.CFrame = CFrame.new(Vector3.new(2 * Ratio, 1 * Ratio, 7 * Ratio), Vector3.new(0, 0, 0))
			NewCam.Parent = Frame.Container.Main.Viewport
			Frame.Container.Main.Viewport.CurrentCamera = NewCam
			Frame.Container.Main.FlavorText.Text = Info.FlavorText

			Frame.Container.Info.Date.Text = Utility.FormatTime(Data.Time)
			Frame.Container.Info.Amount.Text = Data.Pushes

			Frame.Visible = true
			Frame.Parent = Stuff.Noobs.Scroller

			Frame:SetAttribute("New", false)
			Frame:GetAttributeChangedSignal("New"):Connect(function()
				Frame.Container.Main.Viewport.Ping.Visible = Frame:GetAttribute("New")
				UpdateNew()
			end)

			local Success, Error = pcall(function() NewNPC.Humanoid:ApplyDescriptionAsync(Description) end)
			if not Success then warn(Error) end

			BasicInteractions.AddButton(Frame)
			BasicInteractions.ConnectFXInteractionsFN(Frame, UpdateStuffItemVisuals, nil, nil, true, true, Frame.Container.Main.Viewport, UDim2.fromScale(1, 1), {"NPCs", Name})

			Frame:SetAttribute("New", Data.New)
		end

		TotalCells += 1
	end

	Util_UI.UpdateSingleScroller(Stuff.Noobs.Scroller, Stuff.Noobs.Scroller.GridLayout, TotalCells, 3, "Portrait")
end

function MainMenuUI.UpdateStuff_Stickers()
	local PData = PlayerInfo.Data
	if not PData then return end

	local Stuff = Base.Tabs.Stuff

	local TotalCells = 0
	for Name, Data in PData.Stickers do
		local Frame = Stuff.Stickers.Scroller:FindFirstChild(Name)
		if Frame then
			Frame.Container.Info.Amount.Text = Data.Amount
		elseif not Frame then
			local Info = StickerInfo[Name]
			if not Info then continue end

			Frame = Stuff.Stickers.Scroller.OG:Clone()
			Frame.Name = Name

			Frame.Container.Title.StickerName.Text = Name
			Frame.Container.Main.Icon.Image = "rbxassetid://" .. Info.ID
			Frame.Container.Main.FlavorText.Text = Info.FlavorText
			Frame.Container.Info.Date.Text = Utility.FormatTime(Data.Time)
			Frame.Container.Info.Amount.Text = Data.Amount
			Frame.Visible = true
			Frame.Parent = Stuff.Stickers.Scroller

			Frame:SetAttribute("New", false)
			Frame:GetAttributeChangedSignal("New"):Connect(function()
				Frame.Container.Main.Icon.Ping.Visible = Frame:GetAttribute("New")
				UpdateNew()
			end)

			BasicInteractions.AddButton(Frame)
			BasicInteractions.ConnectFXInteractionsFN(Frame, UpdateStuffItemVisuals, nil, nil, true, true, Frame.Container.Main.Icon, UDim2.fromScale(0.8, 0.8), {"Stickers", Name})

			Frame:SetAttribute("New", Data.New)
		end

		TotalCells += 1
	end		
	
	Util_UI.UpdateSingleScroller(Stuff.Stickers.Scroller, Stuff.Stickers.Scroller.GridLayout, TotalCells, 3, "Portrait")
end

function MainMenuUI.UpdateStuff_Trophies()
	local PData = PlayerInfo.Data
	if not PData then return end

	local Stuff = Base.Tabs.Stuff

	for Name, Data in PData.Trophies do
		local ThisInfo = TrophyInfo[Name]
		if not Data.Complete or not ThisInfo then continue end
		local Frame = Stuff.Trophies.Scroller:FindFirstChild(Name)
		if Frame then Frame.Size = UDim2.new(1, 0, 0, Stuff.Trophies.Scroller.AbsoluteSize.Y / 2); continue end

		Frame = Stuff.Trophies.Scroller.OG:Clone()
		Frame.Name = Name
		Frame.Container.Top.Title.Text = ThisInfo.DisplayName
		Frame.Container.Main.Icon.TrueIcon.Image = "rbxassetid://" .. ThisInfo.Icon
		Frame.Container.Main.Box.Description.Text = ThisInfo.Description
		Frame.Container.Bottom.Date.Text = Utility.FormatTime(Data.Time)
		Frame.Size = UDim2.new(1, 0, 0, Stuff.Trophies.Scroller.AbsoluteSize.Y / 2)
		Frame.Visible = true
		Frame.Parent = Stuff.Trophies.Scroller

		Frame:SetAttribute("New", false)
		Frame:GetAttributeChangedSignal("New"):Connect(function()
			Frame.Container.Main.Icon.Ping.Visible = Frame:GetAttribute("New")
			UpdateNew()
		end)

		BasicInteractions.AddButton(Frame)
		BasicInteractions.ConnectFXInteractionsFN(Frame, UpdateStuffItemVisuals, nil, nil, true, true, Frame.Container.Main.Icon.TrueIcon, UDim2.fromScale(1, 1), {"Trophie", Name})

		Frame:SetAttribute("New", Data.New or false)
	end

	Util_UI.UpdateSingleScroller_B(Stuff.Trophies.Scroller, Stuff.Trophies.Scroller.ListLayout, "Y")
end

function MainMenuUI.UpdateStuff()
	MainMenuUI.UpdateStuff_NPC()
	MainMenuUI.UpdateStuff_Stickers()
	MainMenuUI.UpdateStuff_Trophies()
end

function MainMenuUI.UpdateSkills()
	if not PlayerInfo.Data then return end
	if not PlayerInfo.Data.Skills then return end

	local Points = PlayerInfo.Data.SkillPoints

		-- Update skill points left
	Base.Tabs.Skills.Info.PointsLeft.Text = Points
	
	for _, Frame in Base.Tabs.Skills.List:GetChildren() do
		if not Frame:IsA("Frame") then continue end
		
		local Skill = PlayerInfo.Data.Skills[Frame.Name]
		if not Skill then continue end
		
		-- Update how much each skill progress bar is filled
		for x = 1, 5 do
			local Slot = Frame.Right.Progress:FindFirstChild("Slot_" .. x)
			if not Slot then continue end

			Slot.Fill.Visible = Skill >= x
		end

		-- Update if the + skill button is locked
		Frame.Right.Plus:SetAttribute("Locked", Points <= 0 or Skill >= 5)
	end
end

function MainMenuUI.Setup(Gui: ScreenGui)
	local NPCInfo_Module = ReplicatedStorage.Source.SharedModules.Info:FindFirstChild("NPCInfo") :: ModuleScript
	if not NPCInfo_Module then return end
	
	NPCInfo = require(NPCInfo_Module)

	if not Gui then return end

	Menu = Gui:FindFirstChild("Menu")
	if not Menu then return end

	Base, MenuButton = Menu:FindFirstChild("Base"), Gui:FindFirstChild("MenuButton")
	if not Base or not MenuButton then return end

	-- Set up menu button
	BasicInteractions.AddButton(MenuButton.Button, true)
	BasicInteractions.ConnectFXInteractionsFN(MenuButton.Button, UpdateMenuButtonVisuals)
	UpdateMenuButtonVisuals()

	task.wait(1)

	SetupBasics()
	SetupShop()
	SetupStuff()
	SetupSkills()
	SetupSettings()

	TestViewportDummy()
end

return MainMenuUI
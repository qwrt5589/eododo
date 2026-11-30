local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

local lp = Players.LocalPlayer
if not lp then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    lp = Players.LocalPlayer
end

local LuminuxTheme = {
    accent = {
        a1      = Color3.fromRGB(0, 255, 255),
        a2      = Color3.fromRGB(255, 51, 153),
        a3      = Color3.fromRGB(139, 92, 246),
        grad    = Color3.fromRGB(0, 255, 255),
        grad_m  = Color3.fromRGB(255, 51, 153),
        grad_e  = Color3.fromRGB(139, 92, 246),
        glow    = Color3.fromRGB(255, 51, 153),
        glow_soft = Color3.fromRGB(30, 10, 40),
    },
    bg = {
        void    = Color3.fromRGB(14, 6, 24),
        card    = Color3.fromRGB(24, 10, 38),
        cardTop = Color3.fromRGB(38, 16, 58),
        panel   = Color3.fromRGB(18, 8, 30),
        track   = Color3.fromRGB(48, 24, 70),
    },
    text = {
        white   = Color3.fromRGB(245, 240, 255),
        silver  = Color3.fromRGB(200, 180, 230),
        muted   = Color3.fromRGB(140, 110, 170),
        bright  = Color3.fromRGB(180, 255, 255),
    },
}

local LOADER_ASSETS = {
    Logo      = "https://paimgcdn.baidu.com/5D4B986D85A2D617?src=http%3A%2F%2Fms.bdimg.com%2Fdsp-image%2F4242509370.jpg&rz=tcl_2_364_364&v=0",
    BannerArt = "https://paimgcdn.baidu.com/5D4B986D85A2D617?src=http%3A%2F%2Fms.bdimg.com%2Fdsp-image%2F4242509370.jpg&rz=tcl_2_364_364&v=0",
    ShadowSlice = "rbxassetid://6031094678",
}

local LOADER_PALETTE = {
    VoidBg      = LuminuxTheme.bg.void,
    CardDark    = LuminuxTheme.bg.card,
    CardTop     = LuminuxTheme.bg.cardTop,
    PanelGlass  = LuminuxTheme.bg.panel,
    NeonPrimary = LuminuxTheme.accent.a1,
    NeonBright  = LuminuxTheme.accent.a3,
    PureWhite   = LuminuxTheme.text.white,
    TextSilver  = LuminuxTheme.text.silver,
    TextMuted   = LuminuxTheme.text.muted,
    TrackBg     = LuminuxTheme.bg.track,
}

local BOOT_SEQUENCE = {
    { Status = "初始化核心...", Badge = "1 / 5", Percent = 20, HoldTime = 0.8 },
    { Status = "加载游戏数据...", Badge = "2 / 5", Percent = 40, HoldTime = 0.9 },
    { Status = "解析服务器环境...", Badge = "3 / 5", Percent = 70, HoldTime = 1.1 },
    { Status = "预加载界面资源...", Badge = "4 / 5", Percent = 90, HoldTime = 0.8 },
    { Status = "准备就绪", Badge = "5 / 5", Percent = 100, HoldTime = 1.0 },
}

local function getExternalImage(url)
    if not url then return nil end
    if url:match("^rbxasset") then return url end
    local ok, result = pcall(function()
        if type(getcustomasset) == "function" and type(writefile) == "function" then
            local hash = tostring(#url) .. tostring(os.time())
            local fileName = "LuminuxCache_" .. hash .. ".png"
            local okReq, body = pcall(function()
                return game:HttpGet(url, true)
            end)
            if okReq and body then
                pcall(function()
                    if type(isfolder) == "function" and type(makefolder) == "function" then
                        if not isfolder("LuminuxCache") then makefolder("LuminuxCache") end
                        fileName = "LuminuxCache/" .. fileName
                    end
                    writefile(fileName, body)
                end)
                local okAsset, asset = pcall(function()
                    return getcustomasset(fileName)
                end)
                if okAsset and asset then return asset end
            end
        end
        return url
    end)
    if ok and result then return result end
    return url
end

local function resolveAssets()
    local resolved = {}
    for k, v in pairs(LOADER_ASSETS) do
        resolved[k] = getExternalImage(v) or v
    end
    return resolved
end

local function getGameInfo()
    local placeId = game.PlaceId
    local gameName = "Unknown Experience"
    local gameIcon = ""
    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(placeId)
    end)
    if ok and info then
        if info.Name then gameName = info.Name end
    end
    local okIcon, iconUrl = pcall(function()
        return "rbxthumb://type=Asset&id=" .. placeId .. "&w=150&h=150"
    end)
    if okIcon and iconUrl then
        gameIcon = iconUrl
    end
    return gameName, gameIcon
end

local function getLoaderGuiContainer()
    local ok, target = pcall(function()
        if type(gethui) == "function" then return gethui() end
        return CoreGui
    end)
    if ok and target then return target end
    return lp:WaitForChild("PlayerGui")
end

local function setLoaderFont(label, weight)
    local ok = pcall(function()
        if weight == "Bold" then
            label.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
        elseif weight == "ExtraBold" then
            label.FontFace = Font.fromEnum(Enum.Font.BuilderSansExtraBold)
        elseif weight == "Mono" then
            label.FontFace = Font.fromEnum(Enum.Font.RobotoMono)
        else
            label.FontFace = Font.fromEnum(Enum.Font.BuilderSans)
        end
    end)
    if not ok then
        if weight == "Bold" or weight == "ExtraBold" then
            label.Font = Enum.Font.GothamBold
        elseif weight == "Mono" then
            label.Font = Enum.Font.Code
        else
            label.Font = Enum.Font.GothamMedium
        end
    end
end

local function createVectorArc(parent, sizePx, thickness, color, zIndex)
    local ringFrame = Instance.new("Frame")
    ringFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    ringFrame.Position = UDim2.fromScale(0.5, 0.5)
    ringFrame.Size = UDim2.fromOffset(sizePx, sizePx)
    ringFrame.BackgroundTransparency = 1
    ringFrame.ZIndex = zIndex
    ringFrame.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = ringFrame
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = thickness
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = ringFrame
    local arcGradient = Instance.new("UIGradient")
    arcGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.28, 0.15),
        NumberSequenceKeypoint.new(0.55, 1),
        NumberSequenceKeypoint.new(1, 1),
    })
    arcGradient.Parent = stroke
    return ringFrame, stroke, arcGradient
end

local function createLoaderUI()
    local parentGui = getLoaderGuiContainer()
    local old = parentGui:FindFirstChild("139club_LoaderGui")
    if old then pcall(old.Destroy, old) end
    local oldBlur = Lighting:FindFirstChild("139club_DepthBlur")
    if oldBlur then pcall(oldBlur.Destroy, oldBlur) end

    local blurEffect = Instance.new("BlurEffect")
    blurEffect.Name = "139club_DepthBlur"
    blurEffect.Size = 0
    blurEffect.Parent = Lighting

    local camera = Workspace.CurrentCamera
    local initialFov = camera and camera.FieldOfView or 70

    pcall(function()
        TweenService:Create(blurEffect, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = 24 }):Play()
        if camera then
            TweenService:Create(camera, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                { FieldOfView = math.clamp(initialFov - 5, 45, 110) }):Play()
        end
    end)

    local assets = resolveAssets()
    local gameName, gameIconUrl = getGameInfo()

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "139club_LoaderGui"
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 999999
    screenGui.IgnoreGuiInset = true
    screenGui.ResetOnSpawn = false
    screenGui.Parent = parentGui

    local backdrop = Instance.new("Frame")
    backdrop.Size = UDim2.fromScale(1, 1)
    backdrop.BackgroundColor3 = LOADER_PALETTE.VoidBg
    backdrop.BackgroundTransparency = 0.02
    backdrop.BorderSizePixel = 0
    backdrop.ClipsDescendants = true
    backdrop.ZIndex = 1
    backdrop.Parent = screenGui

    local bgImage = Instance.new("ImageLabel")
    bgImage.Size = UDim2.fromScale(1, 1)
    bgImage.BackgroundTransparency = 1
    bgImage.Image = assets.BannerArt
    bgImage.ImageColor3 = Color3.fromRGB(255, 120, 200)
    bgImage.ImageTransparency = 0.15
    bgImage.ScaleType = Enum.ScaleType.Crop
    bgImage.ZIndex = 1
    bgImage.Parent = backdrop

    local frostOverlay = Instance.new("Frame")
    frostOverlay.Size = UDim2.fromScale(1, 1)
    frostOverlay.BackgroundColor3 = Color3.fromRGB(20, 6, 32)
    frostOverlay.BackgroundTransparency = 0.35
    frostOverlay.BorderSizePixel = 0
    frostOverlay.ZIndex = 2
    frostOverlay.Parent = backdrop
    local frostGrad = Instance.new("UIGradient", frostOverlay)
    frostGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 6, 32)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(30, 10, 48)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 4, 20)),
    })

    local noiseTexture = Instance.new("ImageLabel")
    noiseTexture.Size = UDim2.fromScale(1, 1)
    noiseTexture.BackgroundTransparency = 1
    noiseTexture.Image = "rbxassetid://9968344108"
    noiseTexture.ImageTransparency = 0.55
    noiseTexture.ScaleType = Enum.ScaleType.Tile
    noiseTexture.TileSize = UDim2.fromOffset(128, 128)
    noiseTexture.ZIndex = 3
    noiseTexture.Parent = backdrop

    local particleContainer = Instance.new("Frame")
    particleContainer.Size = UDim2.fromScale(1, 1)
    particleContainer.BackgroundTransparency = 1
    particleContainer.ZIndex = 4
    particleContainer.Parent = backdrop

    local particles = {}
    for i = 1, 30 do
        local mote = Instance.new("Frame")
        local diameter = math.random(2, 7)
        mote.AnchorPoint = Vector2.new(0.5, 0.5)
        mote.Size = UDim2.fromOffset(diameter, diameter)
        mote.Position = UDim2.fromScale(math.random(8, 92) / 100, math.random(10, 95) / 100)
        mote.BackgroundColor3 = (i % 3 == 0) and LuminuxTheme.accent.a3 or (i % 2 == 0 and LuminuxTheme.accent.a2 or LuminuxTheme.accent.a1)
        mote.BackgroundTransparency = math.random(15, 45) / 100
        mote.BorderSizePixel = 0
        mote.ZIndex = 4
        mote.Parent = particleContainer
        local mc = Instance.new("UICorner", mote); mc.CornerRadius = UDim.new(1, 0)
        local ms = Instance.new("UIStroke", mote)
        ms.Color = LuminuxTheme.accent.a3; ms.Thickness = 1; ms.Transparency = 0.5
        table.insert(particles, {
            Instance = mote, Stroke = ms,
            BaseX = mote.Position.X.Scale, PosY = mote.Position.Y.Scale,
            SpeedY = math.random(15, 35) / 1000,
            AmpX = math.random(8, 20) / 1000,
            Freq = math.random(10, 20) / 10,
            Phase = math.random() * math.pi * 2,
        })
    end

    local rigHolder = Instance.new("Frame")
    rigHolder.AnchorPoint = Vector2.new(0.5, 0.5)
    rigHolder.Position = UDim2.fromScale(0.5, 0.5)
    rigHolder.Size = UDim2.fromOffset(620, 380)
    rigHolder.BackgroundTransparency = 1
    rigHolder.ZIndex = 5
    rigHolder.Parent = backdrop

    local rigScale = Instance.new("UIScale", rigHolder)
    rigScale.Scale = 0.9
    pcall(function()
        TweenService:Create(rigScale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    end)

    local mainCard = Instance.new("Frame")
    mainCard.AnchorPoint = Vector2.new(0.5, 0.5)
    mainCard.Position = UDim2.fromScale(0.5, 0.5)
    mainCard.Size = UDim2.fromOffset(620, 380)
    mainCard.BackgroundColor3 = LOADER_PALETTE.CardDark
    mainCard.BackgroundTransparency = 0.08
    mainCard.BorderSizePixel = 0
    mainCard.ClipsDescendants = true
    mainCard.ZIndex = 6
    mainCard.Parent = rigHolder
    local cCard = Instance.new("UICorner", mainCard); cCard.CornerRadius = UDim.new(0, 18)

    local cardFrost = Instance.new("Frame")
    cardFrost.Size = UDim2.fromScale(1, 1)
    cardFrost.BackgroundColor3 = Color3.fromRGB(38, 16, 58)
    cardFrost.BackgroundTransparency = 0.25
    cardFrost.BorderSizePixel = 0
    cardFrost.ZIndex = 6
    cardFrost.Parent = mainCard
    local cfCorner = Instance.new("UICorner", cardFrost); cfCorner.CornerRadius = UDim.new(0, 18)

    local cardStroke = Instance.new("UIStroke", mainCard)
    cardStroke.Color = LuminuxTheme.accent.a2
    cardStroke.Thickness = 1.5
    cardStroke.Transparency = 0.15
    cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    local strokeGradient = Instance.new("UIGradient", cardStroke)
    strokeGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, LuminuxTheme.accent.a1),
        ColorSequenceKeypoint.new(0.5, LuminuxTheme.accent.a2),
        ColorSequenceKeypoint.new(1, LuminuxTheme.accent.a3),
    })

    local surfaceBg = Instance.new("Frame")
    surfaceBg.Size = UDim2.fromScale(1, 1)
    surfaceBg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    surfaceBg.BorderSizePixel = 0
    surfaceBg.ZIndex = 6
    surfaceBg.Parent = mainCard
    local sbc = Instance.new("UICorner", surfaceBg); sbc.CornerRadius = UDim.new(0, 18)
    local surfaceGrad = Instance.new("UIGradient", surfaceBg)
    surfaceGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, LOADER_PALETTE.CardTop),
        ColorSequenceKeypoint.new(0.6, LOADER_PALETTE.CardDark),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 6, 24)),
    })
    surfaceGrad.Rotation = 135

    local bannerClip = Instance.new("Frame")
    bannerClip.Size = UDim2.new(1, 0, 0, 150)
    bannerClip.BackgroundTransparency = 1
    bannerClip.ClipsDescendants = true
    bannerClip.ZIndex = 7
    bannerClip.Parent = mainCard
    local clipCorner = Instance.new("UICorner", bannerClip); clipCorner.CornerRadius = UDim.new(0, 18)

    local bannerArt = Instance.new("ImageLabel")
    bannerArt.Size = UDim2.new(1, 0, 1, 0)
    bannerArt.BackgroundTransparency = 1
    bannerArt.Image = assets.BannerArt
    bannerArt.ImageColor3 = Color3.fromRGB(120, 255, 255)
    bannerArt.ImageTransparency = 0.25
    bannerArt.ScaleType = Enum.ScaleType.Crop
    bannerArt.ZIndex = 7
    bannerArt.Parent = bannerClip
    local imgCorner = Instance.new("UICorner", bannerArt); imgCorner.CornerRadius = UDim.new(0, 18)

    local bannerFrost = Instance.new("Frame")
    bannerFrost.Size = UDim2.fromScale(1, 1)
    bannerFrost.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
    bannerFrost.BackgroundTransparency = 0.55
    bannerFrost.BorderSizePixel = 0
    bannerFrost.ZIndex = 7
    bannerFrost.Parent = bannerClip
    local bfCorner = Instance.new("UICorner", bannerFrost); bfCorner.CornerRadius = UDim.new(0, 18)

    local bannerMask = Instance.new("UIGradient", bannerArt)
    bannerMask.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05),
        NumberSequenceKeypoint.new(0.6, 0.45),
        NumberSequenceKeypoint.new(1, 1),
    })
    bannerMask.Rotation = 90

    local headerBar = Instance.new("Frame")
    headerBar.Size = UDim2.new(1, -56, 0, 26)
    headerBar.Position = UDim2.fromOffset(28, 20)
    headerBar.BackgroundTransparency = 1
    headerBar.ZIndex = 9
    headerBar.Parent = mainCard

    local stageBadge = Instance.new("Frame")
    stageBadge.Size = UDim2.fromOffset(70, 24)
    stageBadge.BackgroundColor3 = LuminuxTheme.accent.glow_soft
    stageBadge.BackgroundTransparency = 0.15
    stageBadge.BorderSizePixel = 0
    stageBadge.ZIndex = 9
    stageBadge.Parent = headerBar
    local bc = Instance.new("UICorner", stageBadge); bc.CornerRadius = UDim.new(0, 7)
    local bs = Instance.new("UIStroke", stageBadge)
    bs.Color = LuminuxTheme.accent.a2; bs.Thickness = 1; bs.Transparency = 0.3

    local badgeText = Instance.new("TextLabel")
    badgeText.Size = UDim2.fromScale(1, 1)
    badgeText.BackgroundTransparency = 1
    badgeText.Text = "1 / 5"
    badgeText.TextColor3 = LuminuxTheme.accent.a1
    badgeText.TextSize = 11
    badgeText.ZIndex = 10
    setLoaderFont(badgeText, "Bold")
    badgeText.Parent = stageBadge

    local fpsReadout = Instance.new("TextLabel")
    fpsReadout.AnchorPoint = Vector2.new(1, 0.5)
    fpsReadout.Position = UDim2.fromScale(1, 0.5)
    fpsReadout.Size = UDim2.fromOffset(100, 20)
    fpsReadout.BackgroundTransparency = 1
    fpsReadout.Text = "60 FPS"
    fpsReadout.TextColor3 = LuminuxTheme.text.silver
    fpsReadout.TextSize = 11
    fpsReadout.TextXAlignment = Enum.TextXAlignment.Right
    fpsReadout.ZIndex = 10
    setLoaderFont(fpsReadout, "Mono")
    fpsReadout.Parent = headerBar

    local heroSection = Instance.new("Frame")
    heroSection.Size = UDim2.new(1, -56, 0, 110)
    heroSection.Position = UDim2.fromOffset(28, 55)
    heroSection.BackgroundTransparency = 1
    heroSection.ZIndex = 9
    heroSection.Parent = mainCard

    local reactorPod = Instance.new("Frame")
    reactorPod.AnchorPoint = Vector2.new(0, 0.5)
    reactorPod.Position = UDim2.new(0, 0, 0.5, 0)
    reactorPod.Size = UDim2.fromOffset(86, 86)
    reactorPod.BackgroundColor3 = Color3.fromRGB(38, 16, 58)
    reactorPod.BackgroundTransparency = 0.08
    reactorPod.BorderSizePixel = 0
    reactorPod.ZIndex = 9
    reactorPod.Parent = heroSection
    local pc = Instance.new("UICorner", reactorPod); pc.CornerRadius = UDim.new(1, 0)
    local pbs = Instance.new("UIStroke", reactorPod)
    pbs.Color = LuminuxTheme.accent.a3; pbs.Thickness = 1; pbs.Transparency = 0.35

    local sonarRing = Instance.new("Frame")
    sonarRing.AnchorPoint = Vector2.new(0.5, 0.5)
    sonarRing.Position = UDim2.fromScale(0.5, 0.5)
    sonarRing.Size = UDim2.fromScale(1, 1)
    sonarRing.BackgroundTransparency = 1
    sonarRing.ZIndex = 8
    sonarRing.Parent = reactorPod
    local src = Instance.new("UICorner", sonarRing); src.CornerRadius = UDim.new(1, 0)
    local sonarStroke = Instance.new("UIStroke", sonarRing)
    sonarStroke.Color = LuminuxTheme.accent.a2
    sonarStroke.Thickness = 1.5
    sonarStroke.Transparency = 0.2

    local outerArc, _, _ = createVectorArc(reactorPod, 94, 2, LuminuxTheme.accent.a1, 10)
    local innerArc, _, _ = createVectorArc(reactorPod, 78, 1.5, LuminuxTheme.accent.a3, 10)

    local avatarImg = Instance.new("ImageLabel")
    avatarImg.AnchorPoint = Vector2.new(0.5, 0.5)
    avatarImg.Position = UDim2.fromScale(0.5, 0.5)
    avatarImg.Size = UDim2.fromOffset(58, 58)
    avatarImg.BackgroundTransparency = 1
    avatarImg.Image = assets.Logo
    avatarImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
    avatarImg.ScaleType = Enum.ScaleType.Crop
    avatarImg.ZIndex = 11
    avatarImg.Parent = reactorPod
    local lc = Instance.new("UICorner", avatarImg); lc.CornerRadius = UDim.new(1, 0)

    local avatarGlow = Instance.new("UIStroke", avatarImg)
    avatarGlow.Color = LuminuxTheme.accent.a2
    avatarGlow.Thickness = 2
    avatarGlow.Transparency = 0.25

    local mainTitle = Instance.new("TextLabel")
    mainTitle.Position = UDim2.fromOffset(105, 6)
    mainTitle.Size = UDim2.fromOffset(260, 38)
    mainTitle.BackgroundTransparency = 1
    mainTitle.Text = "139club hub"
    mainTitle.TextColor3 = LuminuxTheme.text.white
    mainTitle.TextSize = 34
    mainTitle.TextXAlignment = Enum.TextXAlignment.Left
    mainTitle.ZIndex = 10
    setLoaderFont(mainTitle, "ExtraBold")
    mainTitle.Parent = heroSection
    local titleGradient = Instance.new("UIGradient", mainTitle)
    titleGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.55, LuminuxTheme.accent.a3),
        ColorSequenceKeypoint.new(1, LuminuxTheme.accent.a1),
    })

    local subHeadline = Instance.new("TextLabel")
    subHeadline.Position = UDim2.fromOffset(108, 46)
    subHeadline.Size = UDim2.fromOffset(260, 18)
    subHeadline.BackgroundTransparency = 1
    subHeadline.Text = "LUMINUX · 引擎加载中..."
    subHeadline.TextColor3 = LuminuxTheme.accent.a2
    subHeadline.TextSize = 13
    subHeadline.TextXAlignment = Enum.TextXAlignment.Left
    subHeadline.ZIndex = 10
    setLoaderFont(subHeadline, "Bold")
    subHeadline.Parent = heroSection

    local gameCard = Instance.new("Frame")
    gameCard.AnchorPoint = Vector2.new(1, 0.5)
    gameCard.Position = UDim2.new(1, 0, 0.5, 0)
    gameCard.Size = UDim2.fromOffset(190, 74)
    gameCard.BackgroundColor3 = LOADER_PALETTE.CardTop
    gameCard.BackgroundTransparency = 0.25
    gameCard.ZIndex = 10
    gameCard.Parent = heroSection
    local gcCorner = Instance.new("UICorner", gameCard); gcCorner.CornerRadius = UDim.new(0, 12)
    local gcStroke = Instance.new("UIStroke", gameCard)
    gcStroke.Color = LuminuxTheme.accent.a3
    gcStroke.Thickness = 1
    gcStroke.Transparency = 0.35

    local gameIcon = Instance.new("ImageLabel")
    gameIcon.Size = UDim2.fromOffset(48, 48)
    gameIcon.Position = UDim2.fromOffset(10, 13)
    gameIcon.BackgroundColor3 = LOADER_PALETTE.CardDark
    gameIcon.BackgroundTransparency = 0.15
    gameIcon.Image = gameIconUrl
    gameIcon.ScaleType = Enum.ScaleType.Crop
    gameIcon.ZIndex = 11
    gameIcon.Parent = gameCard
    local giCorner = Instance.new("UICorner", gameIcon); giCorner.CornerRadius = UDim.new(0, 8)
    
    local gameIconFallback = Instance.new("TextLabel")
    gameIconFallback.Size = UDim2.fromScale(1,1)
    gameIconFallback.BackgroundTransparency = 1
    gameIconFallback.Text = "🎮"
    gameIconFallback.TextSize = 24
    gameIconFallback.ZIndex = 12
    gameIconFallback.Parent = gameIcon

    local gameInfoLabel = Instance.new("TextLabel")
    gameInfoLabel.Position = UDim2.fromOffset(64, 10)
    gameInfoLabel.Size = UDim2.fromOffset(116, 14)
    gameInfoLabel.BackgroundTransparency = 1
    gameInfoLabel.Text = "当前游戏"
    gameInfoLabel.TextColor3 = LuminuxTheme.text.muted
    gameInfoLabel.TextSize = 10
    gameInfoLabel.TextXAlignment = Enum.TextXAlignment.Left
    gameInfoLabel.ZIndex = 11
    setLoaderFont(gameInfoLabel, "Bold")
    gameInfoLabel.Parent = gameCard

    local gameNameLabel = Instance.new("TextLabel")
    gameNameLabel.Position = UDim2.fromOffset(64, 26)
    gameNameLabel.Size = UDim2.fromOffset(116, 36)
    gameNameLabel.BackgroundTransparency = 1
    gameNameLabel.Text = gameName
    gameNameLabel.TextColor3 = LuminuxTheme.text.white
    gameNameLabel.TextSize = 13
    gameNameLabel.TextWrapped = true
    gameNameLabel.TextXAlignment = Enum.TextXAlignment.Left
    gameNameLabel.TextYAlignment = Enum.TextYAlignment.Top
    gameNameLabel.ZIndex = 11
    setLoaderFont(gameNameLabel, "Bold")
    gameNameLabel.Parent = gameCard

    local bottomDeck = Instance.new("Frame")
    bottomDeck.AnchorPoint = Vector2.new(0.5, 1)
    bottomDeck.Position = UDim2.new(0.5, 0, 1, -24)
    bottomDeck.Size = UDim2.fromOffset(560, 130)
    bottomDeck.BackgroundColor3 = LOADER_PALETTE.PanelGlass
    bottomDeck.BackgroundTransparency = 0.15
    bottomDeck.BorderSizePixel = 0
    bottomDeck.ZIndex = 9
    bottomDeck.Parent = mainCard
    local dc = Instance.new("UICorner", bottomDeck); dc.CornerRadius = UDim.new(0, 14)
    local ds = Instance.new("UIStroke", bottomDeck)
    ds.Color = LuminuxTheme.accent.a2; ds.Thickness = 1; ds.Transparency = 0.35

    local nodesRow = Instance.new("Frame")
    nodesRow.Position = UDim2.fromOffset(20, 16)
    nodesRow.Size = UDim2.new(1, -40, 0, 6)
    nodesRow.BackgroundTransparency = 1
    nodesRow.ZIndex = 10
    nodesRow.Parent = bottomDeck

    local stageSegments = {}
    for i = 1, #BOOT_SEQUENCE do
        local seg = Instance.new("Frame")
        seg.Size = UDim2.new(1 / #BOOT_SEQUENCE, -6, 1, 0)
        seg.Position = UDim2.new((i - 1) / #BOOT_SEQUENCE, (i > 1) and 3 or 0, 0, 0)
        seg.BackgroundColor3 = LOADER_PALETTE.TrackBg
        seg.BorderSizePixel = 0
        seg.ZIndex = 10
        seg.Parent = nodesRow
        local segC = Instance.new("UICorner", seg); segC.CornerRadius = UDim.new(1, 0)
        local segS = Instance.new("UIStroke", seg)
        segS.Color = LuminuxTheme.accent.a3; segS.Thickness = 1; segS.Transparency = 1
        table.insert(stageSegments, { Frame = seg, Stroke = segS })
    end

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Position = UDim2.fromOffset(20, 34)
    statusLabel.Size = UDim2.fromOffset(380, 26)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "正在等待游戏响应..."
    statusLabel.TextColor3 = LuminuxTheme.text.white
    statusLabel.TextSize = 16
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.ZIndex = 10
    setLoaderFont(statusLabel, "Bold")
    statusLabel.Parent = bottomDeck

    local percentLabel = Instance.new("TextLabel")
    percentLabel.AnchorPoint = Vector2.new(1, 0)
    percentLabel.Position = UDim2.new(1, -20, 0, 28)
    percentLabel.Size = UDim2.fromOffset(100, 32)
    percentLabel.BackgroundTransparency = 1
    percentLabel.Text = "0%"
    percentLabel.TextColor3 = LuminuxTheme.accent.a2
    percentLabel.TextSize = 28
    percentLabel.TextXAlignment = Enum.TextXAlignment.Right
    percentLabel.ZIndex = 10
    setLoaderFont(percentLabel, "ExtraBold")
    percentLabel.Parent = bottomDeck

    local progressTrack = Instance.new("Frame")
    progressTrack.Position = UDim2.fromOffset(20, 76)
    progressTrack.Size = UDim2.new(1, -40, 0, 10)
    progressTrack.BackgroundColor3 = LOADER_PALETTE.TrackBg
    progressTrack.BorderSizePixel = 0
    progressTrack.ZIndex = 10
    progressTrack.Parent = bottomDeck
    local tc = Instance.new("UICorner", progressTrack); tc.CornerRadius = UDim.new(1, 0)
    local ts = Instance.new("UIStroke", progressTrack)
    ts.Color = LuminuxTheme.accent.a2; ts.Thickness = 1; ts.Transparency = 0.25

    local progressFill = Instance.new("Frame")
    progressFill.Size = UDim2.fromScale(0, 1)
    progressFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    progressFill.BorderSizePixel = 0
    progressFill.ZIndex = 11
    progressFill.Parent = progressTrack
    local fc = Instance.new("UICorner", progressFill); fc.CornerRadius = UDim.new(1, 0)
    local fg = Instance.new("UIGradient", progressFill)
    fg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, LuminuxTheme.accent.a1),
        ColorSequenceKeypoint.new(0.6, LuminuxTheme.accent.a2),
        ColorSequenceKeypoint.new(1, LuminuxTheme.accent.a3),
    })

    local vectorSpark = Instance.new("Frame")
    vectorSpark.AnchorPoint = Vector2.new(0.5, 0.5)
    vectorSpark.Position = UDim2.fromScale(1, 0.5)
    vectorSpark.Size = UDim2.fromOffset(14, 14)
    vectorSpark.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    vectorSpark.BorderSizePixel = 0
    vectorSpark.ZIndex = 12
    vectorSpark.Parent = progressFill
    local vsc = Instance.new("UICorner", vectorSpark); vsc.CornerRadius = UDim.new(1, 0)
    local sparkHalo = Instance.new("UIStroke", vectorSpark)
    sparkHalo.Color = LuminuxTheme.accent.a2; sparkHalo.Thickness = 3; sparkHalo.Transparency = 0.2

    local footerText = Instance.new("TextLabel")
    footerText.Position = UDim2.fromOffset(20, 100)
    footerText.Size = UDim2.new(1, -40, 0, 18)
    footerText.BackgroundTransparency = 1
    footerText.Text = "LUMINUX INTELLIGENCE · 139club Client"
    footerText.TextColor3 = LuminuxTheme.text.silver
    footerText.TextTransparency = 0.35
    footerText.TextSize = 10
    footerText.TextXAlignment = Enum.TextXAlignment.Center
    footerText.ZIndex = 10
    setLoaderFont(footerText, "Bold")
    footerText.Parent = bottomDeck

    local clockTime = 0
    local renderConn = RunService.RenderStepped:Connect(function(dt)
        clockTime = clockTime + dt
        outerArc.Rotation = (clockTime * 250) % 360
        innerArc.Rotation = -(clockTime * 175) % 360
        strokeGradient.Rotation = (clockTime * 40) % 360
        avatarImg.Position = UDim2.new(0.5, 0, 0.5, math.sin(clockTime * 3.5) * 2.5)
        local wavePhase = (clockTime % 1.5) / 1.5
        sonarRing.Size = UDim2.fromScale(1 + (wavePhase * 0.45), 1 + (wavePhase * 0.45))
        sonarStroke.Transparency = 0.2 + (wavePhase * 0.8)
        sparkHalo.Thickness = 3 + math.sin(clockTime * 10) * 1.2
        local fps = math.clamp(math.floor(1 / math.max(dt, 0.001)), 1, 999)
        fpsReadout.Text = string.format("%d FPS", fps)
        for _, p in ipairs(particles) do
            p.PosY = p.PosY - (p.SpeedY * dt)
            if p.PosY < -0.05 then p.PosY = 1.05 end
            local xPos = p.BaseX + math.sin(clockTime * p.Freq + p.Phase) * p.AmpX
            p.Instance.Position = UDim2.fromScale(xPos, p.PosY)
        end
        local vp = camera and camera.ViewportSize or Vector2.new(1920, 1080)
        local mPos = UserInputService:GetMouseLocation()
        local nx = math.clamp((mPos.X / math.max(vp.X, 1)) - 0.5, -0.5, 0.5)
        local ny = math.clamp((mPos.Y / math.max(vp.Y, 1)) - 0.5, -0.5, 0.5)
        local goalPos = UDim2.new(0.5, -nx * 18, 0.5, -ny * 12)
        rigHolder.Position = rigHolder.Position:Lerp(goalPos, math.clamp(dt * 9, 0, 1))
    end)

    return {
        ScreenGui = screenGui,
        RigScale = rigScale,
        BlurEffect = blurEffect,
        Camera = camera,
        InitialFov = initialFov,
        BadgeText = badgeText,
        StatusLabel = statusLabel,
        PercentLabel = percentLabel,
        ProgressFill = progressFill,
        StageSegments = stageSegments,
        RenderConn = renderConn,
    }
end

local function createProgressController(ui)
    local currentPct = 0
    local targetPct = 0

    local pctConn = RunService.RenderStepped:Connect(function(dt)
        currentPct = currentPct + (targetPct - currentPct) * math.clamp(dt * 5, 0, 1)
        if math.abs(targetPct - currentPct) < 0.1 then currentPct = targetPct end
        ui.PercentLabel.Text = string.format("%d%%", math.floor(currentPct + 0.5))
    end)

    local function setStage(index, overridePct)
        local info = BOOT_SEQUENCE[index]
        if not info then return end
        targetPct = overridePct or info.Percent
        ui.BadgeText.Text = info.Badge
        ui.StatusLabel.Text = info.Status
        for i, seg in ipairs(ui.StageSegments) do
            if i <= index then
                pcall(function()
                    TweenService:Create(seg.Frame, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { BackgroundColor3 = LuminuxTheme.accent.a2 }):Play()
                    TweenService:Create(seg.Stroke, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Transparency = 0.15 }):Play()
                end)
            end
        end
        pcall(function()
            TweenService:Create(ui.ProgressFill, TweenInfo.new(0.9, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                { Size = UDim2.fromScale(math.clamp(targetPct / 100, 0, 1), 1) }):Play()
        end)
    end

    local function disconnect()
        if pctConn.Connected then pctConn:Disconnect() end
    end

    return { SetStage = setStage, Disconnect = disconnect }
end

local function preloadVisualAssets(onStep)
    local uris = { LOADER_ASSETS.Logo, LOADER_ASSETS.BannerArt }
    local decals = {}
    for i, id in ipairs(uris) do
        if id:match("^rbxasset") then
            local d = Instance.new("Decal")
            d.Name = "AssetStream_" .. tostring(i)
            d.Texture = id
            table.insert(decals, d)
        end
    end
    local loaded = 0
    local total = math.max(#decals, 1)
    pcall(function()
        ContentProvider:PreloadAsync(decals, function()
            loaded = loaded + 1
            if onStep then onStep(math.clamp(loaded / total, 0, 1)) end
            task.wait(0.25)
        end)
    end)
    if #decals == 0 and onStep then onStep(1) end
    for _, d in ipairs(decals) do pcall(d.Destroy, d) end
end

local function dissolveLoader(ui)
    task.wait(0.5)
    local fadeInfo = TweenInfo.new(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    pcall(function()
        TweenService:Create(ui.RigScale, fadeInfo, { Scale = 1.07 }):Play()
        TweenService:Create(ui.BlurEffect, fadeInfo, { Size = 0 }):Play()
        if ui.Camera then
            TweenService:Create(ui.Camera, fadeInfo, { FieldOfView = ui.InitialFov }):Play()
        end
    end)
    for _, inst in ipairs(ui.ScreenGui:GetDescendants()) do
        local goals = {}
        if inst:IsA("Frame") then goals.BackgroundTransparency = 1
        elseif inst:IsA("TextLabel") or inst:IsA("TextButton") then
            goals.BackgroundTransparency = 1; goals.TextTransparency = 1
        elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
            goals.BackgroundTransparency = 1; goals.ImageTransparency = 1
        elseif inst:IsA("UIStroke") then goals.Transparency = 1 end
        if next(goals) ~= nil then
            pcall(function() TweenService:Create(inst, fadeInfo, goals):Play() end)
        end
    end
    task.wait(0.85)
    if ui.RenderConn and ui.RenderConn.Connected then ui.RenderConn:Disconnect() end
    pcall(function() ui.BlurEffect:Destroy() end)
    pcall(function() ui.ScreenGui:Destroy() end)
end

local function start139clubLoader()
    local ui = createLoaderUI()
    local ctrl = createProgressController(ui)

    ctrl.SetStage(1)
    if not game:IsLoaded() then game.Loaded:Wait() end
    task.wait(BOOT_SEQUENCE[1].HoldTime)

    ctrl.SetStage(2)
    local char = lp.Character or lp.CharacterAdded:Wait()
    pcall(function() char:WaitForChild("HumanoidRootPart", 8) end)
    task.wait(BOOT_SEQUENCE[2].HoldTime)

    ctrl.SetStage(3, 50)
    preloadVisualAssets(function(ratio) ctrl.SetStage(3, math.floor(50 + ratio * 20)) end)
    task.wait(BOOT_SEQUENCE[3].HoldTime)

    ctrl.SetStage(4)
    task.wait(BOOT_SEQUENCE[4].HoldTime)

    ctrl.SetStage(5)
    task.wait(BOOT_SEQUENCE[5].HoldTime)

    ctrl.Disconnect()
    dissolveLoader(ui)
end

task.spawn(function()
    start139clubLoader()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/qwrt5589/eododo/main/Volley%20Bomb.lua"))()
end)

local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
if not player then return end
local startedAt = os.clock()
local playerGui = player:WaitForChild("PlayerGui")
for _, previous in ipairs(playerGui:GetChildren()) do
    if previous.Name == "139autx" then previous:Destroy() end
end

local VERSION = "2.0"
local OPTION_FONT = Font.new("rbxassetid://12187375422", Enum.FontWeight.SemiBold, Enum.FontStyle.Normal)
local ICON_TRANSPARENCY, BACKGROUND_TRANSPARENCY = .85, .83
local VFX_RATE = 60

local ICON_URI = "rbxassetid://102590966095684"
local BG_URI = "rbxassetid://117887838568349"
local HERO_BG_URI = "rbxassetid://79359895239513"
local NAV_BG_URI = "rbxassetid://129459928981018"
local MINIMIZE_URI = "rbxassetid://117682326081952"
local EMBLEM_URI = "rbxassetid://106636563076862"

local CONTROL_WIDTH = 380

local C = {
    base=Color3.fromRGB(18, 12, 6), panel=Color3.fromRGB(28, 20, 10),
    black=Color3.fromRGB(10, 7, 3), steel=Color3.fromRGB(92, 70, 34),
    silver=Color3.fromRGB(214, 190, 140), white=Color3.fromRGB(255, 248, 232),
    muted=Color3.fromRGB(150, 124, 78), line=Color3.fromRGB(72, 54, 26),
    violet=Color3.fromRGB(198, 62, 24),
    light=Color3.fromRGB(255, 191, 0),
    deep=Color3.fromRGB(245, 208, 51),
    green=Color3.fromRGB(210, 170, 90),
    ice=Color3.fromRGB(255, 231, 168),
    chrome=Color3.fromRGB(255, 245, 220),
}

local UIstate = {alive=true, target="open", page="主页", paneOpen=true,
    lastSecond=-1, phase=0, budget=0, burst=0, finishAt=0, launcherMoved=false}
local UI, UIconnections, threads, tweens = {}, {}, {}, {}
local scopes, alphaEntries, alphaLookup = {}, {}, {}
local factors = {window=0, pane=0, page=0, launcher=0, notification=0, disaster=0, fixed=1}

local function connect(signal, callback)
    local c = signal:Connect(function(...) if UIstate.alive then callback(...) end end)
    UIconnections[#UIconnections+1] = c
    return c
end
local function uSpawn(callback)
    local thread
    thread = task.defer(function() callback(); threads[thread]=nil end)
    threads[thread] = true
end
local function registerAlpha(o, property, base, scope)
    local entry={object=o, property=property, base=base, scope=scope}
    alphaEntries[#alphaEntries+1]=entry
    alphaLookup[o]=alphaLookup[o] or {}; alphaLookup[o][property]=entry
    o[property]=1-(1-base)*(factors[scope] or 1)
end
local function alpha(o, property, base)
    local entry=alphaLookup[o] and alphaLookup[o][property]
    if entry then
        entry.base=base; o[property]=1-(1-base)*(factors[entry.scope] or 1)
    else o[property]=base end
end
local function refreshAlpha()
    factors.window=UI.windowFade.Value
    factors.pane=factors.window*UI.paneProgress.Value
    factors.page=factors.pane*UI.pageFade.Value
    factors.launcher=UI.launcherFade.Value
    factors.notification=UI.toastProgress and UI.toastProgress.Value or 0
    for _,entry in ipairs(alphaEntries) do
        entry.object[entry.property]=1-(1-entry.base)*(factors[entry.scope] or 1)
    end
end
local function make(class, parent, props, scope)
    local o=Instance.new(class)
    for k,v in pairs(props or {}) do o[k]=v end
    if o:IsA("GuiObject") then o.BorderSizePixel=0; o.AutoLocalize=false end
    scopes[o]=scope or scopes[parent] or "fixed"
    o.Parent=parent
    if o:IsA("GuiObject") then
        registerAlpha(o,"BackgroundTransparency",o.BackgroundTransparency,scopes[o])
        if o:IsA("TextLabel") or o:IsA("TextButton") then
            o.TextStrokeTransparency=1
            registerAlpha(o,"TextTransparency",o.TextTransparency,scopes[o])
        end
        if o:IsA("ImageLabel") or o:IsA("ImageButton") then
            registerAlpha(o,"ImageTransparency",o.ImageTransparency,scopes[o])
        end
    elseif o:IsA("UIStroke") then registerAlpha(o,"Transparency",o.Transparency,scopes[o]) end
    return o
end
local function uTween(o, seconds, props)
    if not UIstate.alive then return end
    if tweens[o] then tweens[o]:Cancel() end
    local t=TweenService:Create(o,TweenInfo.new(seconds,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props)
    tweens[o]=t; t:Play()
end
local function corner(o,r) return make("UICorner",o,{CornerRadius=UDim.new(0,r or 12)}) end
local function stroke(o,color,opacity,width)
    return make("UIStroke",o,{Color=color or C.line,Transparency=opacity or 0,Thickness=width or 1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function gradient(o,colors,rotation)
    local keys={}
    for i,color in ipairs(colors) do keys[i]=ColorSequenceKeypoint.new((i-1)/(#colors-1),color) end
    return make("UIGradient",o,{Color=ColorSequence.new(keys),Rotation=rotation or 90})
end
local function fadeGradient(g)
    g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.48,.08),NumberSequenceKeypoint.new(.52,.08),NumberSequenceKeypoint.new(1,1)})
end
local function frame(parent,name,pos,size,color,transparency,scope)
    return make("Frame",parent,{Name=name,Position=pos,Size=size,BackgroundColor3=color or C.panel,BackgroundTransparency=transparency or 0},scope)
end
local function label(parent,name,text,pos,size,pixels,color,font)
    local o=make("TextLabel",parent,{Name=name,Text=text,Position=pos,Size=size,BackgroundTransparency=1,
        TextColor3=color or C.white,TextSize=pixels or 14,Font=font~=OPTION_FONT and font or Enum.Font.GothamMedium,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd})
    if font==OPTION_FONT then o.FontFace=OPTION_FONT end
    return o
end
local function imageLabel(parent,name,pos,size)
    return make("ImageLabel",parent,{Name=name,Image="",Position=pos,Size=size,BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit})
end

local paths={
    crown={{{3,7},{6,17},{18,17},{21,7},{16,11},{12,3},{8,11},{3,7}},{{6,21},{18,21}}},
    home={{{3,11},{12,3},{21,11}},{{6,9},{6,21},{10,21},{10,15},{14,15},{14,21},{18,21},{18,9}}},
    cube={{{12,2},{22,7},{22,18},{12,23},{2,18},{2,7},{12,2}},{{2,7},{12,12},{22,7}},{{12,12},{12,23}}},
    spark={{{12,2},{15,9},{22,12},{15,15},{12,22},{9,15},{2,12},{9,9},{12,2}}},
    code={{{8,6},{2,12},{8,18}},{{16,6},{22,12},{16,18}},{{14,3},{10,21}}},
    settings={{{4,6},{20,6}},{{4,12},{20,12}},{{4,18},{20,18}},{{9,3},{9,9}},{{16,9},{16,15}},{{8,15},{8,21}}},
    arrow={{{4,12},{20,12}},{{14,6},{20,12},{14,18}}},
    close={{{6,6},{18,18}},{{18,6},{6,18}}},
    minimize={{{5,16},{19,16}}}, fold={{{14,5},{7,12},{14,19}}},
}

local artworkImages={IconHome={},IconMain={},IconVisuals={},IconScripts={},IconSettings={},Background={},HeroBackground={},NavBackground={},Emblem={}}
local iconSprites={}
local iconAssets={home="IconHome",cube="IconMain",spark="IconVisuals",code="IconScripts",settings="IconSettings"}

local function icon(parent,kind,pos,size,color)
    local host=frame(parent,"Icon_"..kind,pos,UDim2.fromOffset(size,size),nil,1)
    local fallback={}
    for _,path in ipairs(paths[kind]) do
        for i=1,#path-1 do
            local a,b=path[i],path[i+1]; local dx,dy=(b[1]-a[1])*size/24,(b[2]-a[2])*size/24
            local line=frame(host,"Line",UDim2.fromOffset((a[1]+b[1])*size/48,(a[2]+b[2])*size/48),UDim2.fromOffset(math.sqrt(dx*dx+dy*dy),1.7),color or C.silver)
            line.AnchorPoint=Vector2.new(.5,.5); line.Rotation=math.deg(math.atan2(dy,dx)); corner(line,2)
            fallback[#fallback+1]=line
        end
    end
    local asset=iconAssets[kind]
    if asset then
        local artwork=imageLabel(host,"OptionArtwork",UDim2.fromScale(.5,.5),UDim2.fromScale(1.42,1.42))
        artwork.AnchorPoint=Vector2.new(.5,.5);artwork.Active=false
        alpha(artwork,"ImageTransparency",ICON_TRANSPARENCY)
        artworkImages[asset][#artworkImages[asset]+1]=artwork
        iconSprites[#iconSprites+1]={image=artwork,fallback=fallback,key=asset}
    end
    return host
end
local function tintIcon(host,color)
    for _,line in ipairs(host:GetChildren()) do if line:IsA("Frame") then line.BackgroundColor3=color end end
end

local metallicColors={Color3.fromRGB(35,25,10),Color3.fromRGB(20,14,5),C.black,Color3.fromRGB(28,20,8)}
local VFX={images={},buttons={},reflections={items={},nextAt=5,serial=0}}

local NeonFlow={};NeonFlow.__index=NeonFlow
function NeonFlow.new(parent,name,radius,seed,edge)
    local fill=frame(parent,name,UDim2.fromOffset(1,1),UDim2.new(1,-2,1,-2),Color3.new(1,1,1),1)
    fill.Active=false;fill.ZIndex=3;corner(fill,radius)
    local wash=gradient(fill,{C.deep,C.violet,C.light,C.ice,C.deep},26)
    wash.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
        NumberSequenceKeypoint.new(.2,.75),NumberSequenceKeypoint.new(.48,.04),
        NumberSequenceKeypoint.new(.70,.52),NumberSequenceKeypoint.new(1,1)})
    return setmetatable({fill=fill,wash=wash,edge=edge,seed=seed},NeonFlow)
end
function NeonFlow:update(time,strength)
    local phase=time*.48+self.seed
    self.wash.Offset=Vector2.new(math.sin(phase)*.42,math.cos(phase*.67)*.07)
    self.wash.Rotation=26+math.sin(phase*.73)*8
    if self.edge then
        self.edge.Offset=Vector2.new(math.sin(phase+.8)*.28,0)
        self.edge.Rotation=24+math.sin(phase*.61)*15
    end
    alpha(self.fill,"BackgroundTransparency",1-strength)
end

local function shown(object)
    while object and object~=UI.gui do
        if object:IsA("GuiObject") and not object.Visible then return false end
        object=object.Parent
    end
    return object~=nil
end
local function addReflection(object,light,strength)
    local item={object=object,light=light,strength=strength or .1}
    VFX.reflections.items[#VFX.reflections.items+1]=item
    alpha(object,"BackgroundTransparency",1)
    return item
end
function VFX.reflections:request(item)
    if not item or not shown(item.object) then return end
    if self.active then alpha(self.active.object,"BackgroundTransparency",1) end
    self.active=item;self.elapsed=0;self.nextAt=UIstate.phase+6.5
end
function VFX.reflections:update(dt)
    local item=self.active
    if item then
        self.elapsed+=dt
        local t=math.min(1,self.elapsed/.95)
        if not shown(item.object) or t>=1 then
            alpha(item.object,"BackgroundTransparency",1);self.active=nil
        else
            item.light.Offset=Vector2.new(-1.15+2.3*t,0)
            alpha(item.object,"BackgroundTransparency",1-math.sin(t*math.pi)^2*item.strength)
        end
    elseif UIstate.phase>=self.nextAt and UIstate.target=="open" then
        self.nextAt=UIstate.phase+7.5
        for _=1,#self.items do
            self.serial=self.serial%#self.items+1
            local candidate=self.items[self.serial]
            if shown(candidate.object) then self:request(candidate);break end
        end
    end
end

local buttons=VFX.buttons
local function updateButtonLight(record)
    local selected=record.selection.Value
    local energy=record.energy.Value
    alpha(record.selectionWash,"BackgroundTransparency",1-selected*.17)
    alpha(record.edge,"Transparency",.58-selected*.32-energy*.18)
    alpha(record.lip,"BackgroundTransparency",.84-selected*.19-energy*.18)
end
local function uiButton(parent,name,pos,size)
    local b=make("TextButton",parent,{Name=name,Text="",Position=pos,Size=size,BackgroundTransparency=1,AutoButtonColor=false,Selectable=true})
    local face=frame(b,"MetalFace",UDim2.fromScale(.5,.5),UDim2.fromScale(1,1),Color3.new(1,1,1))
    face.AnchorPoint=Vector2.new(.5,.5);corner(face,10)
    local scale=make("UIScale",face,{Name="PressScale",Scale=1})
    local wash=gradient(face,metallicColors,108)
    local selectedWash=frame(face,"SelectionWash",UDim2.fromScale(0,0),UDim2.fromScale(1,1),Color3.new(1,1,1),1)
    corner(selectedWash,10);local selectedGradient=gradient(selectedWash,{C.light,C.deep,C.violet},110)
    local edge=stroke(face,Color3.new(1,1,1),.58,1)
    local edgeGradient=gradient(edge,{C.steel,C.light,C.silver,C.deep,C.violet},34)
    local neon=NeonFlow.new(face,"OptionNeon",9,#buttons*1.17,edgeGradient)
    neon.fill.ZIndex=1
    local lip=frame(face,"MetalLip",UDim2.fromOffset(11,1),UDim2.new(1,-22,0,1),C.chrome,.84)
    local lipGradient=gradient(lip,{C.violet,C.light,C.chrome},0);fadeGradient(lipGradient)
    local sheen=frame(face,"Sheen",UDim2.fromOffset(2,2),UDim2.new(1,-4,1,-4),C.white,1)
    corner(sheen,9); local light=gradient(sheen,{C.light,C.white,C.ice},25); fadeGradient(light)
    lip.ZIndex=2;sheen.ZIndex=2
    local record={button=b,face=face,scale=scale,edge=edge,wash=wash,sheen=sheen,light=light,lip=lip,
        selectionWash=selectedWash,selectedGradient=selectedGradient,neon=neon,hover=false,selected=false,pressed=false,
        energy=make("NumberValue",b,{Name="InteractionLight",Value=0}),
        selection=make("NumberValue",b,{Name="SelectionBlend",Value=0})}
    record.reflection=addReflection(sheen,light,.13)
    buttons[#buttons+1]=record
    connect(record.energy.Changed,function() updateButtonLight(record) end)
    connect(record.selection.Changed,function() updateButtonLight(record) end)
    connect(b.MouseEnter,function() record.hover=true;uTween(record.energy,.2,{Value=.65});VFX.reflections:request(record.reflection) end)
    connect(b.MouseLeave,function() record.hover=false;if not record.pressed then uTween(record.energy,.28,{Value=0}) end end)
    connect(b.InputBegan,function(input)
        if record.pressed then return end
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            record.pressed=true;record.pointer=input
            uTween(scale,.09,{Scale=.977});uTween(record.energy,.12,{Value=1})
            VFX.reflections:request(record.reflection)
        end
    end)
    connect(b.Activated,function() VFX.reflections:request(record.reflection) end)
    return b,record
end
local function releaseButtons(input,force)
    for _,record in ipairs(buttons) do
        if record.pressed and (force or input==record.pointer or
            (record.pointer.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)) then
            record.pressed=false;record.pointer=nil
            uTween(record.scale,.22,{Scale=1});uTween(record.energy,.28,{Value=force and 0 or (record.hover and .65 or 0)})
        end
    end
end
connect(Input.InputEnded,function(input) releaseButtons(input,false) end)
connect(Input.WindowFocusReleased,function() releaseButtons(nil,true) end)

local function brandText(parent,name,pos,size,pixels)
    local text=label(parent,name,"139autx",pos,size,pixels,C.white,Enum.Font.GrenzeGotisch)
    text.TextColor3=Color3.new(1,1,1)
    text.TextTruncate=Enum.TextTruncate.None
    local metal=make("UIGradient",text,{Rotation=90,Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,C.chrome),ColorSequenceKeypoint.new(.30,C.white),
        ColorSequenceKeypoint.new(.50,C.muted),ColorSequenceKeypoint.new(.57,C.chrome),
        ColorSequenceKeypoint.new(1,C.ice)})})
    local outline=make("UIStroke",text,{Color=C.black,Transparency=.28,Thickness=.8,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual})
    return text,metal,outline
end

local Club = {}
Club.__index = Club
local windowObj, tabObjects, pageMap = nil, {}, {}

local PAGE_NAMES = {"主页","Volley Bomb","Zinoos 功能"}
local PAGE_ICONS = {home="home",cube="cube",["Zinoos 功能"]="spark"}

UI.gui=make("ScreenGui",playerGui,{Name="139autx",ResetOnSpawn=false,DisplayOrder=999,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,IgnoreGuiInset=false})
pcall(function() UI.gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets end)
UI.gui:SetAttribute("Version",VERSION)

local function cleanup()
    if not UIstate.alive then return end
    UIstate.alive=false; UIstate.drag=nil
    for _,c in ipairs(UIconnections) do c:Disconnect() end
    for _,t in pairs(tweens) do t:Cancel() end
end
UIconnections[#UIconnections+1]=UI.gui.Destroying:Connect(cleanup)
UI.windowFade=make("NumberValue",UI.gui,{Name="WindowOpacity",Value=0})
UI.launcherFade=make("NumberValue",UI.gui,{Name="LauncherOpacity",Value=0})
UI.paneProgress=make("NumberValue",UI.gui,{Name="PaneProgress",Value=1})
UI.pageFade=make("NumberValue",UI.gui,{Name="PageOpacity",Value=1})
UI.zoom=make("NumberValue",UI.gui,{Name="WindowZoom",Value=.985})
UI.screen=frame(UI.gui,"SafeArea",UDim2.fromScale(0,0),UDim2.fromScale(1,1),nil,1)
UI.screen.ClipsDescendants=false
UI.window=frame(UI.screen,"Window",UDim2.fromOffset(100,100),UDim2.fromOffset(880,420),nil,1,"window")
UI.window.ClipsDescendants=false
UI.scale=make("UIScale",UI.window,{Scale=.985})

local function makeBlueFlow(target, thickness, speed)
    local s = Instance.new("UIStroke")
    s.Color = Color3.fromRGB(255, 255, 255)
    s.Thickness = thickness or 2
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = target
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new{
        ColorSequenceKeypoint.new(0.000, Color3.fromRGB(60, 45, 20)),
        ColorSequenceKeypoint.new(0.152, Color3.fromRGB(50, 38, 16)),
        ColorSequenceKeypoint.new(0.472, C.violet),
        ColorSequenceKeypoint.new(0.757, Color3.fromRGB(50, 38, 16)),
        ColorSequenceKeypoint.new(1.000, Color3.fromRGB(45, 34, 14)),
    }
    g.Rotation = 180
    g.Parent = s
    local tw = TweenService:Create(g, TweenInfo.new(speed or 10, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, math.huge, false), { Rotation = -180 })
    tw:Play()
    registerAlpha(s,"Transparency",s.Transparency,scopes[target] or "window")
    return s, g, tw
end

local InwardLight={};InwardLight.__index=InwardLight
function InwardLight.new(parent,seed)
    local self=setmetatable({fields={},seed=seed},InwardLight)
    local clip=frame(parent,"InwardLight",UDim2.fromOffset(2,2),UDim2.new(1,-4,1,-4),nil,1)
    clip.ZIndex=3;clip.ClipsDescendants=true;clip.Active=false
    for side=1,4 do
        local field=frame(clip,"InwardGlow",UDim2.fromScale(0,0),UDim2.fromScale(1,1),nil,1)
        field.Active=false
        local horizontal=side%2==1
        field.Size=horizontal and UDim2.new(.58,0,0,26) or UDim2.new(0,24,.58,0)
        local strips={}
        for i=1,9 do
            local strip=frame(field,"GlowFeather",horizontal and UDim2.fromScale((i-1)/9,0) or UDim2.fromScale(0,(i-1)/9),
                horizontal and UDim2.fromScale(1/9,1) or UDim2.fromScale(1,1/9),Color3.new(1,1,1),1)
            strip.Active=false
            local wash=gradient(strip,side%2==1 and {C.light,C.violet,C.deep} or {C.deep,C.violet,C.light},horizontal and 90 or 0)
            local reverse=side==2 or side==3
            wash.Transparency=NumberSequence.new({
                NumberSequenceKeypoint.new(0,reverse and 1 or 0),
                NumberSequenceKeypoint.new(.25,reverse and .96 or .55),
                NumberSequenceKeypoint.new(.75,reverse and .55 or .96),
                NumberSequenceKeypoint.new(1,reverse and 0 or 1)})
            strips[i]={node=strip,weight=math.sin((i-.5)/9*math.pi)^2}
        end
        self.fields[side]={node=field,strips=strips}
    end
    return self
end
function InwardLight:update(time,burst)
    for side,item in ipairs(self.fields) do
        local travel=.21+.19*math.sin(time*.24+self.seed+side*1.7)
        local node=item.node
        if side==1 then node.Position=UDim2.new(travel,0,0,0)
        elseif side==2 then node.Position=UDim2.new(1,-24,travel,0)
        elseif side==3 then node.Position=UDim2.new(travel,0,1,-26)
        else node.Position=UDim2.new(0,0,travel,0) end
        local strength=.21+.06*math.sin(time*.7+self.seed+side)^2+burst*.025
        for _,strip in ipairs(item.strips) do alpha(strip.node,"BackgroundTransparency",1-strength*strip.weight) end
    end
end
local function background(parent,radius,bucket,defaultUri)
    local image=imageLabel(parent,"InterfaceBackground",UDim2.fromOffset(1,1),UDim2.new(1,-2,1,-2))
    image.ZIndex=2;image.ScaleType=Enum.ScaleType.Crop;image.Active=false
    image.ImageColor3=Color3.new(1,1,1);corner(image,radius)
    alpha(image,"ImageTransparency",BACKGROUND_TRANSPARENCY)
    if defaultUri then image.Image = defaultUri end
    local list = bucket or artworkImages.Background
    list[#list+1]=image
    return image
end
local EmblemNeon={};EmblemNeon.__index=EmblemNeon
function EmblemNeon.new(host)
    local self=setmetatable({layers={}},EmblemNeon)
    for i,data in ipairs({{"EmblemBloomWide",16,.40,0},{"EmblemBloomNear",6,.48,.5},{"EmblemSweep",0,.68,0}}) do
        local image=imageLabel(host,data[1],UDim2.fromOffset(-data[2]/2,-data[2]/2),UDim2.new(1,data[2],1,data[2]))
        image.ZIndex=i==3 and 4 or i;image.Active=false
        local wash=gradient(image,{C.violet,C.ice,C.deep,C.silver},0)
        if i==3 then
            wash.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.26,1),
                NumberSequenceKeypoint.new(.46,.08),NumberSequenceKeypoint.new(.54,.08),NumberSequenceKeypoint.new(.74,1),NumberSequenceKeypoint.new(1,1)})
        end
        alpha(image,"ImageTransparency",1)
        artworkImages.Emblem[#artworkImages.Emblem+1]=image
        self.layers[i]={image=image,wash=wash,strength=data[3],phase=data[4]}
    end
    return self
end
function EmblemNeon:update(time,burst)
    local tint=C.violet:Lerp(C.light,.5+.5*math.sin(time*.8))
    for _,layer in ipairs(self.layers) do
        local progress=(time/4.8+layer.phase)%1
        local envelope=math.sin(progress*math.pi)^2
        layer.wash.Offset=Vector2.new(-.9+1.8*progress,0)
        layer.image.ImageColor3=tint
        alpha(layer.image,"ImageTransparency",1-envelope*(layer.strength+burst*.04))
    end
end

local function surface(parent,name,pos,size,scope,bgUri,bucket)
    local o=frame(parent,name,pos,size,Color3.new(1,1,1),0,scope);corner(o,16)
    gradient(o,{C.panel,C.base,C.black},100)
    background(o,15,bucket or nil,bgUri)
    local inward=InwardLight.new(o,name=="Dock" and .7 or 2.3)
    local edge=stroke(o,Color3.new(1,1,1),.36,1)
    local metal=gradient(edge,{C.steel,C.light,C.silver,C.violet,C.black,C.light},24)
    local neon=NeonFlow.new(o,"SurfaceNeon",15,name=="Dock" and .45 or 2.8,metal)
    local inner=frame(o,"InnerRim",UDim2.fromOffset(2,2),UDim2.new(1,-4,1,-4),nil,1)
    corner(inner,14);stroke(inner,C.silver,.94,1)
    local beam=frame(o,"EdgeLight",UDim2.fromOffset(16,0),UDim2.new(1,-32,0,1),C.white,.65)
    local beamGradient=gradient(beam,{C.violet,C.light,C.silver},0);fadeGradient(beamGradient)
    local sheen=frame(o,"SurfaceReflection",UDim2.fromOffset(3,3),UDim2.new(1,-6,1,-6),C.chrome,1)
    corner(sheen,14);local sweep=gradient(sheen,{C.chrome,C.ice},28);fadeGradient(sweep)
    inner.ZIndex=3;beam.ZIndex=3;sheen.ZIndex=3
    addReflection(sheen,sweep,.035)
    return o,{edge=edge,metal=metal,beam=beam,beamGradient=beamGradient,inward=inward,neon=neon}
end

UI.dock,UI.dockFx=surface(UI.window,"Dock",UDim2.fromOffset(0,0),UDim2.fromOffset(170,420),nil,NAV_BG_URI,artworkImages.NavBackground)
UI.dock.ZIndex=2
local dockFlowStroke = makeBlueFlow(UI.dock, 1.8, 9)

UI.dockCrown=icon(UI.dock,"crown",UDim2.fromOffset(17,20),24,C.light)
UI.brand=brandText(UI.dock,"BrandText",UDim2.fromOffset(46,8),UDim2.fromOffset(116,44),25)
UI.dragArea=frame(UI.dock,"DragArea",UDim2.fromOffset(0,0),UDim2.new(1,0,0,60),nil,1)
UI.dragArea.Active=true;UI.dragArea.ZIndex=5
UI.dockDivider=frame(UI.dock,"Divider",UDim2.fromOffset(14,62),UDim2.new(1,-28,0,1),C.line,.25)
gradient(UI.dockDivider,{C.black,C.violet,C.black},0)
UI.nav=make("ScrollingFrame",UI.dock,{Name="Navigation",Position=UDim2.fromOffset(9,76),Size=UDim2.new(1,-18,1,-138),
    BackgroundTransparency=1,CanvasSize=UDim2.fromOffset(0,240),CanvasPosition=Vector2.zero,ScrollBarThickness=2,
    ScrollBarImageColor3=C.violet,ScrollBarImageTransparency=.65,Active=true,ScrollingEnabled=true,
    ClipsDescendants=true,ScrollingDirection=Enum.ScrollingDirection.Y,AutomaticCanvasSize=Enum.AutomaticSize.None})

local navigation={}
local optionFont=OPTION_FONT
for i,data in ipairs({{"主页","home"},{"Volley Bomb","cube"}}) do
    local b,fx=uiButton(UI.nav,"Tab_"..data[1],UDim2.fromOffset(0,(i-1)*48),UDim2.new(1,-3,0,42))
    local glyph=icon(b,data[2],UDim2.fromOffset(12,10),22,C.muted)
    local caption=label(b,"Caption",data[1],UDim2.fromOffset(45,0),UDim2.new(1,-51,1,0),19,C.muted,optionFont)
    navigation[data[1]]={button=b,fx=fx,icon=glyph,caption=caption,index=i}
end

UI.selectionLight=frame(UI.nav,"SelectionLight",UDim2.fromOffset(0,12),UDim2.fromOffset(2,18),Color3.new(1,1,1),0)
gradient(UI.selectionLight,{C.violet,C.light,C.chrome},90)
UI.selectionLight.ZIndex=4;corner(UI.selectionLight,2)

UI.controls=frame(UI.dock,"WindowControls",UDim2.new(0,12,1,-50),UDim2.new(1,-24,0,36),nil,1)
local controlArtwork={}

local minimizeData = {"Minimize","minimize"}
local b=make("ImageButton",UI.controls,{Name=minimizeData[1],Image="",BackgroundTransparency=1,
    Position=UDim2.new(.5,-20,0,0),Size=UDim2.fromOffset(40,36),AutoButtonColor=false,Active=true,Selectable=true})
local fallback=frame(b,"ControlFallback",UDim2.fromScale(0,0),UDim2.fromScale(1,1),Color3.new(1,1,1))
corner(fallback,10);gradient(fallback,metallicColors,105);stroke(fallback,C.silver,.6)
local glyph=icon(fallback,minimizeData[2],UDim2.fromOffset(9,7),22,C.silver)
UI.foldIcon=glyph
local glow=imageLabel(b,"ControlGlow",UDim2.fromScale(.5,.5),UDim2.new(1,8,1,6))
glow.AnchorPoint=Vector2.new(.5,.5);glow.ImageColor3=C.ice;alpha(glow,"ImageTransparency",.95)
local art=imageLabel(b,"ControlArtwork",UDim2.fromScale(.5,.5),UDim2.new(1,4,1,0))
art.AnchorPoint=Vector2.new(.5,.5)
local artCorner = Instance.new("UICorner");artCorner.CornerRadius = UDim.new(0, 8);artCorner.Parent = art
local artScale=make("UIScale",art,{Scale=1})
local record={image=art,glow=glow,fallback=fallback,glyph=glyph,scale=artScale,pressed=false,hover=false}
controlArtwork["Minimize"]=record
local controlSheen=frame(b,"ControlReflection",UDim2.fromOffset(2,8),UDim2.new(1,-4,0,20),C.chrome,1)
corner(controlSheen,8);local controlSweep=gradient(controlSheen,{C.white,C.ice},25);fadeGradient(controlSweep)
record.reflection=addReflection(controlSheen,controlSweep,.17)
connect(b.MouseEnter,function() record.hover=true;alpha(glow,"ImageTransparency",.82);VFX.reflections:request(record.reflection);if not record.pressed then uTween(artScale,.18,{Scale=1.025}) end end)
connect(b.MouseLeave,function() record.hover=false;alpha(glow,"ImageTransparency",.95);if not record.pressed then uTween(artScale,.18,{Scale=1}) end end)
connect(b.InputBegan,function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        if record.pressed then return end
        record.pressed=true;record.pointer=input;uTween(artScale,.09,{Scale=.97});alpha(glow,"ImageTransparency",.74);VFX.reflections:request(record.reflection)
    end
end)
connect(Input.InputEnded,function(input)
    if record.pressed and (input==record.pointer or (record.pointer.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)) then
        record.pressed=false;record.pointer=nil;uTween(artScale,.22,{Scale=record.hover and 1.025 or 1});alpha(glow,"ImageTransparency",record.hover and .82 or .95)
    end
end)
UI["Minimize"]=b

UI.reveal=frame(UI.window,"PanelReveal",UDim2.fromOffset(180,0),UDim2.fromOffset(700,420),nil,1,"pane")
UI.reveal.ZIndex=2
UI.reveal.ClipsDescendants=true

UI.panel,UI.panelFx=surface(UI.reveal,"Panel",UDim2.fromOffset(4,4),UDim2.fromOffset(692,412),nil,BG_URI,artworkImages.Background)
VFX.surfaces={UI.dockFx,UI.panelFx}
local panelFlowStroke = makeBlueFlow(UI.panel, 2, 11)

UI.header=frame(UI.panel,"Header",UDim2.fromOffset(20,8),UDim2.new(1,-40,0,58),nil,1)
UI.pageTitle=label(UI.header,"PageTitle","主页",UDim2.fromOffset(0,0),UDim2.fromOffset(130,54),23,C.white,optionFont)
UI.avatarPlate=frame(UI.header,"AvatarPlate",UDim2.fromOffset(190,11),UDim2.fromOffset(32,32),C.panel)
corner(UI.avatarPlate,100);stroke(UI.avatarPlate,C.light,.18)
UI.avatarFallback=label(UI.avatarPlate,"AvatarFallback",string.upper(string.sub(player.Name,1,1)),UDim2.fromScale(0,0),UDim2.fromScale(1,1),14)
UI.avatarFallback.TextXAlignment=Enum.TextXAlignment.Center
UI.avatar=imageLabel(UI.avatarPlate,"Avatar",UDim2.fromOffset(2,2),UDim2.new(1,-4,1,-4))
UI.avatar.ScaleType=Enum.ScaleType.Crop;corner(UI.avatar,100)
UI.avatar.Image = ICON_URI
UI.userID=label(UI.header,"UserID","ID  "..tostring(player.UserId),UDim2.fromOffset(232,0),UDim2.fromOffset(170,54),12,C.muted)
UI.sessionDot=frame(UI.header,"SessionDot",UDim2.fromOffset(422,24),UDim2.fromOffset(5,5),C.violet)
corner(UI.sessionDot,5)
UI.session=label(UI.header,"SessionTime","00:00:00",UDim2.fromOffset(436,0),UDim2.fromOffset(94,54),12,C.silver,Enum.Font.RobotoMono)
UI.panelDrag=frame(UI.panel,"PanelDragArea",UDim2.fromOffset(0,0),UDim2.new(1,0,0,68),nil,1)
UI.panelDrag.Active=true;UI.panelDrag.ZIndex=5
UI.headerLine=frame(UI.panel,"HeaderLine",UDim2.fromOffset(18,67),UDim2.new(1,-36,0,1),C.line,.2)
gradient(UI.headerLine,{C.steel,C.deep,C.silver},0)
UI.content=frame(UI.panel,"Content",UDim2.fromOffset(16,80),UDim2.new(1,-32,1,-116),nil,1)
UI.content.ClipsDescendants=true
UI.credit=label(UI.panel,"Credit","By 咖猫",UDim2.new(0,20,1,-30),UDim2.new(1,-40,0,22),11,C.muted)
UI.credit.TextXAlignment=Enum.TextXAlignment.Right

local pages={}
for _,name in ipairs(PAGE_NAMES) do
    local page=make("ScrollingFrame",UI.content,{Name="Page_"..name,Position=UDim2.fromOffset(0,0),Size=UDim2.fromScale(1,1),
        BackgroundTransparency=1,CanvasSize=UDim2.fromOffset(0,0),CanvasPosition=Vector2.zero,ScrollBarThickness=3,
        ScrollBarImageColor3=C.violet,ScrollBarImageTransparency=.5,Active=true,ScrollingEnabled=true,
        ClipsDescendants=true,ScrollingDirection=Enum.ScrollingDirection.Y,AutomaticCanvasSize=Enum.AutomaticSize.None,Visible=name=="主页"},"page")
    pages[name]=page
    pageMap[name]=page
end

UI.hero=frame(pages["主页"],"Hero",UDim2.fromOffset(1,1),UDim2.new(1,-8,0,240),Color3.new(1,1,1))
corner(UI.hero,13)
local heroEdge=stroke(UI.hero,Color3.new(1,1,1),.52)
local heroMetal=gradient(heroEdge,{C.violet,C.light,C.silver,C.deep},28)
gradient(UI.hero,{Color3.fromRGB(35,25,10),C.black,Color3.fromRGB(28,20,8)},32)
local heroSheen=frame(UI.hero,"HeroReflection",UDim2.fromOffset(2,2),UDim2.new(1,-4,1,-4),C.chrome,1)
corner(heroSheen,12);local heroSweep=gradient(heroSheen,{C.chrome,C.ice},28);fadeGradient(heroSweep)
addReflection(heroSheen,heroSweep,.05)
UI.heroTitle=brandText(UI.hero,"HeroTitle",UDim2.fromOffset(20,10),UDim2.fromOffset(268,100),48)
UI.heroTitle.ZIndex=4
UI.heroBackground=background(UI.hero,12,artworkImages.HeroBackground,HERO_BG_URI)
UI.heroNeon=NeonFlow.new(UI.hero,"HeroNeon",12,4.6,heroMetal)
heroSheen.ZIndex=3
UI.status=frame(UI.hero,"ScriptInfo",UDim2.fromOffset(22,116),UDim2.fromOffset(240,106),nil,1)
UI.status.ZIndex=4
UI.statusLabel=label(UI.status,"StatusLabel","状态",UDim2.fromOffset(0,0),UDim2.fromOffset(62,24),16,C.muted,optionFont)
UI.statusDot=frame(UI.status,"StatusDot",UDim2.fromOffset(71,9),UDim2.fromOffset(4,4),C.violet,.08)
corner(UI.statusDot,4)
UI.statusValue=label(UI.status,"StatusValue","已激活",UDim2.fromOffset(82,0),UDim2.new(1,-82,0,24),16,C.white,optionFont)
UI.versionLabel=label(UI.status,"VersionLabel","版本",UDim2.fromOffset(0,26),UDim2.fromOffset(62,22),15,C.muted,optionFont)
UI.versionValue=label(UI.status,"VersionValue",VERSION,UDim2.fromOffset(71,26),UDim2.new(1,-71,0,22),15,C.light,Enum.Font.RobotoMono)
UI.authorLabel=label(UI.status,"AuthorLabel","作者",UDim2.fromOffset(0,52),UDim2.fromOffset(62,22),15,C.muted,optionFont)
UI.authorValue=label(UI.status,"AuthorValue","咖猫",UDim2.fromOffset(71,52),UDim2.new(1,-71,0,22),15,C.violet,optionFont)
UI.qqLabel=label(UI.status,"QQLabel","QQ",UDim2.fromOffset(0,78),UDim2.fromOffset(62,22),15,C.muted,optionFont)
UI.qqValue=label(UI.status,"QQValue","1693323219",UDim2.fromOffset(71,78),UDim2.new(1,-71,0,22),15,C.violet,Enum.Font.RobotoMono)
UI.emblemHost=frame(UI.hero,"EmblemHost",UDim2.new(1,-224,0,2),UDim2.fromOffset(220,196),nil,1)
UI.emblemHost.ZIndex=4
UI.emblemNeon=EmblemNeon.new(UI.emblemHost)
UI.xFallback=label(UI.emblemHost,"XFallback","",UDim2.fromScale(0,0),UDim2.fromScale(1,1),92,C.light,Enum.Font.GothamBold)
UI.xFallback.ZIndex=3;UI.xFallback.TextXAlignment=Enum.TextXAlignment.Center
UI.xImage=imageLabel(UI.emblemHost,"EmblemX",UDim2.fromScale(0,0),UDim2.fromScale(1,1))
UI.xImage.ZIndex=3;artworkImages.Emblem[#artworkImages.Emblem+1]=UI.xImage
for _,object in ipairs({UI.dockCrown,UI.brand,UI.dockDivider,UI.nav,UI.controls,
    UI.header,UI.headerLine,UI.content,UI.credit}) do object.ZIndex=4 end

UI.launcher=make("ImageButton",UI.screen,{Name="Launcher",Image="",BackgroundColor3=C.panel,
    Size=UDim2.fromOffset(64,64),Position=UDim2.fromOffset(20,150),
    AutoButtonColor=false,Visible=false,Selectable=true},"launcher")
corner(UI.launcher,16)
stroke(UI.launcher,C.violet,.35,1.5)
UI.launcherScale=make("UIScale",UI.launcher,{Scale=.92})
UI.launcherArt=frame(UI.launcher,"LauncherArtwork",UDim2.fromScale(.5,.5),UDim2.fromScale(1,1),nil,1)
UI.launcherArt.AnchorPoint=Vector2.new(.5,.5);UI.launcherArt.ZIndex=2;UI.launcherArt.Active=false
UI.launcherPress=make("UIScale",UI.launcherArt,{Name="LauncherPressScale",Scale=1})
UI.rFallback=label(UI.launcherArt,"RFallback","R",UDim2.fromScale(0,0),UDim2.fromScale(1,1),28,C.white,Enum.Font.GothamBold)
UI.rFallback.TextXAlignment=Enum.TextXAlignment.Center
UI.launcherImage=imageLabel(UI.launcherArt,"LauncherR",UDim2.fromScale(0,0),UDim2.fromScale(1,1))
UI.launcherImage.ZIndex=2;UI.rFallback.ZIndex=2
local launcherImgCorner = Instance.new("UICorner");launcherImgCorner.CornerRadius = UDim.new(0, 8);launcherImgCorner.Parent = UI.launcherImage
UI.launcherShine=imageLabel(UI.launcherArt,"LauncherShine",UDim2.fromScale(0,0),UDim2.fromScale(1,1))
UI.launcherShine.ZIndex=3;UI.launcherShine.Active=false
local launcherShineCorner = Instance.new("UICorner");launcherShineCorner.CornerRadius = UDim.new(0, 8);launcherShineCorner.Parent = UI.launcherShine
alpha(UI.launcherShine,"ImageTransparency",1)
UI.launcherSweep=gradient(UI.launcherShine,{C.ice,C.chrome,C.light},-24)
fadeGradient(UI.launcherSweep)
UI.recovery=make("ImageButton",UI.screen,{Name="Recover",Image="",BackgroundColor3=C.panel,Size=UDim2.fromOffset(40,40),Position=UDim2.new(0,8,.5,-20),AutoButtonColor=false,Visible=false})
corner(UI.recovery,10);stroke(UI.recovery,C.light,.3)
UI.recoveryFallback=label(UI.recovery,"RecoveryFallback","R",UDim2.fromScale(0,0),UDim2.fromScale(1,1),22,C.white,Enum.Font.GothamBold)
UI.recoveryFallback.TextXAlignment=Enum.TextXAlignment.Center
UI.recoveryImage=imageLabel(UI.recovery,"RecoveryR",UDim2.fromScale(0,0),UDim2.fromScale(1,1))
local recoveryImgCorner = Instance.new("UICorner");recoveryImgCorner.CornerRadius = UDim.new(0, 8);recoveryImgCorner.Parent = UI.recoveryImage

UI.launcherImage.Image = MINIMIZE_URI
UI.recoveryImage.Image = MINIMIZE_URI

local LoadToast={};LoadToast.__index=LoadToast
function LoadToast.new()
    UI.toastProgress=make("NumberValue",UI.gui,{Name="ToastProgress",Value=0})
    local host=frame(UI.screen,"LoadNotification",UDim2.fromOffset(0,0),UDim2.fromOffset(330,90),nil,1,"notification")
    host.AnchorPoint=Vector2.new(1,1);host.ZIndex=12;host.Active=false;host.ClipsDescendants=false
    local face=frame(host,"NotificationFace",UDim2.fromScale(0,0),UDim2.fromScale(1,1),Color3.new(1,1,1),0)
    face.ZIndex=2;face.Active=false;corner(face,14)
    gradient(face,{Color3.fromRGB(35,25,10),C.black,Color3.fromRGB(28,20,8)},26)
    local edge=stroke(face,Color3.new(1,1,1),.40,1)
    local edgeLight=gradient(edge,{C.deep,C.violet,C.light,C.chrome},18)
    local neon=NeonFlow.new(face,"NotificationNeon",13,1.9,edgeLight)
    local badge=frame(face,"SuccessBadge",UDim2.fromOffset(15,27),UDim2.fromOffset(34,34),Color3.new(1,1,1))
    badge.Active=false;badge.ZIndex=4;corner(badge,11)
    gradient(badge,{Color3.fromRGB(70,50,18),Color3.fromRGB(30,20,8)},45)
    local badgeEdge=stroke(badge,C.light,.46,1)
    gradient(badgeEdge,{C.violet,C.light,C.chrome},35)
    local badgeScale=make("UIScale",badge,{Scale=.94})
    for _,line in ipairs({{12,20,7.1,45},{19.5,17.5,15.6,-50}}) do
        local mark=frame(badge,"SuccessCheck",UDim2.fromOffset(line[1],line[2]),UDim2.fromOffset(line[3],2),C.light,0)
        mark.AnchorPoint=Vector2.new(.5,.5);mark.Rotation=line[4];mark.Active=false;corner(mark,2)
    end
    local title=label(face,"NotificationBrand","139autx",UDim2.fromOffset(61,11),UDim2.new(1,-78,0,24),19,C.white,Enum.Font.GrenzeGotisch)
    title.Active=false;title.ZIndex=4
    local message=label(face,"NotificationMessage","脚本已成功加载\n祝你使用愉快 :))",UDim2.fromOffset(61,35),UDim2.new(1,-78,0,43),18,C.silver,OPTION_FONT)
    message.TextWrapped=true;message.TextTruncate=Enum.TextTruncate.None;message.Active=false;message.ZIndex=4
    local glint=frame(face,"NotificationEdgeLight",UDim2.new(.1,0,0,0),UDim2.new(.48,0,0,1),Color3.new(1,1,1),.32)
    glint.Active=false;glint.ZIndex=3
    local glintWash=gradient(glint,{C.violet,C.light,C.chrome},0);fadeGradient(glintWash)
    local self=setmetatable({host=host,phase="prepared",progress=UI.toastProgress},LoadToast)
    self.neon=neon;self.badgeScale=badgeScale;self.badgeEdge=badgeEdge;self.glint=glint
    self.connection=connect(self.progress.Changed,function() self:position();refreshAlpha() end)
    self:resize()
    return self
end
function LoadToast:start()
    self.started=os.clock();self.phase="entering"
    UI.gui:SetAttribute("LoadNotification","entering")
    uTween(self.progress,.48,{Value=1})
end
function LoadToast:position()
    if self.phase=="done" then return end
    self.host.Position=UDim2.new(1,-16+(self.width+78)*(1-self.progress.Value),1,-26)
    self.badgeScale.Scale=.94+.06*self.progress.Value
end
function LoadToast:resize()
    if self.phase=="done" then return end
    self.width=math.min(330,math.max(200,UI.screen.AbsoluteSize.X-32))
    self.host.Size=UDim2.fromOffset(self.width,90)
    self:position()
end
function LoadToast:destroy()
    if self.phase=="done" then return end
    self.phase="done";self.connection:Disconnect()
    self.host:Destroy();self.progress:Destroy();UI.toastProgress=nil
    self.neon=nil;self.badgeScale=nil;self.badgeEdge=nil;self.glint=nil;self.host=nil;self.progress=nil
    UI.gui:SetAttribute("LoadNotification","done")
end
function LoadToast:dismiss(seconds)
    if self.phase=="done" then return end
    self.phase="exiting";self.endsAt=os.clock()+seconds
    UI.gui:SetAttribute("LoadNotification","exiting")
    uTween(self.progress,seconds,{Value=0})
end
function LoadToast:update(now,time)
    if self.phase=="done" then return end
    local elapsed=now-self.started
    if self.endsAt and now>=self.endsAt then self:destroy();return end
    if elapsed>=4.48 and self.phase~="exiting" then
        self:dismiss(.42)
    elseif elapsed>=.48 and self.phase=="entering" then
        self.phase="holding";UI.gui:SetAttribute("LoadNotification","holding")
    end
    self.neon:update(time,.17)
    self.glint.Position=UDim2.new(.23+.20*math.sin(time*.65),0,0,0)
    alpha(self.badgeEdge,"Transparency",.42+.08*math.sin(time*1.2)^2)
end
UI.loadToast=LoadToast.new()

for _,record in ipairs(buttons) do
    for _,child in ipairs(record.button:GetChildren()) do
        if child:IsA("GuiObject") and child~=record.face then child.Parent=record.face;child.ZIndex=4 end
    end
end

local layout={}
local function applyPane()
    if not layout.width then return end
    local p=UI.paneProgress.Value
    UI.reveal.Size=UDim2.fromOffset(layout.panelWidth*p,layout.height)
    UI.reveal.Visible=p>.001
    UI.window.Size=UDim2.fromOffset(layout.dockWidth+(layout.gap+layout.panelWidth)*p,layout.height)
    UI.panel.Position=UDim2.fromOffset(4-12*(1-p),4)
    UI.foldIcon.Rotation=180*(1-p)
    UI.selectionLight.Visible=UIstate.paneOpen
    refreshAlpha()
end
local function applyPage()
    pages[UIstate.page].Position=UDim2.fromOffset(-8*(1-UI.pageFade.Value),0)
    refreshAlpha()
end
local function recenter()
    local v=UI.screen.AbsoluteSize
    UI.window.Position=UDim2.fromOffset(math.floor((v.X-UI.window.Size.X.Offset)/2),math.floor((v.Y-layout.height)/2))
    UI.launcher.Position=UDim2.fromOffset(18,math.max(12,math.floor(v.Y*.5-34)))
end
local function resize(initial)
    local v=UI.screen.AbsoluteSize
    if v.X<1 or v.Y<1 then return end
    UI.loadToast:resize()
    layout.width=math.min(880,math.floor(v.X*(v.X<600 and .94 or .86)))
    layout.height=math.min(420,math.floor(v.Y*.82))
    layout.dockWidth=v.X<320 and 110 or (v.X<600 and 126 or 170)
    layout.gap=8;layout.panelWidth=math.max(150,layout.width-layout.dockWidth-layout.gap)
    local dw,h=layout.dockWidth,layout.height
    UI.dock.Size=UDim2.fromOffset(dw,h)
    UI.dockCrown.Visible=dw>=150
    UI.brand.Position=UDim2.fromOffset(dw>=150 and 46 or 8,8)
    UI.brand.Size=UDim2.fromOffset(dw-(dw>=150 and 52 or 16),44)
    UI.brand.TextSize=dw>=150 and 25 or (dw<120 and 22 or 24)
    local top=h<320 and 58 or 76
    UI.dockDivider.Position=UDim2.fromOffset(14,top-12)
    UI.dragArea.Size=UDim2.new(1,0,0,top-12)
    UI.nav.Position=UDim2.fromOffset(9,top)
    local available=h-top-60
    local step=math.clamp(math.floor(available/5),30,50)
    UI.nav.Size=UDim2.new(1,-18,0,available)
    UI.nav.CanvasSize=UDim2.fromOffset(0,#navigation*step)
    layout.navStep=step
    for _,n in pairs(navigation) do
        n.button.Position=UDim2.fromOffset(0,(n.index-1)*step)
        n.button.Size=UDim2.new(1,-3,0,step-5)
        n.icon.Position=UDim2.fromOffset(dw>=150 and 12 or 8,(step-5-20)/2)
        n.icon.Visible=dw>=120
        n.caption.Position=UDim2.fromOffset(dw>=150 and 45 or (dw<120 and 12 or 36),0)
        n.caption.Size=UDim2.new(1,dw>=150 and -51 or (dw<120 and -20 or -39),1,0)
        n.caption.TextSize=dw>=150 and 19 or 17
    end
    UI.selectionLight.Position=UDim2.fromOffset(0,(navigation[UIstate.page].index-1)*step+(step-23)/2)
    UI.controls.Size=UDim2.fromOffset(dw-24,36)
    UI.Minimize.Position=UDim2.new(.5,-20,0,0)
    UI.Minimize.Size=UDim2.fromOffset(40,36)
    controlArtwork.Minimize.glyph.Position=UDim2.fromOffset(9,7)
    UI.reveal.Position=UDim2.fromOffset(dw+layout.gap,0)
    local pw=layout.panelWidth-8
    UI.panel.Size=UDim2.fromOffset(pw,h-8)
    local wide=pw>=440
    local headerH=wide and 66 or (pw>=310 and 92 or 114)
    UI.header.Size=UDim2.new(1,-32,0,headerH)
    UI.header.Position=UDim2.fromOffset(16,0)
    UI.pageTitle.Position=UDim2.fromOffset(0,wide and 6 or 4)
    UI.pageTitle.Size=UDim2.fromOffset(wide and (pw>=570 and 116 or 80) or pw-32,wide and 54 or 36)
    local profileY=wide and 17 or 44
    local profileX=wide and (pw>=570 and 132 or 96) or 0
    UI.avatarPlate.Position=UDim2.fromOffset(profileX,profileY)
    UI.avatarPlate.Visible=pw>=160
    UI.userID.Position=UDim2.fromOffset(profileX+41,profileY)
    UI.userID.Size=UDim2.fromOffset(wide and pw-32-profileX-41-110 or math.max(84,pw-78),32)
    UI.sessionDot.Position=UDim2.fromOffset(wide and pw-136 or (pw>=310 and pw-136 or 4),wide and 30 or (pw>=310 and 57 or 89))
    UI.session.Position=UDim2.fromOffset(wide and pw-122 or (pw>=310 and pw-122 or 17),wide and 17 or (pw>=310 and 44 or 76))
    UI.session.Size=UDim2.fromOffset(94,32)
    if not wide and pw>=310 then UI.userID.Size=UDim2.fromOffset(pw-196,32) end
    if pw<160 then UI.userID.Position=UDim2.fromOffset(0,profileY);UI.userID.Size=UDim2.fromOffset(pw-32,32) end
    UI.panelDrag.Size=UDim2.new(1,0,0,headerH)
    UI.headerLine.Position=UDim2.fromOffset(16,headerH)
    UI.content.Position=UDim2.fromOffset(12,headerH+12)
    UI.content.Size=UDim2.new(1,-24,1,-headerH-48)
    local cw=pw-24
    local narrow=cw<360
    local heroHeight=narrow and 280 or math.min(300,math.max(200,h-8-headerH-54))
    UI.hero.Size=UDim2.new(1,-8,0,heroHeight)
    UI.heroTitle.TextSize=narrow and math.min(36,math.floor((cw-28)/3)) or math.min(50,math.floor(cw*.46/3))
    UI.heroTitle.Position=UDim2.fromOffset(narrow and 14 or 22,narrow and 4 or 12)
    UI.heroTitle.Size=UDim2.fromOffset(narrow and cw-36 or math.min(268,cw*.48),narrow and 50 or math.min(96,heroHeight-92))
    UI.emblemHost.Size=UDim2.fromOffset(narrow and math.min(cw-38,152) or math.min(cw*.43,232),narrow and 104 or heroHeight-24)
    UI.emblemHost.Position=narrow and UDim2.new(.5,-UI.emblemHost.Size.X.Offset/2,0,54) or UDim2.new(1,-UI.emblemHost.Size.X.Offset-14,0,12)
    UI.status.Position=UDim2.fromOffset(narrow and 14 or 22,narrow and 172 or heroHeight-134)
    UI.status.Size=UDim2.fromOffset(narrow and cw-28 or math.min(240,cw*.55),106)
    local compact=narrow and cw<185
    UI.statusLabel.Size=UDim2.fromOffset(compact and 46 or 62,24)
    UI.versionLabel.Size=UDim2.fromOffset(compact and 46 or 62,22)
    UI.authorLabel.Size=UDim2.fromOffset(compact and 46 or 62,22)
    UI.qqLabel.Size=UDim2.fromOffset(compact and 46 or 62,22)
    UI.statusLabel.TextSize=compact and 14 or 16;UI.versionLabel.TextSize=compact and 14 or 15
    UI.authorLabel.TextSize=compact and 14 or 15;UI.qqLabel.TextSize=compact and 14 or 15
    UI.statusDot.Visible=not compact
    UI.statusValue.Position=UDim2.fromOffset(compact and 52 or 82,0)
    UI.statusValue.Size=UDim2.new(1,compact and -52 or -82,0,24)
    UI.statusValue.TextSize=compact and 14 or 16
    UI.versionValue.Position=UDim2.fromOffset(compact and 52 or 71,26)
    UI.versionValue.Size=UDim2.new(1,compact and -52 or -71,0,22)
    UI.authorValue.Position=UDim2.fromOffset(compact and 52 or 71,52)
    UI.authorValue.Size=UDim2.new(1,compact and -52 or -71,0,22)
    UI.qqValue.Position=UDim2.fromOffset(compact and 52 or 71,78)
    UI.qqValue.Size=UDim2.new(1,compact and -52 or -71,0,22)
    pages["主页"].CanvasSize=UDim2.fromOffset(0,heroHeight+10)
    UI.gui:SetAttribute("NavigationStep",step)
    applyPane();applyPage()
    if initial then recenter() end
end
local function setPane(open)
    if UIstate.target=="closed" then return end
    UIstate.paneOpen=open;UI.gui:SetAttribute("PanelOpen",open)
    uTween(UI.paneProgress,.32,{Value=open and 1 or 0})
    UI.selectionLight.Visible=open
end
local function selectPage(name,toggle)
    if UIstate.target=="closed" then return end
    if toggle and name==UIstate.page and UIstate.paneOpen then setPane(false);return end
    local changed=UIstate.page~=name
    UIstate.page=name;UI.gui:SetAttribute("Page",name)
    for other,page in pairs(pages) do page.Visible=other==name end
    local page=pages[name];page.CanvasPosition=Vector2.zero
    pcall(function() page:ResetScrollVelocity() end)
    UI.pageTitle.Text=name
    UI.pageTitle.FontFace=optionFont
    for other,n in pairs(navigation) do
        local selected=other==name
        n.fx.selected=selected
        uTween(n.fx.selection,.24,{Value=selected and 1 or 0})
        uTween(n.caption,.22,{TextColor3=selected and C.white or C.muted})
        tintIcon(n.icon,selected and C.light or C.silver)
    end
    uTween(UI.selectionLight,.22,{Position=UDim2.fromOffset(0,(navigation[name].index-1)*layout.navStep+(layout.navStep-23)/2)})
    if changed then UI.pageFade.Value=0;uTween(UI.pageFade,.24,{Value=1}) end
    setPane(true)
end
for name,n in pairs(navigation) do connect(n.button.Activated,function() selectPage(name,true) end) end
connect(UI.paneProgress.Changed,applyPane)
connect(UI.pageFade.Changed,applyPage)
connect(UI.windowFade.Changed,refreshAlpha)
connect(UI.launcherFade.Changed,function()
    UI.launcherScale.Scale=.94+.06*UI.launcherFade.Value;refreshAlpha()
end)
connect(UI.zoom.Changed,function() UI.scale.Scale=UI.zoom.Value end)
connect(UI.screen:GetPropertyChangedSignal("AbsoluteSize"),function() resize(false) end)
local function offscreen(object)
    local p,s=object.AbsolutePosition,object.AbsoluteSize;local v=UI.screen.AbsoluteSize
    return p.X+s.X<8 or p.Y+s.Y<8 or p.X>v.X-8 or p.Y>v.Y-8
end

local uiHidden = false
local function hideAll()
    if not UIstate.alive or UIstate.target=="closed" or uiHidden then return end
    uiHidden = true
    UI.gui:SetAttribute("Minimized", true)
    UIstate.target = "minimized"
    UI.launcher.Visible = true
    local winTween = TweenService:Create(UI.windowFade, TweenInfo.new(.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = 0})
    local launchTween = TweenService:Create(UI.launcherFade, TweenInfo.new(.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = 1})
    winTween:Play(); launchTween:Play()
    winTween.Completed:Connect(function()
        if uiHidden then UI.window.Visible = false end
    end)
end
local function showAll()
    if not UIstate.alive or UIstate.target=="closed" or not uiHidden then return end
    uiHidden = false
    UI.gui:SetAttribute("Minimized", false)
    UIstate.target = "open"
    if offscreen(UI.window) then recenter() end
    UI.window.Visible = true
    local winTween = TweenService:Create(UI.windowFade, TweenInfo.new(.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = 1})
    local launchTween = TweenService:Create(UI.launcherFade, TweenInfo.new(.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = 0})
    winTween:Play(); launchTween:Play()
    winTween.Completed:Connect(function()
        if not uiHidden then UI.launcher.Visible = false end
    end)
end
connect(UI.Minimize.Activated,function()
    if UIstate.target=="closed" then return end
    if uiHidden then showAll() else hideAll() end
end)
connect(UI.launcher.Activated,function()
    if UIstate.suppressLauncherUntil and os.clock()<UIstate.suppressLauncherUntil then return end
    if uiHidden then showAll() else hideAll() end
end)
connect(UI.recovery.Activated,function() recenter();showAll() end)
local function beginDrag(target,input)
    if UIstate.target=="closed" or UIstate.drag then return end
    local kind=input.UserInputType
    if kind~=Enum.UserInputType.MouseButton1 and kind~=Enum.UserInputType.Touch then return end
    if target==UI.launcher then UIstate.suppressLauncherUntil=nil end
    UIstate.drag={target=target,input=input,touch=kind==Enum.UserInputType.Touch,start=input.Position,position=target.Position,moved=false}
end
connect(UI.dragArea.InputBegan,function(input) beginDrag(UI.window,input) end)
connect(UI.panelDrag.InputBegan,function(input) beginDrag(UI.window,input) end)
connect(UI.launcher.InputBegan,function(input)
    beginDrag(UI.launcher,input)
    if UIstate.drag and UIstate.drag.target==UI.launcher and UIstate.drag.input==input then
        uTween(UI.launcherPress,.12,{Scale=.965})
    end
end)
connect(Input.InputChanged,function(input)
    local drag=UIstate.drag
    if not drag then return end
    if drag.touch and input~=drag.input then return end
    if not drag.touch and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local delta=input.Position-drag.start
    if not drag.moved and delta.Magnitude<5 then return end
    drag.moved=true
    drag.target.Position=UDim2.new(drag.position.X.Scale,drag.position.X.Offset+delta.X,drag.position.Y.Scale,drag.position.Y.Offset+delta.Y)
    if drag.target==UI.launcher then UIstate.launcherMoved=true end
end)
local function endDrag(input,force)
    local drag=UIstate.drag
    if not drag then return end
    if not force and ((drag.touch and input~=drag.input) or (not drag.touch and input.UserInputType~=Enum.UserInputType.MouseButton1)) then return end
    if drag.target==UI.launcher then
        uTween(UI.launcherPress,.2,{Scale=1})
        if drag.moved then UIstate.suppressLauncherUntil=os.clock()+.4 end
    end
    UIstate.drag=nil
end
connect(Input.InputEnded,function(input) endDrag(input,false) end)
connect(Input.WindowFocusReleased,function() endDrag(nil,true) end)
connect(Input.InputBegan,function(input,processed)
    if processed or Input:GetFocusedTextBox() then return end
    if input.KeyCode==Enum.KeyCode.RightShift then
        if uiHidden then showAll() else hideAll() end
    end
end)

local function decorateControl(row, radius)
    local scale = make("UIScale", row, {Scale = 1})
    local edge = stroke(row, Color3.new(1,1,1), .58, 1)
    local edgeGradient = gradient(edge,{C.steel,C.light,C.silver,C.deep,C.violet},34)
    local neon = NeonFlow.new(row,"ControlNeon",radius or 11,#buttons*1.17,edgeGradient)
    neon.fill.ZIndex = 1
    local lip = frame(row,"ControlLip",UDim2.fromOffset(11,1),UDim2.new(1,-22,0,1),C.chrome,.84)
    local lipGradient = gradient(lip,{C.violet,C.light,C.chrome},0); fadeGradient(lipGradient)
    local sheen = frame(row,"ControlSheen",UDim2.fromOffset(2,2),UDim2.new(1,-4,1,-4),C.white,1)
    corner(sheen,9)
    local light = gradient(sheen,{C.light,C.white,C.ice},25); fadeGradient(light)
    lip.ZIndex = 2; sheen.ZIndex = 2
    local record = {button=row, face=row, scale=scale, edge=edge, sheen=sheen, light=light, lip=lip,
        selectedGradient=nil, neon=neon, hover=false, selected=false, pressed=false,
        energy=make("NumberValue",row,{Name="ControlEnergy",Value=0}),
        selection=make("NumberValue",row,{Name="ControlSelection",Value=0})}
    record.reflection = addReflection(sheen, light, .13)
    buttons[#buttons+1] = record
    connect(record.energy.Changed,function() updateButtonLight(record) end)
    connect(record.selection.Changed,function() updateButtonLight(record) end)
    connect(row.MouseEnter,function() record.hover=true; uTween(record.energy,.2,{Value=.65}); VFX.reflections:request(record.reflection) end)
    connect(row.MouseLeave,function() record.hover=false; if not record.pressed then uTween(record.energy,.28,{Value=0}) end end)
    return record
end

local function AddToggle(parent, name, title, default, callback)
    local row = frame(parent, name, UDim2.fromOffset(5, 10), UDim2.fromOffset(CONTROL_WIDTH, 56), C.panel)
    corner(row, 12)
    stroke(row, C.line, .45, 1)
    local lbl = label(row, "Label", title, UDim2.fromOffset(16, 0), UDim2.new(1, -90, 1, 0), 18, C.white, OPTION_FONT)
    local val = default or false
    local track = frame(row, "Track", UDim2.new(1, -66, .5, -10), UDim2.fromOffset(52, 20), C.black)
    track.AnchorPoint = Vector2.new(1, .5); corner(track, 10)
    local trackStroke = stroke(track, C.steel, .6, 1)
    local knob = frame(track, "Knob", UDim2.fromOffset(val and 32 or 3, 3), UDim2.fromOffset(14, 14), C.white)
    corner(knob, 7)
    local btn = make("TextButton", row, {Name = "Click", Text = "", BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromScale(1, 1), AutoButtonColor = false})
    local function paint()
        uTween(knob, .2, {Position = UDim2.fromOffset(val and 32 or 3, 3), BackgroundColor3 = val and C.violet or C.white})
        uTween(trackStroke, .2, {Color = val and C.violet or C.steel, Transparency = val and .15 or .6})
        uTween(lbl, .2, {TextColor3 = val and C.violet or C.white})
    end
    paint()
    btn.MouseButton1Click:Connect(function()
        val = not val
        paint()
        if callback then callback(val) end
    end)
    decorateControl(row, 12)
    return row
end

local function AddSlider(parent, name, title, min, max, default, callback)
    local row = frame(parent, name, UDim2.fromOffset(5, 10), UDim2.fromOffset(CONTROL_WIDTH, 66), C.panel)
    corner(row, 12)
    stroke(row, C.line, .45, 1)
    local lbl = label(row, "Label", title, UDim2.fromOffset(16, 4), UDim2.new(1, -100, 0, 24), 16, C.white, OPTION_FONT)
    local valLbl = label(row, "Value", tostring(default), UDim2.new(1, -80, 0, 4), UDim2.fromOffset(64, 24), 16, C.violet, OPTION_FONT)
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    local track = frame(row, "Track", UDim2.fromOffset(16, 38), UDim2.new(1, -32, 0, 10), C.black)
    corner(track, 5)
    local fill = frame(track, "Fill", UDim2.fromOffset(0, 0), UDim2.new((default-min)/(max-min), 0, 1, 0), C.violet)
    corner(fill, 5)
    local dragBtn = make("TextButton", row, {Name = "DragArea", Text = "", BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 32), AutoButtonColor = false})
    local currentValue = default
    local function updateFromX(x)
        local trackAbs = track.AbsolutePosition
        local trackW = track.AbsoluteSize.X
        local ratio = math.clamp((x - trackAbs.X) / math.max(1, trackW), 0, 1)
        currentValue = math.floor(min + (max - min) * ratio + .5)
        fill.Size = UDim2.new(ratio, 0, 1, 0)
        valLbl.Text = tostring(currentValue)
        if callback then callback(currentValue) end
    end
    dragBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            updateFromX(input.Position.X)
            local moveC
            moveC = Input.InputChanged:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
                    updateFromX(inp.Position.X)
                end
            end)
            local endC
            endC = Input.InputEnded:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    if moveC then moveC:Disconnect(); moveC = nil end
                    if endC then endC:Disconnect(); endC = nil end
                end
            end)
        end
    end)
    decorateControl(row, 12)
    return row
end

local function AddDropdown(parent, name, title, options, default, callback)
    local row = frame(parent, name, UDim2.fromOffset(5, 10), UDim2.fromOffset(CONTROL_WIDTH, 56), C.panel)
    corner(row, 12)
    stroke(row, C.line, .45, 1)
    local lbl = label(row, "Label", title, UDim2.fromOffset(16, 0), UDim2.new(0.45, -16, 1, 0), 16, C.white, OPTION_FONT)
    local selected = default or options[1]
    local holder = frame(row, "Holder", UDim2.new(0.45, 4, 0.5, -18), UDim2.new(0.55, -16, 0, 36), C.base, 0)
    corner(holder, 8)
    stroke(holder, C.violet, .35, 1)
    holder.ZIndex = 6
    local valLbl = label(holder, "Value", selected, UDim2.fromOffset(8, 0), UDim2.new(1, -26, 1, 0), 15, C.light, OPTION_FONT)
    valLbl.ZIndex = 7
    local arrow = label(holder, "Arrow", "▼", UDim2.fromOffset(0, 0), UDim2.new(1, -20, 1, 0), 11, C.muted, OPTION_FONT)
    arrow.TextXAlignment = Enum.TextXAlignment.Right
    arrow.ZIndex = 7
    local listFrame = frame(row, "List", UDim2.new(0.45, 4, 0, 50), UDim2.new(0.55, -16, 0, #options * 30 + 4), C.panel, 0)
    listFrame.Visible = false
    listFrame.ZIndex = 8
    listFrame.ClipsDescendants = true
    corner(listFrame, 8)
    stroke(listFrame, C.line, .3, 1)
    local open = false
    local items = {}
    for i, opt in ipairs(options) do
        local item = frame(listFrame, "Item_"..i, UDim2.fromOffset(2, 2 + (i-1)*30), UDim2.new(1, -4, 0, 26), C.panel, .2)
        item.ZIndex = 9
        corner(item, 6)
        local itemLbl = label(item, "Text", opt, UDim2.fromOffset(8, 0), UDim2.new(1, -8, 1, 0), 14, C.silver, OPTION_FONT)
        itemLbl.ZIndex = 10
        item.MouseEnter:Connect(function() if opt ~= selected then itemLbl.TextColor3 = C.light end end)
        item.MouseLeave:Connect(function() itemLbl.TextColor3 = (opt == selected) and C.white or C.silver end)
        item.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                selected = opt
                valLbl.Text = opt
                for _, it in ipairs(items) do
                    if it.opt == selected then it.lbl.TextColor3 = C.white else it.lbl.TextColor3 = C.silver end
                end
                open = false
                listFrame.Visible = false
                if callback then callback(opt) end
            end
        end)
        items[#items+1] = {opt = opt, lbl = itemLbl}
        if opt == selected then itemLbl.TextColor3 = C.white end
    end
    holder.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            open = not open
            listFrame.Visible = open
        end
    end)
    decorateControl(row, 12)
    return row
end

local function AddTextbox(parent, name, title, default, callback)
    local row = frame(parent, name, UDim2.fromOffset(5, 10), UDim2.fromOffset(CONTROL_WIDTH, 56), C.panel)
    corner(row, 12)
    stroke(row, C.line, .45, 1)
    local lbl = label(row, "Label", title, UDim2.fromOffset(16, 0), UDim2.new(0.4, -16, 1, 0), 18, C.white, OPTION_FONT)
    local box = frame(row, "Box", UDim2.new(0.6, -20, 0, 24), UDim2.fromOffset(0, 24), C.base)
    box.Position = UDim2.new(0.4, 4, 0.5, -12)
    box.Size = UDim2.new(0.6, -20, 0, 24)
    corner(box, 8)
    stroke(box, C.violet, .35, 1)
    local input = make("TextBox", box, {Name = "Input", Text = default or "",
        Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0),
        BackgroundTransparency = 1, TextColor3 = C.white, Font = Enum.Font.Gotham,
        TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, ClearTextOnFocus = false})
    input.FocusLost:Connect(function()
        if callback then callback(input.Text) end
    end)
    decorateControl(row, 12)
    return row
end

local Tab = {}
Tab.__index = Tab
local pageYOffset = {["主页"]=10, ["Volley Bomb"]=10}

function Tab:Section(title)
    local pageName = self._page
    local page = pageMap[pageName]
    local y = pageYOffset[pageName]
    
    local secHeader = label(page, "Sec_"..title..y, title, UDim2.fromOffset(10, y), UDim2.fromOffset(CONTROL_WIDTH, 30), 16, C.light, OPTION_FONT)
    pageYOffset[pageName] = y + 36
    page.CanvasSize = UDim2.fromOffset(0, pageYOffset[pageName] + 20)
    return self
end

function Tab:Button(text, callback)
    local pageName = self._page
    local y = pageYOffset[pageName]
    local btn, fx = uiButton(pageMap[pageName], "Btn_"..text..y, UDim2.fromOffset(5, y), UDim2.fromOffset(CONTROL_WIDTH, 56))
    btn.Active = true
    label(btn, "Cap", text, UDim2.fromOffset(16, 0), UDim2.new(1, -32, 1, 0), 18, C.white, OPTION_FONT)
    btn.Activated:Connect(function()
        if callback then callback() end
    end)
    pageYOffset[pageName] = y + 64
    pageMap[pageName].CanvasSize = UDim2.fromOffset(0, pageYOffset[pageName] + 20)
    return btn
end

function Tab:Toggle(text, default, callback)
    local pageName = self._page
    local y = pageYOffset[pageName]
    local row = AddToggle(pageMap[pageName], "Tg_"..text..y, text, default, callback)
    row.Position = UDim2.fromOffset(5, y)
    pageYOffset[pageName] = y + 64
    pageMap[pageName].CanvasSize = UDim2.fromOffset(0, pageYOffset[pageName] + 20)
    return row
end

function Tab:Slider(text, min, max, default, callback)
    local pageName = self._page
    local y = pageYOffset[pageName]
    local row = AddSlider(pageMap[pageName], "Sl_"..text..y, text, min, max, default, callback)
    row.Position = UDim2.fromOffset(5, y)
    pageYOffset[pageName] = y + 74
    pageMap[pageName].CanvasSize = UDim2.fromOffset(0, pageYOffset[pageName] + 20)
    return row
end

function Tab:Dropdown(text, options, default, callback)
    local pageName = self._page
    local y = pageYOffset[pageName]
    local row = AddDropdown(pageMap[pageName], "Dd_"..text..y, text, options, default, callback)
    row.Position = UDim2.fromOffset(5, y)
    pageYOffset[pageName] = y + 64
    pageMap[pageName].CanvasSize = UDim2.fromOffset(0, pageYOffset[pageName] + 20)
    return row
end

function Tab:Textbox(text, default, callback)
    local pageName = self._page
    local y = pageYOffset[pageName]
    local row = AddTextbox(pageMap[pageName], "Tb_"..text..y, text, default, callback)
    row.Position = UDim2.fromOffset(5, y)
    pageYOffset[pageName] = y + 64
    pageMap[pageName].CanvasSize = UDim2.fromOffset(0, pageYOffset[pageName] + 20)
    return row
end

function Tab:Label(text)
    local pageName = self._page
    local y = pageYOffset[pageName]
    local lbl = label(pageMap[pageName], "Lbl_"..text..y, text, UDim2.fromOffset(8, y), UDim2.fromOffset(CONTROL_WIDTH, 24), 14, C.muted, OPTION_FONT)
    pageYOffset[pageName] = y + 32
    pageMap[pageName].CanvasSize = UDim2.fromOffset(0, pageYOffset[pageName] + 20)
    return lbl
end

function Tab:Divider()
    local pageName = self._page
    local y = pageYOffset[pageName]
    local div = frame(pageMap[pageName], "Div_"..y, UDim2.fromOffset(8, y+4), UDim2.fromOffset(CONTROL_WIDTH-16, 1), C.line, 0.5)
    pageYOffset[pageName] = y + 16
    pageMap[pageName].CanvasSize = UDim2.fromOffset(0, pageYOffset[pageName] + 20)
    return div
end

local Window = {}
Window.__index = Window

function Window:Tab(name)
    if not pageMap[name] then
        warn("[139autx] 页面不存在:", name)
        return nil
    end
    local tabObj = setmetatable({_page = name}, Tab)
    tabObj.section = Tab.Section
    return tabObj
end

function Window:SelectPage(name)
    selectPage(name, false)
end

function Club:Window(title)
    local winObj = setmetatable({_title = title}, Window)
    windowObj = winObj
    return winObj
end

local ASSETS={
    IconHome={url=ICON_URI,file="139autx-icon-home-v1.png",bytes=0,images=artworkImages.IconHome},
    IconMain={url=ICON_URI,file="139autx-icon-main-v1.png",bytes=0,images=artworkImages.IconMain},
    IconVisuals={url=ICON_URI,file="139autx-icon-visuals-v1.png",bytes=0,images=artworkImages.IconVisuals},
    IconScripts={url=ICON_URI,file="139autx-icon-scripts-v1.png",bytes=0,images=artworkImages.IconScripts},
    IconSettings={url=ICON_URI,file="139autx-icon-settings-v1.png",bytes=0,images=artworkImages.IconSettings},
    Background={url=BG_URI,file="139autx-background-v3.png",bytes=0,images=artworkImages.Background},
    HeroBackground={url=HERO_BG_URI,file="139autx-hero-bg-v1.png",bytes=0,images=artworkImages.HeroBackground},
    NavBackground={url=NAV_BG_URI,file="139autx-nav-bg-v1.png",bytes=0,images=artworkImages.NavBackground},
    R={url=MINIMIZE_URI,file="139autx-launcher-r-v1.png",bytes=0,images={UI.launcherImage,UI.recoveryImage,UI.launcherShine}},
    X={url=EMBLEM_URI,file="139autx-emblem-x-v1.png",bytes=0,images=artworkImages.Emblem},
    Minimize={url=MINIMIZE_URI,file="139autx-minimize-v1.png",bytes=0,images={controlArtwork.Minimize.image,controlArtwork.Minimize.glow}},
}
local function loadAsset(key,asset)
    if asset.url:match("^rbxassetid://") then
        for _,o in ipairs(asset.images) do
            if asset.rect then o.ImageRectOffset=asset.rect[1];o.ImageRectSize=asset.rect[2] end
            o.Image=asset.url
        end
        UI.gui:SetAttribute("Asset"..key,"assigned")
        pcall(function() ContentProvider:PreloadAsync(asset.images) end)
    end
end
for key,asset in pairs(ASSETS) do uSpawn(function() loadAsset(key,asset) end) end

local function updateClock()
    local seconds=math.max(0,math.floor(os.clock()-startedAt))
    if seconds~=UIstate.lastSecond then
        UIstate.lastSecond=seconds;UI.gui:SetAttribute("ElapsedSeconds",seconds)
        UI.session.Text=string.format("%02d:%02d:%02d",math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
    end
end

resize(true)
selectPage("Zinoos 功能",false)
UI.gui:SetAttribute("PanelOpen",true)
UI.gui:SetAttribute("Minimized",false)
updateClock();refreshAlpha();UI.loadToast:start()

UI.windowFade.Value = 1
UI.launcherFade.Value = 0
UI.launcher.Visible = false

connect(RunService.Heartbeat,function(dt)
    updateClock()
    UIstate.budget+=dt
    UIstate.effectElapsed=(UIstate.effectElapsed or 0)+dt
    local interval=1/VFX_RATE
    if UIstate.budget<interval then return end
    local elapsed=UIstate.effectElapsed;UIstate.effectElapsed=0
    UIstate.budget=UIstate.budget%interval;UIstate.phase+=elapsed
    UIstate.burst=math.max(0,UIstate.burst-elapsed*3)
    local p=UIstate.phase
    UI.loadToast:update(os.clock(),p)
    local pulse=.5+.5*math.sin(p*1.8)
    UI.recovery.Visible=UIstate.target~="closed" and offscreen(UIstate.target=="minimized" and UI.launcher or UI.window)
    if p>=(UIstate.assetPoll or 0) then
        UIstate.assetPoll=p+.2
        UI.avatarFallback.Visible=UI.avatar.Image=="" or not UI.avatar.IsLoaded
        UI.rFallback.Visible=UI.launcherImage.Image=="" or not UI.launcherImage.IsLoaded
        UI.recoveryFallback.Visible=UI.recoveryImage.Image=="" or not UI.recoveryImage.IsLoaded
        UI.xFallback.Visible=UI.xImage.Image=="" or not UI.xImage.IsLoaded
        for name,control in pairs(controlArtwork) do
            control.fallback.Visible=control.image.Image=="" or not control.image.IsLoaded
        end
        for _,sprite in ipairs(iconSprites) do
            local ready=sprite.image.Image~="" and sprite.image.IsLoaded
            for _,line in ipairs(sprite.fallback) do line.Visible=not ready end
        end
    end
    local visibleTarget=uiHidden and UI.launcher or UI.window
    if offscreen(visibleTarget) then return end
    if UI.launcher.Visible and uiHidden then
        local cycle=p%5.1
        local sweep=math.min(1,cycle/1.25)
        UI.launcherSweep.Offset=Vector2.new(-1+2*sweep,0)
        alpha(UI.launcherShine,"ImageTransparency",1-math.sin(sweep*math.pi)^2*.24)
    end
    VFX.reflections:update(elapsed)
    if uiHidden then return end
    for i,fx in ipairs(VFX.surfaces) do
        fx.inward:update(p,UIstate.burst)
        fx.neon:update(p,.105+.015*math.sin(p*.7+i)^2)
        local breath=.5+.5*math.sin(p*.65+i*1.7)
        alpha(fx.beam,"BackgroundTransparency",.72-.12*breath-.12*UIstate.burst)
        fx.beamGradient.Offset=Vector2.new(math.sin(p*.18+i)*.34,0)
    end
    for _,record in ipairs(buttons) do
        record.neon:update(p,.085+record.selection.Value*.11+record.energy.Value*.04)
        if record.selectedGradient then record.selectedGradient.Offset=record.neon.wash.Offset end
    end
    if UIstate.page=="主页" and UIstate.paneOpen then
        UI.heroNeon:update(p,.085)
        UI.emblemNeon:update(p,UIstate.burst)
        alpha(UI.statusDot,"BackgroundTransparency",.08+.12*pulse)
    end
end)

local win = Club:Window("139tvk · Volley Bomb")
local UITab84 = win:Tab("Volley Bomb")

local about = UITab84:section("功能区", true)

-- ═══════════════════════════════════════════════════════════
--  Zinoos Hub · Volley Bomb 全部功能（自动挂载到「Zinoos 功能」页）
-- ═══════════════════════════════════════════════════════════
do
	end
	elevate()
	if typeof(genv.ZinoosVolleyStop) == "function" then pcall(genv.ZinoosVolleyStop); elevate() end
	genv.ZinoosVolleyGen = (typeof(genv.ZinoosVolleyGen) == "number" and genv.ZinoosVolleyGen or 0) + 1
	local token = genv.ZinoosVolleyGen
	local function running() return genv.ZinoosVolleyGen == token end
	if not game:IsLoaded() then game.Loaded:Wait() end
	local player = LocalPlayer
	if not player then return end
	local Shared = Z_ReplicatedStorage:WaitForChild("Shared", 30)
	local Packages = Z_ReplicatedStorage:WaitForChild("Packages", 30)
	local Ball = require(Shared:WaitForChild("Modules"):WaitForChild("Ball"))
	elevate()
	local Net = require(Packages:WaitForChild("Net"))
	elevate()
	local replion = require(Packages:WaitForChild("replion"))
	elevate()

	-- The game keeps the live ball in its BallController. An executor's require()
	-- can hand back a fresh copy, so prefer the copy the game itself uses.
	local function findLive(keys, check)
		if typeof(filtergc) ~= "function" then
			return nil
		end
		local ok, list = pcall(filtergc, "table", { Keys = keys }, false)
		elevate()
		if not ok or type(list) ~= "table" then
			return nil
		end
		for _, candidate in ipairs(list) do
			if type(candidate) == "table" and check(candidate) then
				return candidate
			end
		end
		return nil
	end
	local Controllers = Shared:WaitForChild("Controllers")
	local BallController = require(Controllers:WaitForChild("BallController"))
	elevate()
	if type(BallController._balls) ~= "table" or next(BallController._balls) == nil then
		BallController = findLive({ "_balls", "HitModifiers", "Swing" }, function(t)
			return type(t._balls) == "table" and next(t._balls) ~= nil
		end) or BallController
	end
	local AbilityController = require(Controllers:WaitForChild("AbilityController"))
	elevate()
	if type(AbilityController._lastUsed) ~= "table" then
		AbilityController = findLive({ "_lastUsed", "_active", "ActivateEquipped" }, function()
			return true
		end) or AbilityController
	end

	-- Anti-kick: BallController:Hit checks debug.getmemorycategory(). Game threads
	-- carry their script's name there, but executor threads have an empty one, and
	-- an empty one makes Hit quietly fire "BallService/Resync" with a secret tag,
	-- which gets you kicked. So every hub thread that calls into the game (Swing,
	-- Dive, abilities) first tags itself like the game's own client runtime.
	-- Threads and connections made after this inherit the tag too.
	local GAME_THREAD_TAG = "ClientRunTime"
	local function gameThread()
		if debug.getmemorycategory() ~= GAME_THREAD_TAG then
			pcall(debug.setmemorycategory, GAME_THREAD_TAG)
		end
	end
	gameThread()

	local Info = Z_ReplicatedStorage:WaitForChild("Data"):WaitForChild("Info")
	local function safeRequire(instance)
		local ok, result = pcall(require, instance)
		elevate()
		return ok and result or nil
	end
	local DailyRewards = safeRequire(ReplicatedStorage.Data:FindFirstChild("DailyRewards")) or {}
	local QuestInfo = safeRequire(Info:FindFirstChild("Quests")) or {}
	local AchievementConfig = safeRequire(Info:FindFirstChild("AchievementConfig")) or {}
	local AbilityInfo = safeRequire(Info:FindFirstChild("Abilities")) or {}
	local PackInfo = safeRequire(Info:FindFirstChild("Packs")) or {}
	local AbilityModules = {}
	do
		local folder = Shared:FindFirstChild("Modules") and Shared.Modules:FindFirstChild("Abilities")
		for _, module in ipairs(folder and folder:GetChildren() or {}) do
			AbilityModules[module.Name] = safeRequire(module)
		end
	end

	local Z_VERSION = "1.29.7"
	local STATE = {
		_gen = token,
		version = Z_VERSION,
		-- Play
		autoHit = true,
		autoMove = true,
		autoSpike = true,
		autoDive = true,
		autoServe = true,
		smartAim = true,
		aimMode = "Hardest to save",
		autoAbility = true,
		showLanding = false,
		showPresses = true,
		humanize = true,
		reaction = "Normal",
		nativeFollowups = true,
		trickShots = true,
		spinMoves = true,
		readPlayers = true,
		playerMove = true,
		proPosition = true,
		emotes = true,
		lobbyWander = true,
		autoVote = true,
		voteMode = "Solo",
		autoProServer = true,
		tryhard = false,
		tryhardHops = 0,
		tryhardHold = 0,
		tryhardBest = 0,
		tryhardBestTop = 0,
		tryhardBestId = "",
		-- Shop
		autoBuyAbility = true,
		abilityGoal = "Guardian",
		abilityBuyMode = "Just my main ability",
		skipAbilities = {},
		autoEquipAbility = true,
		autoBuyPacks = true,
		saveForAbility = false,
		packChoice = "Both",
		-- Rewards
		autoDaily = true,
		autoQuests = true,
		autoAchievements = true,
		autoSpin = true,
		autoBountyTiers = true,
		autoBountySpins = true,
		bountyCoinSpins = false,
		aimBounty = true,
		autoTurkey = true,
		autoLikeReward = true,
		autoBoost = true,
		leaveNoob = true,
		matchQueue = "Off",
		-- Player
		antiAfk = true,
		afk = false,
		stayActive = true,
		autoReload = true,
		-- Alerts
		notifications = true,
		fpsBoost = false,
		disable3d = false,
		showTracker = true,
		customFov = false,
		fov = 90,
		dodgeShockwave = true,
		autoHopEmpty = false,
		avoidBlasts = true,
		-- Menu
		toggleKey = "RightControl",
		hideOnStart = false,
		streamerMode = false,
		hubSize = "Normal",
		windTheme = "Zinoos",
		-- Live
		status = "Starting...",
		playStatus = "Waiting for a round",
		rewardStatus = "Waiting",
		shopStatus = "Waiting",
		proStatus = "Checking...",
		toggleControls = {},
	}
	genv.ZinoosVolleyState = STATE

	STATE.ownerUserId = 9346336323
	STATE.admin = LocalPlayer.UserId == STATE.ownerUserId

	local stats = {
		hits = 0,
		bumps = 0,
		spikes = 0,
		perfect = 0,
		dives = 0,
		serves = 0,
		started = os.time(),
		wins0 = nil,
		elims0 = nil,
		money0 = nil,
		lastHit = "None yet",
	}
	STATE.stats = stats

	local runtime = { connections = {}, cleanups = {} }
	local function trackConnection(connection)
		table.insert(runtime.connections, connection)
		return connection
	end
	local function hubCleanup(fn)
		table.insert(runtime.cleanups, fn)
	end

	local function shutdownHub()
		if genv.ZinoosVolleyGen == token then
			genv.ZinoosVolleyGen = token + 1
		end
		STATE._unloaded = true
		for _, connection in ipairs(runtime.connections) do
			pcall(function()
				connection:Disconnect()
			end)
		end
		table.clear(runtime.connections)
		for index = #runtime.cleanups, 1, -1 do
			pcall(runtime.cleanups[index])
			runtime.cleanups[index] = nil
		end
	end
	genv.ZinoosVolleyStop = shutdownHub
	local function unloadHub()
		shutdownHub()
	end

	-- Options --------------------------------------------------------------------
	local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
	local AIM_OPTIONS = { "Hardest to save", "Fastest", "Random player" }
	local REACTION_OPTIONS = { "Fast", "Normal", "Relaxed" }
	local VOTE_OPTIONS = { "Solo", "Duos", "Trios" }
	local PACK_OPTIONS = { "Both", "Ball Pack", "Explosions Pack" }
	local BUY_MODE_OPTIONS = { "Just my main ability", "All abilities" }
	local PACK_NAMES = { ["Ball Pack"] = { "Basic Ball Pack" }, ["Explosions Pack"] = { "Basic Explosions Pack" }, Both = { "Basic Ball Pack", "Basic Explosions Pack" } }
	-- Abilities you can buy with coins, cheapest first.
	local ABILITY_OPTIONS = {}
	do
		local list = {}
		for name, data in pairs(AbilityInfo) do
			if type(data) == "table" and tonumber(data.Price) then
				table.insert(list, { name = name, price = tonumber(data.Price) })
			end
		end
		table.sort(list, function(a, Z_b)
			return a.price < b.price
		end)
		for _, entry in ipairs(list) do
			table.insert(ABILITY_OPTIONS, entry.name)
		end
		if #ABILITY_OPTIONS == 0 then
			ABILITY_OPTIONS = { "Guardian" }
		end
	end
	-- When each ability does the most good:
	-- spike = right before a spike, hit = before any hit, incoming = the ball is
	-- coming into your square, save = you can't reach a ball that will land in it.
	local ABILITY_MOMENT = {
		Superspike = "spike", Curveball = "spike",
		Moonball = "hit", Portal = "hit", TornadoBall = "hit",
		Adrenaline = "incoming",
		-- Magnet and Frozen catch the ball as it comes in so you can spike it
		-- (ability combos); Forcefield still saves balls you can't reach.
		Frozen = "incoming", Magnet = "incoming", Forcefield = "save",
	}

	-- Config ---------------------------------------------------------------------
	local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/VolleyBomb_" .. tostring(LocalPlayer.UserId) .. ".rfld"
	local SAVE_KEYS = {
		"autoHit", "autoMove", "autoSpike", "autoDive", "autoServe", "smartAim", "aimMode", "autoAbility", "showLanding", "showPresses", "humanize", "reaction", "nativeFollowups", "trickShots", "spinMoves", "readPlayers", "playerMove", "proPosition", "emotes", "lobbyWander",
		"autoVote", "voteMode", "autoProServer", "tryhard", "tryhardHops", "tryhardHold", "tryhardBest", "tryhardBestTop", "tryhardBestId", "autoBuyAbility", "abilityGoal", "abilityBuyMode", "skipAbilities", "autoEquipAbility", "autoBuyPacks", "saveForAbility", "packChoice",
		"autoDaily", "autoQuests", "autoAchievements", "autoSpin",
		"autoBountyTiers", "autoBountySpins", "bountyCoinSpins", "aimBounty", "autoTurkey", "autoLikeReward", "autoBoost", "leaveNoob", "matchQueue",
		"antiAfk", "afk", "stayActive", "autoReload", "notifications", "fpsBoost", "disable3d", "showTracker", "customFov", "fov", "dodgeShockwave", "avoidBlasts", "autoHopEmpty",
		"toggleKey", "hideOnStart", "streamerMode", "hubSize", "windTheme",
	}

	local function loadSaved()
		if typeof(readfile) ~= "function" or typeof(isfile) ~= "function" then
			return
		end
		local okExists, exists = pcall(isfile, CONFIG_PATH)
		if not okExists or not exists then
			return
		end
		local ok, saved = pcall(function()
			return HttpService:JSONDecode(readfile(CONFIG_PATH))
		end)
		if not ok or type(saved) ~= "table" then
			return
		end
		for _, key in ipairs(SAVE_KEYS) do
			local value = saved[key]
			if value ~= nil and type(value) == type(STATE[key]) then
				STATE[key] = value
			end
		end
		if not table.find(AIM_OPTIONS, STATE.aimMode) then
			STATE.aimMode = "Hardest to save"
		end
		if not table.find(REACTION_OPTIONS, STATE.reaction) then
			STATE.reaction = "Normal"
		end
		if not table.find({ "Off", "1v1", "2v2", "3v3", "1v1v1v1" }, STATE.matchQueue) then
			STATE.matchQueue = "Off"
		end
		if not table.find(VOTE_OPTIONS, STATE.voteMode) then
			STATE.voteMode = "Solo"
		end
		if not table.find(PACK_OPTIONS, STATE.packChoice) then
			STATE.packChoice = "Both"
		end
		if not table.find(BUY_MODE_OPTIONS, STATE.abilityBuyMode) then
			STATE.abilityBuyMode = "Just my main ability"
		end
		local skips = {}
		for _, name in ipairs(type(STATE.skipAbilities) == "table" and STATE.skipAbilities or {}) do
			if table.find(ABILITY_OPTIONS, name) then
				table.insert(skips, name)
			end
		end
		STATE.skipAbilities = skips
		if not table.find(ABILITY_OPTIONS, STATE.abilityGoal) then
			STATE.abilityGoal = table.find(ABILITY_OPTIONS, "Guardian") and "Guardian" or ABILITY_OPTIONS[#ABILITY_OPTIONS]
		end
	end

	local function saveConfig()
		if typeof(writefile) ~= "function" then
			return
		end
		local data = { ConfigVersion = 1 }
		for _, key in ipairs(SAVE_KEYS) do
			data[key] = STATE[key]
		end
		local ok, encoded = pcall(function()
			return HttpService:JSONEncode(data)
		end)
		if ok then
			if typeof(makefolder) == "function" then
				pcall(makefolder, "Rayfield")
				pcall(makefolder, "Rayfield/Configurations")
				pcall(makefolder, "Rayfield/Configurations/ZinoosHub")
			end
			pcall(writefile, CONFIG_PATH, encoded)
		end
	end
	STATE.saveConfig = saveConfig

	-- Helpers ----------------------------------------------------------------------
	STATE.activity = {}
	local function noteActivity(text)
		text = os.date("%H:%M") .. "  " .. tostring(text)
		table.insert(STATE.activity, 1, text)
		while #STATE.activity > 6 do
			table.remove(STATE.activity)
		end
	end

	local function notify(title, message)
		if STATE.notifications ~= true then
			return
		end
		if type(STATE.toast) == "function" then
			pcall(STATE.toast, title, message)
			return
		end
		pcall(function()
			game:GetService("StarterGui"):SetCore("SendNotification", { Title = title, Text = message, Duration = 5 })
		end)
	end

	-- AFK Black Screen (shared Zinoos version).
	-- Black screen: stops drawing the world (GPU rests, PC runs cool) and covers
	-- the game with black and a live summary. It sits just under the hub menu, so
	-- the menu still opens on top. Potato: lowest graphics, plain materials, no
	-- decals, flat water, no shadows, fog, glow, particles or lights; all of it is
	-- remembered and put back when turned off.
	do
		local perfRun = game:GetService("RunService")
		local perfLighting = game:GetService("Lighting")
		local perfWorkspace = game:GetService("Workspace")
		local perfPlayers = game:GetService("Players")
		local perfCore = game:GetService("CoreGui")
		local perfStarted = os.clock()
		local afkScreen = nil

		local function perfShort(value)
			if type(value) ~= "number" then
				return tostring(value)
			end
			local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td" }
			local index = 1
			local number = math.abs(value)
			while number >= 1000 and index < #suffixes do
				number = number / 1000
				index = index + 1
			end
			if index == #suffixes and number >= 1000 then
				return string.format("%.2e", value)
			end
			local text = number >= 100 and string.format("%.0f", number) or string.format("%.2f", number):gsub("%.?0+$", "")
			return (value < 0 and "-" or "") .. text .. suffixes[index]
		end

		local function perfLines()
			local status = tostring(STATE.status or "Running")
			if STATE.detail and tostring(STATE.detail) ~= "" then
				status = status .. "  ·  " .. tostring(STATE.detail)
			end
			local stats = {}
			local board = perfPlayers.LocalPlayer and perfPlayers.LocalPlayer:FindFirstChild("leaderstats")
			if board then
				for _, value in ipairs(board:GetChildren()) do
					if value:IsA("ValueBase") and #stats < 3 then
						local ok, raw = pcall(function()
							return value.Value
						end)
						if ok then
							table.insert(stats, value.Name .. " " .. perfShort(tonumber(raw) or raw))
						end
					end
				end
			end
			local seconds = math.floor(os.clock() - perfStarted)
			local uptime = string.format("Running %d:%02d:%02d", math.floor(seconds / 3600), (seconds % math.floor(3600) / 60), seconds % 60)
			return { status, table.concat(stats, "   ·   "), uptime }
		end

		local function perfParent()
			local ok, hidden = pcall(function()
				return typeof(gethui) == "function" and gethui() or nil
			end)
			return ok and hidden or perfCore
		end

		-- Just under the hub's menu (WindUI), wherever it lives.
		local function perfOrder(parent)
			-- No menu to sit under any more. Stay at the bottom so toasts and the
			-- on-screen tracker (higher DisplayOrder) still draw on top.
			return 0
		end

		local function destroyScreen()
			if afkScreen then
				local gui = afkScreen
				afkScreen = nil
				pcall(function()
					gui:Destroy()
				end)
			end
		end

		local function buildScreen()
			local parent = perfParent()
			local gui = Instance.new("ScreenGui")
			gui.Name = "ZinoosAfkScreen"
			gui.IgnoreGuiInset = true
			gui.ResetOnSpawn = false
			gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			gui.DisplayOrder = perfOrder(parent)
			local back = Instance.new("Frame")
			back.Size = UDim2.fromScale(1, 1)
			back.BackgroundColor3 = Color3.new(0, 0, 0)
			back.BorderSizePixel = 0
			back.Active = true
			back.Parent = gui
			local function label(y, size, color, bold)
				local text = Instance.new("TextLabel")
				text.BackgroundTransparency = 1
				text.AnchorPoint = Vector2.new(0.5, 0.5)
				text.Position = UDim2.fromScale(0.5, y)
				text.Size = UDim2.new(0.9, 0, 0, size + 8)
				text.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
				text.TextSize = size
				text.TextColor3 = color
				text.TextWrapped = true
				text.Text = ""
				text.Parent = back
				return text
			end
			label(0.38, 30, Color3.fromRGB(162, 75, 255), true).Text = "ZINOOS HUB"
			label(0.43, 13, Color3.fromRGB(150, 150, 160), true).Text = "AFK MODE  ·  THE HUB IS STILL RUNNING"
			local rows = {
				label(0.50, 18, Color3.fromRGB(235, 235, 245)),
				label(0.55, 17, Color3.fromRGB(195, 195, 210)),
				label(0.60, 15, Color3.fromRGB(150, 150, 165)),
			}
			label(0.68, 13, Color3.fromRGB(115, 115, 130)).Text = "Open the hub to turn off AFK Black Screen."
			gui.Parent = parent
			afkScreen = gui
			task.spawn(function()
				while afkScreen == gui and gui.Parent and running() do
					local ok, lines = pcall(perfLines)
					if ok then
						for index, row in ipairs(rows) do
							row.Text = lines[index] or ""
						end
					end
					-- The menu may be built after the black screen: stay under it.
					pcall(function()
						local order = perfOrder(gui.Parent)
						if gui.DisplayOrder ~= order then
							gui.DisplayOrder = order
						end
					end)
					task.wait(1)
				end
			end)
		end

		function STATE.apply3d()
			local on = STATE.disable3d == true and running()
			pcall(function()
				perfRun:Set3dRenderingEnabled(not on)
			end)
			if on and not (afkScreen and afkScreen.Parent) then
				pcall(buildScreen)
			elseif not on then
				destroyScreen()
			end
		end

		hubCleanup(function()
			pcall(function()
				perfRun:Set3dRenderingEnabled(true)
			end)
			destroyScreen()
		end)
	end

	-- Potato Mode. Local graphics only: shadows, effects, and textures. Nothing
	-- about movement, hits, or speed changes. Turning it off puts the look back.
	;(function()
		local Lighting = game:GetService("Lighting")
		local Workspace = game:GetService("Workspace")
		local potatoVisuals = {}
		local potatoChanged = 0
		local potatoEpoch = 0
		local graphicsBefore = nil

		local function owned(object)
			local current = object
			while typeof(current) == "Instance" do
				if current:GetAttribute("ZinoosOwned") == true then
					return true
				end
				current = current.Parent
			end
			return false
		end

		local function potatoSet(object, property, value)
			local saved = potatoVisuals[object]
			if not saved then
				saved = {}
				potatoVisuals[object] = saved
			end
			local firstChange = saved[property] == nil
			if saved[property] == nil then
				local ok, current = pcall(function()
					return object[property]
				end)
				if not ok then
					return false
				end
				saved[property] = { value = current }
			end
			local written = pcall(function()
				object[property] = value
			end)
			if written and firstChange then
				potatoChanged = potatoChanged + 1
			end
			return written
		end

		local function simplifyVisual(object)
			if STATE.fpsBoost ~= true or owned(object) or object:IsA("Terrain") then
				return
			end
			if object:IsA("MeshPart") then
				potatoSet(object, "TextureID", "")
				potatoSet(object, "Material", Enum.Material.SmoothPlastic)
				potatoSet(object, "MaterialVariant", "")
				potatoSet(object, "Reflectance", 0)
				potatoSet(object, "CastShadow", false)
				potatoSet(object, "RenderFidelity", Enum.RenderFidelity.Performance)
			elseif object:IsA("BasePart") then
				potatoSet(object, "Material", Enum.Material.SmoothPlastic)
				potatoSet(object, "MaterialVariant", "")
				potatoSet(object, "Reflectance", 0)
				potatoSet(object, "CastShadow", false)
			elseif object:IsA("Decal") or object:IsA("Texture") then
				potatoSet(object, "Transparency", 1)
			elseif object:IsA("SpecialMesh") then
				potatoSet(object, "TextureId", "")
			elseif object:IsA("SurfaceAppearance") then
				for _, property in ipairs({ "ColorMap", "MetalnessMap", "NormalMap", "RoughnessMap" }) do
					potatoSet(object, property, "")
				end
			elseif object:IsA("ParticleEmitter")
				or object:IsA("Trail")
				or object:IsA("Beam")
				or object:IsA("Smoke")
				or object:IsA("Fire")
				or object:IsA("Sparkles")
				or object:IsA("PointLight")
				or object:IsA("SpotLight")
				or object:IsA("SurfaceLight")
				or object:IsA("PostEffect") then
				potatoSet(object, "Enabled", false)
			elseif object:IsA("Atmosphere") then
				potatoSet(object, "Density", 0)
				potatoSet(object, "Haze", 0)
				potatoSet(object, "Glare", 0)
			elseif object:IsA("Clouds") then
				potatoSet(object, "Cover", 0)
				potatoSet(object, "Density", 0)
			end
		end

		local function restorePotatoVisuals()
			for object, properties in pairs(potatoVisuals) do
				if object.Parent then
					for property, saved in pairs(properties) do
						pcall(function()
							object[property] = saved.value
						end)
					end
				end
			end
			table.clear(potatoVisuals)
			potatoChanged = 0
		end

		local function applyTerrainPotato()
			local terrain = Workspace:FindFirstChildOfClass("Terrain")
			if not terrain or not graphicsBefore then
				return
			end
			graphicsBefore.terrain = graphicsBefore.terrain or {}
			for property, value in pairs({
				WaterWaveSize = 0,
				WaterWaveSpeed = 0,
				WaterReflectance = 0,
				WaterTransparency = 1,
			}) do
				if graphicsBefore.terrain[property] == nil then
					local ok, current = pcall(function()
						return terrain[property]
					end)
					if ok then
						graphicsBefore.terrain[property] = current
						pcall(function()
							terrain[property] = value
						end)
					end
				else
					pcall(function()
						terrain[property] = value
					end)
				end
			end
			if graphicsBefore.decoration == nil and typeof(gethiddenproperty) == "function" then
				local ok, value = pcall(gethiddenproperty, terrain, "Decoration")
				if ok then
					graphicsBefore.decoration = value == true
				end
			end
			if typeof(sethiddenproperty) == "function" then
				pcall(sethiddenproperty, terrain, "Decoration", false)
			end
		end

		local function restoreTerrainPotato(saved)
			local terrain = Workspace:FindFirstChildOfClass("Terrain")
			if not terrain or type(saved) ~= "table" then
				return
			end
			for property, value in pairs(saved.terrain or {}) do
				pcall(function()
					terrain[property] = value
				end)
			end
			if saved.decoration ~= nil and typeof(sethiddenproperty) == "function" then
				pcall(sethiddenproperty, terrain, "Decoration", saved.decoration)
			end
		end

		function STATE.applyFpsBoost(silent)
			potatoEpoch = potatoEpoch + 1
			local epoch = potatoEpoch
			if STATE.fpsBoost == true then
				if not graphicsBefore then
					graphicsBefore = {
						shadows = Lighting.GlobalShadows,
						environmentDiffuse = Lighting.EnvironmentDiffuseScale,
						environmentSpecular = Lighting.EnvironmentSpecularScale,
					}
					pcall(function()
						graphicsBefore.quality = settings().Rendering.QualityLevel
						settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
					end)
				end
				Lighting.GlobalShadows = false
				Lighting.EnvironmentDiffuseScale = 0
				Lighting.EnvironmentSpecularScale = 0
				applyTerrainPotato()
				STATE.potatoStatus = "On. Flattening the court"
				if silent ~= true then
					notify("Potato Mode", "On. Shadows and effects are off")
				end
				task.spawn(function()
					local objects = Workspace:GetDescendants()
					for _, object in ipairs(Lighting:GetDescendants()) do
						table.insert(objects, object)
					end
					for index, object in ipairs(objects) do
						if not running() or STATE.fpsBoost ~= true or epoch ~= potatoEpoch then
							return
						end
						simplifyVisual(object)
						if index % 400 == 0 then
							STATE.potatoChangedCount = potatoChanged
							task.wait()
						end
					end
					if running() and STATE.fpsBoost == true and epoch == potatoEpoch then
						STATE.potatoChangedCount = potatoChanged
						STATE.potatoStatus = "On. The court is flat and light"
					end
				end)
			elseif graphicsBefore then
				local saved = graphicsBefore
				graphicsBefore = nil
				Lighting.GlobalShadows = saved.shadows
				Lighting.EnvironmentDiffuseScale = saved.environmentDiffuse
				Lighting.EnvironmentSpecularScale = saved.environmentSpecular
				pcall(function()
					if saved.quality then
						settings().Rendering.QualityLevel = saved.quality
					end
				end)
				restoreTerrainPotato(saved)
				restorePotatoVisuals()
				STATE.potatoChangedCount = 0
				STATE.potatoStatus = "Off. Normal look"
				if silent ~= true then
					notify("Potato Mode", "Off. The normal look is back")
				end
			else
				STATE.potatoStatus = "Off. Normal look"
			end
		end

		trackConnection(Workspace.DescendantAdded:Connect(function(object)
			if STATE.fpsBoost == true then
				task.defer(simplifyVisual, object)
			end
		end))
		trackConnection(Lighting.DescendantAdded:Connect(function(object)
			if STATE.fpsBoost == true then
				task.defer(simplifyVisual, object)
			end
		end))
		hubCleanup(function()
			if graphicsBefore then
				STATE.fpsBoost = false
				STATE.applyFpsBoost(true)
			end
		end)
	end)()

	local function playerData()
		local ok, data = pcall(function()
			return replion:GetReplion("PlayerData")
		end)
		elevate()
		return ok and data or nil
	end

	local function dataGet(path)
		local data = playerData()
		if not data then
			return nil
		end
		local ok, value = pcall(data.Get, data, path)
		elevate()
		return ok and value or nil
	end

	local function remote(name)
		local ok, object = pcall(Net.RemoteEvent, Net, name)
		elevate()
		return ok and object or nil
	end

	local function remoteFunction(name)
		local ok, object = pcall(Net.RemoteFunction, Net, name)
		elevate()
		return ok and object or nil
	end

	local function leaderstat(name)
		local folder = LocalPlayer:FindFirstChild("leaderstats")
		local value = folder and folder:FindFirstChild(name)
		return value and tonumber(value.Value) or 0
	end

	local function shortNumber(value)
		value = tonumber(value) or 0
		local suffixes = { "", "K", "M", "B", "T", "Qa" }
		local index = 1
		while math.abs(value) >= 1000 and index < #suffixes do
			value = value / 1000
			index = index + 1
		end
		if index == 1 then
			return tostring(math.floor(value))
		end
		return string.format(value >= 100 and "%.0f%s" or "%.1f%s", value, suffixes[index])
	end

	local function character()
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			return char, root, hum
		end
		return nil
	end

	local function arenaName()
		return LocalPlayer:GetAttribute("InRound")
	end

	local function arenaBall()
		local arena = arenaName()
		local balls = BallController._balls
		return arena and type(balls) == "table" and balls[arena] or nil
	end

	local function equippedAbility()
		return dataGet("EquippedAbility")
	end

	-- Show Button Presses: when auto play hits, dives or uses your ability, the
	-- matching button at the bottom of the screen dips in with a click ripple, so
	-- you can see what it's pressing. Purely visual and only on your own screen.
	do
		local Z_TweenService = game:GetService("TweenService")
		local lastPress = {}
		function STATE.pressButton(name)
			if STATE.showPresses ~= true or os.clock() - (lastPress[name] or 0) < 0.15 then
				return
			end
			lastPress[name] = os.clock()
			task.spawn(pcall, function()
				local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
				local hud = gui and gui:FindFirstChild("HUD")
				local inner = hud and hud:FindFirstChild("HUD")
				if not inner then
					return
				end
				-- PC/console buttons live in Bottom, phone buttons in MobileControls.
				local button
				for _, holderName in ipairs({ "Bottom", "MobileControls" }) do
					local holder = inner:FindFirstChild(holderName)
					local found = holder and holder.Visible and holder:FindFirstChild(name)
					if found and found:IsA("GuiObject") and found.Visible then
						button = found
						break
					end
				end
				if not button then
					return
				end
				-- Press-in bounce (skipped if the game already scales this button).
				local scale = button:FindFirstChild("ZinoosPress")
				local other = false
				for _, child in ipairs(button:GetChildren()) do
					if child:IsA("UIScale") and child ~= scale then
						other = true
					end
				end
				if not other then
					if not scale then
						scale = Instance.new("UIScale")
						scale.Name = "ZinoosPress"
						scale.Parent = button
					end
					scale.Scale = 0.84
					Z_TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
				-- Click ripple, like the game's own tap effect.
				local ripple = Instance.new("Frame")
				ripple.Name = "ZinoosRipple"
				ripple.AnchorPoint = Vector2.new(0.5, 0.5)
				ripple.Position = UDim2.fromScale(0.5, 0.5)
				ripple.Size = UDim2.fromScale(0.2, 0.2)
				ripple.SizeConstraint = Enum.SizeConstraint.RelativeYY
				ripple.BackgroundColor3 = Color3.new(1, 1, 1)
				ripple.BackgroundTransparency = 0.35
				ripple.BorderSizePixel = 0
				ripple.ZIndex = button.ZIndex + 5
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(1, 0)
				corner.Parent = ripple
				ripple.Parent = button
				local tween = Z_TweenService:Create(ripple, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1.5, 1.5), BackgroundTransparency = 1 })
				tween.Completed:Once(function()
					ripple:Destroy()
				end)
				tween:Play()
			end)
		end
	end

	-- Uses the equipped ability when this moment suits it. A spike also counts as
	-- a hit, so hit abilities fire before spikes too.
	local function useAbility(moment)
		if STATE.autoAbility ~= true then
			return false
		end
		local name = equippedAbility()
		local wanted = name and ABILITY_MOMENT[name]
		-- Frozen only lasts 3s, so only fire it when the ball is close to arriving.
		if name == "Frozen" and moment == "incoming" and (STATE.incomingEta or 99) > 2.2 then
			return false
		end
		if not wanted or not (wanted == moment or (moment == "spike" and wanted == "hit")) then
			return false
		end
		local okLeft, left = pcall(AbilityController.Remaining, AbilityController, name)
		if okLeft and tonumber(left) and left > 0 then
			STATE.superReadySince = nil
			return false
		end
		-- Superspike is saved for a kill shot (the brain opens the window when
		-- the spike it's lining up is a good one), unless it's been sitting
		-- ready for 12 seconds.
		if name == "Superspike" then
			STATE.superReadySince = STATE.superReadySince or os.clock()
			if not (STATE.superOkUntil and os.clock() < STATE.superOkUntil) and os.clock() - STATE.superReadySince < 12 then
				return false
			end
		end
		if type(AbilityController._active) == "table" and AbilityController._active[name] then
			return false
		end
		gameThread()
		local ok = pcall(AbilityController.ActivateEquipped, AbilityController)
		elevate()
		if ok then
			STATE.pressButton("AbilityTwoButton")
			stats.abilities = (stats.abilities or 0) + 1
			if name == "Superspike" then
				STATE.superReadySince = nil
				stats.superspikes = (stats.superspikes or 0) + 1
			end
		end
		return ok
	end

	-- Brain ------------------------------------------------------------------------
	-- Everything below asks the game's own Ball module where the ball will be, so
	-- the moves match what the server checks (reach, zones, cooldowns).
	local brain = {
		lastTry = 0,
		lastDive = 0,
		lastJump = 0,
		lastServe = 0,
		marker = nil,
		-- Humanize: a new reaction to every new ball flight.
		stateKey = nil,
		reactAt = 0,
		offset = Vector3.zero,
		skipSpike = false,
		serveAt = nil,
		idleAt = 0,
		idleSpot = nil,
		aimKey = nil,
		aimDir = nil,
		comboUntil = 0,
		seenHit = 0,
		pendingKind = nil,
		pendingPick = nil,
		deadSince = nil,
	}

	local REACTION_TIMES = { Fast = { 0.07, 0.16 }, Normal = { 0.14, 0.28 }, Relaxed = { 0.24, 0.42 } }
	local function randomBetween(a, Z_b)
		return a + math.random() * (Z_b - a)
	end
	local function humanizing()
		return STATE.humanize == true
	end

	-- Whoever stands in a square (not you).
	local function occupantOf(zone)
		for _, Z_player in ipairs(Z_Players:GetPlayers()) do
			if Z_player ~= LocalPlayer then
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root then
					local rel = zone.CFrame:PointToObjectSpace(root.Position)
					if math.abs(rel.X) <= zone.Size.X / 2 and math.abs(rel.Z) <= zone.Size.Z / 2 and math.abs(rel.Y) < 25 then
						return Z_player, root.Position
					end
				end
			end
		end
		return nil
	end

	local function isTeammate(Z_player)
		local mine = LocalPlayer:GetAttribute("Team")
		return mine ~= nil and Z_player ~= nil and Z_player:GetAttribute("Team") == mine
	end

	-- Everyone standing in a square (team modes can have more than one).
	local function occupantsOf(zone)
		local list = {}
		for _, Z_player in ipairs(Z_Players:GetPlayers()) do
			if Z_player ~= LocalPlayer then
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					local rel = zone.CFrame:PointToObjectSpace(root.Position)
					if math.abs(rel.X) <= zone.Size.X / 2 and math.abs(rel.Z) <= zone.Size.Z / 2 and math.abs(rel.Y) < 25 then
						table.insert(list, { Z_player = Z_player, pos = root.Position })
					end
				end
			end
		end
		return list
	end

	-- Read another player: where they'll be once they react (people keep running
	-- the way they're going for a moment), and whether they can dive right now:
	-- the game's dive only starts from the ground (Grounded) and can't be used
	-- again for 0.7s, so someone in the air or mid-dive can only walk.
	function brain.readPlayer(Z_player)
		local char = Z_player and player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum then
			return nil
		end
		local vel = root.AssemblyLinearVelocity
		local flatVel = vel * Vector3.new(1, 0, 1)
		local okGround, ground = pcall(Ball.Ground, root.Position)
		local height = okGround and (root.Position.Y - ground.Y) or 0
		-- Standing, the middle of the body is about 3 studs up for every avatar
		-- type (classic avatars have no hip height, so don't use that).
		local airborne = height > 4.8 or math.abs(vel.Y) > 10
		local diving = flatVel.Magnitude > 34
		local predicted = root.Position + flatVel * (diving and 0.12 or 0.25)
		return { predicted = predicted, cantDive = airborne or diving }
	end

	-- Team modes (Duos/Trios): teammates share one bigger square (seen live: two
	-- players in a 36x36 square, and no "Team" attribute set), so anyone in your
	-- square is on your team.
	local function teamMode()
		local mode = workspace:GetAttribute("Teammode")
		return mode ~= nil and mode ~= "Solo"
	end

	-- Is a teammate in your square clearly closer to this spot? Then it's their
	-- ball (no fighting over it).
	local function teammateCloser(myZone, root, spot)
		if not LocalPlayer:GetAttribute("Team") and not teamMode() then
			return nil
		end
		local mine = ((root.Position - spot) * Vector3.new(1, 0, 1)).Magnitude
		for _, entry in ipairs(occupantsOf(myZone)) do
			if teamMode() or isTeammate(entry.player) then
				local theirs = ((entry.pos - spot) * Vector3.new(1, 0, 1)).Magnitude
				-- Only leave it to them when they are basically on it and you are not
				-- (live, deferring more loosely lost points when teammates missed).
				if theirs < 5 and mine > 10 then
					return entry
				end
			end
		end
		return nil
	end

	-- Superspike (Burst 1.6, MinSpeed 60.9 from the game's module): the hit
	-- modifiers a Superspike adds, if it will power this spike. "armed" = it's
	-- already active; "ready" = off cooldown and the kill-shot window is open.
	function brain.superMods(allowReady)
		if equippedAbility() ~= "Superspike" then
			return nil
		end
		local armed = type(AbilityController._active) == "table" and AbilityController._active.Superspike
		if not armed then
			if not allowReady or STATE.autoAbility ~= true then
				return nil
			end
			local ok, left = pcall(AbilityController.Remaining, AbilityController, "Superspike")
			if not ok or (tonumber(left) or 1) > 0 then
				return nil
			end
		end
		local m = AbilityModules.Superspike
		return {
			Boost = 1,
			Burst = m and tonumber(m.Burst) or 1.6,
			Decay = m and tonumber(m.Decay) or 3,
			MinSpeed = m and tonumber(m.MinSpeed) or 60.9,
		}
	end

	-- The hit modifiers your equipped ability adds to this hit (values from the
	-- game's ability modules), so the aim matches where the ball really goes.
	-- Abilities with a random part (Curveball's side, Moonball's distance) give
	-- several variants, and a shot only counts if every variant is good.
	function brain.hitMods(kind, allowReady)
		local name = equippedAbility()
		local m = name and AbilityModules[name]
		if not m then
			return nil
		end
		local active = type(AbilityController._active) == "table" and AbilityController._active[name]
		local ready = false
		if not active and allowReady and STATE.autoAbility == true then
			local ok, left = pcall(AbilityController.Remaining, AbilityController, name)
			ready = ok and tonumber(left) == 0
		end
		if name == "Superspike" and kind == "Spike" then
			return brain.superMods(allowReady)
		elseif name == "Adrenaline" and kind == "Spike" and active then
			return { Boost = tonumber(m.SpikeBoost) or 1.3, MinSpeed = tonumber(m.MinSpikeSpeed) or 60.9 }
		elseif name == "Curveball" and kind == "Spike" and (active or ready) then
			local curve, minDistance = tonumber(m.Curve) or 100, tonumber(m.MinDistance) or 20
			-- The game bends the spike to the side you strafe. Each side is aimed
			-- on its own, then the strafe picks that side. A shot is not thrown
			-- away just because the other side would have been a bad one.
			local function sideMod(side)
				return {
					Boost = 1,
					Curve = curve * side,
					MinDistance = minDistance,
					IgnoreWalls = m.IgnoreWalls ~= false,
					curveSide = side,
				}
			end
			return { chooseSide = true, variants = { sideMod(1), sideMod(-1) } }
		elseif name == "Moonball" and kind == "Bump" and active then
			local range = m.Distance
			local low, high = range and range.Min or 30, range and range.Max or 80
			local list = {}
			for _, d in ipairs({ low, (low + high) / 2, high }) do
				table.insert(list, { Height = m.Height or 100, Distance = d, TimeScale = m.TimeScale or 1.75, FallScale = m.FallScale or 0.5 })
			end
			return { variants = list }
		end
		return nil
	end

	-- Curveball reads your strafe at the spike. Side 1 is a step to the aim's
	-- right, which is the +Curve the ball module applies. The movement layer
	-- below applies it through the same LocalPlayer:Move path as PlayerModule.
	function brain.curveStrafe(root, hum, side, aimDir, ballPos)
		side = tonumber(side)
		if not root or not hum or (side ~= 1 and side ~= -1) then
			return
		end
		local flatAim = typeof(aimDir) == "Vector3" and aimDir * Vector3.new(1, 0, 1)
		-- aim × up is the character's right once they are facing the shot.
		-- The old up × aim stepped the other way, so the bend came out backwards.
		local right = (flatAim and flatAim.Magnitude > 0.05) and flatAim.Unit:Cross(Vector3.yAxis)
			or (root.CFrame.RightVector * Vector3.new(1, 0, 1))
		if not right or right.Magnitude < 0.05 then
			return
		end
		right = right.Unit
		local move = right * side
		if typeof(ballPos) == "Vector3" then
			local toBall = (ballPos - root.Position) * Vector3.new(1, 0, 1)
			if toBall.Magnitude > 1.2 then
				-- Mostly the step, with a bit of walk toward the ball so the
				-- jump still meets it. The right-component stays past the
				-- game's 0.5 line, or the step is thrown away.
				local mixed = right * side * 2 + toBall.Unit
				if mixed.Magnitude > 0.05 and math.abs(right:Dot(mixed.Unit)) >= 0.65 then
					move = mixed.Unit
				end
			end
		end
		if type(STATE.pressMoveDirection) == "function" then
			STATE.pressMoveDirection(move, 0.08)
		end
	end

	function brain.bindCurveStrafe()
		if brain.curveBound then
			return
		end
		brain.curveBound = true
		Z_RunService:BindToRenderStep("ZinoosCurveStep", Enum.RenderPriority.Last.Value, function()
			if not running() or (brain.curveSide ~= 1 and brain.curveSide ~= -1) then
				return
			end
			local sinceJump = os.clock() - (brain.lastJump or 0)
			if sinceJump > 0.95 then
				return
			end
			local _, root, hum = character()
			if not root or not hum then
				return
			end
			if hum.FloorMaterial ~= Enum.Material.Air and sinceJump > 0.2 then
				return
			end
			local ballPos
			local arena = arenaName()
			local ball = arena and BallController._balls and BallController._balls[arena]
			local Z_state = ball and ball.State
			if type(Z_state) == "table" then
				local ok, at = pcall(Ball.At, Z_state, workspace:GetServerTimeNow())
				if ok and typeof(at) == "Vector3" then
					ballPos = Ball.Contain(at)
				end
			end
			brain.curveStrafe(root, hum, brain.curveSide, brain.curveAim or brain.aimDir, ballPos)
		end)
		hubCleanup(function()
			pcall(function()
				Z_RunService:UnbindFromRenderStep("ZinoosCurveStep")
			end)
		end)
	end
	brain.bindCurveStrafe()

	-- Where a hit in direction dir would end up, following wall bounces.
	local function simulate(kind, Z_state, zones, ballPos, dir, now, quality, mods)
		local origin, unit = Ball.Inside(zones, ballPos, dir)
		local ok, nextState = pcall(Ball.Hits[kind], state.Multipliers, origin, unit, now, quality, mods and table.clone(mods) or { Boost = 1 })
		if not ok or type(nextState) ~= "table" then
			return nil
		end
		local banked = nextState.Reflect == true
		for _ = 1, 3 do
			if not nextState.Reflect then
				break
			end
			local okBounce, bounced = pcall(Ball.Bounce, nextState)
			if not okBounce or type(bounced) ~= "table" then
				break
			end
			nextState = bounced
		end
		return Ball.At(nextState, nextState.EndTime), nextState.EndTime - now, banked, nextState
	end

	local function chooseDirection(kind, Z_state, zones, myZone, ballPos, now, quality, mods)
		-- Curveball: aim the left bend and the right bend separately, then keep
		-- the one that is harder to save. The strafe later makes the game use it.
		if mods and mods.chooseSide == true and type(mods.variants) == "table" then
			local bestDir, bestPick, bestScore, altDir, altPick, altScore
			for _, variant in ipairs(mods.variants) do
				local dir, pick = chooseDirection(kind, Z_state, zones, myZone, ballPos, now, quality, variant)
				if dir and pick then
					pick.curveSide = variant.curveSide
					local score = type(pick.score) == "number" and pick.score or ((pick.far or 0) - (pick.flight or 0) * 4)
					if not bestScore or score > bestScore then
						altDir, altPick, altScore = bestDir, bestPick, bestScore
						bestDir, bestPick, bestScore = dir, pick, score
					elseif not altScore or score > altScore then
						altDir, altPick, altScore = dir, pick, score
					end
				end
			end
			if bestPick and altPick and humanizing() and bestScore - altScore < 6 and math.random() < 0.3 then
				return altDir, altPick
			end
			return bestDir, bestPick
		end
		local candidates = {}
		-- Last resort: any direction whose ball ends up outside your own square
		-- (never hit it into your own square just because nothing looked good).
		local Z_fallback, fallbackScore
		-- A Superspike gets 36 angles (it's the kill shot, so aim it finely).
		local steps = mods and mods.Burst and 36 or 24
		for i = 0, steps - 1 do
			local angle = i / steps * math.pi * 2
			local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local variants = mods and mods.variants
			local land, flight, banked, finalState = simulate(kind, Z_state, zones, ballPos, dir, now, quality, variants and variants[1] or mods)
			-- Random-part abilities: every variant has to stay out of your square
			-- (and the slowest one counts).
			if land and variants then
				for v = 2, #variants do
					local otherLand, otherFlight = simulate(kind, Z_state, zones, ballPos, dir, now, quality, variants[v])
					if not otherLand or Ball.ZoneAt(zones, otherLand) == myZone then
						land = nil
						break
					end
					flight = math.max(flight or 0, otherFlight or 0)
				end
			end
			local viaEmpty = false
			if land then
				local endZone = Ball.ZoneAt(zones, land)
				if endZone ~= myZone then
					local away = ((land - myZone.Position) * Vector3.new(1, 0, 1)).Magnitude
					if not fallbackScore or away > fallbackScore then
						Z_fallback, fallbackScore = { dir = dir, far = 0, flight = flight, land = land, banked = banked }, away
					end
				end
			end
			-- Wall shots that come back over your own square, or that land right
			-- on a square's edge, are too easy to get wrong (one came back into
			-- your own square live), so skip them.
			if land and banked and finalState then
				local okOrigin, back = pcall(function()
					for t = finalState.Time, finalState.EndTime, 0.05 do
						local p = Ball.At(finalState, t)
						if Ball.ZoneAt(zones, p) == myZone and p.Y - Ball.Ground(p).Y < 14 then
							return true
						end
					end
					return false
				end)
				if okOrigin and back then
					land = nil
				end
			end
			if land then
				local edgeZone = Ball.ZoneAt(zones, land)
				if edgeZone then
					local rel = edgeZone.CFrame:PointToObjectSpace(land)
					local margin = math.min(edgeZone.Size.X / 2 - math.abs(rel.X), edgeZone.Size.Z / 2 - math.abs(rel.Z))
					if margin < 2.5 then
						land = nil
					end
				end
			end
			if land then
				local zone = Ball.ZoneAt(zones, land)
				if zone and not zone:GetAttribute("Occupied") then
					-- An empty square doesn't end the point: the game bounces the
					-- ball slowly into the MIDDLE of the nearest player's square
					-- (Ball.BounceTo), so judge the shot by where that lands.
					local target = Ball.BounceTarget(zones, land)
					zone = target or zone
					if target and finalState then
						local ok, bounced = pcall(Ball.BounceTo, finalState, target.Position)
						if ok and type(bounced) == "table" then
							land = Ball.At(bounced, bounced.EndTime)
							flight = bounced.EndTime - now
							viaEmpty = true
						end
					end
				end
				if zone and zone ~= myZone and zone:GetAttribute("Occupied") then
					-- Score by the nearest enemy in that square (team modes have
					-- two or three), and never aim at a square with a teammate.
					local friendly, who, far, stuck = false, nil, nil, false
					for _, entry in ipairs(occupantsOf(zone)) do
						if isTeammate(entry.player) then
							friendly = true
							break
						end
						-- Wrong-foot them: judge the shot from where they'll be once
						-- they react (they keep running the way they're going for a
						-- moment), not from where they stand right now.
						local read = brain.readPlayer and brain.readPlayer(entry.player)
						local from = read and read.predicted or entry.pos
						local d = ((from - land) * Vector3.new(1, 0, 1)).Magnitude
						if not far or d < far then
							far, who, stuck = d, entry.player, read ~= nil and read.cantDive
						end
					end
					if not friendly then
						table.insert(candidates, { dir = dir, far = far or 10, flight = flight, who = who, banked = banked, land = land, viaEmpty = viaEmpty, cantDive = stuck, zone = zone })
					end
				end
			end
		end
		if #candidates == 0 then
			if Z_fallback then
				stats.fallbackAims = (stats.fallbackAims or 0) + 1
				return fallback.dir, Z_fallback
			end
			return nil
		end
		local mode = STATE.aimMode
		local pick
		if mode == "Random player" then
			local byPlayer = {}
			for _, option in ipairs(candidates) do
				local key = option.who and option.who.Name or "?"
				byPlayer[key] = byPlayer[key] or {}
				table.insert(byPlayer[key], option)
			end
			local names = {}
			for name in pairs(byPlayer) do
				table.insert(names, name)
			end
			local list = byPlayer[names[math.random(1, #names)]]
			table.sort(list, function(a, Z_b)
				return a.far > b.far
			end)
			pick = list[1]
		else
			for _, option in ipairs(candidates) do
				option.score = mode == "Fastest" and -option.flight or (option.far - option.flight * 4)
				-- Read Players: aim where this player has missed before, away from
				-- where they always save it and from where they usually wait.
				if mode ~= "Fastest" and option.who and brain.weakSpot then
					option.score = option.score + brain.weakSpot(option.who, option.zone, option.land)
				end
				-- Bounty rounds: ending the point in your target's square pays 100
				-- Bounty Coins, so their square comes first.
				local bountyTarget = STATE.aimBounty == true and STATE.bountyTarget or nil
				if bountyTarget and option.who and (option.who == bountyTarget or option.who.Character == bountyTarget) then
					option.score = option.score + 30
				end
				-- Punish the jump: the game's dive only works from the ground and
				-- needs 0.7s before it can go again, so a player who is in the air
				-- or mid-dive can only walk to this one.
				if option.cantDive and mode ~= "Fastest" then
					option.score = option.score + 8
				end
				-- Trick shot: now and then go for a bank shot off a wall.
				if brain.preferBank and option.banked then
					option.score = option.score + 12
				end
			end
			table.sort(candidates, function(a, Z_b)
				return a.score > b.score
			end)
			pick = candidates[1]
			-- A person doesn't find the exact best angle every time. Usually a
			-- good one, not always the hardest.
			if humanizing() and #candidates > 1 then
				local roll = math.random()
				local index = roll < 0.38 and 1 or (roll < 0.72 and 2 or 3)
				pick = candidates[math.min(index, #candidates)]
			end
		end
		if pick.cantDive and brain.punishKey ~= brain.stateKey then
			brain.punishKey = brain.stateKey
			stats.punishes = (stats.punishes or 0) + 1
		end
		return pick.dir, pick
	end

	local function face(root, dir)
		if not dir then
			return
		end
		local flat = dir * Vector3.new(1, 0, 1)
		if flat.Magnitude < 0.01 then
			return
		end
		-- The hit reads your facing on this exact frame, so this has to land on
		-- the aim. The approach already turned most of the way; a few degrees
		-- left is not worth a visible snap.
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude > 0.01 and look.Unit:Dot(flat.Unit) > 0.996 then
			return
		end
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
	end

	local function tryHit(kind, char, root, Z_state, zones, myZone, ballPos, now)
		local quality = 1
		local resolvedKind = kind
		if kind == "Spike" then
			resolvedKind, quality = Ball.Resolve("Spike", char.Head.Position, ballPos, Ball.Jump(char, root.Position))
		end
		useAbility(resolvedKind == "Spike" and "spike" or "hit")
		brain.spinLeft = 0
		local pick
		if resolvedKind == "Spike" then
			brain.comboUntil = 0
			if brain.jumpServe then
				stats.jumpServes = (stats.jumpServes or 0) + 1
			end
			if brain.diveSpike then
				stats.diveSpikes = (stats.diveSpikes or 0) + 1
			end
			if brain.heldCombo then
				stats.abilityCombos = (stats.abilityCombos or 0) + 1
			end
			brain.jumpServe, brain.diveSpike, brain.heldCombo = false, false, false
		end
		if STATE.smartAim == true then
			local dir
			-- An armed Superspike powers this spike: aim with its extra speed.
			local mods = brain.hitMods(resolvedKind, false)
			if brain.aimDir and brain.aimKey == brain.stateKey and resolvedKind == brain.aimKind and (brain.aimSuper == true) == (mods ~= nil) then
				dir, pick = brain.aimDir, brain.aimPick
				-- The aim was picked a moment ago for where you planned to hit it.
				-- Check it again from where the ball really is now (a wall bounce
				-- or a late jump moves the contact point; seen live: a spike aimed
				-- that way came down in your own square). Aim again if it would.
				local checkMod = mods
				if mods and mods.variants and pick and pick.curveSide then
					for _, variant in ipairs(mods.variants) do
						if variant.curveSide == pick.curveSide then
							checkMod = variant
							break
						end
					end
				elseif mods and mods.variants then
					checkMod = mods.variants[1]
				end
				local land = simulate(resolvedKind, Z_state, zones, ballPos, dir, now, quality, checkMod)
				local landZone = land and Ball.ZoneAt(zones, land)
				if landZone and not landZone:GetAttribute("Occupied") then
					landZone = Ball.BounceTarget(zones, land) or landZone
				end
				if not land or landZone == myZone then
					dir, pick = chooseDirection(resolvedKind, Z_state, zones, myZone, ballPos, now, quality, mods)
					stats.aimFixes = (stats.aimFixes or 0) + 1
					-- Keep turning toward the new aim (not the old one) until the
					-- swing lands.
					brain.aimDir, brain.aimPick = dir, pick
				end
			else
				dir, pick = chooseDirection(resolvedKind, Z_state, zones, myZone, ballPos, now, quality, mods)
				if resolvedKind == brain.aimKind then
					brain.aimDir, brain.aimPick, brain.aimSuper = dir, pick, mods ~= nil
				end
			end
			face(root, dir)
		end
		-- Use the same Swing entry point as normal player input. Never manufacture
		-- a lower-level hit directly; Swing lets the game choose
		-- Bump on the ground or Spike in the air and enforce its own busy checks.
		local hum = char:FindFirstChildOfClass("Humanoid")
		local inAir = hum and hum.FloorMaterial == Enum.Material.Air
		if kind == "Bump" and inAir then
			return false
		end
		if resolvedKind == "Spike" and pick and pick.curveSide then
			brain.curveSide = pick.curveSide
			brain.curveAim = pick.dir or brain.aimDir
			brain.curveStrafe(root, hum, pick.curveSide, brain.curveAim)
			brain.pendingCurve = true
		else
			brain.pendingCurve = nil
		end
		brain.pendingKind, brain.pendingPick, brain.pendingQuality = resolvedKind, pick, quality
		gameThread()
		local ok = pcall(BallController.Swing, BallController)
		elevate()
		if not ok then
			brain.pendingKind = nil
			brain.pendingCurve = nil
		else
			STATE.pressButton("BumpSpikeButton")
		end
		return ok
	end

	-- Hits made through Swing are counted here, when the game records them.
	local function countSwingHits()
		local last = tonumber(BallController._lastHit) or 0
		if last > brain.seenHit then
			brain.seenHit = last
			local kind = brain.pendingKind
			if not kind then
				return
			end
			local curved = brain.pendingCurve == true
			brain.pendingKind = nil
			brain.pendingCurve = nil
			local pick, quality = brain.pendingPick, brain.pendingQuality or 1
			stats.hits = stats.hits + 1
			if kind == "Spike" then
				stats.spikes = stats.spikes + 1
				if quality >= 0.9 then
					stats.perfect = stats.perfect + 1
				end
				if curved then
					stats.curveCombos = (stats.curveCombos or 0) + 1
				end
			elseif kind == "Set" then
				stats.sets = (stats.sets or 0) + 1
			elseif kind == "Tip" then
				stats.tips = (stats.tips or 0) + 1
			else
				stats.bumps = stats.bumps + 1
			end
			if pick then
				stats.aimed = (stats.aimed or 0) + 1
				if pick.viaEmpty then
					stats.emptyAims = (stats.emptyAims or 0) + 1
				end
			end
			if pick and pick.banked then
				stats.banks = (stats.banks or 0) + 1
				kind = kind .. " off the wall"
			end
			local target = pick and pick.who and pick.who.DisplayName or nil
			stats.lastHit = kind .. (target and (" at " .. target) or "")
				.. (pick and pick.flight and string.format(" (%.1fs)", pick.flight) or "")
			STATE.playStatus = "Hit: " .. stats.lastHit
		end
	end

	-- The only Set path kept by the hub is the game's native Dive ability.
	local pathAt -- defined further down with the flight chain helpers
	local function diveReady(hum)
		if STATE.autoDive ~= true or not hum or hum.FloorMaterial == Enum.Material.Air or BallController:Busy()
			or os.clock() - brain.lastDive <= 1 then
			return false
		end
		local okLeft, left = pcall(AbilityController.Remaining, AbilityController, "Dive")
		elevate()
		return not okLeft or tonumber(left) == 0
	end

	local function startNativeDive(root, hum, dir, plan)
		if not diveReady(hum) or not dir or dir.Magnitude < 0.1 then
			return false
		end
		dir = (dir * Vector3.new(1, 0, 1)).Unit
		brain.lastDive = os.clock()
		brain.diveCheck = {
			at = os.clock(),
			Z_startedAt = workspace:GetServerTimeNow(),
			hit = tonumber(BallController._lastHit) or 0,
			key = brain.stateKey,
			expectSet = plan and plan.expectSet == true,
		}
		face(root, dir)
		-- Dive reads Humanoid.MoveDirection first, so give it the same direction
		-- the character is visibly facing instead of only rotating the root. Use
		-- the real-input movement layer and let PlayerModule apply it on its own
		-- render step before the Dive controller reads MoveDirection.
		if type(STATE.pressMoveDirection) == "function" then
			STATE.pressMoveDirection(dir, 0.2)
			RunService.RenderStepped:Wait()
		end
		if brain.diveCheck.expectSet then
			brain.pendingKind, brain.pendingPick, brain.pendingQuality = "Set", nil, 1
		end
		gameThread()
		local ok, activated = pcall(AbilityController.Activate, AbilityController, "Dive")
		elevate()
		if not ok or activated == false
			or (type(AbilityController._active) == "table" and not AbilityController._active.Dive) then
			ok = false
		end
		if not ok then
			brain.diveCheck = nil
			if brain.pendingKind == "Set" then
				brain.pendingKind = nil
			end
			return false
		end
		STATE.pressButton("AbilityButton")
		stats.dives = stats.dives + 1
		return true
	end

	-- Float shot: a normal bump aimed deep into the next square. This keeps the
	-- visible move and the server hit type consistent.
	local function tryTip(char, root, Z_state, zones, myZone, ballPos, now)
		local dir, pick = chooseDirection("Bump", Z_state, zones, myZone, ballPos, now, 1)
		if not dir or not pick or pick.far < 14 then
			return false
		end
		face(root, dir)
		brain.pendingKind, brain.pendingPick, brain.pendingQuality = "Tip", pick, 1
		gameThread()
		local ok = pcall(BallController.Swing, BallController)
		elevate()
		if ok then
			STATE.pressButton("BumpSpikeButton")
			STATE.playStatus = "Floated it over"
			return true
		end
		brain.pendingKind = nil
		return false
	end

	-- How far the game's dive slides in t seconds (same curve as the game:
	-- speed eases from 120 down to 30 over half a second, times Dive.Boost).
	function brain.diveReach(t)
		local module = AbilityModules.Dive
		local boost = module and tonumber(module.Boost) or 1
		local duration = module and tonumber(module.Duration) or 0.5
		local distance, step = 0, 1 / 120
		local s = 0
		while s < math.min(t, duration) do
			local x = math.min(s / duration, 1)
			local ease = 1 - (1 - x) ^ 2
			distance = distance + (120 + (30 - 120) * ease) * boost * step
			s = s + step
		end
		return distance
	end

	-- How long the dive takes to cover a distance. Used so a save starts when
	-- the slide will meet the ball, not after the ball has already landed.
	function brain.diveTime(distance)
		if distance <= 0 then
			return 0
		end
		local module = AbilityModules.Dive
		local boost = module and tonumber(module.Boost) or 1
		local duration = module and tonumber(module.Duration) or 0.5
		local covered, step, s = 0, 1 / 120, 0
		while s < duration and covered < distance do
			local x = math.min(s / duration, 1)
			local ease = 1 - (1 - x) ^ 2
			covered = covered + (120 + (30 - 120) * ease) * boost * step
			s = s + step
		end
		if covered < distance then
			return nil
		end
		return s
	end

	-- Learned base: remember where balls hit into your square came down (relative
	-- to the square) and wait at a spot that covers them, nudged 60% of the way
	-- from the middle toward their average. Needs a few balls before it moves.
	local landingMemory = {}
	function brain.rememberLanding(zone, spot)
		local rel = zone.CFrame:PointToObjectSpace(spot)
		table.insert(landingMemory, Vector3.new(rel.X, 0, rel.Z))
		while #landingMemory > 24 do
			table.remove(landingMemory, 1)
		end
	end
	function brain.learnedBase(zone)
		if #landingMemory < 4 then
			return Vector3.zero
		end
		local sum = Vector3.zero
		for _, rel in ipairs(landingMemory) do
			sum = sum + rel
		end
		local avg = sum / #landingMemory * 0.6
		local limitX, limitZ = zone.Size.X / 2 - 5, zone.Size.Z / 2 - 5
		local clamped = Vector3.new(math.clamp(avg.X, -limitX, limitX), 0, math.clamp(avg.Z, -limitZ, limitZ))
		return zone.CFrame:VectorToWorldSpace(clamped) * Vector3.new(1, 0, 1)
	end
	STATE.landingMemory = landingMemory

	local landingSpot -- defined further down (needs the flight chain helpers)

	-- Learn the players (Read Players): per player, where their hits into your
	-- square come down (so you wait where THEY aim), where they stand when a
	-- ball comes at them, and which spots in their square they've saved or
	-- missed (so your shots go where they're weak). Everything is stored
	-- relative to the square, so it still works when squares change, and it is
	-- kept through hub reloads for this session.
	local playerModel = getgenv().ZinoosVolleyModel or {}
	getgenv().ZinoosVolleyModel = playerModel
	local function modelOf(Z_player)
		local key = Z_player and player.UserId
		if not key then
			return nil
		end
		playerModel[key] = playerModel[key] or { aims = {}, saves = {}, misses = {}, homeSum = Vector3.zero, homeN = 0 }
		return playerModel[key]
	end
	local function pushCapped(list, item, cap)
		table.insert(list, item)
		while #list > cap do
			table.remove(list, 1)
		end
	end
	local function flatRel(zone, pos)
		local rel = zone.CFrame:PointToObjectSpace(pos)
		return Vector3.new(rel.X, 0, rel.Z)
	end
	function brain.noteAim(hitter, zone, land)
		local m = STATE.readPlayers == true and modelOf(hitter)
		if m then
			pushCapped(m.aims, flatRel(zone, land), 20)
		end
	end
	-- Where this hitter usually puts it in your square (60% of the way from
	-- the middle toward their average), once they've done it 3+ times.
	function brain.hitterBase(hitter, zone)
		local m = STATE.readPlayers == true and hitter and playerModel[hitter.UserId]
		if not m or #m.aims < 3 then
			return nil
		end
		local sum = Vector3.zero
		for _, rel in ipairs(m.aims) do
			sum = sum + rel
		end
		local avg = sum / #m.aims * 0.6
		local limitX, limitZ = zone.Size.X / 2 - 5, zone.Size.Z / 2 - 5
		local clamped = Vector3.new(math.clamp(avg.X, -limitX, limitX), 0, math.clamp(avg.Z, -limitZ, limitZ))
		return zone.CFrame:VectorToWorldSpace(clamped) * Vector3.new(1, 0, 1)
	end
	-- How weak this player is at this landing spot: past misses near it count
	-- up, past saves near it count down (a few points at most).
	function brain.weakSpot(Z_player, zone, land)
		local m = STATE.readPlayers == true and Z_player and playerModel[player.UserId]
		if not m or not zone then
			return 0
		end
		local rel = flatRel(zone, land)
		local score = 0
		for _, spot in ipairs(m.misses) do
			if (spot - rel).Magnitude < 6 then
				score = score + 3
			end
		end
		for _, spot in ipairs(m.saves) do
			if (spot - rel).Magnitude < 4 then
				score = score - 1
			end
		end
		if m.homeN >= 3 then
			-- Far from where they usually wait is harder for them.
			score = score + math.min(((m.homeSum / m.homeN) - rel).Magnitude, 20) * 0.15
		end
		return math.clamp(score, -6, 9)
	end
	-- Watch every ball that heads into someone else's square and how it ends.
	local defenseWatch = { key = nil, pending = nil }
	function brain.watchDefense(Z_state, zones, now)
		if STATE.readPlayers ~= true then
			return
		end
		local key = tostring(state.HitAt) .. tostring(state.Dead) .. tostring(state.HitBy)
		if key == defenseWatch.key then
			return
		end
		defenseWatch.key = key
		local pending = defenseWatch.pending
		if pending then
			defenseWatch.pending = nil
			local m = modelOf(pending.defender)
			if m then
				if state.Dead and state.Origin and Ball.ZoneAt(zones, state.Origin) == pending.zone then
					pushCapped(m.misses, pending.rel, 30)
					stats.learnedMisses = (stats.learnedMisses or 0) + 1
				elseif state.HitBy == pending.defender then
					pushCapped(m.saves, pending.rel, 40)
				end
			end
		end
		if state.Dead or not state.HitBy then
			return
		end
		local land = landingSpot(Z_state, now)
		local zone = land and Ball.ZoneAt(zones, land)
		if not zone or not zone:GetAttribute("Occupied") then
			return
		end
		-- The defender: whoever stands in that square, nearest the landing.
		local defender, best, defPos
		for _, entry in ipairs(occupantsOf(zone)) do
			local d = ((entry.pos - land) * Vector3.new(1, 0, 1)).Magnitude
			if entry.player ~= state.HitBy and (not best or d < best) then
				defender, best, defPos = entry.player, d, entry.pos
			end
		end
		if not defender then
			return
		end
		local m = modelOf(defender)
		if m then
			m.homeSum = m.homeSum + flatRel(zone, defPos)
			m.homeN = m.homeN + 1
		end
		defenseWatch.pending = { defender = defender, zone = zone, rel = flatRel(zone, land) }
	end

	-- Read the hitter: the ball is about to come down in another player's square.
	-- Look at which way they're facing and work out (with the game's own ball
	-- maths) where a hit that way would land. If that's in your square, return
	-- the spot so you can start leaning there before they even touch it.
	-- (landingSpot is declared above, with the player model; defined further down)
	local readCache = { at = 0, key = nil, spot = nil }
	function brain.readHitter(Z_state, zones, myZone, now)
		if os.clock() - readCache.at < 0.2 and readCache.key == brain.stateKey then
			return readCache.spot
		end
		readCache.at, readCache.key, readCache.spot = os.clock(), brain.stateKey, nil
		if state.Dead or state.HitBy == LocalPlayer then
			return nil
		end
		local land, landTime = landingSpot(Z_state, now)
		-- Only in the last moment before their touch: in this game you aim with
		-- the way you face, and players keep turning until they hit.
		if not land or landTime - now > 0.7 then
			return nil
		end
		local theirZone = Ball.ZoneAt(zones, land)
		if not theirZone or theirZone == myZone then
			return nil
		end
		-- The player in that square nearest to where it comes down.
		local hitter, best
		for _, entry in ipairs(occupantsOf(theirZone)) do
			local d = ((entry.pos - land) * Vector3.new(1, 0, 1)).Magnitude
			if not best or d < best then
				hitter, best = entry, d
			end
		end
		local char = hitter and hitter.player.Character
		local theirRoot = char and char:FindFirstChild("HumanoidRootPart")
		if not theirRoot then
			return nil
		end
		local look = theirRoot.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude < 0.1 then
			return nil
		end
		local contact = land + Vector3.new(0, 5, 0)
		local spot = simulate("Bump", Z_state, zones, contact, look.Unit, landTime, 1)
		if spot and Ball.ZoneAt(zones, spot) == myZone then
			readCache.spot = Ball.Contain(spot)
		end
		return readCache.spot
	end

	-- Turn like a mouse would: fast, but never an instant snap.
	local function yawOf(vector)
		return math.atan2(-vector.X, -vector.Z)
	end
	local function turnToward(root, dir, rate, force)
		local flat = dir * Vector3.new(1, 0, 1)
		if flat.Magnitude < 0.01 then
			return true
		end
		-- Setting the character's rotation stops the game's walking for that
		-- frame (measured live: turning on every frame of a run, you moved 24%
		-- of the time instead of 98%). A normal turn waits until the run has
		-- paused. A forced turn is the approach into a hit: the caller spaces
		-- those out so the run keeps its speed.
		if not force and brain.walkingUntil and os.clock() < brain.walkingUntil then
			return false
		end
		local current = yawOf(root.CFrame.LookVector)
		local goal = yawOf(flat.Unit)
		local diff = (goal - current + math.pi) % (2 * math.pi) - math.pi
		local step = rate * math.clamp(brain.dt or (1 / 60), 1 / 240, 1 / 20)
		local done = math.abs(diff) <= step
		local yaw = done and goal or (current + math.sign(diff) * step)
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
		return done
	end
	brain.turnToward = turnToward

	-- Face a direction in good time for a hit. While a walk is in progress, turn
	-- on some frames only, and never more than 18 degrees on one of them, so the
	-- run does not stall and the swing is not a snap.
	function brain.easeFace(root, hum, dir, loose)
		local flat = typeof(dir) == "Vector3" and dir * Vector3.new(1, 0, 1)
		if not root or not hum or not flat or flat.Magnitude < 0.01 then
			return
		end
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		-- Watching the ball can sit a little off. Lining up a hit stays tighter,
		-- or the swing still has a snap left to do.
		local slop = loose and (humanizing() and 0.94 or 0.97) or 0.985
		if look.Magnitude > 0.01 and look.Unit:Dot(flat.Unit) > slop then
			return
		end
		hum.AutoRotate = false
		brain.turning = os.clock()
		brain.facing = true
		brain.lastFaceAt = os.clock()
		local walking = brain.walkingUntil and os.clock() < brain.walkingUntil
		local rate = loose and 6 or 11
		if walking then
			local nowClock = os.clock()
			if nowClock < (brain.preTurnAt or 0) then
				return
			end
			local gap = math.clamp(nowClock - (brain.preTurnClock or nowClock), 1 / 60, 0.1)
			brain.preTurnAt = nowClock + (loose and randomBetween(0.1, 0.2) or 0.08)
			brain.preTurnClock = nowClock
			local frame = math.clamp(brain.dt or (1 / 60), 1 / 240, 1 / 20)
			local cap = loose and math.rad(12) or math.rad(18)
			rate = math.min(rate * gap, cap) / frame
		else
			brain.preTurnClock = os.clock()
		end
		turnToward(root, flat.Unit, rate, true)
	end

	-- Anti-kick: walking ---------------------------------------------------------
	-- The game's anti-cheat watches movement driven through Humanoid methods and
	-- synthetic VirtualInputManager events. Roblox's own PlayerModule drives the
	-- character through LocalPlayer:Move, so the hub uses that same engine path.
	local drive = { goal = nil, untilT = 0, manualDirection = nil, manualUntil = 0, moving = false }
	local function applyMove(direction)
		local moving = typeof(direction) == "Vector3" and direction.Magnitude > 0.001
		if not moving and not drive.moving then
			return
		end
		drive.moving = moving
		gameThread()
		pcall(LocalPlayer.Move, LocalPlayer, moving and direction or Vector3.zero, false)
	end
	function STATE.pressMoveDirection(direction, duration)
		if typeof(direction) ~= "Vector3" or direction.Magnitude < 0.01 then
			return
		end
		drive.manualDirection = direction.Unit
		drive.manualUntil = os.clock() + math.max(tonumber(duration) or 0.08, 0.03)
		applyMove(drive.manualDirection)
	end
	local function walkTo(hum, goal)
		if typeof(goal) ~= "Vector3" then
			return
		end
		drive.goal = goal
		drive.untilT = os.clock() + 2
	end
	local function stopWalk(hum)
		drive.goal = nil
		if not drive.manualDirection or os.clock() >= drive.manualUntil then
			applyMove(Vector3.zero)
		end
	end
	STATE.walkTo, STATE.stopWalk = walkTo, stopWalk
	do
		local BIND = "ZinoosWalk"
		pcall(RunService.UnbindFromRenderStep, Z_RunService, BIND)
		Z_RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value - 1, function()
			if drive.manualDirection and os.clock() < drive.manualUntil then
				applyMove(drive.manualDirection)
				return
			end
			drive.manualDirection = nil
			local goal = drive.goal
			if not goal then
				applyMove(Vector3.zero)
				return
			end
			if not running() or os.clock() > drive.untilT then
				drive.goal = nil
				applyMove(Vector3.zero)
				return
			end
			local _, root, hum = character()
			if not root or not hum then
				return
			end
			local delta = (goal - root.Position) * Vector3.new(1, 0, 1)
			local distance = delta.Magnitude
			if distance < 0.65 then
				drive.goal = nil
				applyMove(Vector3.zero)
				return
			end
			-- Match a full thumbstick far away and ease into the last stud and a half.
			applyMove(delta.Unit * math.clamp(distance / 1.5, 0.2, 1))
		end)
		hubCleanup(function()
			pcall(RunService.UnbindFromRenderStep, Z_RunService, BIND)
			applyMove(Vector3.zero)
		end)
	end

	-- Walk like someone on a keyboard: with the camera behind you (shift lock),
	-- WASD only gives 8 directions relative to where you face, so the path is
	-- made of those, with a fine adjustment right at the end. Urgent runs (a
	-- ball about to land) go straight.
	local function moveTo(hum, root, spot, urgent)
		if STATE.autoMove ~= true then
			return
		end
		-- The wide aim is applied by the caller when there is time. An urgent run
		-- goes to the spot it was given, so a late shuffle is not pulled off the ball.
		local goal = Vector3.new(spot.X, root.Position.Y, spot.Z)
		local delta = goal - root.Position
		if delta.Magnitude > 2 then
			brain.walkingUntil = os.clock() + 0.12
		end
		if STATE.playerMove ~= true or urgent or delta.Magnitude < 2.5 then
			walkTo(hum, goal)
			return
		end
		local facing = yawOf(root.CFrame.LookVector)
		local want = yawOf(delta.Unit)
		local rel = (want - facing + math.pi) % (2 * math.pi) - math.pi
		local key = math.floor(rel / (math.pi / 4) + 0.5)
		-- Hold a "key" for a moment instead of switching every frame.
		if brain.walkKey and brain.walkKey ~= key and os.clock() - (brain.walkKeyAt or 0) < 0.12 then
			key = brain.walkKey
		elseif brain.walkKey ~= key then
			brain.walkKey, brain.walkKeyAt = key, os.clock()
		end
		local yaw = facing + key * math.pi / 4
		local step = CFrame.Angles(0, yaw, 0).LookVector * math.min(delta.Magnitude, 6)
		walkTo(hum, root.Position + Vector3.new(step.X, 0, step.Z))
	end

	-- With time, start wide of the ball and close in, so the run bends onto it
	-- instead of drawing a straight line to the stud. The last moment is exact.
	function brain.approachSpot(zone, root, spot, secondsLeft, settle)
		settle = settle or 0.4
		if not humanizing() or typeof(spot) ~= "Vector3" or secondsLeft <= settle then
			return spot
		end
		local bias = brain.offset
		if typeof(bias) ~= "Vector3" or bias.Magnitude < 0.4 then
			return spot
		end
		local fade = math.clamp((secondsLeft - settle) / 0.8, 0, 1)
		local wide = bias.Unit * math.clamp(bias.Magnitude * 1.6, 1.5, 3.2)
		local goal = spot + wide * fade
		if not zone or not root then
			return goal
		end
		local rel = zone.CFrame:PointToObjectSpace(goal)
		local limitX, limitZ = zone.Size.X / 2 - 2, zone.Size.Z / 2 - 2
		local clamped = zone.CFrame:PointToWorldSpace(Vector3.new(
			math.clamp(rel.X, -limitX, limitX),
			rel.Y,
			math.clamp(rel.Z, -limitZ, limitZ)
		))
		return Vector3.new(clamped.X, root.Position.Y, clamped.Z)
	end

	-- Always moving (Spin Moves). The character turns itself in loops (no forced
	-- turning, which would stall the run).
	-- Loops: quick tight circles around a spot, facing the way you run, so every
	-- loop is a spin. Direction and size change every second or two.
	-- With Humanize on, jog between spots around your square. A perfect circle
	-- is the thing people notice. Now and then a short curve, not an orbit.
	function brain.runLoop(hum, root, center)
		if humanizing() then
			local jog = brain.jog
			if not (jog and jog.arcUntil and os.clock() < jog.arcUntil) then
				if not jog or os.clock() >= (jog.leaveAt or 0) then
					if math.random() < 0.16 then
						brain.loop = nil
						brain.jog = { arcUntil = os.clock() + randomBetween(0.45, 0.85) }
					else
						local angle = math.random() * math.pi * 2
						local radius = randomBetween(1.6, 5.2)
						local bend = randomBetween(1.3, 2.8) * (math.random() < 0.5 and -1 or 1)
						brain.jog = {
							goal = center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius),
							leaveAt = os.clock() + 4,
							bend = Vector3.new(-math.sin(angle) * bend, 0, math.cos(angle) * bend),
						}
					end
					jog = brain.jog
				end
				if jog.goal then
					local goal = Vector3.new(jog.goal.X, root.Position.Y, jog.goal.Z)
					local away = (goal - root.Position).Magnitude
					if away < 1.15 then
						jog.leaveAt = os.clock() + randomBetween(0.18, 0.55)
						jog.goal = nil
						stopWalk(hum)
						return
					end
					local steer = goal
					if jog.bend and away > 2.4 then
						local along = math.clamp(1 - away / 8, 0.25, 0.85)
						steer = root.Position:Lerp(goal, along) + jog.bend * (1 - along)
					end
					hum.AutoRotate = true
					brain.walkingUntil = os.clock() + 0.12
					walkTo(hum, Vector3.new(steer.X, root.Position.Y, steer.Z))
					return
				end
				if not jog.arcUntil then
					stopWalk(hum)
					return
				end
			end
		end
		if not brain.loop or os.clock() > brain.loop.untilT then
			local radius = humanizing() and randomBetween(4, 7) or randomBetween(2.5, 4.5)
			brain.loop = { untilT = os.clock() + randomBetween(0.8, 2.2), dir = math.random() < 0.5 and -1 or 1, r = radius, a = math.random() * math.pi * 2 }
			stats.loops = (stats.loops or 0) + 1
		end
		local loop = brain.loop
		loop.a = loop.a + loop.dir * (hum.WalkSpeed / loop.r) * math.clamp(brain.dt or (1 / 60), 1 / 240, 1 / 20)
		local ahead = loop.a + loop.dir * 0.9
		hum.AutoRotate = true
		brain.walkingUntil = os.clock() + 0.12
		walkTo(hum, Vector3.new(center.X + math.cos(ahead) * loop.r, root.Position.Y, center.Z + math.sin(ahead) * loop.r))
	end
	-- Side steps: a ready shuffle while a ball could come your way. Each trip
	-- crosses the spot (several studs, so it is not a quarter-second flip) and
	-- the return starts when you arrive, instead of planting to stare at the
	-- ball. You keep facing the play while you go.
	function brain.sideStep(hum, root, center, ballPos, zone)
		local toBall = (ballPos - center) * Vector3.new(1, 0, 1)
		local side = toBall.Magnitude > 0.5 and Vector3.new(-toBall.Z, 0, toBall.X).Unit or Vector3.new(1, 0, 0)
		if brain.stepSide and os.clock() < (brain.stepSideUntil or 0) then
			side = brain.stepSide
		else
			brain.stepSide = side
			brain.stepSideUntil = os.clock() + 0.7
		end
		local function clampSpot(goal)
			if not zone then
				return goal
			end
			local rel = zone.CFrame:PointToObjectSpace(goal)
			local limitX, limitZ = zone.Size.X / 2 - 2, zone.Size.Z / 2 - 2
			return zone.CFrame:PointToWorldSpace(Vector3.new(math.clamp(rel.X, -limitX, limitX), rel.Y, math.clamp(rel.Z, -limitZ, limitZ)))
		end
		local function beginTrip(prev)
			local pos
			if humanizing() then
				local sign = (prev or 0) >= 0 and -1 or 1
				if math.random() < 0.3 then
					sign = -sign
				end
				pos = sign * randomBetween(2.2, 6.2)
			else
				pos = (prev or 0) >= 0 and randomBetween(-6.5, -4) or randomBetween(4, 6.5)
			end
			brain.step = {
				pos = pos,
				untilT = os.clock() + 0.4,
				hang = humanizing() and math.random() < 0.5 and randomBetween(0.16, 0.4) or 0,
			}
			return brain.step
		end
		local step = brain.step or beginTrip(0)
		local goal = clampSpot(center + side * step.pos)
		local away = ((goal - root.Position) * Vector3.new(1, 0, 1)).Magnitude
		if away < 1 and not step.arrivedAt then
			step.arrivedAt = os.clock()
			step.leaveAt = os.clock() + (step.hang or 0)
		end
		if away < 1 and step.leaveAt and os.clock() >= step.leaveAt and os.clock() >= step.untilT then
			step = beginTrip(step.pos)
			goal = clampSpot(center + side * step.pos)
			away = ((goal - root.Position) * Vector3.new(1, 0, 1)).Magnitude
		end
		hum.AutoRotate = false
		brain.easeFace(root, hum, ballPos - root.Position, true)
		if away > 0.8 then
			brain.walkingUntil = os.clock() + 0.12
			walkTo(hum, Vector3.new(goal.X, root.Position.Y, goal.Z))
		else
			stopWalk(hum)
		end
	end

	-- The ball's whole path from now: its current flight plus any wall bounces
	-- that follow (worked out once per flight, it's a few hundred raycasts).
	local chainCache = { key = nil, chain = nil }
	local function flightChain(Z_state)
		if chainCache.key == Z_state and chainCache.chain then
			return chainCache.chain
		end
		local chain = { Z_state }
		local current = Z_state
		for _ = 1, 3 do
			if not current.Reflect then
				break
			end
			local ok, bounced = pcall(Ball.Bounce, current)
			if not ok or type(bounced) ~= "table" then
				break
			end
			table.insert(chain, bounced)
			current = bounced
		end
		chainCache.key, chainCache.chain = Z_state, chain
		return chain
	end

	function pathAt(chain, t)
		for _, part in ipairs(chain) do
			if t <= part.EndTime then
				-- Magnet stores the pull on the live ball. Looking ahead rewrites
				-- it, so the ball jumps and the real landing is no longer the one
				-- we walk to. Only the current moment is safe.
				if part.Magnet then
					local at = part.Last or part.Time
					if type(at) == "number" and t > at + (1 / 30) then
						return Ball.At(part, at), Ball.VelocityAt(part, at)
					end
				end
				return Ball.At(part, t), Ball.VelocityAt(part, t)
			end
		end
		local last = chain[#chain]
		return Ball.At(last, last.EndTime), Ball.VelocityAt(last, last.EndTime)
	end

	local function pathEnd(chain)
		return chain[#chain].EndTime
	end

	function landingSpot(Z_state, now)
		if state.Dead then
			return nil
		end
		local chain = flightChain(Z_state)
		local last = chain[#chain]
		if last.Reflect or last.EndTime > now + 10 then
			return nil
		end
		return Ball.Contain(Ball.At(last, last.EndTime)), last.EndTime
	end

	local function updateMarker(spot)
		if STATE.showLanding ~= true or not spot then
			if brain.marker then
				brain.marker.Transparency = 1
			end
			return
		end
		if not brain.marker or not brain.marker.Parent then
			local part = Instance.new("Part")
			part.Name = "ZinoosLanding"
			part.Shape = Enum.PartType.Cylinder
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.Neon
			part:SetAttribute("ZinoosOwned", true)
			part.Color = Color3.fromHex("8268FF")
			part.Size = Vector3.new(0.2, 5, 5)
			part.Parent = workspace
			brain.marker = part
		end
		brain.marker.Transparency = 0.35
		local ground = Ball.Ground(spot)
		brain.marker.CFrame = CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end
	hubCleanup(function()
		if brain.marker then
			pcall(brain.marker.Destroy, brain.marker)
			brain.marker = nil
		end
		local _, _, hum = character()
		if hum then
			hum.AutoRotate = true
		end
	end)

	-- An enemy Magnet has no landing: it pulls the ball, then drops it. Stay under
	-- it while it is in your square, and dive if it is low and still going to be
	-- there. Looking ahead at the pull is handled in pathAt, so the live ball is
	-- not rewritten. A normal ball does not come through here.
	function brain.enemyMagnet(Z_state, zones, myZone, root, hum, ballNow, airborne)
		local who = state.Magnet
		if not who or who == LocalPlayer or not root or not hum or not myZone then
			return false
		end
		local ahead = ballNow
		local head = who.Character and who.Character:FindFirstChild("Head")
		if head and type(Ball.SweetSpot) == "function" and state.Damping and state.PullSpeed then
			local ok, pull = pcall(Ball.SweetSpot, head.Position)
			if ok and typeof(pull) == "Vector3" then
				local gap = pull - ballNow
				local dt = 0.35
				if gap.Magnitude > 0.1 then
					local cover = math.min(1 - math.exp(-state.Damping * dt), state.PullSpeed * dt / gap.Magnitude)
					ahead = Ball.Contain(ballNow + gap * cover)
				end
			end
		end
		local here = Ball.ZoneAt(zones, ballNow) == myZone
		local aheadHere = Ball.ZoneAt(zones, ahead) == myZone
		if here or aheadHere then
			local spot = aheadHere and ahead or ballNow
			local flat = Vector3.new(spot.X, root.Position.Y, spot.Z)
			moveTo(hum, root, flat, true)
			local height = spot.Y - Ball.Ground(spot).Y
			local dist = ((flat - root.Position) * Vector3.new(1, 0, 1)).Magnitude
			STATE.playStatus = "Magnet ball, staying under it"
			if height <= 8 and dist > 3.5 and aheadHere and STATE.autoDive == true and not airborne
				and os.clock() - brain.lastDive > 1 and not BallController:Busy()
				and dist <= brain.diveReach(0.4) + 4.5
				and not (STATE.ringIncoming and STATE.ringIncoming(1.1))
				and not (STATE.ringNearby and STATE.ringNearby(62)) then
				local okLeft, leftDive = pcall(AbilityController.Remaining, AbilityController, "Dive")
				elevate()
				if not okLeft or tonumber(leftDive) == 0 then
					if startNativeDive(root, hum, flat - root.Position, { expectSet = true }) then
						STATE.playStatus = "Dived for the magnet"
					end
				end
			end
		else
			STATE.playStatus = "Magnet ball, letting it go"
		end
		return true
	end

	-- True for a short moment after the landing spot jumps (a curve, a wall,
	-- a late read). A spike jump leaves you in the air, and a dive only works
	-- on the ground, so a landing that is still moving is a save, not a spike.
	function brain.landingSlid(key, spot)
		if typeof(spot) ~= "Vector3" then
			return false
		end
		local flat = Vector3.new(spot.X, 0, spot.Z)
		if brain.landWatchKey ~= key or typeof(brain.landWatch) ~= "Vector3" then
			brain.landWatchKey = key
			brain.landWatch = flat
			brain.landWatchAt = nil
			return false
		end
		if (flat - brain.landWatch).Magnitude > 5 then
			brain.landWatch = flat
			brain.landWatchAt = os.clock()
		end
		return brain.landWatchAt ~= nil and os.clock() - brain.landWatchAt < 0.25
	end

	local function stepBrain()
		if STATE.afk == true then
			drive.goal = nil
			STATE.playStatus = "AFK"
			return
		end
		local ball = arenaBall()
		if not ball or type(ball.State) ~= "table" or type(ball.Zones) ~= "table" then
			updateMarker(nil)
			STATE.playStatus = arenaName() and "Waiting for the ball" or "Waiting for a round"
			return
		end
		local Z_state, zones = ball.State, ball.Zones
		local now = workspace:GetServerTimeNow()
		updateMarker(landingSpot(Z_state, now))
		pcall(brain.watchDefense, Z_state, zones, now)
		countSwingHits()
		-- How did the last dive go? (caught and counted by the server / touched
		-- on your screen only / missed)
		local check = brain.diveCheck
		if check and not check.setHit and state.HitBy == LocalPlayer and state.Kind == "Set"
			and (tonumber(state.HitAt) or 0) >= (tonumber(check.startedAt) or now) - 0.1 then
			check.setHit = true
		end
		if check and os.clock() - check.at > 0.7 then
			brain.diveCheck = nil
			local touched = (tonumber(BallController._lastHit) or 0) > check.hit
			local nativeSet = check.setHit == true
				or (touched and state.HitBy == LocalPlayer and state.Kind == "Set")
			if nativeSet then
				stats.diveSaves = (stats.diveSaves or 0) + 1
				stats.nativeDiveSets = (stats.nativeDiveSets or 0) + 1
				-- Only arm a follow-up after the live ball state confirms that the
				-- native Dive really produced a Set and another team touch is legal.
				if STATE.nativeFollowups == true and STATE.autoSpike == true
					and (tonumber(state.Hits) or 0) < Ball.GetMaxHits() then
					brain.comboUntil = os.clock() + 2.5
					brain.skipSpike = false
					brain.diveSpike = true
				end
			elseif touched then
				stats.diveNotCounted = (stats.diveNotCounted or 0) + 1
			else
				stats.diveMisses = (stats.diveMisses or 0) + 1
			end
			if check.expectSet and not nativeSet then
				if brain.pendingKind == "Set" then
					brain.pendingKind = nil
				end
			end
		end
		local char, root, hum = character()
		if not char or state.Dead then
			STATE.playStatus = state.Dead and "Waiting for the next serve" or "Waiting to respawn"
			brain.serveAt = nil
			-- The server resolves the landing/blast shortly after the client marks
			-- the ball Dead. Do not immediately walk back toward the middle during
			-- that gap: doing so can carry a survivor back into an adjacent blast.
			if char and state.Dead and STATE.autoHit == true and STATE.autoMove == true then
				brain.deadSince = brain.deadSince or os.clock()
				if os.clock() - brain.deadSince < 0.8 then
					stopWalk(hum)
					STATE.playStatus = "Waiting for the blast to clear"
					return
				end
			else
				brain.deadSince = nil
			end
			-- Get set for the next serve: strong players spike their serve
			-- straight away (seen live: under 0.15s to react), so wait in your
			-- ready spot instead of wherever the last point left you.
			if char and state.Dead and STATE.autoHit == true and STATE.autoMove == true then
				local readyZone = Ball.ZoneAt(zones, root.Position)
				if readyZone then
					local ready = Vector3.new(readyZone.Position.X, root.Position.Y, readyZone.Position.Z)
						+ (brain.learnedBase and brain.learnedBase(readyZone) or Vector3.zero) * 0.5
					local away = ((ready - root.Position) * Vector3.new(1, 0, 1)).Magnitude
					if away > 6 or (away > 2.5 and STATE.spinMoves ~= true) then
						hum.AutoRotate = true
						walkTo(hum, ready)
						STATE.playStatus = "Getting ready for the serve"
					elseif STATE.spinMoves == true and hum.FloorMaterial ~= Enum.Material.Air then
						-- Keep moving while you wait: loops around the ready spot.
						brain.runLoop(hum, root, ready)
					end
				end
			end
			return
		end
		brain.deadSince = nil
		-- Every new flight of the ball: a fresh human reaction.
		-- A new reaction only when a player actually hits it (not when it bounces
		-- off a wall, which also starts a new flight).
		local hitKey = state.HitAt or state.Time
		if hitKey ~= brain.stateKey then
			brain.stateKey = hitKey
			local range = REACTION_TIMES[STATE.reaction] or REACTION_TIMES.Normal
			-- Your own touch (set, serve toss): you already know where it's going.
			local mine = state.HitBy == LocalPlayer or now - (tonumber(BallController._lastHit) or 0) < 1.5
			local delay = (humanizing() and not mine) and randomBetween(range[1], range[2]) or 0
			if delay > 0 then
				local land, landTime = landingSpot(Z_state, now)
				local zone = Ball.ZoneAt(zones, root.Position)
				local urgent = zone and land and Ball.ZoneAt(zones, land) == zone and landTime - now < 1.15
				-- A bit late when you've got time. A ball already on you stays sharp.
				if not urgent and math.random() < 0.4 then
					delay = delay + randomBetween(0.1, 0.26)
				end
			end
			brain.reactAt = os.clock() + delay
			local angle = math.random() * math.pi * 2
			local radius = humanizing() and randomBetween(0.6, 2.4) or 0
			brain.offset = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			brain.skipSpike = humanizing() and math.random() < 0.12
			brain.jumpLead = humanizing() and randomBetween(0.38, 0.5) or 0.46
			-- Most spikes are a bit early or late. A perfect one now and then.
			if humanizing() then
				brain.spikeWant = math.random() < 0.28 and randomBetween(0.88, 0.95) or randomBetween(0.55, 0.78)
			else
				brain.spikeWant = 0.9
			end
			-- Quick attack: the player who just hit it is out of position (in the
			-- air, mid-dive, or far from the middle of their square), so spike it
			-- straight back on the first touch instead of setting up, before they
			-- can reset.
			brain.quickAttack = false
			if state.HitBy and state.HitBy ~= LocalPlayer then
				local read = brain.readPlayer(state.HitBy)
				local theirRoot = state.HitBy.Character and state.HitBy.Character:FindFirstChild("HumanoidRootPart")
				local theirZone = theirRoot and Ball.ZoneAt(zones, theirRoot.Position)
				local off = theirZone and ((theirRoot.Position - theirZone.Position) * Vector3.new(1, 0, 1)).Magnitude or 0
				brain.quickAttack = (read ~= nil and read.cantDive) or off > 8
				if brain.quickAttack then
					brain.skipSpike = false
				end
			end
			brain.aimDir = nil
			-- Keep a curve step through your own touch (the set, then the spike).
			-- An opponent hitting it ends the combo.
			if state.HitBy and state.HitBy ~= LocalPlayer then
				brain.curveSide = nil
				brain.curveAim = nil
			end
			brain.preferBank = STATE.trickShots == true and math.random() < 0.3
		end
		local myZone = Ball.ZoneAt(zones, root.Position)
		if not myZone then
			STATE.playStatus = "Not in a square"
			return
		end
		-- Learn where other players' hits into your square come down.
		if brain.learnKey ~= brain.stateKey and state.HitBy and state.HitBy ~= LocalPlayer then
			brain.learnKey = brain.stateKey
			local land = landingSpot(Z_state, now)
			if land and Ball.ZoneAt(zones, land) == myZone then
				brain.rememberLanding(myZone, land)
				brain.noteAim(state.HitBy, myZone, land)
			end
		end
		if STATE.autoHit ~= true then
			STATE.playStatus = "Auto Hit is off"
			return
		end

		-- Serve.
		if state.Server == LocalPlayer then
			if humanizing() and not brain.serveAt then
				brain.serveAt = os.clock() + randomBetween(0.6, 1.8)
			end
			if humanizing() and os.clock() < brain.serveAt then
				STATE.playStatus = "Getting ready to serve"
				return
			end
			if STATE.autoServe == true and os.clock() - brain.lastServe > 0.6 then
				brain.lastServe = os.clock()
				-- Normal player input reaches the serve through Swing; keep the
				-- non-humanized mode on that same path too.
				gameThread()
				local served = pcall(BallController.Swing, BallController)
				elevate()
				if served then
					STATE.pressButton("BumpSpikeButton")
					stats.serves = stats.serves + 1
					STATE.playStatus = "Served"
					-- Mixed serves so nobody can read them: mostly jump serves
					-- (toss then spike), sometimes a soft tip serve or a float
					-- serve (toss then bump).
					brain.serveStyle, brain.serveStyleUntil = nil, 0
					if STATE.trickShots == true and STATE.autoSpike == true then
						local roll = math.random()
						local style = roll < 0.5 and "jump" or (roll < 0.75 and "tip" or "float")
						brain.serveStyle, brain.serveStyleUntil = style, os.clock() + 4
						if style == "jump" then
							brain.comboUntil = os.clock() + 3
							brain.skipSpike = false
							brain.jumpServe = true
						else
							brain.comboUntil = 0
						end
					end
				end
			end
			return
		end

		brain.serveAt = nil
		local ballNow = Ball.Contain(Ball.At(Z_state, now))
		local ballHere = Ball.ZoneAt(zones, ballNow) == myZone
		local airborne = hum.FloorMaterial == Enum.Material.Air
		local reacted = os.clock() >= brain.reactAt
		if not reacted then
			-- A hard hit about to land in your square: no time to "think".
			local land, landTime = landingSpot(Z_state, now)
			if land and Ball.ZoneAt(zones, land) == myZone and landTime - now < 0.75 then
				reacted = true
			else
				-- Same when it comes down low in your square soon, even if a wall
				-- bounce hides where it finally lands (seen live: a fast spike got
				-- a 0.15s "think" because its landing was off a wall).
				local chain = flightChain(Z_state)
				for t = now, math.min(pathEnd(chain), now + 0.75), 0.03 do
					local p = Ball.Contain((pathAt(chain, t)))
					if Ball.ZoneAt(zones, p) == myZone and p.Y - Ball.Ground(p).Y <= 12 then
						reacted = true
						break
					end
				end
			end
		end
		-- Someone else touched it: whatever combo you had going is over.
		if state.HitBy ~= nil and state.HitBy ~= LocalPlayer then
			brain.comboUntil = 0
			brain.jumpServe, brain.diveSpike = false, false
		end
		local inCombo = os.clock() < brain.comboUntil
		if inCombo then
			brain.skipSpike = false
		end

		-- Turn towards where you'll hit it a moment before, like a player lining
		-- up, instead of snapping round on the hit.
		local function preAim(kind, at, t, quality)
			if not humanizing() or STATE.smartAim ~= true then
				return
			end
			if brain.aimKey ~= brain.stateKey or brain.aimKind ~= kind then
				brain.aimKey, brain.aimKind = brain.stateKey, kind
				brain.aimSuper = false
				-- Superspike kill shot: if it's ready, plan this spike with its
				-- extra speed, and fire it only when that shot is a real killer
				-- (lands far from them, or they're in the air / mid-dive and can't
				-- dive for it). Otherwise keep it for a better one.
				local mods = kind == "Spike" and brain.superMods(true) or nil
				if mods then
					local armed = type(AbilityController._active) == "table" and AbilityController._active.Superspike
					local dir, pick = chooseDirection(kind, Z_state, zones, myZone, at, t, quality or 1, mods)
					local held = STATE.superReadySince and os.clock() - STATE.superReadySince >= 12
				if dir and pick and (armed or held or pick.cantDive or (pick.far or 0) >= 12) then
					STATE.superOkUntil = os.clock() + 1.5
					brain.aimDir, brain.aimPick, brain.aimSuper = dir, pick, true
					brain.curveSide = nil
				else
					mods = nil
				end
			end
			if not mods then
				-- Other abilities (Curveball, Adrenaline, Moonball): aim with
				-- their real effect when it will be on this hit.
				local other = equippedAbility() ~= "Superspike" and brain.hitMods(kind, true) or nil
				brain.aimDir, brain.aimPick = chooseDirection(kind, Z_state, zones, myZone, at, t, quality or 1, other)
				brain.aimSuper = other ~= nil
				brain.curveSide = brain.aimPick and brain.aimPick.curveSide or nil
				brain.curveAim = brain.curveSide and brain.aimDir or brain.curveAim
			end
			end
			if brain.aimDir then
				brain.easeFace(root, hum, brain.aimDir)
			end
		end
		if brain.turning and os.clock() - brain.turning > 0.6 then
			brain.turning = nil
			if STATE.playerMove ~= true then
				hum.AutoRotate = true
			end
		end
		-- Player Movement steers the facing for the whole rally (shift-lock
		-- style), so the game's auto-turn stays off instead of flicking on/off.
		if STATE.playerMove == true then
			hum.AutoRotate = false
			brain.facing = true
			brain.lastFaceAt = os.clock()
		end

		-- A soft serve style (tip / float) is live for this toss only.
		local softServe = brain.serveStyle and brain.serveStyle ~= "jump" and os.clock() < (brain.serveStyleUntil or 0)
			and (state.HitBy == nil or state.HitBy == LocalPlayer) and state.Toss
		if not softServe and brain.serveStyle and brain.serveStyle ~= "jump" and (os.clock() >= (brain.serveStyleUntil or 0) or not state.Toss) then
			brain.serveStyle = nil
		end

		-- Native ability follow-ups: a ball your Magnet is holding above your head, or one
		-- your Frozen has stopped in the air in your square, gets jump-spiked.
		local held = state.Magnet == LocalPlayer or (state.Frozen and ballHere)
		if held and STATE.autoSpike == true and STATE.nativeFollowups == true and not airborne and not softServe then
			local headTop = char.Head.Position.Y + 7.4
			local flat = Vector3.new(ballNow.X, root.Position.Y, ballNow.Z)
			local away = (flat - root.Position).Magnitude
			local above = ballNow.Y - headTop
			if state.Magnet == LocalPlayer then
				-- The magnet keeps the ball just above your head: just jump.
				if os.clock() - brain.lastJump > 0.8 then
					brain.lastJump = os.clock()
					brain.heldCombo = true
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
				end
				STATE.playStatus = "Magnet follow-up: spiking it"
				return
			elseif above <= 3 and above >= -1 then
				-- Frozen at a spikeable height: get under it and jump.
				moveTo(hum, root, flat, true)
				if away < 3 and os.clock() - brain.lastJump > 0.8 then
					brain.lastJump = os.clock()
					brain.heldCombo = true
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
				end
				STATE.playStatus = "Frozen follow-up: lining up the spike"
				return
			end
			-- Frozen too low or too high to spike: play it normally below.
		end

		-- Style: a 360 spin on the way up (spike jumps and some hops). Only in the
		-- air (turning on the ground stops your run) and never mid-swing. The hit
		-- still finishes on the aim, so the spin can't send the ball off line.
		if brain.spinLeft and brain.spinLeft > 0 then
			if airborne and not BallController:Busy() then
				local step = math.min(brain.spinLeft, 27 * math.clamp(brain.dt or (1 / 60), 1 / 240, 1 / 20))
				brain.spinLeft = brain.spinLeft - step
				hum.AutoRotate = false
				brain.turning = os.clock()
				root.CFrame = root.CFrame * CFrame.Angles(0, step * (brain.spinDir or 1), 0)
				if brain.spinLeft <= 0 then
					stats.spins = (stats.spins or 0) + 1
				end
			elseif not airborne and os.clock() - brain.lastJump > 0.3 then
				brain.spinLeft = 0
			end
		end

		-- In the air: only hit once it really counts as a spike (high enough in the
		-- jump, ball not below your head). Hitting earlier would turn it into a bump.
		if airborne and ballHere and STATE.autoSpike == true then
			local reach = Ball.Reach("Spike", root.Position, char)
			if Ball.InRange("Spike", reach, ballNow) then
				local kind, quality = Ball.Resolve("Spike", char.Head.Position, ballNow, Ball.Jump(char, root.Position))
				local below = ballNow.Y < char.Head.Position.Y - 0.5
				-- Swing once this jump's contact is "good enough". Humanize picks that
				-- bar per rally, so it isn't a perfect spike every time. The jump
				-- running out still forces the hit.
				local late = os.clock() - brain.lastJump > 0.58
				local want = brain.spikeWant or 0.9
				if kind == "Spike" and (quality >= want or late) and os.clock() - brain.lastTry > 0.05 then
					brain.lastTry = os.clock()
					tryHit("Spike", char, root, Z_state, zones, myZone, ballNow, now)
					return
				elseif not below and os.clock() - brain.lastJump < 0.9 then
					if brain.curveSide == 1 or brain.curveSide == -1 then
						brain.spinLeft = 0
						brain.curveStrafe(root, hum, brain.curveSide, brain.curveAim or brain.aimDir, ballNow)
						STATE.playStatus = inCombo and "Curveball follow-up" or "Curveball combo"
					else
						STATE.playStatus = "Waiting for the spike"
					end
					-- Keep turning toward the shot while in the air (after any spin).
					if STATE.playerMove == true and brain.aimDir and brain.aimKey == brain.stateKey and not (brain.spinLeft and brain.spinLeft > 0) then
						hum.AutoRotate = false
						brain.turning = os.clock()
						turnToward(root, brain.aimDir, 11, true)
					end
					return
				end
			end
		end

		-- Bump when it is in reach. The hub never creates its own Set here; the
		-- only Set comes from a native defensive Dive above.
		if ballHere and Ball.InRange("Bump", root.Position, ballNow) and reacted then
			local low = ballNow.Y - Ball.Ground(ballNow).Y < 6
			if softServe and not airborne and os.clock() - brain.lastTry > 0.1 then
				-- Tip serve or float serve on your own toss.
				brain.lastTry = os.clock()
				local style = brain.serveStyle
				brain.serveStyle = nil
				local done = style == "tip" and tryTip(char, root, Z_state, zones, myZone, ballNow, now)
				if not done then
					tryHit("Bump", char, root, Z_state, zones, myZone, ballNow, now)
				end
				stats[style == "tip" and "tipServes" or "floatServes"] = (stats[style == "tip" and "tipServes" or "floatServes"] or 0) + 1
				STATE.playStatus = style == "tip" and "Tip serve" or "Float serve"
			elseif inCombo and not low and not airborne then
				STATE.playStatus = "Native follow-up: waiting to spike"
			elseif os.clock() - brain.lastTry > 0.1 then
				brain.lastTry = os.clock()
				local done = false
				-- Pro plays: now and then tip it softly over instead.
				-- (A quick attack skips the slow stuff: hit it straight back.)
				if STATE.trickShots == true and not airborne and not inCombo and not brain.quickAttack and math.random() < 0.18 then
					done = tryTip(char, root, Z_state, zones, myZone, ballNow, now)
				end
				if not done then
					tryHit("Bump", char, root, Z_state, zones, myZone, ballNow, now)
				end
			end
			return
		end

		-- Spike plan is below. An enemy Magnet must be handled first: sampling
		-- its path rewrites the live ball.
		if brain.enemyMagnet(Z_state, zones, myZone, root, hum, ballNow, airborne) then
			return
		end

		-- Spike plan: a point on the way down that you can get under, where the
		-- ball will be 0-2.5 studs above your head at the top of your jump (that's
		-- a PERFECT spike in the game's maths, which also powers Superspike).
		if STATE.autoSpike == true and not airborne and reacted and (inCombo or not brain.skipSpike) and not softServe and not state.Tornado then
			local headTop = char.Head.Position.Y + 7.4
			local chain = flightChain(Z_state)
			local landNote, landNoteTime = landingSpot(Z_state, now)
			local landNoteHere = landNote and Ball.ZoneAt(zones, landNote) == myZone
			local landingSlid = landNoteHere and brain.landingSlid(brain.stateKey, landNote) or false
			for t = now + 0.42, math.min(pathEnd(chain), now + 4), 0.03 do
				local raw, velocity = pathAt(chain, t)
				local p = Ball.Contain(raw)
				if Ball.ZoneAt(zones, p) == myZone and velocity.Y < 0 then
					local above = p.Y - headTop
					if above <= (brain.quickAttack and 3.2 or 2.5) and above >= -0.3 then
						local flat = Vector3.new(p.X, root.Position.Y, p.Z)
						local dist = (flat - root.Position).Magnitude
						if STATE.autoMove ~= true and dist > 4 then
							break
						end
						-- Once you've committed to a spike on this ball, stick with
						-- it (no flip-flopping between plans every frame).
						local slack = brain.spikeKey == brain.stateKey and 6 or (brain.quickAttack and 5 or 3)
						if brain.quickAttack and brain.quickKey ~= brain.stateKey then
							brain.quickKey = brain.stateKey
							stats.quickAttacks = (stats.quickAttacks or 0) + 1
						end
						if brain.spikeKey ~= brain.stateKey and teammateCloser(myZone, root, p) then
							break -- teammate's spike
						end
						if dist <= hum.WalkSpeed * (t - now - 0.42) + slack then
							brain.spikeKey = brain.stateKey
							local eta = t - now
							local behind = dist > hum.WalkSpeed * (eta - 0.42) * 0.8
							local landFlat = landNoteHere and Vector3.new(landNote.X, 0, landNote.Z) or nil
							local apart = landFlat and (Vector3.new(flat.X, 0, flat.Z) - landFlat).Magnitude or 0
							local under = dist <= 4.5
							local sameSpot = not landNoteHere or (apart <= 8 and not landingSlid)
							local soon = landNoteHere and landNoteTime - now < 1.2
							-- A dive only works on the ground. If the ball is about
							-- to land in the square and this jump is not stood under
							-- it, stay down and save it.
							if soon and (not under or not sameSpot) and eta <= (brain.jumpLead or 0.46) + 0.08 then
								break
							end
							-- Wide on the way in. On the stud before the jump, so the
							-- spike still goes where you aimed.
							local aim = (humanizing() and not behind and eta > 0.7) and brain.approachSpot(myZone, root, flat, eta, 0.7) or flat
							moveTo(hum, root, aim, behind or eta <= 0.7)
							STATE.playStatus = inCombo and "Native follow-up: going up for the spike" or "Lining up a spike"
							if t - now <= 0.8 then
								preAim("Spike", p, t, 1)
							end
							if brain.curveSide then
								STATE.playStatus = inCombo and "Curveball follow-up" or "Curveball combo"
							end
							if under and sameSpot and t - now <= (brain.jumpLead or 0.46) and os.clock() - brain.lastJump > 0.8 and not (STATE.ringIncoming and STATE.ringIncoming(1.1)) then
								brain.lastJump = os.clock()
								useAbility("spike")
								-- A 360 now and then, not on a curve. The strafe is
								-- what picks the bend, and a spin would wipe it.
								if brain.curveSide then
									brain.spinLeft = 0
								else
									brain.spinLeft = (STATE.spinMoves == true and humanizing() and math.random() < 0.12) and math.pi * 2 or 0
									brain.spinDir = math.random() < 0.5 and -1 or 1
									if brain.spinLeft > 0 and brain.aimDir and brain.aimKey == brain.stateKey then
										local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
										local aimFlat = brain.aimDir * Vector3.new(1, 0, 1)
										if look.Magnitude > 0.01 and aimFlat.Magnitude > 0.01 then
											local diff = (yawOf(aimFlat.Unit) - yawOf(look.Unit) + math.pi) % (2 * math.pi) - math.pi
											brain.spinDir = diff >= 0 and 1 or -1
											brain.spinLeft = math.pi * 2 + math.abs(diff)
										end
									end
								end
								hum:ChangeState(Enum.HumanoidStateType.Jumping)
								if brain.curveSide then
									brain.curveStrafe(root, hum, brain.curveSide, brain.aimDir)
								end
							end
							return
						end
						break
					end
				end
			end
		end

		-- Walk to the first point where the ball is low enough to hit in your square.
		local target, targetTime
		local fullPath = flightChain(Z_state)
		if state.Tornado then
			-- TornadoBall: it spirals for ~3s and finishes in a corner of the
			-- target square. Its dips on the way are not where it ends up, so go
			-- straight to where it finishes and wait for it there.
			local finish = Ball.Contain(Ball.At(Z_state, state.EndTime))
			if Ball.ZoneAt(zones, finish) == myZone and state.EndTime > now then
				target, targetTime = finish, state.EndTime
				brain.tornadoTarget = true
			end
		else
			brain.tornadoTarget = false
			for t = now, math.min(pathEnd(fullPath), now + 4), 0.03 do
				local p = Ball.Contain((pathAt(fullPath, t)))
				if Ball.ZoneAt(zones, p) == myZone and p.Y - Ball.Ground(p).Y <= 8 then
					target, targetTime = p, t
					break
				end
			end
		end
		-- Never lose sight of a ball that is going to land in your square.
		if not target then
			local land, landTime = landingSpot(Z_state, now)
			if land and Ball.ZoneAt(zones, land) == myZone and landTime > now then
				target, targetTime = land, landTime
			end
		end
		if not target and ballHere then
			-- The final landing can be wrong after a Curveball, a Magnet drop, or
			-- a wall. If the ball is already in your square and coming down, go
			-- to it anyway.
			local velOk, vel = pcall(Ball.VelocityAt, Z_state, now)
			local height = ballNow.Y - Ball.Ground(ballNow).Y
			if height <= 16 and (not velOk or typeof(vel) ~= "Vector3" or vel.Y < 4) then
				target, targetTime = ballNow, now + math.clamp(height / 30, 0.18, 0.9)
			end
		end
		-- Your own hit can come back off the wall. The predicted landing says it
		-- has left, so the hub stands still, and the ball drops in the square.
		-- If the live ball is travelling back toward you, go and play it.
		if not target and state.HitBy == LocalPlayer and not state.Dead and not state.Toss then
			local velOk, vel = pcall(Ball.VelocityAt, Z_state, now)
			local flatVel = velOk and typeof(vel) == "Vector3" and Vector3.new(vel.X, 0, vel.Z) or Vector3.zero
			local toCenter = Vector3.new(myZone.Position.X - ballNow.X, 0, myZone.Position.Z - ballNow.Z)
			local comingBack = flatVel.Magnitude < 2 and (typeof(vel) ~= "Vector3" or vel.Y < 6)
				or (toCenter.Magnitude > 0.5 and flatVel.Magnitude >= 2 and flatVel.Unit:Dot(toCenter.Unit) > 0.15)
			if comingBack then
				for step = 0, 0.9, 0.1 do
					local ahead = Ball.Contain(ballNow + flatVel * step)
					if Ball.ZoneAt(zones, ahead) == myZone then
						target, targetTime = ahead, now + math.max(step, 0.2)
						break
					end
				end
			end
		end
		-- In the last moment go for it anyway: a teammate who has not touched it
		-- yet might miss.
		local mate = target and reacted and targetTime - now > 0.8 and teammateCloser(myZone, root, target)
		if target and not reacted then
			STATE.playStatus = "Reacting"
		elseif mate then
			-- Teammate's ball: cover the other side of the square instead.
			local center = Vector3.new(myZone.Position.X, root.Position.Y, myZone.Position.Z)
			local fromMate = (center - mate.pos) * Vector3.new(1, 0, 1)
			local spot = center + (fromMate.Magnitude > 0.5 and fromMate.Unit or Vector3.zero) * math.min(myZone.Size.X, myZone.Size.Z) * 0.22
			moveTo(hum, root, spot)
			if STATE.playerMove == true and brain.faceBall then
				brain.faceBall(root, hum, ballNow)
			end
			STATE.playStatus = "Teammate's ball, covering"
		elseif target then
			local flat = Vector3.new(target.X, root.Position.Y, target.Z)
			local dist = (flat - root.Position).Magnitude
			local eta = targetTime - now
			-- Straight once the ball is yours inside a second. The wide step is only
			-- while there is time to spare.
			local tight = dist / math.max(hum.WalkSpeed, 1) > eta * 0.75
			local aim = (humanizing() and not tight and eta > 0.9) and brain.approachSpot(myZone, root, flat, eta, 0.4) or flat
			moveTo(hum, root, aim, tight or eta <= 0.9)
			STATE.playStatus = "Going for the ball"
			STATE.incomingEta = targetTime - now
			useAbility("incoming")
			local land, landTime = landingSpot(Z_state, now)
			local lands = land and Ball.ZoneAt(zones, land) == myZone
			local left = (lands and landTime or targetTime) - now
			-- Dive timed to the distance: the game's dive is a fast slide (about
			-- 35 studs in half a second), so start it when the slide will arrive
			-- with the ball, not a fixed half second early (that overshoots close
			-- balls).
			local landFlat = land and Vector3.new(land.X, root.Position.Y, land.Z)
			local landDist = landFlat and (landFlat - root.Position).Magnitude or dist
			-- Catch it a moment before it lands, while it's still ~4 studs up: the
			-- dive grabs the ball when it's low near you, and a grab in the last
			-- split second can lose to the ball touching the ground. The game's
			-- dive also remembers the last 0.2s of its path, so arriving a little
			-- early still catches it, while arriving late never does.
			local catchSpot, catchTime = landFlat, (lands and landTime or targetTime)
			if lands then
				for t = math.max(now, landTime - 0.5), landTime, 0.02 do
					local p = pathAt(fullPath, t)
					if p.Y - Ball.Ground(p).Y <= 4.5 then
						catchSpot, catchTime = Vector3.new(p.X, root.Position.Y, p.Z), t
						break
					end
				end
			end
			local catchDist = catchSpot and (catchSpot - root.Position).Magnitude or landDist
			-- Start far enough ahead of the visible contact for the native Dive to
			-- replicate before the server resolves the landing. The Dive module
			-- remembers roughly 0.2s of its path, so this stays inside its own
			-- legitimate catch window while avoiding last-frame misses.
			local early = 0.18
			local slide = brain.diveReach(math.max(catchTime - now - early, 0))
			-- You have to be there before the catch, not as the ball hits the
			-- ground. Walking that would arrive on the landing is already late.
			local walkBudget = catchTime - now - 0.1
			local walkTooSlow = catchDist > 1.2 and catchDist / math.max(hum.WalkSpeed, 1) > walkBudget
			if lands and catchDist / math.max(hum.WalkSpeed, 1) > walkBudget and catchTime - now < 1 then
				useAbility("save")
			end
			-- Can a dive still get there? The slide plus the dive's catch box
			-- (about 4.5 studs) must reach the ball. A dive that falls short only
			-- leaves you lying next to the explosion.
			local diveCanReach = brain.diveReach(math.max(left, 0)) + 4.5 >= landDist
			-- Best case: walk now, then dive in the last half second.
			local bestReach = hum.WalkSpeed * math.max(left - 0.5, 0) + brain.diveReach(math.min(math.max(left, 0), 0.5)) + 4.5
			local hopeless = lands and walkTooSlow and bestReach < landDist and left < 1.2
			-- A walk that will not arrive still has to dive. Start when the slide
			-- meets the ball (the dive remembers about a fifth of a second), not
			-- only when the full slide happens to match the distance. That second
			-- check never opened on a ball 13 studs away with half a second left.
			local travel = brain.diveTime(math.max(catchDist - 3, 0))
			local catchEta = catchTime - now
			local earlyBy = travel and (catchEta - travel) or 99
			local meet = travel ~= nil and earlyBy <= 0.2 and earlyBy >= -0.08
			local oldWindow = left <= 0.72 and slide <= catchDist + 2
			-- Turn on the way in. A dive faces the catch; a bump or spike faces the
			-- shot. Either way the hit itself only has to correct what's left.
			if lands and walkTooSlow and catchSpot then
				brain.easeFace(root, hum, catchSpot - root.Position)
			elseif targetTime - now <= 0.8 then
				preAim("Bump", target, targetTime, 1)
			elseif STATE.playerMove == true and brain.faceBall then
				brain.faceBall(root, hum, ballNow)
			end
			-- Chase trace for the loss recorder: what the dive check saw, so a
			-- "ran for it but never dived" death can be explained. Reading only.
			if brain.traceKey ~= brain.stateKey then
				brain.traceKey, brain.trace = brain.stateKey, {}
			end
			if os.clock() - (brain.traceAt or 0) >= 0.05 then
				brain.traceAt, brain.traceClock = os.clock(), os.clock()
				local okCd, cd = pcall(AbilityController.Remaining, AbilityController, "Dive")
				local busy = BallController:Busy()
				elevate()
				table.insert(brain.trace, string.format("%.2f lands=%s land=%.0f catch=%.0f(%.2f) slide=%.0f walkSlow=%s bud=%.2f reach=%s hopeless=%s air=%s busy=%s cd=%s ring=%s%s",
					left, lands and "y" or "n", landDist, catchDist, catchTime - now, slide, walkTooSlow and "y" or "n", walkBudget, diveCanReach and "y" or "n",
					hopeless and "y" or "n", hum.FloorMaterial == Enum.Material.Air and "y" or "n", busy and "y" or "n",
					okCd and tostring(math.floor((tonumber(cd) or 0) * 10) / 10) or "?",
					(STATE.ringIncoming and STATE.ringIncoming(1.1)) and "I" or "", (STATE.ringNearby and STATE.ringNearby(62)) and "N" or "-"))
				while #brain.trace > 16 do
					table.remove(brain.trace, 1)
				end
			end
			if STATE.autoDive == true and lands and walkTooSlow and diveCanReach and (oldWindow or meet) and not (STATE.ringIncoming and STATE.ringIncoming(1.1)) and not (STATE.ringNearby and STATE.ringNearby(62))
				and landDist < 40 and os.clock() - brain.lastDive > 1
				-- Only when the game will actually start the dive (on the ground, not
				-- mid-swing, off cooldown): turning to dive while a swing is still
				-- going would send that hit the wrong way. The game's own dive
				-- cooldown always applies.
				and hum.FloorMaterial ~= Enum.Material.Air and not BallController:Busy()
				and (function()
					local okLeft, leftDive = pcall(AbilityController.Remaining, AbilityController, "Dive")
					return not okLeft or tonumber(leftDive) == 0
				end)() then
				local diveDir = (catchSpot or landFlat or flat) - root.Position
				if startNativeDive(root, hum, diveDir, { expectSet = true }) then
					STATE.playStatus = "Dived"
				end
			elseif hopeless and landFlat then
				-- A ball landing in your own occupied square eliminates you even at
				-- the far corner (live loss: 22 studs from the ball). Running away is
				-- therefore guaranteed to lose. Keep chasing it and make one final
				-- native Dive attempt; the game/server still decides whether it saves.
				local diveDir = landFlat - root.Position
				if STATE.autoDive == true and left <= 1.2
					and not (STATE.ringIncoming and STATE.ringIncoming(1.1))
					and not (STATE.ringNearby and STATE.ringNearby(62))
					and startNativeDive(root, hum, diveDir, { expectSet = true }) then
					STATE.playStatus = "Last-chance Dive"
				else
					STATE.playStatus = "Last chance, going for the ball"
				end
			end
		elseif STATE.avoidBlasts == true and (function()
			-- The ball blows up when it lands, and the blast reaches 15 studs
			-- (times the round's multiplier), even into the next square. If it's
			-- going to land near you in someone else's square, get clear.
			local land, landTime = landingSpot(Z_state, now)
			if not land or landTime - now > 1.6 or Ball.ZoneAt(zones, land) == myZone then
				return false
			end
			-- Never back away from a Set the native Dive just produced.
			if inCombo or (state.HitBy == LocalPlayer and state.Kind == "Set") then
				return false
			end
			local mult = type(state.Multipliers) == "table" and tonumber(state.Multipliers.BlastRadius) or 1
			local radius = (tonumber(Ball.BlastRadius) or 15) * mult + 3
			local away = (root.Position - land) * Vector3.new(1, 0, 1)
			if away.Magnitude >= radius then
				return false
			end
			local dir = away.Magnitude > 0.5 and away.Unit or (Vector3.new(myZone.Position.X, 0, myZone.Position.Z) - Vector3.new(land.X, 0, land.Z)).Unit
			local spot = root.Position + dir * (radius - away.Magnitude + 2)
			local rel = myZone.CFrame:PointToObjectSpace(spot)
			local limitX, limitZ = myZone.Size.X / 2 - 2, myZone.Size.Z / 2 - 2
			spot = myZone.CFrame:PointToWorldSpace(Vector3.new(math.clamp(rel.X, -limitX, limitX), rel.Y, math.clamp(rel.Z, -limitZ, limitZ)))
			moveTo(hum, root, spot, true)
			STATE.playStatus = "Getting clear of the blast"
			if brain.blastKey ~= brain.stateKey then
				brain.blastKey = brain.stateKey
				stats.blastsAvoided = (stats.blastsAvoided or 0) + 1
			end
			return true
		end)() then
			-- moving away from a blast next door
		else
			-- Wait in your square. Humanized: shuffle around the middle now and
			-- then instead of standing dead still.
			local center = Vector3.new(myZone.Position.X, root.Position.Y, myZone.Position.Z)
			if STATE.playerMove == true then
				-- Ready stance: lean toward where the ball is, like you're reading
				-- the play, with a little wandering, and the odd hop.
				-- (Reading a hitter's facing was tried live and was right only
				-- 3 of 12 times: players turn at the last moment. Not used.)
				local read = nil
				brain.reading = false
				local justHit = now - (tonumber(BallController._lastHit) or 0) < 1.2
				if STATE.proPosition == true then
					-- Pro positioning: wait where balls into your square have
					-- actually been landing this session (it learns), and get back
					-- there right after each of your own touches.
					if brain.readKey ~= brain.stateKey then
						brain.readKey = brain.stateKey
						local angle = math.random() * math.pi * 2
						local spread = humanizing() and randomBetween(0.8, 3.2) or randomBetween(0, 1.5)
						brain.baseJitter = Vector3.new(math.cos(angle), 0, math.sin(angle)) * spread
					end
					-- Read Players: who hits next (the player in the square the ball
					-- is coming down in)? Wait where THEY usually aim at you.
					local nextHitter
					do
						local land = landingSpot(Z_state, now)
						local nextZone = land and Ball.ZoneAt(zones, land)
						if nextZone and nextZone ~= myZone then
							local best
							for _, entry in ipairs(occupantsOf(nextZone)) do
								local d = ((entry.pos - land) * Vector3.new(1, 0, 1)).Magnitude
								if not best or d < best then
									nextHitter, best = entry.player, d
								end
							end
						end
					end
					local hitterBase = nextHitter and brain.hitterBase(nextHitter, myZone)
					if not brain.idleSpot or os.clock() >= brain.idleAt or justHit or (hitterBase and brain.readFor ~= nextHitter) then
						brain.idleAt = os.clock() + randomBetween(1.2, 3)
						brain.readFor = hitterBase and nextHitter or nil
						if hitterBase then
							stats.reads = (stats.reads or 0) + 1
						end
						local learned = hitterBase or (brain.learnedBase and brain.learnedBase(myZone)) or Vector3.zero
						local spot = center + learned + (brain.baseJitter or Vector3.zero)
						if justHit and brain.recoverKey ~= BallController._lastHit then
							brain.recoverKey = BallController._lastHit
							stats.recoveries = (stats.recoveries or 0) + 1
						end
						local rel = myZone.CFrame:PointToObjectSpace(spot)
						local limitX, limitZ = myZone.Size.X / 2 - 3, myZone.Size.Z / 2 - 3
						brain.idleSpot = myZone.CFrame:PointToWorldSpace(Vector3.new(math.clamp(rel.X, -limitX, limitX), rel.Y, math.clamp(rel.Z, -limitZ, limitZ)))
					end
				elseif not brain.idleSpot or os.clock() >= brain.idleAt then
					brain.idleAt = os.clock() + randomBetween(1.2, 3)
					local toward = (ballNow - center) * Vector3.new(1, 0, 1)
					local lean = toward.Magnitude > 1 and toward.Unit * math.min(toward.Magnitude, 30) * randomBetween(0.15, 0.3) or Vector3.zero
					local angle = math.random() * math.pi * 2
					local jitter = Vector3.new(math.cos(angle), 0, math.sin(angle)) * randomBetween(0, 2.5)
					local spot = center + lean + jitter
					local rel = myZone.CFrame:PointToObjectSpace(spot)
					local limitX, limitZ = myZone.Size.X / 2 - 3, myZone.Size.Z / 2 - 3
					brain.idleSpot = myZone.CFrame:PointToWorldSpace(Vector3.new(math.clamp(rel.X, -limitX, limitX), rel.Y, math.clamp(rel.Z, -limitZ, limitZ)))
				end
				-- Run about (Spin Moves): while the ball is safely flying to someone
				-- else, keep moving like the pros do (seen live: a top player ran
				-- 78% of the round and spun ~10 times a minute): quick tight loops
				-- around your spot, facing the way you run so every loop is a spin,
				-- with short rests. The character turns itself here (no forced
				-- turning), so it never slows you down, and you're back on your
				-- spot as soon as a ball can come your way.
				local runAbout = false
				if STATE.spinMoves == true and STATE.autoMove == true and not airborne
					and ((brain.idleSpot - root.Position) * Vector3.new(1, 0, 1)).Magnitude < 6 then
					local land, landTime = landingSpot(Z_state, now)
					local safe = land and landTime - now > 0.9 and Ball.ZoneAt(zones, land) ~= myZone
					runAbout = true
					-- Go to side steps the moment a ball could come your way, but only
					-- start looping again after a short settle, so it doesn't flick
					-- between the two (and between auto-turn on and off) every frame.
					if not safe then
						brain.loopOkAt = os.clock() + randomBetween(0.3, 0.55)
					elseif os.clock() < (brain.loopOkAt or 0) then
						safe = false
					end
					if safe then
						brain.runLoop(hum, root, brain.idleSpot)
					else
						-- A ball could come your way: keep your feet moving with
						-- quick side steps across your spot (still facing the play)
						-- instead of standing still.
						brain.sideStep(hum, root, brain.idleSpot, ballNow, myZone)
					end
				end
				if not runAbout and STATE.autoMove == true and (brain.idleSpot - root.Position) * Vector3.new(1, 0, 1) ~= Vector3.zero
					and ((brain.idleSpot - root.Position) * Vector3.new(1, 0, 1)).Magnitude > 1.5 then
					moveTo(hum, root, brain.idleSpot)
				end
				if os.clock() >= (brain.hopAt or 0) then
					local lively = STATE.spinMoves == true
					brain.hopAt = os.clock() + (lively and randomBetween(2.5, 6) or randomBetween(4, 11))
					-- Hop only when nobody can hit it at you for a second (the ball is
					-- still flying to another square): the game's dive only works
					-- from the ground, so never be in the air when it matters.
					-- (Seen live: a hop right as an enemy Portal teleported the ball
					-- into your square with 0.4s left; every dive check passed except
					-- "on the ground". So no hops while a Portal is live, and a wider
					-- safety window.)
					local land, landTime = landingSpot(Z_state, now)
					local portalLive = STATE.portalAt and os.clock() - STATE.portalAt < 15
					local safe = land and landTime - now > 1.4 and Ball.ZoneAt(zones, land) ~= myZone and not portalLive
					-- Players hit the ball before it lands, so also wait until nobody
					-- can reach it for a second: it has to stay above spike height
					-- (~13 studs) for longer than a hop lasts. (Seen live: a hop, then
					-- a fast hit from the next square came in 0.6s, landing 2 studs
					-- away while you were still in the air.)
					if safe then
						for t = now, math.min(pathEnd(fullPath), now + 1.1), 0.05 do
							local p = Ball.Contain((pathAt(fullPath, t)))
							if p.Y - Ball.Ground(p).Y <= 13 then
								safe = false
								break
							end
						end
					end
					if math.random() < (lively and (humanizing() and 0.22 or 0.55) or 0.35) and not airborne and not read and safe then
						brain.lastJump = os.clock()
						if lively and math.random() < (humanizing() and 0.12 or 0.35) then
							brain.spinLeft = math.pi * 2
							brain.spinDir = math.random() < 0.5 and -1 or 1
						end
						hum:ChangeState(Enum.HumanoidStateType.Jumping)
					end
				end
				if brain.faceBall and not runAbout then brain.faceBall(root, hum, ballNow) end
			elseif humanizing() then
				if not brain.idleSpot or os.clock() >= brain.idleAt then
					brain.idleAt = os.clock() + randomBetween(1.8, 4.5)
					local angle = math.random() * math.pi * 2
					local radius = randomBetween(0, 5)
					brain.idleSpot = center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
				end
				if STATE.autoMove == true and (brain.idleSpot - root.Position).Magnitude > 1.5 then
					walkTo(hum, Vector3.new(brain.idleSpot.X, root.Position.Y, brain.idleSpot.Z))
				end
			elseif (center - root.Position).Magnitude > 4 then
				moveTo(hum, root, center)
			end
			STATE.playStatus = brain.reading and "Reading the hitter" or "In position"
		end
	end

	trackConnection(RunService.Heartbeat:Connect(function(dt)
		if not running() then
			return
		end
		brain.dt = dt
		local ok, err = pcall(stepBrain)
		if not ok then
			STATE.playStatus = "Error: " .. tostring(err)
		end
		-- Hand turning back to the game when the hub isn't steering it (with
		-- Player Movement that's only once you're out of the round).
		local keepSteering = STATE.playerMove == true and STATE.autoHit == true and arenaName() ~= nil
		if brain.facing and not brain.turning and not keepSteering and os.clock() - (brain.lastFaceAt or 0) > 0.4 then
			brain.facing = false
			local _, _, hum = character()
			if hum then
				hum.AutoRotate = true
			end
		end
	end))

	-- Move Like A Player ------------------------------------------------------------
	-- Face the ball (like shift lock), emote after kills and wins, and walk around
	-- the lobby between rounds instead of standing still.
	local EmoteInfo = safeRequire(Info:FindFirstChild("Emotes")) or {}
	local EmoteController = safeRequire(Controllers:FindFirstChild("EmoteController"))
	local EMOTE_NAMES = {}
	for name in pairs(EmoteInfo) do
		table.insert(EMOTE_NAMES, name)
	end

	function brain.faceBall(root, hum, ballPos)
		if brain.turning then
			return
		end
		local flat = (ballPos - root.Position) * Vector3.new(1, 0, 1)
		if flat.Magnitude < 2 then
			return
		end
		hum.AutoRotate = false
		brain.facing = true
		brain.lastFaceAt = os.clock()
		-- Calm tracking: small differences are left alone (no robotic
		-- locked-on look), bigger ones turn at a human pace.
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		local slop = humanizing() and 0.96 or 0.985
		if look.Magnitude > 0.01 and look.Unit:Dot(flat.Unit) > slop then
			return
		end
		turnToward(root, flat.Unit, humanizing() and 4.2 or 5.5)
	end

	local function playEmote()
		if not EmoteController or #EMOTE_NAMES == 0 or type(EmoteController._tracks) ~= "table" then
			return false
		end
		local name = EMOTE_NAMES[math.random(1, #EMOTE_NAMES)]
		if not EmoteController._tracks[name] then
			return false
		end
		local ok = pcall(EmoteController.Play, EmoteController, name)
		elevate()
		if ok then
			stats.emotes = (stats.emotes or 0) + 1
		end
		return ok
	end
	STATE.playEmote = playEmote

	local function ballComingAtMe()
		local ball = arenaBall()
		local _, root = character()
		if not ball or not root or type(ball.State) ~= "table" or ball.State.Dead or type(ball.Zones) ~= "table" then
			return false
		end
		local myZone = Ball.ZoneAt(ball.Zones, root.Position)
		local land = landingSpot(ball.State, workspace:GetServerTimeNow())
		local now = Ball.Contain(Ball.At(ball.State, workspace:GetServerTimeNow()))
		return myZone ~= nil and ((land and Ball.ZoneAt(ball.Zones, land) == myZone) or Ball.ZoneAt(ball.Zones, now) == myZone)
	end

	local lobby = { anchor = nil, nextWalk = 0, emoteAt = nil, nextLobbyEmote = 0 }
	local practicePad
	do
		local objects = workspace:FindFirstChild("GameObjects")
		practicePad = objects and objects:FindFirstChild("EnterPractice")
	end

	local function safeLobbySpot(root, char)
		for _ = 1, 6 do
			local angle = math.random() * math.pi * 2
			local radius = randomBetween(3, 11)
			local spot = lobby.anchor + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			local nearPractice = practicePad and ((practicePad.Position - spot) * Vector3.new(1, 0, 1)).Magnitude < 22
			if not nearPractice then
				local params = RaycastParams.new()
				params.FilterDescendantsInstances = { char }
				local hit = workspace:Raycast(spot + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), params)
				if hit and hit.Instance and hit.Instance.CanCollide and math.abs(hit.Position.Y - (root.Position.Y - 3)) < 4 then
					return Vector3.new(spot.X, root.Position.Y, spot.Z)
				end
			end
		end
		return nil
	end

	local lastWins, lastElims = nil, nil
	task.spawn(function()
		while running() do
			pcall(function()
				if STATE.playerMove ~= true then
					return
				end
				local char, root, hum = character()
				if not char then
					return
				end
				-- Celebrate kills and wins now and then.
				local wins, elims = leaderstat("Wins"), leaderstat("Eliminations")
				if lastWins and STATE.emotes == true then
					if wins > lastWins and math.random() < 0.6 then
						lobby.emoteAt = os.clock() + randomBetween(0.8, 2)
					elseif elims > lastElims and math.random() < 0.35 then
						lobby.emoteAt = os.clock() + randomBetween(0.5, 1.5)
					end
				end
				lastWins, lastElims = wins, elims
				if lobby.emoteAt and os.clock() >= lobby.emoteAt then
					if not ballComingAtMe() and hum.FloorMaterial ~= Enum.Material.Air then
						lobby.emoteAt = nil
						playEmote()
					elseif os.clock() - lobby.emoteAt > 6 then
						lobby.emoteAt = nil
					end
				end
				-- Lobby: wander around near where you are, hop, sometimes emote.
				if arenaName() then
					lobby.anchor = nil
					return
				end
				if STATE.lobbyWander ~= true or os.clock() - (STATE.proJoinAt or 0) < 10 then
					return
				end
				if not lobby.anchor or (lobby.anchor - root.Position).Magnitude > 40 then
					lobby.anchor = root.Position
					lobby.nextWalk = os.clock() + randomBetween(2, 5)
				end
				if os.clock() >= lobby.nextWalk then
					lobby.nextWalk = os.clock() + randomBetween(5, 14)
					local spot = safeLobbySpot(root, char)
					if spot then
						walkTo(hum, spot)
					end
					if math.random() < 0.25 then
						task.delay(randomBetween(0.3, 1.2), function()
							if running() and not arenaName() then
								hum:ChangeState(Enum.HumanoidStateType.Jumping)
							end
						end)
					end
				end
				if STATE.emotes == true and os.clock() >= lobby.nextLobbyEmote then
					lobby.nextLobbyEmote = os.clock() + randomBetween(25, 70)
					if math.random() < 0.3 and hum.MoveDirection.Magnitude < 0.1 then
						playEmote()
					end
				end
			end)
			elevate()
			task.wait(0.5)
		end
	end)

	-- Rewards ----------------------------------------------------------------------
	local DAY = 86400
	local spinBusy = false

	local function claimDaily()
		local data = playerData()
		if not data then
			return 0
		end
		local claimed = dataGet("ClaimedDailyRewards") or {}
		local first = tonumber(dataGet("FirstJoinTime")) or 0
		local now = workspace:GetServerTimeNow()
		local count = 0
		for index in ipairs(DailyRewards) do
			if not table.find(claimed, index) and first + (index - 1) * DAY <= now then
				local event = remote("ClaimDayReward")
				if event then
					event:FireServer(index)
					count = count + 1
					task.wait(0.5)
				end
			end
		end
		return count
	end

	local function claimQuests()
		local progress = dataGet("DailyQuests") or {}
		local claimed = dataGet("ClaimedQuests") or {}
		local count = 0
		for name, value in pairs(progress) do
			local quest = QuestInfo[name]
			if quest and tonumber(value) and tonumber(value) >= (tonumber(quest.Goal) or math.huge) and not claimed[name] then
				local event = remote("ClaimQuest")
				if event then
					event:FireServer(name)
					count = count + 1
					task.wait(0.5)
				end
			end
		end
		return count
	end

	local function claimAchievements()
		local claimed = dataGet("ClaimedAchievements") or {}
		local count = 0
		for _, category in ipairs(AchievementConfig) do
			for _, achievement in ipairs(type(category) == "table" and category.Achievements or {}) do
				if achievement.Id and not claimed[achievement.Id] and achievement.Stat then
					local value = tonumber(dataGet(achievement.Stat)) or 0
					if value >= (tonumber(achievement.Goal) or math.huge) then
						local event = remote("ClaimAchievement")
						if event then
							event:FireServer(achievement.Id)
							count = count + 1
							task.wait(0.5)
						end
					end
				end
			end
		end
		return count
	end

	local function spinWheel()
		if spinBusy then
			return false
		end
		local spins = (tonumber(dataGet("Spins")) or 0) + (tonumber(dataGet("LuckySpins")) or 0)
		if spins <= 0 then
			return false
		end
		local request = remoteFunction("RequestSpin")
		local reward = remoteFunction("RequestRewardFromSpin")
		if not request or not reward then
			return false
		end
		spinBusy = true
		local ok, index = pcall(request.InvokeServer, request)
		elevate()
		if ok and type(index) == "number" then
			task.wait(5)
			pcall(reward.InvokeServer, reward)
			elevate()
			spinBusy = false
			return true
		end
		spinBusy = false
		return false
	end

	local rewardTotals = { daily = 0, quests = 0, achievements = 0, spins = 0 }
	local function stepRewards()
		local parts = {}
		if STATE.autoDaily == true then
			rewardTotals.daily = rewardTotals.daily + claimDaily()
		end
		if STATE.autoQuests == true then
			rewardTotals.quests = rewardTotals.quests + claimQuests()
		end
		if STATE.autoAchievements == true then
			rewardTotals.achievements = rewardTotals.achievements + claimAchievements()
		end
		if STATE.autoSpin == true and spinWheel() then
			rewardTotals.spins = rewardTotals.spins + 1
			noteActivity("Spun the wheel")
		end
		if rewardTotals.daily > 0 then table.insert(parts, rewardTotals.daily .. " daily") end
		if rewardTotals.quests > 0 then table.insert(parts, rewardTotals.quests .. " quests") end
		if rewardTotals.achievements > 0 then table.insert(parts, rewardTotals.achievements .. " achievements") end
		if rewardTotals.spins > 0 then table.insert(parts, rewardTotals.spins .. " spins") end
		local nextSpin = (tonumber(LocalPlayer:GetAttribute("NextSpinReceivedAt")) or 0) - os.time()
		STATE.rewardStatus = (#parts > 0 and ("Claimed " .. table.concat(parts, ", ")) or "Nothing to claim yet")
			.. (nextSpin > 0 and string.format(" · free spin in %dm", math.ceil(nextSpin / 60)) or "")
	end

	-- New in the game (Nov 2026): Bounty event, Turkey's Challenge, coin boosts,
	-- like reward, Noob servers and the matchmaking menu ---------------------------
	local GameEnv = safeRequire(Shared:FindFirstChild("Environment")) or {}
	local EventsFolder = ReplicatedStorage.Data:FindFirstChild("Events")
	local BountyEvent = EventsFolder and safeRequire(EventsFolder:FindFirstChild("BountyEvent")) or nil
	local TurkeyEvent = EventsFolder and safeRequire(EventsFolder:FindFirstChild("TurkeyEvent")) or nil
	local events = { spinBusy = false, nextTurkey = 0, nextLike = 0, nextBoost = 0, noobAsked = 0, nextServerAsk = 0, nextQueue = 0 }

	local function placeType()
		return tostring(GameEnv.placeType or "")
	end
	STATE.placeType = placeType

	-- Matchmaking matches (1v1, 2v2, 3v3, 1v1v1v1) run in their own server, marked
	-- with a MatchState attribute. Only 2-8 people are in one, so it must never
	-- count as "empty", and the hub must never queue or switch servers from it.
	local function inMatchServer()
		return workspace:GetAttribute("MatchState") ~= nil or workspace:GetAttribute("MatchActive") == true
	end
	STATE.inMatchServer = inMatchServer
	-- The match is over (someone reached the winning score) but you're still in
	-- its server until the game moves you. Queueing is fine from here.
	local function matchFinished()
		local raw = workspace:GetAttribute("MatchState")
		return type(raw) == "string" and string.find(raw, '"phase":"Ended"', 1, true) ~= nil
	end
	STATE.matchFinished = matchFinished

	-- Bounty rounds: the server tells each player their own target. Ending the
	-- point in the target's square off your hit pays 100 Bounty Coins.
	do
		local event = remote("Bounty")
		if event then
			trackConnection(event.OnClientEvent:Connect(function(target)
				STATE.bountyTarget = target
			end))
		end
	end

	local function bountyData()
		local all = dataGet("Events")
		return type(all) == "table" and type(all.Bounty) == "table" and all.Bounty or nil
	end

	local function stepBounty()
		if type(BountyEvent) ~= "table" or type(BountyEvent.Tiers) ~= "table" then
			STATE.bountyStatus = "No Bounty event right now"
			return
		end
		local now = workspace:GetServerTimeNow()
		local ends = tonumber(BountyEvent.EndTime) or 0
		if now > ends + (tonumber(BountyEvent.ClaimGrace) or 0) then
			STATE.bountyStatus = "The Bounty event is over"
			return
		end
		local bounty = bountyData()
		if not bounty then
			return
		end
		local coins = tonumber(bounty.Coins) or 0
		local tier = tonumber(bounty.Tier) or 0
		local nextTier = BountyEvent.Tiers[tier + 1]
		STATE.bountyStatus = string.format("Tier %d/%d · %d Bounty Coins%s", tier, #BountyEvent.Tiers, coins,
			nextTier and string.format(" · next: %s for %d", tostring(nextTier.Name), tonumber(nextTier.Cost) or 0) or " · every tier claimed")
		-- Milestone tiers, one per pass (the data refreshes in between).
		if STATE.autoBountyTiers == true and nextTier and coins >= (tonumber(nextTier.Cost) or math.huge) then
			local claim = remote("ClaimBountyTier")
			if claim then
				gameThread()
				pcall(claim.FireServer, claim, tier + 1)
				elevate()
				stats.bountyTiers = (stats.bountyTiers or 0) + 1
				noteActivity("Bounty tier " .. (tier + 1) .. ": " .. tostring(nextTier.Name))
				return
			end
		end
		-- Wheel: free spins first. Coins only go on the wheel once every tier is
		-- claimed (or if you say so), because the tiers are the better deal.
		local free = (tonumber(bounty.Spins) or 0) + (tonumber(bounty.PaidSpins) or 0)
		local cost = BountyEvent.Wheel and tonumber(BountyEvent.Wheel.Cost) or math.huge
		local coinSpin = now < ends and coins >= cost and (STATE.bountyCoinSpins == true or nextTier == nil)
		if STATE.autoBountySpins == true and not events.spinBusy and (free > 0 or coinSpin) then
			local spin, claim = remote("BountySpin"), remoteFunction("ClaimBountySpin")
			if spin and claim then
				events.spinBusy = true
				gameThread()
				pcall(spin.FireServer, spin)
				elevate()
				-- The wheel animation takes 5 s before the game claims the prize.
				task.wait(5.5)
				gameThread()
				local ok, inside = pcall(claim.InvokeServer, claim)
				elevate()
				events.spinBusy = false
				if ok then
					stats.bountySpins = (stats.bountySpins or 0) + 1
					noteActivity("Spun the Bounty wheel" .. (free > 0 and "" or " (" .. cost .. " coins)") .. (type(inside) == "string" and (": " .. inside) or ""))
				end
			end
		end
	end

	-- Turkey's Challenge: five days of objectives (rounds, bumps, spikes). Claims
	-- each day's reward once it's ready. Never the Robux catch-up.
	local function stepTurkey()
		if STATE.autoTurkey ~= true or os.clock() < events.nextTurkey or type(TurkeyEvent) ~= "table" then
			return
		end
		events.nextTurkey = os.clock() + 45
		local now = workspace:GetServerTimeNow()
		if now > (tonumber(TurkeyEvent.EndTime) or 0) then
			STATE.turkeyStatus = "Turkey's Challenge is over"
			return
		end
		local getState, claim = remoteFunction("TurkeyEventState"), remoteFunction("TurkeyEventClaim")
		if not getState or not claim then
			return
		end
		gameThread()
		local ok, Z_state = pcall(getState.InvokeServer, getState)
		elevate()
		if not ok or type(Z_state) ~= "table" or type(state.Days) ~= "table" then
			return
		end
		local ready, done = {}, 0
		for day, info in pairs(state.Days) do
			if type(info) == "table" then
				if info.State == "Ready" then
					table.insert(ready, tonumber(day) or day)
				elseif info.State == "Claimed" then
					done = done + 1
				end
			end
		end
		for _, day in ipairs(ready) do
			gameThread()
			local okClaim, result = pcall(claim.InvokeServer, claim, day, false)
			elevate()
			if okClaim and type(result) == "table" then
				done = done + 1
				noteActivity("Turkey's Challenge day " .. tostring(day) .. " claimed")
			end
			task.wait(1)
		end
		local today = type(TurkeyEvent.CurrentDay) == "function" and TurkeyEvent.CurrentDay(now) or nil
		STATE.turkeyStatus = string.format("%d/%d days claimed%s", done, #(TurkeyEvent.Days or {}), today and (" · today is day " .. tostring(today)) or "")
	end

	-- Small extras: the free like/group reward, 2x Coins boosts you own, and
	-- leaving a Noob server once the game says you've outgrown it.
	local function stepExtras()
		local now = os.clock()
		if STATE.autoLikeReward == true and now >= events.nextLike and dataGet("ClaimedLikeReward") == false and not arenaName() then
			events.nextLike = now + 600
			local claim = remote("ClaimLikeReward")
			if claim then
				gameThread()
				pcall(claim.FireServer, claim)
				elevate()
				noteActivity("Asked for the free gift reward")
			end
		end
		if STATE.autoBoost == true and now >= events.nextBoost and arenaName() then
			local boosts = dataGet("Boosts")
			if type(boosts) == "table" and (tonumber(boosts.Coins) or 0) > 0 and (tonumber(boosts.CoinsSeconds) or 0) <= 0 then
				events.nextBoost = now + 60
				local use = remote("UseBoost")
				if use then
					gameThread()
					pcall(use.FireServer, use)
					elevate()
					noteActivity("Turned on a 2x Coins boost")
				end
			end
		end
		if STATE.leaveNoob == true and placeType() == "noob" and not arenaName() and not inMatchServer() and now >= events.noobAsked
			and (tonumber(dataGet("Eliminations")) or 0) >= 15 then
			events.noobAsked = now + 120
			local leave = remote("LeaveNoobServer")
			if leave then
				gameThread()
				pcall(leave.FireServer, leave)
				elevate()
				noteActivity("Leaving the Noob server for a normal one")
			end
		end
	end

	-- Matchmaking menu (Server Selector). These are the same requests its
	-- buttons send, so no teleport scripts or pads are needed.
	local Matchmaking = nil
	local function matchmaking()
		if Matchmaking == nil then
			Matchmaking = safeRequire(Shared.Controllers:FindFirstChild("MatchmakingController")) or false
		end
		return Matchmaking or nil
	end
	STATE.matchmaking = matchmaking

	function STATE.askServer(name)
		local mm = matchmaking()
		if not mm or type(mm.Request) ~= "function" then
			return false, "no server menu here"
		end
		gameThread()
		local ok, result = pcall(mm.Request, mm, "Server", { name = name })
		elevate()
		if ok and type(result) == "table" then
			return result.ok == true, tostring(result.reason or result.message or "")
		end
		return ok, ok and "" or tostring(result)
	end

	local QUEUE_OPTIONS = { "Off", "1v1", "2v2", "3v3", "1v1v1v1" }
	STATE.QUEUE_OPTIONS = QUEUE_OPTIONS
	local function stepQueue()
		local mode = STATE.matchQueue
		local mm = matchmaking()
		if mode == "Off" or not table.find(QUEUE_OPTIONS, mode) or not mm or type(mm.Request) ~= "function" then
			return
		end
		if inMatchServer() and not matchFinished() then
			STATE.queueStatus = "In a match. Queues again as soon as it ends"
			return
		end
		if arenaName() or STATE.afk == true or os.clock() < events.nextQueue then
			return
		end
		local search = type(mm._state) == "table" and mm._state.search
		if type(search) == "table" and search.status then
			STATE.queueStatus = tostring(search.status) .. " · " .. tostring(search.mode or mode)
			return
		end
		events.nextQueue = os.clock() + 20
		gameThread()
		local ok, result = pcall(mm.Request, mm, "Join", { mode = mode, fill = true })
		elevate()
		if ok and type(result) == "table" and result.ok == false then
			STATE.queueStatus = "Can't queue: " .. tostring(result.reason)
			events.nextQueue = os.clock() + 120
		else
			STATE.queueStatus = "Searching for a " .. mode .. " match"
			noteActivity("Queued for " .. mode)
		end
	end

	local function stepEvents()
		pcall(stepBounty)
		elevate()
		pcall(stepTurkey)
		elevate()
		pcall(stepExtras)
		elevate()
		pcall(stepQueue)
		elevate()
	end

	-- Shop -------------------------------------------------------------------------
	local function ownsAbility(name)
		local owned = dataGet("OwnedAbilities") or {}
		return owned[name] == true
	end

	local function packComplete(packName)
		local pack = PackInfo[packName]
		if type(pack) ~= "table" or type(pack.Items) ~= "table" then
			return true
		end
		local ownedKey = pack.Kind == "Explosions" and "OwnedExplosions" or "OwnedBalls"
		local owned = dataGet(ownedKey) or {}
		for item in pairs(pack.Items) do
			if not owned[item] then
				return false
			end
		end
		return true
	end

	local shopTotals = { abilities = 0, packs = 0 }
	-- The next ability to buy: in "All abilities" mode the cheapest one you don't
	-- own yet (skipping any you said not to buy), otherwise the one you picked.
	local function nextAbilityToBuy()
		if STATE.abilityBuyMode ~= "All abilities" then
			return STATE.abilityGoal
		end
		for _, name in ipairs(ABILITY_OPTIONS) do
			if not ownsAbility(name) and not table.find(STATE.skipAbilities or {}, name) then
				return name
			end
		end
		return nil
	end
	STATE.nextAbilityToBuy = nextAbilityToBuy

	local function stepShop()
		local coins = tonumber(dataGet("Money")) or 0
		local goal = nextAbilityToBuy()
		local goalData = goal and AbilityInfo[goal]
		local goalPrice = goalData and tonumber(goalData.Price) or 0
		local saving = 0
		local parts = {}

		if STATE.autoBuyAbility == true and STATE.abilityBuyMode == "All abilities" and not goal then
			table.insert(parts, "Every ability bought" .. (#(STATE.skipAbilities or {}) > 0 and (" (skipping " .. table.concat(STATE.skipAbilities, ", ") .. ")") or ""))
		end
		if STATE.autoBuyAbility == true and goalData then
			if ownsAbility(goal) then
				table.insert(parts, goal .. " owned")
			elseif coins >= goalPrice then
				local event = remote("BuyAbility")
				if event then
					event:FireServer(goal)
					task.wait(1)
					if ownsAbility(goal) then
						shopTotals.abilities = shopTotals.abilities + 1
						coins = tonumber(dataGet("Money")) or coins
						noteActivity("Bought " .. goal)
						notify("Bought " .. goal, "Your new ability is ready")
					end
				end
			else
				saving = STATE.saveForAbility == true and goalPrice or 0
				table.insert(parts, string.format("%s: %s/%s coins", goal, shortNumber(coins), shortNumber(goalPrice)))
			end
		end

		-- Equip your main ability (the one picked in the menu), not whatever was
		-- just bought.
		local main = STATE.abilityGoal
		if STATE.autoEquipAbility == true and main and ownsAbility(main) and equippedAbility() ~= main then
			local event = remote("EquipAbility")
			if event then
				event:FireServer(main)
				noteActivity("Equipped " .. main)
			end
		end

		if STATE.autoBuyPacks == true then
			local bought, done, broke = false, 0, false
			local names = PACK_NAMES[STATE.packChoice] or {}
			for _, packName in ipairs(names) do
				local pack = PackInfo[packName]
				local price = pack and tonumber(pack.Price) or math.huge
				if packComplete(packName) then
					done = done + 1
				elseif coins - price >= saving then
					local ok, result = pcall(Net.Invoke, Net, "BuyPack", packName)
					elevate()
					if ok and result then
						shopTotals.packs = shopTotals.packs + 1
						bought = true
						coins = tonumber(dataGet("Money")) or (coins - price)
						local item = type(result) == "string" and result or nil
						STATE.lastPack = (item and (item .. " from ") or "") .. packName
						noteActivity("Opened " .. packName .. (item and (": " .. item) or ""))
					end
				else
					broke = true
				end
			end
			if done == #names and #names > 0 then
				table.insert(parts, "every pack complete")
			elseif not bought and saving > 0 then
				table.insert(parts, "packs wait until the ability is bought")
			elseif not bought and broke then
				table.insert(parts, "not enough coins for a pack")
			end
		end
		if shopTotals.packs > 0 then
			table.insert(parts, shopTotals.packs .. " packs opened" .. (STATE.lastPack and (" (last: " .. STATE.lastPack .. ")") or ""))
		end
		STATE.shopStatus = #parts > 0 and table.concat(parts, " · ") or "Nothing to buy right now"
	end

	-- Votes for your game mode once per vote.
	local votedFor = nil
	local function stepVote()
		local voting = workspace:GetAttribute("Voting")
		if STATE.autoVote ~= true or not voting then
			return
		end
		local key = tostring(voting) .. STATE.voteMode
		if votedFor == key then
			return
		end
		local event = remote("VoteTeammode")
		if event then
			event:FireServer(STATE.voteMode)
			votedFor = key
			noteActivity("Voted " .. STATE.voteMode)
		end
	end
	trackConnection(workspace:GetAttributeChangedSignal("Voting"):Connect(function()
		task.wait(0.5)
		if running() then
			pcall(stepVote)
		end
	end))

	-- Pro Servers: the lobby pad "Join Pro Servers" (1.5x coins) needs a number of
	-- wins. Once you have them, walk onto the pad between rounds and press it.
	local proServer = { lastTry = 0, tries = 0 }
	local function proPad()
		local objects = workspace:FindFirstChild("GameObjects")
		local model = objects and objects:FindFirstChild("ProServer")
		local prompt = model and model:FindFirstChildWhichIsA("ProximityPrompt", true)
		local primary = model and (model:FindFirstChild("Primary") or model.PrimaryPart)
		local needed
		local label = primary and primary:FindFirstChild("BillboardGui") and primary.BillboardGui:FindFirstChild("Wins")
		if label and label:IsA("TextLabel") then
			needed = tonumber(string.match(label.Text, "%d+"))
		end
		return prompt, primary, needed or 20
	end
	STATE.proPad = proPad

	-- Normal servers are place 98979169190595; Pro Servers are place 97790681249268
	-- (it has the same pad, so never try to join from there).
	local MAIN_PLACE, PRO_PLACE = 98979169190595, 97790681249268

	-- New lobbies have the Server Selector. Nothing automatic may teleport
	-- off one of those. The old pad press and the empty-server hop were
	-- dropping people straight back into old servers.
	function STATE.onNewServer()
		local sharedFolder = Z_ReplicatedStorage:FindFirstChild("Shared")
		local controllers = sharedFolder and sharedFolder:FindFirstChild("Controllers")
		if controllers and controllers:FindFirstChild("MatchmakingController") then
			return true
		end
		local gui = LocalPlayer:FindFirstChild("PlayerGui")
		local main = gui and gui:FindFirstChild("MainUI")
		local frames = main and main:FindFirstChild("Frames")
		return frames ~= nil and frames:FindFirstChild("ServerSelector") ~= nil
	end

	local function stepProServer()
		if inMatchServer() then
			STATE.proStatus = "In a match. Staying put"
			return
		end
		if STATE.onNewServer() then
			-- New lobbies: ask the Server Selector, the same as pressing its Pro card.
			local kind = placeType()
			if kind == "pro" then
				STATE.proStatus = "You're in a Pro Server (1.5x coins)"
				return
			elseif STATE.autoProServer ~= true then
				STATE.proStatus = "Auto Join is off"
				return
			elseif STATE.matchQueue ~= "Off" then
				STATE.proStatus = "Match Queue is on, so staying out of Pro Servers"
				return
			elseif kind ~= "main" then
				STATE.proStatus = "Pro Servers are joined from a normal server"
				return
			end
			local wins = leaderstat("Wins")
			local _, _, needed = proPad()
			if wins < needed then
				STATE.proStatus = string.format("%d/%d wins to unlock Pro Servers (1.5x coins)", wins, needed)
				return
			end
			if arenaName() or os.clock() < events.nextServerAsk then
				return
			end
			events.nextServerAsk = os.clock() + 600
			local ok, why = STATE.askServer("Pro")
			STATE.proStatus = ok and "Joining Pro Servers..." or ("Pro Servers: " .. (why ~= "" and why or "not available right now"))
			if ok then
				noteActivity("Joining Pro Servers")
			end
			return
		end
		if game.PlaceId == PRO_PLACE then
			STATE.proStatus = STATE.tryhardStatus or "You're in a Pro Server (1.5x coins)"
			return
		elseif game.PlaceId ~= MAIN_PLACE then
			STATE.proStatus = "Pro Servers can only be joined from the main lobby"
			return
		end
		local prompt, primary, needed = proPad()
		if not prompt or not primary then
			STATE.proStatus = "No Pro Server pad here (you may already be in one)"
			return
		end
		local wins = leaderstat("Wins")
		if wins < needed then
			STATE.proStatus = string.format("%d/%d wins to unlock Pro Servers (1.5x coins)", wins, needed)
			return
		end
		if STATE.autoProServer ~= true then
			STATE.proStatus = "Unlocked · turn on Auto Join to go"
			return
		end
		if arenaName() or os.clock() - proServer.lastTry < 60 or proServer.tries >= 5 then
			STATE.proStatus = proServer.tries >= 5 and "Tried 5 times, stopped (join it from the pad)" or "Unlocked · joining between rounds"
			return
		end
		local _, root = character()
		if not root then
			return
		end
		proServer.lastTry = os.clock()
		STATE.proJoinAt = os.clock()
		proServer.tries = proServer.tries + 1
		root.CFrame = CFrame.new(primary.Position + primary.CFrame.LookVector * 5 + Vector3.new(0, 3, 0))
		task.wait(0.4)
		pcall(fireproximityprompt, prompt)
		STATE.proStatus = "Joining Pro Servers..."
		noteActivity("Joining Pro Servers")
	end

	-- Dodge Shockwave ----------------------------------------------------------------
	-- Shockwave (an enemy passive) sends a short ring out from where their ball
	-- blew up: it grows to 60 studs across in 2 seconds and kills anyone it
	-- touches. The game's own tip is "Jump to avoid!", so jump just before the
	-- ring's edge reaches you.
	local shockwaves = {}
	local lastDodge = 0
	-- Is a Shockwave ring going to reach you within `within` seconds? Then hold
	-- dives and spike jumps so you're on the ground and can jump it.
	-- Any live Shockwave ring whose centre is within `range` studs of you. A
	-- dive slides up to ~30 studs and a ring grows to 30 across its radius, so
	-- diving while one is nearby can slide you straight into it (seen live: a
	-- Shockwave death 0.3s after a dive, the ring's centre too far away to
	-- count as "incoming" from where you started).
	function STATE.ringNearby(range)
		if STATE.dodgeShockwave ~= true or next(shockwaves) == nil then
			return false
		end
		local _, root = character()
		if not root then
			return false
		end
		for part in pairs(shockwaves) do
			if part.Parent and ((root.Position - part.Position) * Vector3.new(1, 0, 1)).Magnitude <= range then
				return true
			end
		end
		return false
	end

	function STATE.ringIncoming(within)
		if STATE.dodgeShockwave ~= true or next(shockwaves) == nil then
			return false
		end
		local _, root = character()
		if not root then
			return false
		end
		for part, info in pairs(shockwaves) do
			if part.Parent then
				local dist = ((root.Position - part.Position) * Vector3.new(1, 0, 1)).Magnitude
				local gap = dist - part.Size.X / 2
				if dist <= 31 and gap > -2.5 and gap / math.max(info.rate or 14.5, 1) <= within then
					return true
				end
			end
		end
		return false
	end
	trackConnection(workspace.ChildAdded:Connect(function(child)
		if child.Name == "Shockwave" and child:IsA("BasePart") then
			shockwaves[child] = { r = child.Size.X / 2, t = os.clock(), rate = 14.5 }
			stats.shockwavesSeen = (stats.shockwavesSeen or 0) + 1
		end
	end))
	STATE.shockwaves = shockwaves
	trackConnection(RunService.Heartbeat:Connect(function()
		if not running() or next(shockwaves) == nil then
			return
		end
		local _, root, hum = character()
		for part, info in pairs(shockwaves) do
			if not part.Parent then
				shockwaves[part] = nil
			elseif root and STATE.dodgeShockwave == true then
				local radius = part.Size.X / 2
				local now = os.clock()
				if now - info.t > 0.03 then
					local measured = (radius - info.r) / (now - info.t)
					if measured > 1 then
						info.rate = measured
					end
					info.r, info.t = radius, now
				end
				local dist = ((root.Position - part.Position) * Vector3.new(1, 0, 1)).Magnitude
				local gap = dist - radius
				local reaches = dist <= 31
				if reaches then
					info.inRange = true
				end
				if reaches and gap > -2.5 and gap / math.max(info.rate, 1) <= 0.35
					and hum.FloorMaterial ~= Enum.Material.Air and now - lastDodge > 0.6 then
					lastDodge = now
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
					stats.dodges = (stats.dodges or 0) + 1
					noteActivity("Jumped a Shockwave")
				end
			end
		end
	end))

	-- Loss recorder: when the ball lands in your square or you die, write down
	-- what happened (who hit it, how, what you were doing, any ability or
	-- Shockwave involved) so a lost point can be explained instead of guessed.
	STATE.losses = {}
	local statusTrail = {}
	local lastTrailStatus = nil
	local function recordLoss(entry)
		entry.at = os.date("%H:%M:%S")
		entry.clock = os.clock()
		entry.trail = table.concat(statusTrail, " > ")
		entry.lastEnemyAbility = STATE.lastEnemyAbility
		if brain.trace and #brain.trace > 0 and os.clock() - (brain.traceClock or 0) < 1.5 then
			entry.chase = table.concat(brain.trace, " | ")
		end
		table.insert(STATE.losses, 1, entry)
		while #STATE.losses > 5 do
			table.remove(STATE.losses)
		end
	end
	do
		local wasDead = true
		trackConnection(RunService.Heartbeat:Connect(function()
			if not running() then
				return
			end
			local status = STATE.playStatus
			if status ~= lastTrailStatus then
				lastTrailStatus = status
				table.insert(statusTrail, string.format("%.1f %s", os.clock() % 100, tostring(status)))
				while #statusTrail > 6 do
					table.remove(statusTrail, 1)
				end
			end
			local ball = arenaBall()
			local Z_state = ball and ball.State
			if type(Z_state) ~= "table" then
				return
			end
			if state.Dead and not wasDead then
				local _, root = character()
				local zones = ball.Zones
				local myZone = root and type(zones) == "table" and Ball.ZoneAt(zones, root.Position)
				if myZone and Ball.ZoneAt(zones, state.Origin) == myZone then
					local tags = {}
					for _, key in ipairs({ "Magnet", "Tornado", "Frozen", "Burst" }) do
						if Z_state[key] then
							table.insert(tags, key)
						end
					end
					recordLoss({
						what = "Ball landed in your square",
						hitBy = state.HitBy and state.HitBy.Name or "?",
						touchesUsed = state.HitZone == myZone and state.Hits or 0,
						distance = math.floor(((root.Position - state.Origin) * Vector3.new(1, 0, 1)).Magnitude + 0.5),
						ballEffects = #tags > 0 and table.concat(tags, ",") or nil,
					})
				end
			end
			wasDead = state.Dead == true
		end))
		local function watchCharacter(char)
			local hum = char:WaitForChild("Humanoid", 10)
			if not hum then
				return
			end
			trackConnection(hum.Died:Connect(function()
				local root = char:FindFirstChild("HumanoidRootPart")
				local ring, ringHit
				for part, info in pairs(shockwaves) do
					if part.Parent and root then
						local gap = ((root.Position - part.Position) * Vector3.new(1, 0, 1)).Magnitude - part.Size.X / 2
						if math.abs(gap) < 20 then
							ring = string.format("ring edge %.1f studs away, in range=%s", gap, tostring(info.inRange == true))
							ringHit = ringHit or math.abs(gap) < 4
						end
					end
				end
				-- Dying because the ball landed in your square is already recorded.
				local last = STATE.losses[1]
				if not ring and last and last.what == "Ball landed in your square" and os.clock() - (last.clock or 0) < 2 then
					return
				end
				-- Where the ball was: a blast just over the line can still reach you.
				-- (The game can clear your round tag the moment you die, so fall
				-- back to the ball the game last showed you.)
				local ball = arenaBall()
				if not ball and type(BallController._balls) == "table" and type(BallController._state) == "table" then
					ball = BallController._balls[BallController._state.Arena or "Main"]
				end
				local Z_state = ball and ball.State
				local blast
				if type(Z_state) == "table" and state.Tornado then
					blast = "TornadoBall shot"
				end
				if root and type(Z_state) == "table" then
					local spot = state.Dead and state.Origin or Ball.At(Z_state, workspace:GetServerTimeNow())
					local away = ((root.Position - spot) * Vector3.new(1, 0, 1)).Magnitude
					local zones = ball.Zones
					local mine = type(zones) == "table" and Ball.ZoneAt(zones, root.Position)
					local theirs = type(zones) == "table" and Ball.ZoneAt(zones, spot)
					blast = (blast and (blast .. ", ") or "") .. string.format("ball %d studs away%s", math.floor(away + 0.5),
						(mine and theirs and mine ~= theirs) and " in the next square (blast reaches 15)" or "")
				end
				recordLoss({
					-- Only blame the ring when its edge was actually on you.
					what = ringHit and "Killed by a Shockwave ring" or "You died",
					shockwave = ring,
					ball = blast,
					hitBy = type(Z_state) == "table" and state.HitBy and state.HitBy.Name or nil,
					inAir = hum.FloorMaterial == Enum.Material.Air,
					sinceDive = brain.lastDive and math.floor((os.clock() - brain.lastDive) * 10) / 10 or nil,
					height = root and math.floor(root.Position.Y) or nil,
					stateAtDeath = tostring(hum:GetState().Name),
				})
			end))
		end
		if LocalPlayer.Character then
			task.spawn(watchCharacter, LocalPlayer.Character)
		end
		trackConnection(LocalPlayer.CharacterAdded:Connect(watchCharacter))
	end

	-- Remember which abilities other players use on you (the game announces them).
	do
		local event = remote("RoundNotification")
		if event then
			trackConnection(event.OnClientEvent:Connect(function(_, text)
				if type(text) ~= "string" then
					return
				end
				local who, ability = string.match(text, "^(.-) used (.-) ability")
				if ability and who ~= LocalPlayer.DisplayName and who ~= LocalPlayer.Name then
					stats.enemyAbilities = stats.enemyAbilities or {}
					stats.enemyAbilities[ability] = (stats.enemyAbilities[ability] or 0) + 1
					STATE.lastEnemyAbility = who .. " used " .. ability
					-- Portal: that player's next 3 hits teleport the ball to a random
					-- square, so where it lands can't be predicted for a while.
					if ability == "Portal" then
						STATE.portalAt = os.clock()
					end
				end
			end))
		end
	end

	-- Field of view ----------------------------------------------------------------
	-- The game zooms the camera to 65-70 when its menus open and close, so the
	-- chosen FOV is put back every frame, right after the camera updates.
	local FOV_BIND = "ZinoosVolleyFov"
	local fovApplied = false
	local function applyFov()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		if STATE.customFov == true then
			local value = math.clamp(tonumber(STATE.fov) or 90, 30, 120)
			if math.abs(camera.FieldOfView - value) > 0.01 then
				camera.FieldOfView = value
			end
			fovApplied = true
		elseif fovApplied then
			fovApplied = false
			camera.FieldOfView = 70
		end
	end
	pcall(function()
		Z_RunService:BindToRenderStep(FOV_BIND, Enum.RenderPriority.Camera.Value + 1, applyFov)
	end)
	hubCleanup(function()
		pcall(RunService.UnbindFromRenderStep, Z_RunService, FOV_BIND)
		if fovApplied and workspace.CurrentCamera then
			workspace.CurrentCamera.FieldOfView = 70
		end
	end)

	-- Player -----------------------------------------------------------------------
	local function pulseAntiAfk()
		if not running() or STATE.antiAfk ~= true then
			return
		end
		pcall(function()
			-- Volley Bomb flags both VirtualUser and VirtualInputManager input.
			-- Real's native input is safe, but only reaches Roblox while its window
			-- is focused; never fall back to either detectable Roblox service.
			if type(isrbxactive) == "function" and isrbxactive() and type(mousemoverel) == "function" then
				mousemoverel(1, 0)
				mousemoverel(-1, 0)
				STATE.antiAfkStatus = "Active"
			else
				STATE.antiAfkStatus = "Waiting for Roblox window focus"
			end
		end)
	end
	trackConnection(LocalPlayer.Idled:Connect(pulseAntiAfk))

	-- The game has its own AFK button. Follow that click. Do not flip it back on.
	function STATE.bindGameAfkButton()
		local Z_playerGui = LocalPlayer:FindFirstChild("PlayerGui")
		local hud = Z_playerGui and Z_playerGui:FindFirstChild("HUD")
		local inner = hud and hud:FindFirstChild("HUD")
		local left = inner and inner:FindFirstChild("Left")
		local Z_buttons = left and left:FindFirstChild("Buttons")
		local button = Z_buttons and Z_buttons:FindFirstChild("AFK")
		if typeof(button) ~= "Instance" or button == STATE.afkButton then
			return
		end
		STATE.afkButton = button
		local function pressed()
			STATE.afkButtonAt = os.clock()
			STATE.afkToggleAt = os.clock()
		end
		trackConnection(button.Activated:Connect(pressed))
		trackConnection(button.MouseButton1Click:Connect(pressed))
	end

	function STATE.watchGameAfk()
		if STATE.afkWatching == true then
			return
		end
		STATE.afkWatching = true
		trackConnection(LocalPlayer:GetAttributeChangedSignal("AFK"):Connect(function()
			if STATE.afkPushed == true then
				STATE.afkPushed = false
				return
			end
			if os.clock() - (STATE.afkButtonAt or 0) > 1.5 then
				return
			end
			local gameAfk = LocalPlayer:GetAttribute("AFK") == true
			STATE.afk = gameAfk
			STATE.afkPush = false
			STATE.afkToggleAt = os.clock()
			if type(STATE.syncToggle) == "function" then
				pcall(STATE.syncToggle, "afk")
			end
			if type(STATE.saveConfig) == "function" then
				STATE.saveConfig()
			end
		end))
	end

	local function stepStayActive()
		local event = remote("ToggleAFK")
		local gameAfk = LocalPlayer:GetAttribute("AFK") == true
		if STATE.afkPush == true then
			STATE.afkPush = false
			if (STATE.afk == true) ~= gameAfk and event then
				STATE.afkToggleAt = os.clock()
				STATE.afkPushed = true
				event:FireServer()
				noteActivity(STATE.afk == true and "AFK on" or "AFK off")
			end
			return
		end
		-- Stay Active only clears AFK while the hub is meant to be playing.
		-- It never turns the game's AFK button back on.
		if STATE.afk == true then
			return
		end
		if STATE.stayActive == true and gameAfk and event and os.clock() - (STATE.afkToggleAt or 0) > 3 then
			STATE.afkToggleAt = os.clock()
			STATE.afkPushed = true
			event:FireServer()
			noteActivity("Turned the game's AFK mode off")
		end
	end

	function STATE.rejoin()
		game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
	end

	function STATE.hopPro()
		local ok, body = pcall(function()
			return game:HttpGet("https://games.roblox.com/v1/games/" .. PRO_PLACE .. "/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true")
		end)
		if not ok then
			STATE.proStatus = "Couldn't find another Pro server"
			notify("Pro Server", "Couldn't get the server list")
			return false
		end
		local okDecode, decoded = pcall(HttpService.JSONDecode, HttpService, body)
		if not okDecode or type(decoded) ~= "table" then
			STATE.proStatus = "Couldn't find another Pro server"
			notify("Pro Server", "Couldn't read the server list")
			return false
		end
		local minimum = tonumber(STATE.hopMinPlayers) or 1
		STATE.hopMinPlayers = nil
		local function collect(atLeast)
			local found = {}
			for _, server in ipairs(decoded.data or {}) do
				local playing = tonumber(server.playing) or 0
				local max = tonumber(server.maxPlayers) or 0
				if server.id ~= game.JobId and playing >= atLeast and playing < max then
					table.insert(found, server.id)
				end
			end
			return found
		end
		local options = collect(minimum)
		if #options == 0 and minimum > 1 then
			options = collect(1)
		end
		if #options == 0 then
			STATE.proStatus = "No other Pro server with room"
			notify("Pro Server", "No other Pro server with room")
			return false
		end
		local id = options[math.random(1, math.min(#options, 12))]
		local reason = STATE.hopReason or "Hopping to another Pro server"
		STATE.hopReason = nil
		STATE.proStatus = reason
		notify("Pro Server", reason)
		local moved = pcall(function()
			game:GetService("TeleportService"):TeleportToPlaceInstance(PRO_PLACE, id, LocalPlayer)
		end)
		return moved
	end

	-- Other people in this server who are actually playing, and how many of them
	-- have a lot of wins. AFK players and anyone whose wins have not loaded yet
	-- are left out.
	function STATE.lobbyTryhard()
		local strong, active, best = 0, 0, 0
		for _, Z_player in Z_Players:GetPlayers() do
			if Z_player ~= LocalPlayer and Z_player:GetAttribute("DataLoaded") == true and Z_player:GetAttribute("AFK") ~= true then
				local stats = Z_player:FindFirstChild("leaderstats")
				local winsValue = stats and stats:FindFirstChild("Wins")
				local wins = winsValue and tonumber(winsValue.Value) or 0
				active = active + 1
				if wins >= 200 then
					strong = strong + 1
				end
				if wins > best then
					best = wins
				end
			end
		end
		return strong, active, best
	end

	function STATE.watchTryhard()
		if STATE.tryhardWatching == true then
			return
		end
		STATE.tryhardWatching = true
		task.spawn(function()
			local started = os.clock()
			while running() do
				task.wait(5)
				if not running() then
					return
				end
				local looking = STATE.tryhard == true and STATE.afk ~= true and game.PlaceId == PRO_PLACE and STATE.tryhardLeaving ~= true and not STATE.onNewServer()
				if not looking then
					if STATE.tryhard ~= true then
						STATE.tryhardStatus = nil
					end
				else
					local strong, _, best = STATE.lobbyTryhard()
					local good = strong >= 2 or best >= 300
					local phrase = best > 0 and string.format("Best other player has %d wins", best) or "Wins are still loading"
					local function remember()
						if type(STATE.saveConfig) == "function" then
							STATE.saveConfig()
						end
					end
					if good then
						STATE.tryhardStatus = phrase
						if (STATE.tryhardHops or 0) ~= 0 or (STATE.tryhardHold or 0) ~= 0 or (STATE.tryhardBestTop or 0) ~= 0 then
							STATE.tryhardHops = 0
							STATE.tryhardHold = 0
							STATE.tryhardBest = 0
							STATE.tryhardBestTop = 0
							STATE.tryhardBestId = ""
							remember()
						end
					elseif arenaName() then
						STATE.tryhardSeenRound = true
						STATE.tryhardStatus = phrase .. ". Playing this round"
					elseif os.time() < (STATE.tryhardHold or 0) then
						STATE.tryhardStatus = phrase .. ". Staying for a bit"
					elseif not STATE.tryhardSeenRound and os.clock() - started < 150 then
						STATE.tryhardStatus = phrase .. ". Playing here first"
					else
						if best > (STATE.tryhardBestTop or 0) and type(game.JobId) == "string" then
							STATE.tryhardBestTop = best
							STATE.tryhardBest = strong
							STATE.tryhardBestId = game.JobId
						end
						local hops = (STATE.tryhardHops or 0) + 1
						if hops > 4 and type(STATE.tryhardBestId) == "string" and STATE.tryhardBestId ~= "" and STATE.tryhardBestId ~= game.JobId then
							STATE.tryhardHops = 0
							STATE.tryhardHold = os.time() + 600
							STATE.tryhardLeaving = true
							STATE.tryhardStatus = "Going back to the lobby with the highest wins"
							remember()
							pcall(function()
								game:GetService("TeleportService"):TeleportToPlaceInstance(PRO_PLACE, STATE.tryhardBestId, LocalPlayer)
							end)
						elseif hops > 4 then
							STATE.tryhardHops = 0
							STATE.tryhardHold = os.time() + 600
							STATE.tryhardStatus = phrase .. ". Staying for a bit"
							remember()
						else
							STATE.tryhardHops = hops
							STATE.tryhardLeaving = true
							STATE.tryhardStatus = phrase .. ". Looking for a harder lobby"
							STATE.hopMinPlayers = 6
							STATE.hopReason = "Looking for people with more wins"
							remember()
							if STATE.hopPro() ~= true then
								STATE.tryhardLeaving = false
								STATE.tryhardHops = math.max(0, hops - 1)
								remember()
							end
						end
					end
				end
			end
		end)
	end
	STATE.watchTryhard()

	function STATE.hop()
		local ok, body = pcall(function()
			return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
		end)
		if ok then
			local decoded = HttpService:JSONDecode(body)
			local options = {}
			for _, server in ipairs(decoded and decoded.data or {}) do
				if server.id ~= game.JobId and (server.playing or 0) < (server.maxPlayers or 0) then
					table.insert(options, server.id)
				end
			end
			if #options > 0 then
				game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, options[math.random(1, #options)], LocalPlayer)
				return true
			end
		end
		return false
	end

	-- The busiest server of this place that still has room (more players =
	-- rounds keep starting). Returns its id and player count, or nil.
	function STATE.fullestServer()
		local ok, body = pcall(function()
			return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true")
		end)
		if not ok then
			return nil
		end
		local okDecode, decoded = pcall(HttpService.JSONDecode, HttpService, body)
		if not okDecode then
			return nil
		end
		local best
		for _, server in ipairs(decoded and decoded.data or {}) do
			local playing, max = tonumber(server.playing) or 0, tonumber(server.maxPlayers) or 0
			if server.id ~= game.JobId and playing < max - 1 and (not best or playing > best.playing) then
				best = { id = server.id, playing = playing }
			end
		end
		return best and best.id, best and best.playing
	end

	-- Auto hop when your lobby empties (overnight): if the server stays under
	-- 4 players between rounds for 2 minutes, move to the busiest server with
	-- room. At most once every 10 minutes, and only to a server with more
	-- players than this one.
	do
		local emptySince, lastHop = nil, 0
		task.spawn(function()
			while running() do
				task.wait(15)
				if inMatchServer() then
					emptySince = nil
					STATE.hopStatus = "In a match. Staying put"
				elseif STATE.autoHopEmpty == true and STATE.afk ~= true and not arenaName() and STATE.onNewServer() then
					-- New lobbies: ask the Server Selector for another normal server.
					local count = #Z_Players:GetPlayers()
					if count < 4 and STATE.matchQueue == "Off" then
						emptySince = emptySince or os.clock()
						STATE.hopStatus = string.format("Only %d here; asking for a busier server in %ds", count, math.max(0, math.ceil(120 - (os.clock() - emptySince))))
						if os.clock() - emptySince >= 120 and os.clock() - lastHop >= 600 then
							lastHop = os.clock()
							local ok = STATE.askServer(placeType() == "pro" and "Pro" or "Main")
							if ok then
								noteActivity("Server nearly empty, moving to another one")
							end
						end
					else
						emptySince = nil
						STATE.hopStatus = count .. " players here"
					end
				elseif STATE.autoHopEmpty == true and STATE.afk ~= true and not arenaName() and not STATE.onNewServer() then
					local count = #Z_Players:GetPlayers()
					if count < 4 then
						emptySince = emptySince or os.clock()
						STATE.hopStatus = string.format("Only %d here; moving to a busier server in %ds", count, math.max(0, math.ceil(120 - (os.clock() - emptySince))))
						if os.clock() - emptySince >= 120 and os.clock() - lastHop >= 600 then
							local id, playing = STATE.fullestServer()
							if id and playing and playing > count then
								lastHop = os.clock()
								STATE.hopStatus = "Moving to a server with " .. playing .. " players"
								noteActivity("Server nearly empty, moving to one with " .. playing .. " players")
								pcall(function()
									game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, id, LocalPlayer)
								end)
							end
						end
					else
						emptySince = nil
						STATE.hopStatus = count .. " players here"
					end
				elseif arenaName() then
					emptySince = nil
				end
			end
		end)
	end

	-- Reload the hub after a server change (rejoin, hop, practice, update shutdown).
	do
		local queueTeleport = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
		local RELOAD = [==[
	if not game:IsLoaded() then game.Loaded:Wait() end
	task.wait(4)
	if getgenv().ZinoosVolleyGen ~= nil then return end
	local ok, source = pcall(function()
		return game:HttpGet("https://raw.githubusercontent.com/yszvzms6st-pixel/ZinoosHub/refs/heads/main/games/VolleyBomb.luau")
	end)
	if ok and type(source) == "string" and #source > 1000 and getgenv().ZinoosVolleyGen == nil then
		local chunk = loadstring(source, "=ZinoosHub/VolleyBomb.luau")
		if chunk then chunk() end
	end
	]==]
		STATE.autoReloadAvailable = typeof(queueTeleport) == "function"
		local queued = false
		trackConnection(LocalPlayer.OnTeleport:Connect(function(teleportState)
			if queued or not running() or STATE.autoReload ~= true or not STATE.autoReloadAvailable then
				return
			end
			if teleportState == Enum.TeleportState.Started or teleportState == Enum.TeleportState.InProgress then
				queued = pcall(queueTeleport, RELOAD)
			end
		end))
	end

	-- Controls ------------------------------------------------------------------
	function buildControls(about)
		-- ---------- 主开关 ----------
		about:Toggle("自动打击", false, function(Z_state)
			STATE.autoHit = Z_state
			noteActivity("Auto Hit " .. (Z_state and "ON" or "OFF"))
			saveConfig()
		end)
		about:Toggle("自动走位", true, function(Z_state)
			STATE.autoMove = Z_state
			saveConfig()
		end)
		about:Toggle("自动扣杀", true, function(Z_state)
			STATE.autoSpike = Z_state
			saveConfig()
		end)
		about:Toggle("自动救球", true, function(Z_state)
			STATE.autoDive = Z_state
			saveConfig()
		end)
		about:Toggle("自动发球", true, function(Z_state)
			STATE.autoServe = Z_state
			saveConfig()
		end)

		-- ---------- 落点瞄准 ----------
		about:Toggle("智能瞄准", true, function(Z_state)
			STATE.smartAim = Z_state
			saveConfig()
		end)
		about:Dropdown("瞄准目标", { "最难救", "最快", "随机玩家" }, "最难救", function(Z_state)
			STATE.aimMode = (Z_state == "最快" and "Fastest") or (Z_state == "随机玩家" and "Random player") or "Hardest to save"
			saveConfig()
		end)
		about:Toggle("追击赏金目标", true, function(Z_state)
			STATE.aimBounty = Z_state
			saveConfig()
		end)
		about:Toggle("显示落点", false, function(Z_state)
			STATE.showLanding = Z_state
			saveConfig()
		end)
		about:Toggle("显示按键提示", true, function(Z_state)
			STATE.showPresses = Z_state
			saveConfig()
		end)

		-- ---------- 拟人化 ----------
		about:Toggle("拟人化", true, function(Z_state)
			STATE.humanize = Z_state
			saveConfig()
		end)
		about:Dropdown("反应速度", { "快", "正常", "放松" }, "正常", function(Z_state)
			STATE.reaction = (Z_state == "快" and "Fast") or (Z_state == "放松" and "Relaxed") or "Normal"
			saveConfig()
		end)
		about:Toggle("原生后续击球", true, function(Z_state)
			STATE.nativeFollowups = Z_state
			saveConfig()
		end)
		about:Toggle("花式打法", true, function(Z_state)
			STATE.trickShots = Z_state
			saveConfig()
		end)

		-- ---------- 走位细节 ----------
		about:Toggle("玩家式移动", true, function(Z_state)
			STATE.playerMove = Z_state
			saveConfig()
		end)
		about:Toggle("旋转动作", true, function(Z_state)
			STATE.spinMoves = Z_state
			saveConfig()
		end)
		about:Toggle("读对手", true, function(Z_state)
			STATE.readPlayers = Z_state
			saveConfig()
		end)
		about:Toggle("职业站位", true, function(Z_state)
			STATE.proPosition = Z_state
			saveConfig()
		end)
		about:Toggle("自动表情", true, function(Z_state)
			STATE.emotes = Z_state
			saveConfig()
		end)
		about:Toggle("大厅闲逛", true, function(Z_state)
			STATE.lobbyWander = Z_state
			saveConfig()
		end)

		-- ---------- 躲避对手技能 ----------
		about:Toggle("躲避冲击波", true, function(Z_state)
			STATE.dodgeShockwave = Z_state
			saveConfig()
		end)
		about:Toggle("避开爆炸", true, function(Z_state)
			STATE.avoidBlasts = Z_state
			saveConfig()
		end)

		-- ---------- 技能 ----------
		about:Toggle("自动使用技能", true, function(Z_state)
			STATE.autoAbility = Z_state
			saveConfig()
		end)

		-- ---------- 大厅 ----------
		about:Toggle("自动投票模式", true, function(Z_state)
			STATE.autoVote = Z_state
			saveConfig()
		end)
		about:Dropdown("投票选择", { "单人", "双人", "三人" }, "单人", function(Z_state)
			STATE.voteMode = (Z_state == "双人" and "Duos") or (Z_state == "三人" and "Trios") or "Solo"
			saveConfig()
		end)
		about:Toggle("屏幕数据面板", true, function(Z_state)
			STATE.showTracker = Z_state
			saveConfig()
		end)

		-- ---------- 职业服务器 ----------
		about:Toggle("自动进职业服", true, function(Z_state)
			STATE.autoProServer = Z_state
			saveConfig()
		end)
		about:Toggle("硬核挑服", false, function(Z_state)
			STATE.tryhard = Z_state
			saveConfig()
		end)
		about:Button("跳转到职业服", function(_)
			task.spawn(STATE.hopPro)
		end)

		-- ---------- 商店 ----------
		about:Toggle("自动购买技能", true, function(Z_state)
			STATE.autoBuyAbility = Z_state
			saveConfig()
		end)
		about:Dropdown("购买范围", { "只买主技能", "买全部技能" }, "只买主技能", function(Z_state)
			STATE.abilityBuyMode = (Z_state == "买全部技能") and "All abilities" or "Just my main ability"
			saveConfig()
		end)
		about:Dropdown("主技能", ABILITY_OPTIONS, STATE.abilityGoal, function(Z_state)
			STATE.abilityGoal = Z_state
			saveConfig()
		end)
		about:Dropdown("不购买的技能", ABILITY_OPTIONS, nil, function(Z_state)
			STATE.skipAbilities = (type(Z_state) == "table") and Z_state or { Z_state }
			saveConfig()
		end)
		about:Toggle("自动装备主技能", true, function(Z_state)
			STATE.autoEquipAbility = Z_state
			saveConfig()
		end)
		about:Toggle("自动开包", true, function(Z_state)
			STATE.autoBuyPacks = Z_state
			saveConfig()
		end)
		about:Dropdown("开包选择", { "全部", "球包", "爆炸包" }, "全部", function(Z_state)
			STATE.packChoice = (Z_state == "球包" and "Ball Pack") or (Z_state == "爆炸包" and "Explosions Pack") or "Both"
			saveConfig()
		end)
		about:Toggle("优先为主技能攒钱", false, function(Z_state)
			STATE.saveForAbility = Z_state
			saveConfig()
		end)

		-- ---------- 奖励 ----------
		about:Toggle("自动每日礼物", true, function(Z_state)
			STATE.autoDaily = Z_state
			saveConfig()
		end)
		about:Toggle("自动领取任务", true, function(Z_state)
			STATE.autoQuests = Z_state
			saveConfig()
		end)
		about:Toggle("自动领取成就", true, function(Z_state)
			STATE.autoAchievements = Z_state
			saveConfig()
		end)
		about:Toggle("自动转转盘", true, function(Z_state)
			STATE.autoSpin = Z_state
			saveConfig()
		end)
		about:Toggle("自动领取赏金段位", true, function(Z_state)
			STATE.autoBountyTiers = Z_state
			saveConfig()
		end)
		about:Toggle("自动赏金转盘", true, function(Z_state)
			STATE.autoBountySpins = Z_state
			saveConfig()
		end)
		about:Toggle("赏金币转转盘", false, function(Z_state)
			STATE.bountyCoinSpins = Z_state
			saveConfig()
		end)
		about:Toggle("自动火鸡挑战", true, function(Z_state)
			STATE.autoTurkey = Z_state
			saveConfig()
		end)
		about:Toggle("自动使用双倍币", true, function(Z_state)
			STATE.autoBoost = Z_state
			saveConfig()
		end)
		about:Toggle("领取免费礼物", true, function(Z_state)
			STATE.autoLikeReward = Z_state
			saveConfig()
		end)

		-- ---------- 画面 / 性能 ----------
		about:Toggle("自定义视野", false, function(Z_state)
			STATE.customFov = Z_state
			saveConfig()
		end)
		about:Slider("视野大小", 30, 120, STATE.fov or 90, function(val)
			STATE.fov = math.floor(val)
			saveConfig()
		end)
		about:Toggle("马铃薯模式", false, function(Z_state)
			STATE.fpsBoost = Z_state
			task.defer(STATE.applyFpsBoost)
			saveConfig()
		end)

		-- ---------- AFK / 挂机 ----------
		about:Toggle("AFK 挂机", false, function(Z_state)
			STATE.afk = Z_state
			STATE.afkPush = true
			task.defer(stepStayActive)
			saveConfig()
		end)
		about:Toggle("防挂机踢出", true, function(Z_state)
			STATE.antiAfk = Z_state
			if Z_state then task.defer(pulseAntiAfk) end
			saveConfig()
		end)
		about:Toggle("AFK 黑屏省电", false, function(Z_state)
			STATE.disable3d = Z_state
			STATE.apply3d()
			saveConfig()
		end)
		about:Toggle("保持活跃", true, function(Z_state)
			STATE.stayActive = Z_state
			task.defer(stepStayActive)
			saveConfig()
		end)
		about:Toggle("换服后重载脚本", true, function(Z_state)
			STATE.autoReload = Z_state
			saveConfig()
		end)

		-- ---------- 服务器 ----------
		about:Toggle("退出新手服", true, function(Z_state)
			STATE.leaveNoob = Z_state
			saveConfig()
		end)
		about:Dropdown("比赛排队", { "关闭", "1v1", "2v2", "3v3", "1v1v1v1" }, "关闭", function(Z_state)
			STATE.matchQueue = (Z_state == "关闭") and "Off" or Z_state
			saveConfig()
		end)
		about:Toggle("离开空服务器", false, function(Z_state)
			STATE.autoHopEmpty = Z_state
			saveConfig()
		end)
		about:Button("重新加入", function()
			STATE.rejoin()
		end)
		about:Button("服务器跳转", function()
			if not STATE.hop() then
				notify("服务器跳转", "没找到其他服务器")
			end
		end)

		-- ---------- 杂项 ----------
		about:Toggle("通知提示", true, function(Z_state)
			STATE.notifications = Z_state
			saveConfig()
		end)
		about:Toggle("主播模式", false, function(Z_state)
			STATE.streamerMode = Z_state
			if STATE.applyStreamer then STATE.applyStreamer(Z_state) end
			saveConfig()
		end)
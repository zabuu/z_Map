-- Battleground objectives: the stock map's landmarks (Alterac Valley towers,
-- bunkers, graveyards and mines, Arathi Basin nodes, Warsong Gulch bases) and
-- flag positions, drawn on the atlas, the zMap minimap and the HUD.
-- Uses only native 1.12 APIs: GetNumMapLandmarks/GetMapLandmarkInfo and
-- GetNumBattlefieldFlagPositions/GetBattlefieldFlagPosition.
local M=zMap
local floor,abs,sqrt=math.floor,math.abs,math.sqrt
M.bgPOITexture="Interface\\Minimap\\POIIcons"
M.bgFlagPath="Interface\\WorldStateFrame\\"
M.bgLandmarkInterval=1
M.bgMaxLandmarks=64
M.bgMaxFlags=4
M.bgSizes={main={poi=20,flag=24},mini={poi=14,flag=18},hud={poi=16,flag=20}}

local function finite(value) return type(value)=="number" and value==value and abs(value)<10000000 end
local function onMap(x,y) return finite(x) and finite(y) and (x~=0 or y~=0) and x>=0 and x<=1 and y>=0 and y<=1 end

-- The stock map's own atlas math, so icons match the client's POIIcons sheet.
local coordCache={}
function M:BattlegroundPOICoords(index)
    local c=coordCache[index]
    if c then return c[1],c[2],c[3],c[4] end
    local x1,x2,y1,y2
    if type(WorldMap_GetPOITextureCoords)=="function" then
        local ok,a,b,cc,d=pcall(WorldMap_GetPOITextureCoords,index)
        if ok and finite(a) and finite(b) and finite(cc) and finite(d) then x1,x2,y1,y2=a,b,cc,d end
    end
    if not x1 then
        local columns=tonumber(NUM_WORLDMAP_POI_COLUMNS) or 8
        local width=tonumber(WORLDMAP_POI_TEXTURE_WIDTH) or 128
        local step=16/width;local row=floor(index/columns)
        x1=(index-row*columns)*step;x2=x1+step;y1=row*step;y2=y1+step
    end
    coordCache[index]={x1,x2,y1,y2}
    return x1,x2,y1,y2
end

function M:InBattleground()
    if type(IsInInstance)~="function" then return false end
    local ok,inside,kind=pcall(IsInInstance)
    return ok and (inside==true or inside==1) and kind=="pvp"
end

local function battleground()
    local bg=M.bg
    if not bg then bg={points={},flags={},n=0,flagCount=0,revision=0,nextLandmarks=0};M.bg=bg end
    return bg
end
function M:ClearBattleground()
    local bg=battleground()
    if bg.n>0 or bg.flagCount>0 then bg.revision=bg.revision+1 end
    bg.n=0;bg.flagCount=0;bg.zone=nil;bg.nextLandmarks=0
end
local function setPoint(list,i)
    local p=list[i]
    if not p then p={};list[i]=p end
    return p
end
-- Called by SamplePlayer once the hidden stock map is on the player's zone.
function M:SampleBattleground(selected)
    local bg=battleground()
    if not selected or not self:InBattleground() then
        if bg.n>0 or bg.flagCount>0 or bg.zone then self:ClearBattleground() end
        return
    end
    -- Landmarks and flags describe the selected stock map. Skip a read while
    -- another addon or the stock map has it on a different zone.
    local file=GetMapInfo and GetMapInfo()
    if not file or self.byFile[string.lower(file)]~=selected then return end
    -- The stock map asks the server for fresh flag/team positions every frame
    -- while it is open; zMap asks at its own sampling rate.
    if type(RequestBattlefieldPositions)=="function" then pcall(RequestBattlefieldPositions) end
    local changed=false
    local now=GetTime and GetTime() or 0
    if bg.dirty or bg.zone~=selected or now>=bg.nextLandmarks then
        bg.dirty=false;bg.nextLandmarks=now+self.bgLandmarkInterval
        if bg.zone~=selected then bg.zone=selected;changed=true end
        local count=type(GetNumMapLandmarks)=="function" and GetNumMapLandmarks() or 0
        local used=0
        for i=1,math.min(tonumber(count) or 0,self.bgMaxLandmarks) do
            local name,description,texture,x,y=GetMapLandmarkInfo(i)
            texture=tonumber(texture)
            if texture and texture>=0 and onMap(x,y) then
                used=used+1;local p=setPoint(bg.points,used)
                x,y=self:ZonePoint(selected,x,y)
                if p.x~=x or p.y~=y or p.texture~=texture or p.name~=name or p.description~=description or p.space~=selected.space then
                    p.x=x;p.y=y;p.space=selected.space;p.texture=texture;p.name=name;p.description=description;changed=true
                end
            end
        end
        if used~=bg.n then bg.n=used;changed=true end
    end
    local count=type(GetNumBattlefieldFlagPositions)=="function" and GetNumBattlefieldFlagPositions() or 0
    local used=0
    for i=1,math.min(tonumber(count) or 0,self.bgMaxFlags) do
        local x,y,token=GetBattlefieldFlagPosition(i)
        if type(token)=="string" and token~="" and onMap(x,y) then
            used=used+1;local p=setPoint(bg.flags,used)
            x,y=self:ZonePoint(selected,x,y)
            if p.x~=x or p.y~=y or p.token~=token or p.space~=selected.space then
                p.x=x;p.y=y;p.space=selected.space;p.token=token;changed=true
            end
        end
    end
    if used~=bg.flagCount then bg.flagCount=used;changed=true end
    if changed then bg.revision=bg.revision+1 end
end

local function flagTitle(token)
    local title=string.gsub(token,"(%l)(%u)","%1 %2")
    return title
end
-- A carried flag sits on its carrier. Name a nearby group member or the player.
function M:BattlegroundFlagCarrier(flag)
    local best,bestDistance=nil,64
    local p=self.player
    if p and p.space==flag.space then
        local d=(p.x-flag.x)^2+(p.y-flag.y)^2
        if d<bestDistance then best=UnitName and UnitName("player");bestDistance=d end
    end
    for _,member in ipairs(self.group or {}) do
        if member.space==flag.space then
            local d=(member.x-flag.x)^2+(member.y-flag.y)^2
            if d<bestDistance then best=member.name;bestDistance=d end
        end
    end
    return best
end
function M:ShowBattlegroundTooltip(marker)
    local entry=marker.bgEntry;if not entry then return end
    GameTooltip:SetOwner(marker,"ANCHOR_RIGHT")
    if marker.bgKind=="flag" then
        GameTooltip:SetText(flagTitle(entry.token),1,.82,0)
        local carrier=M:BattlegroundFlagCarrier(entry)
        if carrier then GameTooltip:AddLine("Carried by "..carrier,.9,.94,.98) end
    else
        GameTooltip:SetText(entry.name or "",1,.82,0)
        if entry.description and entry.description~="" then GameTooltip:AddLine(entry.description,.9,.94,.98) end
    end
    GameTooltip:Show()
end
local function invoke(frame,handler)
    if not handler then return end
    local previous=this;this=frame
    local ok,err=pcall(handler);this=previous
    if not ok then error(err) end
end
function M:MakeBattlegroundMarker(kind)
    local ctx=self
    local marker=CreateFrame("Frame",nil,self.layers.markers)
    marker.bgKind=kind
    marker:SetFrameLevel(self.layers.markers:GetFrameLevel()+(kind=="flag" and 2 or 1))
    local texture=marker:CreateTexture(nil,"OVERLAY")
    texture:SetAllPoints(marker);marker.texture=texture
    if kind=="poi" then texture:SetTexture(M.bgPOITexture) end
    if self.hud then marker:EnableMouse(false);marker.hudBaseAlpha=.95;marker:Hide();return marker end
    marker:EnableMouse(true);marker:EnableMouseWheel(true)
    -- Clicks, drags and the wheel belong to the map underneath.
    for _,event in ipairs({"OnMouseDown","OnMouseUp","OnMouseWheel"}) do
        local handler=event
        marker:SetScript(handler,function() invoke(ctx.viewport,ctx.viewport:GetScript(handler)) end)
    end
    marker:SetScript("OnEnter",function() ctx.bgHovered=marker;M:ShowBattlegroundTooltip(marker) end)
    marker:SetScript("OnLeave",function() if ctx.bgHovered==marker then ctx.bgHovered=nil;GameTooltip:Hide() end end)
    marker:SetScript("OnHide",function() if ctx.bgHovered==marker then ctx.bgHovered=nil;GameTooltip:Hide() end end)
    marker:Hide()
    return marker
end
function M:HideBattleground()
    for _,list in ipairs({rawget(self,"bgPOIMarkers") or {},rawget(self,"bgFlagMarkers") or {}}) do
        for _,marker in ipairs(list) do if marker:IsShown() then marker:Hide() end end
    end
    self.bgShown=false
end
local function place(ctx,markers,kind,list,count,size,revision)
    for i=1,count do
        local entry=list[i];local marker=markers[i]
        if not marker then marker=ctx:MakeBattlegroundMarker(kind);markers[i]=marker end
        if marker:GetWidth()~=size then marker:SetWidth(size);marker:SetHeight(size) end
        if marker.bgRevision~=revision or marker.bgEntry~=entry then
            marker.bgEntry=entry;marker.bgRevision=revision
            if kind=="poi" then
                if marker.bgTexture~=entry.texture then
                    marker.texture:SetTexCoord(M:BattlegroundPOICoords(entry.texture));marker.bgTexture=entry.texture
                end
            elseif marker.bgTexture~=entry.token then
                marker.texture:SetTexture(M.bgFlagPath..entry.token);marker.bgTexture=entry.token
            end
            if rawget(ctx,"bgHovered")==marker then M:ShowBattlegroundTooltip(marker) end
        end
        ctx:PlaceMarker(marker,entry.x,entry.y,entry.space)
    end
    for i=count+1,table.getn(markers) do if markers[i]:IsShown() then markers[i]:Hide() end end
end
-- Shared by the atlas (self==zMap), the minimap context and the HUD context.
function M:RenderBattleground()
    local bg=M.bg
    if not self.layers or not self.layers.markers then return end
    if not bg or bg.n==0 and bg.flagCount==0 then
        if rawget(self,"bgShown") then self:HideBattleground() end
        return
    end
    local sizes=self.hud and M.bgSizes.hud or self~=M and M.bgSizes.mini or M.bgSizes.main
    local pois=rawget(self,"bgPOIMarkers");if not pois then pois={};self.bgPOIMarkers=pois end
    local flags=rawget(self,"bgFlagMarkers");if not flags then flags={};self.bgFlagMarkers=flags end
    place(self,pois,"poi",bg.points,bg.n,sizes.poi,bg.revision)
    place(self,flags,"flag",bg.flags,bg.flagCount,sizes.flag,bg.revision)
    self.bgShown=true
end
-- In battlegrounds the game's own minimap stays visible by default, so its
-- tracking blips (Track Humanoids, party/raid dots) are never covered by the
-- atlas minimap. Objectives and flags are drawn on a transparent layer above it.
function M:UseNativeBattlegroundMinimap()
    return zMapDB.bgNativeMinimap~=false and self:InBattleground()
end
function M:CreateBattlegroundOverlay()
    local frame=CreateFrame("Frame",nil,Minimap);frame:SetAllPoints(Minimap)
    frame:SetFrameLevel(Minimap:GetFrameLevel()+2)
    local ctx=setmetatable({frame=frame,viewport=Minimap,view={x=0,y=0,width=140,height=140,scale=1,space="world"},
        layers={markers=frame},bgOverlay=true,smoothFollow=false},{__index=M})
    frame:Hide();self.bgOverlay=ctx;return ctx
end
function M:HideBattlegroundOverlay()
    local ctx=self.bgOverlay
    if ctx and ctx.frame:IsShown() then ctx:HideBattleground();ctx.frame:Hide() end
end
function M:NativeMinimapSpan()
    local extra=zMapDB.minimapExtraZoom;zMapDB.minimapExtraZoom=0
    local span=self:MinimapSpan();zMapDB.minimapExtraZoom=extra
    return span
end
function M:UpdateBattlegroundOverlay(sample,pose)
    local bg=M.bg
    if not Minimap or not Minimap:IsShown() or Minimap.IsVisible and not Minimap:IsVisible() or
        not self:InBattleground() or self.miniContext and self.miniContext.frame:IsShown() then
        self:HideBattlegroundOverlay();return
    end
    local large=self.frame and self.frame:IsShown()
    if sample and not large then self:SamplePlayer() end
    local p=pose or self.player
    if not p or not bg or bg.n==0 and bg.flagCount==0 then self:HideBattlegroundOverlay();return end
    local ctx=self.bgOverlay or self:CreateBattlegroundOverlay();local v=ctx.view
    local w,h=Minimap:GetWidth(),Minimap:GetHeight()
    if w<30 or h<30 then self:HideBattlegroundOverlay();return end
    v.x=p.x;v.y=p.y;v.space=p.space;v.width=w;v.height=h;v.scale=math.min(w,h)/self:NativeMinimapSpan()
    ctx.player=p;ctx.group=self.group
    if not ctx.frame:IsShown() then ctx.frame:Show() end
    ctx:RenderBattleground()
    -- The minimap is round: hide icons past its rim instead of a square edge.
    local radius=math.min(w,h)/2-5
    for _,list in ipairs({rawget(ctx,"bgPOIMarkers") or {},rawget(ctx,"bgFlagMarkers") or {}}) do
        for _,marker in ipairs(list) do
            if marker:IsShown() and marker.zMapPointX then
                local dx,dy=marker.zMapPointX-w/2,marker.zMapPointY-h/2
                if dx*dx+dy*dy>radius*radius then marker:Hide() end
            end
        end
    end
end
function M:SetNativeBattlegroundMinimap(enabled)
    zMapDB.bgNativeMinimap=enabled and true or false;self.miniRenderKey=nil
    self:Print("Battleground minimap: "..(enabled and "game minimap with zMap objectives on top (tracking stays visible)" or "zMap minimap")..".")
end
function M:InitializeBattleground()
    battleground()
    if zMapDB.bgNativeMinimap==nil then zMapDB.bgNativeMinimap=true end
    local events=CreateFrame("Frame");self.bgEvents=events
    events:RegisterEvent("UPDATE_WORLD_STATES");events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:SetScript("OnEvent",function()
        -- Tower/node captures change landmark icons: reread on the next sample.
        if event=="UPDATE_WORLD_STATES" then battleground().dirty=true
        else self:ClearBattleground() end
    end)
end

-- Corpse marker: shows where the player's body lies while dead or a ghost.
local M=zMap
local abs,sqrt,floor=math.abs,math.sqrt,math.floor
M.corpseTexture="Interface\\AddOns\\z_Map\\Media\\Corpse"
local function finite(value) return type(value)=="number" and value==value and abs(value)<10000000 end

function M:CorpseKey()
    local name=UnitName and UnitName("player")
    if not name or name=="" then return end
    return name.."-"..(GetRealmName and GetRealmName() or "")
end
-- "dead": lying at the body, which is exactly where the player stands.
-- "ghost": released; the body stays behind.
function M:PlayerDeathState()
    if UnitIsGhost and UnitIsGhost("player") then return "ghost" end
    if UnitIsDead and UnitIsDead("player") then return "dead" end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return "ghost" end
end
function M:ClearCorpse()
    self.corpse=nil
    local key=self:CorpseKey()
    if key and zMapDB and zMapDB.corpses then zMapDB.corpses[key]=nil end
end
function M:StoreCorpse(x,y,space,source)
    local c=self.corpse or {};self.corpse=c
    c.x=x;c.y=y;c.space=space;c.source=source
    local key=self:CorpseKey()
    if key then
        local saved=zMapDB.corpses[key] or {};zMapDB.corpses[key]=saved
        saved.x=x;saved.y=y;saved.space=space;saved.at=time and time() or 0
    end
end
function M:SampleCorpse(selected)
    local state=self:PlayerDeathState()
    if not state then
        if self.corpse or zMapDB.corpses[self:CorpseKey() or ""] then self:ClearCorpse() end
        return
    end
    local p=self.player
    if state=="dead" and p then self:StoreCorpse(p.x,p.y,p.space,"body");return end
    -- The client reports the corpse on the selected map. It returns 0,0 when the
    -- corpse is on another map, e.g. after a graveyard in the neighbouring zone.
    if selected and type(GetCorpseMapPosition)=="function" then
        local ok,x,y=pcall(GetCorpseMapPosition)
        if ok and finite(x) and finite(y) and (x~=0 or y~=0) and x>=0 and x<=1 and y>=0 and y<=1 then
            x,y=self:ZonePoint(selected,x,y)
            local c=self.corpse
            if not c or c.x~=x or c.y~=y or c.space~=selected.space then self:StoreCorpse(x,y,selected.space,"client") end
            return
        end
    end
    if not self.corpse then
        local saved=zMapDB.corpses[self:CorpseKey() or ""]
        if saved then self.corpse={x=saved.x,y=saved.y,space=saved.space,source="saved"} end
    end
end
function M:CorpseDistance()
    local c,p=self.corpse,self.player
    if not c or not p or c.space~=p.space then return end
    local dx,dy=c.x-p.x,c.y-p.y
    return sqrt(dx*dx+dy*dy)
end
function M:ShowCorpseTooltip(marker)
    GameTooltip:SetOwner(marker,"ANCHOR_RIGHT")
    GameTooltip:SetText("Your corpse",.9,.94,.98)
    local distance=self:CorpseDistance()
    if distance then GameTooltip:AddLine(floor(distance+.5).." yards away",.7,.76,.82) end
    GameTooltip:Show()
end
function M:MakeCorpseMarker(size,interactive)
    local marker=CreateFrame("Frame",nil,self.layers.markers)
    marker:SetWidth(size);marker:SetHeight(size)
    local texture=marker:CreateTexture(nil,"OVERLAY")
    texture:SetAllPoints(marker);texture:SetTexture(M.corpseTexture);marker.texture=texture
    if interactive then
        marker:EnableMouse(true);marker:EnableMouseWheel(true)
        marker:SetScript("OnEnter",function() M:ShowCorpseTooltip(marker) end)
        marker:SetScript("OnLeave",function() GameTooltip:Hide() end)
        -- Hovering the marker must not block panning and zooming.
        for _,event in ipairs({"OnMouseDown","OnMouseUp","OnMouseWheel"}) do
            local handler=event
            marker:SetScript(handler,function()
                local action=self.viewport:GetScript(handler)
                if action then action() end
            end)
        end
    end
    marker:Hide()
    return marker
end
function M:RenderCorpse()
    local c=self.corpse
    if not c then if self.corpseMarker and self.corpseMarker:IsShown() then self.corpseMarker:Hide() end;return end
    self.corpseMarker=self.corpseMarker or self:MakeCorpseMarker(20,true)
    self:PlaceMarker(self.corpseMarker,c.x,c.y,c.space)
end
-- Minimap: like the stock corpse arrow, a distant corpse stays pinned to the rim.
function M:PlaceMinimapCorpse(ctx)
    local c=self.corpse;local marker=ctx.corpseMarker
    if not c or c.space~=ctx.view.space then if marker and marker:IsShown() then marker:Hide() end;return end
    if not marker then marker=ctx:MakeCorpseMarker(16);ctx.corpseMarker=marker end
    local v=ctx.view;local sx,sy=ctx:ToScreen(c.x,c.y)
    local cx,cy=v.width/2,v.height/2;local dx,dy=sx-cx,sy-cy
    local radius=math.min(v.width,v.height)/2-7;local distance=sqrt(dx*dx+dy*dy)
    local edge=distance>radius
    if edge then sx=cx+dx*radius/distance;sy=cy+dy*radius/distance end
    local alpha=edge and .75 or 1
    if marker:GetAlpha()~=alpha then marker:SetAlpha(alpha) end
    if marker.zMapPointX~=sx or marker.zMapPointY~=sy then
        marker:ClearAllPoints();marker:SetPoint("CENTER",ctx.viewport,"TOPLEFT",sx,-sy)
        marker.zMapPointX=sx;marker.zMapPointY=sy
    end
    if not marker:IsShown() then marker:Show() end
end
function M:RenderHUDCorpse(ctx)
    local c=self.corpse;local dot=ctx.corpseDot
    if not c or c.space~=ctx.view.space then if dot and dot:IsShown() then dot:Hide() end;return end
    local sx,sy=ctx:ToScreen(c.x,c.y);local alpha=ctx:HUDVisibility(sx,sy)
    if alpha<.03 then if dot and dot:IsShown() then dot:Hide() end;return end
    if not dot then
        dot=ctx.layers.markers:CreateTexture(nil,"OVERLAY");ctx.corpseDot=dot
        dot:SetTexture(M.corpseTexture);dot:SetWidth(16);dot:SetHeight(16)
    end
    if dot.hudX~=sx or dot.hudY~=sy then
        dot:ClearAllPoints();dot:SetPoint("CENTER",ctx.viewport,"TOPLEFT",sx,-sy);dot.hudX=sx;dot.hudY=sy
    end
    if dot:GetAlpha()~=alpha then dot:SetAlpha(alpha) end
    if not dot:IsShown() then dot:Show() end
end
function M:FindCorpse()
    if not self.ready then return end
    self:BuildUI()
    if not self.frame:IsShown() then self.frame:Show() end
    local c=self.corpse
    if not c then self:Print(self:PlayerDeathState() and "The client has not reported your corpse's location yet." or "You are alive.");return end
    zMapDB.follow=false;self.animation=nil
    self.view.space=c.space;self.view.x=c.x;self.view.y=c.y
    local zone=self:ZoneAt(c.x,c.y)
    if zone then self.focus=zone end
    self.view.scale=math.max(self.view.scale,.25);self:Constrain();self.dirty=true
end
function M:InitializeCorpse()
    if type(zMapDB.corpses)~="table" then zMapDB.corpses={} end
    local events=CreateFrame("Frame");self.corpseEvents=events
    events:RegisterEvent("PLAYER_DEAD");events:RegisterEvent("PLAYER_ALIVE");events:RegisterEvent("PLAYER_UNGHOST")
    events:SetScript("OnEvent",function()
        if event=="PLAYER_DEAD" then
            -- Record the body now: the map and minimap may both be closed.
            self:ClearCorpse();self:SamplePlayer(true)
        elseif not self:PlayerDeathState() then
            self:ClearCorpse()
            if self.corpseMarker then self.corpseMarker:Hide() end
            local ctx=self.miniContext
            if ctx and ctx.corpseMarker then ctx.corpseMarker:Hide() end
            ctx=self.hudContext
            if ctx and ctx.corpseDot then ctx.corpseDot:Hide() end
        end
    end)
end

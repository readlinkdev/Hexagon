local UI = {}
local UIS = game:GetService('UserInputService')
local Players = game:GetService('Players')
local function new(c,p,t) local o=Instance.new(c); for k,v in pairs(t or {}) do o[k]=v end; o.Parent=p; return o end
local function round(o,r) new('UICorner',o,{CornerRadius=UDim.new(0,r or 7)}) end
local function emit(f,...) if f then task.spawn(f,...) end end
function UI:CreateWindow(o)
 o=o or {}; local T=o.Theme or {}; local bg=T.Background or Color3.fromRGB(18,19,23); local surface=T.Surface or Color3.fromRGB(29,30,36); local accent=T.Accent or Color3.fromRGB(139,115,255); local fg=T.Text or Color3.fromRGB(240,240,245); local muted=T.Muted or Color3.fromRGB(150,153,165)
 local player=Players.LocalPlayer
 while not player do task.wait(); player=Players.LocalPlayer end
 local gui=new('ScreenGui',player:WaitForChild('PlayerGui'),{Name=o.Title or 'CleanUI',ResetOnSpawn=false,IgnoreGuiInset=true}); local connections={}; local W={Gui=gui,Flags={}}
 local function connect(s,f) local c=s:Connect(f); table.insert(connections,c); return c end
 local function frame(p,t) return new('Frame',p,t) end
 local function text(p,s,t) t=t or {}; t.Text=s; t.Font=Enum.Font.GothamMedium; t.TextSize=t.TextSize or 13; t.TextColor3=t.TextColor3 or fg; t.BackgroundTransparency=1; t.TextXAlignment=t.TextXAlignment or Enum.TextXAlignment.Left; return new('TextLabel',p,t) end
 local function button(p,s,t,f) t=t or {}; t.Text=s;t.Font=Enum.Font.GothamMedium;t.TextSize=t.TextSize or 13;t.TextColor3=fg;t.BackgroundColor3=t.BackgroundColor3 or surface;t.AutoButtonColor=true;t.BorderSizePixel=0;local b=new('TextButton',p,t);round(b);connect(b.Activated,f);return b end
 local main=frame(gui,{Size=o.Size or UDim2.fromOffset(570,420),Position=UDim2.new(.5,-285,.5,-210),BackgroundColor3=bg,BorderSizePixel=0,ClipsDescendants=true});round(main,12)
 local head=frame(main,{Size=UDim2.new(1,0,0,48),BackgroundTransparency=1,Active=true});text(head,o.Title or 'Clean UI',{Position=UDim2.fromOffset(16,0),Size=UDim2.new(1,-100,1,0),TextSize=17})
 local body=frame(main,{Position=UDim2.fromOffset(0,48),Size=UDim2.new(1,0,1,-48),BackgroundTransparency=1})
 local side=new('ScrollingFrame',body,{Size=UDim2.new(0,135,1,-12),Position=UDim2.fromOffset(8,4),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()});new('UIListLayout',side,{Padding=UDim.new(0,5)})
 local pages=frame(body,{Position=UDim2.fromOffset(153,4),Size=UDim2.new(1,-165,1,-16),BackgroundTransparency=1})
 local resize=button(main,'◢',{Position=UDim2.new(1,-23,1,-23),Size=UDim2.fromOffset(22,22),BackgroundColor3=bg},function() end)
 local minimized=false;local saved=main.Size;local mini;mini=button(head,'−',{Position=UDim2.new(1,-42,0,10),Size=UDim2.fromOffset(30,28)},function() minimized=not minimized;if minimized then saved=main.Size;main.Size=UDim2.new(saved.X.Scale,saved.X.Offset,0,48) else main.Size=saved end;body.Visible=not minimized;resize.Visible=not minimized;mini.Text=minimized and '+' or '−' end)
 local function drag(target,fn) local start,initial,kind;connect(target.InputBegan,function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then start=i.Position;initial=fn();kind=i end end);connect(UIS.InputChanged,function(i) if start and (i==kind or (kind.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then fn(i.Position-start,initial) end end);connect(UIS.InputEnded,function(i) if i==kind then start=nil end end) end
 drag(head,function(d,s) if not d then return main.Position end;main.Position=UDim2.new(s.X.Scale,s.X.Offset+d.X,s.Y.Scale,s.Y.Offset+d.Y) end)
 drag(resize,function(d,s) if not d then return main.AbsoluteSize end;main.Size=UDim2.fromOffset(math.clamp(s.X+d.X,330,1000),math.clamp(s.Y+d.Y,220,850)) end)
 function W:Destroy() for _,c in ipairs(connections) do c:Disconnect() end;gui:Destroy() end
 connect(UIS.InputBegan,function(i,g) if not g and i.KeyCode==(o.ToggleKey or Enum.KeyCode.RightShift) then gui.Enabled=not gui.Enabled end end)
 local tabs={}
 local direct
 local function makeTab(name, standalone)
 if type(name)=='table' then name=name.Name end;local tab={};local page=new('ScrollingFrame',pages,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Visible=false});new('UIListLayout',page,{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder})
 if standalone then
 side.Visible=false;pages.Position=UDim2.fromOffset(12,4);pages.Size=UDim2.new(1,-24,1,-16);page.Visible=true
 else
 local b;local function selectTab() for _,v in ipairs(tabs) do v.page.Visible=false;v.b.BackgroundColor3=surface end;page.Visible=true;b.BackgroundColor3=accent end;b=button(side,name,{Size=UDim2.new(1,-4,0,34)},selectTab);table.insert(tabs,{page=page,b=b});if #tabs==1 then selectTab() end
 end
 local function row(h) local r=frame(page,{Size=UDim2.new(1,-7,0,h),BackgroundColor3=surface,BorderSizePixel=0});round(r);return r end
 local function label(r,s) return text(r,s,{Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-20,0,30)}) end
 local function control(c,default,render) local a={Value=default};function a:Set(v,silent) self.Value=v;if c.Flag then W.Flags[c.Flag]=v end;render(v);if not silent then emit(c.Callback,v) end end;function a:Get() return self.Value end;a:Set(default,true);return a end
 function tab:CreateSection(s) return self:CreateLabel(type(s)=='table' and s.Name or s) end
 function tab:CreateLabel(s) local r=row(30);local l=label(r,type(s)=='table' and s.Text or s);return {Set=function(_,v) l.Text=v end} end
 function tab:CreateParagraph(c) local r=row(75);label(r,c.Title or c.Name or '');text(r,c.Content or '',{Position=UDim2.fromOffset(10,29),Size=UDim2.new(1,-20,0,42),TextWrapped=true,TextColor3=muted,TextYAlignment=Enum.TextYAlignment.Top}) end
 function tab:CreateDivider() local r=row(2);r.BackgroundColor3=muted end
 function tab:CreateButton(c) local r=row(36);return button(r,c.Name,{Size=UDim2.fromScale(1,1)},function() emit(c.Callback) end) end
 function tab:CreateToggle(c) local r=row(42);label(r,c.Name);local a;local b=button(r,'',{Position=UDim2.new(1,-64,0,8),Size=UDim2.fromOffset(54,26)},function() a:Set(not a.Value) end);a=control(c,c.Default==true,function(v) b.Text=v and 'ON' or 'OFF';b.BackgroundColor3=v and accent or bg end);return a end
 function tab:CreateSlider(c) local lo,hi,step=c.Min or 0,c.Max or 100,c.Step or 1;assert(hi>lo and step>0);local r=row(62);local l=label(r,c.Name);local track=frame(r,{Position=UDim2.fromOffset(10,42),Size=UDim2.new(1,-20,0,8),BackgroundColor3=bg,Active=true});round(track);local fill=frame(track,{BackgroundColor3=accent,BorderSizePixel=0});round(fill);local a=control(c,math.clamp(c.Default or lo,lo,hi),function(v) fill.Size=UDim2.new(math.clamp((v-lo)/(hi-lo),0,1),0,1,0);l.Text=c.Name..'   '..tostring(v) end);local active;local function update(i) local p=math.clamp((i.Position.X-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1);a:Set(math.clamp(lo+math.round(p*(hi-lo)/step)*step,lo,hi)) end;connect(track.InputBegan,function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then active=i;update(i) end end);connect(UIS.InputChanged,function(i) if active and (i==active or (active.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then update(i) end end);connect(UIS.InputEnded,function(i) if i==active then active=nil end end);return a end
 function tab:CreateInput(c) local r=row(66);label(r,c.Name);local b=new('TextBox',r,{Position=UDim2.fromOffset(10,30),Size=UDim2.new(1,-20,0,28),BackgroundColor3=bg,TextColor3=fg,Font=Enum.Font.Gotham,TextSize=13,ClearTextOnFocus=false,PlaceholderText=c.Placeholder or ''});round(b);local a=control(c,c.Default or '',function(v) b.Text=tostring(v) end);connect(b.FocusLost,function() a:Set(b.Text) end);return a end
 function tab:CreateDropdown(c) local r=row(62);label(r,c.Name);local options=c.Options or {};local opened=false;local a;local list=frame(r,{Position=UDim2.fromOffset(10,62),Size=UDim2.new(1,-20,0,#options*30),BackgroundTransparency=1,Visible=false});new('UIListLayout',list,{Padding=UDim.new(0,2)});local function open(v) opened=v;list.Visible=v;r.Size=UDim2.new(1,-7,0,62+(v and #options*30 or 0)) end;local b=button(r,'',{Position=UDim2.fromOffset(10,30),Size=UDim2.new(1,-20,0,26),BackgroundColor3=bg},function() open(not opened) end);a=control(c,c.Default or (c.Multi and {} or options[1]),function(v) b.Text=(type(v)=='table' and table.concat(v,', ') or tostring(v or 'Select'))..'  ▾' end);for _,v in ipairs(options) do button(list,tostring(v),{Size=UDim2.new(1,0,0,28),BackgroundColor3=bg},function() if c.Multi then local values=table.clone(a.Value);local i=table.find(values,v);if i then table.remove(values,i) else table.insert(values,v) end;a:Set(values) else a:Set(v);open(false) end end) end;return a end
 function tab:CreateColorPicker(c) local r=row(66);label(r,c.Name);local sw=frame(r,{Position=UDim2.new(1,-36,0,5),Size=UDim2.fromOffset(26,22)});round(sw);local b=new('TextBox',r,{Position=UDim2.fromOffset(10,30),Size=UDim2.new(1,-20,0,28),BackgroundColor3=bg,TextColor3=fg,Font=Enum.Font.Gotham,TextSize=13,ClearTextOnFocus=false});round(b);local a=control(c,c.Default or accent,function(v) sw.BackgroundColor3=v;b.Text='#'..v:ToHex() end);connect(b.FocusLost,function() local ok,v=pcall(Color3.fromHex,b.Text);if ok then a:Set(v) else a:Set(a.Value,true) end end);return a end
 function tab:CreateKeybind(c) local r=row(42);label(r,c.Name);local waiting=false;local a;local b; b=button(r,'',{Position=UDim2.new(1,-100,0,7),Size=UDim2.fromOffset(90,28),BackgroundColor3=bg},function() waiting=true;b.Text='Press key' end);a=control(c,c.Default or Enum.KeyCode.F,function(v) b.Text=v.Name end);connect(UIS.InputBegan,function(i,g) if waiting and i.KeyCode~=Enum.KeyCode.Unknown then waiting=false;a:Set(i.KeyCode) elseif not g and i.KeyCode==a.Value then emit(c.OnPressed) end end);return a end
 return tab end
 function W:CreateTab(name)
 assert(not direct, 'Cannot mix direct controls and tabs in the same window')
 return makeTab(name,false)
 end
 for _,method in ipairs({'CreateSection','CreateLabel','CreateParagraph','CreateDivider','CreateButton','CreateToggle','CreateSlider','CreateInput','CreateDropdown','CreateColorPicker','CreateKeybind'}) do
 W[method]=function(self,...)
 assert(#tabs==0,'Use tab controls in a tabbed window')
 if not direct then direct=makeTab(nil,true) end
 return direct[method](direct,...)
 end
 end
 function W:Notify(c) local n=frame(gui,{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-20,1,-20),Size=UDim2.fromOffset(290,80),BackgroundColor3=surface});round(n);text(n,c.Title or 'Notification',{Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-24,0,20)});text(n,c.Content or '',{Position=UDim2.fromOffset(12,30),Size=UDim2.new(1,-24,0,42),TextWrapped=true,TextColor3=muted});task.delay(c.Duration or 4,function() n:Destroy() end) end
 UI._window=W;return W
end
function UI:Notify(c) if self._window then self._window:Notify(c) end end
return UI

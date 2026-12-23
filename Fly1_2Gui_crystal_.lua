local an,av,aH,ab,w=game:GetService("Players"),game:GetService("RunService"),game:GetService("TweenService"),game:GetService("UserInputService"),game:GetService("Lighting")
local n=an.LocalPlayer
local bl=n:WaitForChild("PlayerGui")
local U,al,ca=UDim2.new,UDim.new(0.5,0),Enum.Font.SourceSansBold
local ac,ct=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
local cs,cr,ah,aS,bG,bD,cl=10,250,56,220,34,172,4
local bz,bZ=bG+bD,"แตะ=วาร์ป · ค้าง=ปุ่มย่อย"
local D,am,BG=Color3.fromRGB(88,166,255),Color3.fromRGB(80,220,140),Color3.fromRGB(24,26,33)
local s,N,aG,z=Color3.fromRGB(40,44,56),Color3.fromRGB(78,82,98),Color3.fromRGB(235,238,245),Color3.fromRGB(150,156,172)
local bh,bf=Color3.new(1,1,1),TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local ax,G,bE,bQ,aY=60,false,false,false,false
local function e(bY,bg,x)
local o=Instance.new(bY)
if o:IsA("GuiObject")then o.BorderSizePixel=0 end
if o:IsA("TextLabel")or o:IsA("TextBox")or o:IsA("TextButton")then
o.Font,o.TextColor3,o.TextSize=ca,aG,16
o.BackgroundTransparency=bg.BackgroundColor3 and 0 or 1
if o:IsA("TextButton")then o.AutoButtonColor=false end
end
for k,v in pairs(bg)do o[k]=v end
o.Parent=x
return o
end
local function f(o,r)
e("UICorner",{CornerRadius=r or UDim.new(0,8)},o)
return o
end
-- ===== ตั้งค่า: เปลี่ยนเสียงวาร์ปได้ที่ SOUND =====
local X={SOUND="rbxassetid://9010221848",HOLD=0.6,conns={},pins={}}
function X.on(sig,fn)
table.insert(X.conns,sig:Connect(fn))
end
function X.isPress(io)
return io.UserInputType==Enum.UserInputType.MouseButton1 or io.UserInputType==Enum.UserInputType.Touch
end
local function aX(cu,bu,bm,bJ)
local W,wc
local function done(io)
if W~=io then return end
W=nil
if wc then wc:Disconnect()wc=nil end
if bJ then bJ()end
end
cu.InputBegan:Connect(function(io)
if not X.isPress(io)then return end
if wc then wc:Disconnect()end
W=io
if bu then bu(io)end
wc=io.Changed:Connect(function()
if io.UserInputState==Enum.UserInputState.End or io.UserInputState==Enum.UserInputState.Cancel then done(io)end
end)
end)
local mv=ab.InputChanged:Connect(function(io)
if W and bm and(io==W or(io.UserInputType==Enum.UserInputType.MouseMovement
and W.UserInputType==Enum.UserInputType.MouseButton1))then
bm(io)
end
end)
cu.Destroying:Connect(function()
mv:Disconnect()
if W then done(W)end
end)
end
function X.inside(o,p)
local a,z2=o.AbsolutePosition,o.AbsoluteSize
return p.X>=a.X and p.X<=a.X+z2.X and p.Y>=a.Y and p.Y<=a.Y+z2.Y
end
-- แตะ = onTap, กดค้าง = onHold
function X.press(btn,onTap,onHold,skip)
local seq,held=0,false
btn.InputBegan:Connect(function(io)
if not X.isPress(io)then return end
seq+=1
held=false
if skip and X.inside(skip,io.Position)then return end
local my,p0,a0=seq,io.Position,btn.AbsolutePosition
task.spawn(function()
local t0=os.clock()
while os.clock()-t0<X.HOLD do
task.wait()
local st=io.UserInputState
if my~=seq or not btn.Parent or st==Enum.UserInputState.End or st==Enum.UserInputState.Cancel
or(io.Position-p0).Magnitude>10 or(btn.AbsolutePosition-a0).Magnitude>6 then return end
end
held=true
onHold()
end)
end)
btn.InputEnded:Connect(function(io)
if X.isPress(io)then seq+=1 end
end)
btn.Activated:Connect(function()
if held then held=false return end
onTap()
end)
end
local function P()
local c=n.Character
return c and c:FindFirstChildOfClass("Humanoid")
end
local aR,aT={},0
local function bx(x,bC,y)
local l=e("TextLabel",{Text=bC,TextSize=15,TextColor3=z,Size=U(1,-20,0,20),Position=U(0,10,0,y)},x)
aR[l]=bC
return l
end
local function A(bd,ck)
aT+=1
local my=aT
X.toast.Text,X.toast.TextColor3,X.toast.Visible=bd,ck or aG,true
for l in pairs(aR)do l.Text,l.TextColor3=bd,ck or aG end
task.delay(2.5,function()
if aT==my then
X.toast.Visible=false
for l,d in pairs(aR)do l.Text,l.TextColor3=d,z end
end
end)
end
local function ai(x,bd,y,bX,tag)
e("TextLabel",{Text=bd,TextSize=16,TextXAlignment=ac,Position=U(0,14,0,y),Size=U(1,-80,0,24)},x)
local bb=f(e("TextButton",{Text="",BackgroundColor3=N,Size=U(0,46,0,24),Position=U(1,-60,0,y)},x),al)
local aV=f(e("Frame",{Size=U(0,18,0,18),Position=U(0,3,0.5,-9),BackgroundColor3=bh},bb),al)
local aM=false
local key="t:" .. bd
local function m(on)
aM=on
X.paint(key,on)
aH:Create(bb,bf,{BackgroundColor3=on and D or N}):Play()
aH:Create(aV,bf,{Position=U(0,on and 25 or 3,0.5,-9)}):Play()
end
local function flip()
m(not aM)
bX(aM)
end
X.press(bb,flip,function()X.pin(key,tag,flip,aM,bd=="เปิดบิน")end)
return m
end
local function aK(x,y,bW,ag,aF,co,cy)
e("TextLabel",{Text=bW,TextColor3=z,TextXAlignment=ac,Position=U(0,14,0,y),Size=U(0,120,0,18)},x)
local cm=e("TextLabel",{TextSize=18,TextColor3=D,TextXAlignment=ct,Position=U(1,-74,0,y),Size=U(0,60,0,18)},x)
local B=e("Frame",{Size=U(1,-46,0,22),Position=U(0,23,0,y+22),BackgroundTransparency=1,Active=true},x)
local cc=f(e("Frame",{Size=U(1,0,0,6),Position=U(0,0,0.5,-3),BackgroundColor3=s},B),UDim.new(0,3))
local ci=f(e("Frame",{BackgroundColor3=D},cc),UDim.new(0,3))
local aV=f(e("Frame",{Size=U(0,18,0,18),BackgroundColor3=bh,ZIndex=2},B),al)
local R
local function aW(v)
R=math.clamp(v,ag,aF)
local as=(R - ag)/(aF - ag)
ci.Size,aV.Position,cm.Text=U(as,0,1,0),U(as,-9,0.5,-9),tostring(math.floor(R+0.5))
end
local function ak(io)
local as=math.clamp((io.Position.X - B.AbsolutePosition.X)/B.AbsoluteSize.X,0,1)
aW(math.floor(ag+(aF - ag)*as+0.5))
cy(R)
end
aX(B,ak,ak)
aW(co)
return aW
end
local M=bl:FindFirstChild("FlyGui")
if M then M:Destroy()end
local bj=e("ScreenGui",{Name="FlyGui",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},bl)
X.sfx=e("Sound",{Name="WarpSound",SoundId=X.SOUND,Volume=1},bj)
X.toast=f(e("TextLabel",{Text="",Visible=false,BackgroundColor3=BG,TextSize=15,TextTruncate=Enum.TextTruncate.AtEnd,Size=U(0,270,0,30),Position=U(0.5,-135,0,6),ZIndex=10},bj))
function X.move(o,from,dx,dy)
local vp,sz=bj.AbsoluteSize,o.AbsoluteSize
local x=math.clamp(from.X.Scale*vp.X+from.X.Offset+dx,0,math.max(0,vp.X-sz.X))
local y=math.clamp(from.Y.Scale*vp.Y+from.Y.Offset+dy,0,math.max(0,vp.Y-sz.Y))
o.Position=U(from.X.Scale,x-from.X.Scale*vp.X,from.Y.Scale,y-from.Y.Scale*vp.Y)
end
function X.paint(key,on)
local p=X.pins[key]
if p then p.b.BackgroundColor3=on and D or BG end
end
function X.unpin(key)
local p=X.pins[key]
if not p then return false end
X.pins[key]=nil
p.box:Destroy()
return true
end
function X.slot(span)
local per=math.max(3,math.floor((bj.AbsoluteSize.Y*0.75-44)/60))
local col=0
while true do
for row=0,per-span do
local free=true
for _,p in pairs(X.pins)do
if p.col==col and row<p.row+p.span and p.row<row+span then free=false end
end
if free then return col,row end
end
col+=1
end
end
function X.button(box,text,y,on)
local b=f(e("TextButton",{Text=text,TextSize=13,TextWrapped=true,TextTruncate=Enum.TextTruncate.AtEnd,BackgroundColor3=on and D or BG,Size=U(0,54,0,54),Position=U(0,0,0,y)},box),UDim.new(0,14))
e("UIStroke",{Color=N,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},b)
return b
end
-- สร้างปุ่มย่อย (ค้างซ้ำ = ลบ)
function X.pin(key,text,fire,on,fly)
if X.unpin(key)then
X.say("➖ ลบปุ่มย่อยแล้ว")
return
end
local span=fly and 3 or 1
local col,row=X.slot(span)
local box=e("Frame",{BackgroundTransparency=1,Size=U(0,54,0,span*60-6),Position=U(1,-62-col*60,0,44+row*60)},bj)
local b=X.button(box,text,0,on)
X.pins[key]={box=box,b=b,col=col,row=row,span=span}
local p0,from,moved
aX(b,function(io)p0,from,moved=io.Position,box.Position,false end,function(io)
local d=io.Position - p0
if not moved and d.Magnitude<10 then return end
moved=true
X.move(box,from,d.X,d.Y)
end)
X.press(b,function()if not moved then fire()end end,function()
X.unpin(key)
X.say("➖ ลบปุ่มย่อยแล้ว")
end)
if fly then
X.holdFly(X.button(box,"▲\nขึ้น",60),X.button(box,"▼\nลง",120))
end
X.say("📌 สร้างปุ่มย่อยแล้ว · กดค้างเพื่อลบ")
end
local H=e("Frame",{Size=U(0,ah,0,ah),Position=U(0,16,0.35,0),BackgroundTransparency=1},bj)
local be=f(e("TextButton",{Text="",TextSize=26,BackgroundColor3=BG,Size=U(1,0,1,0)},H),al)
e("UIAspectRatioConstraint",{AspectRatio=1},be)
local bU=e("UIStroke",{Color=N,Thickness=2.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},be)
do
local PAL={a=Color3.fromRGB(95,39,125),b=Color3.fromRGB(149,77,187),c=Color3.fromRGB(190,149,212),d=Color3.fromRGB(207,178,221),e=Color3.fromRGB(220,199,230),r=Color3.fromRGB(226,6,39),s=Color3.fromRGB(183,5,32)}
local ROWS={
"....b.....",
"...beb....",
".aacecba..",
".abcdccb..",
"bccrsddca.",
"ceercrrdba",
"bcccccdca.",
".bcdrrcb..",
".abcdcbb..",
"...aba...."
}
local N=#ROWS
local icon=e("Frame",{BackgroundTransparency=1,Size=U(0,34,0,34),Position=U(0.5,-17,0.5,-17)},be)
for y,row in ipairs(ROWS)do
local x=1
while x<=N do
local ch=row:sub(x,x)
if ch~="."then
local x2=x
while x2<N and row:sub(x2+1,x2+1)==ch do x2+=1 end
e("Frame",{BackgroundColor3=PAL[ch],Position=U((x-1)/N,0,(y-1)/N,0),Size=U((x2-x+1)/N,0,1/N,0)},icon)
x=x2+1
else
x+=1
end
end
end
end
local L=f(e("Frame",{Size=U(0,aS,0,bz),BackgroundColor3=BG,ClipsDescendants=true,Visible=false},H),UDim.new(0,12))
local ce=e("Frame",{Size=U(1,0,0,bD),Position=U(0,0,0,bG),BackgroundTransparency=1},L)
local bc,K={},{}
local function bN(name)
for k,t in pairs(bc)do
local on=k==name
K[k].Visible,t.BackgroundColor3,t.TextColor3=on,on and D or s,on and aG or z
end
end
for i,d in ipairs({{"fly","✈"},{"warp","🌀"},{"walk","🚶"},{"points","📍"},{"misc","🛠"}})do
bc[d[1]]=f(e("TextButton",{Text=d[2],BackgroundColor3=s,Size=U(0.2,-6,0,24),Position=U((i - 1)*0.2,3,0,5)},L))
K[d[1]]=e("Frame",{Size=U(1,0,1,0),BackgroundTransparency=1},ce)
bc[d[1]].Activated:Connect(function()bN(d[1])end)
end
local g,aO,ae,J
X.say=A
local fp=K.fly
local aP
aP=ai(fp,"เปิดบิน",10,function(on)
if on then aO()else ae()end
aP(G)
end,"✈\nบิน")
aK(fp,46,"ความเร็วบิน",cs,cr,ax,function(v)ax=v end)
function X.holdBtn(b,set)
local idle=b.BackgroundColor3
aX(b,function()set(true)b.BackgroundColor3=D end,nil,function()set(false)b.BackgroundColor3=idle end)
end
function X.holdFly(up,down)
X.holdBtn(up,function(v)bE=v end)
X.holdBtn(down,function(v)bQ=v end)
end
do
local t={}
for i,txt in ipairs({"▲ ขึ้น","▼ ลง"})do
t[i]=f(e("TextButton",{Text=txt,TextSize=18,BackgroundColor3=s,Size=U(0,92,0,28),Position=U(0,i==1 and 14 or 114,0,104)},fp))
end
X.holdFly(t[1],t[2])
end
local function aN(cf)
if aY then return false end
aY=true
task.delay(0.5,function()aY=false end)
local j=n.Character
local bI=j and j:FindFirstChild("HumanoidRootPart")
local hum=P()
if not bI or not hum or hum.Health<=0 then
A("❌ ตัวละครคุณยังไม่พร้อม")
return false
end
j:PivotTo(cf)
bI.AssemblyLinearVelocity=Vector3.zero
if X.cancelHide then X.cancelHide()end
X.sfx:Play()
return true
end
local function bV(az)
local tr=az.Character and az.Character:FindFirstChild("HumanoidRootPart")
if not tr then return A("❌ " .. az.DisplayName .. " ยังไม่โหลด")end
if aN(tr.CFrame*CFrame.new(0,0,cl))then
A("✅ วาร์ปหา " .. az.DisplayName,am)
end
end
local wp=K.warp
local bs=f(e("TextBox",{PlaceholderText="🔍 ค้นหาชื่อ",PlaceholderColor3=z,Text="",ClearTextOnFocus=false,BackgroundColor3=s,Size=U(1,-20,0,26),Position=U(0,10,0,4)},wp))
local ba=e("ScrollingFrame",{Size=U(1,-20,0,108),Position=U(0,10,0,36),BackgroundTransparency=1,ScrollBarThickness=3,ScrollBarImageColor3=N,CanvasSize=U(),AutomaticCanvasSize=Enum.AutomaticSize.Y},wp)
e("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},ba)
local bP=e("TextLabel",{TextColor3=z,Size=U(1,-20,0,108),Position=U(0,10,0,36),Visible=false},wp)
bx(wp,bZ,148)
local O,T
local function aJ(cx)
if T then T:Disconnect()T=nil end
O=nil
local q,hum=workspace.CurrentCamera,P()
if q and hum then q.CameraSubject=hum end
J()
if not cx then A("↩ กลับมาที่ตัวเองแล้ว",am)end
end
local function cw(p)
if O==p then return aJ()end
local q=workspace.CurrentCamera
local th=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
if not q or not th then return A("❌ " .. p.DisplayName .. " ยังไม่โหลด")end
if T then T:Disconnect()end
O=p
q.CameraSubject=th
T=p.CharacterAdded:Connect(function(c)
local h=c:WaitForChild("Humanoid",5)
if O==p and h then workspace.CurrentCamera.CameraSubject=h end
end)
J()
A("👁 ส่อง " .. p.DisplayName,D)
end
J=function()
for _,c in ipairs(ba:GetChildren())do
if c:IsA("TextButton")then c:Destroy()end
end
local kw,au=bs.Text:lower():match("^%s*(.-)%s*$"),{}
for _,p in ipairs(an:GetPlayers())do
if p~=n and(kw=="" or p.Name:lower():find(kw,1,true)or p.DisplayName:lower():find(kw,1,true))then
table.insert(au,p)
end
end
table.sort(au,function(a,b)return a.DisplayName:lower()<b.DisplayName:lower()end)
for i,p in ipairs(au)do
local u=f(e("TextButton",{Text="",BackgroundColor3=s,Size=U(1,-6,0,34),LayoutOrder=i},ba))
f(e("ImageLabel",{Image="rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=48&h=48",BackgroundColor3=N,Size=U(0,26,0,26),Position=U(0,6,0.5,-13)},u),al)
e("TextLabel",{Text=p.DisplayName,TextXAlignment=ac,TextTruncate=Enum.TextTruncate.AtEnd,Position=U(0,38,0,2),Size=U(1,-102,0,16)},u)
e("TextLabel",{Text="@" .. p.Name,Font=Enum.Font.SourceSans,TextSize=13,TextColor3=z,TextXAlignment=ac,TextTruncate=Enum.TextTruncate.AtEnd,Position=U(0,38,0,17),Size=U(1,-102,0,14)},u)
local cb=f(e("TextButton",{Text="👁",TextSize=15,BackgroundColor3=O==p and D or BG,Size=U(0,26,0,26),Position=U(1,-62,0.5,-13)},u))
e("TextLabel",{Text="🌀",Position=U(1,-32,0,0),Size=U(0,26,1,0)},u)
local id,name=p.UserId,p.DisplayName
local function go()bV(p)end
local function spec()cw(p)end
X.press(u,go,function()X.pin("p:" .. id,"🌀\n" .. name,go)end,cb)
X.press(cb,spec,function()X.pin("s:" .. id,"👁\n" .. name,spec,O==p)end)
end
for _,q in ipairs(an:GetPlayers())do
X.paint("s:" .. q.UserId,O==q)
end
bP.Text,bP.Visible=kw~="" and "ไม่เจอผู้เล่น" or "ไม่มีผู้เล่นคนอื่น",#au==0
end
bs:GetPropertyChangedSignal("Text"):Connect(J)
X.on(an.PlayerAdded,J)
X.on(an.PlayerRemoving,function(p)
X.unpin("p:" .. p.UserId)
X.unpin("s:" .. p.UserId)
if p==O then
aJ(true)
A("👁 ผู้เล่นที่ส่องอยู่ออกแล้ว")
end
task.defer(J)
end)
J()
local wk=K.walk
local ay,ap,bn=false,false,false
local S,ad=16,50
local V,C,bB,bk=16,50,true,7.2
local bO=aK(wk,4,"ความเร็วเดิน",0,200,S,function(v)S,ay=v,true end)
local bi=aK(wk,52,"พลังกระโดด",20,300,ad,function(v)ad,ap=v,true end)
ai(wk,"♾ กระโดดกลางอากาศ",102,function(on)bn=on end,"♾\nโดด")
local cz=f(e("TextButton",{Text="↺ รีเซ็ตเป็นค่าเดิม",BackgroundColor3=s,Size=U(1,-28,0,28),Position=U(0,14,0,136)},wk))
local function bH()
local hum=P()
if not hum then return end
if not ay then
V=hum.WalkSpeed
S=V
bO(V)
end
if not ap then
C,bB,bk=hum.JumpPower,hum.UseJumpPower,hum.JumpHeight
ad=C
bi(C)
end
end
function X.reset()
ay,ap=false,false
local hum=P()
if hum then
hum.WalkSpeed,hum.UseJumpPower,hum.JumpPower,hum.JumpHeight=V,bB,C,bk
end
S,ad=V,C
bO(V)
bi(C)
end
X.press(cz,X.reset,function()X.pin("reset","↺\nรีเซ็ต",X.reset)end)
function X.restoreWalk()
if ay or ap then X.reset()end
end
X.on(av.Heartbeat,function()
local hum=P()
if not hum then return end
if ay and hum.WalkSpeed~=S then hum.WalkSpeed=S end
if ap then
if not hum.UseJumpPower then hum.UseJumpPower=true end
if hum.JumpPower~=ad then hum.JumpPower=ad end
end
end)
X.on(ab.JumpRequest,function()
if not bn or G then return end
local hum=P()
if hum and hum.Health>0 then hum:ChangeState(Enum.HumanoidStateType.Jumping)end
end)
local pp=K.points
local aa,bt={},0
local br=f(e("TextBox",{PlaceholderText="ตั้งชื่อจุด",PlaceholderColor3=z,Text="",ClearTextOnFocus=false,BackgroundColor3=s,Size=U(1,-90,0,26),Position=U(0,10,0,4)},pp))
local cj=f(e("TextButton",{Text="＋ เซฟ",BackgroundColor3=D,Size=U(0,64,0,26),Position=U(1,-74,0,4)},pp))
local aZ=e("ScrollingFrame",{Size=U(1,-20,0,108),Position=U(0,10,0,36),BackgroundTransparency=1,ScrollBarThickness=3,ScrollBarImageColor3=N,CanvasSize=U(),AutomaticCanvasSize=Enum.AutomaticSize.Y},pp)
e("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},aZ)
local bT=e("TextLabel",{Text="ยังไม่มีจุดที่บันทึก",TextColor3=z,Size=U(1,-20,0,108),Position=U(0,10,0,36)},pp)
bx(pp,"แตะ=วาร์ป · ค้าง=ปุ่มย่อย",148)
local function aQ()
for _,c in ipairs(aZ:GetChildren())do
if c:IsA("TextButton")then c:Destroy()end
end
for i,pt in ipairs(aa)do
local u=f(e("TextButton",{Text="",BackgroundColor3=s,Size=U(1,-6,0,30),LayoutOrder=i},aZ))
e("TextLabel",{Text="📍 " .. pt.name,TextXAlignment=ac,TextTruncate=Enum.TextTruncate.AtEnd,Position=U(0,10,0,0),Size=U(1,-52,1,0)},u)
local aL=f(e("TextButton",{Text="🗑",TextSize=15,BackgroundColor3=BG,Size=U(0,26,0,24),Position=U(1,-32,0.5,-12)},u))
local function go()
if aN(pt.cf)then A("✅ ไปที่ " .. pt.name,am)end
end
X.press(u,go,function()X.pin("w:" .. pt.id,"📍\n" .. pt.name,go)end,aL)
aL.Activated:Connect(function()
local bA=table.find(aa,pt)
if bA then table.remove(aa,bA)end
X.unpin("w:" .. pt.id)
aQ()
end)
end
bT.Visible=#aa==0
end
function X.save()
local j=n.Character
if not j or not j:FindFirstChild("HumanoidRootPart")then return A("❌ ตัวละครคุณยังไม่พร้อม")end
bt+=1
local name=br.Text:match("^%s*(.-)%s*$")
if name=="" then name="จุด " .. bt end
table.insert(aa,1,{id=bt,name=name,cf=j:GetPivot()})
br.Text=""
aQ()
A("✅ เซฟ " .. name,am)
end
X.press(cj,X.save,function()X.pin("save","＋\nเซฟจุด",X.save)end)
aQ()
local mp=K.misc
local aA,aq=nil,{}
local function cd(on)
if aA then aA:Disconnect()aA=nil end
if on then
aA=av.Stepped:Connect(function()
local j=n.Character
if not j then return end
for _,d in ipairs(j:GetDescendants())do
if d:IsA("BasePart")and d.CanCollide then
aq[d]=true
d.CanCollide=false
end
end
end)
else
for bw in pairs(aq)do
if bw.Parent then bw.CanCollide=true end
end
table.clear(aq)
end
end
local bo={"Brightness","ClockTime","FogEnd","GlobalShadows","Ambient","OutdoorAmbient"}
local bR=Color3.fromRGB(178,178,178)
local aj,aC
local function cn()
w.Brightness,w.ClockTime,w.FogEnd,w.GlobalShadows=2,14,1e6,false
w.Ambient,w.OutdoorAmbient=bR,bR
local atm=w:FindFirstChildOfClass("Atmosphere")
if atm then atm.Density,atm.Haze=0,0 end
end
local function cp(on)
if aC then aC:Disconnect()aC=nil end
if on then
local atm=w:FindFirstChildOfClass("Atmosphere")
aj={atm=atm,Density=atm and atm.Density,Haze=atm and atm.Haze}
for _,k in ipairs(bo)do aj[k]=w[k]end
aC=av.RenderStepped:Connect(cn)
elseif aj then
local o=aj
aj=nil
for _,k in ipairs(bo)do w[k]=o[k]end
if o.atm and o.atm.Parent then o.atm.Density,o.atm.Haze=o.Density,o.Haze end
end
end
local bv,tap=false,nil
ai(mp,"👻 ทะลุกำแพง",10,cd,"👻\nทะลุ")
ai(mp,"🖱 แตะพื้นวาร์ป",46,function(on)bv=on end,"🖱\nแตะวาร์ป")
ai(mp,"☀ สว่างทั้งแมพ",82,cp,"☀\nสว่าง")
do
local hideOn,hidePlat,hideCF,hideSet=false,nil,nil,nil
local function hideEnd(back)
hideOn=false
local c=n.Character
local r=c and c:FindFirstChild("HumanoidRootPart")
if back and hideCF and r then
c:PivotTo(hideCF)
r.AssemblyLinearVelocity=Vector3.zero
end
hideCF=nil
if hidePlat then hidePlat:Destroy()hidePlat=nil end
end
hideSet=ai(mp,"⬇ ซ่อนใต้แมพ",118,function(on)
if not on then
hideEnd(true)
A("↩ กลับขึ้นมาแล้ว",am)
return
end
local c=n.Character
local r=c and c:FindFirstChild("HumanoidRootPart")
local hum=P()
if not r or not hum or hum.Health<=0 then
A("❌ ตัวละครคุณยังไม่พร้อม")
hideSet(false)
return
end
if G then ae()end
local p=r.Position
local low=p.Y
for _,d in ipairs(workspace:GetDescendants())do
if d:IsA("BasePart")and not d:IsDescendantOf(c)then
local b=d.Position.Y-d.Size.Magnitude/2
if b<low then low=b end
end
end
local y=math.max(low-150,workspace.FallenPartsDestroyHeight+40)
local pos=Vector3.new(p.X,y,p.Z)
local op=OverlapParams.new()
op.FilterDescendantsInstances={c}
if #workspace:GetPartBoundsInBox(CFrame.new(pos),Vector3.new(80,30,80),op)>0 then
A("❌ ไม่มีที่โล่งใต้แมพ")
hideSet(false)
return
end
hideCF=c:GetPivot()
hidePlat=e("Part",{Name="HideFloor",Anchored=true,Size=Vector3.new(60,2,60),CFrame=CFrame.new(pos),Transparency=0.7,Color=Color3.fromRGB(40,44,56)},workspace)
local cur=hideCF
c:PivotTo(CFrame.new(pos+Vector3.new(0,4,0))*(cur-cur.Position))
r.AssemblyLinearVelocity=Vector3.zero
hideOn=true
A("⬇ ซ่อนใต้แมพแล้ว",D)
end,"⬇\nซ่อน")
function X.cancelHide()
if hideOn then
hideEnd(false)
hideSet(false)
end
end
function X.endHide()
if hideOn then hideEnd(true)end
end
X.on(n.CharacterAdded,function()
if hideOn then
hideEnd(false)
hideSet(false)
end
end)
end
e("TextLabel",{Text="💡 กดค้างปุ่ม = สร้าง/ลบปุ่มย่อย",TextSize=13,TextColor3=z,TextXAlignment=ac,Position=U(0,14,0,148),Size=U(1,-28,0,18)},mp)
local function ch(pos)
local q,j=workspace.CurrentCamera,n.Character
if not q or not j then return end
local bK=q:ScreenPointToRay(pos.X,pos.Y)
local bp=RaycastParams.new()
bp.FilterDescendantsInstances={j}
local aE=workspace:Raycast(bK.Origin,bK.Direction*2000,bp)
if not aE then return end
local bq=j:GetPivot()
aN(CFrame.new(aE.Position+aE.Normal*1.5+Vector3.new(0,3,0))*(bq - bq.Position))
end
bN("fly")
local function bF()
local vp,pos=bj.AbsoluteSize,H.AbsolutePosition
L.Position=U(0,pos.X+aS>vp.X and ah - aS or 0,0,pos.Y+ah/2>vp.Y/2 and -(bz+8)or ah+8)
end
do
local bM,af,at
aX(be,
function(io)bM,af,at=io.Position,H.Position,false end,
function(io)
local d=io.Position - bM
if not at and d.Magnitude<8 then return end
at=true
X.move(H,af,d.X,d.Y)
if L.Visible then bF()end
end,
function()
if not at then
L.Visible=not L.Visible
if L.Visible then bF()end
end
end)
end
local function bL()
aP(G)
aH:Create(bU,bf,{Color=G and am or N}):Play()
end
local aI
task.spawn(function()
local ok,c=pcall(function()return require(n:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule",5)):GetControls()end)
aI=ok and c or nil
end)
local function by(...)
if ab:GetFocusedTextBox()then return false end
for _,k in ipairs({...})do
if ab:IsKeyDown(k)then return true end
end
return false
end
ae=function()
if g then
g.conn:Disconnect()g.died:Disconnect()
g.lv:Destroy()g.ao:Destroy()g.att:Destroy()
if g.hum.Parent then g.hum.PlatformStand,g.hum.AutoRotate=false,true end
g=nil
end
G=false
bL()
end
aO=function()
local j=n.Character
local rp,hum=j and j:FindFirstChild("HumanoidRootPart"),P()
if not rp or not hum or hum.Health<=0 then return end
G=true
local att=e("Attachment",{},rp)
local lv=e("LinearVelocity",{Attachment0=att,MaxForce=math.huge,VelocityConstraintMode=Enum.VelocityConstraintMode.Vector,RelativeTo=Enum.ActuatorRelativeTo.World,VectorVelocity=Vector3.zero},rp)
local ao=e("AlignOrientation",{Mode=Enum.OrientationAlignmentMode.OneAttachment,Attachment0=att,MaxTorque=math.huge,Responsiveness=40},rp)
hum.PlatformStand,hum.AutoRotate=true,false
local ar,aD=Vector3.zero,Vector3.new(0,0,-1)
g={att=att,lv=lv,ao=ao,hum=hum,died=hum.Died:Connect(ae)}
g.conn=av.RenderStepped:Connect(function(dt)
local q=workspace.CurrentCamera
if not q or not rp.Parent then return end
local I=hum.MoveDirection
if aI then
local v=aI:GetMoveVector()
I=q.CFrame.RightVector*v.X+q.CFrame.LookVector*-v.Z
end
local up=(bE or by(Enum.KeyCode.Space,Enum.KeyCode.E))and 1 or 0
local aB=(bQ or by(Enum.KeyCode.LeftShift,Enum.KeyCode.Q))and 1 or 0
local aw=I+Vector3.new(0,up - aB,0)
if aw.Magnitude>1 then aw=aw.Unit end
ar=ar:Lerp(aw*ax,math.clamp(dt*8,0,1))
lv.VectorVelocity=ar
local aU=q.CFrame.LookVector
local bS=Vector3.new(aU.X,0,aU.Z)
if bS.Magnitude>0.05 then aD=bS.Unit end
local cA=math.rad(35)*math.clamp(ar:Dot(aD)/ax,0,1)
ao.CFrame=CFrame.lookAt(Vector3.zero,aD)*CFrame.Angles(-cA,0,0)
end)
bL()
end
local function cg()if G then ae()else aO()end end
X.on(ab.InputBegan,function(io,cq)
if cq then return end
if io.KeyCode==Enum.KeyCode.F then
cg()
elseif bv and(io.UserInputType==Enum.UserInputType.MouseButton1 or io.UserInputType==Enum.UserInputType.Touch)then
tap={io=io,pos=io.Position,t=os.clock()}
end
end)
X.on(ab.InputEnded,function(io)
if not tap or tap.io~=io then return end
local t=tap
tap=nil
if(io.Position - t.pos).Magnitude<10 and os.clock()- t.t<0.35 then ch(io.Position)end
end)
X.on(n.CharacterAdded,function(j)
if G then ae()end
if O then aJ(true)end
table.clear(aq)
task.spawn(function()
j:WaitForChild("Humanoid",5)
if n.Character==j then bH()end
end)
end)
task.spawn(function()
local j=n.Character or n.CharacterAdded:Wait()
j:WaitForChild("Humanoid",5)
bH()
end)
-- ปิดของเก่าให้หมดเมื่อรันสคริปต์ซ้ำ
bj.Destroying:Connect(function()
for _,c in ipairs(X.conns)do c:Disconnect()end
ae()
cd(false)
cp(false)
X.endHide()
X.restoreWalk()
if T then T:Disconnect()T=nil end
if O then
O=nil
local q,hum=workspace.CurrentCamera,P()
if q and hum then q.CameraSubject=hum end
end
end)

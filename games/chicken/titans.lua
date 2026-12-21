local art=require 'art'
local g=love.graphics
local box,tint=art.box,art.tint
local floor,sin,abs,min,max=math.floor,math.sin,math.abs,math.min,math.max
local ink,ivory='160e2b','fff2bf'
local T={}

-- Shadow, hide, scales, rim, eyes, fire.
local skins={
  {'321431','6c1c38','be3433','ff7730','ffef55','ff481a'},
  {'24134b','582281','9938c8','f271fc','dcff40','51ff79'},
  {'172052','254b91','3897d3','a0ebff','edfcff','52fcff'},
  {'21143e','423276','7460be','c595ff','fff773','5fdbff'},
  {'172934','275248','579546','b7d446','fff05e','91ff56'},
  {'31153d','7d385e','ca7880','ffce92','fff2bf','ff2461'},
  {'220f50','4a298e','287fb9','72fcff','fff47d','ff59df'},
  {'291037','55144d','b42658','ff5544','fff896','ff9f17'}
}

-- One half of the face, from the centre seam to the cheek spines.
local face={
  '...####....###',
  '..#hmmh####hm#....#',
  '##hmmmmhmmhmm#...#h#',
  'hhmmmmbmmmmbmh###hm#',
  'mmmmmbbbmmbbbmmhmm#',
  'mbbmmbdbbbbdmbbmm#...##',
  'bddbmbbbdddbbbddbb###hm#',
  'bbddbbddbbbhhhmmmbhhmm#',
  'mbdddbbhhhmmmmmbbmmmmb#',
  'mmbddhmmmmbbbbd#bbbd##',
  'bmbbhmbbd######dbbd#',
  'bbmbbd#########dbbm####',
  'dbbmd#########dbmmhhm#',
  'ddbbd#######ddbhmmmb#',
  'hmbbbdddddmmhhmmmbb#',
  'mmhhhhhmmhmmmmbbbd#',
  'mbbmmmmhmmmbbbdddbm#',
  'bbddbbmmhbbdddbbmmmh#',
  'bd##dbbmmmbdbmmmbb###',
  'bd##dbbbmmbbmmbb##',
  'bbdddbbbbmbbbbd#',
  'dbbbdddddbdd##',
  '#ddddd######'
}
local spans={}
for y,row in ipairs(face) do
  local x=1
  while x<=#row do
    local c=row:sub(x,x)
    local j=x+1
    while row:sub(j,j)==c do j=j+1 end
    if c~='.' then spans[#spans+1]={c,x-1,y-13,j-x} end
    x=j
  end
end
local function disc(c,x,y,r)
  for i=-r,r do
    local w=floor(math.sqrt(r*r-i*i))
    box(c,x-w,y+i,w*2+1,1)
  end
end
local function eye(p,x,y,r,look)
  disc(ink,x,y,r+1) disc(p[6],x,y,r) disc(p[5],x,y,r-1)
  box(ink,x+look-1,y-r+1,3,r*2-1) box('ffffff',x-2,y-r+1,2,2)
end

local function crest(id,p,t)
  if id==2 then
    for i=0,2 do
      local h=18+i*3
      local x
      for j=0,h do
        x=15+i*4+j*.48+sin(t*2+i+j*.16)*3
        box(ink,x-2,6-j,5,2) box(p[3],x-1,6-j,3,2)
      end
      eye(p,x,6-h,4,floor(sin(t*4+i)*2))
    end
  elseif id==5 then
    for i=0,19 do
      local x=13+i*.9+sin(i*.6)*2
      local w=6-floor(i*.26)
      box(ink,x-1,-6-i,w+2,3) box('874032',x,-6-i,w,3) box('ffb859',x,-6-i,1,2)
      if i%5==3 then
        box(ink,x+2,-7-i,9,3) box(p[4],x+2,-7-i,7,1)
        box(p[3],x+6,-11-i,3,5)
      end
    end
  elseif id==7 then
    for j=15,0,-1 do
      local x=6+j
      box(ink,x,-9-j,18-j,4) box(p[4],x+1,-8-j,16-j,2)
      if j<12 then box(p[2],x+3,-7-j,13-j,2) end
    end
  elseif id==4 then
    for i=0,3 do
      for j=0,13 do
        local x=3+i*5+j
        local y=-7-floor(j*(1.25-.28*i))
        box(ink,x-1,y,3,9-floor(j*.4))
        box(p[4],x,y+1,1,6-floor(j*.4))
      end
    end
  elseif id==6 then
    for j=0,6 do
      local x=j*3
      local h=8+floor(5*sin(t*6+j))
      box(ink,x,-12-h,4,h+9) box(p[6],x+1,-11-h,2,h+7)
      box(p[4],x+1,-9-h*.6,1,h*.6+4)
    end
  else
    for j=19,0,-1 do
      local x=12+sin(j*.12)*13+j*.13
      local w=9-floor(j*.44)
      box(ink,x-1,-6-j,w+2,3)
      box(id==3 and p[4] or ivory,x,-6-j,w,2)
      box(j%4==0 and p[2] or p[3],x,-6-j,floor(w*.63),2)
    end
  end
end

local function silhouette(id,p,t,lifted)
  if id==1 or id==4 then
    for j=0,43 do
      local y=9-j*.5-9*sin(j*.074)-j*sin(t*4)*.1
      local h=id==1 and 30-floor(j*.35)-j%9 or 26-floor(j*.18)-(j%6)*2
      box(ink,17+j,y,2,h+2) box(p[1],17+j,y+1,1,h)
      box(p[2],17+j,y+2,1,h*.6) box(p[4],17+j,y+1,1,1)
      if j%(id==1 and 9 or 6)==0 then box(p[3],17+j,y,1,h) end
    end
  elseif id==8 or id==2 then
    for j=0,31 do
      local x=30+sin(j*.2+t*3)*6
      box(ink,x,j-4,9,2) box(p[2],x+1,j-4,7,1) box(p[4],x+1,j-4,2,1)
      if j%5==1 then box(p[3],x+7,j-5,4,2) end
    end
    if id==8 then
      local x=34+sin(t*3)*6
      disc(ink,x,-6,8) disc(p[2],x,-6,7) eye(p,x-2,-7,3,-1)
      box(ink,x-10,-3,12,4) box(ivory,x-9,-3,2,5) box(ivory,x-3,-3,2,4)
    end
  elseif id==7 then
    for j=1,6 do
      local x=20+6*j
      local y=9+floor(sin(j*.7+t*3)*5)
      local c=({'ff3c9a','ff6d3d','fff358','4dff96','4fc6ff','9e3bfd'})[j]
      for i=0,20 do
        local w=floor((20-i)*.25)
        box(c,x-w-i,y+i,w*2+1,2)
      end
      if j%2==0 then disc('ffffff',x,y,2) end
    end
  else
    for j=0,4 do
      local x=18+j*5
      local h=18-j*3
      for i=0,h do
        local w=floor(i*.33)
        box(ink,x-w,9-h+i,w*2+2,2) box(p[3],x-w+1,10-h+i,w*2,1)
        box(p[4],x-w+1,10-h+i,1,1)
      end
    end
  end
  disc(ink,20,21,15) disc(p[1],20,21,14) disc(p[2],21,18,10)
  if lifted then return end
  for j=0,2 do
    local x=19+j*6
    local y=16+floor(sin(t*3+j)*2)
    box(ink,x-1,y-2,8,10) box(p[3],x,y,6,7) box(p[4],x,y,5,1)
    box(ink,x,y+4,5,6) box(ivory,x+1,y+4,3,5)
  end
end

local function head(a,t,look,open,lifted)
  local id=a.id
  local p=skins[id]
  local colors={['#']=ink,d=p[1],b=p[2],m=p[3],h=p[4]}
  local hurt=a.broken and a.age-a.broken<.24
  if hurt then colors.m,colors.h,colors.b=ivory,'ffffff',p[4] end
  for side=-1,1,2 do
    g.push() g.scale(side,1)
    silhouette(id,p,t,lifted==side)
    crest(id,p,t)
    local jaw=13+open
    box(ink,0,5,13,jaw-2) box(p[1],0,9,10,jaw-10)
    box(p[6],0,jaw-4,7,3) box(p[5],0,jaw-3,5,2)
    box(ink,0,jaw-1,11,5) box(p[2],0,jaw,10,3) box(p[3],0,jaw,9,1)
    for j=1,10,3 do
      box(ivory,j,jaw-2,2,2) box(ivory,j,8,2,4)
    end
    for _,s in ipairs(spans) do box(colors[s[1]],s[2],s[3],s[4],1) end
    if id==6 then
      disc(ink,9,0,6) disc(p[6],9+look*side,0,3) disc(ivory,9+look*side,0,1)
      box(ink,0,3,2,5) box(ink,1,6,2,3)
      for j=0,4 do box(ivory,2*j,10,1,4) end
    elseif id~=2 then
      for i=0,7 do
        local y=1-floor(i*.42)
        box(hurt and ivory or p[6],5+i,y,1,3)
        box(p[5],5+i,y,1,2)
      end
      box(ink,8+look*side,-1,2,3) box('ffffff',8+look*side,-1,1,1)
    end
    if id==3 or id==6 then
      box(ink,0,-14,14,5) box(p[4],0,-13,13,2) box(p[2],0,-11,14,1)
      box(ink,0,-16,3,13) box('ffc94f',0,-15,2,11)
    end
    if id==4 then
      for j=0,10 do box(ink,0,5+j,7-floor(j*.6),2) box('ffc435',0,5+j,6-floor(j*.6),1) end
    elseif id==5 or id==7 then
      for i=7,0,-1 do
        local x=9+floor(i*.5)
        box(ink,x,12-i,6-floor(i*.5),2) box(ivory,x+1,12-i,4-floor(i*.5),1)
      end
      if id==7 then box(ink,0,4,6,4) box(ink,0,8,3,2) box(p[3],1,4,3,1) end
    else
      box(ink,8,8,4,6) box(ivory,8,8,3,5) box(ivory,8,13,2,2)
    end
    g.pop()
  end
  if id==2 then eye(p,0,-2,8,look*2)
  elseif id==8 then eye(p,0,-8,4,look)
  elseif id==7 then disc('ff61da',0,-8,3) disc(ivory,0,-8,1) end
end

local function clamp(n) return min(1,max(0,n)) end
local function bolt(x,y,tx,ty,p,t,size)
  for i=0,36 do
    local f=i/36
    local a=x+(tx-x)*f+sin(i*3+t*35)*3
    local b=y+(ty-y)*f+sin(i*7+t*29)*2
    local r=size+floor(sin(t*43+i)*2)
    box(p[6],a-r,b-r,2*r,2*r,.84) box(p[5],a-r+3,b-r+3,2*r-6,2*r-6)
    box('ffffff',a-2,b-2,5,5)
  end
end

local function fist(x,y,p,shoulderX,shoulderY,lift)
  local dx,dy=x-shoulderX,y-30-shoulderY
  for j=0,18 do
    local f=j/18
    local ax=shoulderX+dx*f
    local ay=shoulderY+dy*f-40*sin(f*math.pi)*lift
    local r=14+floor(8*f)
    box(ink,ax-r-2,ay-r-2,r*2+4,r*2+4)
    box(p[1],ax-r,ay-r,r*2,r*2)
    box(p[2],ax-r,ay-r,r*2,r)
    box(p[3],ax-r+2,ay-r,r*2-4,4)
  end
  box(ink,x-33,y-53,66,18) box(p[4],x-31,y-51,62,13)
  box(p[2],x-29,y-48,58,7)
  for j=-2,2 do box(ivory,x+j*12-2,y-47,5,5) end
  for i=-2,1 do
    local xx=x+15*i
    local yy=y-abs(i+.5)*5
    box(ink,xx-2,yy-38,19,40) box(p[2],xx,yy-35,15,33)
    box(p[3],xx,yy-34,12,20) box(p[4],xx,yy-34,12,3)
    box(ink,xx,yy-14,15,3) box(p[4],xx+1,yy-10,12,2)
    for j=0,12 do box(ivory,xx+2+j*.4,yy-7+j,11-floor(j*.8),1) end
  end
end

function T.draw(a,cam,x,t)
  local u,p=a.age,skins[a.id]
  local hurt=a.broken and u-a.broken
  local rise=clamp(u/1.13)*clamp((4.35-u)/.96)
  rise=rise*rise*(3-2*rise)
  local cx=math.floor(222+sin(t*1.8)*14+max(-42,min(42,(x-cam-170)*.4)))
  if a.ally then cx=floor(115+sin(t*1.8)*12) end
  local cy=math.floor(198-106*rise+sin(t*4)*3)
  local scale=1.2+1.9*rise
  local charge=a.ally and clamp((u-.95)/.45) or clamp((u-1.45)/.97)
  if hurt then cy=cy-floor(20*math.sin(min(1,hurt*1.8)*math.pi)) end
  local open=floor(1+charge*6+sin(t*9))
  box(ink,0,0,400,170,.18*rise)
  local lifted=a.fist and a.target and not hurt and u<3.6 and (a.target-cam<cx and -1 or 1)
  g.push() g.translate(cx,cy) g.scale(scale,scale)
  head(a,t,(a.aimY and a.target or x)-cam<cx and -1 or 1,open,lifted)
  g.pop()
  for j=1,38 do
    local age=(u*1.5+j*.71)%1
    box(p[5],cx+sin(j*5)*rise*(78+age*45),166-65*age*rise,2,3,1-age)
  end
  if not a.target then return end
  local tx=a.target-cam
  local mouth=cy+(11+open*.35)*scale
  if hurt then
    if hurt<.36 then bolt(tx,183,cx,cy,p,t,10) end
    for j=1,22 do
      local r=hurt*160
      box(p[5],cx+sin(j*4)*r,cy+math.cos(j*4)*r,4,4,clamp(1-hurt*2))
    end
  elseif lifted then
    local lift=clamp((u-1.45)/.38)*clamp((3.6-u)/.52)
    local drop=clamp((u-2.15)/.27)*clamp((3.38-u)/.30)
    local shoulderX,shoulderY=cx+lifted*22*scale,cy+18*scale
    local y=shoulderY+23-80*lift+96*drop*drop
    fist(shoulderX+(tx-shoulderX)*lift,y,p,shoulderX,shoulderY,lift)
  elseif u<=3.08 then
    local endY=a.aimY or 188
    if a.struck then bolt(cx,mouth,tx,endY,p,t,10)
    else
      for j=1,17 do box(p[5],cx+(tx-cx)*j/18,mouth+(endY-mouth)*j/18,3,3,.8) end
      disc(p[6],cx,mouth,5+floor(11*charge)) disc(p[5],cx,mouth,3+floor(8*charge))
    end
  end
end

function T.target(a)
  if not a.target or a.broken or a.age>3.08 then return end
  local x,p=a.target,skins[a.id]
  if a.ally then
    for j=0,11 do
      local theta=a.age*4+j*math.pi/6
      box('73ffba',x+sin(theta)*36,a.aimY+math.cos(theta)*36,4,4)
    end
    return
  end
  local c=a.struck and p[6] or 'ff3959'
  box(c,x-46,147,92,45,.18+.1*sin(a.age*26))
  box(ink,x-46,186,92,7) box(c,x-45,187,90,4)
  for d=-1,1,2 do
    for j=0,6 do box(ivory,x+d*(44-j),153+j,3,5) end
  end
  if a.struck then
    for i=-42,42,4 do
      local h=36-abs(i)*.55+sin(i+a.age*32)*8
      box(p[6],x+i,192-h,5,h) box(p[5],x+i,201-h,3,max(1,h-9))
    end
  else art.label('!',x,143,{1,.35,.24},2) end
end
return T

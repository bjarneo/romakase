local art,gear,beasts=require 'art',require 'gear',require 'beasts'
local g=love.graphics
local box,text=art.box,art.text
local floor,sin=math.floor,math.sin
local ink,gold,ice='191332','ffda48','65faff'
local map={}
local terrain,region
local nodes
local lands={
  {'699947','9cc353','2e664b'},{'c16a43','e09d54','734042'},
  {'407b71','609771','27475a'},{'8faccd','d6f5eb','476982'},
  {'98433e','c8683b','592b46'},{'57447a','8468a4','352d59'}
}
local function trail(a,b,branch)
  local x,y=unpack(nodes[a])
  local u,v=unpack(nodes[b])
  for width=5,3,-2 do
    for i=0,80 do
      local t=i/80
      local px=x+t*(u-x)+sin(t*6.28)*4
      local py=y+t*(v-y)+sin(t*6.28)*6
      box(width==5 and '734838' or branch and 'ffa753' or 'ffdf88',px-width/2,py-width/2,width,width)
    end
  end
end
local function drawTerrain(r)
  region=r
  nodes={{43,115},{117,92},{195,113},{264,86},{351,99},{169,51},{280,141}}
  for i=1,5 do
    local point=nodes[i]
    point[2]=point[2]+floor(16*sin((r-1)*1.7+i)*sin(r-1))
  end
  local previous=g.getCanvas()
  terrain=terrain or g.newCanvas(400,225)
  g.setCanvas(terrain)
  local land=lands[r]
  local rng=love.math.newRandomGenerator(358+r)
  box('255080',0,0,400,225)
  for i=1,800 do box('3f88a7',rng:random(400),rng:random(170),rng:random(2,9),1) end
  for x=0,399,2 do
    local noise=love.math.noise(x*.036,r*4.4)
    local y=floor(26+sin(x*.032+r)*13+noise*18)
    local h=floor(145+sin(x*.043+r)*9+noise*25)-y
    box('5bc4c8',x,y-6,2,h+17) box('f9d685',x,y-2,2,h+9)
    box(land[3],x,y,2,h+5) box(land[1],x,y,2,h)
    for j=y,y+h-3,3 do
      if love.math.noise(x*.025,j*.036,r)>.55 then box(land[2],x,j,2,3) end
    end
  end
  for i=1,1200 do box(land[3],rng:random(400),rng:random(50,144),3,1,.36) end
  for y=16,171 do
    local x=221+sin(y*.077+r)*13+sin(y*.17)*3
    box('73d5d3',x,y,13,1) box('347ea6',x+2,y,9,1)
  end
  for i=1,24 do
    local x,y=rng:random(396),rng:random(54,76)
    local h=rng:random(10,20)
    for j=0,h do
      box(land[3],x-j,y-h+j,j*2+2,1)
      box(j<5 and 'fffbd6' or 'ad8190',x-j,y-h+j,j+1,1)
    end
  end
  for i=1,130 do
    local x,y=rng:random(395),rng:random(65,142)
    if math.abs(x-225)>22 and love.math.noise(x*.032,y*.024,r)>.4 then
      box('463343',x,y,2,3)
      for j=0,5 do
        box(land[3],x-j,y-10+j*2,2*j+2,2)
        box(r==4 and 'f5ffff' or r==5 and 'ff9339' or '58ae59',x-j,y-10+j*2,j+1,1)
      end
    end
  end
  for i=1,4 do trail(i,i+1) end
  trail(2,6,true) trail(4,7,true)
  for i=1,5 do
    local x,y=unpack(nodes[i])
    if i==5 then
      for j=-1,1 do
        local top=y-28+math.abs(j)*8
        local a=x+j*9
        box(ink,a-5,top,11,y-top) box('d6a68b',a-4,top,7,y-top-1)
        box(ink,a-2,top+3,3,5)
        for k=0,6 do box('a72946',a-k,top-12+k*2,2*k+1,2) box('ff6946',a-k,top-12+k*2,k,2) end
      end
    elseif i==1 then
      for j=-1,1 do
        local a=x+11*j
        box('8d4238',a-5,y-17,10,12) box('ffdb8a',a-4,y-16,7,10)
        for k=0,6 do box('d63938',a-k,y-23+k,k*2+1,1) end
      end
    end
  end
  g.setCanvas(previous)
end
function map.bit(r,hunt) return 2^((r-1)*2+hunt-1) end
function map.done(p,r,hunt) return floor(p.hunts/map.bit(r,hunt))%2==1 end
function map.locked(p,stage,hunt)
  local required=hunt and (math.ceil(stage/5)-1)*5 or stage-1
  return p.cleared<required
end
function map.draw(stage,hunt,p,t)
  local r,m=math.ceil(stage/5),(stage-1)%5+1
  if region~=r then drawTerrain(r) end
  g.setColor(1,1,1) g.draw(terrain)
  for i,pos in ipairs(nodes) do
    local x,y=unpack(pos)
    local current=i==(hunt and 5+hunt or m)
    local cleared=i<=5 and (r-1)*5+i<=p.cleared or i>5 and map.done(p,r,i-5)
    local c=current and gold or cleared and ice or i>5 and 'ff774b' or 'b5a1ac'
    for j=-8,8 do
      local w=math.min(8,12-math.abs(j))
      box(ink,x-w-1,y+j,w*2+3,2)
      box(c,x-w,y+j,w*2+1,1)
    end
    text(i>5 and '!' or i,x,y-3)
    if current then
      local py=y-17+floor(sin(t*5)*2)
      for j=0,5 do box(ink,x-6+j,py+j,13-2*j,2) box(gold,x-5+j,py+j,11-2*j,1) end
    end
  end
  box(ink,0,0,400,26) box(gold,0,26,400,1)
  text('LV '..(1+floor(p.xp/100))..'   '..p.gold..'G',60,9,gold)
  text(gear.regions[r][1],200,6,nil,2)
  text('SEALS '..floor(p.cleared/5)..'/6',344,9,ice)
  box(ink,0,158,400,67) box(gold,0,158,400,1)
  local kind=hunt and beasts.hunts[r][hunt] or m==5 and beasts.lords[r] or beasts.pick(r,m,1,1)
  local title=hunt and 'HUNT: '..kind or stage..'. '..gear.missions[m]
  text(title,105,166,gold)
  text(kind..' / '..beasts.types[kind][5],200,181)
  local info=hunt and (map.done(p,r,hunt) and 'REPLAY FOR A RING' or 'RING + 100 GOLD') or gear.weapons[p.weapon][1]
  text(info,306,166,ice)
  local locked=map.locked(p,stage,hunt)
  text('LEFT/RIGHT ROAD    UP/DOWN HUNTS    '..(locked and 'LOCKED' or 'Z FIGHT'),200,198,ice)
  text('X ARMORY   S GUIDE'..(p.cleared>=5 and stage<=p.cleared+1 and '   C ENDLESS BEST '..p.best or ''),200,212)
end
return map

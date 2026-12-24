-- The quiet life around the hero: birds by day, crickets, frogs and an owl by night, water at a shore, fires, a smith and the guests of an inn.
-- audio.lua calls update in each frame. A frame looks at one row of tiles around the hero, and it makes no table and no text.
local L={}
local floor,sqrt,min,max=math.floor,math.sqrt,math.min,math.max
local rnd,World,Sky,places,W,H,LAND
local kinds={}             -- What a terrain is for the animals: green, leaf, dry, white, mire, sea, dead, or nothing.
local trees={}             -- True for a thing that an axe can cut.
local WIDE=10              -- The tiles to each side of the hero.
local FULL=(2*WIDE+1)^2
local names={grass='green',forest='leaf',sand='dry',dry='dry',snow='white',ice='white',mud='mire',murk='mire',water='sea',ash='dead',blight='dead',lava='dead'}
-- The numbers of the last full look, and of the look that goes on now. fire, shore, inn and forge hold the square of the way to the nearest one.
local seen={row=0}
local now={row=0}
local FAR=1e6
local function clear(n) n.green,n.leaf,n.dry,n.white,n.mire,n.sea,n.dead,n.tree,n.fire,n.shore,n.inn,n.forge,n.spring=0,0,0,0,0,0,0,0,FAR,FAR,FAR,FAR,FAR end
clear(seen) clear(now)
seen.fireX,seen.shoreX,seen.innX,seen.forgeX,seen.springX=0,0,0,0,0
now.fireX,now.shoreX,now.innX,now.forgeX,now.springX=0,0,0,0,0
local inns={}              -- True for the number of a building that is an inn.
local own={}               -- The regions of a pack that has birds and crickets of its own.
local function map()
  local D=require 'defs'
  rnd=love.math.random
  World,Sky,places,W,H,LAND=require 'world',require 'sky',require 'places',D.W,D.H,D.LAND
  for name,i in pairs(D.t) do kinds[i]=names[name] end
  for i,d in ipairs(D.things) do trees[i]=d.use=='chop' end
  local isle=places.alvey
  if isle then own[isle.region],own[isle.wood],own[100+isle.town]=true,true,true end
end
-- Look at one row of tiles. After the last row, the new numbers take the place of the old ones.
local function look(hx,hy)
  local n=now
  local r=n.row-WIDE
  local y=hy+r
  -- The hero can walk between two rows. The next look sees the change.
  if y>=0 and y<H and (y<LAND)==(hy<LAND) then
    for q=max(-WIDE,-hx),min(WIDE,W-1-hx) do
      local i=y*W+hx+q
      local way=q*q+r*r
      local k=World.floor[i]==0 and kinds[World.terrain[i]]
      if k then n[k]=n[k]+1 if k=='sea' and way<n.shore then n.shore,n.shoreX=way,q end end
      local d=World.def(i)
      if d then
        if trees[d.id] then n.tree=n.tree+1
        elseif d.light and d.light.fire then if way<n.fire then n.fire,n.fireX=way,q end end
        if d.name=='forge' and way<n.forge then n.forge,n.forgeX=way,q elseif d.name=='fountain' and way<n.spring then n.spring,n.springX=way,q end
      end
      local b=World.build[i]
      if b>0 and way<n.inn then
        local on=inns[b]
        if on==nil then local house=places.buildings[b] on=house and house.kind=='inn' or false inns[b]=on end
        if on then n.inn,n.innX=way,q end
      end
    end
  end
  n.row=n.row+1
  if n.row>2*WIDE then now,seen=seen,n now.row=0 clear(now) end
end
-- The loudness at a way whose square is d, for a sound that reaches far tiles, and the side of the sound.
local function near(d,far) local k=1-sqrt(d)/far return k>0 and k*k or 0 end
local function side(x,d) return max(-.6,min(.6,x/(sqrt(d)+3))) end

-- One animal sings a phrase: the same call one time or more, from one side.
local call,left,gap,nextT,loud,pitch,place=nil,0,0,0,0,1,0
local function phrase(name,count,rest,volume)
  call,left,gap,nextT,loud,pitch,place=name,count,rest,0,volume*(.55+.45*rnd()),.94+rnd()*.12,rnd()*1.1-.55
end
local birdT,nightT,frogT,townT,smithT,guestT=3,6,4,9,3,3
local strokes=0
-- The birds of a place. k is a number from 0 to 1.
local function bird(s,r,hour,k)
  if s.dead+s.white>FULL*.35 then return 'crow',rnd(2),1.1,.5 end
  if s.sea>FULL*.22 and k<.6 then return 'gull',rnd(2),1.7,.75 end
  if s.mire>FULL*.2 then if k<.4 then return 'crow',2,1.1,.5 end return 'wren',rnd(2),1.9,.6 end
  if s.green+s.leaf<FULL*.15 and not (r>100 and r<200) then return end
  if r>100 and r<200 then if k<.6 then return 'finch',rnd(3),.95,.6 end return 'dove',2,1.6,.6 end
  if s.leaf>FULL*.3 then
    if k<.18 then return 'cuckoo',2+rnd(3),1.25,.6 elseif k<.4 then return 'dove',1+rnd(2),1.55,.7 elseif k<.62 then return 'wren',rnd(2),2,.8 end
    return 'thrush',1+rnd(3),1.35,.85
  end
  if k<.45 then return 'robin',1+rnd(3),1.15,.8 elseif k<.75 then return 'finch',1+rnd(3),1,.75 end
  return 'thrush',1+rnd(2),1.4,.8
end
local lastTime=0
-- G is the game, or nil at the title. busy is true in a fight. A is audio.lua.
function L.update(dt,G,busy,A)
  local h=G and G.hero
  local fire,surf,brook,crickets,tavern=0,0,0,0,0
  local fireX,waterX,innX=0,0,0
  if h and not h.shade and (G.hush or 0)<=G.time then
    if not World then map() end
    look(floor(h.x),floor(h.y))
    local s=seen
    local i=World.at(h.x,h.y)
    local r,house=World.region[i],World.build[i]
    local land,inside=h.y<LAND,house>0 and not h.wings
    local hour=Sky.solar(G.clock)
    local rain=land and G.weather.show=='rain'
    -- The game stands still behind a window. A fight, a wall and a high flight make the land quiet.
    local still=G.time==lastTime
    lastTime=G.time
    local power=(still and .5 or 1)*(busy and .5 or 1)*(h.wings and h.air and .4 or 1)
    local out=power*(inside and .35 or 1)
    fire,fireX=power*.6*near(s.fire,8),side(s.fireX,s.fire)
    if s.spring<s.shore then brook,waterX=out*.6*near(s.spring,8),side(s.springX,s.spring)
    elseif land and s.sea>FULL*.22 then surf,waterX=out*.7*near(s.shore,13),side(s.shoreX,s.shore)
    else brook,waterX=out*.5*near(s.shore,7)*min(1,s.sea/12),side(s.shoreX,s.shore) end
    if inside and inns[house] then tavern=power*(hour>17 and .7 or hour>9 and .45 or .15)
    else tavern,innX=power*(hour>17 and .22 or hour>9 and .1 or 0)*near(s.inn,9),side(s.innX,s.inn) end
    local town=r>100 and r<200
    local night=hour>19.8 or hour<4.8
    local wild=land and not own[r]
    if wild and night and not rain then crickets=out*.55*min(1,(s.green+s.leaf+s.dry*.6)/(FULL*.5))*(s.dead+s.white>FULL*.35 and 0 or 1) end
    if not still and not busy then
      birdT,nightT,frogT,townT,smithT,guestT=birdT-dt,nightT-dt,frogT-dt,townT-dt,smithT-dt,guestT-dt
      if birdT<=0 then
        -- The birds sing most in the morning.
        birdT=(hour<8 and 3 or hour<17 and 7 or 5)+rnd()*8
        if wild and not rain and left<=0 and hour>4.9 and hour<19.6 then
          local name,count,rest,volume=bird(s,r,hour,rnd())
          if name then phrase(name,count,rest,volume*out) end
        end
      end
      if nightT<=0 then
        nightT=22+rnd()*34
        if wild and night and not rain and left<=0 and s.tree>4 and s.dead<FULL*.35 then phrase('owl',rnd(2),3.4,.8*out) end
      end
      if frogT<=0 then
        frogT=5+rnd()*9
        if wild and left<=0 and (hour>18.5 or hour<5 or rain) and s.white<FULL*.2 and (s.mire>FULL*.12 or s.sea>8 and s.sea<FULL*.22 and s.green>FULL*.2) then phrase('frog',2+rnd(4),.8,.6*out) end
      end
      if townT<=0 then
        townT=22+rnd()*34
        if town and land and left<=0 then
          if hour>4.9 and hour<7.5 then phrase('cock',rnd(2),4,.7*out) elseif hour>17.5 or hour<1 then phrase('dog',rnd(2),1.7,.55*out) end
        end
      end
      if smithT<=0 then
        -- The smith of a town strikes 3 to 6 times and then looks at his work.
        if strokes<=0 then strokes=3+rnd(0,3) end
        strokes=strokes-1
        smithT=strokes>0 and .62 or 5+rnd()*7
        local k=town and hour>7 and hour<18.5 and near(s.forge,11) or 0
        if k>.02 then A.play('anvil',.3*k*out,.97+rnd()*.05,side(s.forgeX,s.forge)) end
      end
      if guestT<=0 then
        guestT=2.5+rnd()*6
        if inside and inns[house] and hour>9 then local k=rnd() A.play(k<.6 and 'mug' or 'laugh',power*(.35+.5*rnd()),.86+rnd()*.28,rnd()*1.2-.6) end
      end
      if left>0 then
        nextT=nextT-dt
        if nextT<=0 then nextT,left=gap*(.92+.16*rnd()),left-1 A.play(call,loud,pitch*(.985+.03*rnd()),place) end
      end
    elseif busy then left=0 end
  else dt,left=dt*3,0 end
  A.hum('fire',fire,fireX,dt) A.hum('surf',surf,waterX,dt) A.hum('brook',brook,waterX,dt) A.hum('crickets',crickets,0,dt) A.hum('tavern',tavern,innX,dt)
end
return L

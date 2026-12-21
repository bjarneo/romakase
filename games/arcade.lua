-- The packer inserts this file after each cartridge declares its clock and state.
local act,choice,age,bank=1,1,0,-1
local story,paused=true,false
local muted=pmem(9)==1
local saved=math.min(4,math.max(1,pmem(8)))
local sfx=function(...)
 if not muted then return _G.sfx(...) end
end

local function background(n)
 if bank~=n then sync(4,n-1,false); bank=n end
 memcpy(0,0x8000,16320)
end

local function center(s,y,c,size,x)
 size=size or 1
 x=(x or 120)-print(s,0,-30,0,false,size)//2
 print(s,x+1,y+1,0,false,size)
 print(s,x,y,c,false,size)
end

local function card(x,y,w,h,c)
 rect(x-1,y+1,w+2,h+1,0)
 rect(x,y,w,h,0)
 rectb(x,y,w,h,15)
 for _,a in ipairs({x,x+w-4}) do
  rect(a,y,4,1,c);rect(a,y+h-1,4,1,c)
 end
end

local function change(nextState)
 state,age=nextState,0
end

local function complete()
 pmem(8,act%4+1)
 saved=act%4+1
 if act==4 then pmem(10,1) end
 change(act==4 and 'ending' or 'clear')
 sfx(3,'C-5',24,2)
end

local function instrument(id,wave)
 local base=0x100e4+id*66
 memset(base,0,66)
 for i=0,29 do poke(base+i*2,wave*16+math.min(15,4+i)) end
end
instrument(12,0)
instrument(13,1)

local function music(game)
 local tick=t//game.tempo
 if t%game.tempo~=0 or muted then return end
 local root=game.key+({0,5,3,7})[act]+game.chords[1+(tick//8)%4]
 local note=game.tune[1+tick%16]
 if tick%4==0 then sfx(12,root,game.tempo*3,1,6) end
 if note>=0 then sfx(13,root+12+note,game.tempo+3,3,4) end
end

local function marquee(game)
 local c=game.color
 local y=15+math.floor(math.sin(t*.06)*2)
 local x=120-print(game.name,0,-40,0,true,3)//2
 for dy=5,0,-1 do
  local ink=dy==0 and 12 or dy==2 and c or 0
  print(game.name,x,y+dy,ink,true,3)
 end
 clip(0,y+10,240,9)
 print(game.name,x,y,c,true,3)
 clip()
 center(game.subtitle,44,4)
 local options={saved>1 and 'ACT '..saved or 'STORY','ARCADE'}
 if game.versus then options[3]='2 PLAYERS' end
 if btnp(2) or btnp(0) then choice=(choice-2)%#options+1 end
 if btnp(3) or btnp(1) then choice=choice%#options+1 end
 for i,label in ipairs(options) do
  local mid=120+(i-(#options+1)/2)*74
  card(mid-34,87,68,16,i==choice and c or 14)
  center((i==choice and '> ' or '')..label,92,i==choice and c or 13,1,mid)
 end
 rect(0,110,240,26,0)
 center(game.help,113,12)
 center('A/B START   Y PAUSE   X '..(muted and 'SOUND' or 'MUTE'),124,c)
end

local function arcade(game,start,update,draw)
 t,age=t+1,age+1
 local go=btnp(4) or btnp(5)
 if state=='title' and btnp(6) then
  muted=not muted;pmem(9,muted and 1 or 0)
 end
 if not paused then music(game) end
 if state=='play' and btnp(7) then paused=not paused end
 if paused then
  draw();card(37,48,166,40,4)
  center('PAUSED',54,12,2);center('Y RESUME   DOWN TITLE',74,4)
  if btnp(1) then paused=false;change('title') end
 elseif state=='title' then
  act=saved
  background(act);game.intro();marquee(game)
  if go then
   story=choice==1
   if story then change('brief') else act=1;start() end
  end
 elseif state=='play' or state=='round_end' then
  update();draw()
 else
  background(act)
  local page=game.acts[act]
  local title,body,goal='ACT '..act..'   '..page[1],page[2],page[3]
  if state=='ending' then title,body,goal=table.unpack(game.ending)
  elseif state=='clear' then title,body,goal='ACT '..act..' CLEAR',page[4],'Checkpoint saved'
  elseif state~='brief' then title,body,goal=game.result() end
  card(6,40,228,71,game.color)
  center(title,49,game.color,#title<=18 and 2 or 1)
  center(body,69,12);center(goal,81,4)
  local action=state=='brief' and 'BEGIN' or state=='clear' and 'NEXT' or state=='ending' and 'FINISH' or 'RETRY'
  center('A/B '..action..'    DOWN TITLE',98,13)
  if btnp(1) then change('title')
  elseif go and age>8 then
   if state=='ending' then change('title')
   elseif state=='clear' then act=saved;change('brief')
   else start() end
  end
 end
end

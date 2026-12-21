local studio=require('studio')
local run={act=1,choice=1,story=true,state='title',t=0}
local age,paused=0,false
local muted=studio.save(9)==1
local saved=math.min(4,math.max(1,studio.save(8)))
local function sfx(...)
 if not muted then studio.sound(...) end
end

local function center(s,y,c,size,x)
 size=size or 1
 x=(x or 120)-studio.text(s,0,-30,0,false,size)/2
 studio.text(s,x+1,y+1,0,false,size)
 studio.text(s,x,y,c,false,size)
end

local function card(x,y,w,h,c)
 studio.rect(x-1,y+1,w+2,h+1,0)
 studio.rect(x,y,w,h,0)
 studio.border(x,y,w,h,15)
 for _,a in ipairs({x,x+w-4}) do
  studio.rect(a,y,4,1,c);studio.rect(a,y+h-1,4,1,c)
 end
end

local function change(nextState)
 run.state,age=nextState,0
end

local function complete()
 studio.save(8,run.act%4+1)
 saved=run.act%4+1
 if run.act==4 then studio.save(10,1) end
 change(run.act==4 and 'ending' or 'clear')
 sfx(3,'C-5',24,2)
end

local function music(game)
 local tick=math.floor(run.t/game.tempo)
 if run.t%game.tempo~=0 or muted then return end
 local root=game.key+({0,5,3,7})[run.act]+game.chords[1+(math.floor(tick/8))%4]
 local note=game.tune[1+tick%16]
 if tick%4==0 then sfx(12,root,game.tempo*3,1,6) end
 if note>=0 then sfx(13,root+12+note,game.tempo+3,3,4) end
end

local function marquee(game)
 local c=game.color
 local y=15+math.floor(math.sin(run.t*.06)*2)
 local x=120-studio.text(game.name,0,-40,0,true,3)/2
 for dx=-1,1 do
  studio.text(game.name,x+dx,y-1,0,true,3)
  studio.text(game.name,x+dx,y+1,0,true,3)
 end
 for dy=5,0,-1 do
  local ink=dy==0 and 12 or dy==2 and c or 0
  studio.text(game.name,x,y+dy,ink,true,3)
 end
 studio.clip(0,y+10,240,9)
 studio.text(game.name,x,y,c,true,3)
 studio.clip()
 center(game.subtitle,44,4)
 local options={saved>1 and 'ACT '..saved or 'STORY','ARCADE'}
 if game.versus then options[3]='2 PLAYERS' end
 if studio.pressed(2) or studio.pressed(0) then run.choice=(run.choice-2)%#options+1 end
 if studio.pressed(3) or studio.pressed(1) then run.choice=run.choice%#options+1 end
 for i,label in ipairs(options) do
  local mid=120+(i-(#options+1)/2)*74
  card(mid-34,87,68,16,i==run.choice and c or 14)
  center((i==run.choice and '> ' or '')..label,92,i==run.choice and c or 13,1,mid)
 end
 studio.rect(0,110,240,26,0)
 center(game.help,113,12)
 center('A/B START   Y PAUSE   X '..(muted and 'SOUND' or 'MUTE'),124,c)
end

function run.frame(game,start,update,draw)
 run.t,age=run.t+1,age+1
 local go=studio.pressed(4) or studio.pressed(5)
 if run.state=='title' and studio.pressed(6) then
  muted=not muted;studio.save(9,muted and 1 or 0)
 end
 if not paused then music(game) end
 if run.state=='play' and studio.pressed(7) then paused=not paused end
 if paused then
  draw();card(37,48,166,40,4)
  center('PAUSED',54,12,2);center('Y RESUME   DOWN TITLE',74,4)
  if studio.pressed(1) then paused=false;change('title') end
 elseif run.state=='title' then
  run.act=saved
  studio.background(run.act);game.intro();marquee(game)
  if go then
   run.story=run.choice==1
   if run.story then change('brief') else run.act=1;start() end
  end
 elseif run.state=='play' or run.state=='round_end' then
  update();draw()
 else
  studio.background(run.act)
  local page=game.acts[run.act]
  local title,body,goal='ACT '..run.act..'   '..page[1],page[2],page[3]
  if run.state=='ending' then title,body,goal=unpack(game.ending)
  elseif run.state=='clear' then title,body,goal='ACT '..run.act..' CLEAR',page[4],'Checkpoint saved'
  elseif run.state~='brief' then title,body,goal=game.result() end
  card(6,40,228,71,game.color)
  center(title,49,game.color,#title<=18 and 2 or 1)
  center(body,69,12);center(goal,81,4)
  local action=run.state=='brief' and 'BEGIN' or run.state=='clear' and 'NEXT' or run.state=='ending' and 'FINISH' or 'RETRY'
  center('A/B '..action..'    DOWN TITLE',98,13)
  if studio.pressed(1) then change('title')
  elseif go and age>8 then
   if run.state=='ending' then change('title')
   elseif run.state=='clear' then run.act=saved;change('brief')
   else start() end
  end
 end
end

run.complete=complete
run.center=center
run.card=card
run.change=change
run.sound=sfx
return run

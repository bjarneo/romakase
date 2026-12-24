-- A trial fight on the title screen. The compiler learns the rules only while they run, and it needs time for each new part of them.
-- In the first seconds of a fight, one frame then takes up to ten times as long as the others. So a fight without a picture and
-- without a sound runs in the free time of the title, before the first real one. It leaves no body and no change of the map behind.
-- In each third step, W.view of main.lua also builds the scene of the fight, so the compiler learns the drawing of a crowd too.
-- Only the clocks move that the packs keep in local numbers.
local D,X,World=require 'defs',require 'data',require 'world'
local G,A=require 'game',require 'audio'
local W={}
local cos,sin,sqrt,min=math.cos,math.sin,math.sqrt,math.min
local P=World.places
local STEP=1/60
-- The parts of the trial. Each one has a place, the hour, the weapon of the hero, his foes and its length in seconds.
-- The foes stand for all the ways to fight: blows, shots, spells, leaps, charges, webs, waves and calls for help.
-- hardy is the share of the foes that no blow kills, crown the number of champions, and mount the steed of the hero.
-- The parts that a player meets first come first, because a game can start before the end of the trial.
W.parts={
  {at={262,266},hour=23,weapon='longsword',seconds=10,hardy=.7,foes={{'orc',6},{'orc_shaman',2},{'orc_archer',4},{'troll',2},{'ogre',2},{'skeleton',2}}},
  {at={238,212},hour=12,weapon='bow',seconds=10,hardy=.5,pet='wolf',crown=1,foes={{'dire_wolf',3},{'war_boar',2},{'spider',3},{'bandit',2},{'ettin',1},{'harpy',1}}},
  {at={238,212},hour=23,weapon='staff',seconds=10,hardy=.5,foes={{'skeleton',3},{'wraith',2},{'skeleton_archer',2},{'lich',1},{'slime',2},{'imp',2},{'ember_golem',1},{'dragon',1}}},
  {at={262,262},hour=12,weapon='greataxe',seconds=10,hardy=.3,people=true,foes={{'orc',5},{'bandit',4},{'orc_archer',3},{'wolf',3},{'ogre',1}}},
  {at={238,212},hour=23,weapon='spear',shield='kite',seconds=10,hardy=.6,crown=6,foes={{'orc',1},{'skeleton',1},{'wolf',1},{'ogre',1},{'orc_archer',1},{'golem',1},{'drake',1},{'treant',1}}},
  {at={152,360},hour=12,weapon='scimitar',seconds=10,hardy=.4,mount='horse',foes={{'boar',3},{'panther',3},{'troll',2},{'deer',3},{'slime',4},{'ember_slime',2}}},
  {at={238,212},hour=23,weapon='warhammer',seconds=10,hardy=.8,foes={{'orc',10},{'skeleton',10},{'bandit',6},{'skeleton_archer',6}}},
  {at={238,212},hour=23,weapon='halberd',seconds=10,hardy=.5,foes={{'gloamling',4},{'gloam_seer',1},{'spiderling',4},{'orc_rider',2},{'cinder_hound',2},{'pirate_gunner',2},{'daemon',1}}},
  -- The large bodies: dragons with their fire, a long body, two lords with wings, and giants. The other lords can start an event.
  {at={238,212},hour=19,weapon='longsword',seconds=10,hardy=1,foes={{'dragon',1},{'rime_wyrm',1},{'drake',1},{'frost_drake',1},{'squall_drake',1},{'bog_drake',1},{'balewing',1},{'grimbrand',1},{'orc_archer',2}}},
  {at={238,212},hour=15,weapon='greataxe',seconds=10,hardy=1,foes={{'rime_giant',1},{'cyclops',1},{'ettin',1},{'daemon',2},{'oni_red',1},{'oni_blue',1}}},
}
local part,frame=1,0          -- The part that runs now, and its frames that are over.
local before,hero,spells      -- The fields of G before the trial, its hero, and the spells that he casts in turn.
local HEALTH=1e6              -- No blow of the trial takes this much health.
local function quiet() return false end
-- Great bodies break trees. The first thing on each tile that changes comes back at the end.
local things,put={},nil
local function set(x,y,id)
  local i=y*D.W+x
  if not things[i] then things[i]=World.thing[i] end
  return put(x,y,id)
end
-- A real game can start in the middle of the trial. So the hero and the silence of the trial last only for one step.
-- The hero cannot die in it, because nobody fights a shade, and the rest of the trial would teach nothing.
local function within(fn)
  local sound,open,call,die,near=G.sound,G.open,G.near,G.die,A.near
  put=World.set
  G.sound,G.open,G.near,G.die,A.near,G.hero,World.set=quiet,quiet,quiet,quiet,quiet,hero,set
  local ok,why=pcall(fn)
  G.sound,G.open,G.near,G.die,A.near,G.hero,World.set=sound,open,call,die,near,nil,put
  return ok,why
end
local function enter(q)
  local h=hero
  if h.mount then G.getOff() end
  for i=#G.mobs,1,-1 do G.drop(G.mobs[i]) G.mobs[i]=nil end
  G.travel(q.at[1],q.at[2],true)
  G.clock,G.raidT,G.nightT=q.hour*60,1e9,1e9
  h.gear.weapon,h.gear.shield=G.item(q.weapon,1,{mat='iron'}),q.shield and G.item(q.shield,1,{mat='iron'}) or nil
  G.add(G.item('arrow',99)) G.recalc()
  if q.people then G.populate(true) end
  if q.pet then local x,y=G.place(h.x-1,h.y) G.callPet({mob=q.pet,name='',hp=99},x,y) end
  if q.mount and h.steeds then h.steeds[q.mount],h.steed={mob=q.mount,name='',hp=99},q.mount G.ride() end
  local k,crowns=0,q.crown or 0
  for _,row in ipairs(q.foes) do for i=1,X.creatures[row[1]] and row[2] or 0 do
    k=k+1
    local r=1.6+.95*sqrt(k)
    local x,y=G.place(h.x+cos(k*2.4)*r,h.y+sin(k*2.4)*r)
    local m=G.spawn(row[1],x,y,{alert=1e9,target=h})
    -- Some foes fall, and the others stay until the end.
    if k*.618%1<q.hardy then m.hp,m.max=1e6,1e6 else m.hp=min(m.hp,k*3) end
    if k<=crowns then G.crown(m,k%2==0 and 4 or 2) end
  end end
end
local function begin()
  G.new(1,{name='',shirt=1,skin=1,hair=1,cut=1})
  hero=G.hero
  hero.skills.sorcery,hero.skills.focus=100,150
  spells={}
  for _,s in ipairs(X.spells) do if s.aim=='area' or s.aim=='foe' then
    spells[#spells+1]=s.id hero.spells[s.id]=true
    for _,p in ipairs(s.parts) do G.add(G.item(p[1],20)) end
  end end
end
-- Bring back all that the trial changed. A game that starts now ends the trial for good.
function W.finish()
  part=#W.parts+1
  if not before then return end
  for k in pairs(G) do if before[k]==nil then G[k]=nil end end
  for k,v in pairs(before) do G[k]=v end
  G.reset() G.bind(nil)
  for _,s in ipairs(P.spawns) do s.alive,s.ready=nil,nil end
  for _,p in ipairs(P.people) do p.back=nil end
  for i,id in pairs(things) do World.set(i%D.W,math.floor(i/D.W),id>0 and id or nil) end
  things,World.timed={},{}
  before,hero=nil,nil
end
-- The hero walks in a circle, strikes, casts and rolls. No blow ends the trial.
local ways={{1,0},{1,1},{0,1},{-1,1},{-1,0},{-1,-1},{0,-1},{1,-1}}
local function fight()
  local q=W.parts[part]
  if frame==0 then enter(q) end
  frame=frame+1
  local h=hero
  h.hp,h.stam,h.mana=HEALTH,h.maxStam,h.maxMana
  local turn=math.floor(frame/40)
  local way=ways[turn%8+1]
  if frame%40==20 then
    if turn%3==0 then h.cool,h.casting=0,nil G.cast(spells[turn/3%#spells+1]) elseif turn%8==7 then G.dodge() else G.attack() end
  end
  G.update(STEP,way[1],way[2])
  if W.view and frame%3==0 then W.view(STEP*3) end
  if frame>=q.seconds/STEP then part,frame=part+1,0 end
end
-- Run the trial for the given time in seconds. Return true when more of it is left.
function W.step(time)
  if part>#W.parts then return false end
  -- This copy holds the real sound and the real windows, so it comes before the silence of the trial.
  if not before then before={} for k,v in pairs(G) do before[k]=v end end
  local clock=love.timer.getTime
  local till=clock()+time
  repeat
    local ok,why=within(hero and fight or begin)
    -- A mistake in the trial must not stop the game. The rules test runs the trial too, and it shows the mistake.
    if not ok then W.why=why part=#W.parts+1 end
    if part>#W.parts then W.finish() return false end
  until clock()>=till
  return true
end
return W

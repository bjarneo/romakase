-- What a player knows about the great foes, for scripts/thornkeep/balance.lua. Each rule is a way that the game itself explains.
-- tricks[id](h,m,d) returns a direction when the rule asks for one, and nil for the normal fight.
-- starts[id](m,h) prepares the fight. Foes that are not here need no rule: the marks, the shield and the bandages are enough.
return function(kit)
local G,P,World,Marks,tricks,starts,toward,X=kit.G,kit.P,kit.World,kit.Marks,kit.tricks,kit.starts,kit.toward,kit.X
local min,max,sqrt=math.min,math.max,math.sqrt
local function far(a,x,y) return sqrt((a.x-x)^2+(a.y-y)^2) end
-- Go to a place. Return nil when the hero stands there.
local function go(h,x,y,near) if far(h,x,y)>(near or .4) then return toward(h,x,y) end end
-- Strike at a place, also when the closest part of the body is another one.
local function strike(h,x,y) G.face(h,x,y) if h.cool<=0 and not h.rollX then G.attack() end return 0,0 end
local function night() G.clock=G.clock-G.clock%1440+23*60 end

-- These ones look for nobody, or the sun makes them stone.
starts.three_troll,starts.stone_dwarf,starts.stone_dwarf_guard=night,night,night
local function wakes(id,f) starts[id]=function(m,h) m.side,m.hold,m.target,m.alert='foe',nil,h,30 if f then f(m,h) end end end
for _,id in ipairs{'golem','treant','centaur_chief','centaur_spear','rotten_treant','dark_stag'} do wakes(id) end

-- He runs. The hero stands before a pillar, and the horns stick in the stone.
tricks.minotaur=function(h,m)
  local P=require('more.greek.core').P
  if m.hold=='stuck' or not P.pillars then return end
  local best,x,y=1e9
  for _,p in ipairs(P.pillars) do
    local px,py=p[1],p[2]
    local dx,dy=px-m.x,py-m.y
    local l=max(.1,sqrt(dx*dx+dy*dy))
    local u,v=px-dx/l*1.3,py-dy/l*1.3
    if l>4 and l<11 and World.clear(u,v,.26) and far(h,u,v)<best then best,x,y=far(h,u,v),u,v end
  end
  -- Between two blows he lures the foe there.
  if x and best<5 and G.gap(h,m)>2.6 then return go(h,x,y) end
end

-- He crawls to the water at a fixed time. The hero waits in the trench, and strikes the belly above him.
tricks.fafnir=function(h,m)
  local F=require 'more.hoard.fafnir'
  local f=m.faf
  local q=require('more.hoard.core').P.trench
  if not f or not q then return end
  local x,y=q.x+q.w/2,q.y+q.h/2
  if (f.stage=='go' or f.stage=='home') and not f.struck then
    local part=F.above(m)
    if F.inside(h.x,h.y) then if part=='belly' then G.attack() end return go(h,x,y,.3) or 0,0 end
    return go(h,x,y,.3)
  end
  if F.inside(h.x,h.y) and f.openT<=G.time then return toward(h,m.x,m.y) end
end

-- During a meal two blows on the last link of the tail make him turn.
tricks.nidhogg=function(h,m)
  if m.act2~='eat' or not m.links then return end
  local x,y=m.links[48],m.links[49]
  if far(h,x,y)>1.3 then return go(h,x,y,.2) end
  return strike(h,x,y)
end

-- Fire closes the stumps. Then the gold head goes under a rock.
tricks.hydra=function(h,m,d)
  local Y,N=require 'more.root.hydra',G.necks
  local i=Y.stump(m,h.x,h.y)
  if i then
    local x,y=N.middle(m,i)
    if far(h,x,y)<=d.reach+.6 then return strike(h,x,y) end
    return
  end
  if Y.open(m)>0 then return end
  local best,r=1e9
  for _,q in ipairs(Y.rocks) do if q.state=='up' and far(h,q.x,q.y)<best then best,r=far(h,q.x,q.y),q end end
  if not r then local l=max(.1,far(h,m.x,m.y)) return (h.x-m.x)/l,(h.y-m.y)/l end
  if Y.under(m,r)<Y.UNDER*.8 and far(h,r.px,r.py)<1.7 then return strike(h,r.px,r.py) end
  return go(h,r.px+(r.px-r.x)*.35,r.py+(r.py-r.y)*.35,.5) or 0,0
end

-- Wine makes the heads sleep, and only a head that sleeps feels a blow. The hero has a jar for each barrel and four more.
starts.eight_serpent=function(m,h)
  local S=require 'more.root.serpent'
  for i=1,#S.tubs do S.fill(i,true) end
  S.rouse(m)
  G.give('strong_wine',4)
end
tricks.eight_serpent=function(h,m,d)
  local S,N=require 'more.root.serpent',G.necks
  local i=N.near(m,h.x,h.y,'asleep')
  if i then
    local x,y=N.bed(m,i)
    if far(h,x,y)<=d.reach+.1 then return strike(h,x,y) end
    return go(h,x,y,.6)
  end
  if S.count()<3 and G.count('strong_wine')>0 then
    local best,k=1e9
    for j,b in ipairs(S.tubs) do if not S.full(j) and far(b,m.x,m.y)>5 and far(h,b.x,b.y)<best then best,k=far(h,b.x,b.y),j end end
    if k then if best<1.8 then S.pour(k) return 0,0 end return go(h,S.tubs[k].x,S.tubs[k].y,1.2) end
  end
  -- Nobody sleeps. Keep away from the teeth.
  if G.gap(h,m)<4.5 then local l=max(.1,far(h,m.x,m.y)) local x,y=(h.x-m.x)/l,(h.y-m.y)/l if World.clear(h.x+x,h.y+y,.3) then return x,y end return -y,x end
  return 0,0
end

-- Two bolts of the ballistas bring him down from the air. The hero needs half a second at each one.
tricks.surtar=function(h,m)
  if not m.air then return end
  local S,q=require 'more.firstfire.surtar',require('more.firstfire.core').q
  local best,k=1e9
  for i,b in ipairs(q.ballistas) do local d=far(h,b.x+.5,b.y+.5)+S.loads[i]*2 if d<best then best,k=d,i end end
  local b=q.ballistas[k]
  if far(h,b.x+.5,b.y+.5)>1.7 then kit.bot.aimT=nil return go(h,b.x+.5,b.y+.5,1.6) end
  if S.loads[k]<=0 then
    kit.bot.aimT=kit.bot.aimT or G.time+.45
    if G.time>=kit.bot.aimT then kit.bot.aimT=nil S.shoot({tx=b.x,ty=b.y},function(_,f) f() end,function() end) end
  end
  return 0,0
end

-- Three beats and a turn. The hero strikes only when the shield is open or from behind, and he rolls on the fourth beat.
starts.headless_giant=function(m) require('more.greek.giant').begin(m) end
tricks.headless_giant=function(h,m)
  local J=require 'more.greek.giant'
  local e=m.dance
  if e and e.mark and e.mark.t<.16 and Marks.inside(e.mark,h.x,h.y,.2) then G.dodge() end
end
end

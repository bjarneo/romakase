-- Test the ships: voyages along all coasts, moorings, the deck as ground, planks, crews, fights, boarding, losses, travel, saves and pictures.
-- The ships sail by themselves in most tests, because a full step of the game costs more time.
local sin,cos,pi,abs,sqrt,floor,min,max,atan2=math.sin,math.cos,math.pi,math.abs,math.sqrt,math.floor,math.min,math.max,math.atan2
local rnd=math.random
local STEP=1/30
local X0,Y0=396,470                  -- Open sea with room for a fight.
local G,M,X,D,World,S,P,check,run,kit
local h                              -- The hero of the present realm.

-- Start a realm with the hero on the deck of a ship of its own. With o.helm, the hero stands at the wheel.
local function start(o)
  o=o or {}
  h=kit.new() kit.strong() kit.clean() S.clear()
  h.boat=true h.x,h.y=X0,Y0
  local s=S.new(o.kind or 'own',X0,Y0,{a=(o.a or 0)*pi/8,mine=true,hp=o.hp})
  h.boat=nil
  S.aboard(s,h,o.u or .1,o.v or .9)
  if o.helm then S.helm(h) end
  return s
end
-- Move only the ships and the people on them. a is the course that the hero steers. each ends the time when it returns true.
local function sail(seconds,a,each)
  for i=1,seconds*30 do
    local s=h.ship
    if a and s then s.wx,s.wy=cos(a),sin(a) end
    G.time=G.time+STEP
    S.update(STEP)
    if each and each(i) then return i*STEP end
  end
end
-- Run the whole game until a test is true. Return the time, or nil after the limit.
local function wait(limit,test,ix,iy) for i=1,limit*30 do run(STEP,ix,iy) if test() then return i*STEP end end end
local function far(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
-- The hero never stands on the sea, and the others stand there only when they swim or fly.
local function dry() return h.ship or h.cross or h.boat or World.block[World.at(h.x,h.y)]<2 end
local function wet(e) return not (e.ship or e.cross or e.boat) and World.block[World.at(e.x,e.y)]>=2 end
local function drowned() for _,m in ipairs(G.mobs) do if not m.dead and wet(m) and not (m.def.swim or (m.def.fly or 0)>0 or (m.lift or 0)>0) then return m.name end end end
local function wolf(s,o)
  o=o or {} o.pet,o.side,o.fighter,o.name={mob='wolf',name='Ash',hp=60},'ally',true,'Ash'
  local m=G.spawn('wolf',s.x,s.y,o) S.aboard(s,m) return m
end
local function sailor(i) return {name='Sailor '..i,look='sailor',role='villager'} end
-- Places with room for a hull along all coasts, and the direction of the closest land.
local function coasts(step,near,reach)
  local l={}
  for y=16,496,step do for x=16,496,step do if S.sea(x,y) then
    local land
    for k=0,15 do
      for r=near,reach,3 do if not S.sea(x+cos(k*pi/8)*r,y+sin(k*pi/8)*r) then land=k*pi/8 break end end
      if land then break end
    end
    if land and S.search({},x,y,0,1) then l[#l+1]={x=x,y=y,land=land} end
  end end end
  return l
end
local function place(q,a) S.clear() h.boat,h.ship,h.steers=nil,nil,nil local s=S.new('own',q.x,q.y,{a=a,mine=true,reach=2}) or S.new('own',q.x,q.y,{mine=true,reach=2}) S.aboard(s,h) S.helm(h) return s end

-- The sea ----------------------------------------------------------------------------
-- The direction with the longest way over the water for a wide hull.
local function open(x,y)
  local best,a=0,0
  for k=0,15 do
    local c,d,r=cos(k*pi/8),sin(k*pi/8),0
    while r<30 and S.sea(x+c*r,y+d*r) and S.sea(x+c*r-d*2.2,y+d*r+c*2.2) and S.sea(x+c*r+d*2.2,y+d*r-c*2.2) do r=r+1 end
    if r>best then best,a=r,k*pi/8 end
  end
  return a
end
-- 60 voyages of 90 seconds. Two of three courses lead to the land. After 10 seconds without a way, the course leads to open water.
local function voyages()
  start()
  -- The points lie close together along the edge of the hull, and one lies on each tile inside.
  local hull={}
  for i=-22,22 do for j=-10,10 do
    local w=S.beam(i*.2)
    if abs(j*.2)<=w and (abs(j*.2)>w-.2 or abs(i)==22 or i%4==0 and j%4==0) then hull[#hull+1]={i*.2,j*.2} end
  end end
  local starts=coasts(12,5,11)
  check('coasts',#starts>=60,#starts)
  local total,longest=0,0
  for n=1,60 do
    local q=starts[floor((n-.5)/60*#starts)+1]
    local s=place(q,q.land)
    local a,turn,way,still,most,jump,wet=q.land,0,0,0,0,0,true
    for i=1,2700 do
      turn=turn-1
      if turn<=0 then
        turn=60+rnd(200)
        local land
        for k=0,15 do for r=5,14,3 do if not S.sea(s.x+cos(k*pi/8)*r,s.y+sin(k*pi/8)*r) then land=k*pi/8 break end end if land then break end end
        a=land and rnd(3)<3 and land+rnd()*1.6-.8 or rnd()*2*pi
      end
      local x,y=s.x,s.y
      s.wx,s.wy=cos(a),sin(a)
      G.time=G.time+STEP
      S.update(STEP)
      local d=sqrt((s.x-x)^2+(s.y-y)^2)
      way,jump=way+d,max(jump,d)
      if d<.004 then still=still+1 most=max(most,still) if still%300==0 then a,turn=open(s.x,s.y),240 end else still=0 end
      if i%6==0 then for k=1,#hull do local p=hull[k] if not S.sea(S.world(s,p[1],p[2])) then wet=false break end end end
    end
    check('no land under the hull in voyage '..n,wet)
    check('no jump in voyage '..n,jump<.3,jump)
    check('way of voyage '..n,way>40 and most<20*30,('%.0f tiles, rest %.0f s'):format(way,most/30))
    total,longest=total+way,max(longest,most/30)
  end
  return total/60,longest
end
-- A ship that lies against a coast sails away in each direction that leads to open water.
local function escapes()
  -- The stern and the bow touch two shores of a bay, and the open sea lies in the east. The crew pulls the hull back first.
  do
    local s=place{x=80.5,y=417.5} s.x,s.y,s.a=49.555516996225,417.28071160998,2.4619152652872 s.fx,s.fy=cos(s.a),sin(s.a)
    local t=0
    while s.x<60 and t<40 do s.wx,s.wy=1,0 G.time=G.time+STEP S.update(STEP) t=t+STEP end
    check('a wedged ship gets free',s.x>=60,s.x)
  end
  local starts,tests,stuck=coasts(6,5,11),0,nil
  for n=1,#starts,9 do
    local q=starts[n]
    local s=place(q,q.land)
    local function go(a,time) for _=1,time*30 do G.time=G.time+STEP S.sail(s,STEP,cos(a),sin(a)) end end
    go(q.land,12)
    local x,y,a0=s.x,s.y,s.a
    for k=0,15 do
      local a=k*pi/8
      local c,d=cos(a),sin(a)
      local free=true
      for r=0,14.4,.8 do for w=-2.6,2.6,.65 do if not S.sea(x+c*r-d*w,y+d*r+c*w) then free=false break end end if not free then break end end
      if free then
        s.x,s.y,s.a,s.fx,s.fy,s.v,s.w,s.line=x,y,a0,cos(a0),sin(a0),0,0,nil
        go(a,30)
        tests=tests+1
        if (s.x-x)*c+(s.y-y)*d<8 then stuck=stuck or ('%.0f %.0f course %d'):format(x,y,k) end
      end
    end
  end
  check('courses away from a coast',tests>300 and not stuck,stuck or tests)
end
-- The crew brings the ship beside a shore and lays the plank.
local function moorings()
  local starts,found,planks,jump=coasts(6,5,7),0,0,0
  for n,q in ipairs(starts) do
    local s=place(q,n%16*pi/8)
    if S.moor(s) then
      found=found+1
      local x,y=s.x,s.y
      sail(14,nil,function() jump=max(jump,sqrt((s.x-x)^2+(s.y-y)^2)) x,y=s.x,s.y return s.plank end)
      local p=s.plank
      if p then
        planks=planks+1
        check('dry ground at the end of a plank',World.block[World.at(p.x,p.y)]==0 and World.clear(p.x,p.y,.26))
        check('the plank starts on the deck',S.open(p.u,p.v) and p.u>S.BREAK)
        check('the hero leaves the wheel at the shore',not h.steers)
      end
    end
  end
  check('berths along the coasts',found>#starts*.97 and planks==found and jump<.15,('%d of %d berths, %d planks, jump %.2f'):format(found,#starts,planks,jump))
  -- A push on the pad ends the way to the berth.
  local s=place(starts[1],0)
  S.moor(s) check('the way to the berth',s.moored)
  sail(1,1) check('the hero changes the plan',not s.moored and h.steers)
end
-- The deck -------------------------------------------------------------------------------
local function deck()
  local s=start{}
  for k=0,15 do
    s.a=k*pi/8 s.fx,s.fy=cos(s.a),sin(s.a)
    local function at(u,v) local x,y=S.world(s,u,v) return x,y end
    local x,y=at(-.9,.2)
    check('a deck is ground',World.clear(x,y,.26) and World.z(x,y)==S.SEA+S.DECK and not World.clear(x,y,.26,true))
    check('a blow finds the planks',World.free(x,y) and not World.free(at(.55,0)) and not World.free(at(0,2.9)))
    h.ship=nil check('a deck is no way from the shore',not World.free(x,y)) h.ship=s
    -- Some versions of the game ask for a whole way at once.
    if World.way then
      local a,b=at(-1.5,.9) check('a way over the planks',World.way(x,y,a,b,.26))
      a,b=at(1.6,-.2) check('no way through a mast',not World.way(x,y,a,b,.26))
      a,b=at(-.9,3) check('no way over the rail',not World.way(x,y,a,b,.26) and not World.way(a,b,x,y,.26))
    end
    x,y=at(-3.4,-.6) check('the high deck',World.clear(x,y,.26) and World.z(x,y)==S.SEA+S.DECK+S.CASTLE)
    x,y=at(.55,0) check('a mast stands on the deck',not World.clear(x,y,.26))
    x,y=at(0,2.9) check('the sea beside the hull',World.z(x,y)==S.SEA and not World.clear(x,y,.26))
    local u,v=S.localOf(s,at(1.3,-.7)) check('places on the deck',abs(u-1.3)+abs(v+.7)<1e-9)
  end
  check('no steps in the stairs',abs(S.floorAt(-2.19,1.2)-S.floorAt(-2.21,1.2))<1 and S.floorAt(-1.43,1.2)<S.DECK+1)
  check('a rider stays ashore',(function() G.ride() return not h.mount end)())
  -- The hero walks without an aim while the ship turns. The deck keeps the hero, and no corner holds the hero.
  S.unhelm(h)
  s=start{a=3}
  local a,off=0,nil
  for i=1,30*90 do
    if i%25==1 then a=rnd()*2*pi end
    World.move(h,cos(a)*4.7*STEP,sin(a)*4.7*STEP,.26)
    s.w,s.v=.3,1
    sail(STEP)
    if h.ship~=s or not S.open(h.u,h.v) then off=off or ('%.2f %.2f'):format(h.u or 9,h.v or 9) S.aboard(s,h) end
  end
  check('the hero stays on the deck',not off,off)
  -- Stand the hero on one place of the deck and push in one direction.
  local function push(u,v,c,n,steps)
    h.u,h.v=u,v h.x,h.y=S.world(s,u,v) h.sx,h.sy=h.x,h.y
    local dx,dy=c*s.fx+n*s.fy,c*s.fy-n*s.fx
    for _=1,steps do World.move(h,dx*4.7*STEP,dy*4.7*STEP,.26) end
  end
  local least=16
  for i=0,83 do for j=-13,13 do
    local u,v,n=-4.12+i*.1,j*.1,0
    if S.open(u,v) then
      for k=0,15 do push(u,v,cos(k*pi/8),sin(k*pi/8),12) if (h.u-u)^2+(h.v-v)^2>.09 then n=n+1 end end
      least=min(least,n)
    end
  end end
  check('the hero gets out of each corner',least>=7,least)
  -- A push straight into a mast leads around it.
  for _,p in ipairs{S.posts[1],S.posts[2]} do for k=0,15 do
    local c,n=cos(k*pi/8),sin(k*pi/8)
    if S.open(p[1]-c*.7,p[2]-n*.7) and S.open(p[1]+c*.7,p[2]+n*.7) then
      push(p[1]-c*.7,p[2]-n*.7,c,n,24)
      check('the way around a mast',(h.u-p[1])*c+(h.v-p[2])*n>.45,('%d: %.2f %.2f'):format(k,h.u,h.v))
    end
  end end
  -- The crew finds the hero from each place: around the cargo and over the stairs.
  local places,worst={},0
  for i=0,31 do for j=-6,6 do local u,v=-4.1+i*.25,j*.28 if S.open(u,v) then places[#places+1]={u,v} end end end
  check('places on the deck',#places>200,#places)
  local m=G.spawn('bandit',s.x,s.y) m.target=h
  for _=1,600 do
    local p,q=places[rnd(#places)],places[rnd(#places)]
    S.aboard(s,h,p[1],p[2]) S.aboard(s,m,q[1],q[2])
    local t=0
    while (m.u-h.u)^2+(m.v-h.v)^2>.5 and t<9 do
      t=t+STEP G.time=G.time+STEP
      local l=far(m,h) World.move(m,(h.x-m.x)/l*3*STEP,(h.y-m.y)/l*3*STEP,.26)
    end
    worst=max(worst,t-sqrt((p[1]-q[1])^2+(p[2]-q[2])^2)/3)
  end
  check('the crew finds the hero on the deck',worst<1.2,worst)
  -- Marks on the planks and shots from the deck go along with the ship.
  s=start{a=2,helm=true}
  local x,y=S.world(s,1.2,-.4)
  local dx,dy=s.fx,s.fy
  local z={x=x,y=y,r=1,t=9,delay=9,dx=dx,dy=dy,shapes={{x=x+.5,y=y}}}
  local bx,by=S.world(s,-1,.5)
  G.zones,G.traces={z},{{x=bx,y=by,r=1,t=0,age=0}}
  local a0,b0=S.localOf(s,x+.5,y)
  local shot={x=x,y=y,dx=1,dy=0,speed=0,life=9,source=h} G.shots={shot}
  local cat=G.spawn('wolf',s.x,s.y) S.aboard(s,cat,-1,.5) cat.jump={x0=bx,y0=by,x1=x,y1=y,t=0,time=99}
  local sx,sy=s.x,s.y
  sail(6,3)
  local u,v=S.localOf(s,z.x,z.y) check('a mark stays on its plank',z.ship==s and far(s,{x=sx,y=sy})>6 and abs(u-1.2)+abs(v+.4)<1e-6,('%.3f %.3f'):format(u,v))
  check('a mark turns with the deck',abs(z.dx*s.fx+z.dy*s.fy-1)<1e-6)
  u,v=S.localOf(s,z.shapes[1].x,z.shapes[1].y) check('the parts of a mark stay together',abs(u-a0)+abs(v-b0)<1e-6)
  u,v=S.localOf(s,G.traces[1].x,G.traces[1].y) check('a trace stays on its plank',abs(u+1)+abs(v-.5)<1e-6)
  check('a shot flies with the ship',abs(shot.x-x-(s.x-sx))+abs(shot.y-y-(s.y-sy))<1e-6)
  u,v=S.localOf(s,cat.jump.x1,cat.jump.y1) local a,b=S.localOf(s,cat.jump.x0,cat.jump.y0)
  check('a leap ends on its plank',abs(u-1.2)+abs(v+.4)<1e-6 and abs(a+1)+abs(b-.5)<1e-6)
  G.zones,G.shots,G.traces={},{},nil
  -- A champion leaps over the deck of a ship that sails, and it stays on board. Only a game with champions has this deed.
  if not G.crown then return end
  start() S.clear() s=S.new('trader',X0,Y0,{plan='patrol'}) S.leave(h) S.aboard(s,h,2,-1)
  cat=G.crown(G.spawn('wolf',s.x,s.y),3) S.aboard(s,cat,-1.6,-1)
  local leaps,left,air=0,nil,nil
  x,y=s.x,s.y
  for i=1,30*40 do
    h.hp,cat.hp,cat.target,cat.alert=h.max,cat.max,h,9
    run(STEP)
    if cat.jump and not air then leaps=leaps+1 end
    air=cat.jump
    if cat.ship~=s or not S.open(cat.u,cat.v) then left=i break end
  end
  check('a champion leaps on the deck and stays there',leaps>=1 and not left and far(s,{x=x,y=y})>1,leaps..' '..tostring(left))
end
-- Planks and companions -----------------------------------------------------------------------
local function pier()
  local s=start{}
  S.leave(h)
  h.x,h.y=416.5,399.9 h.z=World.z(h.x,h.y)
  local wolf=G.spawn('wolf',h.x-1,h.y,{pet={mob='wolf',name='Ash',hp=60},side='ally',fighter=true,name='Ash'})
  local friend=G.person{name='Tilda',look='noble',role='villager',x=h.x-.8,y=h.y+.3} friend.escort={kind='escort',toTown=3,town=1,title='Escort',gold=1}
  h.fx,h.fy=0,-1 G.give('rod',1)
  G.findFocus() check('the hero can call the ship',G.focus and G.focus.kind=='hail' and G.focus.ship==s,G.focus and G.focus.label)
  M.do_.hail(G.focus)
  G.findFocus() check('the ship comes only one time',not G.focus or G.focus.kind~='hail')
  check('the ship comes to the pier',far(s,h)<9 and wait(4,function() return s.plank and s.plank.t>=1 end),far(s,h))
  h.x,h.y=s.plank.x,s.plank.y G.findFocus()
  check('the plank is open',G.focus and G.focus.kind=='gangway')
  M.do_.gangway(G.focus)
  check('the hero goes on board',wait(6,function() return h.ship==s end) and h.z>S.SEA+10)
  check('the companions come on board',wait(6,function() return wolf.ship==s and friend.ship==s end))
  run(3) check('each one has a place',far(wolf,friend)>.4 and far(wolf,h)>.4)
  -- A foe on the pier follows the hero.
  local foe=G.spawn('bandit',416.5,399.9,{alert=30}) foe.target=h
  -- A long fight with the wolf on the pier is not the point here, so the foe keeps the hero as its target.
  check('a foe comes over the plank',wait(12,function() foe.alert,foe.target=30,h h.hp,wolf.hp,friend.hp=h.max,wolf.max,friend.max return foe.ship==s or foe.dead end))
  if not foe.dead then G.kill(foe,h) end
  -- The hero goes ashore, and the companions follow.
  h.hp=h.max
  S.aboard(s,h,s.plank.u,s.plank.v) run(.2) G.findFocus()
  check('the way ashore',G.focus and G.focus.kind=='gangway' and G.focus.label=='Go ashore')
  M.do_.gangway(G.focus)
  check('the hero goes ashore',wait(6,function() return not h.ship and not h.cross end) and dry() and World.clear(h.x,h.y,.26))
  h.x,h.y=413.5,399.5
  check('the companions go ashore',wait(12,function() return not wolf.ship and not friend.ship and not wolf.cross and not friend.cross end))
  check('the companions reach the hero',wait(8,function() return far(wolf,h)<3 and far(friend,h)<3 end))
  -- An arch takes the hero away. The ship remembers it, and the companions come along.
  s.plank=nil S.aboard(s,h) S.aboard(s,wolf) S.aboard(s,friend)
  local a=kit.P.arches[1]
  G.travel(a.x+1,a.y+3)
  check('an arch leads off the ship',not h.ship and s.back and World.clear(h.x,h.y,.26) and #s.deck==0)
  check('the companions come through the arch',far(wolf,h)<4 and far(friend,h)<4 and not wolf.ship and not friend.ship)
  run(2)
  S.embark(s)
  check('the way back to the ship',h.ship==s and not s.back and wolf.ship==s and friend.ship==s)
  run(1) check('the ship is near again',not s.away and h.ship==s and #s.deck==3)
end
-- Fights -----------------------------------------------------------------------------------------
-- The hero steers beside the enemy, at the distance of a good shot, and fires with one button.
local function duel(n)
  local s=start{helm=true,a=n%16}
  local a=n*2.4
  local e=S.new(n%4==0 and 'ghost' or 'pirate',X0+cos(a)*13,Y0+sin(a)*13,{a=a+n,crew={'bandit','bandit','bandit'}})
  local hits,wet=0,true
  local time=wait(240,function()
    h.hp=h.max
    if not dry() then wet=false end
    if s.sunk or e.sunk then return true end
    if s.aims and s.load[s.aims]<=0 then G.button('x',h) end
    -- A ship on the ropes fights on the deck, so the hero cuts them.
    if s.lash then S.part(s) end
    if not h.steers then S.helm(h) end
    local dx,dy=e.x-s.x,e.y-s.y
    local d=sqrt(dx*dx+dy*dy)
    dx,dy=dx/d,dy/d
    local side=s.fx*dy-s.fy*dx>0 and 1 or -1
    local k=max(-.7,min(.7,(d-6)*.35))
    s.wx,s.wy=S.steer(s,dy*side+dx*k,-dx*side+dy*k,d>9 and e or nil)
    World.move(h,s.wx,s.wy)
    return false
  end)
  hits=e.max-e.hp
  local wreck=s.sunk and s or e.sunk and e
  check('the hero is never on the sea in fight '..n,wet)
  check('shots hit in fight '..n,hits>30,hits)
  local won=e.sunk and true or false
  if s.sunk then
    check('the hero gets into the small boat',wait(4,function() h.hp=h.max return h.boat end) and dry())
    check('the small boat is clear of the hull',not S.at(h.x,h.y))
  end
  if wreck then run(9) check('the wreck is gone in fight '..n,wreck.gone) end
  return time,won
end
local function fights()
  local ended,won,total=0,0,0
  for n=1,20 do local t,w=duel(n) if t then ended,total=ended+1,total+t end if w then won=won+1 end end
  check('sea fights end',ended>=13,ended)
  check('the hero can win and lose a sea fight',won>=8,won)
  return ended,won,total/max(1,ended)
end
-- A ball makes holes, fire slows the ship down, and boards mend it.
local function damage()
  local s=start{helm=true}
  local top=0 sail(9,0,function() top=max(top,s.v) end)
  check('speed of a sound ship',top>4.5,top)
  check('a ship speeds up slowly',(function() s.v=0 sail(1,0) return s.v>.8 and s.v<2.2 end)(),s.v)
  while s.hp>s.max*.4 do S.hurt(s,20,nil,S.world(s,1.4,2)) end
  local n=0 for i=1,7 do if s.holes[i] then n=n+1 end end
  check('holes in the hull',n>=4 and n==s.wounds,n)
  s.burn=1
  local hp=s.hp sail(6,0) check('a fire eats the hull',s.hp<hp-10 and s.burn<1,s.hp)
  local slow=0 sail(8,0,function() slow=max(slow,s.v) end) check('a broken ship is slow',slow<top*.8,slow)
  h.pack={} G.give('board',40) s.burn=.5
  check('water ends the fire',P.mend(s) and s.burn==0)
  local before=G.count 'board'
  while s.hp<s.max do if not P.mend(s) then break end end
  n=0 for i=1,7 do if s.holes[i] then n=n+1 end end
  check('boards mend the hull',s.hp==s.max and n==0 and G.count 'board'<before)
  -- Peaceful ships: one stray ball makes no enemy. A guard fights the foes, and a trader flees from them.
  local r=S.new('royal',X0+9,Y0-8,{crew={'bandit'}})
  S.hurt(r,18,h) check('one stray ball',not r.angry) S.hurt(r,18,h) check('a broadside makes an enemy',r.angry and S.enemy(r,30)==s)
  S.clear() S.leave(h) h.x,h.y,h.boat=X0,Y0-24,nil h.shade=true
  r=S.new('royal',X0,Y0,{}) S.hire(r,G.person{name='Guard',look='guard',role='guard',x=X0,y=Y0}) local e=S.new('pirate',X0+12,Y0,{crew={'bandit'}})
  sail(50) check('a guard fights a pirate',r.hp+e.hp<r.max+e.max-60 and not r.angry,r.hp..' '..e.hp)
  S.clear()
  local t=S.new('trader',X0,Y0,{crew={'bandit'}}) e=S.new('pirate',X0+9,Y0,{crew={'bandit'}}) S.course(e,'hold')
  sail(14) check('a trader flees',far(t,e)>15,far(t,e))
  h.shade=nil
end
-- The plans of a ship, for the packs.
local function courses()
  local s
  local function foe(plan,x,y) s=start{helm=true} local e=S.new('pirate',X0+x,Y0+y,{crew={'bandit','bandit'},truce=1e9}) S.course(e,plan,s) return e end
  local e=foe('follow',14,-9) sail(24) check('follow',far(e,s)<9,far(e,s))
  e=foe('flee',6,-4) sail(14) check('flee',far(e,s)>16,far(e,s))
  e=foe('hold',9,0) sail(6) check('hold',e.v==0 and far(e,s)>8)
  e=foe('circle',10,-6) sail(14) local lo,hi=1e9,0 sail(40,nil,function() local d=far(e,s) lo,hi=min(lo,d),max(hi,d) end) check('circle',lo>3.4 and hi<12,('%.1f to %.1f'):format(lo,hi))
  e=foe('patrol',12,0) e.home={x=X0+6,y=Y0-4,r=10} local way,x,y=0,e.x,e.y hi=0 sail(60,nil,function() way,x,y=way+sqrt((e.x-x)^2+(e.y-y)^2),e.x,e.y hi=max(hi,far(e,e.home)) end) check('patrol',way>60 and hi<19,('%.0f %.0f'):format(way,hi))
  e=foe('board',9,-8) check('board',sail(30,nil,function() return e.lash==s end))
end
-- Crews --------------------------------------------------------------------------------------------
local function crews()
  -- One of the crew stands at the wheel until the hero comes on board, and later the next one takes the place.
  start()
  local e=S.new('pirate',X0+10,Y0-9,{crew={'bandit','brigand','bandit'},truce=1e9})
  check('a foe has a helmsman',wait(6,function() return e.mate and e.mate.steers end))
  run(8) check('the helmsman stays at the wheel',e.mate and e.mate.steers and abs(e.mate.u-S.HELM)<.01)
  S.leave(h) S.aboard(e,h,.2,.8) run(.2) check('the helmsman leaves the wheel for a fight',not e.mate and not e.crew[1].steers)
  check('the whole crew fights',wait(20,function() h.hp=h.max local n=0 for _,m in ipairs(e.crew) do if m.target==h then n=n+1 end end return n==3 end))
  S.leave(h) S.aboard(S.list[1],h,.1,.9)
  check('a helmsman after the fight',wait(20,function() return e.mate and e.mate.steers end))
  G.kill(e.mate,h) run(.2) check('nobody steers after a death',not e.mate)
  check('the next helmsman',wait(25,function() return e.mate and e.mate.steers end))
  -- A crew can be a creature, the data of a person or a person. It talks about the sea, and a merchant keeps the shop.
  local s=start{helm=true}
  local a,b,c,d=S.hire(s,sailor(1)),S.hire(s,G.person{name='Tilda',look='sailor',role='guard',x=s.x,y=s.y}),S.hire(s,'bandit'),S.hire(s,{name='Bram',look='merchant',role='goods',talk='noble'})
  check('the lines of a crew',a.talk=='sailor' and b.talk=='sailor' and d.talk==nil and S.hire(s,{name='Ada',look='noble',role='noble',talk='noble'}).talk=='noble')
  local heard,speak=nil,G.speak
  G.speak=function(m,line) heard=line end
  M.do_.talk{mob=a}
  G.speak=speak
  local known for _,line in ipairs(X.talk.sailor) do if line==heard then known=true end end check('a sailor speaks about the sea',known,heard)
  run(4,1,0) check('the crew of the hero is no foe',#s.crew==5 and a.ship==s and c.side=='ally' and h.hp==h.max and h.steers)
  M.unpack(M.parse(M.pack())) h=G.hero s=S.list[1]
  check('a save keeps the crew of the hero',#s.crew==5 and s.crew[1].name=='Sailor 1' and s.crew[3].mob=='bandit' and s.crew[3].side=='ally' and s.crew[5].talk=='noble')
  run(2,1,0) check('the crew sails on after the load',h.steers and s.crew[1].ship==s)
  -- A pack can keep the ship of a foe in the save, with the look of another kind.
  start() S.new('pirate',X0+12,Y0-8,{crew={'bandit','brigand'},keep=true,name='Last Laugh',style='ghost',goods={G.item('ruby',2)},home={x=X0+12,y=Y0-8,r=9}})
  M.unpack(M.parse(M.pack())) h=G.hero e=S.list[2]
  check('a save keeps the ship of a foe',e and e.name=='Last Laugh' and e.foe and not e.mine and #e.crew==2 and P.styleOf(e)=='ghost' and e.goods[1].n==2 and e.home.r==9 and S.enemy(e,40)==S.list[1])
  -- The hero can take an empty ship, and only the royal guard that still lives is angry.
  start() S.clear() S.leave(h) e=S.new('ghost',X0,Y0,{beaten=true}) S.aboard(e,h,S.HELM+.7,.2) G.findFocus()
  check('the wheel of an empty ship',G.focus and G.focus.kind=='helm')
  start() e=S.new('royal',X0,Y0-6,{crew={'bandit'},plan='hold'})
  S.hurt(e,60,h,e.x,e.y) check('a royal ship under fire is angry',e.angry)
  G.kill(e.crew[1],h) run(.2) S.hurt(e,60,h,e.x,e.y) check('an empty ship has no anger',e.beaten and not e.angry)
  -- The people of a ship that got angry are foes on the deck too, also after a load.
  local function foes(q) for _,m in ipairs(q.crew) do if m.side~='foe' or m.npc then return end end return #q.crew end
  local guards={{name='Ada',look='guard',role='guard'},{name='Ivar',look='knight',role='guard'}}
  start() e=S.new('royal',X0,Y0-6,{plan='hold',keep=true,crew=guards})
  check('the people of a royal ship are friends',e.crew[1].npc and e.crew[2].side=='ally')
  S.hurt(e,60,h,e.x,e.y) check('an angry crew',foes(e)==2)
  M.unpack(M.parse(M.pack())) h=G.hero e=S.list[2] check('a save keeps an angry crew',e.angry and foes(e)==2 and e.crew[2].name=='Ivar')
  S.leave(h) S.aboard(e,h,.2,.8) h.hp=h.max run(1)
  check('the hero can strike an angry crew',G.aim(4)) check('an angry crew strikes',wait(8,function() return h.hp<h.max end))
  for k=#e.crew,1,-1 do G.kill(e.crew[k],h) end run(.2) check('the hero beats an angry crew',e.beaten and not e.angry)
  -- People on the ship of a foe are foes. A pack can move a member to another ship, or give a ship with its living crew to the hero.
  s=start() e=S.new('pirate',X0,Y0-6,{plan='hold',keep=true,crew=guards}) check('people on a pirate ship are foes',foes(e)==2)
  a=e.crew[1] S.hire(s,a) check('a member changes the ship',#e.crew==1 and #s.crew==1 and a.ship==s and a.side=='ally' and a.npc)
  S.take(e) h.hp=h.max run(6) check('a crew that gives up is no foe',#e.crew==1 and e.crew[1].side=='ally' and e.crew[1].npc and h.hp==h.max)
  -- The hero can take a ship when the pack of its crew is missing.
  start() S.new('pirate',X0,Y0-9,{keep=true,crew={'bandit'}}) c=M.parse(M.pack()) c.ships[2].crew={'nobody_knows'} M.unpack(c) h=G.hero e=S.list[2]
  check('a ship without the pack of its crew',#e.crew==0 and e.beaten and not e.foe)
  -- A ship that the hero won keeps its goods and is a target again.
  s=start() e=S.new('pirate',X0,Y0-6,{crew={'bandit'},plan='hold',goods={G.item('ruby',2),G.item('board',9)}}) G.kill(e.crew[1],h) run(.2)
  S.leave(h) S.aboard(e,h,S.HELM+.6,0) S.take(e) S.helm(h)
  local n=0 for _,it in ipairs(e.store) do n=n+it.n end check('the goods of a won ship are in its chest',n==11 and #e.goods==0,n)
  local foe=S.new('pirate',X0+12,Y0-8,{crew={'bandit','bandit'}})
  check('foes attack a won ship',S.enemy(foe,30)==e and not e.beaten and wait(40,function() h.hp=h.max return e.hp<e.max end))
end
-- Odd cases -----------------------------------------------------------------------------------------
local function cases()
  -- A blink takes the hero away from the wheel, on the deck or into the sea.
  local s=start{helm=true} run(.5)
  h.x,h.y=S.world(s,.2,.8) run(.1) check('a blink on the deck',not h.steers and not s.pilot and h.ship==s and abs(h.u-.2)<.2)
  S.helm(h) h.x,h.y=S.world(s,0,5) run(.1) check('a blink into the sea',dry() and not h.steers and not s.pilot)
  -- A hero in the air gets neither a boat nor a deck.
  s=start() S.leave(h) h.x,h.y,h.air=X0+14,Y0,40 run(.2) check('no boat for a hero in the air',not h.boat)
  h.x,h.y=S.world(s,.5,0) h.air=40 run(.2) check('no deck for a hero in the air',not h.ship) h.air=nil
  -- The menu opens on a plank, and nobody sleeps near an enemy.
  s=start() h.cross={t=0,deck=s,u0=0,v0=0,u1=1,v1=1,t1=9} check('the menu on a plank',not G.button('start',h) and not G.button('back',h)) h.cross=nil
  local e=S.new('pirate',X0+8,Y0-5,{crew={'bandit','bandit'}}) run(3)
  local t=G.clock G.quiet=20 S.hurt(s,20,e,s.x,s.y) M.sleep() check('no sleep in a sea fight',G.clock-t<60,G.clock-t)
  -- The line of a fisher stays beside the ship.
  s=start() G.give('rod',1) S.leave(h) S.aboard(s,h,.1,1.5) h.fx,h.fy=s.fy,-s.fx G.findFocus()
  check('a place to fish on the deck',G.focus and G.focus.kind=='fish') M.act()
  t=h.fishing and h.fishing.x-h.x for _=1,30 do s.v=3 run(STEP) end
  check('the line follows the ship',t and (not h.fishing or abs(h.fishing.x-h.x-t)<.2))
  -- Balls hit a creature of the sea and a foe on the shore.
  s=start{helm=true}
  local x,y=S.world(s,0,5)
  local m=G.spawn('sea_serpent',x,y)
  for _=1,3 do s.load={[1]=0,[-1]=0} S.fire(s,1) for _=1,60 do m.x,m.y=S.world(s,0,5) run(STEP) if m.dead then break end end end
  check('a ball hits a creature of the sea',m.dead or m.hp<m.max-5,m.hp)
  -- Fire that the hero began sinks a ship for the hero, and a wreck shows no cone.
  start() e=S.new('pirate',X0+9,Y0-7,{plan='hold',crew={'bandit'}}) e.volley={side=1,t=1,time=1.25}
  local by G.on('ship_sunk',function(q,k) if q==e then by=k end end)
  S.hurt(e,20,h,e.x,e.y) e.hp,e.burn=2,1 wait(9,function() return e.sunk end)
  check('the hero sinks a ship with fire',by==h) check('a wreck has no cone',not e.volley)
  -- People and pets leave each wreck.
  start() e=S.new('trader',X0+12,Y0-8,{plan='hold',crew={sailor(1),sailor(2),sailor(3)}})
  m=wolf(e,{stay=true}) run(.5) check('people on a trader',#e.crew==3) S.sink(e) run(10)
  t=m.ship for _,q in ipairs(S.waiting) do if q==m then t=true end end
  check('nobody stands on the sea beside a wreck',not drowned(),drowned()) check('the pet of a wreck lives',t and not m.dead)
  s=start() m=wolf(s) S.launch(s) run(.5) S.clear() S.waiting={m} h.boat=true G.die() run(1) check('the pet of a hero who fell at sea',not wet(m) or #S.waiting==1)
  -- A thing that left the game is not on the deck.
  s=start() m=G.spawn('wisp',s.x,s.y,{side='ally',follow=true,summon=99}) S.aboard(s,m,1,0) run(.2)
  for i,q in ipairs(G.mobs) do if q==m then table.remove(G.mobs,i) end end run(.2)
  t=nil for _,q in ipairs(s.deck) do if q==m then t=true end end check('a creature that left the game',not t)
  -- A crew that is on the plank while the hero travels comes back to a deck.
  s=start() e=S.new('pirate',X0,Y0-5.2,{plan='hold',crew={'bandit','bandit','bandit'}}) S.board(s,e)
  wait(14,function() h.hp=h.max return s.plank and s.plank.t>=1 end)
  wait(14,function() h.hp=h.max for _,q in ipairs(e.crew) do if q.cross and not q.ship then return true end end end)
  G.travel(kit.P.towns[1].x,kit.P.towns[1].y+3,true) run(1) S.embark(s) run(2)
  t=0 for _,q in ipairs(e.crew) do for _,o in ipairs(G.mobs) do if o==q and q.ship then t=t+1 end end end check('no lost member of a crew',t==#e.crew,t)
  -- A rider goes on board on foot. His steed stays on the shore, and it comes at each shore when he calls it.
  start() S.leave(h) h.x,h.y=416.5,399.9 s=S.call(h.x,h.y) wait(6,function() return s.plank and s.plank.t>=1 end)
  local bess=G.win('horse','Bess') h.pets={{mob='wolf',name='Ash',hp=60}} m=G.callPet(h.pets[1],h.x-1,h.y) t=G.callPet(bess,h.x+1,h.y)
  G.ride(t) check('a rider at the pier',wait(3,function() return h.mount and not h.seat end))
  h.x,h.y=s.plank.x,s.plank.y M.do_.gangway{ship=s} check('a rider leaves the saddle at the plank',not h.mount and h.cross)
  check('a rider goes on board on foot',wait(6,function() return h.ship==s end) and not h.mount)
  run(4) check('the wolf comes on board',m.ship==s) t=G.findPet(bess) check('the steed stays ashore',not t or not t.ship and not t.cross and not wet(t))
  G.ride() G.callSteed(bess) run(2) t=G.findPet(bess) check('no steed on a deck',not h.mount and (not t or not t.ship and not t.comes))
  S.cross(h) wait(6,function() return not h.ship and not h.cross end) h.x,h.y=413.5,399.5
  check('the wolf goes ashore',wait(14,function() return not m.ship and not m.cross end) and not wet(m))
  G.ride() check('the steed comes at the shore',wait(5,function() return h.mount and not h.seat end))
  h.x,h.y=s.plank.x,s.plank.y S.cross(h,s) run(.3) S.sink(s) run(.2) check('no rider in the small boat',not (h.boat and h.mount))
  -- Pirates come to a pier. Their ship stays there with its helmsman, and the others go ashore, one after the other.
  start() S.clear() S.leave(h) h.boat=nil h.x,h.y=413.5,399.5
  e=S.new('pirate',421,391,{crew={'bandit','brigand','bandit','bandit','bandit'}})
  check('a pirate ship comes to a pier',S.moor(e) and S.land(e) and wait(20,function() h.hp=h.max return e.plank and e.plank.t>=1 end))
  local close=9
  t=wait(20,function()
    h.hp=h.max
    local n,last=0,nil
    for _,q in ipairs(e.crew) do
      local c=q.cross
      if c and c.t>c.t1 then if last then close=min(close,far(last,q)) end last=q elseif not q.ship and not c then n=n+1 end
    end
    return n==4
  end)
  check('pirates go ashore',t and e.plank and not e.lands and e.mate and e.mate.ship==e,t) check('one pirate after the other',close>.3,close)
  run(4) check('nobody of a landing stands on the sea',not drowned(),drowned())
  -- A pirate who sees the hero from the deck takes the plank, and an archer shoots from the deck.
  h.x,h.y=G.place(e.plank.x-2,e.plank.y) for i=#e.crew,1,-1 do if e.crew[i]~=e.mate then G.kill(e.crew[i],h) end end
  local function guard(id) m=S.hire(e,id) S.aboard(e,m,S.spot(e,e.plank.u,e.plank.v)) h.hp=h.max end
  guard('bandit') check('a pirate hunts the hero on the shore',wait(12,function() h.hp=h.max return not m.ship and not m.cross end)) G.kill(m,h)
  guard('brigand') check('an archer shoots from the deck',wait(12,function() return h.hp<h.max end) and m.ship==e)
  -- Ships at one pier do not overlap.
  start() S.clear() S.leave(h) h.boat=nil h.x,h.y=416.5,399.9
  for i=1,6 do S.new('own',420,392,{mine=true,name='Ship '..i}) end run(4)
  t=true for _,q in ipairs(S.list) do if not S.fits(q,q.x,q.y,q.fx,q.fy) then t=false end end check('many ships at one pier',#S.list>=3 and t,#S.list)
  -- The hero is in a cave while the ship waits, also after a load.
  start() S.leave(h) h.x,h.y=416.5,399.9 S.call(h.x,h.y) run(3)
  local l=kit.P.dungeons[1].levels[1] G.travel(l.ux+1,l.uy+1) run(3)
  M.unpack(M.parse(M.pack())) h=G.hero run(2) s=S.list[1] check('the ship waits during a cave',#S.list==1 and not h.ship and h.y>=D.LAND)
  S.embark(s) run(1) check('from the cave to the deck',h.ship==s and not s.away)
end
-- Each item and each spell works on a deck. Then a night passes, and foes attack for 90 seconds.
local function seafarer()
  local s=start()
  local before={} for y=440,500 do for x=360,430 do local i=World.at(x,y) before[i]=World.thing[i]*1000+World.floor[i] end end
  local function back() if not h.ship then h.boat=nil S.leave(h) S.aboard(s,h,.1,.9) end end
  for id,d in pairs(X.items) do if not d.slot and d.kind~='gold' then
    local it=G.item(id,1) h.pack,h.hp,h.potionT,h.foodT={it},h.max*.5,0,0 G.weigh()
    local ok,err=pcall(M.use,it) G.placing=nil run(STEP*2)
    if not (ok and dry()) then check('the item '..id..' on a deck',false,err) end
    back()
  end end
  local foe
  for _,q in ipairs(X.spells) do
    if not foe or foe.dead then foe=G.spawn('bandit',s.x,s.y) S.aboard(s,foe,2,.4) end
    h.spells[q.id],h.mana,h.hp,h.gather=true,h.maxMana,h.max,nil
    for _,p in ipairs(q.parts) do G.give(p[1],p[2]) end
    G.target=foe
    local ok,err=pcall(function() G.cast(q.id) run(2) end)
    if not (ok and dry()) then check('the spell '..q.id..' on a deck',false,err) end
    back()
  end
  local n=0 for i,v in pairs(before) do if World.thing[i]*1000+World.floor[i]~=v then n=n+1 end end
  check('the sea is the same after all items and spells',n==0,n) check('nobody stands on the sea after the spells',not drowned(),drowned())
  s=start() kit.clean() G.spawnT,G.raidT,G.nightT,G.clock=0,700,0,22*60
  local wild
  for _=1,30*60 do h.hp=h.max run(STEP) for _,m in ipairs(G.mobs) do if m.ship and not m.pet then wild=m.name end end wild=wild or drowned() if wild then break end end
  check('no wild creature on a deck at night',not wild and h.ship==s,wild)
  s=start{helm=true} kit.clean()
  for i=1,6 do S.new(i%2==0 and 'pirate' or i==3 and 'royal' or 'trader',X0+i*9-20,Y0-14+i%3*9,{crew={'bandit','brigand',sailor(i)}}) end
  local fault
  for i=1,30*90 do
    if not s.gone then s.hp,s.burn=s.max,0 end h.hp=h.max
    local ok,err=pcall(run,STEP,cos(i/400),sin(i/290))
    fault=not ok and err or not dry() and 'the hero' or drowned()
    if fault then break end
    if s.lash and i%200==0 then S.part(s) end
    if h.ship and not h.steers and i%100==0 then S.helm(h) end
  end
  check('90 seconds among 7 ships',not fault,fault)
end
-- Boarding ----------------------------------------------------------------------------------------
local function boarding()
  -- The hero throws the hooks, clears the deck, opens the chest and takes the ship.
  local told={}
  for _,name in ipairs{'ship_boarded','ship_beaten','ship_taken','ship_sunk'} do G.on(name,function(a) told[name]=a end) end
  local s=start{helm=true}
  local e=S.new('pirate',X0,Y0-5.6,{crew={'bandit','bandit','bandit'},goods={G.item('ruby',2),G.item('board',9)},plan='hold'})
  run(STEP)
  G.button('a',h) check('the hooks fly',s.lash==e and told.ship_boarded==e and not h.steers)
  check('a plank joins the decks',wait(14,function() h.hp=h.max return s.plank and s.plank.t>=1 end) and s.plank.to==e and e.plank.to==s)
  local x,y=S.world(e,e.plank.u,e.plank.v) check('the two ends of the plank meet',sqrt((s.plank.x-x)^2+(s.plank.y-y)^2)<.05)
  check('the hero crosses',(h.ship==e or S.cross(h)) and wait(8,function() h.hp=h.max return h.ship==e end))
  check('the crew fights',wait(12,function() local n=h.hp<h.max h.hp=h.max return n end) and #e.crew==3)
  for k=3,1,-1 do G.kill(e.crew[k],h) end run(STEP)
  check('the deck is clear',e.beaten and told.ship_beaten==e and not e.foe and #e.crew==0)
  run(1) h.u,h.v=S.CHEST[1]+.75,S.CHEST[2] h.x,h.y=S.world(e,h.u,h.v) h.sx,h.sy=h.x,h.y G.findFocus()
  check('the chest of the beaten ship',G.focus and G.focus.kind=='seachest')
  h.u,h.v=S.HELM,.3 h.x,h.y=S.world(e,h.u,h.v) h.sx,h.sy=h.x,h.y G.findFocus()
  check('the free wheel',G.focus and G.focus.kind=='helm')
  M.do_.helm(G.focus) check('the hero takes the ship',wait(3,function() return h.steers end) and e.mine and told.ship_taken==e and S.mine(true)==e)
  run(2,1,0) check('the ropes are cut',not s.lash and not e.lash and not s.plank)
  -- A foe comes alongside a slow ship and sends its crew.
  local ropes,planks,total=0,0,0
  for n=1,20 do
    s=start{a=rnd(16)}
    local a=rnd()*2*pi
    e=S.new('pirate',X0+cos(a)*13,Y0+sin(a)*13,{a=rnd()*2*pi,crew={'bandit','bandit','bandit'}})
    local t=sail(60,nil,function() h.hp=h.max return e.lash end)
    if t then ropes,total=ropes+1,total+t if sail(14,nil,function() return e.plank end) then planks=planks+1 end end
  end
  check('pirates come alongside',ropes==20 and planks==20 and total/20<16,('%d %d %.1f s'):format(ropes,planks,total/20))
  check('the crew comes over',wait(14,function() h.hp=h.max local n=0 for _,m in ipairs(e.crew) do if m.ship==s then n=n+1 end end return n>=2 end))
  -- The hero leaves in the small boat. The crew goes back and cuts the ropes.
  P.launch(s) check('the small boat of the ship',h.boat and not h.ship and dry() and not S.at(h.x,h.y))
  h.shade=true
  check('the crew goes home',wait(24,function() return not e.lash end))
  for _,m in ipairs(e.crew) do check('each pirate is on the own deck',m.ship==e) end
  h.shade=nil
  return total/20
end
-- Losses ------------------------------------------------------------------------------------------
local function losses()
  local s=start{helm=true}
  local wolf=wolf(s)
  s.store={G.item('ruby',3),G.item('board',5)}
  S.sink(s)
  local wet=true
  local t=wait(5,function() if not dry() then wet=false end return h.boat end)
  check('the hero leaves the wreck in time',t and t>1 and t<3 and wet,t)
  check('the companion waits',#S.waiting==1 and S.waiting[1]==wolf)
  run(8) check('the wreck is gone',s.gone and #S.list==0 and h.boat)
  local chest for _,b in ipairs(G.bodies) do if b.afloat then chest=b end end
  check('the goods float',chest and chest.name=='Sea chest' and chest.goods==2 and #chest.items==2 and S.sea(chest.x,chest.y))
  h.x,h.y=chest.x+1,chest.y G.findFocus() check('the hero reaches the goods',G.focus and G.focus.kind=='body' and G.focus.body==chest)
  h.boat=nil h.x,h.y=G.place(413.5,399.5) run(.2)
  check('the companion comes back',#S.waiting==0 and far(wolf,h)<4 and #G.mobs==1)
  -- The hero stands on the deck of an enemy that sinks, or on a plank.
  s=start{} local e=S.new('pirate',X0,Y0-5.2,{plan='hold'}) S.board(s,e) wait(14,function() return s.plank and s.plank.t>=1 end)
  S.cross(h) run(.5) check('on the plank',h.cross and not h.ship) S.sink(s) run(.1)
  check('a plank that falls',h.boat and not h.cross and dry())
  s=start{} e=S.new('pirate',X0,Y0-5.2,{plan='hold'}) S.leave(h) S.aboard(e,h) S.sink(e,h)
  check('the hero leaves the ship of the enemy',wait(4,function() return h.boat end) and dry())
  -- The hero falls on a deck. A new life can start on the deck or on the sea.
  s=start{} G.die() check('the hero falls on the deck',h.shade) run(2) check('the shade leaves the ship',not h.ship)
  local body for _,b in ipairs(G.bodies) do if b.hero then body=b end end check('the remains stay on the deck',body and body.ship==s)
  G.revive(1) run(1) check('a new life on the deck',not h.shade and h.ship==s)
  S.leave(h) h.x=h.x+8 run(1) check('a new life on the sea',h.boat and dry())
end
-- Saves --------------------------------------------------------------------------------------------
local function saves()
  local s=start{helm=true,a=5,hp=150}
  s.name,s.sail='Night Otter',4 s.store={G.item('ruby',3)}
  h.pets={{mob='wolf',name='Ash',hp=60}}
  sail(5,1)
  local x,y=s.x,s.y
  local old=assert(M.parse(M.pack()),'a save with a ship does not parse')
  M.unpack(old) h=G.hero
  s=S.list[1]
  check('a save keeps the ship',#S.list==1 and s.name=='Night Otter' and s.sail==4 and s.mine and s.hp<=150 and s.hp>140 and s.store[1].n==3 and far(s,{x=x,y=y})<1)
  check('the hero is at the wheel again',h.ship==s and h.steers and s.pilot==h and dry())
  local wolf for _,m in ipairs(G.mobs) do if m.pet then wolf=m end end check('the pet is on the deck',wolf and wolf.ship==s)
  run(4,-1,0) check('the ship sails after the load',far(s,{x=x,y=y})>1 and h.ship==s)
  -- A hero whose ship sinks starts in the small boat.
  S.sink(s) run(.5) check('the wreck is not in the save',#M.parse(M.pack()).ships==0)
  M.unpack(M.parse(M.pack())) h=G.hero check('a save on a wreck',#S.list==0 and h.boat and dry())
  -- An older save has no ships. A pack can be absent, a new coast can cover the place, and a file can be wrong.
  -- Without a ship, the hero sits in the small boat or stands on the closest open ground.
  s=start{helm=true}
  local text=M.pack()
  local function load(change) local t=M.parse(text) change(t) M.unpack(t) h=G.hero run(1) check('the hero is dry after the load',dry()) return S.list[1] end
  check('a save without ships',not load(function(t) t.ships=nil end) and not h.ship)
  check('a save with wrong ships',not load(function(t) t.ships='x' end) and not h.ship)
  s=load(function(t) t.ships[1].kind='galleon' end) check('a look of a missing pack',s and s.kind=='own' and h.ship==s)
  local town=kit.P.towns[1]
  s=load(function(t) t.ships[1].x,t.ships[1].y=402,430 end) check('land over the old place',s and S.room(s,s.x,s.y,s.fx,s.fy) and h.ship==s)
  s=load(function(t) t.ships[1].x,t.ships[1].y=town.x,town.y end) check('a place far from the sea',s and S.room(s,s.x,s.y,s.fx,s.fy) and h.ship==s,s and s.x)
  check('no new ship on dry land',not S.new('own',town.x,town.y))
  -- One wrong value does not stop the game, and it does not make a wrong ship.
  local wrong={['no place']={'x'},['a far place']={'x',1e9},['a text for a heading']={'a','north'},['no health']={'hp'},['no health left']={'hp',0},['a text for the health']={'hp','x'},['no top of the health']={'max'},
    ['an unknown item']={'store',{{id='moon_blade',n=1},{id='ruby',n=2}}},['a text for the store']={'store','x'},['wrong goods']={'goods',{5,'x',{}}},['a sail of a later version']={'sail',99},['a text for a sail']={'sail','red'},
    ['no place on the deck']={'hero',{}},['a text for the hero']={'hero','x'},['a table for a name']={'name',{}},['a wrong crew']={'crew',{5,'moon_beast',{look='x'},{look='sailor',role='guard'}}},['a number for a style']={'style',7}}
  for name,q in pairs(wrong) do
    s=load(function(t) t.ships[1][q[1]]=q[2] end)
    local ok=s and s.hp>0 and s.hp<=s.max and type(s.name)=='string' and P.styles[P.styleOf(s)]
    if ok then for _,it in ipairs(s.store) do ok=ok and G.itemName(it) and G.value(it) end M.parse(M.pack()) end
    check('a save with '..name,ok)
  end
  check('a save with a number for a ship',not load(function(t) t.ships[1]=7 end))
  -- A won ship keeps its look, and a ship that waits remembers the way back.
  s=start{kind='pirate'} S.take(s) s.back=true S.leave(h) h.x,h.y=G.place(413.5,399.5)
  M.unpack(M.parse(M.pack())) h=G.hero s=S.list[1]
  check('a won ship in the save',s and s.kind=='pirate' and s.mine and not s.foe and s.back and not h.ship)
  -- A new realm has no ships.
  h=kit.new() check('a new realm',#S.list==0)
end
-- Pictures -------------------------------------------------------------------------------------------
-- The shapes, the depth and the size of the hull at 32 headings with all holes, and of the masts at 16 headings with rolled, half and full sails.
local function shapes()
  local ffi=require 'ffi'
  local Models,Rig=require 'models',require 'rig'
  local out=ffi.new('tk_shape[?]',4096)
  local most={hull=0,mast=0}
  local past=ffi.new('float[27]')
  for kind,style in pairs(P.styles) do
    for part=0,style.masts do
      local name=part==0 and 'hull' or 'mast'
      local look=Models.look(name,P.options(kind,part==0 and 'hull' or part))
      local ok=true
      -- c is the state of the sails and the turn of the yards.
      for k=0,part==0 and 15.5 or 15,part==0 and .5 or 1 do for c=0,part==0 and 0 or 8 do
        local n=Models.trace(look,k*pi/8-pi/4,{holes=127,set=floor(c/3)/2,fill=1,brace=(c%3-1)*.81,lee=1,past=past},out,0)
        most[name]=max(most[name],n)
        local x0,y0,x1,y1=Rig.bounds()
        if x1-x0>1020 or y1-y0>508 then ok=false end
        for i=0,n-1 do
          local q=out[i]
          local t=floor(q.a/32)
          local z=t==0 and max(abs(q.az),abs(q.bz))+max(q.aw,q.bw) or t==1 and abs(q.az)+sqrt(q.cy) or t==2 and max(abs(q.bz),abs(q.bw),abs(q.cy)) or t==3 and abs(q.bx) or 0
          if not (z<250) then ok=false end
        end
      end end
      check('the size of the picture of '..kind..' '..part,ok)
    end
  end
  check('shapes of a hull',most.hull<=290,most.hull) check('shapes of a mast',most.mast<=66,most.mast)
end
-- The painter runs here with a stand-in for LÖVE, so each course, each state and each mark gives a picture.
local function painter()
  local ffi=require 'ffi'
  local A=require 'atlas'
  local data,before,old=A.data,love,{}
  local names={'render','stage','fleet'}
  local thing thing=setmetatable({},{__index=function() return function() return thing end end})
  local kept={}
  local function bytes(n) local b=ffi.new('uint8_t[?]',type(n)=='number' and n or #n) kept[#kept+1]=b return {getFFIPointer=function() return b end} end
  local graphics=setmetatable({getSupported=function() return {instancing=true} end,getSystemLimits=function() return {multicanvas=4,texturesize=4096} end},{__index=function() return function() return thing end end})
  love={graphics=graphics,data={newByteData=bytes,newDataView=function() return thing end},image={newImageData=function() return thing end}}
  for _,name in ipairs(names) do old[name]=package.loaded[name] package.loaded[name]=nil end
  local R=require 'render' R.load() R.prepare() R.resize(320,240)
  -- Count the quads that the painter of the ships writes, and measure the picture in the colour 1. The painter takes the function when it loads.
  local written,left,right,corner=0,0,0,R.corners
  R.corners=function(x0,y0,u0,v0,x1,y1,u1,v1,x2,y2,u2,v2,x3,y3,u3,v3,r,...)
    written=written+1
    if r==1 then left,right=min(left,x0),max(right,x1) end
    corner(x0,y0,u0,v0,x1,y1,u1,v1,x2,y2,u2,v2,x3,y3,u3,v3,r,...)
  end
  local Stage,F,Models=require 'stage',require 'fleet',require 'models' F.bind(G)
  local list,count={},0
  local scene={list=list,particles={},lights={},ambient={1,1,1},lampPower=.9,time=0,wind=.6,weatherPower=0,inside=0}
  local lamps=0
  local draw={lamp=function() lamps=lamps+1 end,push=function(e) if G.carry and G.carry(e) then return end count=count+1 list[count]=e e.depth=e.depth2 or e.x+e.y end}
  local most=0
  -- Draw one picture. It has at least this number of quads. others shows more figures after the hero and before the ships.
  local function frame(s,least,others)
    count,lamps=0,0
    scene.time=scene.time+STEP
    scene.x,scene.y,scene.camx,scene.camy=s.x,s.y,(s.x-s.y)*16,(s.x+s.y)*8-S.SEA
    Stage.begin()
    for _,m in ipairs(s.deck) do if m.hp and not m.body then m.z=m.z or S.SEA+S.DECK draw.push(m) end end
    if others then G.carry(h) others() end
    local own,ordered=count,true
    F.scene(scene,draw)
    -- The scene is quick only with pieces in the order of their depth.
    for i=own+2,count do if list[i].depth<list[i-1].depth then ordered=false end end
    Stage.finish()
    for i=count+1,#list do list[i]=nil end
    table.sort(list,function(a,b) return a.depth<b.depth end)
    scene.count=count
    R.draw(scene,true)
    most=max(most,R.stats.quads)
    local ok=ordered and R.stats.quads>=(least or 200)
    for i=1,count do local z=list[i].depth if not (z>s.x+s.y-60 and z<s.x+s.y+60) then ok=false end end
    return ok
  end
  for kind in pairs(P.styles) do
    local s=start{kind=S.kinds[kind] and kind}
    s.set,s.style=1,kind
    G.zones={{n=2,x=s.x,y=s.y,r=1.6,half=.5,dx=1,dy=0,t=1,time=2}} s.holes={true,true,true,true,true,true,true}
    local ok=true
    for k=0,47,(kind=='own' or kind=='pirate') and 1 or 3 do
      s.a=k*pi/24 s.fx,s.fy=cos(s.a),sin(s.a)
      s.v,s.w,s.want=k%3,k%2*.3,true
      s.roll,s.pitch,s.burn=(k%5-2)*.03,(k%7-3)*.015,k%4*.3
      if k==21 then S.fire(s,1) S.fire(s,-1) end
      S.carry=nil
      for i=1,#s.deck do local m=s.deck[i] m.x,m.y=S.world(s,m.u,m.v) m.sx,m.sy=m.x,m.y end
      if not frame(s) then ok=false end
    end
    check('pictures of '..kind,ok) check('light at night on '..kind,lamps>=2,lamps)
    S.sink(s) ok=true
    for _=1,35 do S.update(.26) if s.gone then break end if not frame(s,s.sunk<5 and 100 or 0) then ok=false end end
    check('pictures of the end of '..kind,ok and s.gone)
  end
  -- In a slow turn, the picture of the hull stays close to the true heading, and no yard shows only its end.
  -- The sea in front of a column comes after it. So a column does not reach down over more rows of tiles than it covers.
  -- The light shines through the sails, so no mast has many dark pieces of cloth. The shader gives a dark shade to a piece with less than .06 of the light.
  local s=start()
  local bend,yard,below,wide,strips,last,dark=0,1,0,0,0,0,0
  local out=ffi.new('tk_shape[?]',512)
  for i=0,255 do
    s.a=i*pi/128 s.fx,s.fy=cos(s.a),sin(s.a) s.set,s.roll,s.pitch=i%3/2,(i%5-2)*.03,(i%7-3)*.02 S.carry=nil
    for j=1,#s.deck do local m=s.deck[j] m.x,m.y=S.world(s,m.u,m.v) m.sx,m.sy=m.x,m.y end
    local n=F.stats.strips
    for _=1,6 do n=F.stats.strips frame(s) end
    local v=s.view
    bend=max(bend,abs((v.hull.k-i/16+8)%16-8)) yard=min(yard,abs(cos(v.k*pi/8-v.brace-pi/4)))
    for _,q in ipairs(v.set==1 and v.masts or {}) do
      local count=0
      for j=0,Models.trace(q.look,q.angle,q.pose,out,0)-1 do
        local c=out[j]
        if floor(c.a/32)==2 and c.a%32<9 and .64*sqrt(max(0,1-c.cz*c.cz-c.cw*c.cw))-.46*c.cz-.62*c.cw<.06 then count=count+1 end
      end
      dark=max(dark,count)
    end
    n=F.stats.strips>n and F.stats.strips-n or F.stats.strips strips=max(strips,n)
    for j=1,n do
      local c=v.strips[j]
      local p,q=v.ribs[c.i],v.ribs[c.i+1]
      below=max(below,max(p.sf,q.sf)-(c.depth2-s.x-s.y)) wide,last=max(wide,q.x-p.x),max(last,c.i)
    end
  end
  -- Against the wind the yards keep their side, also when the helmsman corrects the course.
  local changes=0
  s=start() s.set=1
  for i=1,60 do
    local v=s.view and s.view.brace
    s.a=atan2(-S.WY,-S.WX)+(i%2*2-1)*.02 s.fx,s.fy=cos(s.a),sin(s.a) S.carry=nil
    for _=1,6 do frame(s) end
    if i>1 and s.view.brace~=v then changes=changes+1 end
  end
  check('the yards keep their side',changes==0 and abs(s.view.brace)>.5,changes)
  check('the hull turns with small steps',bend<.6,bend) check('no yard shows only its end',yard>.35,yard)
  check('no dark sails',dark<=4,dark)
  check('the sea does not cut a column',strips>20 and below<2 and wide<18.1 and last<50,('%d columns, %.2f rows, %.1f pixels, line %d'):format(strips,below,wide,last))
  -- The cone of the cannons covers the same area in each heading, and nothing twice. A piece lies on one row of tiles and comes right after it, so a hull hides the part below it.
  s=start()
  local wrong,least,largest,pieces=0,1e9,0,0
  local size,count
  local pen={lamp=function() end,push=function(e)
    local lo,hi=(min(e.b,e.d,e.f,e.h)+S.SEA)/8,(max(e.b,e.d,e.f,e.h)+S.SEA)/8
    if e.depth2+2>lo+.75 or e.depth2+2<hi-1.2 then wrong=wrong+1 end
    count=count+1
    if e.t>100 then size=size+abs(e.a*e.d-e.c*e.b+e.c*e.f-e.e*e.d+e.e*e.h-e.g*e.f+e.g*e.b-e.a*e.h)/2 end
  end}
  for i=0,63 do
    s.a=i*pi/32 s.fx,s.fy=cos(s.a),sin(s.a) S.carry=nil
    h.x,h.y=s.x,s.y frame(s)
    size,count=0,0
    F.cone(s,i%2*2-1,255,214,110,2000,i%5/4,pen)
    least,largest,pieces=min(least,size),max(largest,size),max(pieces,count)
  end
  check('the pieces of a cone',wrong==0 and pieces<90 and least>largest*.94,('%d wrong, %d pieces, %.0f to %.0f'):format(wrong,pieces,least,largest))
  -- Three ships in a fight with fire, people and cones on the water.
  s=start{helm=true}
  for k=0,1 do local e=S.new(k==0 and 'pirate' or 'royal',X0-2+k*7,Y0-6+k*3,{a=k,crew={'bandit','bandit','bandit','bandit'},plan='hold'}) e.set,e.burn,e.volley=1,1,{side=1,t=.5,time=1.2} end
  most=0
  for _=1,20 do s.aims,s.showBoth,s.burn=1,true,1 S.update(STEP) for _,q in ipairs(S.list) do q.set=1 S.fire(q,1) S.fire(q,-1) q.load={[1]=0,[-1]=0} end frame(s) end
  check('three ships in one view',F.stats.ships==3 and most<=2200,F.stats.ships..' '..most)
  local quads=most
  -- More ships cost more time, but they stop nothing. A pack can add a kind and a look, and an unknown look becomes the one of the hero.
  S.kinds.raft,P.styles.raft={name='Raft'},{}
  for _,q in ipairs{S.kinds,P.styles} do for i,v in pairs(q.trader) do if q.raft[i]==nil then q.raft[i]=v end end end
  start{} local raft=S.new('raft',X0+3,Y0+5,{plan='hold'}) S.new('trader',X0-7,Y0+4,{plan='hold',style='raft'}) S.new('trader',X0+8,Y0+1,{plan='hold',style='galley'}) S.new('own',X0-3,Y0-6,{mine=true,sail=S.SAILS})
  local ok=true for _=1,40 do S.update(STEP) if not frame(raft) then ok=false end end
  check('five ships and a look of a pack',ok and #S.list==5 and F.stats.ships==5 and P.styleOf(raft)=='raft' and P.styleOf(S.list[3])=='raft' and P.styleOf(S.list[4])=='trader',F.stats.ships)
  S.kinds.raft,P.styles.raft=nil,nil
  -- Ships at rest need no new pictures. A crowd that fills the page takes only the places of others.
  s=start() local e=S.new('trader',X0+4,Y0-4,{plan='hold'}) s.set,e.set=0,0
  local function still(n,others) for _=1,n do frame(s,nil,others) end return Stage.stats.cells end
  still(20)
  local cells=still(1)
  check('no new pictures of ships at rest',still(60)==cells,still(1)-cells)
  local crowd={}
  for i=1,90 do local q={look=e.view.hull.look,angle=i*.07,pose=e.view.hull.pose,key='crowd '..i} crowd[i]=q end
  local a,b=s.view.hull.cell.drawn,e.view.masts[1].cell.drawn
  still(12,function() for i=1,#crowd do Stage.show(crowd[i],true) end end)
  local shown=0 for i=1,#crowd do if crowd[i].cell.id then shown=shown+1 end end
  check('the ships keep their pictures on a full page',shown>3 and shown<#crowd and s.view.hull.cell.drawn==a and e.view.masts[1].cell.drawn==b,shown)
  -- Some figures get a change after their picture. The renderer cuts the last quad of a shape that rises, so each column needs a quad of that shape.
  -- It draws a ring as one piece, so the ship draws the rings below its people.
  s=start()
  local captain=S.hire(s,'bandit')
  S.aboard(s,captain,1.2,-.3)
  local figure,shapes,bare,rings=R.figure,0,0,0
  R.figure=function(q,...)
    local n=written
    figure(q,...)
    if q.rise then shapes=shapes+1 if written==n then bare=bare+1 end end
    if not q.paint and (q.metal or q.spread) then rings=rings+1 end
  end
  local stones={}
  for i=1,24 do stones[i]={sprite=R.sprites[i%2==0 and 'halo' or 'arrow'],rise=.1} end
  local lo,hi=1e9,0
  for k=0,31 do
    s.a=k*pi/16 s.fx,s.fy=cos(s.a),sin(s.a) S.carry=nil
    for i=1,#s.deck do local m=s.deck[i] m.x,m.y=S.world(s,m.u,m.v) m.sx,m.sy=m.x,m.y end
    frame(s,nil,function() for i,q in ipairs(stones) do q.x,q.y=S.world(s,-4+i*.3,(i%5-2)*.5) q.z=S.SEA+S.DECK draw.push(q) end end)
    frame(s) local n=R.stats.quads
    captain.metal={208,224,242} frame(s) n=R.stats.quads-n captain.metal=nil
    lo,hi=min(lo,n),max(hi,n)
  end
  check('a shape that rises has a quad in each column',shapes>1000 and bare==0,shapes..' '..bare)
  check('a ring on a deck is one ring',rings==0 and lo>=88 and hi<200,('%d %d %d'):format(rings,lo,hi))
  local body={spread=1.1,r=.9,ring={255,72,58},z=S.SEA+S.DECK}
  frame(s) local n=R.stats.quads
  frame(s,nil,function() body.x,body.y=S.world(s,1.2,-.3) draw.push(body) end)
  n=R.stats.quads-n check('a large body has its shadow and its ring on the deck',rings==0 and n>=96 and n<200,n)
  -- The wings of a creature at the bow or at the stern reach over the end of the hull.
  local wings={sprite=R.sprites.halo,scale=5,tint={1,1,1},z=S.SEA+S.DECK}
  local z,less=R.S[wings.sprite],0
  for k=0,31 do
    s.a=k*pi/8 s.fx,s.fy=cos(s.a),sin(s.a) S.carry=nil left,right=1e9,-1e9
    frame(s,nil,function() wings.x,wings.y=S.world(s,k<16 and 3.7 or -4.2,0) draw.push(wings) end)
    less=max(less,z.w*wings.scale-(right-left))
  end
  -- The painter leaves out a last column of less than 1.2 pixels.
  check('wide wings are whole at both ends of a ship',less<1.3,less)
  R.figure=figure
  A.data,love=data,before
  for _,name in ipairs(names) do package.loaded[name]=old[name] end
  G.zones={}
  return quads
end

return {test=function(k)
  kit=k
  G,M,X,D,World,check,run=k.G,k.M,k.X,k.D,k.World,k.check,k.run
  S,P=require 'ship',require 'more.ship'
  local heard,old={},G.sound
  G.sound=function(name,...) heard[name]=true return old(name,...) end
  local way,rest=voyages()
  escapes() moorings() deck() pier()
  local ended,won,time=fights()
  damage() courses() crews() cases() seafarer()
  local raid=boarding()
  losses() saves() shapes()
  G.sound=old
  local sounds,specs=0,require 'synth'.specs
  for name in pairs(heard) do if name:find '^ship_' then sounds=sounds+1 check('the sound '..name,specs[name]) end end
  check('all sounds of a ship',sounds==7,sounds)
  local quads=painter()
  h=k.new()
  check('no ship in a new realm',#S.list==0)
  print(('ships: 60 voyages, mean way %.0f tiles, longest rest %.0f s. %d of 20 fights ended after %.0f s, the hero won %d. Pirates came alongside after %.0f s. Three ships need %d quads.'):format(way,rest,ended,time,won,raid,quads))
end}

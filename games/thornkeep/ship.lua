-- Large ships. A ship is one body with a heading, a deck for people, cannons and a crew. This module holds the rules and draws nothing.
-- Local axes: u points to the bow and v points to the port side. One unit is one tile for a ship of the full size, and heights are in pixels.
-- The field k of a kind or of a ship is the size of the hull. A ship with k=.8 has the same deck, and each unit is .8 tiles long.
-- All places on a deck, such as S.HELM, S.posts, S.beam and S.floorAt, are in units. S.world, S.localOf and S.deckAt know the size.
-- The interface for the packs:
--   S.new(kind,x,y,o)   Launch a ship near a place. The function returns nil when the sea has no room there. o can set these fields:
--                       a, name, style, crew, mine, foe, guard, home, goods, store, sail, plan, hp, max, top, skill, truce, beaten and keep.
--                       crew is a list of creatures and people: the name of a creature, the data of a person, or the result of G.person.
--                       truce is the time of the game until which a foe neither fires nor boards. A hit from the hero ends it.
--                       beaten launches a ship without a crew. The hero can take it. keep puts a ship of others into the save.
--   S.hire(ship,id)     Add a member to the crew. The crew of a ship of the hero is on the side of the hero, and the crew of a foe is an enemy.
--   S.list              All ships. ship.crew holds the living crew, ship.mine marks a ship of the hero, ship.home is the centre of its patrol.
--   S.course(ship,plan,target)   follow, circle, board, flee, patrol or hold. Without a plan, a foe chooses for itself.
--   S.aboard(ship,e,u,v) and S.leave(e)   Put a person on the deck, or take the person off.
--   S.fire(ship,side,shot)   side is 1 for port and -1 for starboard. shot is a name in S.shots: iron for the hull, chain for the sails,
--                       grape for the crew, or fire. Without it, the crew loads ship.shot.     S.hurt(ship,amount,source,x,y)
--   S.tear(ship,part,source)   Damage the sails. ship.rig goes from 1 to 0. Below S.BROKEN a ship is slow, and hooks hold it.
--   S.yield(ship)       The ship gives up. Its crew does not fight any more, and the hero can take the ship.
--   S.board(a,b) and S.part(a)   Join two ships with a plank, or cut the ropes.
--   S.take(ship)        The ship and its living crew now belong to the hero.     S.sink(ship,source)
--   S.moor(ship)        Bring a ship beside the closest shore, with a plank. A ship of others stays there until the next S.course.
--   S.land(ship)        The crew of a ship at a berth goes ashore over the plank, one after the other. The helmsman stays on board.
--   S.cross(e)          Send one person over the plank of its ship. S.cross(e,ship) leads from the shore to the deck of a ship.
--   S.call(x,y)         Bring the ship of the hero to the shore near a place.
-- Fields for the packs: mind(ship,dt,wx,wy,top) changes the course of a foe and returns the three last values. cunning lets a crew choose
-- its shot, and shotFor(ship,target,distance) chooses it. A foe with aloof throws no hooks until the sails of its prey are torn.
-- beak makes a ram at the bow. brother marks a pirate that lets a ship with the field black pass, and a guard attacks such a ship.
-- drag is the part of the speed that is left while something holds the hull, and S.tow(ship,dx,dy,dt) pulls the hull. sturdy, ramming, quick, long
-- and power change the damage that a ship takes and does, the time to load and the way of its balls.
-- S.keeps is a list of tables with the functions save(ship,row) and load(ship,row), so a pack can add its own values to the save.
-- Moments: ship_sunk(ship,source), ship_boarded(ship,by), ship_taken(ship), ship_beaten(ship) when the last of a crew falls,
-- and ship_broken(ship,source) when its sails are gone.
local D,World,X=require 'defs',require 'world',require 'data'
local S={list={},balls={},awake=0}     -- awake is the time until which the painter works without a ship.
local floor,ceil,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local TAU=2*pi
local rnd=math.random
local W,LAND=D.W,D.LAND
local G,kit                          -- The rules of the game. S.bind sets them.
local SEA=16                         -- The height of the sea.
local list=S.list
S.SEA,S.DECK,S.CASTLE,S.FORE,S.RAIL=SEA,17,15,6,8   -- The deck above the sea, the two raised decks above the deck, and the bulwark.
local STEP=TAU/16                     -- The rudder holds one of 16 courses, because the pictures of a ship show these headings.
S.RANGE=8.6                          -- The way of a ball in tiles.
S.SPREAD=.13                         -- Half of the angle of a broadside.
-- A foe attacks the ship of the hero and all peaceful ships. A guard attacks the foes. The others flee from them and fire back.
-- skill goes from 0 to 1. A crew with more skill loads faster, aims better and does more damage. The crew of the hero has a skill of 1.
S.kinds={
  -- The three sizes of the pirates: a quick cutter with 2 cannons on each side, a brig with 3, and the large ship with 4.
  cutter={name='Pirate cutter',hp=130,top=5.9,guns=2,skill=.35,foe=true,k=.72,cloth=.6},
  brig={name='Pirate brig',hp=190,top=5.4,guns=3,skill=.45,foe=true,k=.86,cloth=.8},
  pirate={name='Pirate ship',hp=260,top=5.1,guns=4,skill=.5,foe=true},
  trader={name='Merchant ship',hp=210,top=4.4,guns=2,skill=.3},
  royal={name='Royal ship',hp=360,top=4.8,guns=4,skill=.7,guard=true},
  ghost={name='Ghost ship',hp=300,top=5.3,guns=4,skill=.6,foe=true},
  own={name='Your ship',hp=320,top=5.8,guns=4,skill=1},
}
local names={
  cutter={'Quick Knife','Sour Gull','Little Sin','Wet Rat','Thin Excuse'},
  brig={'Loose Tongue','Salt Fang','Bad Penny','Long Grudge','Second Share'},
  pirate={'Black Thorn','Widow Maker','Red Tooth','Salt Wolf','Last Laugh'},
  trader={'Good Bargain','Fat Goose','Honest Meg','Barley Moon'},
  royal={'Crown of Rowan','Bright Oath','Lion of the Vale'},
  ghost={'Cold Harbour','Long Silence','Drowned Bell'},
  own={'Sea Briar'},
}

-- Shape ----------------------------------------------------------------------
-- Half of the beam at some places of the keel.
local ribU,ribB={-4.5,-2.2,-.8,.6,1.8,2.75,3.5,4.05,4.5},{1.34,1.82,1.97,2,1.86,1.52,1.05,.56,.05}
S.ribU,S.ribB=ribU,ribB
local function beam(u)
  if u<=-4.5 then return ribB[1] elseif u>=4.5 then return ribB[9] end
  for i=2,9 do if u<=ribU[i] then local a=ribU[i-1] return ribB[i-1]+(ribB[i]-ribB[i-1])*(u-a)/(ribU[i]-a) end end
end
S.beam=beam
local BREAK=-2.2                     -- The front wall of the high deck at the stern.
S.BREAK=BREAK
S.HELM,S.WHEEL,S.CHEST,S.DOOR=-3.2,-2.75,{-4.02,.78},-2.2
S.ports={-1.5,-.2,.9,2.05}
-- What stands on the deck: u, v and a radius.
S.posts={{.55,0,.2},{2.3,0,.18},{-3.86,0,.14},{S.WHEEL,0,.16},{1.42,1.06,.4},{-.3,-1.36,.34},{S.CHEST[1],S.CHEST[2],.26}}
-- Test points around the hull. The gap between two points is below one tile, so no islet slips between them.
local MARGIN=.55
local rim={}
do
  local path={}
  local function at(u,side) path[#path+1]={u*(4.5+MARGIN)/4.5,side*(beam(u)+MARGIN)} end
  for u=-4.5,4.5,.05 do at(u,1) end
  for u=4.5,-4.5,-.05 do at(u,-1) end
  path[#path+1]=path[1]
  local total=0
  for k=2,#path do total=total+sqrt((path[k][1]-path[k-1][1])^2+(path[k][2]-path[k-1][2])^2) end
  local count=ceil(total/.85)
  local gap,run=total/count,0
  for k=2,#path do
    local a,b=path[k-1],path[k]
    local l=sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)
    while run<=l and #rim<count do local t=l>0 and run/l or 0 rim[#rim+1]={a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t} run=run+gap end
    run=run-l
  end
end
S.rim=rim
local function sea(x,y)
  if x<2 or y<2 or x>=W-2 or y>=LAND-2 then return false end
  return World.block[floor(y)*W+floor(x)]>=2
end
S.sea=sea
local function toWorld(s,u,v) local k=s.k or 1 u,v=u*k,v*k return s.x+u*s.fx+v*s.fy,s.y+u*s.fy-v*s.fx end
local function toLocal(s,x,y) local k=s.k or 1 local dx,dy=(x-s.x)/k,(y-s.y)/k return dx*s.fx+dy*s.fy,dx*s.fy-dy*s.fx end
S.world,S.localOf=toWorld,toLocal
local function on(s,x,y,pad)
  local dx,dy=x-s.x,y-s.y
  if dx*dx+dy*dy>34 then return false end
  local u,v=toLocal(s,x,y)
  pad=pad/(s.k or 1)
  return abs(u)<=4.5+pad and abs(v)<=beam(u)+pad
end
S.on=on
-- Return the ship whose deck lies under a place.
function S.at(x,y) for i=1,#list do local s=list[i] if on(s,x,y,0) then return s end end end
-- Test the outline at a place. Return false with the point that touches, and the ship there.
local function fits(s,x,y,fx,fy)
  local z=s.k or 1
  for i=1,#rim do
    local p=rim[i]
    local u,v=p[1]*z,p[2]*z
    if not sea(x+u*fx+v*fy,y+u*fy-v*fx) then return false,u,v end
  end
  for i=1,#list do
    local q=list[i]
    if q~=s and not q.sunk and (q.x-x)^2+(q.y-y)^2<100 then
      for k=1,#rim do
        local p=rim[k]
        local u,v=p[1]*z,p[2]*z
        if on(q,x+u*fx+v*fy,y+u*fy-v*fx,0) then return false,u,v,q end
        -- The outline of the other ship can also enter this hull between two points.
        local a,b=toWorld(q,p[1]*.89,p[2]*.8)
        a,b=(a-x)/z,(b-y)/z
        local c,d=a*fx+b*fy,a*fy-b*fx
        if abs(c)<=4.5+MARGIN and abs(d)<=beam(c)+MARGIN then return false,c,d,q end
      end
    end
  end
  return true
end
S.fits=fits
-- Test the whole area. A launch needs this, because an islet can lie inside the outline.
function S.room(s,x,y,fx,fy)
  if not fits(s,x,y,fx,fy) then return false end
  -- A tile holds a circle with a radius of .5, so a tilted grid needs a spacing of at most .7.
  local z=s.k or 1
  for i=-6,6 do local u=i*.7 for j=-3,3 do local v=j*.65 if abs(v)<=beam(u)+.2 and not sea(x+(u*fx+v*fy)*z,y+(u*fy-v*fx)*z) then return false end end end
  return true
end
-- Find the closest place with room for a hull.
function S.search(s,x,y,a,reach)
  for r=0,reach or 12 do for k=0,max(0,r*4-1) do
    local b=k/max(1,r*4)*TAU
    local nx,ny=x+cos(b)*r,y+sin(b)*r
    for t=0,r==0 and 7 or 3 do local c=a+t*pi/(r==0 and 8 or 4) if S.room(s,nx,ny,cos(c),sin(c)) then return nx,ny,c end end
  end end
end

-- Deck -------------------------------------------------------------------------
-- Two stairs lead to the high deck at the stern.
local function lane(v) v=abs(v) return v>.9 and v<1.46 end
-- Return the height of the deck above the sea.
local function floorAt(u,v)
  if u<=BREAK then return S.DECK+S.CASTLE end
  if u<-1.42 and lane(v) then return S.DECK+S.CASTLE*(-1.42-u)/.78 end
  if u>2.62 then return S.DECK+S.FORE*min(1,(u-2.62)/.2) end
  return S.DECK
end
S.floorAt=floorAt
-- The height of the deck of one ship above the sea, in pixels.
local function deckAt(s,u,v) return floorAt(u,v)*(s.k or 1) end
S.deckAt=deckAt
-- Test a place for the feet of a person.
local function open(u,v)
  if u<-4.12 or u>3.72 or abs(v)>beam(u)-.36 then return false end
  -- The corner behind the last mast and the chest has no way out.
  if u<-3.9 and v>0 and v<.8 then return false end
  if u>-2.42 and u<-1.98 and not lane(v) then return false end
  for i=1,#S.posts do local p=S.posts[i] if (u-p[1])^2+(v-p[2])^2<(p[3]+.2)^2 then return false end end
  return true
end
S.open=open
-- Ways over the deck. A net of points covers it. A field holds the number of steps from each point to one goal,
-- so that people walk around the masts and the cargo and find the stairs. All ships have the same deck.
local GAP,COLS,ROWS=.28,28,12
local function pointAt(i) return -4.05+i%COLS*GAP,(floor(i/COLS)-(ROWS-1)/2)*GAP end
-- Test the straight line between two places.
local function straight(a,b,u,v)
  local n=ceil(max(abs(u-a),abs(v-b))/.12)
  for k=1,n-1 do local t=k/n if not open(a+(u-a)*t,b+(v-b)*t) then return false end end
  return true
end
S.straight=straight
local free,links,fields={},{},{}
for i=0,COLS*ROWS-1 do free[i]=open(pointAt(i)) end
for i=0,COLS*ROWS-1 do
  local l={}
  links[i]=l
  if free[i] then
    local u,v=pointAt(i)
    for y=-1,1 do for x=-1,1 do
      local c=i%COLS+x
      local j=i+x+y*COLS
      if c>=0 and c<COLS and free[j] and j~=i then local a,b=pointAt(j) if straight(u,v,a,b) then l[#l+1]=j end end
    end end
  end
end
-- The closest point of the net.
local function nearest(u,v)
  local c,r=floor((u+4.05)/GAP+.5),floor(v/GAP+(ROWS-1)/2+.5)
  for reach=1,4,3 do
    local best,n=1e9
    for y=max(0,r-reach),min(ROWS-1,r+reach) do for x=max(0,c-reach),min(COLS-1,c+reach) do
      local i=y*COLS+x
      if free[i] then local a,b=pointAt(i) local d=(a-u)^2+(b-v)^2 if d<best then best,n=d,i end end
    end end
    if n then return n end
  end
end
local queue={}
local function field(goal)
  local f=fields[goal]
  if f then return f end
  f={}
  for i=0,COLS*ROWS-1 do f[i]=1e3 end
  fields[goal],f[goal],queue[1]=f,0,goal
  local first,last=1,1
  while first<=last do
    local i=queue[first]
    first=first+1
    for _,j in ipairs(links[i]) do if f[j]==1e3 then f[j]=f[i]+1 last=last+1 queue[last]=j end end
  end
  return f
end
-- Return the direction to a place on the deck. A person goes to the last point of the way that is in sight, and looks again after a moment.
local function route(e,u,v)
  local goal=nearest(u,v)
  if e.wayGoal~=goal or e.wayT<G.time or (e.wayU-e.u)^2+(e.wayV-e.v)^2<.01 then
    local f,i=field(goal),nearest(e.u,e.v)
    local bu,bv
    for k=1,9 do
      local l,best,n=links[i],f[i],nil
      for m=1,#l do if f[l[m]]<best then best,n=f[l[m]],l[m] end end
      if not n then break end
      i=n
      local a,b=pointAt(i)
      if k>1 and not straight(e.u,e.v,a,b) then break end
      bu,bv=a,b
    end
    e.wayGoal,e.wayT,e.wayU,e.wayV=goal,G.time+.2,bu or u,bv or v
  end
  return e.wayU-e.u,e.wayV-e.v
end
-- Find a free place on the deck near a point, away from the people there and away from the places that others walk to.
-- With fu and fv, the place is in sight of that point.
local taken={}
function S.spot(s,u,v,fu,fv)
  local best,bu,bv=1e9
  u,v=max(-4.05,min(3.6,u or 0)),v or 0
  local n=0
  for k=0,#G.mobs do
    local c=(G.mobs[k] or G.hero).cross
    if c and c.ship==s and c.u3 then n=n+2 taken[n-1],taken[n]=c.u3,c.v3 end
  end
  for i=0,31 do for j=-6,6 do
    local a,b=-4.1+i*.25,j*.28
    if open(a,b) then
      local d=(a-u)^2+(b-v)^2
      if d<best then
        for k=1,#s.deck do local e=s.deck[k] if not e.body and (e.u-a)^2+(e.v-b)^2<.3 then d=d+6 end end
        for k=1,n,2 do if (taken[k]-a)^2+(taken[k+1]-b)^2<.3 then d=d+6 end end
        if fu and d<best and not straight(fu,fv,a,b) then d=d+4 end
        if d<best then best,bu,bv=d,a,b end
      end
    end
  end end
  return bu,bv
end
local function drop(l,e) for i=#l,1,-1 do if l[i]==e then table.remove(l,i) end end end
-- Each step calls the roll: the hero and all things that the game knows get the number of the step. So a deck and a crew
-- find the ones that the game took away, for example a wisp that another one replaced.
local call=0
function S.leave(e)
  local s=e.ship
  if s then drop(s.deck,e) if s.pilot==e then s.pilot=nil end end
  e.ship,e.u,e.v,e.sx,e.sy,e.steers=nil,nil,nil,nil,nil,nil
end
-- Put a person or a thing on the deck. Without a place, the deck offers a free one.
function S.aboard(s,e,u,v)
  if e.ship then S.leave(e) end
  if not u then u,v=S.spot(s,toLocal(s,e.x,e.y)) end
  e.ship,e.u,e.v,e.cross,e.wayGoal,e.called=s,u,v,nil,nil,call
  e.x,e.y=toWorld(s,u,v)
  e.sx,e.sy=e.x,e.y
  e.z=SEA+deckAt(s,u,v)
  e.wx,e.path=nil,nil
  if e.hx then e.hx,e.hy=e.x,e.y end
  if e.figure then e.figure.x,e.figure.y=e.x,e.y end
  s.deck[#s.deck+1]=e
  if e==G.hero then e.boat,e.sneak=nil,nil end
end
-- Walk on the deck. The people slide along the bulwark and around the masts.
local function slide(e,du,dv)
  local u,v=e.u+du,e.v+dv
  if not open(u,v) then
    for i=1,#S.posts do
      local p=S.posts[i]
      local a,b=u-p[1],v-p[2]
      local d,r=sqrt(a*a+b*b),p[3]+.205
      if d<r then
        -- A straight way into a post turns to one side.
        if d<.01 then a,b,d=0,1,1 end
        if abs(a*dv-b*du)<.02*d*sqrt(du*du+dv*dv) then a,b=a-dv*.6,b+du*.6 d=sqrt(a*a+b*b) end
        u,v=p[1]+a/d*r,p[2]+b/d*r
      end
    end
    -- A way into the front wall of the high deck beside a stair leads to that stair.
    local side=abs(e.v)
    if not open(u,v) and side>.3 and side<2 and abs(e.u+du-BREAK)<.45 and abs(du)>abs(dv)*.5 and not lane(e.v) then
      local step=sqrt(du*du+dv*dv)
      local w=e.v+max(-step,min(step,(e.v>0 and 1.18 or -1.18)-e.v))
      if open(e.u,w) then u,v=e.u,w end
    end
    if not open(u,v) then
      if open(e.u+du,e.v) then u,v=e.u+du,e.v
      elseif open(e.u,e.v+dv) then u,v=e.u,e.v+dv
      else
        -- The bulwark narrows toward the bow, so a step along it also leads inward.
        local w=beam(e.u+du)-.365
        if abs(e.v)>w and open(e.u+du,e.v>0 and w or -w) then u,v=e.u+du,e.v>0 and w or -w
        elseif open(e.u,e.v) then return false
        else u,v=S.spot(e.ship,e.u,e.v) end
      end
    end
  end
  e.u,e.v=u,v
  return true
end
function S.walk(e,dx,dy)
  local s=e.ship
  if e.steers or s.sunk and s.sunk>2.4 then return false end
  local hero=G.hero
  dx,dy=dx/(s.k or 1),dy/(s.k or 1)
  local du,dv=dx*s.fx+dy*s.fy,dx*s.fy-dy*s.fx
  local step=sqrt(du*du+dv*dv)
  local ou,ov=e.u,e.v
  local p=s.plank
  if e~=hero and step>0 then
    -- A creature knows the stairs and the plank. When its target is in sight, the step from the rules is right.
    local t=e.target or (e.pet or e.follow or e.escort) and hero
    local gu,gv
    if t and t.ship==s then if not straight(e.u,e.v,t.u,t.v) then gu,gv=route(e,t.u,t.v) end
    elseif t and p and p.t>=1 then
      if (e.u-p.u)^2+(e.v-p.v)^2<.25 then if (p.next or 0)<=G.time then S.cross(e) end return true end
      gu,gv=route(e,p.u,p.v)
    end
    if gu then local l=max(.01,sqrt(gu*gu+gv*gv)) du,dv=gu/l*step,gv/l*step end
  elseif p and p.t>=1 and (e.u-p.u)^2+(e.v-p.v)^2<.36 and du*p.du+dv*p.dv>step*.6 then
    -- A push toward the plank for a short time starts the way over it.
    e.push=(e.push or 0)+step
    if e.push>.9 then e.push=nil S.cross(e) return true end
  else e.push=nil end
  if not slide(e,du,dv) then return false end
  e.x,e.y=toWorld(s,e.u,e.v)
  e.sx,e.sy=e.x,e.y
  return (e.u-ou)^2+(e.v-ov)^2>1e-7
end

-- People who stand on the same spot step aside.
local function shuffle(s,dt)
  local l,near=s.deck,.52/(s.k or 1)
  for i=1,#l do
    local a=l[i]
    if a.mob or a.npc then
      local pu,pv=0,0
      for j=1,#l do
        local b=l[j]
        if b~=a and b.hp and not b.body then
          local u,v=a.u-b.u,a.v-b.v
          local d=u*u+v*v
          if d<near*near then
            if d<1e-4 then u,v,d=cos(i*2.4)*.01,sin(i*2.4)*.01,1e-4 end
            d=sqrt(d)
            local k=(near-d)/d*min(.5,3*dt)
            pu,pv=pu+u*k,pv+v*k
          end
        end
      end
      if pu*pu+pv*pv>1e-6 and not a.steers and slide(a,pu,pv) then a.x,a.y=toWorld(s,a.u,a.v) a.sx,a.sy=a.x,a.y end
    end
  end
end

-- Planks -------------------------------------------------------------------------
-- A plank leads from the deck to the shore or to another ship. p.u and p.v are its place on this deck.
-- A plank beside a mast or a crate is hard to see and to reach, so such a place costs more.
local function busy(u,v)
  local c=(abs(u-.55)<.5 or abs(u-2.3)<.45) and .35 or u<-1 and .15 or 0
  for i=3,#S.posts do local p=S.posts[i] if (u-p[1])^2+(v-p[2])^2<(p[3]+.55)^2 then return c+1.2 end end
  return c
end
-- A plank leads straight away from the side. A plank over the own bow looks wrong. u and v are its far end, and a and b its place on the deck.
local function leaves(u,v,a,b) return (v-b)*b>0 and abs(u-a)<=.68*abs(v-b) end
-- The closest dry place beside the hull. A person needs clear ground there.
function S.landing(s)
  local best,bx,by,bu,bv=1e9
  for i=1,#rim do
    local p=rim[i]
    local l=sqrt(p[1]^2+p[2]^2)
    for k=.2,2.4,.3 do
      local x,y=toWorld(s,p[1]*(1+k/l),p[2]*(1+k/l))
      if x>2 and y>2 and x<W-2 and y<LAND-2 then
        x,y=floor(x)+.5,floor(y)+.5
        if World.clear(x,y,.28) and World.block[floor(y)*W+floor(x)]==0 and World.z(x,y)<SEA+44 then
          local u,v=toLocal(s,x,y)
          -- The plank starts at the bulwark of the main deck. A place beside the middle of the ship is the best one.
          for i=-1,1 do
            local a=max(-1.2,min(2.2,u+i*.55))
            local b=(v>0 and 1 or -1)*(beam(a)-.4)
            local d=sqrt((u-a)^2+(v-b)^2)
            local cost=d+busy(a,b)+(abs(v)<abs(b) and 2 or 0)
            if d<4.2 and cost<best and open(a,b) and leaves(u,v,a,b) then best,bx,by,bu,bv=cost,x,y,a,b end
          end
        end
      end
    end
  end
  return bx,by,bu,bv
end
local function lay(s,x,y,u,v,to)
  local a,b=toLocal(s,x,y)
  local l=max(.01,sqrt((a-u)^2+(b-v)^2))
  s.plank={u=u,v=v,x=x,y=y,du=(a-u)/l,dv=(b-v)/l,long=l,t=0,to=to}
  if G.sound then G.sound('ship_plank',s) end
end
-- Send a person over the plank. The way takes a moment, and nothing else moves the person then.
-- The person walks to the plank, over it, and then away from its end, so that the next one has room there.
local STRIDE=4.4                      -- Tiles in one second.
function S.cross(e,s,after)
  s=s or e.ship
  local p=s and s.plank
  if not p or e.cross or e.dead then return false end
  -- A rider walks over the plank, and his steed waits on the shore.
  if e==G.hero then G.getOff('boat') end
  local q=p.to and p.to.plank
  local c={t=-(after or 0),time=.3+.17*p.long,long=p.long,x0=e.x,y0=e.y,z0=e.z or World.z(e.x,e.y),t3=0}
  if e.ship==s then
    c.from,c.u1,c.v1=s,p.u,p.v
    if q then c.ship,c.u2,c.v2=p.to,q.u,q.v else c.x2,c.y2,c.z2=p.x,p.y,World.z(p.x,p.y) end
  else
    c.x1,c.y1,c.z1=p.x,p.y,World.z(p.x,p.y)
    c.ship,c.u2,c.v2=s,p.u,p.v
  end
  local x,y=c.x1,c.y1
  if c.from then x,y=toWorld(s,c.u1,c.v1) end
  c.t1=sqrt((x-e.x)^2+(y-e.y)^2)/STRIDE
  if c.ship then
    c.u3,c.v3=S.spot(c.ship,c.u2*.85,c.v2*.35,c.u2,c.v2)
    c.t3=sqrt((c.u3-c.u2)^2+(c.v3-c.v2)^2)/STRIDE
  end
  e.cross,e.gather,e.fishing=c,nil,nil
  p.next=G.time+.55
  if e==G.hero then e.swingT,e.rollX,e.rollT,e.roll,e.want,e.sneak=nil,nil,nil,0,nil,nil end
  return true
end
-- Lead a person over the deck to a place, and call fn there.
function S.stroll(e,u,v,fn)
  if e.cross or not e.ship then return end
  e.cross={t=0,deck=e.ship,u0=e.u,v0=e.v,u1=u,v1=v,t1=max(.05,sqrt((u-e.u)^2+(v-e.v)^2)/STRIDE),fn=fn}
  e.gather,e.fishing,e.rollX,e.rollT=nil,nil,nil,nil
end
-- A creature on the shore whose target stands on a deck takes the plank. Return the changed step, or nothing when the creature starts to cross.
function S.lead(e,dx,dy)
  local t=e.target
  local s=t and t.ship
  local p=s and s.plank
  if not p or p.to or p.t<1 or e.def.swim or (e.def.fly or 0)>0 or (e.def.size or 2)>3 then return dx,dy end
  local x,y=p.x-e.x,p.y-e.y
  local d=x*x+y*y
  if d>64 then return dx,dy end
  -- A plank holds one creature after the other.
  if d<.5 then if (p.next or 0)>G.time then return 0,0 end S.cross(e,s) return end
  local k=sqrt((dx*dx+dy*dy)/d)
  return x*k,y*k
end
-- The height of a person on the plank. The plank lies on the bulwark, so the way goes up at a hull.
local TOP=S.DECK+S.RAIL+1
local function climb(c,k)
  local r=min(.32,.42/c.long)
  local a,b,z1,z2=0,1,c.z1,c.z2
  if c.from then local top=SEA+TOP*(c.from.k or 1) if k<r then return z1+(top-z1)*k/r end a,z1=r,top end
  if c.ship then local top=SEA+TOP*(c.ship.k or 1) if k>1-r then return top+(z2-top)*(k-1+r)/r end b,z2=1-r,top end
  return z1+(z2-z1)*(k-a)/(b-a)
end
-- The sea takes a creature or a person. The place in the realm is free again after a time, as after each other death.
local function lose(m) if m.npc then m.npc.back=G.time+90 end G.drop(m) m.dead=true end
local crossing={}
local function crossings(dt)
  local n=0
  if G.hero.cross then n=1 crossing[1]=G.hero end
  for _,m in ipairs(G.mobs) do if m.cross and not m.dead then n=n+1 crossing[n]=m end end
  for i=1,n do
    local e=crossing[i]
    crossing[i]=nil
    local c=e.cross
    c.t=c.t+dt
    if c.deck then
      if e.ship~=c.deck or c.deck.sunk then e.cross=nil
      else
        local k=min(1,c.t/c.t1)
        e.u,e.v=c.u0+(c.u1-c.u0)*k,c.v0+(c.v1-c.v0)*k
        e.x,e.y=toWorld(e.ship,e.u,e.v) e.sx,e.sy=e.x,e.y
        local du,dv=c.u1-c.u0,c.v1-c.v0
        local l=sqrt(du*du+dv*dv)
        if l>.01 then local s=e.ship du,dv=du/l,dv/l e.fx,e.fy=du*s.fx+dv*s.fy,du*s.fy-dv*s.fx end
        if k>=1 then e.cross=nil if c.fn then c.fn(e) end end
      end
    elseif c.t>=0 then
      if e.ship then S.leave(e) end
      local from,to=c.from,c.ship
      if from and from.sunk or to and to.sunk then
        -- The hero gets the small boat from S.sink. A companion waits, and the others are lost.
        e.cross=nil
        if S.companion(e) or e.pet then S.stow(e) elseif e.def then lose(e) end
      else
        -- The ends of the way move with the ships.
        if from then c.x1,c.y1=toWorld(from,c.u1,c.v1) c.z1=SEA+S.DECK*(from.k or 1) end
        if to then c.x2,c.y2=toWorld(to,c.u2,c.v2) c.z2=SEA+S.DECK*(to.k or 1) c.x3,c.y3=toWorld(to,c.u3,c.v3) end
        local x,y,dx,dy=0,0,0,0
        local t,k=c.t,0
        if t<c.t1 then k=t/c.t1 x,y,dx,dy=c.x0,c.y0,c.x1-c.x0,c.y1-c.y0 e.z=c.z0+(c.z1-c.z0)*k
        elseif t<c.t1+c.time then k=(t-c.t1)/c.time x,y,dx,dy=c.x1,c.y1,c.x2-c.x1,c.y2-c.y1 e.z=climb(c,k)
        elseif c.t3>0 then k=min(1,(t-c.t1-c.time)/c.t3) x,y,dx,dy=c.x2,c.y2,c.x3-c.x2,c.y3-c.y2 e.z=SEA+deckAt(to,c.u3,c.v3)
        else x,y=c.x2,c.y2 end
        local l=sqrt(dx*dx+dy*dy)
        if l>.01 then e.fx,e.fy=dx/l,dy/l end
        e.x,e.y=x+dx*k,y+dy*k
        if t>=c.t1+c.time+c.t3 then
          e.cross=nil
          if to then S.aboard(to,e,c.u3,c.v3) if e==G.hero then S.arrive(to) end
          else
            e.z=World.z(e.x,e.y)
            if e.hx then e.hx,e.hy=e.x,e.y end
            if e==G.hero then G.focusT=0
            -- Another creature walks on, so that the next one has room at the plank.
            elseif e.def then
              local a=atan2(e.fy,e.fx)+rnd()*2.4-1.2
              e.wx,e.wy=G.place(e.x+cos(a)*2.6,e.y+sin(a)*2.6)
              e.ai=3
            end
          end
        end
      end
    end
  end
end
-- A steed stays on the shore. It comes when the hero calls it on land.
local function companion(m) return (m.pet and not m.stay and not m.steed or m.follow or m.escort) and not m.dead and not (m.def.swim) end
S.companion=companion
-- Bring the beasts and the people who follow the hero to the same deck.
function S.fetch(s,all)
  for _,m in ipairs(G.mobs) do
    if companion(m) and m.ship~=s and not m.cross and (all or (m.x-s.x)^2+(m.y-s.y)^2<500) then local u,v=S.spot(s,G.hero.u,G.hero.v) S.aboard(s,m,u,v) m.target=nil end
  end
end
-- The hero has come on board.
function S.arrive(s)
  local n=0
  for _,m in ipairs(G.mobs) do
    if companion(m) and not m.ship and not m.cross and s.plank and not s.plank.to and (m.x-s.plank.x)^2+(m.y-s.plank.y)^2<9 then n=n+1 S.cross(m,s,n*.3) end
  end
  s.fetch=2.6
  G.focusT=0
  s.back=nil
  G.getOff('boat')
end

-- Sailing -------------------------------------------------------------------------
-- The wind blows toward the left side of the screen, as in the renderer.
local WX,WY=-sqrt(.5),sqrt(.5)
S.WX,S.WY=WX,WY
function S.wind(s) return (s.fx*WX+s.fy*WY)*min(1.2,G.weather and G.weather.wind or .3) end
-- A mark on the planks moves and turns with the deck, also when its source carries it along. c and n are the cosine and the sine of the turn, and ox and oy the last place of the ship.
local function shift(l,s,c,n,ox,oy)
  for i=1,#l do
    local z=l[i]
    if z.ship==s then
      local x,y=z.x-ox,z.y-oy
      z.x,z.y=s.x+x*c-y*n,s.y+x*n+y*c
      if z.dx then z.dx,z.dy=z.dx*c-z.dy*n,z.dx*n+z.dy*c end
      local q=z.shapes
      if q then for k=1,#q do local p=q[k] x,y=p.x-ox,p.y-oy p.x,p.y=s.x+x*c-y*n,s.y+x*n+y*c end end
    end
  end
end
-- Move everything on the deck with the ship.
local function carry(s,dt,turn)
  local c,n=cos(turn),sin(turn)
  local ox,oy=s.x-s.mx,s.y-s.my
  if turn~=0 or s.mx~=0 or s.my~=0 then
    shift(G.zones,s,c,n,ox,oy)
    if G.traces then shift(G.traces,s,c,n,ox,oy) end
  end
  for i=1,#s.deck do
    local e=s.deck[i]
    local x,y=toWorld(s,e.u,e.v)
    local dx,dy=x-e.x,y-e.y
    -- The stride of a figure follows its own steps and not the way of the ship.
    local f=e.figure
    if f then f.x,f.y=f.x+dx,f.y+dy end
    if e.hx then e.hx,e.hy=x,y end
    if e.wx then e.wx,e.wy=e.wx+dx,e.wy+dy end
    -- A leap ends at the same planks, also when the ship sails on.
    local j=e.jump
    if j then
      local a,b,u,v=j.x0-ox,j.y0-oy,j.x1-ox,j.y1-oy
      j.x0,j.y0,j.x1,j.y1=s.x+a*c-b*n,s.y+a*n+b*c,s.x+u*c-v*n,s.y+u*n+v*c
    end
    -- The hero can fish while the ship sails, and the line follows.
    local line=e.fishing
    if line then line.x,line.y=line.x+dx,line.y+dy end
    e.x,e.y,e.sx,e.sy=x,y,x,y
    if e.fx and not e.steers then e.fx,e.fy=e.fx*c-e.fy*n,e.fx*n+e.fy*c end
    if e.steers then e.fx,e.fy=s.fx,s.fy end
    local z=SEA+deckAt(s,e.u,e.v)
    if e.z then e.z=e.z+max(-90*dt,min(90*dt,z-e.z)) else e.z=z end
  end
  for i=1,#G.shots do
    local q=G.shots[i]
    if q.source and q.source.ship==s then q.x,q.y=q.x+s.mx,q.y+s.my end
  end
end
local function set(s,x,y,a,dt)
  local turn=a-s.a
  s.mx,s.my=x-s.x,y-s.y
  s.x,s.y,s.a,s.fx,s.fy=x,y,a%TAU,cos(a),sin(a)
  carry(s,dt,turn)
end
-- Two hulls that meet at speed hurt each other.
local function ram(s,q)
  if (s.ramT or 0)>G.time then return end
  s.ramT,q.ramT=G.time+2.5,G.time+2.5
  local v=abs(s.v)+abs(q.v)*.5
  -- A pirate that lets the black flag pass touches its hull with care.
  if v>2.2 and not (s.brother and q.black and not s.spurned) then
    local x,y=(s.x+q.x)/2,(s.y+q.y)/2
    -- A ram at the bow breaks the other hull and keeps the own one. The weight of the hull counts too.
    S.hurt(q,v*4*(s.k or 1)*(s.beak and 2.6 or 1)*(s.ramming or 1),s.pilot or s,x,y) S.hurt(s,v*2.5*(q.k or 1)*(s.beak and .3 or 1),q.pilot or q,x,y,true)
    if s.beak then q.v=q.v*.4 G.tell('ship_rammed',q,s) end
    G.sound('ship_crash',s,1,nil,22) G.shake=min(1,G.shake+.4*S.near(s))
  end
  s.v=s.v*.3
end
-- The nearness to the hero from 0 to 1. Far events shake nothing.
function S.near(s) local h=G.hero return h and max(0,1-sqrt((s.x-h.x)^2+(s.y-h.y)^2)/16) or 0 end
-- A ship that sticks in a narrow place gets help: the crew pulls it on ropes toward the wanted course and turns it there.
-- The hull turns the long way round when a shore blocks the short way.
local ways={0,.8,-.8,1.5,-1.5}
-- A hull between two shores can fit in none of these directions. Then the crew pulls it back for a moment, and tries again from there.
local back={2.3,-2.3,pi}
-- Test the water in a direction from the middle of the ship.
local function wide(s,a)
  local c,n=cos(a),sin(a)
  for k=0,9,1.5 do for j=-1.6,1.6,1.6 do if not sea(s.x+c*k-n*j,s.y+n*k+c*j) then return false end end end
  return true
end
local function shift(s,dt,a)
  local x,y=s.x+cos(a)*1.3*dt,s.y+sin(a)*1.3*dt
  if fits(s,x,y,s.fx,s.fy) then set(s,x,y,s.a,dt) return true end
end
local function pull(s,dt,wx,wy)
  s.tryT=(s.tryT or 0)+dt
  if s.tryT>2.4 then
    local l=max(.01,sqrt(wx*wx+wy*wy))
    s.pulled=s.tryX and ((s.x-s.tryX)*wx+(s.y-s.tryY)*wy)/l<.8 and s.touch and G.time-s.touch<2.6 and wide(s,atan2(wy,wx))
    s.tryT,s.tryX,s.tryY=0,s.x,s.y
  end
  if not s.pulled then s.turnT=nil return false end
  local c=atan2(wy,wx)
  local turn=(c-s.a+pi)%TAU-pi
  -- A gap can be too narrow for the turn. After the second step back, the crew pulls the hull out stern first.
  local stern=s.sternT and s.sternT>G.time
  if stern then turn=(turn+TAU)%TAU-pi end
  -- The crew stops when the ship has room to sail. A ship that sticks again after a short time gets the full help.
  s.freeT=(s.freeT or .4)-dt
  if s.freeT<=0 and (s.freed or 0)<G.time and not stern then
    s.freeT=.4
    if abs(turn)<1.6 then
      local x,y,a,ok=s.x,s.y,s.a,true
      for k=1,3 do
        x,y=x+cos(a)*1.2,y+sin(a)*1.2
        a=s.a+max(-.3*k,min(.3*k,turn))
        ok=ok and fits(s,x,y,cos(a),sin(a))
      end
      if ok then s.pulled,s.freeT,s.touch,s.freed=nil,nil,nil,G.time+9 return false end
    end
  end
  s.v,s.w,s.touch=0,0,G.time
  if s.awayT and s.awayT>G.time and shift(s,dt,s.awayA) then return true end
  local side=turn<0 and -1 or 1
  if s.turnT and s.turnT>G.time and not stern then side=s.turnSide end
  local step=min(.45*dt,side*turn>0 and abs(turn) or 9)
  for n=1,stern and 1 or 2 do
    local a=s.a+side*step
    local fx,fy=cos(a),sin(a)
    for i=1,#ways do
      local x,y=s.x+cos(c+ways[i])*1.3*dt,s.y+sin(c+ways[i])*1.3*dt
      local turned=step>0 and fits(s,x,y,fx,fy)
      if turned or not (stern and step>.1*dt) and fits(s,x,y,s.fx,s.fy) then set(s,x,y,turned and a or s.a,dt) return true end
    end
    if step>0 and fits(s,s.x,s.y,fx,fy) then set(s,s.x,s.y,a,dt) return true end
    -- Keep the other side for a time.
    side=-side
    s.turnT,s.turnSide=G.time+4,side
    step=.45*dt
  end
  for i=1,#back do if shift(s,dt,c+back[i]) then
    s.awayN=s.awayT and G.time-s.awayT<12 and (s.awayN or 0)+1 or 1
    s.awayT,s.awayA=G.time+1.2,c+back[i]
    if s.awayN>=2 then s.sternT,s.awayN=G.time+12,0 end
    return true
  end end
  return false
end
-- Steer toward a world direction. wx and wy are zero when nobody steers. Return false when the ship rests.
function S.sail(s,dt,wx,wy,top)
  local wind=S.wind(s)
  top=(top or s.top)*(1+.13*wind)*(.45+.55*s.hp/s.max)*(1-.25*(s.burn or 0))*(.24+.76*s.rig)*(s.drag or 1)
  if s.lash or s.sunk then wx,wy=0,0 end
  local want=wx~=0 or wy~=0
  local turn,goal=0,0
  if want then
    local c=atan2(wy,wx)/STEP
    if not s.line or abs((c-s.line+8)%16-8)>.6 then s.line=floor(c+.5)%16 end
    turn=(s.line*STEP-s.a+pi)%TAU-pi
    -- A ship that stands still goes astern when the goal lies behind it.
    local ahead=cos(turn)
    goal=ahead>-.3 and top*max(.2,ahead) or s.v<.8 and -1.3 or .3
    -- A hull that touched the land moves away from it first, so that it has room for the turn.
    if s.touch and G.time-s.touch<1.1 and abs(turn)>.3 then goal=s.touchU>0 and -1.5 or 1.7 end
  end
  local brake=s.sunk and 3 or s.lash and 4 or want and 2 or 1.15
  s.v=s.v+max(-brake*dt,min((1.5+.4*max(0,wind))*dt,goal-s.v))
  if not want and abs(s.v)<.03 then s.v=0 end
  -- A slow ship turns slowly, and the rudder needs a moment.
  local rate=.38+.12*abs(s.v)
  local w=want and max(-rate,min(rate,turn*2.4)) or 0
  s.w=s.w+max(-1.5*dt,min(1.5*dt,w-s.w))
  if not want and abs(s.w)<.01 then s.w=0 end
  s.want=want
  s.mx,s.my=0,0
  if want then if pull(s,dt,wx,wy) then return true end else s.tryT,s.tryX,s.pulled=nil,nil,nil end
  if s.v==0 and s.w==0 then
    -- A ship at rest swings to the closest of the 16 headings when there is room.
    s.line,s.skew=nil,nil
    local d=(floor(s.a/STEP+.5)*STEP-s.a+pi)%TAU-pi
    if abs(d)>1e-4 and not (s.lash or s.plank or s.sunk or s.stiff) then
      local a=s.a+max(-.25*dt,min(.25*dt,d))
      if fits(s,s.x,s.y,cos(a),sin(a)) then s.skew=true set(s,s.x,s.y,a,dt) return false end
      s.stiff=true
    end
    carry(s,dt,0)
    return false
  end
  s.stiff,s.skew=nil,nil
  local a=s.a+s.w*dt
  local fx,fy=cos(a),sin(a)
  -- The hull drifts a little to the outside of a turn.
  local b=a-s.w*.24*min(1,abs(s.v)/4)
  local step=s.v*dt
  local mx,my=cos(b)*step,sin(b)*step
  local x,y=s.x+mx,s.y+my
  local ok,u,v,other=fits(s,x,y,fx,fy)
  if ok then set(s,x,y,a,dt) return true end
  -- Two hulls that already overlap cannot turn. The water pushes this one away from the other one.
  if other and not fits(s,s.x,s.y,s.fx,s.fy) then
    local dx,dy=s.x-other.x,s.y-other.y
    local l=max(.01,sqrt(dx*dx+dy*dy))
    dx,dy=dx/l*1.6*dt,dy/l*1.6*dt
    local was=other.sunk
    other.sunk=1
    local free=fits(s,s.x+dx,s.y+dy,s.fx,s.fy)
    other.sunk=was
    s.v=s.v*(1-dt)
    if free then set(s,s.x+dx,s.y+dy,s.a,dt) return true end
  end
  if other then ram(s,other) end
  s.touch,s.touchU=G.time,u
  -- Slide along the shore on one axis, as World.move does.
  if fits(s,x,s.y,fx,fy) then s.v=s.v*(1-dt) set(s,x,s.y,a,dt) return true end
  if fits(s,s.x,y,fx,fy) then s.v=s.v*(1-dt) set(s,s.x,y,a,dt) return true end
  -- Push off from the point that touches, and keep the turn.
  local px,py=-(u*fx+v*fy),-(u*fy-v*fx)
  local l=max(.01,sqrt(px*px+py*py))
  px,py=px/l*1.1*dt,py/l*1.1*dt
  s.v=s.v*(1-2.5*dt)
  if fits(s,s.x+px,s.y+py,fx,fy) then set(s,s.x+px,s.y+py,a,dt) return true end
  if fits(s,s.x+px,s.y+py,s.fx,s.fy) then s.w=0 set(s,s.x+px,s.y+py,s.a,dt) return true end
  if fits(s,s.x,s.y,fx,fy) then set(s,s.x,s.y,a,dt) return true end
  s.w,s.v=0,s.v*(1-4*dt)
  carry(s,dt,0)
  return false
end

-- Something else pulls a hull over the water, such as a monster. Return false when the hull has no room there.
function S.tow(s,dx,dy,dt)
  local x,y=s.x+dx,s.y+dy
  if s.sunk or not fits(s,x,y,s.fx,s.fy) then return false end
  set(s,x,y,s.a,dt)
  return true
end

-- Mooring ----------------------------------------------------------------------------
-- The ways to a berth, the short ones first: two offsets in tiles, the change of the heading in steps, and the cost.
local berths={}
for i=-7,7 do for j=-7,7 do for t=-4,4 do local c=sqrt(i*i+j*j)*.75+abs(t)*.8 if c<6.4 then berths[#berths+1]={i*.75,j*.75,t,c+(i*13+j*7+t)*1e-5} end end end end
table.sort(berths,function(a,b) return a[4]<b[4] end)
local probe={}
-- Test if the hull can go straight to a place while it turns.
local function clearWay(s,x,y,a)
  local turn=(a-s.a+pi)%TAU-pi
  local n=ceil(max(sqrt((x-s.x)^2+(y-s.y)^2)/.15,abs(turn)/.04,1))
  for k=1,n do
    local t=k/n
    local b=s.a+turn*t
    if not fits(s,s.x+(x-s.x)*t,s.y+(y-s.y)*t,cos(b),sin(b)) then return false end
  end
  return true
end
-- Test if a hull at a place has land close to one of its sides. This test is quick, so the other tests can wait.
local function beach(x,y,fx,fy)
  for u=-1.2,2.4,1.2 do for v=-3.4,3.4,6.8 do if not sea(x+u*fx+v*fy,y+u*fy-v*fx) then return true end end end
  for u=-1.2,2.4,1.2 do for v=-4.5,4.5,9 do if not sea(x+u*fx+v*fy,y+u*fy-v*fx) then return true end end end
end
local function ashore(x,y) for i=-8,8 do for j=-8,8 do if not sea(x+i,y+j) then return true end end end end
-- Look for a berth beside a shore, a part of the work in each call. s.berth holds the last result.
local function seek(s,count)
  local q=s.seek
  if not q or (q.x-s.x)^2+(q.y-s.y)^2>.36 or abs((q.a-s.a+pi)%TAU-pi)>.2 then
    q=q or {}
    s.seek=q
    q.x,q.y,q.a,q.i,q.done=s.x,s.y,s.a,0,not ashore(s.x,s.y)
    if q.done then s.berth=nil end
  end
  if q.done then return end
  local h=floor(q.a/STEP+.5)
  for _=1,count do
    q.i=q.i+1
    local c=berths[q.i]
    if not c then q.done,s.berth=true,nil return end
    local x,y,a=q.x+c[1],q.y+c[2],(h+c[3])*STEP
    local fx,fy=cos(a),sin(a)
    if beach(x,y,fx,fy) and fits(s,x,y,fx,fy) then
      probe.x,probe.y,probe.fx,probe.fy,probe.k=x,y,fx,fy,s.k
      if S.landing(probe) and S.room(s,x,y,probe.fx,probe.fy) and clearWay(s,x,y,a) then
        q.done=true
        s.berth={x=x,y=y,a=a%TAU}
        return
      end
    end
  end
end
S.seek=seek
-- Bring a ship beside the shore. The crew pulls it there and lays the plank. Return false when no berth is near.
function S.moor(s)
  if s.moored or s.lash or s.sunk then return false end
  local b=s.berth
  if not (b and clearWay(s,b.x,b.y,b.a)) then s.seek=nil seek(s,#berths+1) b=s.berth end
  if not b then return false end
  local turn=(b.a-s.a+pi)%TAU-pi
  s.moored={x0=s.x,y0=s.y,a0=s.a,x=b.x,y=b.y,turn=turn,t=0,time=max(.5,sqrt((b.x-s.x)^2+(b.y-s.y)^2)/1.3,abs(turn)/.42)}
  s.v,s.w,s.want,s.line,s.plank,s.volley=0,0,false,nil,nil,nil
  return true
end
local function mooring(s,dt,push)
  local q=s.moored
  q.stop=push and (q.stop or 0)+dt or 0
  s.mx,s.my=0,0
  q.t=min(q.time,q.t+dt)
  local k=q.t/q.time
  k=k*k*(3-2*k)
  local x,y,a=q.x0+(q.x-q.x0)*k,q.y0+(q.y-q.y0)*k,q.a0+q.turn*k
  -- Another ship can come into the way, and the hero can change the plan. The corner of a tile can touch the margin of the outline for a moment.
  local ok,_,_,other=fits(s,x,y,cos(a),sin(a))
  q.hold=ok and 0 or (q.hold or 0)+dt
  if q.stop>.35 or other or q.hold>.4 then s.moored,s.berth,s.seek=nil,nil,nil carry(s,dt,0) return end
  set(s,x,y,a,dt)
  if k>=1 then
    s.moored,s.berth,s.shoreT=nil,nil,0
    if G.hero.steers and G.hero.ship==s then S.unhelm(G.hero) end
    -- The ship of another crew stays at its berth.
    if not s.mine then s.plan,s.docked='hold',true end
  end
end

-- Cannons ----------------------------------------------------------------------------
S.RELOAD=4.2
S.BROKEN=.3
local BALL=11.5               -- The speed of a ball in tiles for each second.
local WARN=1.25               -- The time from the cone on the water to the shot of a foe.
-- The kinds of shot. hull and rig are the parts of the damage that go to the hull and to the sails. crew is the damage to a person near the hit.
-- range is a part of S.RANGE, load a part of the time to load, wide widens the broadside, and n is the number of pieces from one cannon.
S.shots={
  iron={name='Iron',hull=1,rig=0,range=1,load=1,text='Breaks the hull.'},
  chain={name='Chain',hull=.22,rig=1,range=.92,load=1,wide=1.3,text='Tears the sails. A ship without sails is slow, and hooks hold it.'},
  grape={name='Grape',hull=.1,rig=.06,crew=9,range=.66,load=.85,wide=2,n=3,text='Sweeps the crew from the deck. It does not fly far.'},
  fire={name='Fire',hull=.55,rig=.25,burn=.34,range=.9,load=1.35,text='Sets a ship on fire.'},
}
S.order={'iron','chain','grape','fire'}
-- Fire all cannons of one side, one after the other.
function S.fire(s,side,shot)
  if s.sunk or (s.load[side] or 0)>0 then return false end
  shot=S.shots[shot or s.shot] and (shot or s.shot) or 'iron'
  s.load[side]=S.RELOAD*(1.6-.6*(s.mine and 1 or s.skill))*S.shots[shot].load*(s.quick or 1)
  s.salvo=s.salvo or {}
  s.salvo[#s.salvo+1]={side=side,t=0,n=0,shot=shot}
  return true
end
-- Return the place of a cannon and the direction of its shot.
local function muzzle(s,side,i)
  local u=S.ports[i]
  local x,y=toWorld(s,u,side*(beam(u)+.35))
  return x,y,side*s.fy,-side*s.fx
end
S.muzzle=muzzle
local function guns(s) return s.guns==2 and 2 or 1,s.guns==2 and 3 or s.guns==3 and 3 or 4 end
S.gunsOf=guns
-- The reach of the cannons of a ship with its present shot, in tiles.
function S.rangeOf(s,shot) return S.RANGE*(s.long or 1)*(S.shots[shot or s.shot] or S.shots.iron).range end
local function salvos(s,dt)
  local l=s.salvo
  for k=#(l or ''),1,-1 do
    local q=l[k]
    q.t=q.t-dt
    if q.t<=0 then
      local first,last=guns(s)
      local i=q.side>0 and first+q.n or last-q.n
      local x,y,dx,dy=muzzle(s,q.side,i)
      local w=S.shots[q.shot] or S.shots.iron
      for _=1,w.n or 1 do
        local a=atan2(dy,dx)+(rnd()*2-1)*S.SPREAD*(2-1.2*(s.mine and 1 or s.skill))*(w.wide or 1)
        S.balls[#S.balls+1]={x=x,y=y,z=13*(s.k or 1),vz=(5+rnd()*5)*(s.long or 1),dx=cos(a),dy=sin(a),speed=BALL*(w.n and .92+rnd()*.16 or 1),way=0,from=s,shot=q.shot,far=S.rangeOf(s,q.shot)+(q.shot=='grape' and .6 or 2),
          dmg=(10+rnd()*7)*(.6+.4*(s.mine and 1 or s.skill))*(s.power or 1)}
      end
      -- The ship leans away from the shot.
      s.kick=(s.kick or 0)-q.side*.012
      s.shots=(s.shots or 0)+1
      S.puff(x+dx*.3,y+dy*.3,13*(s.k or 1),dx,dy,s,q.side)
      G.shake=min(1,G.shake+.1*S.near(s)) G.sound('ship_cannon',s,1,nil,26)
      q.n,q.t=q.n+1,.07+rnd()*.07
      if q.n>last-first then table.remove(l,k) end
    end
  end
end
-- Smoke and splashes. The pack draws them. A fixed pool avoids garbage.
S.smoke,S.splash={},{}
for i=1,48 do S.smoke[i]={t=9} end
for i=1,16 do S.splash[i]={t=9} end
local nextSmoke,nextSplash=0,0
local SPARK={up=74,life=1}
-- s and side tell where the smoke starts, so that the hull can hide it.
function S.puff(x,y,z,dx,dy,s,side)
  for k=1,4 do
    nextSmoke=nextSmoke%48+1
    local q=S.smoke[nextSmoke]
    q.x,q.y,q.z,q.t,q.dx,q.dy,q.k=x,y,z,-.03*k,dx*(3.4-.6*k)+rnd()*.5-.25,dy*(3.4-.6*k)+rnd()*.5-.25,.8+rnd()*.5
    q.flash,q.dark,q.ship,q.side=k==1,nil,s,side
  end
end
-- Dark smoke rises from a fire.
local function soot(x,y,z)
  nextSmoke=nextSmoke%48+1
  local q=S.smoke[nextSmoke]
  q.x,q.y,q.z,q.t,q.dx,q.dy,q.k=x,y,z,.01,WX*.9,WY*.9,1
  q.flash,q.dark,q.ship,q.side=nil,true,nil,nil
end
-- Flames on a deck: u, v, the height above the main deck and the size. The first ones burn first.
S.flames={{.35,-1.05,0,1.05},{-.9,1.1,0,1.1},{.62,.1,30,1},{1.7,.55,0,1},{2.36,-.2,24,.9},{-1.5,-.5,0,1},{-3.5,-.7,15,1.05},{.2,.9,0,.9}}
local function blaze(s,dt)
  s.sootT=(s.sootT or 0)-dt
  if s.sootT>0 or S.near(s)<=0 or s.sunk and s.sunk>4.5 then return end
  s.sootT=.2-.1*s.burn
  local q=S.flames[rnd(max(1,min(#S.flames,ceil(s.burn*8))))]
  local x,y=toWorld(s,q[1],q[2])
  local high=(S.DECK+q[3])*(s.k or 1)
  soot(x,y,high+16)
  G.burst(x,y,SEA+high+8,1,255,176,72,.9,SPARK)
end
function S.spray(x,y) nextSplash=nextSplash%16+1 local q=S.splash[nextSplash] q.x,q.y,q.t,q.k=x,y,0,rnd() end
-- Three places on each side and one at the stern can break. The picture of the hull shows them.
S.wounds={{-.85,1},{.35,1},{1.5,1},{-.85,-1},{.35,-1},{1.5,-1},{-4.5,0}}
-- own is true when a ship hurts itself on another hull.
function S.hurt(s,n,source,x,y,own)
  if s.sunk then return 0 end
  -- sturdy is the part of a blow that a better hull still feels.
  n=n*(s.sturdy or 1)
  s.hp=max(0,s.hp-n)
  s.flash,s.hitT=.16,G.time
  -- A fire can sink the ship later. The credit goes to the last one who hit it.
  if source then s.hitBy=source end
  -- A fight of the ships is also a fight for the hero on board, so there is no rest.
  if G.hero.ship==s then G.quiet=0 end
  if source and not own and (source==G.hero or source.mine) then
    s.truce=nil
    -- A pirate does not let a black flag pass that fires at him.
    if s.brother and not s.spurned then s.spurned=true G.tell('ship_spurned',s,source) end
    -- One stray ball makes no enemy. A broadside does. A deck without a crew has no anger.
    if not (s.foe or s.mine or s.angry or s.beaten) then
      s.wrong=(s.wrong or 0)+n
      if s.wrong>34 then S.anger(s) end
    end
  end
  if x and n>=6 then
    local u,v=toLocal(s,x,y)
    local best,b=1e9
    for i,q in ipairs(S.wounds) do
      if not s.holes[i] then local d=(q[1]-u)^2+(q[2]*1.6-v)^2+(q[2]==0 and u>-3.6 and 9 or 0) if d<best then best,b=d,i end end
    end
    -- A hole opens for each tenth of the health that is gone.
    if b and #S.wounds*(1-s.hp/s.max)>(s.wounds or 0) then s.holes[b]=true s.wounds=(s.wounds or 0)+1 end
    G.burst(x,y,SEA+12,12,170,120,70,2.2,{up=60,life=.7}) G.burst(x,y,SEA+12,6,90,70,60,1.6,{up=40,life=.9})
  end
  if s.hp<s.max*.62 and n>=8 and rnd()<.3 then S.ignite(s) end
  if s.hp<=0 then S.sink(s,source) end
  return n
end
-- Damage the sails. part is a part of whole sails. A small ship has less cloth, so it loses more.
function S.tear(s,part,source)
  if s.sunk then return end
  local was=s.rig
  s.rig=max(0,s.rig-part/(s.cloth or 1))
  s.hitT=G.time
  if G.hero.ship==s then G.quiet=0 end
  if source and (source==G.hero or source.mine) then s.truce=nil if s.brother and not s.spurned then s.spurned=true G.tell('ship_spurned',s,source) end end
  if was>=S.BROKEN and s.rig<S.BROKEN then
    G.sound('ship_rip',s,1,nil,24)
    G.tell('ship_broken',s,source)
  end
end
-- Grape sweeps the deck: one piece hurts the closest person near its way.
local function rake(s,b,n,by)
  local best,t=1.7
  for j=1,#s.deck do
    local e=s.deck[j]
    if e.hp and not e.dead and not e.body then local d=(e.x-b.x)^2+(e.y-b.y)^2 if d<best then best,t=d,e end end
  end
  if t then G.hurt(t,n*(.8+rnd()*.4),by,{}) return true end
end
-- Splinters and broken planks stay on the deck: at most three places.
S.scars={{1.36,-.62},{-.98,-1.02},{.12,1.12}}
function S.scar(s,n) s.scars=min(#S.scars,(s.scars or 0)+(n or 1)) end
-- Make a member of a crew an enemy of the hero. The hero cannot strike a person of the realm, so a person loses that mark. A save still needs the data.
local function rouse(m)
  m.side,m.alert,m.fighter='foe',20,true
  if m.npc then if G.live[m.npc]==m then G.live[m.npc]=nil end m.person,m.npc=m.npc,nil end
end
-- Make a member of a crew a friend of the hero.
local function enlist(m)
  m.side,m.fighter,m.alert,m.angry,m.target,m.wind='ally',true,nil,nil,nil,nil
  if m.person then m.npc,m.person=m.person,nil end
end
-- A peaceful ship and its crew turn against the hero.
function S.anger(s)
  s.angry,s.truce=true,nil
  for _,m in ipairs(s.crew) do rouse(m) end
  if S.near(s)>0 then G.say('The '..s.name..' is now your enemy.','ff6a7a') end
end
function S.ignite(s,k) if not s.sunk then if (s.burn or 0)<=0 then G.sound('burst',s) end s.burn=min(1,(s.burn or 0)+(k or .5)) end end
-- Boards from the hold close the holes.
function S.mend(s,n)
  s.hp=min(s.max,s.hp+n)
  if (s.scars or 0)>0 then s.scars=s.hp>=s.max and 0 or s.scars-1 if s.scars<=0 then s.scars=nil end end
  local want=floor(#S.wounds*(1-s.hp/s.max)+.5)
  for i=#S.wounds,1,-1 do if s.holes[i] and (s.wounds or 0)>want then s.holes[i]=nil s.wounds=s.wounds-1 end end
end
-- The person who answers for a ball: the hero, or one of the crew. A creature can strike back only at a person.
local function gunner(s) return s.pilot or s.mine and G.hero or s.crew[1] end
-- Return the creature of the sea that a ball meets. A hidden one is out of reach, and a ball for a ship passes a peaceful one.
local function target(b)
  for _,m in ipairs(G.mobs) do
    if m.def.swim and not (m.deep or m.dead or m.pet) and (m.side=='foe' or m.side=='hunter' or m.angry) then
      local r=.55+(m.wide or 0)
      if (m.x-b.x)^2+(m.y-b.y)^2<r*r then return m end
    end
  end
end
-- A ball of the hero that strikes the shore hurts the foes there.
local function blast(b)
  for i=#G.mobs,1,-1 do
    local m=G.mobs[i]
    if m and not m.dead and not m.npc and kit.threat(m) and (m.x-b.x)^2+(m.y-b.y)^2<(1+(m.wide or 0))^2 then G.hurt(m,b.dmg*2,G.hero,{}) end
  end
end
local function balls(dt)
  for i=#S.balls,1,-1 do
    local b=S.balls[i]
    b.x,b.y=b.x+b.dx*b.speed*dt,b.y+b.dy*b.speed*dt
    b.way=b.way+b.speed*dt
    b.vz=b.vz-52*dt
    b.z=b.z+b.vz*dt
    local gone
    for k=1,#list do
      local s=list[k]
      local w=S.shots[b.shot] or S.shots.iron
      -- Chain and grape fly over the rail, so they meet the sails and the people.
      if s~=b.from and not s.sunk and b.z<(S.DECK+S.RAIL)*(s.k or 1)+(w.hull<.5 and 40 or 0) and on(s,b.x,b.y,w.crew and -.45 or .12) then
        gone=true
        local by=b.from.pilot or b.from
        if w.rig>0 then S.tear(s,b.dmg*w.rig/118,by) end
        S.hurt(s,b.dmg*w.hull,by,b.x,b.y) G.sound(w.crew and 'ship_hail' or 'ship_crack',s,1,nil,20) G.shake=min(1,G.shake+.16*w.hull*S.near(s))
        if w.burn and rnd()<w.burn then S.ignite(s,.34) end
        if w.crew then rake(s,b,w.crew*(b.from.mine and 1.6 or 1)*(b.from.power or 1),gunner(b.from)) if rnd()<.05 then S.scar(s) end
        else
          -- The splinters hurt the people beside the hole.
          for j=#s.deck,1,-1 do local e=s.deck[j] if e.hp and not e.dead and (e.x-b.x)^2+(e.y-b.y)^2<.9 then G.hurt(e,b.dmg*.55*w.hull,gunner(b.from),{}) break end end
          if w.hull>=.5 and rnd()<.14 and s.hp<s.max*.8 then S.scar(s) end
        end
        break
      end
    end
    local h=G.hero
    if not gone and h.boat and not b.from.mine and (h.x-b.x)^2+(h.y-b.y)^2<.35 and b.z<20 then gone=true G.hurt(h,b.dmg*1.2,gunner(b.from),{}) S.spray(b.x,b.y) end
    if not gone then
      local m=target(b)
      if m then gone=true G.hurt(m,b.dmg*3,gunner(b.from),{}) S.spray(b.x,b.y) G.sound('ship_crack',b,1,nil,20) end
    end
    if not gone and not sea(b.x,b.y) then gone=true if b.from.mine then blast(b) end G.burst(b.x,b.y,World.z(b.x,b.y)+4,10,150,130,100,1.8) G.sound('burst',b) end
    if not gone and (b.z<=0 or b.way>(b.far or S.RANGE+2)) then gone=true S.spray(b.x,b.y) G.burst(b.x,b.y,SEA+1,8,206,230,255,1.1,{up=66,life=.7}) G.sound('splash',b) end
    if gone then table.remove(S.balls,i) end
  end
end

-- Boarding --------------------------------------------------------------------------------
-- The shortest way between two decks. Return its length and the two ends in local places.
local function gap(a,b)
  local best,long,au,av,bu,bv=1e9,1e9
  for i=0,8 do
    local u=-1.4+i*.45
    for side=-1,1,2 do
      local v=side*(beam(u)-.4)
      if open(u,v) then
        local x,y=toWorld(a,u,v)
        local p,q=toLocal(b,x,y)
        p=max(-1.4,min(2.2,p))
        q=(q>0 and 1 or -1)*(beam(p)-.4)
        if open(p,q) then
          local X,Y=toWorld(b,p,q)
          local d=sqrt((X-x)^2+(Y-y)^2)
          -- The plank leaves the ship at the side that faces the other ship.
          local c,e=toLocal(a,X,Y)
          local cost=d+busy(u,v)+busy(p,q)
          if e*side>0 and abs(e)>abs(v) and cost<best and leaves(c,e,u,v) then
            local m,n=toLocal(b,x,y)
            if leaves(m,n,p,q) then best,long,au,av,bu,bv=cost,d,u,v,p,q end
          end
        end
      end
    end
  end
  return long,au,av,bu,bv
end
S.gap=gap
-- Return a ship that lies close enough for a plank. Hooks also hold a ship without sails when only a corner of its hull is near.
function S.beside(s)
  for i=1,#list do
    local q=list[i]
    if q~=s and not q.sunk and not q.lash and (q.x-s.x)^2+(q.y-s.y)^2<110 and abs(q.v)+abs(s.v)<5.5 then
      local d=gap(s,q)
      if d<3.1 or q.rig<S.BROKEN and (q.foe or q.angry) and (q.x-s.x)^2+(q.y-s.y)^2<96 then return q,d end
    end
  end
end
-- Hold two ships together. The plank follows when both rest.
function S.board(a,b)
  if a.sunk or b.sunk or a.lash or b.lash then return false end
  a.lash,b.lash,a.lashT,b.lashT=b,a,0,0
  a.plank,b.plank=nil,nil
  G.sound('ship_plank',a)
  for _,m in ipairs(b.crew) do m.alert=20 end
  for _,m in ipairs(a.crew) do m.alert=20 end
  G.tell('ship_boarded',b,a)
  return true
end
-- Cut the ropes.
function S.part(s)
  local q=s.lash
  if not q then return end
  s.lash,q.lash,s.plank,q.plank=nil,nil,nil,nil
  s.loose,q.loose=G.time,G.time
  G.sound('ship_plank',s)
end
-- Bring a hull one step toward its place beside another one, on the same line. Return true when it moved.
-- While the hulls cross each other, the goal lies further out, so that there is room for the turn.
local function warp(q,s,dt)
  local u,v=toLocal(s,q.x,q.y)
  local turn=(s.a+(q.fx*s.fx+q.fy*s.fy>=0 and 0 or pi)-q.a+pi)%TAU-pi
  local a=q.a+max(-.5*dt,min(.5*dt,turn))
  local out=2*(1+(q.k or 1)/(s.k or 1))+.62+min(1.8,abs(turn)*1.8)
  -- A hull before the bow or behind the stern goes to the side first, around the corner.
  local round=abs(u)>3.6 and abs(v)<out-1
  local x,y=toWorld(s,round and u*1.1 or max(-1.2,min(1.2,u)),(v>=0 and 1 or -1)*out)
  x,y=x-q.x,y-q.y
  local l=sqrt(x*x+y*y)
  if l<.06 and abs(turn)<.02 then return false end
  local k=min(1,1.2*dt/max(.001,l))
  x,y=q.x+x*k,q.y+y*k
  local c,n=cos(a),sin(a)
  if fits(q,x,y,c,n) then set(q,x,y,a,dt) return true end
  if fits(q,x,y,q.fx,q.fy) then set(q,x,y,q.a,dt) return true end
  if fits(q,q.x,q.y,c,n) then set(q,q.x,q.y,a,dt) return true end
  return false
end
local function hold(s,dt)
  local q=s.lash
  if not q then return end
  if q.sunk or s.sunk then S.part(s) return end
  if s.plank then return end
  s.lashT=s.lashT+dt
  if s.id>q.id then return end
  if abs(s.v)+abs(q.v)>=.6 then return end
  -- The crews pull the ships together until they lie side by side. Then they lay the plank.
  -- When a corner holds the hulls for six seconds, they may rub over each other.
  local rub=s.lashT>6 and (gap(s,q)>3.4 or not fits(q,q.x,q.y,q.fx,q.fy))
  if rub then s.sunk=1 end
  local moved=warp(q,s,dt)
  if rub then s.sunk=nil end
  moved=moved or warp(s,q,dt)
  if moved and s.lashT<(rub and 14 or 9) then return end
  local d,au,av,bu,bv=gap(s,q)
  if d<4 then
    local ax,ay=toWorld(s,au,av)
    local bx,by=toWorld(q,bu,bv)
    lay(s,bx,by,au,av,q) lay(q,ax,ay,bu,bv,s)
  elseif s.lashT>16 then S.part(s) end
end
-- A ship without a will of its own: nobody steers it, aims or takes a side.
local function disarm(s) s.plan,s.foe,s.angry,s.guard,s.enemy,s.aim,s.volley,s.docked,s.lands=nil,nil,nil,nil,nil,nil,nil,nil,nil end
-- A ship that lost its crew waits for a new owner.
local function yield(s) disarm(s) s.plan,s.beaten,s.salvo='hold',true,nil end
S.yield=yield
function S.take(s)
  disarm(s)
  s.mine,s.beaten,s.pilot=true,nil,s.pilot==G.hero and s.pilot or nil
  for _,m in ipairs(s.crew) do enlist(m) end
  -- The sea chest of the new ship keeps the goods.
  for i=1,#s.goods do s.store[#s.store+1]=s.goods[i] s.goods[i]=nil end
  G.say('The '..s.name..' is yours.','ffda48') G.sound('triumph')
  G.tell('ship_taken',s)
end

-- Loss -----------------------------------------------------------------------------------------
-- Put the hero into the small boat beside a ship.
function S.toBoat(s)
  local h=G.hero
  local x,y=h.x,h.y
  S.leave(h)
  h.cross=nil
  -- The side near the viewer comes first, so that the hull does not hide the boat.
  local side=s.fx-s.fy>0 and -1 or 1
  for r=0,30 do for k=0,15 do
    local a=pi/2+(k%2==0 and 1 or -1)*ceil(k/2)*pi/8
    local u,v=.4+cos(a)*(r*.4),side*sin(a)*(2.9+r*.35)
    local nx,ny=toWorld(s,u,v)
    if World.clear(nx,ny,.28,true) and not S.at(nx,ny) then
      h.x,h.y,h.z,h.boat=nx,ny,SEA,true
      h.swingT,h.rollX,h.rollT,h.gather,h.fishing,h.sneak=nil,nil,nil,nil,nil,nil
      G.focusT=0
      return true
    end
  end end
  h.x,h.y,h.z,h.boat=x,y,SEA,true
end
-- Goods float for a time. A person in a boat or on a deck can reach them.
function S.float(x,y,items,name,time)
  if #items==0 then return end
  -- goods is the number of their picture. The painter of the ships knows it, and the sprite of the thing takes its place without the painter.
  local chest=name=='Sea chest'
  local b={body=true,x=x,y=y,z=SEA,thing=chest and 'chest' or 'crate',goods=chest and 2 or 1,name=name or 'Floating goods',items=items,t=time or 180,lift=0,tall=-8,afloat=true}
  G.bodies[#G.bodies+1]=b
  return b
end
function S.sink(s,source)
  if s.sunk then return end
  s.sunk,s.hp,s.killer=0,0,source
  if s.lash then S.part(s) end
  s.plank,s.salvo,s.volley,s.moored,s.berth,s.seek,s.aims,s.showBoth=nil,nil,nil,nil,nil,nil,nil,nil
  s.list,s.nose=rnd()<.5 and 1 or -1,rnd()<.6 and 1 or -1
  G.sound('ship_sinking',s,1,nil,24)
  local h=G.hero
  if h.ship==s then G.say('The '..s.name..' sinks! Take the small boat.','ff6a7a') h.steers=nil elseif S.near(s)>0 then G.say('The '..s.name..' sinks.','ffda48') end
  if h.cross and (h.cross.ship==s or h.cross.from==s) then h.cross=nil S.toBoat(s) end
  G.tell('ship_sunk',s,source)
end
local SINK=8
S.SINK=SINK
local function sinking(s,dt)
  local h=G.hero
  local before=s.sunk
  s.sunk=before+dt
  if s.sunk>1.7 then
    if h.ship==s then S.toBoat(s) end
    -- The ones who follow the hero swim. They wait until the hero stands on a shore.
    for i=#s.deck,1,-1 do local m=s.deck[i] if m.def and (companion(m) or m.pet) then S.stow(m) end end
  end
  if before<3 and s.sunk>=3 then
    local mine=s.killer==h or s.killer and s.killer.mine
    for i=#s.deck,1,-1 do local m=s.deck[i] if m.def and not m.dead then G.kill(m,mine and m.mob and h or nil) end end
    -- The best goods float. The rest sinks with the ship.
    local goods=s.mine and s.store or s.goods
    if goods and #goods>0 then
      table.sort(goods,function(a,b) return G.value(a)*a.n>G.value(b)*b.n end)
      local l={} for k=1,min(s.mine and 6 or 3,#goods) do l[k]=goods[k] end
      -- They come up on the side near the viewer, away from the small boat.
      local x,y=toWorld(s,2.7,(s.fx-s.fy>0 and -1 or 1)*3)
      if not sea(x,y) then x,y=s.x,s.y end
      S.float(x,y,l,s.mine and 'Sea chest' or nil,s.mine and 900 or nil)
    end
  end
  -- Water sprays where the last part of the hull goes down.
  if s.sunk>4.6 and floor(before*4)~=floor(s.sunk*4) then S.spray(toWorld(s,rnd()*7-3.5,rnd()*2.6-1.3)) end
  if s.sunk>=SINK then
    for i=#s.deck,1,-1 do
      local e=s.deck[i]
      S.leave(e)
      -- The remains of the hero float, so that the hero can reach them.
      if e.body then if e.hero then e.x,e.y,e.z,e.afloat,e.thing,e.goods=s.x,s.y,SEA,true,'crate',1 else e.t=0 end elseif e.def then lose(e) end
    end
    s.gone=true
    drop(list,s)
  end
end
-- The hero leaves a ship in the small boat, and the companions wait for the next shore.
function S.launch(s)
  S.toBoat(s)
  for i=#s.deck,1,-1 do local m=s.deck[i] if m.def and (S.companion(m) or m.pet) then S.stow(m) end end
end
-- Beasts and people who follow the hero wait while the hero sits in the small boat.
S.waiting={}
function S.stow(m)
  S.leave(m)
  m.cross,m.target=nil,nil
  if m.pet then m.pet.hp=floor(m.hp) end
  drop(G.mobs,m)
  S.waiting[#S.waiting+1]=m
end
local function companions()
  local h=G.hero
  if h.boat then
    for i=#G.mobs,1,-1 do local m=G.mobs[i] if companion(m) and not m.ship and World.block[World.at(m.x,m.y)]>=2 then S.stow(m) end end
  elseif #S.waiting>0 and not h.cross and (h.ship and not h.ship.sunk or World.block[World.at(h.x,h.y)]<2) then
    for i=#S.waiting,1,-1 do
      local m=S.waiting[i]
      S.waiting[i]=nil
      G.mobs[#G.mobs+1]=m
      if h.ship then local u,v=S.spot(h.ship,h.u,h.v) S.aboard(h.ship,m,u,v) else m.x,m.y=G.place(h.x+1,h.y+1) m.z=World.z(m.x,m.y) end
    end
  end
end

-- Courses ----------------------------------------------------------------------------------------
-- Choose the free course that is closest to the wanted one. Return the last heading when nothing is free.
local spread={0,.35,-.35,.7,-.7,1.1,-1.1,1.6,-1.6,2.2,-2.2,2.8}
local function steer(s,wx,wy,avoid)
  local a=atan2(wy,wx)
  local keep=s.bend
  local best,bc,bn=1e9
  for i=1,#spread do
    local q=a+spread[i]
    local c,n=cos(q),sin(q)
    local free=0
    for k=5,13,1.6 do
      local ok=sea(s.x+c*k-n*1.9,s.y+n*k+c*1.9) and sea(s.x+c*k+n*1.9,s.y+n*k-c*1.9) and sea(s.x+c*k,s.y+n*k)
      if ok then for j=1,#list do local o=list[j] if o~=s and o~=avoid and on(o,s.x+c*k,s.y+n*k,1.2) then ok=false break end end end
      if not ok then break end
      free=free+1
    end
    -- A change of the side costs a little, so the ship does not swing to and fro.
    local cost=abs(spread[i])+(6-free)*.5+(keep and abs(spread[i]-keep)*.15 or 0)
    if free<2 then cost=cost+4 end
    if cost<best then best,bc,bn,s.bend=cost,c,n,spread[i] end
  end
  return bc,bn
end
S.steer=steer
-- plan is follow, circle, board, flee, patrol or hold. nil gives the choice back to the ship.
function S.course(s,plan,target) s.plan,s.aim,s.wantT,s.docked,s.lands=plan,target,0,nil,nil end
-- Tell if a ship treats another one, or the hero in the small boat, as an enemy.
local function against(s,q)
  if q==G.hero then return (s.foe or s.angry) and not (s.brother and not s.spurned) end
  -- A small boat is not worth the powder of a pirate. Pirates let a black flag pass, and the guards of the realm do not.
  if s.brother and q.black and not s.spurned or q.brother and s.black and not q.spurned then return false end
  if s.guard and q.black or q.guard and s.black then return true end
  return (q.foe or false)~=(s.foe or false) or s.angry and q.mine or q.angry and s.mine
end
-- Return the closest enemy of a ship: another ship, or the hero in the small boat.
function S.enemy(s,reach)
  local h=G.hero
  local best,t=reach*reach
  for i=1,#list do
    local q=list[i]
    -- Nobody attacks the empty ship of the hero, or a ship without a crew that fights.
    if q~=s and not q.sunk and not q.beaten and against(s,q) and (not q.mine or h.ship==q) then
      local d=(q.x-s.x)^2+(q.y-s.y)^2
      if q.pilot==h or h.ship==q then d=d*.6 end
      if d<best then best,t=d,q end
    end
  end
  if h.boat and not h.shade and against(s,h) then local d=(h.x-s.x)^2+(h.y-s.y)^2 if d<best then best,t=d,h end end
  return t,t and sqrt((t.x-s.x)^2+(t.y-s.y)^2)
end
-- A foe with a crew comes alongside a ship that is slow for some seconds. When this fails, it uses its cannons for a time.
local function boards(s,t,dt)
  if not s.foe or #s.crew<2 or t==G.hero or t.lash or s.aloof and (t.rig or 1)>.35 or s.loose and G.time-s.loose<25 or (s.failT or 0)>G.time then s.slowT=0 return false end
  s.slowT=max(0,min(9,(s.slowT or 0)+(abs(t.v)<1.3 and dt or -2*dt)))
  if s.slowT<3 then s.boardT=0 return false end
  s.boardT=(s.boardT or 0)+dt
  if s.boardT>24 then s.failT,s.boardT,s.slowT=G.time+16,0,0 return false end
  return true
end
-- When nobody is left to fight on the other deck, the crew comes back and cuts the ropes.
local function retreat(s,dt)
  local q,h=s.lash,G.hero
  if h.ship==s or h.ship==q or h.cross or q.crew and #q.crew>0 then s.homeT=nil return end
  s.homeT=(s.homeT or 0)+dt
  if s.homeT<4 then return end
  for _,m in ipairs(s.crew) do if m.ship==q then m.target=nil if s.homeT>10 then m.cross=nil S.aboard(s,m) else S.cross(m) end end end
  if s.homeT>10 then s.homeT=nil S.part(s) end
end
-- The place and the heading of a ship after some seconds on the same curve. The hero in the small boat stays.
local function ahead(s,time)
  if not s.v then return s.x,s.y,0 end
  local b=s.w*time/2
  local way=s.v*time*(1-b*b/6)
  return s.x+cos(s.a+b)*way,s.y+sin(s.a+b)*way,s.a+b*2
end
-- Tell if a ship lies near a place.
local function crowded(s,x,y) for i=1,#list do local o=list[i] if o~=s and (o.x-x)^2+(o.y-y)^2<42 then return true end end return false end
-- A cunning crew tears the sails of a fast ship, sweeps a full deck that is near, and breaks the hull in all other cases.
local function choose(s,t,d)
  if s.shotFor then return s.shotFor(s,t,d) end
  if not s.cunning or not t.deck then return s.shot end
  if d<S.rangeOf(s,'grape')-.5 and #t.deck>1 and rnd()<.4 then return 'grape' end
  if (t.rig or 1)>.45 and rnd()<s.cunning then return 'chain' end
  return 'iron'
end
local function helm(s,dt)
  if s.lash and #s.crew>0 then retreat(s,dt) end
  local t,d=s.aim,nil
  if t and (t.gone or t.sunk or t.dead) then s.aim,t=nil,nil end
  s.lookT=(s.lookT or 0)-dt
  if not t and s.lookT<=0 then s.lookT=.5 s.enemy=S.enemy(s,s.hitT and G.time-s.hitT<20 and 34 or 23) end
  t=t or s.enemy
  if t and (t.gone or t.sunk or t==G.hero and not t.boat) then s.enemy,t=nil,nil end
  local plan=s.plan
  local war,calm=t and against(s,t),s.truce and s.truce>G.time
  if not plan then
    if not war or calm then plan='patrol'
    elseif s.kind=='trader' or not (s.foe or s.guard or s.angry) or s.hp<s.max*.22 and not s.brave then plan='flee'
    elseif boards(s,t,dt) then plan='board'
    elseif (t.x-s.x)^2+(t.y-s.y)^2>72 then plan='follow' else plan='circle' end
  end
  local wx,wy,top=0,0,s.top
  local dx,dy,side
  if t then dx,dy=t.x-s.x,t.y-s.y d=max(.01,sqrt(dx*dx+dy*dy)) dx,dy=dx/d,dy/d end
  if plan=='hold' or s.lash then wx,wy=0,0
  elseif t and plan=='follow' then
    if not s.plan or not t.v then if d>5.5 then wx,wy=dx,dy end
    else
      -- An escort or a pursuer sails abreast of the other ship, a little behind its bow, and keeps the same speed.
      local _,v=toLocal(t,s.x,s.y)
      local x,y=toWorld(t,-1.5,v>=0 and 6.2 or -6.2)
      x,y=x-s.x,y-s.y
      local far=max(.01,sqrt(x*x+y*y))
      local k=max(0,min(1,(6-far)/4))
      -- Beside a ship at rest, it takes in the sails and stays.
      s.still=abs(t.v)<.4 and far<(s.still and 4 or 2.4)
      if not s.still then
        wx,wy=x/far*(1-k)+t.fx*k,y/far*(1-k)+t.fy*k
        top=min(s.top,max(.7,max(0,t.v)*(x*t.fx+y*t.fy>0 and 1.12 or .85)+(far>2 and far*.5 or 0)))
      end
    end
  elseif t and plan=='flee' then wx,wy=-dx,-dy
  elseif t and plan=='board' then
    -- The goal is the water beside the other hull. Close to it, the ship turns to the same line and slows down.
    local u,v=toLocal(t,s.x,s.y)
    local x,y=toWorld(t,max(-1,min(1,u)),v>=0 and 4.4 or -4.4)
    x,y=x-s.x,y-s.y
    local far=max(.01,sqrt(x*x+y*y))
    local way,k=s.fx*t.fx+s.fy*t.fy>=0 and 1 or -1,max(0,min(1,(4.5-far)/3))
    wx,wy=x/far*(1-k)+t.fx*way*k,y/far*(1-k)+t.fy*way*k
    top=min(s.top,max(.8,far*.8))
    if d<8 and not s.lash and not t.lash and abs(s.v)<2.6 and abs(t.v)<1.6 then s.close=max(s.close or 0,1.7) end
  elseif t and plan=='circle' then
    -- Show the side that needs the shorter turn and has loaded cannons, and keep the distance of a good shot.
    local k=max(-.7,min(.7,(d-6)*.35))
    local best=1e9
    for q=-1,1,2 do
      local x,y=dx*k-dy*q,dy*k+dx*q
      local cost=abs((atan2(y,x)-s.a+pi)%TAU-pi)+s.load[q]*.22-(s.turn==q and .5 or 0)
      if cost<best then best,wx,wy=cost,x,y side=q end
    end
    s.turn=side
    top=s.top*.86
  else
    local home=s.home
    s.legT=(s.legT or 0)-dt
    -- A ship that cannot go on takes another goal.
    s.idleT=abs(s.v)<.3 and (s.idleT or 0)+dt or 0
    if not s.leg or s.legT<=0 or s.idleT>3 or (s.leg[1]-s.x)^2+(s.leg[2]-s.y)^2<16 then
      s.legT,s.idleT,s.leg=14+rnd()*8,0,nil
      for _=1,16 do
        local a,r=rnd()*TAU,(home.r or 13)*(.45+.55*rnd())
        local x,y=home.x+cos(a)*r,home.y+sin(a)*r
        if sea(x,y) and not crowded(s,x,y) then s.leg={x,y} break end
      end
      s.leg=s.leg or {home.x,home.y}
    end
    wx,wy=s.leg[1]-s.x,s.leg[2]-s.y
    top=s.top*.62
  end
  -- Two ships that meet bow to bow stop each other. After two seconds, the crew of the foe backs off and shows its side.
  if war and (plan=='circle' or plan=='follow') and s.touch and G.time-s.touch<.3 and abs(s.v)<1 then
    s.jamT=(s.jamT or 0)+dt
    if s.jamT>2 then s.jamT,s.backT,s.backSide=0,G.time+6,side or rnd()<.5 and 1 or -1 end
  end
  if t and (s.backT or 0)>G.time and not s.lash then wx,wy,top=-dx*.3-dy*s.backSide,-dy*.3+dx*s.backSide,s.top*.8 end
  s.wantT=(s.wantT or 0)-dt
  if wx~=0 or wy~=0 then
    s.thinkT=(s.thinkT or 0)-dt
    -- The way to a far target ends at its hull, so this hull is no obstacle yet.
    if s.thinkT<=0 then s.thinkT=.3 s.wx,s.wy=steer(s,wx,wy,plan=='follow' and (d>9 or s.plan) and t or nil) end
    wx,wy=s.wx or wx,s.wy or wy
    -- A tight turn costs the speed that a fight needs, so the ship takes it as a curve when the water is open.
    if war and s.bend==0 and s.v>-.5 then
      local turn=(atan2(wy,wx)-s.a+pi)%TAU-pi
      -- Two ships that hunt each other can end in one large circle, out of the reach of their cannons.
      -- After some seconds without a shot, the crew takes the sails in or turns to the other side.
      if d<15 and not s.plan and (plan=='follow' or plan=='circle') then
        s.idleT=(s.idleT or 0)+dt
        if s.idleT>5 then s.idleT,s.trickT,s.trick=0,2.8,rnd()<.5 and 0 or s.w>0 and -1 or 1 end
      end
      if (s.trickT or 0)>0 then
        s.trickT=s.trickT-dt
        if s.trick==0 then top=s.top*.25 else turn=s.trick end
      end
      if abs(turn)>.95 then local a=s.a+(turn>0 and .95 or -.95) wx,wy=cos(a),sin(a) end
    end
  end
  -- A foe shows its cone on the water before it fires, so that the other ship can turn away.
  local v=s.volley
  if v then
    v.t=v.t-dt
    if v.t<=0 then s.volley=nil S.fire(s,v.side,v.shot) end
  elseif war and d<S.RANGE+4 and not s.lash and not calm and not s.busy then
    -- The crew aims at the place where the other ship is when the balls arrive. A change of its course or speed makes them miss.
    local x,y,a=ahead(s,WARN)
    local X,Y=ahead(t,WARN+d/BALL)
    x,y=X-x,Y-y
    local c,n=cos(a),sin(a)
    local u,v=x*c+y*n,x*n-y*c
    local q=v>0 and 1 or -1
    if abs(v)<S.RANGE+1 and abs(u)<1+abs(v)*.12 and s.load[q]<=0 then
      local shot=choose(s,t,d)
      -- A crew waits with a shot that does not fly far enough.
      if abs(v)<S.rangeOf(s,shot)+1 then s.volley={side=q,t=WARN,time=WARN,shot=shot} s.idleT,s.trickT=0,0 end
    end
  end
  -- A foe beside a slow ship throws its ropes.
  if s.foe and t and t.ship and t~=G.hero and not s.lash and not t.lash and #s.crew>1 and not (s.aloof and (t.rig or 1)>.35) and (plan=='board' or not calm) and (not s.loose or G.time-s.loose>25) then
    -- A hull that touches something stands still, although its sails pull.
    s.close=(d<6.2 or plan=='board' and d<8) and (abs(t.v)<1.6 or t.touch and G.time-t.touch<.3) and (s.close or 0)+dt or 0
    if s.close>1.6 and gap(s,t)<3.5 then s.close=0 S.board(s,t) if t.mine then G.say('They board your ship!','ff6a7a') G.sound('horn') end end
  end
  return wx,wy,top
end

-- All ships ----------------------------------------------------------------------------------------
-- A hull pushes a small boat or a swimmer aside. Return true when it moved.
function S.ward(e)
  for i=1,#list do
    local s=list[i]
    if not (s.sunk and s.sunk>3) and on(s,e.x,e.y,.42) then
      local u,v=toLocal(s,e.x,e.y)
      local side=v>=0 and 1 or -1
      local over=u>4.3 and 1 or u<-4.3 and -1 or 0
      for k=over~=0 and 0 or 1,2 do
        local x,y
        if k==0 then x,y=toWorld(s,over*5,v+side*.09) else local a=max(-4.4,min(4.4,u)) x,y=toWorld(s,a,(k==1 and side or -side)*(beam(a)+.5)) end
        if World.clear(x,y,.28,true) then e.x,e.y=x,y return true end
      end
    end
  end
end
-- The planks creak when the hull rolls and turns, and at speed the bow meets a wave now and then.
local function noises(s,dt)
  if (G.hush or 0)>G.time then return end
  s.noiseT=(s.noiseT or 2)-dt
  if s.noiseT>0 then return end
  local rough=min(1,abs(s.roll)*14+abs(s.w)*1.4)
  if s.v>1.4 and rnd()<.65 then G.sound('ship_wave',s) s.noiseT=1.5+rnd()*2.2
  else G.sound('ship_creak',s) s.noiseT=(6-4*rough)*(.7+.6*rnd()) end
end
local SPRAY={up=52,life=.5}
-- The bow throws water at speed.
local function spray(s,dt)
  s.sprayT=(s.sprayT or 0)-dt
  if s.sprayT>0 then return end
  s.sprayT=.3/s.v
  local side=rnd()<.5 and 1 or -1
  local x,y=toWorld(s,4.2,side*.35)
  G.burst(x,y,SEA+2,1,226,242,255,1.3,SPRAY)
end
-- Floating goods beside a slow ship come on board.
local function haul(s)
  if abs(s.v)>3 then return end
  for _,b in ipairs(G.bodies) do
    if b.afloat and not b.empty and (b.x-s.x)^2+(b.y-s.y)^2<49 then
      local d,u,v=S.reach(s,b.x,b.y)
      if d<1.7 then
        b.afloat=nil
        S.aboard(s,b,S.spot(s,max(-1.6,min(2.2,u)),v*.7))
        G.say('The crane lifts the '..b.name:lower()..' on board.','ffda48') G.sound('ship_plank',s)
      end
    end
  end
end
local ids=0
function S.new(kind,x,y,o)
  o=o or {}
  local k=assert(S.kinds[kind],kind)
  local a=o.a or 0
  local s={ship=true,kind=kind,x=x,y=y,a=a,fx=cos(a),fy=sin(a),v=0,w=0,mx=0,my=0,max=o.max or k.hp,hp=o.hp or o.max or k.hp,top=o.top or k.top,guns=k.guns,skill=k.skill,
    k=o.k or k.k or 1,cloth=k.cloth,rig=1,shot='iron',foe=k.foe,guard=k.guard,crew={},deck={},holes={},load={[1]=0,[-1]=0},store={},goods={},burn=0,set=0,tick=rnd()*9,roll=0,pitch=0,heave=0}
  local nx,ny,na=S.search(s,x,y,a,o.reach or 12)
  if not nx then return nil end
  ids=ids+1
  s.id,s.x,s.y,s.a,s.fx,s.fy=ids,nx,ny,na%TAU,cos(na),sin(na)
  for i,v in pairs(o) do if i~='a' and i~='crew' and i~='reach' then s[i]=v end end
  if s.foe==false or s.mine then s.foe=nil end
  if s.mine then s.guard=nil end
  if s.beaten then yield(s) end
  s.hp,s.rig=min(s.hp,s.max),max(0,min(1,s.rig))
  s.name=s.name or names[kind] and names[kind][rnd(#names[kind])] or k.name
  s.home=s.home or {x=nx,y=ny}
  list[#list+1]=s
  if s.hp<s.max and not o.holes then local want=floor(#S.wounds*(1-s.hp/s.max)) for i=1,want do s.holes[(i*3)%7+1]=true end s.wounds=want end
  for i,id in ipairs(o.crew or {}) do S.hire(s,id,i) end
  return s
end
-- The places where the crew stands: the wheel, the bow, the cannons and the deck.
local stations={{S.HELM,0},{3.1,0},{-1.2,1.3},{1.2,-1.3},{.3,1.2},{-1.1,-.6},{-2.8,1.1},{1.6,.2},{-3.4,-1},{2.4,-.9}}
-- Add a member to the crew. id is the name of a creature, the data of a person as in places.lua, or a creature that is already in the game.
function S.hire(s,id,i)
  local q=stations[((i or #s.crew+1)-1)%#stations+1]
  local x,y=toWorld(s,q[1],q[2])
  local m=id
  if type(id)~='table' then m=G.spawn(id,x,y)
  elseif not id.def then
    local p={x=x,y=y}
    for k,v in pairs(id) do if p[k]==nil then p[k]=v end end
    m=G.person(p)
  end
  if m.ship~=s then S.aboard(s,m,S.spot(s,q[1],q[2])) end
  if m.crew then drop(m.crew.crew,m) end
  m.crew=s
  -- A sailor does not talk about the town. The field talk in the data of a person names other lines. A merchant on board still has a shop.
  local r=m.npc and m.npc.role
  if m.npc and not (X.shops[r] or r=='bank' or r=='warden') then m.talk=m.npc.talk or 'sailor' end
  if s.mine then enlist(m) elseif s.angry or s.foe and m.npc then rouse(m) end
  s.crew[#s.crew+1]=m
  return m
end
-- Lead a member with an order one step over the deck. The mind that lets the creatures roam stays still. Return true near the place.
local function tread(s,m,u,v,near,dt)
  m.wx,m.ai=nil,2
  if (m.u-u)^2+(m.v-v)^2<near*near then return true end
  local du,dv=route(m,u,v)
  local k=2.4*dt/max(.01,sqrt(du*du+dv*dv))*(s.k or 1)
  local dx,dy=(du*s.fx+dv*s.fy)*k,(du*s.fy-dv*s.fx)*k
  S.walk(m,dx,dy) G.face(m,m.x+dx,m.y+dy)
  m.moving=.12
end
-- One member of another crew steers the ship. A fight on the deck or a blow takes the helmsman away from the wheel.
-- S.dress gives the helmsman the pose at the wheel. The pack sets it.
local function relieve(s)
  local m=s.mate
  s.mate=nil
  if m and m.steers then m.steers=nil if S.dress then S.dress(m,false) end end
end
S.tread=tread
local function watch(s,dt)
  local m=s.mate
  if m and (m.dead or m.ship~=s or m.hp<s.mateHP) then s.mateT=G.time+8 relieve(s) return end
  if s.mine or s.lash or s.sunk or #s.crew==0 or G.hero.ship==s then if m then relieve(s) end return end
  if not m then
    if (s.mateT or 0)>G.time then return end
    local best=1e9
    for i=1,#s.crew do
      local q=s.crew[i]
      if q.ship==s and not (q.dead or q.cross) then local d=(q.u-S.HELM)^2+q.v^2 if d<best then best,m=d,q end end
    end
    if not m then return end
    s.mate=m
  end
  s.mateHP=m.hp
  m.target,m.think,m.wx,m.ai,m.wind=nil,.5,nil,2,nil
  if m.steers or not tread(s,m,S.HELM,0,.22,dt) then return end
  m.u,m.v,m.steers=S.HELM,0,true
  if S.dress then S.dress(m,true) end
end
-- The crew goes ashore when the plank is ready. A plank holds one after the other, and a fight on the deck comes first.
function S.land(s)
  if s.sunk or s.lash or #s.crew==0 then return false end
  s.lands=true
  return true
end
local function land(s,dt)
  local p=s.plank
  if not p or p.to or p.t<1 then return end
  local left
  for i=1,#s.crew do
    local m=s.crew[i]
    if m.ship==s and m~=s.mate then
      left=true
      if not (m.cross or m.target) and tread(s,m,p.u,p.v,.5,dt) and (p.next or 0)<=G.time then S.cross(m) end
    end
  end
  s.lands=left
end
-- Take the crew of a far ship from the map, and bring it back later.
local function rest(s,away)
  s.away=away
  for _,m in ipairs(s.deck) do
    if m.def and not m.pet and not m.escort and not m.follow then
      drop(G.mobs,m)
      if not away then m.called,m.gone=call,nil G.mobs[#G.mobs+1]=m end
    end
  end
end
-- Follow a change that did not come from S.walk, such as a spell or the start of a new life.
local function check(s)
  for i=#s.deck,1,-1 do
    local e=s.deck[i]
    if e.dead or e.body and (e.t or 1)<=0 or (e.body or e.def) and e.called~=call then S.leave(e)
    elseif not e.sx or abs(e.x-e.sx)+abs(e.y-e.sy)>1e-4 then
      -- A spell can also take the hero away from the wheel.
      if e.steers then if e==G.hero then S.unhelm(e) else relieve(s) end end
      if on(s,e.x,e.y,-.2) then local u,v=toLocal(s,e.x,e.y) if not open(u,v) then u,v=S.spot(s,u,v) end e.u,e.v=u,v
      else
        local q=S.at(e.x,e.y)
        if q and not q.sunk and not e.body then S.aboard(q,e)
        elseif World.clear(e.x,e.y,.2) then S.leave(e) end
      end
    end
  end
  for i=#s.crew,1,-1 do
    local m=s.crew[i]
    if m.dead or m.pet then
      m.crew=nil
      table.remove(s.crew,i)
      if #s.crew==0 and not s.sunk and not s.mine then
        yield(s)
        G.tell('ship_beaten',s)
        if S.near(s)>0 then G.say('The deck of the '..s.name..' is clear.','ffda48') G.sound('triumph') end
      end
    elseif m.called~=call and not m.ship then
      -- The game took a member off the map between two decks, for example when the hero went through an arch.
      m.gone,m.target=nil,nil
      G.mobs[#G.mobs+1]=m
      S.aboard(s,m,S.spot(s,0,0))
    end
  end
end
-- The ship shows a mark on its deck, so the ground under the ship does not show it.
local function bind(l)
  for i=1,#l do local z=l[i] if z.ship==nil then z.ship=S.at(z.x,z.y) or false if z.ship and z.count then z.count=0 end end end
end
-- Take new things on a deck along: a pet, a body, a mark on the planks.
local function adopt()
  local h=G.hero
  call=call+1
  h.called=call
  -- A hero who flies passes over the ship. The ship takes the hero who lands on it, and there is no room for a mount.
  if h.air then if h.ship then S.leave(h) end
  elseif not (h.ship or h.cross or h.boat or h.shade) and World.block[World.at(h.x,h.y)]>=2 then
    local s=S.at(h.x,h.y)
    if s and not s.sunk then S.aboard(s,h) S.arrive(s)
    -- A hero who comes to life on the open sea sits in the small boat.
    elseif h.y<LAND then h.boat,h.z=true,SEA G.getOff('boat') end
  end
  if #list==0 then return end
  for _,m in ipairs(G.mobs) do
    m.called=call
    if not m.ship and not m.cross and not m.dead and not m.air and not m.def.swim and (m.def.fly or 0)==0 then
      local s=S.at(m.x,m.y)
      if s and not s.sunk and World.block[World.at(m.x,m.y)]>=2 then S.aboard(s,m) end
    end
  end
  for _,b in ipairs(G.bodies) do
    b.called=call
    if not b.ship and not b.afloat then
      local s=S.at(b.x,b.y)
      if s and World.block[World.at(b.x,b.y)]>=2 then b.ship=s b.u,b.v=toLocal(s,b.x,b.y) b.sx,b.sy=b.x,b.y s.deck[#s.deck+1]=b end
    end
  end
  bind(G.zones)
  if G.traces then bind(G.traces) end
end
-- The sea lifts and rolls the hull. A storm makes it worse.
local function rock(s,dt)
  local w=G.weather or {}
  local storm=max(0,(w.wind or .3)-.45)*.75+((w.show=='rain' and w.power or 0)>1 and .25 or 0)
  storm=min(1.35,storm)
  if (G.hush or 0)>G.time then storm=0 end
  s.tick=s.tick+dt*(.75+.4*storm)
  local t=s.tick
  local calm=(G.hush or 0)>G.time and .04 or .25+.12*min(1,abs(s.v)/3)
  local k=calm+storm*1.9
  s.kick=(s.kick or 0)*(1-min(1,2.2*dt))
  -- The hull leans to the outside of a turn, and the wind pushes on the sails.
  local lean=-s.w*.045*abs(s.v)/4-(WX*s.fy-WY*s.fx)*.02*(s.set or 0)*min(1.6,w.wind or .3)
  s.lean=(s.lean or 0)+(lean-(s.lean or 0))*min(1,1.6*dt)
  s.roll=s.lean+s.kick+k*.022*(sin(t*1.7)+.5*sin(t*2.9+1.3))
  s.pitch=k*.011*(sin(t*1.25+.6)+.4*sin(t*2.3))-max(-.02,min(.02,(s.v-(s.lastV or s.v))/max(dt,.001)*.008))
  s.lastV=s.v
  s.heave=k*1.1*sin(t*1.35+2)
  if s.sunk then
    -- The hull takes water, leans to one side, lowers one end and goes down faster and faster.
    local a,b=min(1,s.sunk/2.4),max(0,min(1,(s.sunk-.9)/5))
    a=a*a*(3-2*a)
    s.roll,s.pitch=s.roll*(1-.6*a)+s.list*.085*a,s.pitch*(1-.6*a)+s.nose*.13*b
    s.heave=s.heave-5*a-150*(s.sunk/S.SINK)^2.2
  end
end
function S.update(dt)
  local h=G.hero
  if h.ship then
    if h.boat then
      -- The hero took a boat beside the hull.
      local s=h.ship
      S.leave(h)
      h.boat=true
      for i=#s.deck,1,-1 do local m=s.deck[i] if m.def and (S.companion(m) or m.pet) then S.stow(m) end end
    elseif h.shade then S.leave(h) h.cross=nil end
  elseif h.shade then h.cross=nil end
  -- A new thing joins the deck before the ship moves, so it keeps its place on the planks.
  adopt()
  for i=#list,1,-1 do
    local s=list[i]
    local far=(s.x-h.x)^2+(s.y-h.y)^2
    if not s.away and far>1296 and h.ship~=s then rest(s,true) elseif s.away and far<1024 then rest(s,false) end
    if not s.away then
      check(s)
      if #s.deck>1 then shuffle(s,dt) end
      s.load[1],s.load[-1]=max(0,s.load[1]-dt),max(0,s.load[-1]-dt)
      s.flash=max(0,(s.flash or 0)-dt)
      if s.burn>0 and not s.sunk then
        local wet=G.weather and G.weather.show=='rain' and .06 or 0
        s.burn=max(0,s.burn-(.035+wet)*dt)
        s.hp=max(0,s.hp-s.burn*3.4*dt)
        if s.hp<=0 then S.sink(s,s.hitBy) end
      end
      if s.mate or #s.crew>0 then watch(s,dt) end
      if s.lands then land(s,dt) end
      if s.sunk then S.sail(s,dt,0,0) sinking(s,dt)
      else
        local wx,wy,top=0,0
        if s.pilot==h and h.ship==s then
          wx,wy=s.wx or 0,s.wy or 0
          if s.lash and (wx~=0 or wy~=0) and s.plank then s.tug=(s.tug or 0)+dt if s.tug>(#s.lash.crew>0 and 1.4 or .5) then s.tug=nil S.part(s) end else s.tug=nil end
          s.wx,s.wy=0,0
        elseif not s.mine and not s.moored and (#s.crew>0 or s.plan) then
          wx,wy,top=helm(s,dt)
          if s.mind and not s.beaten then wx,wy,top=s.mind(s,dt,wx,wy,top) end
        end
        if s.moored then mooring(s,dt,wx~=0 or wy~=0)
        else
          S.sail(s,dt,wx,wy,top)
          -- At the wheel near a shore, the crew looks for a berth.
          if s.pilot==h and abs(s.v)<3 and not s.lash and not s.plank then seek(s,8) else s.berth=nil end
        end
        hold(s,dt)
        -- A ship that rests beside dry ground puts out a plank.
        local p=s.plank
        if p then
          p.t=min(1,p.t+dt*2.4)
          if not p.to and (abs(s.v)>.25 or s.want) and not (h.cross and (h.cross.ship==s or h.cross.from==s)) then s.plank=nil G.sound('ship_plank',s) end
        elseif not s.lash and not s.moored and abs(s.v)<.08 and abs(s.w)<.05 and not s.want and not s.skew and (s.mine or s.beaten or s.docked or h.ship==s) then
          s.shoreT=(s.shoreT or 0)-dt
          if s.shoreT<=0 then s.shoreT=.5 local x,y,u,v=S.landing(s) if x then lay(s,x,y,u,v) end end
        end
        if s.fetch and h.ship==s then s.fetch=s.fetch-dt if s.fetch<=0 or abs(s.v)>.4 then s.fetch=nil S.fetch(s) end end
      end
      salvos(s,dt)
      if s.burn>0 then blaze(s,dt) end
      if s.v>2.2 and S.near(s)>.1 then spray(s,dt) end
      if h.ship==s and not s.sunk then noises(s,dt) if s.mine then haul(s) end end
      -- Some time after the last hit, the crew sews the sails. A crew of the hero finishes the work, and another one makes the ship sail again.
      if s.rig<1 and not s.sunk and not s.lash and not s.beaten and (s.hitT or -99)<G.time-(s.mine and 12 or 20) then s.rig=min(s.mine and 1 or max(s.rig,.55),s.rig+(s.mine and .022 or .008)*dt) end
      -- The sails open when somebody steers.
      local set=s.sunk and .35 or s.want and s.v>-.1 and 1 or 0
      s.set=s.set+max(-.55*dt,min(.7*dt,set-s.set))
      rock(s,dt)
    end
  end
  if #list>0 then S.awake=G.time+3 end
  companions()
  -- The smoke, the balls and the splashes stay for a moment after the last ship.
  if G.time>=S.awake then return end
  balls(dt)
  for _,q in ipairs(S.smoke) do if q.t<2 then q.t=q.t+dt if q.t>0 then local k=1-min(1,dt*2.6) q.dx,q.dy=q.dx*k,q.dy*k q.x,q.y,q.z=q.x+(q.dx+WX*.5)*dt,q.y+(q.dy+WY*.5)*dt,q.z+(q.dark and 24 or 7)*dt end end end
  for _,q in ipairs(S.splash) do if q.t<1.2 then q.t=q.t+dt end end
  crossings(dt)
  if h.boat then S.ward(h) end
  if #list>0 then
    for _,m in ipairs(G.mobs) do if m.boat and not m.ship then S.ward(m) end end
    for _,b in ipairs(G.boats) do S.ward(b) end
  end
end
-- The hero leaves for a far place, for example through an arch. The ships and their crews stay, and the companions come along.
function S.depart()
  local h=G.hero
  local s=h.ship or h.cross and (h.cross.from or h.cross.ship)
  if s and s.mine and not s.sunk then s.back=true end
  h.cross=nil
  if h.ship then S.leave(h) end
  for _,m in ipairs(G.mobs) do m.cross=nil if m.ship and (m.pet or m.escort) then S.leave(m) end end
  for i=1,#list do
    local q=list[i]
    q.away,q.fetch=true,nil
    if q.lash then S.part(q) end
    q.moored,q.berth,q.seek,q.volley=nil,nil,nil,nil
    for k=#q.deck,1,-1 do local e=q.deck[k] if e.body and not e.hero then e.ship=nil table.remove(q.deck,k) end end
  end
  for i=#S.balls,1,-1 do S.balls[i]=nil end
end
-- Bring the hero to the deck of a ship that can be far away.
function S.embark(s)
  local h=G.hero
  G.getOff('boat')
  G.travel(s.x,s.y)
  S.aboard(s,h,S.spot(s,-1.4,.6))
  rest(s,false)
  S.fetch(s)
  s.back=nil
  G.jump=true
end
-- Take a ship and its crew out of the realm. Nothing sinks, and nobody dies.
function S.remove(s)
  if s.lash then S.part(s) end
  if G.hero.ship==s then S.toBoat(s) end
  for i=#s.deck,1,-1 do
    local e=s.deck[i]
    if e.def and (companion(e) or e.pet) then S.stow(e) else S.leave(e) if e.def then lose(e) drop(G.mobs,e) end end
  end
  for i=#s.crew,1,-1 do local m=s.crew[i] m.crew,s.crew[i]=nil,nil if not m.dead then S.leave(m) lose(m) drop(G.mobs,m) end end
  s.gone=true
  drop(list,s)
end
-- The ship of the hero that is closest.
function S.mine(any)
  local h=G.hero
  local best,t=1e9
  for i=1,#list do local s=list[i] if s.mine and not s.sunk and (any or h.ship~=s) then local d=(s.x-h.x)^2+(s.y-h.y)^2 if d<best then best,t=d,s end end end
  return t
end
-- Bring the ship of the hero to the shore near a place. The hull lies along the shore.
function S.call(x,y)
  local s=S.mine()
  if not s then return end
  if s.lash then S.part(s) end
  local best,bx,by,ba,bp=1e9
  local ox,oy,oa,ofx,ofy=s.x,s.y,s.a,s.fx,s.fy
  for r=2,14 do
    for k=0,23 do
      local b=k*TAU/24
      local nx,ny=x+cos(b)*r,y+sin(b)*r
      if sea(nx,ny) then for t=0,7 do
        local a=t*pi/4
        local fx,fy=cos(a),sin(a)
        if S.room(s,nx,ny,fx,fy) then
          s.x,s.y,s.a,s.fx,s.fy=nx,ny,a,fx,fy
          local lx,ly=S.landing(s)
          if lx then local d=(lx-x)^2+(ly-y)^2 if d<best then best,bx,by,ba=d,nx,ny,a end end
        end
      end end
    end
    if bx then break end
  end
  s.x,s.y,s.a,s.fx,s.fy=ox,oy,oa,ofx,ofy
  if not bx then return end
  s.v,s.w,s.plank,s.shoreT,s.moored,s.berth,s.seek=0,0,nil,0,nil,nil,nil
  set(s,bx,by,ba,.03)
  s.home={x=bx,y=by}
  if s.away then rest(s,false) end
  return s
end

-- Saves and travel -----------------------------------------------------------------------------------
-- The crew goes into a save as names of creatures and as the data of its people. A ship that loads calls them again.
local function muster(s)
  local l={}
  for _,m in ipairs(s.crew) do
    local p=m.npc or m.person
    if p then
      local q={}
      for k,v in pairs(p) do if type(v)~='table' and k~='town' and k~='roam' then q[k]=v end end
      l[#l+1]=q
    elseif m.mob then l[#l+1]=m.mob end
  end
  return l
end
S.keeps={}
function S.save(out,h)
  local l={}
  for i=1,#list do
    local s=list[i]
    if (s.mine or s.keep) and not s.sunk then
      local q={kind=s.kind,style=s.style,x=s.x,y=s.y,a=s.a,hp=max(1,floor(s.hp)),max=s.max,sail=s.sail,name=s.name,store=s.store,goods=s.goods,crew=muster(s),mine=s.mine,beaten=s.beaten}
      -- The damage: the sails, the holes as one number with a bit for each, the deck and the fire. k is the size of a hull that differs from its kind.
      local holes=0
      for i=1,#S.wounds do if s.holes[i] then holes=holes+2^(i-1) end end
      q.rig,q.holes,q.scars,q.burn=floor(s.rig*100+.5)/100,holes,s.scars,s.burn>0 and floor(s.burn*100)/100 or nil
      if s.k~=(S.kinds[s.kind].k or 1) then q.k=s.k end
      if s.shot~='iron' then q.shot=s.shot end
      for _,f in ipairs(S.keeps) do f.save(s,q) end
      if s.keep then q.keep,q.foe,q.guard,q.angry,q.plan,q.home=true,s.foe,s.guard,s.angry,s.plan,s.home end
      if h.ship==s then q.hero={h.u,h.v,h.steers and 1 or 0} end
      if s.back then q.back=1 end
      l[#l+1]=q
    end
  end
  -- A hero who sinks at this moment starts in the small boat.
  if h.ship and h.ship.sunk or h.cross then out.hero.boat=World.block[World.at(h.x,h.y)]>=2 or nil end
  out.ships=l
end
function S.clear()
  S.awake,S.waiting=0,{}
  for i=#list,1,-1 do list[i]=nil end
  for i=#S.balls,1,-1 do S.balls[i]=nil end
  for _,q in ipairs(S.smoke) do q.t=9 end
  for _,q in ipairs(S.splash) do q.t=9 end
end
-- A save can come from another version, from a game with other packs, or from a damaged file. So each value gets a test.
local function number(v,low,high,other) if type(v)=='number' and v>=low and v<=high then return v end return other end
local function text(v) return type(v)=='string' and v~='' and v:sub(1,24) or nil end
local function items(l)
  local out={}
  for _,it in ipairs(type(l)=='table' and l or {}) do
    if type(it)=='table' and X.items[it.id] then
      it.n,it.q,it.wear=floor(number(it.n,1,1e6,1)),number(it.q,0,2),number(it.wear,0,100)
      if it.q then it.q=floor(it.q) end
      if it.mat and not X.metal[it.mat] then it.mat=nil end
      if type(it.marks)~='table' then it.marks=nil
      else
        for k,v in pairs(it.marks) do if not (X.mark[k] and number(v,0,1000)) then it.marks[k]=nil end end
        if not next(it.marks) then it.marks=nil end
      end
      local p=it.place
      if p and not (type(p)=='table' and p.name and number(p.x,1,W-2) and number(p.y,1,D.H-2)) then it.place=nil end
      out[#out+1]=it
    end
  end
  return out
end
local plans={follow=true,circle=true,board=true,flee=true,patrol=true,hold=true}
function S.restore(h,s)
  S.clear()
  for _,q in ipairs(type(s.ships)=='table' and s.ships or {}) do
    if type(q)=='table' then
      -- A look of a missing pack becomes the ship of the hero. A wrong place becomes the place of the hero.
      local kind=S.kinds[q.kind] and q.kind or 'own'
      local x,y=number(q.x,1,W-2),number(q.y,1,LAND-2)
      if not (x and y) then x,y=h.x,min(h.y,LAND-2) end
      local most=number(q.max,1,1e5,S.kinds[kind].hp)
      local home=q.keep and type(q.home)=='table' and number(q.home.x,1,W-2) and number(q.home.y,1,LAND-2) and {x=q.home.x,y=q.home.y,r=number(q.home.r,4,60)} or nil
      -- New land can cover the old place, and a town can be the place of the hero. So the search takes the closest open sea, also when it is far.
      local mask=number(q.holes,0,2^#S.wounds-1)
      local holes,wounds
      if mask then holes,wounds={},0 mask=floor(mask) for i=1,#S.wounds do if floor(mask/2^(i-1))%2==1 then holes[i]=true wounds=wounds+1 end end end
      local t=S.new(kind,x,y,{a=number(q.a,-7,7,0),max=most,rig=number(q.rig,0,1,1),holes=holes,wounds=wounds,scars=number(q.scars,1,#S.scars) and floor(q.scars) or nil,burn=number(q.burn,0,1,0),k=number(q.k,.6,1.3),shot=S.shots[q.shot] and q.shot or 'iron',hp=number(q.hp,1,most,q.hp==0 and 1 or most),sail=number(q.sail,1,S.SAILS or 1),name=text(q.name),style=text(q.style),
        store=items(q.store),goods=items(q.goods),mine=q.mine and true or nil,beaten=q.beaten and true or nil,back=q.back and true or nil,
        keep=q.keep and true or nil,foe=q.keep and q.foe and true or false,guard=q.keep and q.guard and true or nil,angry=q.keep and q.angry and true or nil,plan=q.keep and plans[q.plan] and q.plan or nil,home=home,reach=400})
      if t then
        for _,f in ipairs(S.keeps) do f.load(t,q) end
        local cast=require 'cast'
        for _,p in ipairs(type(q.crew)=='table' and #q.crew<=24 and q.crew or {}) do
          if type(p)=='string' and X.creatures[p] then S.hire(t,p)
          elseif type(p)=='table' and cast[p.look] then p.x,p.y,p.name=t.x,t.y,text(p.name) or 'Sailor' S.hire(t,G.person(p)) end
        end
        -- When the pack of a crew is missing, the hero can take the ship.
        if not t.mine and #t.crew==0 and type(q.crew)=='table' and #q.crew>0 then yield(t) end
        local at=q.hero
        if type(at)=='table' then
          local u,v=number(at[1],-5,5),number(at[2],-3,3)
          if u and v and open(u,v) then S.aboard(t,h,u,v) else S.aboard(t,h,S.spot(t,-1.4,.6)) end
          if at[3]==1 then S.helm(h) end
          S.fetch(t,true)
        end
      end
    end
  end
  -- A hero without a ship never stands on the sea.
  if not h.ship and not h.boat and h.y<LAND and World.block[World.at(h.x,h.y)]>=2 and not World.clear(h.x,h.y,.26) then h.boat=true h.z=SEA end
end
-- Give the wheel to the hero.
function S.helm(h)
  local s=h.ship
  if not s or s.sunk then return false end
  h.u,h.v=S.HELM,0
  h.x,h.y=toWorld(s,h.u,h.v) h.sx,h.sy=h.x,h.y
  h.steers,s.pilot,h.fx,h.fy=true,h,s.fx,s.fy
  h.gather,h.fishing,h.sneak,h.rollX,h.rollT=nil,nil,nil,nil,nil
  s.wx,s.wy=0,0
  return true
end
function S.unhelm(h) local s=h.ship h.steers=nil if s then s.pilot=nil s.wx,s.wy=0,0 end end
-- The number of tiles between the hero and the hull of a ship.
function S.reach(s,x,y)
  local u,v=toLocal(s,x,y)
  local a=max(-4.5,min(4.5,u))
  local b=max(-beam(a),min(beam(a),v))
  return sqrt((u-a)^2+(v-b)^2)*(s.k or 1),a,b
end
function S.bind(game,k)
  G,kit=game,k
end
return S

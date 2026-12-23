-- Blows that show themselves first: the marks on the ground, and the deeds of the creatures. This module draws nothing.
local ffi=require 'ffi'
local D,World,Marks,Synth=require 'defs',require 'world',require 'marks',require 'synth'
local floor,ceil,min,max,abs,sqrt,sin,cos,exp,atan2,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.exp,math.atan2,math.pi
local rnd=math.random
return function(G,kit)
local hostile,threat,dist,face,speak,bolt,walk=kit.hostile,kit.threat,kit.dist,kit.face,kit.speak,kit.bolt,kit.walk
local wall=ffi.new('uint8_t[?]',D.MOST)        -- 1 for each thing that stops a charge with a blow of its own.
for i,t in ipairs(D.things) do wall[i]=t.solid and 1 or 0 end
-- How the particles of a mark fly: a spark in the air, a light over the ground, the dust of a runner, and the two parts of a blow.
local spark,mote,dust={up=8,life=.4,fall=30},{up=26,life=.7,fall=-18},{up=26,life=.45}
local soil,flare,glow={up=46,life=.55},{up=74},{up=50,life=.6}

-- A push --------------------------------------------------------------------------
-- A push moves a body in a short time. The body stops at walls, water and lava, because it moves with the rules of a walk.
-- Nothing pushes a hero in the air.
local flung={}
function G.shove(e,dx,dy,far)
  local l=sqrt(dx*dx+dy*dy)
  local size=e.def and e.def.size or 2
  if size>2 then far=size>3 and 0 or far*.5 end
  if l<1e-6 or far<=0 or e.wings then return end
  if not e.shove then flung[#flung+1]=e end
  e.shove,e.shoveX,e.shoveY=far,dx/l,dy/l
end
-- The last clear place on the line of a leap.
local function stopAt(m,x,y)
  local dx,dy=x-m.x,y-m.y
  local n=math.ceil(sqrt(dx*dx+dy*dy)*8)
  for k=1,n do if not World.clear(m.x+dx*k/n,m.y+dy*k/n,m.r,m.boat) then return m.x+dx*(k-1)/n,m.y+dy*(k-1)/n end end
  return x,y
end
local function stepShoves(dt)
  for i=#flung,1,-1 do
    local e=flung[i]
    local r,boat=e.r or .26,e.boat and true or nil
    local far=e.shove or 0
    local left=min(far,far*(1-exp(-dt*13))+dt*.6)
    e.shove=far-left
    if e.dead or not World.clear(e.x,e.y,r,boat) then e.shove=0 left=0 end
    -- A short step cannot pass through a wall.
    while left>0 do
      local k=min(.2,left)
      left=left-k
      local x,y=e.x,e.y
      World.move(e,e.shoveX*k,e.shoveY*k,r,boat)
      if abs(e.x-x)+abs(e.y-y)<k*.3 then e.shove=0 break end
    end
    e.z=World.z(e.x,e.y)
    if e.shove<=.02 then e.shove=nil table.remove(flung,i) end
  end
end

-- The direction of a mark that is not in front.
local function toward(s,turn)
  if not turn then return s.fx,s.fy end
  local a,b=cos(turn),sin(turn)
  return s.fx*a-s.fy*b,s.fy*a+s.fx*b
end
-- Marks ---------------------------------------------------------------------------
G.inMark=Marks.inside
local dusty={196,176,146}
-- Put a mark on the ground. It hurts at the end of its time.
-- form is circle, ring, cone or line. o holds r, r0, half, dx and dy, and time, dmg, source, kind and hit.
-- follow moves and turns the mark with its source for the first half of the time. ahead is its distance from the source, in tiles.
-- track is a body that the mark follows in the same way. fn(mark) runs at the end. shape replaces the shape that rises at the blow.
function G.mark(form,x,y,o)
  local s,h=o.source,G.hero
  -- A calm fighter of a clan strikes at another clan, so its mark is no danger for the hero.
  local calm=s and s.clan and s.side=='calm' and s.angry~=h
  local mine=s and (calm or (s==h or s.side=='ally' or s.pet) and not s.angry) and true or false
  local q=Marks.new(form,x,y,o,mine)
  -- A mark in the sky reaches what flies above this place. No wall stops it. more/wings/show.lua draws it on top of the land.
  if o.sky then q.sky,q.walled=true,false end
  G.zones[#G.zones+1]=q
  if not mine and not o.sky and not h.wings and not h.warned and (x-h.x)^2+(y-h.y)^2<120 then
    h.warned=true
    G.say('A mark on the ground shows where a blow lands. Leave it, or roll.','ffda48')
  end
  return q
end
function kit.zone(x,y,r,time,dmg,source,kind,o) return G.mark('circle',x,y,{r=r,time=time,dmg=dmg,source=source,kind=kind,hit=o}) end
-- Take a mark away before its blow. A rock that is in the air still lands, and a line that a creature has run along leaves its trace.
function G.unmark(q) if q.age<0 and not q.from and not q.spent then q.out=true end end
-- What holds the feet of a body, by the kind of the mark. main.lua shows it. The other kinds show briars.
local binds={thorns=1,silk=2,water=3,frost=4}
local function victim(q,e)
  local s=q.source
  -- No blow reaches a wyrm below the ground. A blow on the ground does not reach a body in the air, and no mark on the ground
  -- reaches the hero in the air. A mark with the field sky reaches only what flies.
  if e.dead or e.under or q.kind=='slam' and not q.sky and G.aloft(e) then return false end
  if q.sky then if not G.aloft(e) then return false end elseif e==G.hero and e.wings and G.aloft(e) then return false end
  if not s then return true end
  if s==G.hero then return e~=s and not e.pet and not e.npc and e.side~='ally' and (threat(e) or e==G.target) end
  -- The dead have no enemies, but a rock that is in the air still knows them.
  local dead=s.dead
  s.dead=nil
  local foe=hostile(s,e)
  s.dead=dead
  return foe
end
-- Return the place where a mark meets a body, and nil outside. A wyrm takes the blow with its weak link, or with the link closest to the middle.
-- from and to limit the place along a line.
local function meets(q,e,pad,from,to)
  local l=e.links
  local best,x,y,link=1e9
  for i=0,l and 16 or 0 do
    local a,b,r=e.x,e.y,pad
    if l then a,b,r=l[i*3],l[i*3+1],G.wyrm.girth(e,i) end
    if not (l and l[i*3+2]<=-2) and Marks.inside(q,a,b,r) then
      local p,d=(a-q.x)*q.dx+(b-q.y)*q.dy,l and i==e.wyrm.body.soft and -1 or (a-q.x)^2+(b-q.y)^2
      if d<best and not (from and (p<from or p>to)) then best,x,y,link=d,a,b,l and i or nil end
    end
  end
  return x,y,link
end
-- Hurt one body with a mark, then do what the kind of the mark does. dx,dy is the direction of a push, and link is the link of a wyrm.
local function strike(q,e,dx,dy,link)
  local h=G.hero
  local o={link=link}
  for k,v in pairs(q.hit) do o[k]=v end
  -- Armour can hold back a breath. q.breath is the place of the mouth.
  if q.breath then o.breath=true end
  -- A bite poisons with a chance. The poison of a mark always works, because the body can leave the mark.
  local venom=o.poison
  o.poison,o.sky=nil,q.sky
  local done=q.dmg>0 and G.hurt(e,q.dmg,q.source,o) or 0
  -- A roll or a shade escapes the whole blow.
  if done<=0 and (q.dmg>0 or e==h and (h.shade or (h.roll or 0)>0)) then return false end
  local s=q.source
  if o.leech and s and s~=h and not s.dead then s.hp=min(s.max,s.hp+done*o.leech) G.burst(s.x,s.y,s.z+14,6,255,80,90,1.4) end
  if e.dead or e.hp<=0 or e.yield then return true end
  local l=sqrt(dx*dx+dy*dy)
  if l<.05 then
    if s and s~=e and (e.x-s.x)^2+(e.y-s.y)^2>.01 then dx,dy=e.x-s.x,e.y-s.y else dx,dy=q.dx,q.dy end
    l=max(.01,sqrt(dx*dx+dy*dy))
  end
  -- Nothing holds or pushes a flyer. The blow only throws the steed about.
  if e==h and h.wings then o.throw,o.push,o.pull,o.root=nil,nil,nil,nil G.jolt(h) end
  if o.throw and e==h and h.mount then
    if G.throwRider then G.throwRider(dx/l,dy/l) else G.ride() G.shove(e,dx,dy,1.5) G.say('The blow throws you from the saddle.','ff6a7a') end
  elseif (o.push or 0)>0 then G.shove(e,dx,dy,o.push) end
  if (o.pull or 0)>0 and s then
    local a,b=s.x-e.x,s.y-e.y
    G.shove(e,a,b,min(o.pull,sqrt(a*a+b*b)-1))
    e.pullT,e.pullBy=.55,s
  end
  if o.slow then e.slow=max(e.slow or 0,o.slow) end
  if venom then
    if e==h and not h.poison then G.say('Poison burns in your blood.','9ae05a') end
    e.poison,e.poisonT=max(e.poison or 0,venom),9
  end
  if o.root then
    -- Two marks can hold the hero at the same time, and the word shows once.
    local free=(e.root or 0)<=0
    e.root,e.bind=max(e.root or 0,o.root),binds[q.kind] or 1
    if e==h and free then G.float(e,h.boat and 'Held' or h.mount and G.gallop and 'Held. Gallop!' or 'Held. Roll!','9ae05a') end
  end
  if o.stun and (e==h or (e.def.size or 2)<4) then
    e.stun=max(e.stun or 0,e==h and min(.8,o.stun) or o.stun)
    G.word(e,'Stun','65faff')
  end
  return true
end
-- Tell if a shape at x,y stands in front of a body on the screen.
local function covers(e,x,y)
  local a,b=G.touch(e,x,y)
  a,b=x-a,y-b
  return a+b>0 and a+b<3 and abs(a-b)<1.2
end
-- Choose the places of the shapes that a blow shows. main.lua draws them. Stones, briars and flames need firm ground.
local afloat={splash=true,ice=true,flash=true,beam=true,shade=true}
local function rise(q)
  local s,h=q.source,G.hero
  local dart,wet=q.shape=='dart',afloat[q.shape or q.look.shape]
  local area=Marks.area(q)
  local n=(q.spent or q.shape==false) and 0 or min(16,ceil(area*(dart and 1.4 or q.look.many)))
  q.shapes={}
  for i=1,n do
    local x,y=Marks.point(q,i,n)
    if (World.free(x,y) or wet and World.free(x,y,true)) and Marks.inside(q,x,y) then
      -- A low shape in front of the hero or of the creature leaves both visible.
      local size=(.75+rnd()*.35)*((covers(h,x,y) or s and covers(s,x,y)) and .55 or 1)
      q.shapes[#q.shapes+1]={x=x,y=y,z=World.z(x,y),v=i,late=(dart and rnd()*.09 or Marks.part(q,x,y)*.13+rnd()*.03),size=size}
    end
  end
end
-- The end of a mark: the ground breaks open, and each hostile body in it gets the blow.
local function land(q)
  local k,h=q.look,G.hero
  -- The trace of a charge is there already.
  q.age=q.spent and Marks.FLASH or 0
  -- A blow in the sky leaves nothing on the ground.
  if not q.sky then G.traces[#G.traces+1]=q end
  local far=sqrt((q.x-h.x)^2+(q.y-h.y)^2)
  if far<22 then
    local r,g,b=k.hot[1],k.hot[2],k.hot[3]
    if not q.shapes then rise(q) end
    local points=min(9,2+floor(Marks.area(q)*.7))
    for i=1,points do
      local x,y=Marks.point(q,i,points)
      local z=World.z(x,y)+3+(q.sky and 96 or 0)
      if q.kind=='slam' then G.burst(x,y,z,3,206,186,156,1.6,soil) else G.burst(x,y,z,3,r,g,b,1.4,flare) end
      G.burst(x,y,z,1,k.color[1],k.color[2],k.color[3],1.8,glow)
    end
    G.shake=min(1,G.shake+(k.shake+(q.heavy and .16 or 0))*(q.sky and .4 or 1)*max(0,1-far/13))
    if q.kind=='storm' and far<9 then G.flash=max(G.flash,.1) end
  end
  -- A kind can have a sound of its own, such as mark_fire.
  local own='mark_'..q.kind
  -- A spear that passes in the air only cuts the air.
  G.sound(q.sky and q.kind=='slam' and 'heavy' or Synth.specs[own] and own or k.sound,q)
  if not q.spent then
    if victim(q,h) and Marks.inside(q,h.x,h.y) then strike(q,h,h.x-q.x,h.y-q.y) end
    for i=#G.mobs,1,-1 do
      local e=G.mobs[i]
      if e and victim(q,e) then
        local x,y,link=meets(q,e,e.def.body or (e.def.size or 2)>3 and .4 or 0)
        if x then strike(q,e,x-q.x,y-q.y,link) end
      end
    end
  end
  if q.kind=='fire' then G.tell('fire',q.x,q.y,q.r,q.source,q) end
  if q.fn then q.fn(q) end
  G.tell('blow',q)
end
function G.updateMarks(dt)
  local zones,traces,h=G.zones,G.traces,G.hero
  for i=#traces,1,-1 do
    local q=traces[i]
    q.age=q.age+dt
    if not q.settled and q.age>=Marks.FLASH then Marks.settle(q) end
    if q.age>=q.life then table.remove(traces,i) end
  end
  for i=#zones,1,-1 do
    local q=zones[i]
    -- The code of a mark can start a journey, and a journey takes all marks away.
    if not q or zones~=G.zones then break end
    local s=q.source
    if q.out or s and s.dead and s~=h and not q.from then
      q.strength=q.strength-dt*6
      if q.strength<=0 then table.remove(zones,i) end
    else
      if q.t>q.time/2 then
        if q.follow and s then
          local dx,dy=toward(s,q.turn)
          local x,y=s.x+dx*q.ahead,s.y+dy*q.ahead
          if x~=q.x or y~=q.y or abs(q.dx-dx)+abs(q.dy-dy)>1e-6 then q.x,q.y=x,y Marks.aim(q,dx,dy) Marks.cover(q) end
        elseif q.track and not q.track.dead then
          local k=1-exp(-dt*9)
          local x,y=q.x+(q.track.x-q.x)*k,q.y+(q.track.y-q.y)*k
          -- A mark cannot follow its target behind a wall, or the creature would leap through the wall. A ghost can do that.
          if World.free(x,y) and (not s or s.def and s.def.ghost or World.sight(s.x,s.y,x,y)) then q.x,q.y=x,y Marks.cover(q) end
        end
      end
      -- The mark that holds the hero is the brightest one.
      local full=(q.mine or Marks.inside(q,h.x,h.y)) and 1 or .84
      q.strength=q.strength<full and min(full,q.strength+dt*8) or max(full,q.strength-dt*2)
      q.t=q.t-dt
      if q.cast and not q.from and q.t<=q.time*(1-Marks.LEAVE) then
        -- The rock leaves the hand now.
        local big=s and s.def and (s.def.size or 2)>2
        q.from={x=s and s.x or q.x,y=s and s.y or q.y,high=(big and 40 or 22)+(s and s.air or 0),t=q.time*(1-Marks.LEAVE)}
        G.sound(q.cast=='arrows' and 'shoot' or q.cast=='rock' and 'swing' or 'bolt',s or q)
      elseif q.from and q.cast~='arrows' and rnd()<dt*(q.kind=='slam' and 14 or 45) then
        local x,y,high=Marks.flight(q)
        local c=q.kind=='slam' and dusty or q.look.hot
        G.burst(x,y,World.z(x,y)+high,1,c[1],c[2],c[3],.5,spark)
      end
      -- Arrows fall in the last moment before the blow.
      if q.shape=='dart' and q.t<.2 and not q.shapes then rise(q) end
      -- Small lights rise from the ground that is already full.
      q.mote=(q.mote or 0)-dt
      if q.mote<=0 and q.t>0 then
        q.mote=.07
        local n=floor(rnd()*97)+1
        local x,y=Marks.point(q,n,97)
        if n/97<1.05-q.t/q.time and (x-h.x)^2+(y-h.y)^2<200 then
          local c=q.look.hot
          G.burst(x,y,World.z(x,y)+1,1,c[1],c[2],c[3],.15,mote)
        end
      end
      if q.t<=0 and not q.held then table.remove(zones,i) land(q)
        -- The runner of this line is gone.
      elseif q.held and q.t<-4 then q.out=true end
    end
  end
  stepShoves(dt)
end

-- Friends -----------------------------------------------------------------------------
-- A pet or a guard that stands in a mark of a foe leaves it, with a chance of 70 percent. It then waits outside until the blow.
local HEED=.7
-- The box around all marks of the foes. Most friends stand outside it, so they do not look at each mark.
-- A ship moves the marks on its deck without Marks.cover, so each frame makes the box again.
local seen,since,number,left,right,top,low=-1,-1,0,0,0,0,0
local function box(zones)
  seen,since,number,left,right,top,low=Marks.version,G.time,#zones,1e9,-1e9,1e9,-1e9
  for i=1,number do
    local q=zones[i]
    if not q.mine and q.source then
      local r=q.r+1
      left,right,top,low=min(left,q.x-r),max(right,q.x+r),min(top,q.y-r),max(low,q.y+r)
    end
  end
end
function G.heed(m,dt)
  local zones,x,y=G.zones,m.x,m.y
  if since~=G.time or seen~=Marks.version or number~=#zones then box(zones) end
  if x<left or x>right or y<top or y>low then return false end
  for i=1,#zones do
    local q=zones[i]
    if not q.mine and not q.out and q.source and max(abs(x-q.x),abs(y-q.y))<=q.r+1 and hostile(q.source,m) then
      local pad=m.def.body or .15
      local d=Marks.edge(q,m.x,m.y)
      if d<pad+.5 then
        local minds=q.minds
        if not minds then minds={} q.minds=minds end
        if minds[m]==nil and d<pad then minds[m]=rnd()<HEED end
        if minds[m] then
          if d<pad+.1 then
            local x,y=Marks.out(q,m.x,m.y)
            m.wind=nil
            walk(m,x,y,max(m.def.speed,4.2),dt)
          elseif m.target then face(m,m.target.x,m.target.y) end
          return true
        end
      end
    end
  end
  return false
end

-- Deeds ---------------------------------------------------------------------------------
-- A creature has a list of deeds in its row, in the field deeds. A creature with a list of its own has it in m.deeds.
-- One table of a list is one deed. The time runs from the start to the blow, and rest is the time after the blow.
--   id, act         The name of the deed, and the movement of the figure. A body plan that does not know it shows its normal blow.
--   form, r, r0, half, kind, hit   The mark. from puts it at self, target or ahead. track lets a mark at the target follow it.
--   turn            The angle between the facing and the mark, such as math.pi for a blow behind. With n=2 the second mark is on the
--                   other side. The creature keeps its facing, and it uses the deed only when the target stands there.
--   back            The creature turns its back to the target and strikes behind it, such as the kick of a horse.
--   n, spread, step, each          More marks: around the target at the distance spread, or in a row with the distance step.
--                   each is the time between two marks.
--   time, rest, wait               wait is the time until the deed can come again.
--   near, far, below, share        When the creature can choose the deed, and how often it does.
--   phase, till     The first and the last phase in which the creature uses the deed. See phases in data.lua.
--   opens           The deed comes by itself when this phase begins. Rows with the same number come one after the other.
--   dmg             A factor for the mean damage of the creature.
--   push, throw     How far the blow pushes a body, in tiles, and if it throws a rider.
--   leap, fade      The creature jumps to the mark. leap is the height in pixels. With fade it vanishes and appears there.
--   fly, aloft, burn               The creature takes off and flies around its target for the time aloft. Then its mark appears, and the
--                   creature falls on it. fly is the height in pixels. No blade reaches it in the air, but arrows and spells do.
--                   burn is a list of fields for the marks below its way: each, r, time, dmg, kind, cast.
--   laps, wide, pace               With laps, the flight ends after this many circles, and aloft is its longest time. wide is the
--                   radius of the circle in tiles, and pace is the speed on it.
--   strafe          The mark is a line. The creature flies along it with this speed and burns it from above. Then it lands on free
--                   ground at the far part of the line. mouth is the place of its fire.
--   charge          The creature runs along its line with this speed. A wall stops and stuns it.
--   bolts           Shots at the blow: n, sprite, spread, dmg, hit.
--   call, most      The creature that comes, n of them. most is the limit for one fight. away is the distance that they come from.
--   raise, mend     Raise a body as this creature, or heal a wounded friend.
--   cut             The look of a wide swing in a cone: 1 is blunt, 2 leaves the cut of a blade and 3 the marks of claws.
--                   It goes from the right hand to the left hand. With a negative number it goes the other way.
--   cast            What flies from the creature to its mark: rock, arrows or a bolt. The blow of the movement throws it.
--   streak          What runs along a line at the blow, such as arrow.
--   mouth           The place of the mouth at the blow: tiles ahead of the creature, and pixels above the ground. A stream comes from it.
--   shape, life     Another shape at the blow, or false for none, and the time of the trace.
--   after           The movement in the rest, such as pant. It starts half a second after the blow.
--   sound, words, start(m,t,d,row), land(m,t,row)
local function sees(m,t) return World.sight(m.x,m.y,t.x,t.y) end
local function called(m) local n=0 for _,q in ipairs(G.mobs) do if q.caller==m and not q.dead then n=n+1 end end return n end
local function wounded(m,row) for _,q in ipairs(G.mobs) do if q~=m and q.side==m.side and q.clan==m.clan and not q.dead and q.hp<q.max*.6 and dist(q,m)<(row.reach or 7) then return q end end end
local function grave(m,row) for i,b in ipairs(G.bodies) do if b.look and not b.hero and not b.raised and dist(b,m)<(row.reach or 6) then return b,i end end end
-- Return how far a body can run in a direction, and whether a wall ends the way.
local function way(m,dx,dy,far)
  local r=m.r
  for k=1,ceil(far*4) do
    local l=min(far,k*.25)
    local x,y=m.x+dx*l,m.y+dy*l
    if not World.clear(x,y,r,m.boat) then
      for j=0,3 do
        local a,b=x+(j%2*2-1)*r,y+(floor(j/2)*2-1)*r
        if World.thing[World.at(a,b)]>0 and wall[World.thing[World.at(a,b)]]==1 then return max(0,l-.25),true end
      end
      return max(0,l-.25),false
    end
    if l>=far then break end
  end
  return far,false
end
local function beside(m,row,t)
  local half=row.form=='cone' and row.half or .8
  local x,y=G.touch(t,m.x,m.y)
  local a=atan2(y-m.y,x-m.x)-atan2(m.fy,m.fx)
  for i=1,row.n or 1 do
    local d=(a-(i==2 and -row.turn or row.turn)+pi)%(2*pi)-pi
    if abs(d)<half then return true end
  end
  return false
end
local function can(m,row,t,d)
  if (m.waits and m.waits[row.id] or 0)>G.time then return false end
  if d<(row.near or 0) or d>(row.far or 99) or row.below and m.hp>m.max*row.below then return false end
  if (row.phase or 0)>(m.phase or 1) or (row.till or 99)<(m.phase or 1) then return false end
  if row.call and (called(m)>=(row.crowd or 2) or (m.calls or 0)>=(row.most or 6)) then return false end
  if row.mend and not wounded(m,row) or row.raise and not grave(m,row) then return false end
  if (row.leap or row.fly) and (m.root or 0)>0 or row.turn and not beside(m,row,t) then return false end
  if row.charge then
    if (m.root or 0)>0 then return false end
    local l=max(.01,dist(m,t))
    if way(m,(t.x-m.x)/l,(t.y-m.y)/l,min(row.r,d))<min(2,d-.6) then return false end
  end
  if row.can and not row.can(m,t,d,row) then return false end
  return true
end
-- Small creatures share the ground, so a crowd does not cover it with marks.
local function crowded(m)
  if (m.def.size or 2)>2 then return false end
  local n=0
  for _,q in ipairs(G.zones) do if not q.mine and q.source and (q.source.def and q.source.def.size or 2)<3 then n=n+1 end end
  return n>=3
end
local function choose(m,t,d)
  local rows=m.deeds or m.def.deeds
  local full,seen,best,again=crowded(m),nil,nil,nil
  local sum=0
  for i=1,#rows do
    local row=rows[i]
    if can(m,row,t,d) and not (full and row.form and not m.pet) then
      if seen==nil then seen=sees(m,t) end
      if seen or row.call or row.mend or row.raise then
        -- The same deed comes twice in a row only when no other one is ready.
        if row.id==m.lastDeed then again=row
        else
          local w=row.share or 1
          sum=sum+w
          if rnd()*sum<w then best=row end
        end
      end
    end
  end
  return best or again
end
-- Put mark i of a row on the ground. Return nil when a wall or water is there.
local function placeMark(m,t,row,i,time,dmg,turned)
  local side=row.back and pi or row.turn and (i==2 and -row.turn or row.turn)
  local dx,dy=toward(m,side)
  local o={r=row.r,r0=row.r0,half=row.half,kind=row.kind,hit=row.hit,cut=row.cut,shape=row.shape,time=time,dmg=dmg,source=m,dx=dx,dy=dy}
  local from=row.from or 'self'
  local x,y=m.x,m.y
  if row.n and row.spread then
    -- The first mark is at the target. The others stand around it with gaps, so there is always a way out.
    local a,l=turned+(i-2)*2*pi/(row.n-1),i==1 and 0 or row.spread+rnd()*.7
    x,y=t.x+cos(a)*l,t.y+sin(a)*l
    if i>1 and not World.free(x,y) then return end
  elseif row.n and row.step then
    local l=(row.ahead or .8)+(i-1)*row.step
    x,y=m.x+m.fx*l,m.y+m.fy*l
    if not World.free(x,y) or not World.sight(m.x,m.y,x,y) then return end
  elseif from=='target' then x,y=t.x,t.y o.track=row.track and t or nil
  elseif from=='ahead' then o.follow,o.ahead=true,row.ahead or (m.def.body or .3)+row.r*.7 x,y=m.x+dx*o.ahead,m.y+dy*o.ahead
  elseif row.form=='cone' or row.form=='line' then o.follow=true end
  local q=G.mark(row.form,x,y,o)
  q.heavy=(row.rest or 0)>=.5
  if row.push or row.throw then q.hit.push=row.push or q.hit.push q.hit.throw=row.throw end
  q.cast=row.cast
  if row.cast=='arrows' then q.shape='dart' end
  -- A small creature cannot break the ground.
  if q.kind=='slam' and (m.def.size or 2)<3 then
    q.life=1.1
    if q.shape==nil then q.shape=false end
  end
  if row.life then q.life=row.life end
  q.streak,q.turn=row.streak,side
  q.breath=row.mouth
  return q
end
-- The time of a take-off, the radius of the circle around the target and the speed on it, in tiles. over is the mark of a body in the air.
local RISING,CIRCLE,SOAR,over=1,3.2,7,{}
-- Start a deed. d is the distance to the target.
function G.startDeed(m,row,t,d)
  local c=m.def
  if row.back then face(m,2*m.x-t.x,2*m.y-t.y) elseif not row.turn then face(m,t.x,t.y) end
  local time,rest=row.time or .8,row.rest or .3
  local deed={row=row,target=t,time=time,rest=rest,marks={},dmg=(c.lo+c.hi)/2*(row.dmg or 1)*(m.pet and G.petPower(t) or 1)}
  if row.form and not row.fly then
    local turned=rnd()*2*pi
    for i=1,row.n or 1 do
      local q=placeMark(m,t,row,i,time+(i-1)*(row.each or 0),deed.dmg,turned)
      if q then
        deed.marks[#deed.marks+1]=q
        if i==1 then deed.time=q.time time=q.time end
      elseif row.step then break end
    end
  end
  local run=0
  if row.charge then
    -- The mark stays full while the creature runs through it.
    deed.marks[1].held=true
    run=row.r/row.charge
  end
  deed.t=time
  -- The mark of a flight comes later.
  if row.fly then deed.sky,deed.side,deed.vx,deed.vy,deed.from=0,rnd(2)*2-3,0,0,over time=time+RISING+row.aloft end
  m.deed,m.lastDeed,m.wind=deed,row.id,nil
  -- The ring of a champion burns bright until the blow.
  if m.champion then m.flare=time end
  m.waits=m.waits or {}
  -- The wait changes a little, so the creatures of a pack do not all leap in the same moment.
  m.waits[row.id]=G.time+time+rest+(row.wait or 6)*(.7+rnd()*.5)
  -- The movement throws a rock, and it blows a stream, before the mark ends.
  if row.fly then G.act(m,'takeoff',RISING) else G.act(m,row.act,time+run+rest,row.cast and time*Marks.LEAVE or row.mouth and time-Marks.BREATH*.7 or time) end
  if row.words then speak(m,type(row.words)=='table' and row.words[rnd(#row.words)] or row.words) end
  if row.sound then G.sound(row.sound,m) end
  if G.voice and (row.call or row.raise) then G.voice(m,'call',1,true) end
  if row.start then row.start(m,t,d,row) end
  G.tell('deed',m,row)
  return deed
end
-- Find free ground for a landing close to a point.
local function perch(m,x,y)
  for r=0,4 do for k=0,max(0,r*8-1) do
    local a=r==0 and 0 or k/(r*8)*2*pi
    local u,v=x+cos(a)*r*.3,y+sin(a)*r*.3
    if World.clear(u,v,m.r,m.boat) then return u,v end
  end end
end
-- Break off a deed. Its marks go out. A creature that dies in the air comes down on free ground, so its body is within reach.
function G.stopDeed(m)
  local deed=m.deed
  if not deed then return end
  for _,q in ipairs(deed.marks) do G.unmark(q) end
  if deed.fade then m.alpha=deed.alpha end
  local f=deed.from
  if f and not deed.done then
    local x,y=perch(m,m.x,m.y)
    m.x,m.y=x or f.tx or m.x,y or f.ty or m.y
    m.z=World.z(m.x,m.y)
  end
  if deed.row.fly then m.air,m.bank=nil,nil end
  m.deed,m.back,m.hop,m.pose=nil,nil,nil,0
  if m.champion then m.flare=0 end
  m.ability=max(m.ability or 0,1)
end
-- A charge and a leap need room. A creature that is too close runs back first, so a boar comes again and again.
local function room(m,t,d)
  if (m.root or 0)>0 or m.stay or crowded(m) then return end
  local again
  for _,row in ipairs(m.deeds or m.def.deeds) do
    if (row.charge or row.leap) and d<(row.near or 0) and can(m,row,t,row.near) then if row.id==m.lastDeed then again=row else return row end end
  end
  return again
end
local function back(m,t,d,dt)
  local row=m.back
  m.backT=m.backT-dt
  if d<row.near+(row.charge and 1.6 or .5) and m.backT>0 and walk(m,m.x-t.x,m.y-t.y,m.def.speed*1.15,dt) then return true end
  m.back=nil
  -- The target can follow. Then a shorter way is enough, or the creature fights on.
  if d>row.near*.6 and sees(m,t) and (not row.can or row.can(m,t,d,row)) then G.startDeed(m,row,t,d) return true end
  m.ability=1.5
  return false
end
-- The first deed of a fight comes after a moment, so a wolf can leap when it arrives. Then a pause follows each deed.
function G.wantDeed(m,t,d,dt)
  local rows=m.deeds or m.def.deeds
  if not rows then return false end
  -- The deeds that open a phase come first, and they need no pause and no distance.
  if m.turns then
    local row=table.remove(m.turns,1)
    if not m.turns[1] then m.turns=nil end
    G.startDeed(m,row,t,d)
    return true
  end
  if not m.ability then m.ability=.2+rnd()*1.2 end
  if m.ability>0 then return false end
  if m.back and m.backTo==t then return back(m,t,d,dt or 1/60) end
  m.back=nil
  local row=choose(m,t,d)
  if not row or row.id==m.lastDeed or rnd()<.3 then
    local far=room(m,t,d)
    if far and not (row and far.id==m.lastDeed) then m.back,m.backT,m.backTo=far,1.3,t return true end
  end
  if row then G.startDeed(m,row,t,d) return true end
  -- Look again soon, because the distance changes all the time.
  m.ability=.25
  return false
end
-- Turn a creature to its target, or its back to the target.
local function turn(m,t,back,dt)
  local a=atan2(m.fy,m.fx)
  local d=(atan2(t.y-m.y,t.x-m.x)-a+(back and 0 or pi))%(2*pi)-pi
  local k=dt*6
  a=a+(d>k and k or d<-k and -k or d)
  m.fx,m.fy=cos(a),sin(a)
end
-- What a deed does at its blow, besides its marks.
local function blow(m,deed)
  local row,t=deed.row,deed.target
  local c=m.def
  if row.bolts and not t.dead then
    local b=row.bolts
    local n=b.n or 1
    for k=1,n do
      local o={magic=b.sprite~='arrow'} for key,v in pairs(b.hit or {}) do o[key]=v end
      local s=bolt(m,b.sprite,t,m.side=='ally',deed.dmg*(b.dmg or 1),o)
      local a=atan2(s.dy,s.dx)+(k-(n+1)/2)*(b.spread or .28)
      if n>1 then s.target=nil end
      s.dx,s.dy=cos(a),sin(a)
      if b.speed then s.speed=b.speed end
    end
    G.sound(b.sprite=='arrow' and 'shoot' or 'bolt',m)
  end
  if row.call then
    for _=1,row.n or 2 do
      -- Creatures of the wild come from a distance. Others appear beside their master, on the same side of a wall.
      -- In a small room, each try is closer to the master.
      local x,y
      for k=0,9 do
        local a,l=rnd()*2*pi,row.away or (2+rnd()*2)*(1-k/9)
        x,y=G.place(m.x+cos(a)*l,m.y+sin(a)*l)
        if World.sight(m.x,m.y,x,y) then break end
      end
      local q=G.spawn(row.call,x,y,{caller=m,target=t,alert=20,side=m.side})
      if not row.away then G.burst(x,y,q.z+10,14,200,120,220,1.8) end
    end
    m.calls=(m.calls or 0)+1
  end
  if row.raise then
    local b,i=grave(m,row)
    if b then
      b.raised=true table.remove(G.bodies,i)
      G.spawn(row.raise,b.x,b.y,{caller=m,target=t,alert=20})
      G.burst(b.x,b.y,b.z+8,14,120,255,170,1.8)
    end
  end
  if row.mend then
    local q=wounded(m,row)
    if q then local n=q.max*row.mend q.hp=min(q.max,q.hp+n) G.float(q,'+'..floor(n),'9ae05a') G.burst(q.x,q.y,q.z+14,10,140,240,120,1.5) end
  end
  if row.fly then
    -- The ground shakes below a body that falls from the sky.
    G.burst(m.x,m.y,m.z+3,30,206,190,164,4,dust)
    G.shake=min(1,G.shake+.4*max(0,1-dist(m,G.hero)/14))
  end
  if row.land then row.land(m,t,row) end
end
-- Hurt a body that a charge passes in this frame, once for each body. The frame covers the line between from and to.
local function pass(q,deed,e,pad,from,to)
  if deed.struck[e] or not victim(q,e) then return end
  local a,b,link=meets(q,e,pad,from,to)
  if not a then return end
  a,b=a-q.x,b-q.y
  deed.struck[e]=true
  -- The body flies forward and to its side of the line.
  local side=b*q.dx-a*q.dy<0 and -1 or 1
  strike(q,e,q.dx-q.dy*side*.9,q.dy+q.dx*side*.9,link)
end
-- A charge hits each body when the creature passes it.
local function run(m,deed,dt)
  local row,q=deed.row,deed.marks[1]
  local h=G.hero
  local left,stopped=min(row.charge*dt,q.r-deed.far),false
  local from=deed.far-.5
  while left>1e-6 do
    local k=min(.25,left)
    local x,y=m.x+q.dx*k,m.y+q.dy*k
    if not World.clear(x,y,m.r,m.boat) then stopped=true break end
    m.x,m.y,left,deed.far=x,y,left-k,deed.far+k
  end
  q.run=deed.far/q.r
  m.fx,m.fy,m.moving,m.z=q.dx,q.dy,.12,World.z(m.x,m.y)
  local to=deed.far+.55+(m.def.body or .2)
  pass(q,deed,h,0,from,to)
  for i=#G.mobs,1,-1 do local e=G.mobs[i] if e and e~=m then pass(q,deed,e,e.def.body or (e.def.size or 2)>3 and .4 or 0,from,to) end end
  if rnd()<dt*40 then G.burst(m.x-q.dx*.4,m.y-q.dy*.4,m.z+2,2,196,178,150,1,dust) end
  if deed.far<q.r-.02 and not stopped then return end
  -- The end of the way. The trace of the run stays on the ground.
  deed.running,deed.done,q.held,q.spent,q.t=nil,true,nil,true,0
  m.pose=min(m.pose,deed.rest)
  deed.t=0
  if deed.blocked then
    m.stun=1.5
    G.shake=min(1,G.shake+.45*max(0,1-dist(m,h)/12))
    G.burst(m.x+q.dx*.5,m.y+q.dy*.5,m.z+10,16,210,196,170,2.6)
    G.word(m,'Stun','65faff') G.sound('boom',m)
    G.stopDeed(m)
  end
end
-- The body stays over free ground in the air, so it can land at each moment.
local function glide(m,deed,dt)
  World.move(m,deed.vx*dt,deed.vy*dt,m.r,m.boat)
  m.z=m.z+(World.z(m.x,m.y)-m.z)*min(1,dt*5)
end
-- The flight of a deed until its mark appears.
local function soar(m,deed,dt)
  local row,t=deed.row,deed.target
  local wide,pace=row.wide or CIRCLE,row.pace or SOAR
  local last=deed.sky
  local s=last+dt
  deed.sky=s
  if s<RISING then
    turn(m,t,nil,dt)
    -- The feet leave the ground after two fifths of the take-off.
    local k=max(0,(s/RISING-.4)/.6)
    m.air=k>0 and row.fly*k*k*(3-2*k) or nil
    if last<RISING*.4 and s>=RISING*.4 then
      G.burst(m.x,m.y,m.z+2,20,206,190,164,2.8,dust)
      G.shake=min(1,G.shake+.35*max(0,1-dist(m,G.hero)/12))
      G.sound('wing_large',m)
    end
    return
  end
  m.air=row.fly
  -- The next place on the circle. A wall makes the circle smaller there.
  local here=atan2(m.y-t.y,m.x-t.x)
  local a=here+deed.side*min(.6,2/wide)
  -- The way around the target counts, so each player can learn the moment of the end.
  if row.laps then
    if deed.round then deed.round=deed.round+max(0,((here-deed.angle)*deed.side+pi)%(2*pi)-pi) else deed.round=0 end
    deed.angle=here
  end
  local gx,gy=0,0
  for i=0,6 do
    local r=wide*(1-i/7)
    local x,y=t.x+cos(a)*r,t.y+sin(a)*r
    if World.clear(x,y,m.r,m.boat) then
      x,y=x-m.x,y-m.y
      local l=max(.3,sqrt(x*x+y*y))
      gx,gy=x/l*pace,y/l*pace
      break
    end
  end
  local k=1-exp(-dt*4)
  deed.vx,deed.vy=deed.vx+(gx-deed.vx)*k,deed.vy+(gy-deed.vy)*k
  glide(m,deed,dt)
  local v=sqrt(deed.vx*deed.vx+deed.vy*deed.vy)
  if v>1 then m.fx,m.fy,m.bank=deed.vx/v,deed.vy/v,deed.side*min(1,v/pace) end
  local left=RISING+row.aloft-s
  if row.laps then left=min(left,(row.laps*2*pi-deed.round)*wide/pace) end
  -- The last fire is out before the hero has to run from the mark below.
  local fire=row.burn
  if fire and left>fire.time*.5 then
    deed.fire=(deed.fire or 0)-dt
    if deed.fire<=0 then
      deed.fire=deed.fire+fire.each
      local q=G.mark('circle',m.x,m.y,{r=fire.r,time=fire.time,dmg=deed.dmg/(row.dmg or 1)*fire.dmg,kind=fire.kind,source=m})
      q.cast=fire.cast
      deed.marks[#deed.marks+1]=q
    end
  end
  if left>0 then return end
  -- It hangs in the air and roars. The mark tells where it falls.
  deed.sky=nil
  local q=placeMark(m,t,row,1,row.time,deed.dmg,0)
  table.insert(deed.marks,1,q)
  deed.time,deed.t,m.bank=q.time,q.time,nil
  G.act(m,'roar',q.time*.5)
end
-- The place at the far part of a line where a body can land. From there it walks to its target, so it does not land on a lonely rock.
local function ashore(m,q,t)
  local best
  for l=q.r,0,-.25 do
    local x,y=q.x+q.dx*l,q.y+q.dy*l
    if World.clear(x,y,m.r,m.boat) and Marks.inside(q,x,y,.1) and (y<D.LAND or World.sight(m.x,m.y,x,y)) then
      if World.way(x,y,t.x,t.y,.3) then return x,y,l end
      best=best or l<=2 and {x,y,l}
    end
  end
  if best then return best[1],best[2],best[3] end
  return m.x,m.y,0
end
-- A flight along a line. The fire falls ahead of the creature, and each body gets it once. u runs from 0 to 1.
local function strafe(m,deed,dt)
  local row,q,f=deed.row,deed.marks[1],deed.from
  local h=G.hero
  local last=deed.far
  deed.far=min(q.r,last+row.strafe*dt)
  local u=deed.far/q.r
  q.run=u
  local k=u*u*(3-2*u)
  m.x,m.y,m.z=f.x+(f.tx-f.x)*k,f.y+(f.ty-f.y)*k,f.z+(f.tz-f.z)*k
  local high=u<1 and row.fly*(1-max(0,(u-.55)/.45)^2) or nil
  if u<.86 then m.air,m.hop=high,nil else m.air,m.hop=nil,high end
  m.fx,m.fy=q.dx,q.dy
  pass(q,deed,h,0,last-.4,deed.far+.4)
  for i=#G.mobs,1,-1 do local e=G.mobs[i] if e and e~=m then pass(q,deed,e,e.def.body or (e.def.size or 2)>3 and .4 or 0,last-.4,deed.far+.4) end end
  -- The ground burns piece by piece behind the front of the fire.
  while deed.lit<deed.far or u>=1 and deed.lit<q.r do
    local l=min(q.r,deed.lit+.3)
    local x,y=q.x+q.dx*l,q.y+q.dy*l
    if Marks.inside(q,x,y,.05) then
      local b=Marks.new('circle',x,y,{r=q.half,kind=q.kind,source=m},q.mine)
      b.age,b.strength=0,1
      rise(b)
      G.traces[#G.traces+1]=b
      local c=q.look.hot
      G.burst(x,y,World.z(x,y)+4,5,c[1],c[2],c[3],1.6,flare)
    end
    deed.lit=deed.lit+q.half*1.3
  end
  if u<1 then return end
  deed.running,deed.done,q.held,q.spent,q.t=nil,true,nil,true,0
  q.life=.2
  m.x,m.y,m.z,m.air,m.hop,m.bank=f.tx,f.ty,f.tz,nil,nil,nil
  deed.t=0
  blow(m,deed)
end
-- A target that stands beside or behind the creature at the end of its rest gets a blow to that side at once.
-- A pack can start one deed for a creature that has no list of its own.
local function flank(m,t)
  local rows=m.deeds or m.def.deeds
  if not rows or m.turns or t.dead or t==G.hero and t.shade then return end
  local d=dist(m,t)
  for _,row in ipairs(rows) do
    if row.turn and row.id~=m.lastDeed and can(m,row,t,d) then G.startDeed(m,row,t,d) return end
  end
end
-- Go on with a deed. The creature does nothing else until its end.
function G.stepDeed(m,dt)
  local deed=m.deed
  local row,t=deed.row,deed.target
  if deed.sky then return soar(m,deed,dt) end
  deed.t=deed.t-dt
  if deed.running then if row.strafe then return strafe(m,deed,dt) end return run(m,deed,dt) end
  if deed.done then
    if row.after and not deed.tired and deed.t<=-.5 then deed.tired=true G.act(m,row.after,deed.rest-.5) end
    if deed.t<=-deed.rest then
      m.deed=nil
      m.cool=max(m.cool,.15)
      local size=m.def.size or 2
      -- Each phase makes the pauses shorter.
      m.ability=(m.def.lord and .7+rnd()*1.1 or size>3 and 1+rnd()*1.4 or 1.8+rnd()*2.2)*max(.4,1.2-.2*(m.phase or 1))
      flank(m,t)
    end
    return
  end
  local early=deed.t>deed.time/2
  if early and not t.dead and not row.turn then
    turn(m,t,row.back,dt)
    if row.charge then
      local q=deed.marks[1]
      local far,blocked=way(m,m.fx,m.fy,row.r)
      deed.blocked=blocked
      Marks.stretch(q,max(.8,far+m.r))
    end
  end
  if early and row.fly then
    local k=exp(-dt*5)
    deed.vx,deed.vy=deed.vx*k,deed.vy*k
    glide(m,deed,dt)
  end
  if row.strafe then
    -- The line stands still now. The creature holds its place in the air until the blow.
    if not early and deed.from==over then
      local q=deed.marks[1]
      local x,y=ashore(m,q,t)
      deed.from={x=m.x,y=m.y,z=m.z,tx=x,ty=y,tz=World.z(x,y)}
      q.held=true
      G.act(m,row.act,deed.t+q.r/row.strafe+.3,deed.t,{move=true})
      G.sound('wing_large',m)
    end
  elseif (row.leap or row.fly) and not early then
    local q=deed.marks[1]
    if not deed.from or deed.from==over then
      -- The jump starts when the mark stands still. The creature lands in it, on its own side of the target.
      local a,b=m.x-q.x,m.y-q.y
      local l=max(.01,sqrt(a*a+b*b))
      local short=min(l,q.r*.45,.4+(m.def.body or .1))
      local x,y=perch(m,q.x+a/l*short,q.y+b/l*short)
      -- A small body does not leap through the corner of a wall. It lands in front of the wall.
      if row.leap and m.r<.5 and World.clear(m.x,m.y,m.r,m.boat) then x,y=stopAt(m,x or m.x,y or m.y) end
      deed.from={x=m.x,y=m.y,z=m.z,tx=x or m.x,ty=y or m.y,t=deed.t}
      deed.from.tz=World.z(deed.from.tx,deed.from.ty)
      q.track=nil
      if row.fade then deed.fade,deed.alpha=true,m.alpha end
      if row.fly then G.act(m,row.act,deed.t+min(.5,deed.rest),deed.t) G.sound('wing_large',m)
      else G.burst(m.x,m.y,m.z+2,8,200,186,160,1.4,{up=20}) end
      face(m,q.x,q.y)
    end
    local f=deed.from
    local u=1-max(0,deed.t)/f.t
    m.x,m.y,m.z=f.x+(f.tx-f.x)*u,f.y+(f.ty-f.y)*u,f.z+(f.tz-f.z)*u
    if row.fly then
      -- The last part of a fall is a jump, so the figure has the pose of the ground when it lands.
      local high=u<1 and row.fly*(1-u*u) or nil
      if u<.78 then m.air,m.hop=high,nil else m.air,m.hop=nil,high end
    else m.hop=u<1 and row.leap*4*u*(1-u) or nil end
    if row.fade then m.alpha=floor((deed.alpha or 255)*max(0,abs(u*2-1))) end
  end
  if deed.t<=0 then
    deed.done=true
    if deed.fade then m.alpha=deed.alpha end
    if row.charge or row.strafe then
      deed.done,deed.running,deed.far,deed.lit,deed.struck=nil,true,0,0,{}
      if row.strafe then deed.from.x,deed.from.y,deed.from.z=m.x,m.y,m.z G.sound('breath',m) else G.sound('growl',m) end
      return
    end
    blow(m,deed)
  end
end
-- A new phase begins. The creature breaks free, ends its deed, except in the air, and roars. Then the deeds with opens come.
G.on('phase',function(m,n)
  local deed,words,looks=m.deed,m.def.phases.words,m.def.phases.looks
  if looks and looks[n] then m.look=G.look(looks[n]) end
  for _,row in ipairs(m.deeds or m.def.deeds or {}) do
    if row.opens==n then m.turns=m.turns or {} m.turns[#m.turns+1]=row end
  end
  if (m.boss or m.def.lord) and words and words[n] then G.say(words[n],'ffb46a') end
  G.shake=min(1,G.shake+.4*max(0,1-dist(m,G.hero)/12))
  if deed and deed.from and not deed.done then return end
  G.stopDeed(m)
  m.wind,m.back,m.cool,m.after,m.root,m.slow,m.ability=nil,nil,0,0,0,0,0
  G.act(m,'roar',.9)
  -- The field sound of phases names a cry of its own for this moment, such as a laugh.
  G.sound(m.def.phases and m.def.phases.sound or 'growl',m)
end)
end

-- The Deep Eye and the four spirits. Each one has one clear rule:
--   Deep Eye       Its gaze goes along a line and drinks mana. It turns slowly after the hero, and a pillar stops it.
--   Earth Spirit   It sleeps as a heap of stones beside the copper. A hero who sneaks passes it. giants.lua holds this rule.
--   Ice Spirit     The cold heals it. Beside a fire it melts: no healing, and each blow hurts it twice as much.
--   Ember Spirit   Its body bursts one moment after its fall.
--   Storm Spirit   It cannot leave metal alone. A copper rod close to the target takes its bolt, and the spirit is dazed.
local C=require 'more.winterway.core'
local B={}
local floor,min,max,abs,sqrt,cos,sin,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi,math.atan2
local G,World,D,X,P
B.GAZE,B.FAR,B.HALF,B.TURN=2,7.5,.5,.55   -- The seconds, the length and the half width of a gaze, and how far it turns in one second.
B.SIP=.045                     -- The part of the mana that the gaze takes five times in a second.
B.WARM=3.2                     -- The reach of a fire that melts ice, in tiles.
B.ROD=2.6                      -- A rod catches a bolt that falls this close to it.
B.eyes={}                      -- The Deep Eyes with an open gaze.

-- The gaze ------------------------------------------------------------------------------
-- The distance from an eye to the first wall or pillar on its line.
function B.reach(m)
  local step=.2
  local d=.4
  while d<B.FAR do
    local x,y=m.x+m.fx*(d+step),m.y+m.fy*(d+step)
    local t=World.thing[World.at(x,y)]
    if t>0 and (D.things[t].wall or D.things[t].tall and World.solid[t]==1) then return d+step*.5 end
    d=d+step
  end
  return B.FAR
end
function B.open(m)
  if m.dead or m.gazeT then return end
  m.gazeT,m.sipT,m.far=B.GAZE,0,B.reach(m)
  B.eyes[#B.eyes+1]=m
  G.sound('winter_gaze',m)
end
-- Return true when the hero stands in the open gaze.
function B.held(m)
  local h=G.hero
  local x,y=h.x-m.x,h.y-m.y
  local p,q=x*m.fx+y*m.fy,abs(x*m.fy-y*m.fx)
  return p>.2 and p<m.far+.25 and q<B.HALF
end
local violet={up=16,life=.6,fall=8}
local function gaze(m,dt)
  m.gazeT=m.gazeT-dt
  local h=G.hero
  if m.gazeT<=0 or m.dead or m.gone or (m.stun or 0)>0 or h.y<D.LAND then m.gazeT=nil return false end
  local a=atan2(m.fy,m.fx)
  local d=(atan2(h.y-m.y,h.x-m.x)-a+pi)%(2*pi)-pi
  local k=B.TURN*dt
  if not h.shade then a=a+max(-k,min(k,d)) end
  m.fx,m.fy=cos(a),sin(a)
  m.far=B.reach(m)
  m.sipT=m.sipT-dt
  if m.sipT>0 then return true end
  m.sipT=.2
  if h.shade or (h.roll or 0)>0 or not B.held(m) then return true end
  local sip=max(2,h.maxMana*B.SIP)
  if h.mana>0 then
    local took=min(h.mana,sip)
    h.mana=h.mana-took
    -- What it drinks heals it.
    m.hp=min(m.max,m.hp+took*.6)
    m.drunk=(m.drunk or 0)+took
    if not h.flags.winterway_gaze then h.flags.winterway_gaze=true G.say('The gaze of a Deep Eye drinks your mana. Step out of the line, or put a pillar between you.','c89aff') end
    if (m.wordT or 0)<G.time then m.wordT=G.time+.6 G.float(h,'-'..floor(took*3+.5)..' mana','c89aff') end
  else G.hurt(h,m.def.lo*.3,m,{magic=true,soft=true}) end
  G.burst(h.x,h.y,h.z+16,2,190,140,255,.7,violet)
  return true
end

-- Ice ------------------------------------------------------------------------------------
-- Return true when a fire burns near a place: a brazier, a hearth, or the fire of a spell.
function B.warm(x,y)
  local r=4
  local cx,cy=floor(x),floor(y)
  for b=cy-r,cy+r do for a=cx-r,cx+r do
    local t=World.thing[b*D.W+a]
    if t>0 then
      local l=D.things[t].light
      if l and l.fire and (a+.5-x)^2+(b+.5-y)^2<=B.WARM*B.WARM then return true end
    end
  end end
  return false
end
local steam={up=30,life=1,fall=-6,size=2}
local function ice(m,dt)
  m.warmT=(m.warmT or 0)-dt
  if m.warmT<=0 then
    m.warmT=.3
    local was=m.melts
    m.melts=B.warm(m.x,m.y)
    if m.melts and not was then G.word(m,'Melts','8fdcff') end
  end
  if m.melts then
    if math.random()<dt*14 then G.burst(m.x,m.y,m.z+10+math.random()*16,1,226,240,250,.5,steam) end
  elseif m.hp<m.max then
    m.hp=min(m.max,m.hp+m.max*.03*dt)
    if math.random()<dt*5 then G.burst(m.x,m.y,m.z+8+math.random()*16,1,150,220,255,.4,violet) end
  end
end

-- Storm --------------------------------------------------------------------------------------
-- The rod that is close to a place, or nil.
function B.rod(x,y)
  local best,q=B.ROD*B.ROD,nil
  for i=1,#P.rods do local r=P.rods[i] local d=(r[1]+.5-x)^2+(r[2]+.5-y)^2 if d<best then best,q=d,r end end
  return q
end
local function charge(m,t)
  local q=B.rod(t.x,t.y)
  if not q then return end
  local z=m.deed and m.deed.marks[1] or G.zones[#G.zones]
  if not z or z.source~=m then return end
  m.rod=q
  z.x,z.y,z.track=q[1]+.5,q[2]+.5,nil
  require('marks').cover(z)
end
local blue={up=40,life=.5,fall=30}
local function grounded(m)
  local q=m.rod
  if not q then return end
  m.rod=nil
  m.stun=max(m.stun or 0,3.2)
  G.word(m,'Dazed','ffe25a')
  G.sound('winter_rod',m)
  G.burst(q[1]+.5,q[2]+.5,World.z(q[1]+.5,q[2]+.5)+70,20,255,236,140,2.2,blue)
  B.spark={x=q[1]+.5,y=q[2]+.5,t=.7}
  if not G.hero.flags.winterway_rod then G.hero.flags.winterway_rod=true G.say('The copper rod takes the bolt, and the Storm Spirit stands dazed. Metal draws it.','ffe25a') end
end

function B.game(g)
  G=g World,D,X,P=C.World,C.D,C.X,C.P
  local rows=X.creatures
  rows.ice_spirit.update=ice
  rows.ice_spirit.harm=function(m,n,source,o) if m.melts then if source==G.hero then o.tone='8fdcff' end return n*2 end return n end
  for _,q in ipairs(rows.storm_spirit.deeds) do if q.id=='bolt' then q.start,q.land=charge,grounded end end
  G.on('update',function(dt)
    local l=B.eyes
    for i=#l,1,-1 do if not gaze(l[i],dt) then table.remove(l,i) end end
    if B.spark then B.spark.t=B.spark.t-dt if B.spark.t<=0 then B.spark=nil end end
  end)
  G.on('kill',function(m)
    if m.mob~='ember_spirit' then return end
    -- The mark has no source, so it hurts everybody who stands in it.
    local x,y=m.x,m.y
    G.mark('circle',x,y,{r=2.4,time=1.15,dmg=(m.def.lo+m.def.hi)*.85,kind='fire',hit={fire=4,push=.8}})
    G.sound('fizzle',m)
    if not G.hero.flags.winterway_burst then G.hero.flags.winterway_burst=true G.say('An Ember Spirit bursts after its fall. Step back.','ff9a4a') end
  end)
  -- The threads of the Silk Bow wind around the legs of a foe. A large body tears them.
  G.on('shoot',function(s,d)
    if not d.lace or math.random()*100>=d.lace then return end
    s.land=function(m)
      if m.dead then return end
      m.slow=max(m.slow or 0,(m.boss or (m.def.size or 2)>4) and 1.5 or 3.5)
      G.burst(m.x,m.y,m.z+4,9,240,232,244,1.1,blue) G.word(m,'Laced','f0e8f4') G.sound('snare',m)
    end
  end)
  local function fresh() for i=#B.eyes,1,-1 do B.eyes[i].gazeT=nil B.eyes[i]=nil end B.spark=nil end
  G.on('new',fresh) G.on('load',fresh)
end
return B

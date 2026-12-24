-- Turn the state of a figure into a pose. The rules know when a blow lands, and this module moves the figure there and back.
-- Each figure keeps its own state in e.figure, so every movement starts from the last picture.
local ffi=require 'ffi'
-- contact is the part of the hero's swing before the blow. wind is the same for the swing of a creature.
local M={contact=.22,flash=.13,wind=.42,recovery=.18}
-- The number of forms of a blow for each kind of weapon. The other ones and the fists have three.
M.forms={double=2,hammer=2,staff=2,spear=2,bow=1,cross=1}
local floor,min,max,abs,exp,sqrt,sin,cos,atan2,pi=math.floor,math.min,math.max,math.abs,math.exp,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local TAU=2*pi
local TILE=16*sqrt(2)      -- The length of one tile on the ground, in pixels.
M.TILE=TILE

-- Blows ----------------------------------------------------------------------
local HOLD,SWEEP=.045,.09
-- Return the weights of the wind-up, the strike and the follow-through. The blow lands at the time at.
-- The arm rises in the time up, and the last part cut brings it down. rest is the time back to the guard.
function M.blow(t,at,up,cut,rest)
  if t<=0 then return 0,0,0 end
  if t<at-cut then
    local u=min(1,t/up)
    return u*(2-u),0,0
  elseif t<at then
    -- The cut gains speed until it lands.
    local u=1-(at-t)/cut
    u=u*u*(1.6-.6*u)
    return 1-u,u,0
  end
  t=t-at
  if t<HOLD then return 0,1,0 end
  t=t-HOLD
  if t<SWEEP then
    local u=t/SWEEP
    u=u*(2-u)
    return 0,1-u,u
  end
  t=t-SWEEP
  if t<rest then
    local u=t/rest
    return 0,0,1-u*u*(3-2*u)
  end
  return 0,0,0
end
local blow=M.blow
-- Read the action from the rules: the time left to the blow, the time of the blow, the rise, the cut and the way back.
-- Then come true for a spell, and the number of the movement in the look when the blow belongs to one.
local function action(e,look)
  if e.body then return end
  if e.casting then
    local at=e.casting.total
    return e.casting.t,at,min(.16,at*.5),.06,.22,true
  end
  if e.swingT and e.swingAt>0 then
    local at=e.swingT*M.contact
    return e.swingAt,at,at*.45,at*.55,max(.06,min(.25,e.swingT-at-HOLD-SWEEP))
  end
  local g=e.gather
  if g and not g.still then
    local at=min(.42,g.time*.5,g.lead or 9)
    if g.t<at then return g.t,at,at*.55,at*.4,.22 end
    return
  end
  if e.wind then
    local at=e.def.time*M.wind
    local cut=min(.13,at*.35)
    return e.wind,at,min(at-cut,max(.12,at*.55)),cut,.24
  end
  -- A movement that the rules started with G.act. poseAt is the moment of its blow.
  if (e.pose or 0)>0 and e.poseAt then
    local at,t=max(.08,e.poseAt),e.poseT-e.pose
    if t<at then
      local cut=min(.13,at*.35)
      -- The way back ends with the movement. Without this, the way back of the normal blow would show after a short movement.
      local own,rest=look.acts[e.poseId],e.poseT-at-HOLD-SWEEP
      return at-t,at,min(at-cut,max(.12,at*.55)),cut,own and max(.06,rest) or e.poseId and max(.24,rest) or .24,false,own
    end
  end
end

-- Steps ------------------------------------------------------------------------
-- An animal covers this many leg lengths in one stride of a walk, a trot and a gallop.
local spans={[0]=1.4,2.1,3.93}
local function span(run)
  local g=run<1 and 0 or 1
  return spans[g]+(spans[g+1]-spans[g])*(run-g)
end
-- The packs add rows for their body plans here: the length of one step cycle in pixels and the most cycles in one second.
local others={golem={38,1.6},treant={34.2,1.6},ghost={36,3}}
-- Return the ground that one stride covers at a speed in pixels per second, and the gait for that speed.
-- gait is the present one, so an animal does not change to and fro at the limit.
function M.stride(look,v,gait)
  local L=look.leg
  if look.four then
    local q=v/sqrt(L)
    local g=q>(gait>1.5 and 18 or 20) and 2 or q>(gait>.5 and 8 or 9) and 1 or 0
    if g==2 and look.trot then g=1 end
    -- A rabbit has only one gait.
    if look.jump then g=2 end
    return max(3.23*(L/15.5)^.7*v^.6,v/4.6),g
  elseif look.body=='human' then
    local c=.8*L^.75*sqrt(v)
    return c,min(1,max(0,(c*13.6/L-27)/33))
  end
  -- A look can bring its own steps: the cycle of a walk and of a run in pixels, the speeds at which the run begins and is
  -- complete, and the most cycles in one second. The model uses the same numbers, so its feet do not slide.
  local own=look.stride
  if own then
    local g=min(1,max(0,(v/look.size-own[3])/(own[4]-own[3])))
    return max((own[1]+(own[2]-own[1])*g)*look.size,v/own[5]),g
  end
  local k=others[look.body]
  if not k then return 40,0 end
  return max(k[1]*look.size,v/k[2]),0
end
-- The moments of a stride when a foot meets the ground.
local beats={person={0,.5},[0]={0,.25,.5,.75},{0,.5},{0,.13,.5}}
-- Cycles of the slow clock in one second.
local clocks={human=.3,beast=.33,slime=.9,spider=.5,serpent=.55,bat=.4,bird=.3,ghost=1.6,golem=.35,treant=.3,dragon=.8,wisp=.7}
M.others,M.clocks=others,clocks
require('more').each('motion',M)

-- Movements ----------------------------------------------------------------------
-- A movement has a name, such as roar, and a weight. The weight rises at the start and falls at the end,
-- so each movement begins and ends in the normal pose. G.act starts one, and e.hold keeps one.
local RISE,SINK,HELD=.1,.15,.3
local function movement(a,e,look,dt)
  local name,t,len
  if not e.body then
    if (e.pose or 0)>0 and e.poseId then name,len=e.poseId,e.poseT t=len-e.pose else name=e.hold end
  end
  local n=name and look.acts[name]
  -- A movement of the rules ends a small movement, so the plan gets the moment of its blow.
  if n then a.idle,a.still=nil,0 end
  if not n and look.idle then
    -- A figure at rest makes a small movement from time to time, but not while it works, hides or watches a foe.
    if a.pace>0 or a.t or a.air>0 or a.low>0 or e.body or e.target or e.wind or (e.flash or 0)>0 or e.gather or e.fishing or e.bandage or e.boat then a.idle,a.still=nil,0
    else
      a.still=a.still+dt
      -- A young animal cannot stand still for long, so its plan gives the shortest and the longest wait in m.wait.
      local wait=look.m.wait
      if a.idle and a.still>=a.idle[2] then a.idle,a.still=nil,0
      elseif not a.idle and a.still>(wait and min(a.wait,wait[2]) or a.wait) then
        a.mood=(a.mood+.618034)%1
        local v=a.mood*7%1
        a.idle,a.still,a.wait=look.idle[floor(a.mood*#look.idle)+1],0,wait and wait[1]+(wait[2]-wait[1])*v or 6+8*v
      end
      if a.idle then n,t,len=look.acts[a.idle[1]],a.still,a.idle[2] end
    end
  end
  -- The rules can start a movement without the moment of its blow. Such a movement has a time of its own for the blow.
  local free=not a.idle and not (t and e.poseAt)
  local again=(free or a.free) and t and t/len<a.u-.1
  -- A figure that comes into view in a pose that stays, or in the middle of a movement, shows it at once.
  if n and dt==0 and a.k<=0 and (not t or t>RISE) then a.act,a.k=n,1 end
  -- A movement can start in the pose that it follows, such as wake after sleep. Its weight stays.
  if n and n~=a.act and a.act and look.joins and look.joins[look.acts[n]]==look.acts[a.act] then a.act,a.u,a.joined,again=n,0,true,nil end
  local held=look.held or HELD
  local whole=n and look.acts.whole and look.acts.whole[n]
  if n~=a.act or again then
    if whole then a.k=0 end
    -- The last movement fades before the next one shows, also when the same movement starts again.
    -- A body with its own time for a pose leaves the pose as slowly.
    a.k=a.k-dt*(n and 16 or a.kept and look.held and not e.body and 1/held or 8)
    if a.k<=0 then a.act,a.k,a.u,a.joined,again=n,0,0,false,nil end
  end
  -- The feet of a wide stance need a moment to come into the step, and to leave it.
  a.stand=max(0,min(1,a.stand+(a.pace>0 and -9 or 9)*dt))
  if n and n==a.act and not again then
    a.free,a.len=free,len
    -- A plan can tell a movement with an end from a pose that stays, because only the pose reaches 1.
    a.u,a.kept=t and min(.99,t/len) or 1,not t
    a.k=whole and 1 or max(0,min(1,a.k+dt/(t and RISE or held),t and (len-t)/SINK or 1))
    -- The plan needs the moment of the blow for a movement with more than one part, such as a throw.
    a.pose.at=t and not a.idle and e.poseAt and min(1,e.poseAt/len) or 1
  end
  -- A movement keeps the part that acts and the place on which it acts from its start until its pose has faded.
  if n==a.act and not again and not e.body then
    if not n or n~=a.shown or (t or 0)<a.part then a.which,a.goal,a.start=e.which,e.goal,e.extra or 0 end
    a.shown,a.part=n,t or 0
  end
end

local function near(v,n) return floor(v*n+.5) end

-- Cloth ------------------------------------------------------------------------
-- Loose cloth follows the body like a weight on a spring. It comes late, it swings on at a stop, and then it hangs still.
-- main.lua writes the wind of the weather here, from 0 to about 2. Under a roof it is 0.
M.air=0
-- main.lua writes here how cold the air is, from 0 to 1. The breath of a large beast shows in cold air only.
M.chill=0
local PULL,DRAG=8.5,.3
local FREE=PULL*sqrt(1-DRAG*DRAG)
-- Return the place and the speed of the spring after the time dt. The result does not depend on the frame rate.
local function spring(x,v,to,dt)
  local y=x-to
  local e,c,s=exp(-DRAG*PULL*dt),cos(FREE*dt),sin(FREE*dt)/FREE
  return to+e*(y*c+(v+DRAG*PULL*y)*s),e*(v*c-(PULL*PULL*y+DRAG*PULL*v)*s)
end
-- turned is the turn of the body in this step. The air of the way ahead lifts the cloth, and a turn pulls it to one side.
-- A rider in the air and a hero in a boat make no steps, so drift holds their speed in tiles.
local function sway(a,e,look,dt,turned,drift)
  local still=e.body and 0 or 1
  if dt>0 then
    local way=look.mount and a.pace*(.35+.55*min(1,a.run*.6)) or a.pace*(.28+.72*min(1,a.run))
    if drift>0 then way=min(1,.095*drift) end
    a.flow,a.flowing=spring(a.flow,a.flowing,way*still,dt)
    a.swing,a.swinging=spring(a.swing,a.swinging,max(-1,min(1,-turned/dt*.11))*still,dt)
    -- The waves of the wind go over the land from right to left, as render.lua bends the plants.
    local wind=M.air*still*(.74-.26*sin(a.now*1.8+(e.x-e.y)*.55+(e.x+e.y)*.21))
    a.gust=a.gust+(min(1.2,wind*.5)-a.gust)*(1-exp(-dt*3))
    a.flap=(a.flap+dt*(clocks.human+2*max(0,a.gust-.2)))%64
  end
end
-- Write the state of the cloth to the pose, in n steps. Return a number that tells one state from another.
-- The hero gets a new picture for each small change, and other people get fewer.
local function flutter(a,e,n)
  local p,m=a.pose,e.hero and 24 or 8
  local flow,swing,gust,flap=near(a.flow,n),near(a.swing,n*.7),near(a.gust,n),floor(a.flap*m)
  p.flow,p.swing,p.gust,p.flap=flow/n,swing/n/.7,gust/n,flap/m
  return ((flow+128)*256+swing+128)*256+gust+(a.gust>.24 and flap*65536*256 or 0)
end

-- State ------------------------------------------------------------------------
-- The fields of a pose that this file writes. All other fields belong to the body plan, which can keep a state there from one picture
-- to the next. The thread of worker.lua sends such a state back to the game.
M.writes={}
for k in ('step pace run time fall low fly cast roll trail past act at u k air glide bank turn hop form free stand anger extra flow swing gust flap wind hit follow which striker before start joined blows far goal afoot chill'):gmatch '%a+' do M.writes[k]=true end
-- The state of each figure starts as a copy of one empty table with room for all its fields. So the compiled code of the scene finds
-- a field at the same place in each state. crowd.lua explains this for the bodies.
local state
do
  local rows={}
  for name in ([[
  act afoot ahead aims air anger angle at bank base beat before blows cast cut drawn ends extra f0 fade fall far flap flow
  flowing fluttered follow form free from glide goal gust h0 heading hit idle joined k kept key late lead len live look
  low mood now pace part pose rest run s0 shot shown spell spin stand start state step still striker swing swinging t time
  turn u up v w0 wait went which wind wing x y cell wyrm glow idles]]):gmatch '%S+' do rows[#rows+1]=name..'=nil' end
  state=assert(loadstring('return {'..table.concat(rows,',')..'}'))
end
local seed=0
-- Set the point of the stride at which the next figure starts, and return the old one.
function M.seed(v) local old=seed seed=v return old end
local function facing(e) return atan2(e.fy-e.fx,e.fx+e.fy) end
local function fresh(e,now)
  -- Figures that appear together must not move together.
  seed=(seed+.618034)%1
  local a=state()
  for k,v in pairs{x=e.x,y=e.y,now=now,heading=facing(e),v=0,step=seed,lead=seed<.5 and .28 or .78,time=seed*4,run=0,pace=0,late=0,wind=0,hit=0,follow=0,spell=0,low=0,fall=0,drawn=0,form=1,
    turn=0,k=0,u=0,stand=1,air=e.air and 1 or 0,glide=0,bank=0,still=0,wait=3+seed*9,mood=seed,flow=0,flowing=0,swing=0,swinging=0,gust=min(1.2,M.air*.37),flap=seed*4,fluttered=-1,
    pose={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=false,fly=false,act=nil,u=0,k=0,air=0,glide=0,bank=0,turn=0,hop=0,form=1,flow=0,swing=0,gust=0,flap=0,chill=0}} do a[k]=v end
  return a
end
-- Bring the state of a figure to the time now and write its pose. detail is the number of pictures in one stride.
-- The key tells one picture from another. The hero gets a new picture for every small change.
function M.update(e,look,now,detail)
  local a=e.figure
  local dt=a and now-a.now or 0
  if not a then a=fresh(e,now) e.figure=a
  elseif dt<0 or dt>.5 then
    -- The figure was out of sight. Its last blow is over, so the fade of a new blow must not start from it.
    dt,a.x,a.y,a.v,a.t,a.heading=0,e.x,e.y,0,nil,facing(e)
    a.live,a.wind,a.hit,a.follow,a.spell=false,0,0,0,0
  end
  -- A rider who leaves the saddle knows other movements, so a movement of the mount ends at once.
  if a.act and a.look~=look and a.look.acts[a.act]~=look.acts[a.act] then a.act,a.idle,a.k,a.still=nil,nil,0,0 end
  -- A figure that gets into a saddle or leaves it goes to the place of the pair at once. This is not a step. afoot holds the old place
  -- for the movement mount: the tiles forward and to the left of the mount, and the turn of the body to the left.
  if a.look and a.look.mount~=look.mount then
    if look.mount and not a.look.mount then
      local x,y=a.x-e.x,a.y-e.y
      a.afoot={x*e.fx+y*e.fy,x*e.fy-y*e.fx,(facing(e)-a.heading+pi)%TAU-pi}
      a.heading=facing(e)
    end
    a.x,a.y,a.v,a.pace=e.x,e.y,0,0
  end
  a.now,a.look=now,look
  local hero=e.hero and not e.body
  local p=a.pose

  local dx,dy=e.x-a.x,e.y-a.y
  local d=sqrt(dx*dx+dy*dy)*TILE
  a.x,a.y,a.beat=e.x,e.y,false
  local drift=(e.air or hero and e.boat) and d<=40 and dt>0 and d/dt/TILE or 0
  if d>40 or e.air or hero and e.boat then d=0 end

  -- Turn the short way. The hero turns by 45 degrees in about 45 ms.
  local turn=(facing(e)-a.heading+pi)%TAU-pi
  local least=dt*(hero and 6 or 2)
  local s=turn*(1-exp(-dt*(hero and 26 or 11)))
  if abs(s)<least then s=abs(turn)<=least and turn or turn<0 and -least or least end
  -- An animal turns with its paws. tread is the way from the middle of its body to a paw.
  local tread=not e.air and not e.body and look.tread or 0
  if tread>0 then
    -- It has no limit while it runs, and it turns faster for a blow.
    if not hero then
      local most=((a.t and 80 or 42)*dt+6*d)/tread
      s=max(-most,min(most,s))
    end
    -- The feet cover the way ahead and the way around the middle of the body. turn is the angle between the two.
    local round=s*tread
    if d>4*dt then a.spin=false elseif round~=0 then a.spin=true end
    if d>0 or round~=0 then
      a.turn=a.pace==0 and atan2(round,d) or a.turn+(atan2(round,d)-a.turn)*(1-exp(-dt*18))
      d=sqrt(d*d+round*round)
    end
  end
  a.heading=(a.heading+s)%TAU

  -- The stride follows the ground that the figure covers, so the feet do not slide.
  if look.turn then
    -- A body with many legs also steps while it turns. a.turn is the part of the steps that turns the body.
    local spin=e.body and 0 or s*look.turn*look.size
    d=d+abs(spin)
    a.turn=a.turn+((d>.05 and spin/d or 0)-a.turn)*(1-exp(-dt*20))
  elseif look.bend then
    -- The tail of a long body turns later than the head. A step forward brings it into line.
    a.turn=max(-1,min(1,(a.turn+s/look.bend)*exp(-dt*1.5-d*.05/look.size)))
  elseif look.floats and dt>0 then a.turn=a.turn+(max(-1,min(1,s/dt*.25))-a.turn)*(1-exp(-dt*8)) end
  if dt>0 then
    local v=d/dt
    -- The first step starts at once with a foot that leaves the ground. A look can name its first step. A body that always
    -- shows its step goes on from there.
    if a.v<4 and v>8 and not (look.bend or look.floats) then a.step,a.lead=look.first or a.lead,1.06-a.lead end
    a.v=a.v+(v-a.v)*(1-exp(-dt*(hero and 26 or 14)))
    local animal=look.four
    local c,run=M.stride(look,max(a.v,hero and v or 0,1),a.run)
    -- A turn on the spot has short steps with two feet at a time. A small animal has at most 6 in one second, and a rabbit hops.
    if a.spin then c,run=max(look.leg*1.26,a.v/6,v/6),look.jump and 2 or 1 end
    a.run=a.pace==0 and animal and run or a.run+(run-a.run)*(1-exp(-dt*(animal and 9 or 22)))
    if abs(run-a.run)<.02 then a.run=run end
    -- Slow steps are short steps.
    local pace=animal and c/(look.leg*span(a.run)) or look.body=='human' and c*13.6/look.leg/(27+33*a.run) or 1
    pace=a.v<1 and 0 or look.floats and min(1,a.v/(70*look.size)) or min(1.15,pace)*min(1,a.v/(a.spin and 18 or 7))
    -- A snake has no feet that slide, so its neck comes down and up slowly.
    if look.bend and abs(pace-a.pace)>.03 then pace=a.pace+(pace-a.pace)*(1-exp(-dt*8)) end
    a.pace=pace
    if d>0 and not look.floats then
      local from,to=a.step,a.step+d/c
      for _,b in ipairs(animal and beats[floor(a.run+.5)] or beats.person) do if floor(to-b)>floor(from-b) then a.beat=true end end
      a.step=to%1
    end
  end
  local stood,slow=a.step,a.time
  -- In the air, the step is the beat of the wings. A glide holds them still.
  local up=e.air and not e.body and 1 or 0
  if up>0 or a.air>0 then
    a.air=up>0 and min(1,a.air+dt*4) or max(0,a.air-dt*(e.body and look.falls and 1/look.falls or 4))
    local k=1-exp(-dt*6)
    -- The field bank of the hero holds the things that he stores in a town, so his lean in a turn has the name lean.
    local bank=e.hero and (e.lean or 0) or e.bank or 0
    a.glide,a.bank=a.glide+((e.glide or 0)-a.glide)*k,a.bank+(bank-a.bank)*k
    a.step=(a.step+dt*look.flap*(1-a.glide))%1
  elseif look.floats and not e.body then
    -- The wings of a small flier always beat. A bird that soars holds them still from time to time.
    local still=look.soar and a.pace>.3 and not (a.t or a.act) and a.time%2<look.soar and 1 or 0
    a.glide=max(0,min(1,a.glide+(still>0 and dt*4 or -dt*6)))
    -- They stop when it perches.
    a.step=(a.step+dt*look.flap*(1+.3*a.pace)*(1-a.glide)*(a.act and a.act==look.acts.perch and a.u==1 and 1-a.k or 1))%1
  end
  local fly=look.model=='human' and e.def and e.def.fly and not e.body
  a.time=(a.time+dt*(look.o.beat or fly and 3 or clocks[look.model] or .4))%4
  -- beat tells the scene that a foot meets the ground, and wing that the wings begin to go down, at .3 of a beat.
  -- The wings of a small flier are at their top at the start of a beat. The wings of a person follow the slow clock.
  local top=look.floats and .05 or .3
  a.wing=(up>0 or a.air>0 or look.floats and not e.body) and (a.step-top)%1<(stood-top)%1 or fly and not e.body and (a.time-.3)%1<(slow-.3)%1

  -- Follow the rules up to the blow. After the blow the movement runs on by itself.
  local left,at,up,cut,rest,cast,own=action(e,look)
  if left then
    if not a.live or at~=a.at or at-left<(a.t or 0) then
      a.ahead=at-left>RISE+.1
      -- A body plan with many heads counts the blows to change the head, and strikes at the place of its target.
      -- A head that is still on its way back strikes again.
      local q=e.target
      if a.wind+a.hit+a.follow==0 then a.blows=(a.blows or 0)+1 end
      a.far,a.aims=q and sqrt((q.x-e.x)^2+(q.y-e.y)^2) or nil,true
      -- The last action can still be on its way back, or it hid the start of the new one. The last pose fades from this moment.
      a.w0,a.h0,a.f0,a.s0=a.wind,a.hit,a.follow,a.spell
      a.fade=a.wind+a.hit+a.follow>0 and min(.1,up) or 0
      a.from=max(0,at-left-dt)
      -- The hero has more than one form of a blow. The form stays until the arm is back.
      a.form=e.swingT and e.swingAt>0 and e.form or 1
    end
    a.t,a.at,a.up,a.cut,a.rest,a.cast,a.live=at-left,at,up,cut,rest,cast or false,true
    -- A body plan gives a blow to its movement by the weight of the movement, and it shows the other part as the normal blow.
    -- So the rise of the blow waits until the movement has half of its weight. Without this, the normal blow shows for a moment.
    -- A blow that starts in the middle of its rise, such as the fall of a raised hand, does not wait.
    if not own or a.ahead then a.late=0 elseif a.act~=own or a.k<.49 then a.late=min(a.t,(at-cut)*.6) end
  elseif a.t then
    a.t=a.t+dt
    if a.live then
      -- An action that stops before its blow was broken off.
      if a.t>=a.at-.004 then a.t=max(a.t,a.at) else a.t=nil end
      a.live=false
    end
    if a.t and a.t>a.at+HOLD+SWEEP+a.rest then a.t,a.wind,a.hit,a.follow=nil,0,0,0 end
  end
  local roll=hero and e.rollT and (e.roll or 0)>0 and 1-e.roll/e.rollT or 0
  if a.t and not (e.body or roll>0) then
    -- The part that strikes stays the same until the next blow, also when the body changes. It waits for the end of the last blow.
    if a.aims and a.t-a.from>=a.fade then a.aims,a.striker,a.before=false,e.which or 0,e.extra or 0 end
    local w,h,f=blow(a.t,a.at,a.up,a.cut,a.rest)
    if a.late>0 and a.t<a.at-a.cut then w=(a.t-a.late)/(min(a.at-a.cut,max(a.up,a.late+.12))-a.late) w=w<1 and w*w*(3-2*w) or 1 end
    local s=a.cast and 1 or 0
    local k=a.t-a.from<a.fade and 1-(a.t-a.from)/a.fade or 0
    k=k*k*(3-2*k)
    a.wind,a.hit,a.follow,a.spell=w+(a.w0-w)*k,h+(a.h0-h)*k,f+(a.f0-f)*k,s+(a.s0-s)*k
  else
    local k=exp(-dt*24)
    a.t,a.wind,a.hit,a.follow=nil,a.wind*k,a.hit*k,a.follow*k
    if a.wind+a.hit+a.follow<.04 then a.wind,a.hit,a.follow=0,0,0 end
  end
  local weight=a.k
  -- Animals graze and look around often, so the time between two small movements goes three times as fast.
  if look.often and not a.act then a.still=a.still+2*dt end
  -- A blow does not wait until the head is up.
  if a.t and look.tread then a.kept=false end
  movement(a,e,look,dt)
  -- When a walk breaks off a small movement, the head of the animal comes up slowly, also below a rider.
  if a.idle and a.act and look.tread and (look.often or a.act>look.acts.own) and a.still<a.idle[2]-SINK then a.kept=true end
  local low=e.sneak and 1 or 0
  a.low=a.low+max(-dt*9,min(dt*9,low-a.low))
  -- A heavy body needs a part of a second to reach its pace. Without it, the tail and the wings move too far in the first picture.
  if look.held then a.pace=min(a.pace,(a.went or 0)+dt*6/look.held) a.went=a.pace end
  -- A look with a pose for anger shows it while the figure has a foe. The pose comes in .3 seconds and leaves in one second.
  if look.anger then
    local q=a.anger or 0
    a.anger=(e.target or e.wind) and not e.body and min(1,q+dt*3.5) or max(0,q-dt)
  end
  if e.body then
    -- The fall gains speed, and the body settles after it meets the ground.
    -- A body plan with a long fall, such as many necks, gives its time in falls and shapes the fall on its own.
    local t,long=e.age or 9,look.falls
    a.fall=long and min(1,t/long) or t<.38 and (t/.38)^1.8 or 1-.05*sin(pi*min(1,(t-.38)/.16))
    -- The dead body keeps the last state of the creature.
    e.extra=e.extra or a.extra
  end

  -- Write the pose in small steps. Equal steps give an equal picture.
  local n=hero and 64 or detail or 32
  local pace,run=near(a.pace,12),0
  local step=0
  -- The step of a flier is the beat of its wings. A snake that stops keeps the wave of its body.
  local floats,keep=look.floats,look.floats or look.bend
  -- Quick wings need fewer pictures in one beat.
  if floats then n=min(n,look.flap>3.5 and 12 or look.flap>2 and 16 or n) end
  if pace>0 or keep then run,step=near(floats and a.glide or a.run,8),floor(a.step*n+.5)%n*192/n end
  -- The part of a turn in the steps of an animal, from -3 to 3. A turn needs more angles.
  local round=pace>0 and tread>0 and near(a.turn/pi,6) or 0
  local angle=(hero or round~=0 and not a.act) and near(a.heading/TAU,64)%64 or near(a.heading/TAU,32)%32*2
  -- Flames, mist and chains need twice as many pictures.
  local fine=fly or look.fine
  local time=floats and 0 or floor(a.time*(fine and 16 or 8))*(fine and 1 or 2)
  local w,h,f=near(a.wind,14),near(a.hit,14),near(a.follow,14)
  local fall,crouch=near(a.fall,24),near(a.low,6)
  a.angle=angle*TAU/64
  p.step,p.pace,p.run,p.time=step/192,pace/12,run/8,time/16
  p.fall,p.low,p.fly,p.cast,p.roll,p.trail=fall/24,crouch/6,fly and true or false,a.spell,roll,0
  p.act,p.u,p.k,p.air,p.glide,p.bank,p.turn=nil,0,0,0,0,0,round*pi/6
  p.chill=M.chill
  p.hop,p.form,p.free,p.stand=0,1,a.free,a.stand
  -- An animal does not sneak, so the direction of its steps takes that place in the key.
  if look.tread then crouch,p.low=round+3,0 end
  if look.anger then
    -- A fall needs only the numbers up to 24. The anger of a living figure has 7 steps above them.
    local q=near(a.anger,7)
    p.anger=q/7
    if q>0 and fall==0 then fall=24+q end
  end
  -- A body with a state of its own, such as lost heads, keeps it in e.extra. A change needs a new picture.
  local changed=e.extra~=a.extra
  p.extra,a.extra=e.extra,e.extra
  if floats then p.run,p.glide=0,run/8 end
  if keep or look.turn then
    -- The turn has 15 steps. They fill the places of a crouch and of a spell, which these bodies do not know.
    -- A rider can cast a spell, so his mount turns in 7 steps.
    if look.model=='human' then crouch=near(a.turn,3) p.turn,crouch=crouch/3,crouch+3
    else crouch=near(a.turn,7) p.turn,p.cast,crouch=crouch/7,0,crouch/2+3.5 end
  end
  -- hop is 0 on the ground and 1 from the height of 12 pixels. In a movement it takes the place of the bent knees.
  local hop=a.act and a.air==0 and not (keep or look.turn) and near(min(1,(e.hop or 0)/12),7) or 0
  p.hop=hop/7
  local moves=a.air>0 and a.air<1
  -- Only a pose that stays has its full progress and its full weight together.
  local held,ends,shot=a.act and a.u==1 and a.k==1,false,nil
  if a.act then
    -- The key has no room for all numbers at once, so a movement takes the places of numbers that it does not need.
    -- Its progress takes the place of the slow clock, and its weight takes the place of the fall.
    run=near(floats and a.glide or a.run,2)
    if floats then p.glide=run/2 else p.run=run/2 end
    -- A flier has no slow clock, except in a pose that stays. There it starts at 0.
    -- The clock also shows while the figure walks and while a pose that stays fades. Then each picture is a new one.
    ends=pace>0 and not (floats or a.air>0)
    if a.u==1 then
      if a.k<weight then a.ends=true
      elseif a.k>weight then a.ends=false if floats or a.air>0 then a.time=0 end end
      ends=a.ends or pace>0
    end
    if ends then if floats then p.time=floor(a.time*8)/8 end
    elseif pace>0 or floats and not held then p.time=0
    elseif keep then
      -- The step still shows, so the slow clock takes the places of the pace and of the gait.
      time=floor(a.time*8)
      p.time,p.run,p.glide=time/8,0,0
      pace,run=time%16,3+floor(time/16)
    else step=time*3 end
    if a.idle then
      -- A small movement at rest takes 15 pictures in one second, also for the hero. The body does not move between
      -- the parts 3 and 4 of the entry, so that time needs no picture.
      local i,u=a.idle,a.u
      if i[3] and u>i[3] and u<i[4] then u=i[3] end
      -- A shake is fast, so it takes 60.
      local c=floor(i[2]*(i[1]=='shake' and 60 or 15))
      time,fall=near(near(u,c)/c,63),near(a.k,3)*10
    else time,fall=near(a.u,63),near(a.k,30) moves=true end
    p.act,p.u,p.k=look.acts[a.act],time/63,fall/30
    -- A long movement has too few steps in the key for the quick paws of a small animal, so its plan can give the pictures
    -- of a movement in one second in m.rate.
    local rate=look.m.rate
    if rate and a.u<1 then
      local n,k=floor(a.u*a.len*rate+.5),near(a.k,30)
      p.u,p.k,shot=min(.99,n/(a.len*rate)),k/30,n*31+k
    end
    run=17+(a.act-1)*5+run
    -- An odd angle tells that an animal is above the ground, where no paw steps.
    if hop>0 then crouch,p.low,p.turn=hop,0,0 if tread>0 and not hero then angle=angle+1 end end
  end
  if a.air>0 then
    pace,crouch=near(a.glide,12),near(a.bank*3,1)+3
    step=floor(a.step*n+.5)%n*192/n
    run=207+(a.act or 0)
    if held then time,fall=floor(a.time*8),31 p.time=time/8 elseif a.act and not ends then p.time=0 end
    p.step,p.pace,p.run,p.low,p.air,p.glide,p.bank,p.turn=step/192,0,0,0,a.air,pace/12,(crouch-3)/3,0
  end
  -- A strong creature also leaves a streak behind its weapon.
  local swing=look.swing and a.t and not a.cast and a.t>a.at-a.cut and a.t<a.at+HOLD+SWEEP
  if hero and (a.t or w+h+f>0 or roll>0 or moves) or swing then
    -- Every picture of an action by the hero is exact.
    p.time,p.wind,p.hit,p.follow,p.form=a.time,a.wind,a.hit,a.follow,a.form
    if a.t and not a.cast and a.t>a.at-a.cut and a.t<a.at+HOLD+SWEEP then
      p.trail=1
      for j=0,8 do p.past[j*3],p.past[j*3+1],p.past[j*3+2]=blow(max(a.at-a.cut,a.t-j*.008),a.at,a.up,a.cut,a.rest) end
    end
    if a.act then p.u,p.k=a.u,a.k end
    if a.air>0 then p.bank=a.bank end
    a.drawn=a.drawn+1
    a.key=-a.drawn
  else
    p.wind,p.hit,p.follow=w/14,h/14,f/14
    -- The way back after the blow of a movement follows the progress of the movement, because that has finer steps.
    if f>0 and w+h==0 and p.act and p.act==e.poseId and (e.pose or 0)>0 and a.at==e.poseAt then
      local _,_,q=blow(p.u*e.poseT,a.at,a.up,a.cut,a.rest)
      -- Two deeds with the same movement can last a different time. w and h are free here, so they hold the fine steps of the way back.
      local s=near(q,255)
      p.follow,w,h,f=s/255,floor(s/16),s%16,15
    end
    -- Three steps to each side are visible in a turn. Without a movement the place of the fall is free for finer ones.
    if a.air>0 and not a.act then
      fall=near(a.bank,15)+15 p.bank=(fall-15)/15
      -- The anger then takes the place of the rough steps of the turn.
      if look.anger then crouch=near(a.anger,7) end
    end
    -- At rest the hero and the strong creatures show their flames, mist and chains with 14 pictures in one second.
    -- The number of the step is free then, because a stride needs it only on the way.
    if (hero or look.swing) and look.fine and pace==0 and a.air==0 then step=floor(a.time*48) p.time=step/48 end
    -- The key uses all 53 bits of a number.
    a.key=(((((((((step*64+angle)*16+pace)*256+run)*64+time)*16+w)*16+h)*16+f)*32+fall)*8+crouch)*2+(p.cast>0 and 1 or 0)
    if changed or ends or a.air>0 and a.air<1 then a.drawn=a.drawn+1 a.key=-a.drawn end
  end
  if shot then
    if shot~=a.shot then a.drawn=a.drawn+1 end
    a.key=-a.drawn
  end
  a.shot=shot
  -- e.which is the part of a body that acts, such as one of the heads. A change needs a new picture too.
  if a.which~=p.which or a.striker~=p.striker then a.drawn=a.drawn+1 a.key=-a.drawn end
  -- p.striker is the part that strikes, or 0 when the plan chooses. The state of the body was p.before at the start of the blow
  -- and p.start at the start of the movement. p.joined tells that the movement goes on from the pose that it follows.
  p.which,p.striker,p.before,p.start,p.joined,p.blows,p.far=a.which,a.striker,a.before,a.start,a.joined,a.blows,a.far
  -- e.goal is the place on which a movement acts, such as a barrel. Its two numbers are the tiles forward and to the left of the body.
  p.goal,p.afoot=a.goal,a.afoot
  -- The key has too few steps for a long fall, so the fall has 40 pictures in one second. After it, the picture stays.
  if e.body and look.falls and not changed then
    local n=floor(a.fall*look.falls*40)
    p.fall,a.key=a.fall<1 and n/40/look.falls or 1,-1e9-n
  end
  -- The key has no room for the state of loose cloth. A change of it gives a new picture, and at rest the key stays.
  if look.loose then
    sway(a,e,look,dt,s,drift)
    if a.key<0 then flutter(a,e,hero and 40 or 24) a.base=nil
    elseif a.key~=a.base or hero or now-a.fluttered>=2.4/n then
      -- Cloth changes together with the step where it can, because each picture costs time. In a crowd it changes less often.
      local state=flutter(a,e,hero and 40 or 12)
      a.fluttered=now
      if state~=a.state or a.key~=a.base then a.drawn=a.drawn+1 end
      a.state,a.base=state,a.key
    end
    if a.key>=0 then a.key=-a.drawn end
  end
  -- A flier that dies meets the ground at .84 of a long fall, and it gains speed until then.
  if e.body and look.falls then a.fall=min(1,(a.fall/.84)^2) end
  return a
end
-- The compiler gives up on a function with so many cases, but it tries again for each new one. In a crowd this takes more time than
-- it saves. The small functions above still compile.
if jit then jit.off(M.update) end
return M

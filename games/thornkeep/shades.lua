-- The rules of the Gloam Daemon, the Gloamling, the Gloam Seer, the Rime Fiend and the Cinder Hound. light.lua holds the rule of light.
-- A creature with gloam=true in its row is almost invisible in the dark. In the light it shows, and each blow hurts it more.
--   m.inlight The creature stands in the light now. m.bright is the light at its place, from 0 to 1.
--   m.shown   How well the player sees it, from 0 to 1.
--   m.slip    A step from one dark place to another one: s is out, gone or in, and t is the time that is left.
--   e.burnT   The seconds that a body still burns.
local D,X,World,Models=require 'defs',require 'data',require 'world',require 'models'
local S={}
local floor,ceil,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
local LAND=D.LAND
S.HURT=1.4                 -- The factor for the damage in the light.
local DARK=.38             -- Below this light, a creature of the gloom is in the dark again.
local STEP=.3              -- The most light at the place where a step ends.
-- How well a creature shows in the dark.
local faint={gloam_daemon=.15,gloam_seer=.34,gloamling=.36}
S.OUT,S.GONE,S.IN=.75,.25,.8  -- The times of a step.
local G,kit

local violet,gold={up=30,life=.8,fall=-10,size=3},{up=52,life=.5,fall=60}
local steam={up=44,life=1,fall=-16,size=3}
local function wears(h,field) for _,it in pairs(h.gear) do if X.items[it.id][field] then return true end end return false end
S.wears=wears
-- Say something only once in a game. The flags of the hero remember it.
local function teach(id,s,c)
  local f=G.hero.flags
  if f['gloam_hint_'..id] then return end
  f['gloam_hint_'..id]=true
  G.say(s,c or 'c89aff')
end
S.teach=function(...) teach(...) end

-- The light on a creature of the gloom ------------------------------------------------
-- The light changes slowly for the eye, so ten looks in a second are enough. Two limits keep a creature at the border from flickering.
local function feel(m,dt)
  m.lightT=(m.lightT or 0)-dt
  if m.lightT>0 then return end
  m.lightT=.09+rnd()*.02
  m.bright=G.lightAt(m.x,m.y)
  local was=m.inlight
  if was then if m.bright<DARK then m.inlight=nil end elseif m.bright>=G.LIT and not m.slip then
    m.inlight=true
    -- The light finds it: it smokes, hisses and flinches.
    G.burst(m.x,m.y,m.z+22,12,255,232,170,1.3,gold) G.sound('flame_burn',m)
    if G.time>(m.flinchT or 0) and not m.deed and not m.wind and (m.pose or 0)<=0 then m.flinchT=G.time+4 G.act(m,require('more.gloam').act(m.def.id,'flinch'),.45) end
    if m.def.id=='gloam_daemon' and G.dist(m,G.hero)<8 then teach('lit','The light burns the gloam. Each blow hurts it more now.','ffe9a0') end
  end
  -- The way to the target is dark or not. A daemon stops at the border of the light.
  local t=m.target
  if t and not t.dead then
    local dx,dy=t.x-m.x,t.y-m.y
    local l=max(.01,sqrt(dx*dx+dy*dy))
    m.border=l>1.2 and G.lightAt(m.x+dx/l*1.1,m.y+dy/l*1.1,true)>=G.LIT
  else m.border=nil end
end
local function show(m,dt)
  local h=G.hero
  local want=m.inlight and 1 or wears(h,'darksight') and .8 or faint[m.def.id] or .3
  if not m.inlight then
    -- A blow shows it for a moment, and a deed shows its outline.
    if G.time<(m.seenT or 0) then want=max(want,.62) end
    if m.deed or m.wind then want=max(want,.42) end
  end
  if m.slip then want=m.slip.s=='gone' and 0 or want end
  local now=m.shown or want
  now=now<want and min(want,now+dt*3.2) or max(want,now-dt*1.6)
  m.shown=now
  m.alpha=now<.995 and floor(255*now) or nil
  if m.inlight and rnd()<dt*7 then G.burst(m.x+rnd()*.5-.25,m.y+rnd()*.5-.25,m.z+8+rnd()*30,1,255,224,150,.3,gold) end
end
-- Return the direction with the least light. The ways that a wall ends do not count.
local function darker(m,far)
  local best,bx,by=1e9
  for k=0,7 do
    local a=k*pi/4+.2
    local dx,dy=cos(a),sin(a)
    if World.way(m.x,m.y,m.x+dx*far,m.y+dy*far,m.r,m.boat) then
      local v=G.lightAt(m.x+dx*far,m.y+dy*far,true)
      -- Of two dark ways, take the one that leads away from the hero.
      local h=G.hero
      v=v+.12*((h.x-m.x)*dx+(h.y-m.y)*dy)/max(.5,G.dist(h,m))
      if v<best then best,bx,by=v,dx,dy end
    end
  end
  return bx,by
end

-- A step through the dark ----------------------------------------------------------------
-- Find a dark place around the target: behind its back first, then at its sides. Nobody comes out of the ground in the light or behind a wall.
function S.place(m,t,near,far,back)
  local a0=atan2(t.fy or 0,t.fx or 1)+(back and pi or rnd()*2*pi)
  for i=0,12 do
    local a=a0+(i%2==0 and 1 or -1)*ceil(i/2)*.48
    for k=0,2 do
      local l=near+(far-near)*k/2
      local x,y=t.x+cos(a)*l,t.y+sin(a)*l
      if World.clear(x,y,m.r+.06) and World.together(x,y,m.x,m.y) and World.build[World.at(x,y)]==World.build[World.at(m.x,m.y)] and G.lightAt(x,y)<STEP and World.sight(t.x,t.y,x,y) then return x,y end
    end
  end
end
-- Start a step to x,y. fn(m) runs when the creature stands there.
function S.slip(m,x,y,fn)
  m.slip={s='out',t=S.OUT,x=x,y=y,fn=fn}
  m.wind=nil
  G.act(m,require('more.gloam').act(m.def.id,'fade'),S.OUT+.1)
  G.sound('gloom_step',m)
  G.burst(m.x,m.y,m.z+8,12,120,78,190,1.1,violet)
end
local function goOn(m,dt)
  local q=m.slip
  q.t=q.t-dt
  if q.t>0 then
    if q.s~='gone' and rnd()<dt*26 then G.burst(m.x,m.y,m.z+2,1,104,66,170,.8,violet) end
    -- Smoke rises where it comes out, before it is there.
    if q.s=='gone' and rnd()<dt*60 then G.burst(q.x,q.y,World.z(q.x,q.y)+2,1,150,100,225,.7,violet) end
    return
  end
  if q.s=='out' then
    q.s,q.t,m.hold='gone',S.GONE,'fade'
    -- The hero hears where it goes.
    G.sound('gloom_rise',q)
  elseif q.s=='gone' then
    -- The place can be in the light now, or somebody can stand there. Then the creature comes out where it was.
    if G.lightAt(q.x,q.y)<G.LIT and World.clear(q.x,q.y,m.r) then m.x,m.y=q.x,q.y m.z=World.z(q.x,q.y) end
    q.s,q.t,m.hold='in',S.IN,nil
    local t=m.target or G.hero
    kit.face(m,t.x,t.y)
    G.act(m,require('more.gloam').act(m.def.id,'rise'),S.IN+.05)
    G.burst(m.x,m.y,m.z+6,14,150,100,225,1.2,violet)
  else
    local fn=q.fn
    m.slip=nil
    m.cool=0
    if fn then fn(m) end
  end
end
local function row(m,id) for _,r in ipairs(m.def.deeds) do if r.id==id then return r end end end

-- What each creature does -------------------------------------------------------------------
-- Each function returns true when the creature needs nothing more in this frame.
local think={}
local function free(m) return not m.wind and not ((m.pose or 0)>0 and not m.poseMove) and m.cool<=0 end
function think.gloam_daemon(m,dt)
  if m.slip then goOn(m,dt) return true end
  local t=m.target
  if m.pet or not t or t.dead then return end
  if m.wind or (m.pose or 0)>0 and not m.poseMove then return end
  local d=G.dist(m,t)
  -- It steps only from the dark to the dark, and it comes out behind its target.
  if free(m) and not m.inlight and d<9.5 and (m.root or 0)<=0 and G.time>=(m.slipT or 0) then
    if not m.slipT then m.slipT=G.time+1.5+rnd()*2 else
      local x,y=S.place(m,t,1.9,3.1,true)
      -- When it stands behind its target already, it takes another side.
      for _=1,3 do if x and (x-m.x)^2+(y-m.y)^2<=3 then x,y=S.place(m,t,1.9,3.1,false) end end
      if x and (x-m.x)^2+(y-m.y)^2>3 then
        m.slipT=G.time+6+rnd()*3
        S.slip(m,x,y,function(m)
          local t=m.target
          if t and not t.dead then
            local d=G.dist(m,t)
            local r=row(m,d<2.6 and 'rend' or 'reach')
            if r and d<(r.far or 9)+.4 then G.startDeed(m,r,t,d) end
          end
        end)
        teach('step','It steps from one dark place to another. Give it no dark place.')
        return true
      end
      m.slipT=G.time+.7
    end
  end
  if m.inlight then
    -- The light drives it back, but not for long. A daemon that the hero hunts turns around.
    if G.time>=(m.braveT or 0) and G.time>=(m.backT2 or 0) then
      m.backT2,m.braveT=G.time+1.3,G.time+5
    end
    if G.time<(m.backT2 or 0) and m.border then
      if G.time>=(m.lookT or 0) then m.lookT=G.time+.25 m.awayX,m.awayY=darker(m,1.6) end
      if m.awayX then m.poseMove=true kit.walk(m,m.awayX,m.awayY,m.def.speed*1.1,dt) return true end
    end
  elseif m.border and G.time>=(m.rushT or 0) then
    -- It waits at the border of the light and strikes with its long arm. After 3 seconds it dares to come in.
    m.lurk=(m.lurk or 0)+dt
    if m.lurk>3 then m.lurk,m.rushT=0,G.time+5 return end
    kit.face(m,t.x,t.y)
    if free(m) and G.wantDeed(m,t,d,dt) then return true end
    local side=m.sway or (rnd()<.5 and 1 or -1)
    m.sway=side
    local dx,dy=(t.x-m.x)/max(.1,d),(t.y-m.y)/max(.1,d)
    local x,y=m.x-dy*side*.8,m.y+dx*side*.8
    if G.lightAt(x,y,true)<G.LIT then if not kit.walk(m,-dy*side,dx*side,m.def.speed*.42,dt) then m.sway=-side end else m.sway=-side end
    kit.face(m,t.x,t.y)
    return true
  end
end
-- Only one Gloamling dares to come into strong light at a time.
local dareT=0
function think.gloamling(m,dt)
  local t=m.target
  if m.pet or m.slip then return end
  if m.wind or (m.pose or 0)>0 and not m.poseMove then return end
  local glare=m.glare or 0
  m.glareT=(m.glareT or rnd()*.15)-dt
  if m.glareT<=0 then m.glareT=.12 glare=G.lightAt(m.x,m.y,true) m.glare=glare end
  if m.flee then
    m.flee=m.flee-dt
    if m.flee<=0 or glare<.3 and m.flee<.6 then
      m.flee=nil
      -- By day there is no dark place. Then it turns around and fights.
      if glare>=G.STRONG then m.brave=G.time+6 end
      return
    end
    if G.time>=(m.lookT or 0) or not m.awayX then m.lookT=G.time+.2 m.awayX,m.awayY=darker(m,1.4) end
    if m.awayX then kit.walk(m,m.awayX,m.awayY,m.def.speed*1.25,dt) end
    return true
  end
  if glare>=G.STRONG and G.time>=(m.brave or 0) then
    -- It covers its eyes, and then it runs.
    m.flee,m.awayX=1.5+rnd()*.7,nil
    kit.face(m,G.hero.x,G.hero.y)
    G.act(m,require('more.gloam').act(m.def.id,'cower'),.5) G.voice(m,'hurt',.7)
    G.burst(m.x,m.y,m.z+10,5,255,226,160,.8,gold)
    teach('cower','The small ones hate a strong light.')
    return true
  end
  if t and not t.dead then
    local d=G.dist(m,t)
    if t==G.hero and G.lightAt(t.x+(m.x-t.x)/max(.1,d)*1.5,t.y+(m.y-t.y)/max(.1,d)*1.5,true)>=G.STRONG then
      -- The pack goes around the light, and from time to time one of them leaps.
      if G.time>=dareT and free(m) and d<4.2 and d>1.6 and World.sight(m.x,m.y,t.x,t.y) then
        dareT=G.time+1.9+rnd()*1.2
        m.glareT=1.6
        G.startDeed(m,row(m,'leap'),t,d)
        return true
      end
      if d<4.4 or m.border and glare<G.STRONG then
        local side=m.sway or (rnd()<.5 and 1 or -1)
        m.sway=side
        local dx,dy=(t.x-m.x)/max(.1,d),(t.y-m.y)/max(.1,d)
        -- The circle must stay nearer than the longest leap.
        local out=d<3.1 and .7 or d>3.8 and -.5 or 0
        if not kit.walk(m,-dy*side-dx*out,dx*side-dy*out,m.def.speed*.62,dt) then m.sway=-side end
        return true
      end
    end
  end
end
function think.gloam_seer(m,dt)
  if m.slip then goOn(m,dt) return true end
  local t=m.target
  if m.pet or not t or t.dead then return end
  if m.wind or (m.pose or 0)>0 and not m.poseMove then return end
  -- It snuffs only when a light burns near it.
  if G.time>=(m.lightsT or 0) then
    m.lightsT=G.time+.5
    m.waits=m.waits or {}
    local h=G.hero
    local torch=G.torch()
    local hungry=G.dist(h,m)<5.4 and (torch and X.items[torch.id].burns or (h.lamp or 0)>0) or World.near(m.x,m.y,4.6,function(q) return q.out~=nil end)
    if not hungry then m.waits.snuff=max(m.waits.snuff or 0,G.time+.8) elseif (m.waits.snuff or 0)<G.time and free(m) and G.dist(m,t)<6 then
      G.startDeed(m,row(m,'snuff'),t,G.dist(m,t))
      return true
    end
  end
  if free(m) and G.dist(m,t)<2.4 and not m.inlight and G.time>=(m.slipT or 0) then
    local x,y=S.place(m,t,4.2,6.4,false)
    m.slipT=G.time+(x and 8+rnd()*3 or 1)
    if x then S.slip(m,x,y) return true end
  end
end
-- The blow of the seer eats each light in its circle.
function S.snuffed(m)
  local h=G.hero
  G.snuff(m.x,m.y,5,240)
  if not h.shade and G.dist(h,m)<=5 and (h.roll or 0)<=0 then
    local torch=G.douse()
    h.gloom=6
    G.word(h,'Gloom','c89aff') G.sound('gloom_lie')
    G.burst(h.x,h.y,h.z+20,16,90,60,150,1.2,violet)
    teach('snuffed',torch and 'The seer eats your light. Light the torch again when the gloom is gone.' or 'The gloom lies on your eyes. It fades.')
  end
end

-- Cold --------------------------------------------------------------------------------------
S.CHILL=2.05                -- The radius of the cold around a Rime Fiend, in tiles.
-- True when nothing cold can slow the hero.
function S.warm(h) return h==G.hero and (G.flame() or wears(h,'coldproof')) end
function think.rime_fiend(m,dt)
  if (m.thaw or 0)>0 then return end
  m.chillT=(m.chillT or 0)-dt
  if m.chillT>0 then return end
  m.chillT=.2
  local h=G.hero
  local r=S.CHILL+m.wide
  if kit.hostile(m,h) and G.dist(m,h)<=r then
    if S.warm(h) then teach('warm','Your flame keeps the cold away.','ffc070')
    else
      if (h.slow or 0)<=.02 then G.word(h,'Cold','9fdcff') G.sound('deep_chill',h) end
      h.slow=max(h.slow or 0,.32)
      teach('cold','The cold of a Rime Fiend slows you. Carry a flame.','9fdcff')
    end
  end
  for _,q in ipairs(G.mobs) do if q~=m and not q.dead and not q.def.cold and not q.def.fire and kit.hostile(m,q) and G.dist(m,q)<=r then q.slow=max(q.slow or 0,.32) end end
end

-- A body that burns -------------------------------------------------------------------------------
-- The fire takes n health in each second for 3 seconds. A roll or water puts it out.
local function ignite(e,n)
  local h=G.hero
  if e.dead or (e.def and (e.def.fire or e.def.stone)) or e==h and (h.boat or h.rollX or h.shade) then return end
  if (e.burnT or 0)<=0 then
    e.burnN=0
    G.sound('flame_ignite',e)
    -- A rider cannot roll.
    if e==h then G.word(h,h.mount and 'Burning' or 'Burning. Roll!','ffa040') end
  end
  e.burn,e.burnT=max((e.burnT or 0)>0 and e.burn or 0,n),3
end
local soft={pure=true,magic=true,quiet=true,soft=true}
local flicker={up=36,life=.5,fall=-20}
local function burns(e,dt)
  local h=G.hero
  e.burnT=e.burnT-dt
  if rnd()<dt*22 then G.burst(e.x+rnd()*.4-.2,e.y+rnd()*.4-.2,e.z+6+rnd()*20,1,255,150+rnd(80),60,.3,flicker) end
  if e==h and (h.rollX or h.boat or h.shade) then
    e.burnT=nil
    if not h.shade then G.burst(e.x,e.y,e.z+10,12,150,140,150,1.1,steam) G.sound('flame_snuff') end
    return
  end
  e.burnN=(e.burnN or 0)+dt
  if e.burnN>=.5 then
    e.burnN=e.burnN-.5
    local n=G.hurt(e,e.burn*.5*(e==h and 1-(h.fireproof or 0)/100 or 1),nil,soft)
    if n>=.4 then G.float(e,ceil(n),'ffa040') end
    if e==h then G.quiet=0 end
  end
  if e.burnT and e.burnT<=0 then e.burnT=nil end
end

-- The hooks -----------------------------------------------------------------------------------------
function S.game(g,k)
  G,kit=g,k
  G.ignite=ignite
  for id,fn in pairs(think) do X.creatures[id].update=fn end
  local function gloom(m,amount,source,o)
    if not source or o.soft then return amount end
    m.seenT=G.time+.7
    if m.inlight then
      o.tone='ffe08a'
      G.burst(m.x,m.y,m.z+18,8,255,232,160,2.2,gold) G.sound('flame_lit',m)
      return amount*S.HURT
    end
    o.tone='a893c8'
    G.burst(m.x,m.y,m.z+16,6,110,74,176,1.2,violet) G.sound('flame_dark',m)
    return amount
  end
  for id in pairs(faint) do X.creatures[id].harm=gloom end
  -- Fire melts the cold of a Rime Fiend for a time.
  X.creatures.rime_fiend.harm=function(m,amount,_,o)
    if not o.fire or o.soft then return amount end
    if (m.thaw or 0)<=0 then G.word(m,'Melts','ffb060') G.sound('flame_sizzle',m) end
    m.thaw=3.5
    o.tone='ffb060'
    G.burst(m.x,m.y,m.z+26,9,226,236,246,1.6,steam)
    return amount*1.25
  end
  G.on('spawn',function(m)
    if m.def.gloam then m.shown=faint[m.def.id] or .3 m.alpha=floor(255*m.shown) m.lightT=0 end
  end)
  -- The body of a creature of the gloom shows as it is.
  G.on('kill',function(m) if m.def.gloam then m.alpha,m.slip,m.hold=nil,nil,nil G.burst(m.x,m.y,m.z+16,18,140,96,220,1.5,violet) end m.burnT=nil end)
  G.on('update',function(dt)
    local h=G.hero
    local work=(h.burnT or 0)>0
    if work then burns(h,dt) end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if not m.dead then
        if m.def.gloam then
          -- A stun and a fear end a step where it is.
          if m.slip and ((m.stun or 0)>0 or (m.fear or 0)>0) then m.slip,m.hold=nil,nil end
          feel(m,dt) show(m,dt)
          work=true
        end
        if m.thaw then m.thaw=m.thaw-dt if m.thaw<=0 then m.thaw=nil end work=true end
        if (m.burnT or 0)>0 then burns(m,dt) work=true end
      end
    end
    return work
  end,.1)
  G.on('reset',function() dareT=0 end)
end

-- The picture --------------------------------------------------------------------------------------------
local eyes={186,130,255,15}
local mist={176,222,255}
local fire={255,140,50,46,fire=true}
-- The place of the eyes on the screen, in pixels from the foot of the figure.
local function head(m)
  local a=m.figure
  if a and a.look and Models.mouth then
    local u,v,z=Models.mouth(a.look,a.angle,a.pose)
    local n=a.look.grown or 1
    if u then return u*n,v*n,z*n end
  end
  return m.fx*.22,m.fy*.22,24+(m.tall or 0)
end
local glow,flame={},nil
function S.scene(scene,draw)
  local ids=require('render').sprites
  if not flame then flame={} for i=0,7 do flame[i]=ids['flame_'..i] end end
  local h,time=G.hero,G.time
  for _,m in ipairs(G.mobs) do
    local c=m.def
    if c.gloam and not m.dead and draw.visible(m) then
      -- Two eyes shine in the dark. They close for a moment.
      local k=1-(m.shown or 1)
      if k>.05 and not (m.slip and m.slip.s~='in') and (time+(m.hx or 0)*.37)%3.3>.13 then
        local x,y,z=head(m)
        local e=draw.temp()
        e.x,e.y,e.z,e.lift,e.sprite=m.x+x,m.y+y,m.z,(m.lift or 0)+z+1,ids.gloam_eyes
        e.scale,e.alpha=c.id=='gloam_daemon' and 1 or .72,floor(255*min(1,k*1.5))
        e.depth2=m.x+m.y+.6
        draw.push(e)
        draw.lamp(e.x,e.y,m.z+e.lift-10,eyes)
      end
    elseif c.id=='rime_fiend' and draw.visible(m) then
      -- The mist turns slowly around it. It is thin while the fiend melts, and a flame drives it away.
      local r,warm=S.CHILL+m.wide,S.warm(h)
      local a=(m.thaw or 0)>0 and 14 or 58
      for i=0,11 do
        local q=time*.35+i*pi/6
        local l=r*(.8+.18*sin(time*.9+i*2.1))
        local x,y=m.x+cos(q)*l,m.y+sin(q)*l
        local near=warm and sqrt((x-h.x)^2+(y-h.y)^2)<1.7
        if not near then
          local e=draw.temp()
          e.x,e.y,e.z,e.lift,e.sprite,e.tint,e.scale,e.alpha=x,y,World.z(x,y),3+2*sin(time*1.3+i),ids.halo,mist,.8+.18*sin(time+i*1.7),a
          e.depth2=x+y-.2
          draw.push(e)
        end
      end
    end
    if (m.burnT or 0)>0 and draw.visible(m) then glow[#glow+1]=m end
  end
  if (h.burnT or 0)>0 then glow[#glow+1]=h end
  -- Flames on each body that burns.
  for i=#glow,1,-1 do
    local m=glow[i]
    glow[i]=nil
    for j=0,3 do
      local a=j*1.7+time*.6
      local e=draw.temp()
      e.x,e.y,e.z=m.x+cos(a)*.2,m.y+sin(a)*.2,m.z
      e.lift,e.sprite,e.scale=(m.lift or 0)+3+j*6,flame[floor(time*12+j*3)%8],.62-.07*j
      e.depth2=m.x+m.y+.05+j*.01*(j%2==0 and 1 or -9)
      draw.push(e)
    end
    draw.lamp(m.x,m.y,m.z+8,fire)
  end
end
return S

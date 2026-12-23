-- The flight below a roof. The ash gryphon of The Hall of Wings carries the hero there and in The Hearth, and nowhere else.
-- It belongs to the hall: it is no steed of the stable, and it stays when the hero leaves the two levels.
-- hero.mount is the number of its row in X.mounts, hero.mountPet is nil, and hero.air is the height. Button R2 takes off and lands.
local S={}
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
S.HIGH,S.UP,S.DOWN=46,.8,.7 -- The height in pixels, and the seconds of the start and of the landing.
S.LONG,S.REST=18,22        -- In The Hearth the heat ends a flight after 18 seconds, and the steed needs 22 seconds of rest.

function S.game(G,kit,P)
  local C,K=P.rules.core,P.rules.court
  local World,X,q=C.World,require 'data',C.q
  local flag,set,hint=C.flag,C.set,C.hint
  S.state=nil              -- up, fly or down while the pair is in the air.
  S.t,S.time,S.rest=0,0,0
  local function riding() return G.hero.mount==P.mount end
  S.riding=riding
  -- True when the hero is so high that no blade from the ground reaches him.
  function S.up_there() return S.state~=nil and (G.hero.air or 0)>20 end
  local function ends()
    S.state=nil G.hero.air,G.hero.deep=nil,nil
  end
  C.fly={up=function() return S.state~=nil end,
    move=function(h,dx,dy)
      local ok=false
      if K.airy(h.x+dx,h.y,.34) then h.x,ok=h.x+dx,true end
      if K.airy(h.x,h.y+dy,.34) then h.y,ok=h.y+dy,true end
      return ok
    end}
  function S.free(e,work)
    local k=0
    work(.6,function()
      k=k+1
      G.sound('ff_link',e) G.burst(e.x,e.y,e.z+10,8,255,214,140,2)
      if k<3 then return true end
      set('steed',true)
      G.act(e,'roar',1.4) G.sound('ff_gryphon',e)
      G.say('The chain falls. The Ash Gryphon looks at the roof, and then at you.',C.GOLD)
      C.camp(5,'The straw is warm, and nothing pulls at a chain any more. You can rest here.')
      return false
    end,{still=true})
  end
  function S.up(e)
    local h=G.hero
    if h.load>h.maxLoad*1.2 then return G.say('It looks at your pack and sits down.',C.BAD) end
    C.leave(e)
    h.mount,h.mountPet,h.seat,h.sneak=P.mount,nil,nil,nil
    h.x,h.y=e.x,e.y h.z=World.z(h.x,h.y)
    h.vx,h.vy,h.pace,h.run=0,0,0,0
    S.fresh=true
    h.openX,h.openY=h.x,h.y
    G.sound('mount') G.focusT=0
    hint('ride','Button '..G.key('r2')..' takes off and lands. Press it while the steed stands still after a landing to get off.')
    G.act(h,'mount',.4)
  end
  -- The hero leaves the saddle. The steed stands beside him while he is on one of its two levels.
  local function stand(h)
    if (C.level==5 or C.level==6) and flag 'steed' then
      local x,y=G.place(h.x+.9,h.y-.9)
      -- A float goes away without it, so it flies back to its perch from there.
      if C.level==5 and (C.deck(x,y) or C.deck(h.x,h.y)) then x,y=q.perch.x+2.5,q.perch.y+1.5 end
      C.actor('gryphon_ash',x,y,{steed=true,shadow=3,fx=h.fx,fy=h.fy})
    end
  end
  G.on('dismount',function(h) if S.state then ends() local x,y=K.landing(h.x,h.y,.3) if not x then x,y=G.place(h.x,h.y) end h.x,h.y=x,y h.z=World.z(x,y) end if S.was then S.was=nil stand(h) end end)
  function S.takeoff()
    local h=G.hero
    if S.rest>0 and C.level==6 then G.say('Its wings smoke. It needs '..math.ceil(S.rest)..' seconds of rest.',C.BAD) G.sound('deny') return true end
    S.state,S.t,S.time,S.fresh='up',0,0,nil C.leave(h)
    G.act(h,'takeoff',S.UP,nil,{move=true}) G.sound('wing_large',h) G.burst(h.x,h.y,h.z+2,16,190,176,176,2,{up=20})
    return true
  end
  -- Land here, or say why not. force looks for the closest ground.
  function S.land(force)
    local h=G.hero
    local x,y=K.landing(h.x,h.y,.3)
    if not x and not force then G.say('No ground below you.',C.BAD) G.sound('deny') return true end
    if not x then x,y=G.place(h.x,h.y) end
    S.state,S.t,S.x0,S.y0,S.x1,S.y1,S.from='down',0,h.x,h.y,x,y,h.air or S.HIGH
    G.act(h,'land',S.DOWN,nil,{move=true})
    return true
  end
  X.mounts[P.mount].button=function(h)
    if h.seat then return false end
    if S.state=='up' or S.state=='down' then return true end
    if S.state=='fly' then return S.land() end
    -- A steed that stands still lets the hero down. Right after he mounts, it takes off from a stand too.
    if (C.level==5 or C.level==6) and (S.fresh or (h.pace or 0)>.6) then return S.takeoff() end
    return false
  end
  -- Nobody leaves the saddle in the air.
  local getOff=G.getOff
  function G.getOff(why)
    if S.state and why~='death' and why~='travel' then return true end
    return getOff(why)
  end
  local aloft=G.aloft
  -- Between two bodies in the air a blade reaches. Between the air and the ground it does not.
  function G.aloft(m)
    if S.up_there() then if m==G.hero then return true end return (m.air or 0)<=20 end
    return aloft(m)
  end
  -- A mark with the field ground stays on the floor, so it does not reach a rider in the air. blows.lua holds a plain slam back too.
  local hurt=G.hurt
  function G.hurt(t,amount,source,o)
    if t==G.hero and S.up_there() and o and (o.ground or o.low) then return 0 end
    return hurt(t,amount,source,o)
  end
  G.on('ff_level',function(l)
    if riding() and l~=5 and l~=6 then
      S.was=nil ends()
      G.hero.mount,G.hero.seat,G.hero.vx,G.hero.vy=nil,nil,nil,nil
      G.say('The Ash Gryphon does not leave its halls.')
    end
  end)
  G.on('ff_start',function()
    ends() S.t,S.time,S.rest,S.was=0,0,0,nil
    local h=G.hero
    h.air,h.deep=nil,nil
    if riding() then h.mount,h.seat=nil,nil end
  end)
  G.on('update',function(dt)
    local h=G.hero
    if S.rest>0 then S.rest=max(0,S.rest-dt) end
    if not riding() then if S.state then ends() end S.was=nil return end
    S.was=true
    if not S.state then return end
    S.t,S.time=S.t+dt,S.time+dt
    local sway=2.4*sin(G.time*2.6)
    if S.state=='up' then
      h.air=S.HIGH*min(1,S.t/S.UP)^.8
      if S.t>=S.UP then S.state='fly' end
    elseif S.state=='fly' then
      h.air=S.HIGH+sway
      S.flapT=(S.flapT or 0)-dt
      if S.flapT<=0 then S.flapT=.9 G.sound('wing_large',h) end
      if C.level==6 and S.time>S.LONG then
        S.rest=S.REST G.say('The heat burns its wings. It has to go down.',C.FIRE) S.land(true)
      elseif C.level==6 and S.time>S.LONG-4 and not S.told then S.told=true G.word(h,'Hot','ffb060') end
    else
      local u=min(1,S.t/S.DOWN)
      local k=u*u*(3-2*u)
      h.x,h.y=S.x0+(S.x1-S.x0)*k,S.y0+(S.y1-S.y0)*k h.z=World.z(h.x,h.y)
      h.air=max(0,S.from*(1-u^1.5))
      if u>=1 then ends() S.told=nil if C.level==6 and S.rest<=0 then S.rest=6 end G.sound('thump',h) G.burst(h.x,h.y,h.z+2,14,190,176,176,1.8,{up=18}) end
    end
    h.deep=h.air
  end)
end
return S

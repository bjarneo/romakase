-- The sown men. A row of teeth lies in the ground. It shakes when the hero comes close, and men in bronze grow from it.
-- They stand in a line behind their shields. A blow from the front does nothing against the line. A stone that falls between them makes
-- each man believe that the man beside him threw it, and they fight each other for 4 seconds.
-- The teeth, the armed men and the stone come from an old Greek tale. The line of shields and the bag of teeth are our own rules.
local S={}
local C=require 'more.greek.core'
local floor,min,max,abs,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
S.WAKE,S.SNEAK,S.STIR,S.GROW=4.4,2.2,1.5,1.7      -- The distances that wake a row, the time of the shaking teeth, and the time of the growth.
S.QUARREL,S.HEAR=4,2.3                            -- The time of a quarrel, and the distance of a stone that starts it.
S.AGAIN=1200                                      -- The seconds of play until new men grow from a row.
S.HELP,S.REST=40,480                              -- How long the men of the hero stay, and how long the bag needs for new teeth.
S.GAP=.98                                         -- The distance between two men in the line.
S.rows={}

local thrust={id='thrust',act='heavy',form='line',r=2.7,half=.34,time=.85,rest=.55,wait=4,far=2.8,dmg=1.8,push=.5,sound='greek_spear'}
local cast={id='spear',act='throw',form='line',r=8.5,half=.3,time=1.15,rest=.6,wait=7,near=3.2,far=8.5,dmg=1.9,push=.4,streak='arrow',sound='greek_spear',
  start=function(m) local q=m.deed.marks[1] if q then q.arrow=S.spear() end end}
local bash={id='bash',act='bash',form='cone',r=1.7,half=.8,time=.85,rest=.5,wait=6,far=1.7,dmg=1.2,push=1.6}
local sweep={id='sweep',act='sweep',form='cone',r=2.7,half=1.15,time=1.1,rest=.6,wait=6,far=2.6,cut=2,dmg=1.8,push=.8}
-- The spear that flies looks like the spear in the hand. It is a weapon model that lies in the air, as an arrow does.
function S.spear()
  if not S.look then S.look=require('models').look('lying',{weapon='spear',shape='sown_spear',metal=0xf4c868}) end
  return S.look
end

local function answers(l) return l[rnd(#l)] end
local blame={'Who was that?','You!','It was you!','That was my helmet!','He threw it!','Say that again!','I saw you!','Traitor!'}

function S.data(X,kit)
  kit.mob('sown_man','Sown Man',48,8,14,8,2.6,1.4,1.9,10,6,'foe',{size=2,dry=true,sheds={'stone',0x9a7048},voice='sown',sounds='greek',gear=.07,carries={'sown_spear'},drops={{'sown_tooth',1,1,.35}},xp=20})
  kit.mob('sown_captain','Sown Captain',150,13,20,11,2.6,1.5,2,11,40,'foe',{size=2,dry=true,sheds={'stone',0x9a7048},voice='sown',pitch=.9,sounds='greek',gear=.5,carries={'sown_spear','tooth_shield'},drops={{'sown_tooth',1,2}},xp=64})
  X.creatures.sown_man.deeds={thrust,cast,bash}
  X.creatures.sown_captain.deeds={thrust,cast,bash,sweep}
  X.items.tooth_bag.use=function(it,h) return S.sow(it,h) end
end

function S.game(G,kit)
  local World,X=C.World,C.X
  local P=C.P
  for i,q in ipairs(P.teeth) do
    -- The row lies across the side that it looks to.
    local l=sqrt(q.dx^2+q.dy^2)
    local fx,fy=q.dx/l,q.dy/l
    S.rows[i]={key='teeth'..i,x=q.x+.5,y=q.y+.5,n=q.n,captain=q.captain,fx=fx,fy=fy,state='sleep',men={},t=0,shake=0}
  end
  function S.ready(r) return G.hero.play>=(C.flag(r.key) or 0) end
  -- The place of the man i in a line with n men around x,y that looks to fx,fy.
  local function slot(x,y,fx,fy,i,n) local k=(i-(n+1)/2)*S.GAP return x-fy*k,y+fx*k end
  S.slot=slot
  local function grow(id,x,y,fx,fy,o)
    local u,v=G.place(x,y)
    if (u-x)^2+(v-y)^2<1 and World.clear(x,y,.26) then u,v=x,y end
    local m=G.spawn(id,u,v,o)
    m.fx,m.fy=fx,fy
    m.bornT=S.GROW+rnd()*.35
    G.act(m,'sprout',m.bornT)
    G.burst(u,v,World.z(u,v)+4,8,150,112,72,1.8,S.soil)
    return m
  end
  S.soil={up=40,life=.7}
  function S.sprout(r)
    r.state,r.men,r.quarrel,r.wait='up',{},nil,1.2
    for i=1,r.n do
      local x,y=slot(r.x,r.y,r.fx,r.fy,i,r.n)
      local m=grow(r.captain and i==floor((r.n+1)/2) and 'sown_captain' or 'sown_man',x,y,r.fx,r.fy,{sownRow=r,target=G.hero,alert=20})
      r.men[i]=m
    end
    r.cx,r.cy,r.dx,r.dy=r.x,r.y,r.fx,r.fy
    G.sound('greek_grow',r) G.shake=min(1,G.shake+.2)
  end
  local function shut(r,back) r.state,r.men,r.quarrel='sleep',{},nil if back then C.set(r.key,floor(G.hero.play+back)) end end
  S.shut=shut
  -- A stone falls between the men.
  function S.stone(x,y)
    local h=G.hero
    for _,r in ipairs(S.rows) do if r.state=='up' and not r.quarrel then
      local near
      for _,m in ipairs(r.men) do if not m.dead and (m.x-x)^2+(m.y-y)^2<S.HEAR^2 then near=true end end
      local live=0 for _,m in ipairs(r.men) do if not m.dead then live=live+1 end end
      if near and live>1 then
        r.quarrel=S.QUARREL r.talkT=0
        for _,m in ipairs(r.men) do if not m.dead then
          if m.deed then G.stopDeed(m) end
          m.wind,m.tagged,m.pose=nil,G.time,0
          m.rowT=.35+rnd()*.5
        end end
        for k,m in ipairs(r.men) do if k<3 and not m.dead then G.voice(m,'call',1,true) end end
        C.once('know_sown','A stone fell, and each of them thinks that the next man threw it.')
        C.set('quarrels',(C.flag 'quarrels' or 0)+1)
        return true
      end
    end end
  end
  G.on('stone',function(x,y,s) if S.stone(x,y) then s.used=true end end)

  -- The fight between the men.
  local function partner(r,m)
    local best,q=1e9
    for _,e in ipairs(r.men) do if e~=m and not e.dead then local d=C.far(e,m) if d<best then best,q=d,e end end end
    return q
  end
  local function quarrel(r,dt)
    r.quarrel=r.quarrel-dt
    r.talkT=r.talkT-dt
    if r.talkT<=0 then r.talkT=.7 local m=r.men[rnd(#r.men)] if not m.dead then kit.speak(m,answers(blame)) end end
    for _,m in ipairs(r.men) do if not m.dead and not (m.bornT) and (m.stun or 0)<=0 then
      local q=partner(r,m)
      if q then
        G.face(m,q.x,q.y)
        if C.far(m,q)>1.35 then m.hold=nil kit.walk(m,q.x-m.x,q.y-m.y,m.def.speed,dt)
        else
          m.hold='quarrel'
          m.rowT=m.rowT-dt
          if m.rowT<=0 then
            m.rowT=.75+rnd()*.3
            G.hurt(q,m.def.id=='sown_captain' and 15 or 9,m,{pure=true})
            G.sound('greek_clang',q,.8,.9+rnd()*.3)
          end
        end
      end
    end end
    if r.quarrel<=0 then r.quarrel=nil r.wait=1.4 for _,m in ipairs(r.men) do m.hold,m.target=nil,G.hero end end
  end
  -- The line. It turns slowly, so a hero who runs around it comes to its open side.
  local function march(r,dt)
    local h=G.hero
    local n,cx,cy=0,0,0
    for _,m in ipairs(r.men) do if not m.dead then n=n+1 cx,cy=cx+m.x,cy+m.y end end
    if n==0 then return end
    cx,cy=cx/n,cy/n
    local dx,dy=h.x-cx,h.y-cy
    local d=sqrt(dx*dx+dy*dy)
    local hunt=not h.shade and not h.under and d<(h.sneak and 6 or 15) and h.y>=0
    if hunt then r.seen=G.time end
    -- A hero who leaves is out of their orders. They go back into the ground.
    if not hunt and G.time-(r.seen or G.time)>6 then
      for _,m in ipairs(r.men) do if not m.dead then G.burst(m.x,m.y,m.z+4,14,150,112,72,1.8,S.soil) C.remove(m) end end
      shut(r) return
    end
    if hunt and d>.1 then
      local e=r.turn or {fx=r.dx,fy=r.dy} r.turn=e e.fx,e.fy,e.x,e.y=r.dx,r.dy,0,0
      C.turn(e,dx,dy,n>4 and .8 or 1.05,dt)
      r.dx,r.dy=e.fx,e.fy
    end
    -- The middle of the line walks to the reach of the spears.
    local want=2.15
    local gap=(h.x-r.cx)*r.dx+(h.y-r.cy)*r.dy
    if hunt then
      local step=max(-1.6*dt,min(2.1*dt,gap-want))
      -- The line also moves to the side, but slowly.
      local side=-(h.x-r.cx)*r.dy+(h.y-r.cy)*r.dx
      local s=max(-.8*dt,min(.8*dt,side))
      local x,y=r.cx+r.dx*step-r.dy*s,r.cy+r.dy*step+r.dx*s
      if World.sight(cx,cy,x,y) and World.clear(x,y,.2) then r.cx,r.cy=x,y end
      if (r.cx-cx)^2+(r.cy-cy)^2>4 then r.cx,r.cy=cx,cy end
    end
    r.wait=(r.wait or 0)-dt
    local k,first,firstD=0,nil,1e9
    for _,m in ipairs(r.men) do if not m.dead then
      k=k+1
      m.target=hunt and h or nil
      if not m.bornT and not m.deed and (m.stun or 0)<=0 and (m.pose or 0)<=0 then
        local x,y=slot(r.cx,r.cy,r.dx,r.dy,k,n)
        local e=sqrt((x-m.x)^2+(y-m.y)^2)
        if e>(m.hold=='wall' and .45 or .18) and World.clear(x,y,.26) and World.sight(m.x,m.y,x,y) then
          -- They keep the shields before them while they walk.
          m.hold=nil
          kit.walk(m,x-m.x,y-m.y,min(e/dt,hunt and 2.9 or 1.6),dt)
          m.fx,m.fy=r.dx,r.dy
        else
          m.hold=hunt and 'wall' or nil
          m.fx,m.fy=r.dx,r.dy
          if hunt then local q=C.far(m,h) if q<firstD then first,firstD=m,q end end
        end
      end
    end end
    if hunt and r.wait<=0 and first and World.sight(first.x,first.y,h.x,h.y) then
      firstD=sqrt(firstD)
      local row
      if firstD<1.5 and C.front(first,h.x,h.y)>.2 then row=first.def.id=='sown_captain' and rnd()<.5 and sweep or bash
      elseif firstD<2.8 and C.front(first,h.x,h.y)>.2 then row=thrust
      elseif firstD<8 and firstD>3.2 and C.front(first,h.x,h.y)>.6 then row=cast end
      if row then
        first.hold=nil
        G.startDeed(first,row,h,firstD)
        r.wait=(row==cast and 2 or 1.15)+rnd()*.7
        -- In a long line two spears come, one after the other.
        if n>4 and row==thrust then r.wait=.6 end
      else r.wait=.2 end
    end
  end
  G.on('update',function(dt)
    local h=G.hero
    for i=1,#S.rows do
      local r=S.rows[i]
      local d=(r.x-h.x)^2+(r.y-h.y)^2
      if r.state=='sleep' then
        r.shake=0
        if d<(h.sneak and S.SNEAK or S.WAKE)^2 and not (h.shade or h.under or C.high(h)) and S.ready(r) and World.sight(r.x,r.y,h.x,h.y) then
          r.state,r.t='stir',S.STIR
          G.sound('greek_teeth',r)
          C.once('seen_teeth','The teeth in the ground shake. Something under them wants to stand up.','ffb46a')
          C.set('seen_sown',true)
        end
      elseif r.state=='stir' then
        r.t=r.t-dt r.shake=1-r.t/S.STIR
        if rnd()<dt*16 then local x,y=slot(r.x,r.y,r.fx,r.fy,rnd(r.n),r.n) G.burst(x,y,World.z(x,y)+2,1,170,130,84,1.1,S.soil) end
        if r.t<=0 then S.sprout(r) end
      else
        -- The realm takes creatures away when the hero travels.
        local live=0
        for k=#r.men,1,-1 do local m=r.men[k] if m.gone then table.remove(r.men,k) elseif not m.dead then live=live+1 end end
        if live==0 then
          local fell=false for _,m in ipairs(r.men) do if m.dead then fell=true end end
          shut(r,fell and S.AGAIN or nil)
        elseif r.quarrel then quarrel(r,dt)
        else march(r,dt) end
      end
    end
  end)

  -- The rules of one man ------------------------------------------------------------------
  local function update(m,dt)
    if m.bornT then m.bornT=m.bornT-dt if m.bornT<=0 then m.bornT=nil end return true end
    -- The line moves its men. A man of the hero, and one that stands alone, fights as each other creature does.
    if m.sownRow then return true end
    if m.blockT and G.time>m.blockT then m.blockT=nil end
    return false
  end
  -- A man in the line hides behind his shield. His side, his back and the moment of his own blow are open. A spell burns through a part.
  local function harm(m,amount,source,o)
    if m.bornT then return C.stop(o) end
    local r=m.sownRow
    if not r or r.quarrel or m.hold~='wall' or not source or source==m then return amount end
    if C.front(m,source.x,source.y)<.3 then return amount*1.25 end
    if o and o.magic then return amount*.5 end
    if G.time>(m.clangT or 0) then
      m.clangT=G.time+.35
      G.word(m,'Shield','e0b45c') G.sound('greek_clang',m)
      G.burst(m.x+m.fx*.4,m.y+m.fy*.4,m.z+16,5,255,220,140,2)
      if source==G.hero then
        S.clangs=(S.clangs or 0)+1
        if S.clangs==5 and not C.flag 'know_sown' then G.say('The shields hold each blow from the front. They look at you, and never at each other.',C.PALE) end
      end
    end
    return C.stop(o)
  end
  for _,id in ipairs{'sown_man','sown_captain'} do local c=X.creatures[id] c.update,c.harm=update,harm end
  G.on('kill',function(m,_,mine)
    if m.mob~='sown_captain' or not mine or C.flag 'bag' then return end
    -- The first captain has the bag of the man who sowed him.
    C.set('bag',1) S.bag={x=m.x,y=m.y}
  end)
  G.on('update',function()
    local q=S.bag
    if not q then return end
    S.bag=nil
    for _,b in ipairs(G.bodies) do if b.name=='Sown Captain' and b.x==q.x and b.y==q.y and #b.items<12 then b.items[#b.items+1]=G.item('tooth_bag') b.t=600 return end end
    C.trove(q.x,q.y,'A small bag',{G.item('tooth_bag')})
  end)

  -- The bag of teeth ------------------------------------------------------------------------
  function S.sow(it,h)
    local wait=(C.flag 'sowT' or 0)-h.play
    if wait>0 then G.say('The bag is empty. New teeth grow in '..G.span(wait)..'.',C.BAD) G.sound('deny') return false end
    if h.boat or h.mount or C.ride then G.say('Teeth need ground below your feet.',C.BAD) G.sound('deny') return false end
    C.set('sowT',floor(h.play+S.REST))
    G.act(h,'throw',.7,.3)
    for i=1,3 do
      local x,y=slot(h.x+h.fx*1.7,h.y+h.fy*1.7,h.fx,h.fy,i,3)
      local m=grow('sown_man',x,y,h.fx,h.fy,{side='ally',fighter=true,summon=S.HELP,follow=true,name='Your Sown Man',look=G.look('greek_helper')})
      -- They fight as well as a good soldier.
      m.hp,m.max=80,80
    end
    G.sound('greek_grow',h)
    G.say('Three men stand up. They look at you, and then they look for your foe.',C.GOLD)
    C.once('sowed')
    return true
  end
end
function S.fresh() S.clangs=0 S.bag=nil for _,r in ipairs(S.rows) do r.state,r.men,r.quarrel,r.shake='sleep',{},nil,0 end end
return S

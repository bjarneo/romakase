-- Norn: an open realm seen from above. Thornkeep is the castle of the Hollow King, and it was the first name of the game. This file holds input, the camera and the screens.
local g=love.graphics
local fs=love.filesystem
local D,X,World=require 'defs',require 'data',require 'world'
local R,G,M,H,A,U,F,Motion,Stage,Meter
local floor,min,max,abs,sin=math.floor,math.min,math.max,math.abs,math.sin
local LAND=D.LAND
local mode='title'
local canvas,zoom,ox,oy,density=nil,1,0,0,1
local pad
local held,repeatT={},0
local ways={'up','down','left','right'}
local clock,stale,wake=0,true,2
local title={sel=1}
local creation

-- Input --------------------------------------------------------------------
local keymap={z='a',x='b',s='x',c='y',a='l1',d='r1',q='l2',e='r2',p='start',['return']='start',tab='back',up='up',down='down',left='left',right='right',space='a'}
local padmap={a='a',b='b',x='x',y='y',leftshoulder='l1',rightshoulder='r1',start='start',back='back',dpup='up',dpdown='down',dpleft='left',dpright='right'}
local function connected() return pad and pad:isConnected() and pad:isGamepad() end
local function axes()
  local k=love.keyboard.isDown
  local x=(k('right') and 1 or 0)-(k('left') and 1 or 0)
  local y=(k('down') and 1 or 0)-(k('up') and 1 or 0)
  if connected() then
    if x==0 and y==0 then
      x=(pad:isGamepadDown('dpright') and 1 or 0)-(pad:isGamepadDown('dpleft') and 1 or 0)
      y=(pad:isGamepadDown('dpdown') and 1 or 0)-(pad:isGamepadDown('dpup') and 1 or 0)
      -- A diagonal on the D-pad follows the tiles, which are twice as wide as they are high.
      if x~=0 and y~=0 then return x,y*.5 end
      if x==0 and y==0 then local a,b=pad:getGamepadAxis('leftx'),pad:getGamepadAxis('lefty') if a*a+b*b>.1 then return a,b end end
    end
  end
  if x~=0 and y~=0 then y=y*.5 end
  return x,y
end
local function playing() return mode=='play' end
local function setScreen()
  local w,h=g.getDimensions()
  zoom=max(1,min(floor(h/240),floor(w/320)))
  -- A new window mode clears the page of figures.
  Stage.reset()
  -- A very wide window needs a larger zoom to limit the work for one frame.
  while floor(w/zoom)>640 do zoom=zoom+1 end
  local vw,vh=floor(w/zoom),floor(h/zoom)
  ox,oy=floor((w-vw*zoom)/2),floor((h-vh*zoom)/2)
  local pixels=min(zoom,2)
  U.dot=max(1,floor(zoom/2))
  if canvas and density==pixels and U.w==vw and U.h==vh then return end
  if canvas then canvas:release() end
  density=pixels
  R.density=density
  canvas=g.newCanvas(vw*density,vh*density)
  canvas:setFilter('nearest','nearest')
  R.resize(vw,vh)
  U.w,U.h=vw,vh
  stale=true
end

-- Scene ---------------------------------------------------------------------
local list,count={},0
local scene={list=list,particles={},lights={},glows={},ambient={1,1,1},time=0,lampPower=0,count=0}
local extra,extras={},0
local veil=1
local cam={}
local Lean=require 'lean'
local function push(e)
  -- A pack can draw a figure as a part of something larger, such as a person on a ship.
  if G.carry and G.carry(e) then return end
  count=count+1 list[count]=e e.depth=e.depth2 or e.x+e.y
end
local function temp()
  extras=extras+1
  local e=extra[extras]
  if not e then e={} extra[extras]=e else for k in pairs(e) do e[k]=nil end end
  return e
end
local lamps,lampCount={},0
local draw                 -- The functions that a pack needs to add pictures to the scene.
local function lamp(x,y,z,l) lampCount=lampCount+1 local q=lamps[lampCount] or {} lamps[lampCount]=q q.x,q.y,q.z,q.l=x,y,z,l scene.lights[lampCount]=q end
local bolts={bolt_fire={255,140,60,56},bolt_frost={130,210,255,56},bolt_venom={140,230,90,48},bolt_star={255,235,170,56}}
local glow,lantern={255,214,160,72},{255,226,170,118}
local deepglow={255,220,176,100}
local red,yellow,mark={255,90,90},{255,220,90},{160,220,110}
local function sortList()
  -- The order changes little between two frames, so an insertion sort is quick.
  for i=2,count do
    local e=list[i]
    local d=e.depth
    local j=i-1
    while j>0 and list[j].depth>d do list[j+1]=list[j] j=j-1 end
    list[j+1]=e
  end
end
-- The view plus a margin. A large figure needs more room, because it spreads its wings and raises its head.
local function visible(e)
  local x,y=(e.x-e.y)*16-scene.camx,(e.x+e.y)*8-(e.z or 0)-scene.camy
  -- A tree that falls lies on its side.
  local look,wide,top=e.look,e.topple and 120 or 60,110
  if type(look)=='table' and look.tall then wide,top=max(wide,look.wide*3,look.tall*1.2),max(top,look.tall*1.7+(e.lift or 0)+(e.drop or 0)) end
  return abs(x)<R.w/2+wide and y>-R.h/2-110 and y<R.h/2+top
end
draw={push=push,temp=temp,lamp=lamp,visible=visible}
local float={255,80,70}
local Marks,Models=require 'marks',require 'models'
-- The light of a mark in the night. It grows until the blow, and it goes out with the trace.
local function shine(q)
  local l,c=q.lit,q.look.lamp
  if not l then l={0,0,0,0,fire=q.kind=='fire' or q.kind=='storm'} q.lit=l end
  -- The blow is a short flash, and then a weak light stays for a moment.
  local k=q.age<0 and .7+.4*(1-max(0,q.t)/q.time) or max(0,1-q.age/.8)*(.85+max(0,1-q.age/.16))
  k=k*q.strength
  if k<.03 then return end
  l[1],l[2],l[3]=c[1]*k,c[2]*k,c[3]*k
  if q.n<2 then
    l[4]=q.r*46+30
    lamp(q.x,q.y,World.z(q.x,q.y)-6,l)
  else
    -- Lamps along the way light a cone or a line. Their light overlaps, so each one is weaker.
    local wide=q.n==2 and q.r*min(1,q.half)*.7 or q.half
    local count=q.n==2 and 2 or min(6,1+floor(q.r/1.8))
    k=q.n==2 and .75 or count>1 and .6 or 1
    l[1],l[2],l[3]=l[1]*k,l[2]*k,l[3]*k
    l[4]=wide*42+44
    for i=1,count do
      local p=q.r*(i-.35)/count
      local x,y=q.x+q.dx*p,q.y+q.dy*p
      lamp(x,y,World.z(x,y)-6,l)
    end
  end
end
-- The shapes that rise from the ground at a blow.
local shapes
-- The tint of a shape that holds heat is the number of its kind. The shader then finds the colours.
local tone={} for _,k in ipairs(Marks.kinds) do tone[k.name]={k.n,0,0} end
-- Bolts of magic are burning balls with a tail.
local orbs={bolt_fire='fire',bolt_frost='frost',bolt_venom='venom',bolt_star='holy',bolt_gloam='shadow'}
local function orb(x,y,lift,kind,scale,alpha,frame)
  local e=temp()
  e.x,e.y,e.z,e.lift=x,y,World.z(x,y),lift
  e.sprite,e.tint,e.scale,e.alpha=shapes.ball[frame%4+1],tone[kind],scale,alpha
  push(e)
  return e
end
-- A pack draws its own streams of fire with it.
function draw.orb(...) scene.sheet=true return orb(...) end
-- A breath goes from the mouth over its cone. It starts before the blow, so that it comes to the end of the cone in time.
-- t is the time since its start. A round mark has no cone. Its shot flies on its own way and needs no stream.
local BREATH=Marks.BREATH
local function showBreath(q,t)
  local s,near=q.source,min(q.r*.5,q.breath[1])
  local a=s.figure
  local x,y,high=q.dx*near,q.dy*near,q.breath[2]
  -- Some body plans know the place of the mouth in the pose on the screen. The stream then follows the head.
  if Models.mouth and a then
    local u,v,z=Models.mouth(a.look,a.angle,a.pose)
    local k=a.look.grown or 1
    if u then x,y,high=u*k,v*k,z*k end
  end
  x,y,high=s.x+x,s.y+y,high+(s.lift or 0)
  -- The breath along a line keeps the width of the line.
  local wide,size=q.half,.3+q.r*.16
  if q.n==3 then wide,size=q.half/q.r*1.15,.3+q.half*.7 end
  for i=1,30 do
    local p=(t-i*.014)/.36
    if p>0 and p<1 then
      -- The stream is dense in the middle and thin at its sides.
      local u=i*.618034%1*2-1
      local side=u*abs(u)^.4*wide*.86
      local c,s=math.cos(side),sin(side)
      local far,k=q.r*(.84+.16*(i*.37%1)),p^.85
      orb(x+(q.x+(q.dx*c-q.dy*s)*far-x)*k,y+(q.y+(q.dy*c+q.dx*s)*far-y)*k,high*(1-p)+9*p,q.kind,.42+p*size,floor(240*min(1,(1-p)*2.8)),floor(t*20)+i)
    end
  end
end
-- An arrow falls on its place in t seconds.
local function arrow(s,t)
  local e=temp()
  e.x,e.y,e.z,e.sprite,e.lift=s.x,s.y,s.z,R.sprites.mark_arrow_1,t*820
  push(e)
end
local function variants(name,n) local t={} for i=1,n do t[i]=R.sprites[name..i] end return t end
local function showBlow(q)
  local k=q.look
  local kind=q.shape or k.shape
  for i=1,#q.shapes do
    local s=q.shapes[i]
    local t,up=q.age-s.late,kind=='dart' and 2 or k.up
    if kind=='dart' and t<=0 then arrow(s,-t) end
    if t>0 and t<up then
      local list=shapes[kind]
      local e=temp()
      e.x,e.y,e.z,e.scale=s.x,s.y,s.z,s.size
      if kind=='dart' then e.sprite=list[s.v%#list+1] e.alpha=floor(255*min(1,(up-t)/.3)) e.scale=1
      elseif kind=='splash' then e.sprite=list[min(8,1+floor(t/up*8))] e.tint=tone[q.kind]
      elseif kind=='blaze' then e.sprite=list[(floor(G.time*14)+s.v*3)%8+1] e.rise=min(1,t/.1) e.scale=s.size*1.15*min(1,(up-t)/.3) e.tint=k.hot
      elseif kind=='flash' then e.sprite=list[(s.v+floor(t*28))%3+1] e.alpha=floor(255*min(1,2-2*t/up)) e.scale=1
      elseif kind=='shade' then e.sprite=list[(floor(t*13)+s.v)%4+1] e.grow=min(1,.2+t/.15) e.alpha=floor(240*min(1,(up-t)/.35)) e.scale=s.size*(1+.25*t/up)
      elseif kind=='beam' then e.sprite=list[1] e.tint=k.hot e.alpha=floor(230*min(1,t/.08)*min(1,(up-t)/.45)) e.scale=.7+.5*t/up
      else
        e.sprite=list[s.v%#list+1]
        e.rise=min(1,t/.08)*min(1,(up-t)/.22)
      end
      e.flip=s.v%2==0
      push(e)
    end
  end
end
-- What flies to a mark before its blow.
local ember,rime={255,150,96},{160,220,255}
local function showFlight(q)
  if q.shape=='dart' then
    -- Arrows go up from the bow and fall on the mark.
    local since=q.from.t-q.t
    if since<.3 and q.cast=='arrows' then
      for i=1,5 do
        local t=since-i*.025
        if t>0 then
          local e=temp()
          e.x,e.y,e.sprite=q.from.x+(q.x-q.from.x)*t*.5+(i-3)*.12,q.from.y+(q.y-q.from.y)*t*.5+i%2*.2,R.sprites.mark_arrow_1
          e.z,e.lift,e.over=World.z(q.from.x,q.from.y),28+t*760,true
          push(e)
        end
      end
    end
    for i=1,q.shapes and #q.shapes or 0 do
      local s=q.shapes[i]
      if q.t+s.late<.26 then arrow(s,q.t+s.late) end
    end
    return
  end
  local x,y,high,u=Marks.flight(q)
  if q.cast=='rock' then
    local e=temp()
    e.x,e.y,e.z,e.lift=x,y,World.z(x,y),high
    -- A deed can throw a rock of its own: q.thrown is a list of 8 pictures.
    e.sprite,e.shadow=(q.thrown or shapes.rock)[floor(u*11)%8+1],2
    e.tint=q.kind=='fire' and ember or q.kind=='frost' and rime or nil
    e.scale=.55+q.r*.32
    push(e)
  else
    local size,frame=.55+q.r*.16,floor(G.time*16)
    orb(x,y,high,q.kind,size,255,frame).shadow=1
  end
  if q.kind~='slam' then local l=q.lit if l then lamp(x,y,World.z(x,y)+high,l) end end
end
-- Turn the picture of a shot into a burning ball with a tail.
local function showBolt(e,s)
  local kind,frame=orbs[s.sprite],floor(G.time*20)
  for i=3,1,-1 do orb(s.x-s.dx*i*.17,s.y-s.dy*i*.17,14+(s.up or 0),kind,.5-i*.09,210-i*45,frame+i) end
  e.sprite,e.tint,e.scale=shapes.ball[frame%4+1],tone[kind],.58
  push(e)
  scene.sheet=true
end
-- Show what holds the feet of a body.
local function bound(e)
  if (e.root or 0)<=0 then e.bind=nil return end
  local b=temp()
  local size=e.def and (e.def.size or 2) or e.mount and 3 or 2
  b.x,b.y,b.z,b.sprite=e.x+.04,e.y+.04,e.z,shapes.bind[e.bind] or R.sprites[e.bind]
  b.scale,b.rise=size>3 and 1.9 or size>2 and 1.4 or 1,min(1,e.root/.2)
  push(b)
  scene.sheet=true
end
local function follow(dt)
  -- G.eye is a place that the camera follows in place of the hero.
  -- A pack can look up from the hero: G.lookUp is the height in pixels.
  local h=G.eye or G.hero
  local wantX,wantY=(h.x-h.y)*16,(h.x+h.y)*8-h.z-14-(G.eye and 0 or G.lookUp or 0)
  -- In a flight, the camera looks at the middle between the flyer and the ground below him. The ground is smooth there, so a hill does not shake it.
  local W=h.wings
  if W then wantY=(h.x+h.y)*8-(W.gz+W.alt)/2-14 end
  if dt>0 then Lean.update(dt,h,G.boss,G.target,R.w,R.h) R.thin(G.hero,G.mobs,dt) end
  -- A rider is fast, so the camera looks ahead of him. He sees about a third more of his way.
  local far,high=0,0
  if h.mount and (h.pace or 0)>2 then
    local side,low=60,38
    -- The rider in the air is close to the upper edge, so the camera looks only a little below him.
    if W then side=R.w*.16 low=max(10,R.h/2-94+(96-min(96,h.air or 0))*.5) end
    far,high=max(-side,min(side,(h.vx-h.vy)*4.8)),max(-(W and 52 or 38),min(low,(h.vx+h.vy)*2.6))
  end
  if G.jump or not cam.x then
    cam.x,cam.y,cam.lagX,cam.lagY,cam.aheadX,cam.aheadY=wantX,wantY,0,0,0,0
    G.jump=nil
    Lean.reset()
  elseif dt>0 then
    local slow=1-math.exp(-2.4*dt)
    cam.aheadX,cam.aheadY=cam.aheadX+(far-cam.aheadX)*slow,cam.aheadY+(high-cam.aheadY)*slow
    -- Integrate the follow distance for a moving target over this time step.
    local decay=math.exp(-10*dt)
    local k=(1-decay)/(10*dt)
    cam.lagX=cam.lagX*decay+(wantX-cam.x)*k
    cam.lagY=cam.lagY*decay+(wantY-cam.y)*k
    cam.x,cam.y=wantX,wantY
  end
end
-- Move the pose of a figure on and ask for its picture. A crowd shares the work, so its steps are coarser.
local CROWD=24
local figures,detail=0,32
local function figure(e,look,now)
  figures=figures+1
  local a=e.figure
  -- In a large crowd, a pose can rest for one frame while the second core draws the last one. The next pose makes up for the time.
  if detail==CROWD and a and a.look==look and not e.hero and Stage.rests(a) then a.beat,a.wing=false,false
  else a=Motion.update(e,look,now,detail) end
  Stage.show(a,e.hero and 'soon')
end
-- Show the shot s as an arrow that points along its path. It is a body in the air, so it makes no steps. It does not count for the detail of the figures.
local function showArrow(e,s)
  if not s.arrow then s.arrow=H.arrow(s) s.light=s.light or s.arrow.light end
  e.look,e.fx,e.fy,e.body,e.air,e.figure=s.arrow,s.dx,s.dy,true,true,s.figure
  Stage.show(Motion.update(e,s.arrow,G.time))
  s.figure=e.figure
end
-- The light of a creature is out while it sleeps. It comes up in half a second when the creature wakes, and it goes out as slowly.
-- m.lit is its strength while it changes, and m.glow is the table of the creature for a light that is not at full strength.
local function kindle(m,l)
  local seen=m.litT
  m.litT=G.time
  if not (m.asleep or m.lit) then return l end
  local k,step=m.lit or seen and 1 or 0,(G.time-(seen or G.time))*2
  k=m.asleep and max(0,k-step) or min(1,k+step)
  m.lit=k<1 and k or nil
  if k>=1 then return l elseif k<=0 then return end
  local q=m.glow or {}
  m.glow=q
  q[1],q[2],q[3],q[4],q.fire=l[1]*k,l[2]*k,l[3]*k,l[4]*(.6+.4*k),l.fire
  return q
end
local function buildScene()
  local h=G.hero
  count,extras,lampCount=0,0,0
  local ids=R.sprites
  detail,figures=figures<=7 and 48 or figures<=14 and 32 or CROWD,0
  Stage.begin()
  if G.jump then follow(0) end
  scene.x,scene.y,scene.time=h.x,h.y,G.time
  local shake=G.shake*G.shake*3
  scene.camx,scene.camy=cam.x-cam.lagX+cam.aheadX+sin(G.time*43)*shake+Lean.x,cam.y-cam.lagY+cam.aheadY+sin(G.time*32)*shake+Lean.y
  local here=World.at(h.x,h.y)
  -- A hero in the air is above the roofs, and no house opens below him.
  scene.inside=G.inside()
  if h.shade then h.alpha=130 elseif h.sneak then h.alpha=150 else h.alpha=nil end
  -- air is the height of a flight in pixels, and hop is the height of a jump.
  h.lift=(h.boat and 3 or 0)+(h.air or 0)+(h.hop or 0)
  h.shadow=not (h.boat or h.wings and (h.air or 0)>0) and (h.mount and 3 or 2) or nil
  if h.boat then local b=temp() b.x,b.y,b.z,b.sprite,b.shadow,b.flip=h.x-.01,h.y-.01,h.z+sin(G.time*2),ids[h.hull] or ids.boat,4,h.hullFlip push(b) end
  figure(h,H.look(h),G.time)
  -- The sound of a step follows the feet.
  if h.figure.beat and not h.boat and not h.shade then G.sound(h.mount and (X.mounts[h.mount].step or 'hoof') or 'step') elseif h.figure.wing then if h.wings then G.wingbeat(h) else G.sound('wing_large') end end
  push(h)
  scene.hero=(not h.boat and not h.wings and scene.inside==0) and h or nil
  scene.sheet=nil
  if h.bind and not h.shade then bound(h) end
  local target,focus=G.target,G.focus
  for _,m in ipairs(G.mobs) do
    if not m.under and visible(m) then
      -- A person inside a closed building stays out of sight.
      local b=World.build[World.at(m.x,m.y)]
      if b==0 or b==scene.inside then
        m.ring=m==target and red or focus and focus.mob==m and yellow or nil
        m.bar=m~=target and m~=G.boss and m.hp<m.max and not m.yield and (not m.npc or m.fighter) and m.hp/m.max or nil
        m.lift=(m.def.fly or 0)+(m.air or 0)+(m.hop or 0)
        if m.broad then
          -- The ring and the shadow of a large body are an entry of their own. It starts at the far edge of the shadow.
          local e=temp()
          e.x,e.y,e.z,e.r,e.spread,e.lift,e.alpha,e.ring,e.metal,e.heat=m.x,m.y,m.z,m.broad+.2,m.broad*1.2+.1,m.lift,m.alpha,m.ring,m.metal,m.heat
          e.of,e.depth2,m.ring=m,m.x+m.y-e.spread*1.42,nil
          push(e)
        end
        figure(m,m.look,G.time)
        if m.figure.beat or m.figure.wing then G.tread(m) end
        push(m)
        if m.metal then lamp(m.x,m.y,m.z+4,m.metal.glow) end
        if m.bind then bound(m) end
        local light=G.lampOf(m)
        if light then light=kindle(m,light) if light then lamp(m.x,m.y,m.z+((m.def.light or m.look.light) and 10 or 12)+(m.air or 0),light) end end
      end
    elseif (m.def.size or 2)>4 and (m.moving or 0)>0 then G.tread(m,true) end
  end
  for _,b in ipairs(G.bodies) do
    if not b.hidden and visible(b) then
      -- One arrow on the ground is an arrow that missed. The place gives its direction. It is not a dead body, so no creature can raise it.
      if b.icon=='i_arrows' and b.items[1] and b.items[1].n==1 then
        local a=(b.x*5+b.y*3)%6.28
        b.look,b.icon,b.raised,b.fx,b.fy=H.arrow(),nil,true,math.cos(a),math.sin(a)
      end
      if b.look then
        if b.look==true then b.look=H.fallen(h) end
        figure(b,b.look,G.time)
        if b.look.light then lamp(b.x,b.y,b.z+3,b.look.light) end
      end
      if b.icon then b.sprite,b.scale=ids[b.icon] or ids.i_bundle,.7 elseif b.thing then b.sprite=ids[b.thing] end
      b.ring=focus and focus.body==b and yellow or nil
      b.depth2=b.x+b.y-.3
      push(b)
    end
  end
  for _,f in ipairs(G.falls) do if visible(f) then push(f) end end
  for _,s in ipairs(G.shots) do
    local e=temp()
    e.x,e.y,e.z,e.lift,e.sprite,e.shadow=s.x,s.y,World.z(s.x,s.y),14+(s.up or 0),ids[s.sprite],1
    if s.sprite=='arrow' then showArrow(e,s) end
    if orbs[s.sprite] then showBolt(e,s) else push(e) end
    if s.light then lamp(s.x,s.y,s.z,s.light) end
  end
  for _,b in ipairs(G.boats) do if visible(b) then local e=temp() e.x,e.y,e.z,e.sprite,e.shadow=b.x,b.y,World.z(b.x,b.y)+sin(G.time*2),ids[b.hull] or ids.boat,3 push(e) end end
  scene.zones,scene.traces=G.zones,G.traces
  for _,q in ipairs(G.zones) do
    shine(q)
    if q.from or q.shapes then showFlight(q) end
    if q.breath and q.half and q.t<BREATH and not q.held then showBreath(q,BREATH-q.t) end
  end
  for _,q in ipairs(G.traces) do
    if q.age<.8 then shine(q) end
    -- A shot runs along its line.
    if q.streak and q.age<.2 then
      local e=temp()
      local p=q.r*q.age/.2
      e.x,e.y=q.x+q.dx*p,q.y+q.dy*p
      e.z,e.lift,e.sprite,e.shadow=World.z(e.x,e.y),14,ids[q.streak],1
      if q.streak=='arrow' then showArrow(e,q) end
      push(e)
    end
    if q.shapes and q.age<(q.shape=='dart' and 2.2 or 1.2) then showBlow(q) end
    if q.breath and q.half and q.age<.6 and not q.run then showBreath(q,BREATH+q.age) end
  end
  if focus and not focus.mob and not focus.body and focus.kind~='fish' and focus.x then local e=temp() e.x,e.y,e.z,e.sprite,e.tint,e.depth2=focus.x,focus.y,World.z(focus.x,focus.y),ids.cursor,mark,focus.x+focus.y-1.2 push(e) end
  if h.fishing then local f=h.fishing local e=temp() e.x,e.y,e.z,e.sprite,e.scale,e.tint=f.x,f.y,World.z(f.x,f.y)+(f.wait and sin(G.time*4) or -2),ids.white,.8,float push(e) end
  if G.placing then
    local p=X.houses[G.placing.plan]
    local x0,y0=M.siteFor(G.placing.plan)
    local ok=M.canBuild(G.placing.plan,x0,y0)
    for y=y0,y0+p.h-1 do for x=x0,x0+p.w-1 do if x==x0 or y==y0 or x==x0+p.w-1 or y==y0+p.h-1 then local e=temp() e.x,e.y,e.z,e.sprite,e.alpha,e.tint=x+.5,y+.5,World.z(x+.5,y+.5),ids.diamond,150,ok and mark or red push(e) end end end
  end
  -- A pack that has lights of its own adds a function to this list in each frame. R.glow calls it.
  for i=#scene.glows,1,-1 do scene.glows[i]=nil end
  G.tell('scene',scene,draw)
  Stage.finish()
  sortList()
  for i=count+1,#list do list[i]=nil end
  scene.count=count
  G.ambient(scene.ambient)
  local am=scene.ambient
  local day=(am[1]+am[2]+am[3])/3
  scene.lampPower=max(0,min(.95,(.94-day)*1.6))
  local own=G.glow(h,(h.lamp or 0)>0 and lantern or h.y>=LAND and deepglow or glow)
  if scene.lampPower>0 then
    -- A flyer has the light of his lamp around him, and more/wings/show.lua adds one on the ground below him. A pack can lift the light
    -- with the field deep, in pixels, for a hero who flies over a gorge.
    local up=h.wings and h.air or h.deep or 0
    lamp(h.x,h.y,h.z+8+up,own)
    local blade=not h.shade and not h.boat and H.look(h).light
    if blade then lamp(h.x+h.fx*.7,h.y+h.fy*.7,h.z+6+up,blade) end
  end
  for i=lampCount+1,#scene.lights do scene.lights[i]=nil end
  scene.particles=G.particles
  scene.grey=h.shade and 1 or 0
  local w=G.weather
  local open=h.y<LAND and scene.inside==0
  -- The mist and the clouds fade when the hero goes under a roof.
  veil=open and min(1,veil+.05) or h.y<LAND and max(0,veil-.05) or 0
  scene.weather=open and w.power>0 and w.show or nil
  scene.weatherPower,scene.wind=w.power,w.wind
  Motion.air=open and w.wind or 0
  Motion.chill=G.cold(h.x,h.y) and scene.inside==0 and 1 or 0
  -- dew is the mist of a morning, which a pack sets.
  scene.cloud,scene.mist,scene.sand=w.cloud*veil,max(w.mist,w.dew or 0)*veil,w.sand
end
local function render(direct)
  R.lights(scene)
  if direct then g.setCanvas() else g.setCanvas(canvas) end
  g.clear(.05,.04,.08)
  g.push() g.scale(density)
  R.draw(scene)
  R.shade(scene)
  R.glow(scene)
  g.pop()
  g.setCanvas()
  stale=direct
end

-- Screens ---------------------------------------------------------------------
local crowd={}
local function buildTitle()
  G.hero=nil
  -- The lights of the last place in the realm do not belong to this picture.
  scene.glows={}
  U.stack={}
  crowd={}
  for _,p in ipairs(World.places.people) do if p.town==1 and World.build[World.at(p.x,p.y)]==0 then local a=#crowd*3*math.pi/4 crowd[#crowd+1]={x=p.x,y=p.y,z=World.z(p.x,p.y),look=R.look(p.look,p),fx=math.cos(a),fy=sin(a),shadow=2,depth=p.x+p.y} end end
  table.sort(crowd,function(a,b) return a.depth<b.depth end)
  title.save=M.load()
  title.items=title.save and {'Continue','New realm','Quit'} or {'New realm','Quit'}
  title.sel,title.sure=1,nil
  mode='title'
end
local function titleScene()
  local t=clock
  local x,y=264+sin(t*.05)*7,263+sin(t*.037)*6
  scene.x,scene.y,scene.time,scene.camx,scene.camy=x,y,t,(x-y)*16,(x+y)*8-World.z(x,y)-10
  scene.list,scene.count,scene.hero,scene.inside,scene.weather,scene.zones=crowd,#crowd,nil,0,nil,nil
  scene.particles,scene.lights={},{}
  scene.wind,scene.cloud,scene.mist=.4,0,0
  scene.ambient={.8,.72,.65} scene.lampPower=.7 scene.grey=0
  -- The first pictures use the shader of the marks, so that its first use does not stop a fight.
  scene.sheet=t<.4
  Stage.begin()
  for _,e in ipairs(crowd) do if visible(e) then figure(e,e.look,t) end end
  Stage.finish()
end
local names={'Alva','Bryn','Corin','Dagny','Eskil','Freya','Gorm','Hedda','Ivar','Juna','Kaia','Leif','Mira','Njord','Oda','Perrin','Runa','Sten','Tove','Ulf','Vera','Ylva'}
local fields={{'name','Name',#names},{'calling','Calling',#X.callings},{'skin','Skin'},{'cut','Hair'},{'hair','Hair colour'},{'beard','Beard'},{'shirt','Clothes'},{'voice','Voice',2},{'begin','Begin the journey'}}
local function newCreation()
  creation={sel=1,name=love.math.random(#names),calling=1,skin=love.math.random(4),cut=love.math.random(#H.cuts),hair=love.math.random(4),beard=max(1,love.math.random(-2,#H.beards)),shirt=love.math.random(6)}
  creation.voice=creation.beard==1 and love.math.random(2) or 1
  for i=1,2 do A.near(G.heroVoice{voice=i}) end
  fields[3][3],fields[4][3],fields[5][3],fields[6][3],fields[7][3]=#H.skins,#H.cuts,#H.hairs,#H.beards,#H.shirts
  F.worn.side=7
  mode='create'
end
local function dress()
  local c=X.callings[creation.calling]
  local gear={}
  for _,id in ipairs(c.gear) do gear[X.items[id].slot]={id=id,mat='iron',n=1} end
  creation.look=H.fallen{style=creation,gear=gear}
end
local function begin()
  scene.list=list
  World.timed={}
  U.forget()
  A.hold(G.heroVoice(G.hero.style))
  G.hero.dirty=true
  G.sound('rank')
  mode='play'
  G.jump=true
  stale=true
end
local function resetWorld()
  -- Read the map again so that houses and felled trees of another realm go away.
  local b=World.places.buildings
  while #b>(World.stock or #b) do b[#b]=nil end
  World.timed={}
  World.load(fs.read('world.bin'))
  for _,s in ipairs(World.places.spawns) do s.alive,s.ready=nil,nil end
  for _,p in ipairs(World.places.people) do p.back,p.stock,p.stockDay,p.asked=nil,nil,nil,nil end
  require('ffi').fill(World.seen,D.W*(D.H-LAND))
end
local dirtyWorld=false
local function start(save)
  -- A pack can ask which buttons stay down, for example the cannons of a ship.
  G.held=held
  -- Play has little free time between frames. Prepare the rest of the figures now.
  while R.record() do end
  require('warm').finish()
  if dirtyWorld then resetWorld() end
  dirtyWorld=true
  if save then M.unpack(save) else
    G.new(creation.calling,{name=names[creation.name],skin=creation.skin,cut=creation.cut,hair=creation.hair,beard=creation.beard,shirt=creation.shirt,voice=creation.voice})
    G.say('Press '..U.key('a')..' to act and '..U.key('start')..' for the menu.','9cde66')
    M.save()
  end
  begin()
end

-- Button presses -----------------------------------------------------------------
local spurs                  -- True while button B went down in the saddle. The same button closes a window, and that is no gallop.
local function press(b)
  wake=2
  if b=='b' then spurs=false end
  if mode=='title' then
    local n=#title.items
    if b=='up' then title.sel=(title.sel-2)%n+1 title.sure=nil G.sound('move') elseif b=='down' then title.sel=title.sel%n+1 title.sure=nil G.sound('move')
    elseif b=='a' or b=='start' or b=='b' then
      local k=title.items[title.sel]
      G.sound('select')
      if k=='Continue' then start(title.save) elseif k=='Quit' then love.event.quit()
      elseif title.save and not title.sure then title.sure=true
      else newCreation() dress() end
    end
    return
  elseif mode=='create' then
    local c=creation
    local f=fields[c.sel]
    if b=='up' then c.sel=(c.sel-2)%#fields+1 G.sound('move') elseif b=='down' then c.sel=c.sel%#fields+1 G.sound('move')
    elseif b=='left' or b=='right' then if f[3] then
      c[f[1]]=(c[f[1]]-1+(b=='left' and -1 or 1))%f[3]+1 G.sound('move') dress()
      -- The voice follows the hair until the player chooses one.
      if f[1]=='cut' and not c.chosen then c.voice=c.cut==2 and 2 or 1 end
      if f[1]=='voice' then c.chosen=true G.sound(G.heroVoice(c)..'_blow') end
    end
    elseif b=='a' or b=='start' then if f[1]=='begin' or b=='start' then start() else c.sel=c.sel+1 G.sound('move') end
    elseif b=='b' then buildTitle() G.sound('move') end
    return
  end
  if U.top() then U.press(b) if not U.top() then stale=true end return end
  local h=G.hero
  if G.placing then
    if b=='a' then local p=G.placing if M.build(p.item,p.plan,M.siteFor(p.plan)) then G.placing=nil end elseif b=='b' then G.placing=nil end
    if b=='a' or b=='b' then return end
  end
  -- A pack can give the buttons another meaning, for example at the wheel of a ship.
  if G.button and G.button(b,h) then return end
  if b=='a' then M.act()
  elseif b=='b' then if h.fishing then h.fishing=nil else spurs=h.mount~=nil G.dodge() end
  elseif b=='x' then G.cast()
  elseif b=='y' then M.quick()
  elseif b=='l1' then M.nextSpell() G.sound('move')
  elseif b=='r1' then M.nextQuick() G.sound('move')
  elseif b=='l2' then if G.footButton(h) then elseif h.mount or h.shade or h.boat then G.sound('deny') else h.sneak=not h.sneak or nil G.sound('move') end
  elseif b=='r2' then G.ride()
  elseif b=='start' then U.open('menu')
  elseif b=='back' then U.open('map') end
end
local function down(b,repeated)
  if repeated and (not U.top() and mode=='play') then return end
  held[b]=true
  repeatT=.36
  press(b)
end
function love.keypressed(k,_,repeated)
  if k=='escape' or k=='return' and love.keyboard.isDown('rshift') then love.event.quit() return end
  if repeated then return end
  U.pad=false
  if keymap[k] then down(keymap[k]) end
end
function love.keyreleased(k) if keymap[k] then held[keymap[k]]=nil end end
function love.gamepadpressed(j,b)
  pad=j
  U.pad=true
  if j:isGamepadDown('back') and j:isGamepadDown('start') then love.event.quit() return end
  if padmap[b] then down(padmap[b]) end
end
function love.gamepadreleased(_,b) if padmap[b] then held[padmap[b]]=nil end end
function love.gamepadaxis(j,axis,v)
  local b=axis=='triggerleft' and 'l2' or axis=='triggerright' and 'r2'
  if b then if v>.5 and not held[b] then pad,U.pad=j,true down(b) elseif v<.3 then held[b]=nil end return end
  -- The stick also moves through the menus.
  if (axis=='leftx' or axis=='lefty') and (mode~='play' or U.top()) then
    local neg,pos=axis=='leftx' and 'left' or 'up',axis=='leftx' and 'right' or 'down'
    if v>.6 then if not held[pos] then pad,U.pad=j,true down(pos) end elseif v<-.6 then if not held[neg] then pad,U.pad=j,true down(neg) end elseif abs(v)<.35 then held[neg],held[pos]=nil,nil end
  end
end
function love.joystickadded(j) if j:isGamepad() then pad=j U.pad=true end end

-- Free time ---------------------------------------------------------------------
-- A frame leaves some time before the next one starts. Do the work there that would make another frame late.
local places
local visit={list={},count=0,particles={},lights={},ambient={1,1,1},inside=0,lampPower=0,zones={},traces={}}
-- Prepare one thing that play needs soon. Return true when more can wait.
local function prepare()
  if mode=='play' then
    -- The hero can call his steed at each moment, so its pictures wait for him.
    local n,p=G.nextSteed()
    if n and (H.leading(G.hero,p) or H.ready(G.hero,n)) then return true end
    if R.company(G.hero.x,G.hero.y) then return true end
    return U.chart(4)
  end
  if R.record() then return true end
  -- A fight without a picture shows the rules to the compiler.
  if require('warm').step(.004) then return true end
  -- Visit the common places from the title screen, so that the compiler knows them.
  if not places then
    places={}
    local P=World.places
    for _,t in ipairs(P.towns) do places[#places+1]={t.x,t.y+4} places[#places+1]={t.x+t.r,t.y} end
    for _,a in ipairs(P.arches) do places[#places+1]={a.x,a.y} end
    for _,d in ipairs(P.dungeons) do places[#places+1]={d.levels[1].ux,d.levels[1].uy} end
  end
  local p=table.remove(places)
  if not p then return end
  visit.x,visit.y,visit.time,visit.camx,visit.camy=p[1],p[2],clock,(p[1]-p[2])*16,(p[1]+p[2])*8
  -- A fight brings marks to the ground, and trees become thin in front of them. Two marks can lie on one tile.
  local form=({'circle','ring','cone','line'})[#places%4+1]
  for i=1,3 do
    local q=Marks.new(form,p[1]+i-2,p[2],{r=2+i,half=.5,dx=.8,dy=.6})
    q.strength=1
    if i<3 then visit.zones[i]=q else q.age,visit.traces[1]=.3,q end
  end
  R.draw(visit,true)
  return true
end
-- Collect garbage in small steps. The automatic collector can take 100 ms from one frame, so it stays off.
local kept,sweeping=0,false
local last,fresh=0,0         -- The memory after the last step, and the new memory since the start of this pass.
local function tidy(time)
  local used=collectgarbage('count')
  if sweeping then fresh=fresh+used-last elseif used<kept*1.3+6000 then return else sweeping,fresh=true,0 end
  -- A long fight can leave no time. A short step still goes on in each frame, because the memory grows until the end of the pass.
  local till=love.timer.getTime()+max(time,used<kept*2+32000 and .0005 or .002)
  repeat
    -- Only the next pass can free the new memory, so it does not count as kept.
    if collectgarbage('step',0) then kept,sweeping=max(0,collectgarbage('count')-fresh),false break end
  until love.timer.getTime()>till
  last=collectgarbage('count')
  -- A step turns the automatic collector on again.
  collectgarbage('stop')
end
local function rest(time)
  local till=love.timer.getTime()+time
  local least=mode=='play' and .003 or .008
  while till-love.timer.getTime()>least and prepare() do end
  tidy(till-love.timer.getTime()-.0015)
  local left=till-love.timer.getTime()
  if left>.001 then love.timer.sleep(left) end
end

-- Loop ------------------------------------------------------------------------------
function love.load()
  R=require 'render'
  R.load()
  World.load(fs.read('world.bin'))
  World.stock=#World.places.buildings
  R.prepare()
  shapes={stone=variants('mark_stone_',3),ice=variants('mark_ice_',3),thorn=variants('mark_thorn_',3),shade=variants('mark_shade_',4),splash=variants('mark_splash_',8),dart=variants('mark_dart_',2),rock=variants('mark_rock_',8),ball=variants('mark_ball_',4),bind=variants('mark_bind_',4),flash=variants('mark_flash_',3),beam=variants('mark_beam_',1)}
  shapes.blaze={} for i=0,7 do shapes.blaze[i+1]=R.sprites['blaze_'..i] end
  G,M,H,A,U=require 'game',require 'deeds',require 'hero',require 'audio',require 'ui'
  Motion,Stage=require 'motion',require 'stage'
  G.look,G.grow,G.drawn=R.look,R.grow,R.drawn
  G.key=U.key
  -- A steed starts its run outside the picture, so the rules know the size of the picture.
  G.view=function() return R.w,R.h end
  -- Tell if the figure of the hero knows a movement, on foot or on the mount with this number.
  G.knows=function(id,mount) return H.look(G.hero,mount).acts[id] end
  G.steedLook=function(p) return H.led(G.hero,p) end
  G.open=function(name,arg,...) if arg and name=='waystones' then return U.open(name,arg) end return U.open(name,arg,...) end
  -- e is the source of a sound, and far is the distance in tiles that it reaches.
  G.sound=function(name,e,volume,pitch,far)
    -- Each creature growls with its own voice.
    if name=='growl' and e and e.def then return G.voice(e,'blow',volume) end
    local h,v,side=G.hero,volume or 1,0
    if e and h and e~=h then
      v=v*(1-G.dist(e,h)/(far or 14))
      if v<=.05 then return false end
      -- The picture shows x minus y from left to right.
      side=max(-.42,min(.42,(e.x-h.x-e.y+h.y)/28))
    end
    return A.play(name,v,pitch,side,e)
  end
  -- The voice of a creature is ready before the creature comes near.
  G.near=A.near
  G.on('spawn',function(m) A.near(G.family(m)) if m.def.sounds then A.near(m.def.sounds) end if m.boss or m.def.lord then A.warm(m.def.tune) end end)
  U.audio=A
  A.start()
  U.toTitle=buildTitle
  Meter=require 'meter'
  U.saveOptions=function() fs.write('options.txt',A.volume..' '..A.music..' '..(U.slow and 30 or 60)..' '..(Meter.on and 1 or 0)..' '..require('cheats').text()) end
  -- An older file has no numbers for the developer mode.
  local a,b,c,d,on,safe,endless=(fs.read('options.txt') or ''):match('([%d.]+) ([%d.]+) ?(%d*) ?(%d*) ?(%d*) ?(%d*) ?(%d*)')
  if a then A.volume,A.music,U.slow=min(1,tonumber(a) or .8),min(1,tonumber(b) or .5),c=='30' Meter.turn(d=='1') require('cheats').read(on,safe,endless) end
  U.load()
  F=require 'folio'
  love.mouse.setVisible(false)
  pad=love.joystick.getJoysticks()[1]
  U.pad=connected() or false
  setScreen()
  Stage.start()
  buildTitle()
  -- Free the decoded pictures and the raw map.
  collectgarbage() collectgarbage() collectgarbage('stop')
  kept=collectgarbage('count')
end
function love.resize() setScreen() end
function love.focus(on)
  -- The realm waits when the player looks at another window.
  if not on and mode=='play' and not U.top() then U.open('menu',U.system) end
end
-- Choose the swap interval for the display. The low rate halves the work.
local interval,deadline
local synced=false           -- True when the display sets the pace. Each picture then stays for one refresh.
-- With the hint of conf.lua, SDL waits for the refresh in present on Wayland. Other drivers can wait there for another reason.
local function wayland()
  local ok,name=pcall(function() local ffi=require 'ffi' return ffi.string(ffi.C.SDL_GetCurrentVideoDriver()) end)
  return ok and name=='wayland'
end
local function pace()
  local _,_,flags=love.window.getMode()
  local rate=flags.refreshrate and flags.refreshrate>0 and flags.refreshrate or 60
  local target=U.slow and 30 or 60
  local n=max(1,floor(rate/target+.5))
  if math.abs(rate/n-target)>1 then n=1 end
  if flags.vsync~=0 and flags.vsync~=n then love.window.setVSync(n) end
  interval,deadline=1/min(target,rate/n),nil
  synced=n==1 and flags.vsync~=0 and math.abs(rate*interval-1)<.02 and wayland()
  return interval
end
local rested,busy,locked,lag=0,0,false,0
function love.run()
  love.load()
  pace()
  U.pace=pace
  love.timer.step()
  return function()
    love.event.pump()
    for name,a,b,c,d,e,f in love.event.poll() do
      if name=='quit' and not (love.quit and love.quit()) then return a or 0 end
      if love.handlers[name] then love.handlers[name](a,b,c,d,e,f) end
      if name~='joystickaxis' and name~='gamepadaxis' and name~='mousemoved' then wake=2 end
    end
    local started=love.timer.getTime()
    local dt=love.timer.step()
    -- The display shows a picture for whole refreshes, so the world moves by whole refreshes. The rest of the time goes to the next frame.
    if locked then
      lag=lag*.98+dt
      -- A display that is faster than its reported rate cannot set the pace.
      if lag<-2*interval then pace() synced,locked=false,false else dt=interval*max(1,floor(lag/interval+.5)) lag=lag-dt end
    end
    if not locked then lag=0 end
    rested=rested+dt
    love.update(dt)
    -- A menu keeps its last picture until something changes.
    local w=mode=='play' and U.top()
    local pause=w and (w.lively or w.name=='map' and .1 or .5) or mode=='title' and 1/30 or mode=='create' and .1 or 0
    if love.graphics.isActive() and (wake>0 or rested>=pause-.004) then
      wake,rested=max(0,wake-1),0
      g.origin() g.clear(0,0,0) love.draw()
      local ready=love.timer.getTime()
      g.present()
      local shown=love.timer.getTime()
      -- The longest work of the last frames. One long frame counts for about a second.
      busy=max(ready-started,busy*.98)
      Stage.share((ready-started)/interval)
      local before=locked
      locked=synced and pause==0 and shown-ready>.001
      if locked then
        -- The display took this picture just now. Start the next frame late, so that it sees the newest input.
        deadline=shown+max(0,interval-busy-.004)
      else
        -- Correct small timing errors on the next frame. Reset after a pause or a stall.
        if not deadline or started-deadline>interval*.25 then deadline=started end
        deadline=deadline+interval
      end
      -- A display that sets the pace took the picture just now. On other displays, a picture that is ready early still fills its frame.
      Meter.frame((locked or before) and shown or max(shown,deadline),ready-started,pause==0 and interval)
      rest(deadline-love.timer.getTime())
    else
      deadline,locked=nil,false
      rest(pause>rested and min(.025,pause-rested) or .025)
    end
  end
end
function love.quit() if G and G.hero and mode=='play' then M.save() end A.stop() Stage.stop() end
-- No water falls near lava.
local function damp()
  local x,y,pool=floor(G.hero.x),floor(G.hero.y),D.f.lavapool
  for j=max(y-9,0),min(y+9,D.H-1) do for i=max(x-9,0),min(x+9,D.W-1) do if World.floor[j*D.W+i]==pool then return false end end end
  return true
end
function love.update(dt)
  dt=min(dt,.05)
  clock=clock+dt
  U.clock=clock
  A.collect()
  local w=U.top()
  -- A held direction repeats in menus.
  if mode~='play' or w then
    repeatT=repeatT-dt
    if repeatT<=0 then repeatT=.09 for i=1,4 do local b=ways[i] if held[b] then press(b) wake=1 break end end end
  end
  if mode=='play' then
    if w then
      if w.update then w.update(dt) end
      if w.pan then local px,py=axes() if px~=0 or py~=0 then w.pan(px,py,dt) wake=1 end end
    else
      local ix,iy=axes()
      G.update(dt,ix,iy)
      M.update(dt)
      follow(dt)
      U.explore()
      if held.a and not U.top() and not G.placing then M.act(true) end
      -- The gallop goes on while the button stays down.
      if held.b and spurs and G.hero.mount and not U.top() then G.gallop(true) end
      stale=true
      if G.hero.gather and G.hero.gather.t>5 then G.hero.gather=nil end
    end
    local foe=G.hero.lastFoe
    A.updateMusic(dt,G,not w and G.quiet<4 and foe~=nil)
    -- A roof makes the rain and the wind quiet.
    local h,sky=G.hero,G.weather
    local near=h.y>=LAND and 0 or (w or G.inside()>0) and .4 or 1
    -- The air sings around a flyer, and louder at a higher speed.
    local rush=h.wings and h.air and min(.2,.02+(h.pace or 0)*.0085) or 0
    -- When a pack holds the breath of the world, the wind and the rain stop fast.
    if (G.hush or 0)>G.time then A.updateAir(dt*3,0,0)
    else A.updateAir(dt,sky.show=='rain' and near*min(.42,sky.power*.17) or 0,near*max(max(0,sky.wind-.5)*.13,rush)) end
    A.updateCave(dt,h.y<LAND and 0 or w and .5 or 1,damp)
  else A.updateMusic(dt,nil,false) A.updateAir(dt,0,0) A.updateCave(dt,0) end
end
function love.draw()
  -- Draw directly at native resolution. Keep a snapshot for menus and larger displays.
  local direct=zoom==density and not U.top()
  if mode=='play' then
    -- A menu stops the time, so a flash of lightning ends before it. Draw the realm again without the flash.
    if U.top() and G.flash>0 then G.flash,stale=0,true end
    if direct or stale then buildScene() render(direct) end
  else titleScene() render(direct) end
  g.setColor(1,1,1)
  if not direct then
    g.setBlendMode('alpha','premultiplied')
    g.draw(canvas,ox,oy,0,zoom/density,zoom/density)
    g.setBlendMode('alpha')
  end
  g.setShader(R.plain)
  g.push() g.translate(ox,oy) g.scale(zoom)
  local vw,vh=U.w,U.h
  if mode=='play' then
    if G.fade>0 then g.setColor(0,0,0,min(1,G.fade)) g.rectangle('fill',0,0,vw,vh) end
    if G.flash>0 then g.setColor(.8,.88,1,G.flash*1.4) g.rectangle('fill',0,0,vw,vh) end
    local h=G.hero
    if h.hp<h.max*.25 and not h.shade then g.setColor(.8,.05,.1,.16+.08*sin(G.time*6)) g.rectangle('fill',0,0,vw,3) g.rectangle('fill',0,vh-3,vw,3) g.rectangle('fill',0,0,3,vh) g.rectangle('fill',vw-3,0,3,vh) end
    if not U.stack[1] or U.stack[1].name~='menu' then U.hud() end
    for _,w in ipairs(U.stack) do if w==U.top() or w.draw==nil then U.drawWindow(w) end end
    if F.waits() then wake=1 end
    if U.top() and #G.log>0 and G.log[#G.log][2]==G.time and U.top().name~='map' then
      local s=G.log[#G.log][1] local w=min(vw-4,U.width(s)+12)
      U.panel(floor(vw/2-w/2),2,w,16)
      g.push() g.scale(.5) F.label(s,vw,20,G.log[#G.log][3],nil,nil,w*2-18) g.pop()
    end
  elseif mode=='title' then
    g.setColor(.06,.035,.02,.46) g.rectangle('fill',0,0,vw,vh)
    g.push() g.scale(.5)
    F.logo(vw,floor(vh*.8)-12)
    F.label('An open realm of steel, spells and fate',vw,vh*.8,'fff3ce',F.gilt)
    g.pop()
    for i,s in ipairs(title.items) do
      local y=floor(vh*.51)+i*21
      g.push() g.scale(.5)
      F.draw(i==title.sel and 'active' or 'tab',vw-84,2*y,168,35)
      F.label(s,vw,2*y+17,i==title.sel and 'ffdb87' or 'fff3ce',F.gilt)
      g.pop()
    end
    if title.save then local h=title.save.hero U.text(h.name..', '..h.calling..', day '..(floor(title.save.clock/1440)+1),vw/2,vh*.52,'fff3ce','c') end
    if title.sure then U.text('This replaces your saved realm. Press again to go on.',vw/2,vh-26,'ff6a7a','c') end
    U.hint('a','Select',6,vh-13)
  else
    g.setColor(.06,.035,.02,.5) g.rectangle('fill',0,0,vw,vh)
    local pw,ph=min(vw-10,360),216
    local x,y=floor((vw-pw)/2),floor((vh-ph)/2)
    U.panel(x,y,pw,ph)
    U.text('Who walks into Rowanmere?',x+10,y+8,'ffda48')
    local c=X.callings[creation.calling]
    local values={name=names[creation.name],calling=c.name,skin='Tone '..creation.skin,cut=H.cuts[creation.cut],hair='Shade '..creation.hair,beard=H.beards[creation.beard],shirt='Dye '..creation.shirt,voice=creation.voice==2 and 'High' or 'Low'}
    for i,f in ipairs(fields) do
      local ry=y+9+i*13
      if i==creation.sel then U.color('78502a') g.rectangle('fill',x+8,ry-2,pw-126,13) U.color('ffdb87') g.rectangle('fill',x+8,ry-2,2,13) end
      U.text(f[2],x+14,ry,f[1]=='begin' and '9ae05a' or 'fff8df')
      if values[f[1]] then U.text((i==creation.sel and '< ' or '')..values[f[1]]..(i==creation.sel and ' >' or ''),x+pw-124,ry,'ffe8a0','r') end
    end
    U.panel(x+pw-110,y+9,100,129)
    g.setColor(1,1,1)
    F.figure(F.worn,creation.look,x+pw-107,y+12,94,123,.92,1.4,clock)
    U.text(c.text,x+10,y+138,'9ae05a')
    U.text(('Might %d   Grace %d   Wit %d'):format(c.might,c.grace,c.wit),x+10,y+150,'d8cce4')
    local s={} for _,k in ipairs(X.skills) do if c.skills[k.id] then s[#s+1]=k.name..' '..c.skills[k.id] end end
    U.lines({{table.concat(s,', ')},{'You can learn every skill later.','a89cb8'}},x+10,y+163,pw-20,40)
    U.hint('b','Back',U.hint('a','Next',x+8,y+ph-13),y+ph-13)
  end
  g.pop()
  g.setShader()
end
-- Fixed scenes measure the speed of the game. Normal play never loads this file.
if (os.getenv 'THORNKEEP_TRIAL' or '')~='' then require 'trial' end

-- The first two levels of The Hollow Root and the way to its hall.
--   The Root Cellar   Curtains of roots hang across the ways. They draw back in good light: a torch, the Lantern spell, or a mushroom that the
--                     hero wakes. Without light they grow together again.
--   The Sap Well      Golden sap heals the hero, and it holds the feet of who stands still in it. Foes stick in it too, and fire runs over it.
--                     Two boats of bark go with the river of sap.
--   The Eaten Hall    Grubs sleep in the holes. They hear steps, so a hero who sneaks passes in silence.
local L={}
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
L.OPEN,L.SHUT=.7,12            -- Seconds of light until a curtain opens, and seconds of dark until it closes.
L.HOLD=1.6                     -- The seconds that a hero can stand still in sap.
L.HEAR=5.4                     -- The distance at which a grub hears a step.
function L.game(G,C)
  local World,D,X=C.World,C.D,C.X
  local W,q=D.W,C.places
  if not q.curtains then return end
  local h
  -- 1. The curtains ------------------------------------------------------------------------------
  local curtains={}
  L.curtains=curtains
  for i,c in ipairs(q.curtains) do curtains[i]={x=c.x,y=c.y,axis=c.axis,tiles=c.tiles,store=c.store,lit=0,dark=0,open=false} end
  local function hang(c,name) for _,p in ipairs(c.tiles) do World.set(p[1],p[2],name) end G.focusT,G.flow=0,nil end
  function L.reset() for _,c in ipairs(curtains) do c.open,c.lit,c.dark=false,0,0 hang(c,'root_curtain') end end
  function L.draw(c,open)
    if c.open==open then return end
    c.open,c.lit,c.dark=open,0,0
    hang(c,open and 'root_stub' or 'root_curtain')
    G.sound(open and 'root_open' or 'root_shut',c)
    for _,p in ipairs(c.tiles) do G.burst(p[1]+.5,p[2]+.5,World.z(p[1]+.5,p[2]+.5)+(open and 20 or 34),5,open and 150 or 104,open and 210 or 82,open and 120 or 56,1.4) end
  end
  local function taken(c)
    for _,p in ipairs(c.tiles) do
      local x,y=p[1]+.5,p[2]+.5
      if abs(h.x-x)<.95 and abs(h.y-y)<.95 then return true end
      for i=1,#G.mobs do local m=G.mobs[i] if abs(m.x-x)<.95 and abs(m.y-y)<.95 then return true end end
    end
  end
  local function light(c)
    -- The light must reach one side of the curtain.
    local dx,dy=c.axis=='y' and 0 or .9,c.axis=='y' and .9 or 0
    return max(G.lightAt(c.x-dx,c.y-dy,true),G.lightAt(c.x+dx,c.y+dy,true))>=G.LIT
  end
  local STEP=.2
  local function roots()
    for i=1,#curtains do
      local c=curtains[i]
      if abs(c.x-h.x)<13 and abs(c.y-h.y)<13 then
        if light(c) then
          c.dark,c.lit=0,c.lit+STEP
          if not c.open and c.lit>=L.OPEN then L.draw(c,true) C.once('t_light','The roots draw back from the light.') end
        else
          c.lit,c.dark=0,c.dark+STEP
          if c.open and c.dark>=L.SHUT and not taken(c) then L.draw(c,false) end
          if not c.open and (c.x-h.x)^2+(c.y-h.y)^2<4 then C.once('t_dark','Roots hang across the way. They tremble when the light in your hand moves. A pale mushroom sleeps beside them.','c8d8e8') end
        end
      end
    end
  end
  -- Wake a mushroom. It shines for half a minute.
  function L.wake(x,y)
    World.swap(x,y,'root_cap_lit',30)
    G.focusT=0
    G.sound('root_cap',{x=x+.5,y=y+.5}) G.burst(x+.5,y+.5,World.z(x+.5,y+.5)+16,18,130,240,200,1.4,{up=30,life=1.2})
  end
  -- The finds -----------------------------------------------------------------------------------------
  local verse={'An elf cut these lines before the door had a name.','"Give light to the root, and it lets you pass. Give fire to the sap, and it bites who bites. Stand below the leaves with a seed in your hand, and the tree knows you."','The last line is not finished.'}
  function L.find(name)
    if name=='root_song' then
      G.open('say',{who='The last verse',text=verse,done=function() C.found('song','You know the last verse of the elves now.') end}) return
    elseif name=='root_ledger' then
      local day=C.day()
      if (C.flag 'store' or -1)>=day then G.open('say',{who='The book of the store',text={'Your name stands under this day already.'}}) return end
      local first=not C.flag 'store'
      G.open('say',{who='The book of the store',text={'Bread, oil, honey, healing water. Each guest writes a name and takes no more than two hands can hold.','Do you write your name and take your part?'},yes='Write',ask=function()
        if (C.flag 'store' or -1)>=day then return end
        C.set('store',day)
        G.sound('coin')
        C.hand(G.item('heal_potion',2)) C.hand(G.item('mana_potion',2))
        if first then C.hand(G.item('torch',3)) C.hand(G.prize(4,1)) end
      end}) return
    elseif name=='root_nest' then
      if C.flag 'nest' then G.open('say',{who='A nest of cloth',text={'The blanket is cold. The song goes on somewhere in the wood.'}}) return end
      G.open('say',{who='A nest of cloth',text={'Somebody lived here, close to the mouth of the wyrm. A small book lies on the blanket.','"He does not hate the tree. He is only hungry. When he eats, he hears nothing and feels nothing, but not at the end of his tail. I trod on it once."','"The sap beside the root burns like oil. I hope that nobody has to know this."'},done=function()
        if C.found('nest','You found the nest of the listener.') then C.hand(G.prize(5,2)) end
      end})
    end
  end
  -- 2. The well ----------------------------------------------------------------------------------------
  local w=q.well
  -- The tiles of shallow sap: the hero can stand there, and one corner or more has the ground sapford.
  local ford,FORD={},D.t.sapford
  do
    local t,x0,y0=World.terrain,q.level[2][1],q.level[2][2]
    for y=y0,y0+62 do for x=x0,x0+62 do
      local i=y*W+x
      if World.floor[i]==0 and World.block[i]==0 and (t[i]==FORD or t[i+1]==FORD or t[i+W]==FORD or t[i+W+1]==FORD) then ford[i]=true end
    end end
  end
  -- Tell if a place is shallow sap.
  function L.sap(x,y) return ford[World.at(x,y)]==true end
  local burnt,flames={},{}
  L.flames=flames
  -- Fire runs over shallow sap from tile to tile. It hurts foes and not the hero.
  function L.ignite(x,y)
    local n=0
    for j=floor(y)-1,floor(y)+1 do for i=floor(x)-1,floor(x)+1 do
      local k=j*W+i
      if ford[k] and (burnt[k] or 0)<=G.time and #flames<40 then burnt[k]=G.time+9 flames[#flames+1]={x=i+.5,y=j+.5,t=0,k=k,far=0} n=n+1 end
    end end
    if n>0 then G.sound('flame_kindle',{x=x,y=y}) C.once('t_fire','The sap burns. It burns well.') end
    return n>0
  end
  local function burn(dt)
    for i=#flames,1,-1 do
      local f=flames[i]
      f.t=f.t+dt
      if not f.ran and f.t>.22 then
        f.ran=true
        if f.far<9 then for s=0,3 do
          local x,y=f.x+(s==0 and 1 or s==1 and -1 or 0),f.y+(s==2 and 1 or s==3 and -1 or 0)
          local k=World.at(x,y)
          if ford[k] and (burnt[k] or 0)<=G.time and #flames<60 then burnt[k]=G.time+9 flames[#flames+1]={x=x,y=y,t=0,k=k,far=f.far+1} end
        end end
      end
      f.hitT=(f.hitT or 0)-dt
      if f.hitT<=0 then
        f.hitT=.5
        for m=1,#G.mobs do local e=G.mobs[m] if e and not e.dead and not e.pet and not e.npc and e.side~='ally' and abs(e.x-f.x)<.75 and abs(e.y-f.y)<.75 and (e.sapT or 0)<=G.time then e.sapT=G.time+.45 G.hurt(e,16,h,{fire=8,pure=true,quiet=true}) break end end
      end
      if rnd()<dt*7 then G.burst(f.x+rnd()*.8-.4,f.y+rnd()*.8-.4,World.z(f.x,f.y)+4,1,255,170,70,.6,{up=46,life=.7}) end
      if f.t>4.2 then table.remove(flames,i) end
    end
  end
  local still,ox,oy,heal=0,0,0,0
  local function wade(dt)
    if h.boat or not L.sap(h.x,h.y) then still=0 return end
    h.slow=max(h.slow or 0,.12)
    -- It heals, also in a fight.
    if h.hp<h.max then
      h.hp=min(h.max,h.hp+h.max*.022*dt)
      heal=heal-dt
      if heal<=0 then heal=.35 G.burst(h.x,h.y,h.z+10,2,255,206,96,.8,{up=30,life=.9}) end
    end
    if (h.root or 0)>0 then still=0 elseif abs(h.x-ox)+abs(h.y-oy)<.004 then still=still+dt else still=max(0,still-dt*2) end
    ox,oy=h.x,h.y
    if still>=L.HOLD then
      still=0
      h.root,h.bind=3,'sap_bind'
      G.float(h,'Held. Roll!','ffc24e') G.sound('root_hold',h)
      C.once('t_hold','Golden sap closes your wounds, and it holds who stands still.')
    end
  end
  -- Foes stick in the sap too.
  local function stick()
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if not m.dead and not m.pet and not m.npc and L.sap(m.x,m.y) then
        m.slow=max(m.slow or 0,.5)
        if (m.stuckT or 0)<G.time then m.stuckT=G.time+5+rnd()*2 m.root,m.bind=1.6,'sap_bind' end
      end
    end
  end
  -- The boats. Each half of the river has one, and an empty boat goes home when nobody looks.
  local function boatsHere() local n=h.boat and 1 or 0 for _,b in ipairs(G.boats) do if World.together(b.x,b.y,w.x,w.y) then n=n+1 end end return n end
  local function moor()
    for i=#G.boats,1,-1 do
      local b=G.boats[i]
      if World.together(b.x,b.y,w.x,w.y) then
        b.hull=b.hull or 'bark_boat_1'
        local home for _,p in ipairs(q.docks) do if (b.x-p[1])^2+(b.y-p[2])^2<9 then home=true end end
        if home then b.lostT=nil else b.lostT=(b.lostT or 0)+1 if b.lostT>25 and (b.x-h.x)^2+(b.y-h.y)^2>64 then table.remove(G.boats,i) end end
      end
    end
    for _,p in ipairs(q.docks) do
      local there=boatsHere()>=2
      for _,b in ipairs(G.boats) do if (b.x-p[1])^2+(b.y-p[2])^2<9 then there=true end end
      if h.boat and (h.x-p[1])^2+(h.y-p[2])^2<9 then there=true end
      if not there then G.boats[#G.boats+1]={x=p[1],y=p[2],hull='bark_boat_1',bark=true} end
    end
  end
  L.moor=moor
  -- The current runs around the isle.
  local wake=0
  -- The picture of the boat for a direction on the map, and whether the picture is a mirror image.
  local function hull(fx,fy)
    local a=floor(atan2(fy,fx)/(pi/4)+.5)%8
    if a<=4 then return 'bark_boat_'..a,false end
    return 'bark_boat_'..(8-a),true
  end
  local names={} for a=0,7 do local n,f=hull(cos(a*pi/4),sin(a*pi/4)) names[a]={n,f} end
  local function float(dt)
    local dx,dy=h.x-w.x,h.y-w.y
    local l=max(.1,sqrt(dx*dx+dy*dy))
    World.move(h,-dy/l*1.5*dt,dx/l*1.5*dt,.26,true)
    h.z=World.z(h.x,h.y)
    local n=names[floor(atan2(h.fy,h.fx)/(pi/4)+.5)%8]
    h.hull,h.hullFlip,h.bark=n[1],n[2],true
    wake=wake-dt
    if wake<=0 then wake=.18 G.burst(h.x-h.fx*.7,h.y-h.fy*.7,h.z+2,2,255,214,120,.5,{up=8,life=.8}) end
  end
  function L.spring()
    G.act(h,'drink',1.1) G.sound('drink')
    h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam
    h.poison,h.poisonT,h.bleed,h.sunder,h.sunderT=nil,nil,nil,nil,nil
    h.dirty=true
    G.burst(h.x,h.y,h.z+14,24,255,214,110,1.8,{up=40,life=1.2}) G.sound('heal')
    C.once('spring','The sap of the linden closes each wound.',C.SAP)
  end
  local drink={kind='root_spring',label='Drink',x=q.spring[1]+1,y=q.spring[2]+1}
  G.on('focus',function(hero,offer)
    if hero.shade or hero.boat then return end
    local d=sqrt((hero.x-drink.x)^2+(hero.y-drink.y)^2)
    if d<2.6 then offer(d-1,drink.x,drink.y,drink) end
  end)
  -- 3. The holes ------------------------------------------------------------------------------------------
  local holes={}
  L.holes=holes
  for i,p in ipairs(q.holes) do holes[i]={x=p[1]+.5,y=p[2]+.5,r=p[3],noise=0,wait=0} end
  local function crawl(o)
    local n=0
    for i=1,#G.mobs do if G.mobs[i].mob=='root_grub' and not G.mobs[i].dead then n=n+1 end end
    if n>=4 then return end
    for _=1,min(2,4-n) do
      local a=atan2(h.y-o.y,h.x-o.x)+(rnd()-.5)*1.4
      local x,y=G.place(o.x+cos(a)*(o.r+.7),o.y+sin(a)*(o.r+.6),.3)
      if (x-o.x)^2+(y-o.y)^2<36 then
        local m=G.spawn('root_grub',x,y,{target=h,alert=12,hail=2})
        m.met=true
        G.burst(x,y,World.z(x,y)+6,14,226,214,190,2)
        G.sound('root_grub',m)
      end
    end
  end
  local lx,ly,crossed=0,0,nil
  local function listen(dt)
    local v=sqrt((h.x-lx)^2+(h.y-ly)^2)/max(dt,.001)
    lx,ly=h.x,h.y
    if v>40 then return end
    local loud=h.mount and 2.4 or h.sneak and .06 or v>.5 and 1 or 0
    if h.swingT then loud=max(loud,1.6) end
    for i=1,#holes do
      local o=holes[i]
      o.wait=max(0,o.wait-dt)
      local d=sqrt((h.x-o.x)^2+(h.y-o.y)^2)
      if d<L.HEAR and o.wait<=0 then
        o.noise=max(0,o.noise+loud*dt*(1.25-d/L.HEAR*.7)-(loud<.1 and .3*dt or 0))
        if o.noise>.45 and not o.warned then o.warned=true G.sound('root_scratch',o) G.burst(o.x+(h.x-o.x)/d*o.r,o.y+(h.y-o.y)/d*o.r,World.z(h.x,h.y)+4,8,226,214,190,1) C.once('t_hole','Something moves in the holes. It hears your steps.','c8d8e8') end
        if o.noise>=1.5 then o.noise,o.warned,o.wait=0,nil,34 L.woke=true crawl(o) end
      elseif d>L.HEAR+1 then o.noise,o.warned=max(0,o.noise-dt*.3),nil end
    end
    -- A hero who comes from the stair to the hall and wakes nobody finds a secret.
    local n=q.nid
    local inHall=(h.x-n.x)^2+(h.y-n.y)^2<(n.r+1)^2
    local atStair=(h.x-(q.level[3][1]+56.5))^2+(h.y-(q.level[3][2]+11.5))^2<16
    if atStair then crossed,L.woke=true,nil elseif inHall and crossed then crossed=nil if not L.woke and not C.flag 'silent' then C.found('silent','You crossed the field, and nothing woke.') C.hand(G.item('emerald',2)) end end
  end
  -- The loop ------------------------------------------------------------------------------------------------
  local rootT,sapT,moorT,last=0,0,0,nil
  G.on('update',function(dt)
    h=G.hero
    local l=C.level()
    if h.bark and not (h.boat and l==2) then h.hull,h.hullFlip,h.bark=nil,nil,nil end
    if l~=last then last=l lx,ly=h.x,h.y if l==2 then moor() end end
    if not l or h.shade then return end
    if l==1 then
      rootT=rootT-dt
      if rootT<=0 then rootT=max(0,rootT+STEP) roots() end
    elseif l==2 then
      wade(dt)
      sapT=sapT-dt if sapT<=0 then sapT=.3 stick() end
      moorT=moorT-dt if moorT<=0 then moorT=1 moor() end
      if h.boat then
        float(dt)
        L.sail=(L.sail or 0)+dt
        if L.sail>14 and not C.flag 'sails' then C.found('sails','You went with the river of sap, and it knew the way.') end
      end
    else listen(dt) end
    if #flames>0 then burn(dt) end
  end)
  G.on('fire',function(x,y,r) if h and C.level()==2 then for a=0,4 do local d=a==0 and 0 or r*.7 L.ignite(x+cos(a*1.57)*d,y+sin(a*1.57)*d) end end end)
  G.on('swing',function(_,hot) h=G.hero if C.level()==2 and (hot or G.flame()) and not h.boat then L.ignite(h.x+h.fx*1.2,h.y+h.fy*1.2) end end)
  local function fresh() h=G.hero L.reset() for i=#flames,1,-1 do flames[i]=nil end for k in pairs(burnt) do burnt[k]=nil end for _,o in ipairs(holes) do o.noise,o.wait,o.warned=0,0,nil end L.sail,last=nil,nil end
  G.on('new',fresh) G.on('load',fresh)
end
return L

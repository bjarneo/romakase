-- Test the wyrms: the looks in each movement, the way of the body, the ring, the way below the ground and the parts of the picture.
local ffi=require 'ffi'
local abs,max,min,sqrt,sin,cos,pi,floor=math.abs,math.max,math.min,math.sqrt,math.sin,math.cos,math.pi,math.floor
local T={}
local N=16
-- Each look with the plan wyrm gets a trial creature for this test, so a new look needs no change here. This table holds only what a trial has more.
local trials={sea_wyrm={swim=true}}
-- The parts of a wyrm are pictures of their own, so its limit is 260 shapes for each size of a creature.
function T.limits(kit) for _,c in ipairs(require 'cast') do if c.model=='wyrm' then kit.limits[c.name]=260 end end end
function T.test(kit)
  local G,X,D,World,check,new,clean=kit.G,kit.X,kit.D,kit.World,kit.check,kit.new,kit.clean
  local Models,Rig,Cast=require 'models',require 'rig',require 'cast'
  local W=G.wyrm
  local looks={}
  for _,c in ipairs(Cast) do if c.model=='wyrm' then looks[#looks+1]=c end end
  check('the nine wyrms',#looks>=9)
  -- The renderer makes the looks in the game. Here the test makes them.
  local named,made=G.look,{}
  function G.look(name) made[name]=made[name] or Models.look(Cast[name].model,Cast[name].o) return made[name] end
  for _,c in ipairs(looks) do
    local id='trial_'..c.name
    X.creatures[id]={id=id,name='Trial',look=c.name,hp=500,lo=4,hi=8,ar=4,speed=2.6,time=1.4,reach=2.4,sight=9,gold=0,side='foe',size=4,xp=10}
    for k,v in pairs(trials[c.name] or {}) do X.creatures[id][k]=v end
  end

  -- A scene without a wyrm needs no stage and no list, so the tests of the other packs can show one.
  check('a scene without a wyrm',(pcall(G.tell,'scene',{},{})))
  -- Looks. Each part and the whole body keep their limits in each movement and each direction.
  local out=ffi.new('tk_shape[?]',2048)
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=.3,fall=0,roll=0,low=0,trail=0,u=0,k=0,past=ffi.new('float[27]')}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local function fits(name,look,angle,p)
    local n=Models.trace(look,angle,p,out,0)
    local x0,y0,x1,y1=Rig.bounds()
    if n==0 then return 0 end
    if not (x1-x0<1000 and y1-y0<500 and x0==x0 and y0==y0) then error(('%s is too large: %s by %s'):format(name,x1-x0,y1-y0)) end
    for i=0,n-1 do local q=out[i] if q.a<32 and not (abs(q.az)<250 and abs(q.bz)<250) then error(('%s is too deep: %.0f %.0f'):format(name,q.az,q.bz)) end end
    return n
  end
  local poses={{'rest'},{'glide',{pace=1,run=1,step=.3}},{'glide',{pace=.6,step=.8}},{'draw',{wind=1}},{'bite',{hit=1}},{'back',{follow=1}},
    {'rear',{act='heavy',u=.4,k=1,wind=1}},{'slam',{act='heavy',u=.6,k=1,hit=1}},
    {'out',{act='sweep',u=.4,k=1,wind=1}},{'across',{act='sweep',u=.6,k=1,wind=.5,hit=.5}},{'past',{act='sweep',u=.8,k=1,follow=1}},{'fall',{fall=.3}},{'fall',{fall=.6}},{'dead',{fall=1}}}
  for _,act in ipairs(Models.wyrm.acts) do for _,u in ipairs{.05,.2,.35,.5,.65,.8,.95} do poses[#poses+1]={act,{act=act,u=u,k=1}} end end
  for _,c in ipairs(looks) do
    local look=G.look(c.name)
    check(c.name..' has five parts',#look.parts==5 and look.core and look.core.shapes==0)
    local sum=0
    for i,q in ipairs(look.parts) do sum=sum+q.shapes check(c.name..' part '..i,q.shapes>0 and q.shapes<=70,q.shapes) end
    check(c.name..' shapes',sum<=260 and look.shapes<=260,sum)
    -- In the ground, only a few links show.
    for _,q in ipairs(poses) do for a=0,7 do check(c.name..' '..q[1],fits(c.name..' '..q[1],look,a*pi/4,pose(q[2]))>=((q[1]=='dig' or q[1]=='burst') and 0 or 60)) end end
    for _,e in ipairs(look.idle) do check(c.name..' idles',Models.wyrm.acts and look.acts[e[1]]) end
  end
  local function plain(legs) return Models.look('wyrm',{c=0x808080,legs=legs}).shapes end
  check('a wyrm without legs',plain'none'==plain() and plain'short'>plain())
  for _,soil in ipairs{'earth','snow','sand','ash','stone','water'} do for _,what in ipairs{'mound','pit','lip','spray'} do
    local look=Models.look('wyrm_ground',{what=what,soil=soil,v=1,k=1.6})
    for u=.1,1,.3 do check(what..' of '..soil,fits(what..' '..soil,look,0,{u=u})>1) end
  end end

  -- Rules. The trials need a field of dry ground without houses. Trees and stones go away for the test.
  local h=new() clean()
  local fx,fy
  local wet={[D.t.water]=true,[D.t.murk]=true,[D.t.lava]=true}
  for y=40,D.LAND-40,4 do for x=40,D.W-40,4 do
    if not fx then
      local ok=true
      for j=-9,9 do for i=-9,9 do local a=World.at(x+i,y+j) ok=ok and not wet[World.terrain[a]] and World.terrain[a]>0 and World.build[a]==0 and World.floor[a]==0 end end
      if ok then fx,fy=x+.5,y+.5 end
    end
  end end
  check('a field for the wyrms',fx)
  local grown={}
  for j=-9,9 do for i=-9,9 do local a=World.at(fx+i,fy+j) grown[#grown+1]={a,World.thing[a],World.block[a]} World.thing[a],World.block[a]=0,0 end end
  h.x,h.y=fx,fy
  local function lead(m,x,y,v,dt)
    local dx,dy=x-m.x,y-m.y
    local d=sqrt(dx*dx+dy*dy)
    if d>.05 then local s=min(d,v*dt) World.move(m,dx/d*s,dy/d*s,.34,m.boat) m.fx,m.fy=dx/d,dy/d end
  end
  local function link(m,i) return m.links[i*3],m.links[i*3+1],m.links[i*3+2] end
  local function gap(m,i) local x,y,z=link(m,i-1) local a,b,c=link(m,i) return sqrt((a-x)^2+(b-y)^2+((c-z)/19.6)^2) end

  local function grounded(w) for p=0,w.n-1 do if w.pz[(w.last-p)%256]~=0 then return false end end return w.z==0 end

  -- Each link comes through the bends of the head, at 30 and at 60 frames per second.
  for _,rate in ipairs{30,60} do for _,name in ipairs{'rime_wyrm','orm','centipede','river_dragon'} do
    clean()
    local dt=1/rate
    local m=G.spawn('trial_'..name,fx,fy-3)
    check('links of '..name,m.links and m.wyrm and m.def.wyrm)
    local w,way=m.wyrm,{}
    local far,long,short,jump,off,head=0,0,9,0,0,0
    for i=1,14*rate do
      local a=i*dt*.7
      lead(m,fx+sin(a)*5,fy+sin(2*a)*3.4,2.6,dt)
      local bx,by=link(m,9)
      W.follow(m,dt)
      way[#way+1]={w.x,w.y}
      local x,y=link(m,9)
      if i>1 then jump=max(jump,sqrt((x-bx)^2+(y-by)^2)) end
      if i>9*rate then for q=6,12 do
        x,y=link(m,q)
        local best=9
        for j=1,#way do best=min(best,(way[j][1]-x)^2+(way[j][2]-y)^2) end
        far=max(far,sqrt(best))
        if q>6 then long,short=max(long,gap(m,q)/w.gap),min(short,gap(m,q)/w.gap) end
      end end
      x,y=link(m,0)
      if i>2*rate then off,head=max(off,sqrt((w.x-m.x)^2+(w.y-m.y)^2)),max(head,sqrt((x-m.x)^2+(y-m.y)^2)) end
    end
    check(name..' follows its head at '..rate,far<.1,far)
    check(name..' keeps its links at '..rate,long<1.12 and short>.72,('%.2f %.2f'):format(short,long))
    check(name..' moves without a jump at '..rate,jump<6*dt,jump)
    -- The body swings to both sides, but the head stays above the way of the creature, because the rules hit it there.
    check(name..' stays at its creature at '..rate,off<1.1 and head<.5,('%.2f %.2f'):format(off,head))
  end end

  -- On a straight way, the body shows clear bends and the head does not swing. A fast wyrm runs with a low head.
  for _,name in ipairs{'rime_wyrm','orm','centipede'} do for _,v in ipairs{1.1,3.4} do
    clean() h.x,h.y=fx+30,fy
    local m=G.spawn('trial_'..name,fx-6,fy-6)
    local w=m.wyrm
    local side,lo,hi=0,9,-9
    for i=1,4/v*80 do
      lead(m,fx+20,fy+20,v,1/30) G.time=G.time+1/30 W.follow(m,1/30)
      if i>60/v then
        local x,y=link(m,0)
        side=max(side,abs(x-m.x-y+m.y)/sqrt(2))
        for q=5,12 do x,y=link(m,q) local z=(x-m.x-y+m.y)/sqrt(2) lo,hi=min(lo,z),max(hi,z) end
      end
    end
    check(name..' glides with a steady head at '..v,side<.12,side)
    check(name..' glides in bends at '..v,hi-lo>.7,hi-lo)
    check(name..' runs at '..v,v>3 and w.body.run>.9 or v<2 and w.body.run<.01,w.body.run)
  end end
  h.x,h.y=fx,fy

  -- In a passage with two corners and between trees, the body goes around each wall, also after the creature turns back.
  local function walls(free) for j=-9,9 do for i=-9,9 do World.block[World.at(fx+i,fy+j)]=free(i,j) and 0 or 2 end end end
  local function passage(i,j) return (j==5 or j==6) and i<=1 or (i==0 or i==1) and j>=-6 and j<=6 or (j==-6 or j==-5) and i>=0 end
  local function grove(i,j) return i%3~=0 or j%3~=0 end
  for _,name in ipairs{'rime_wyrm','orm','centipede'} do for _,place in ipairs{passage,grove} do
    walls(place) clean() h.x,h.y=fx+30,fy
    local way=place==passage and {{-8.5,5.5},{.5,5.5},{.5,-5.5},{8.5,-5.5},{.5,-5.5},{.5,1.5}} or {{-7.5,-7.5},{4.5,-7.5},{4.5,4.5},{-4.5,4.5},{-4.5,-6},{7.5,6}}
    local m=G.spawn('trial_'..name,fx+way[1][1],fy+way[1][2])
    m.x,m.y=fx+way[1][1],fy+way[1][2] W.follow(m,1/30)
    local at,gone,links,inside,neck,jump=2,0,0,0,0,0
    while way[at] do
      local gx,gy=fx+way[at][1],fy+way[at][2]
      local d=sqrt((gx-m.x)^2+(gy-m.y)^2)
      local v=min(d,2.6/30)
      if d<.05 then at=at+1 else m.x,m.y,m.fx,m.fy=m.x+(gx-m.x)/d*v,m.y+(gy-m.y)/d*v,(gx-m.x)/d,(gy-m.y)/d end
      gone=gone+v G.time=G.time+1/30
      local bx,by=link(m,9)
      W.follow(m,1/30)
      local x,y=link(m,9)
      if gone>.2 then jump=max(jump,sqrt((x-bx)^2+(y-by)^2)) end
      -- After this way the whole body has left its first place.
      if gone>16 then for q=0,N do
        x,y=link(m,q) links=links+1
        if not World.clear(x,y,.02) then if q>0 and q<5 then neck=neck+1 else inside=inside+1 end end
      end end
    end
    local where=name..(place==passage and ' in a passage' or ' between trees')
    check(where..' stays out of the walls',links>1000 and inside==0,inside..' of '..links)
    check(where..' keeps its neck out of the walls',neck<links*.02,neck..' of '..links)
    check(where..' does not start again',jump<.6,jump)
  end end
  walls(function() return true end)
  -- Where the body crosses itself, it climbs over the older links and no gap opens.
  clean()
  local m=G.spawn('trial_orm',fx,fy)
  local long,high=0,0
  for i=1,300 do
    lead(m,fx+cos(i*.06)*1.5,fy+sin(i*.06)*1.5,2.6,1/30) G.time=G.time+1/30 W.follow(m,1/30)
    if i>200 then for q=1,N do long=max(long,gap(m,q)/m.wyrm.gap) if q>5 then local _,_,z=link(m,q) high=max(high,z) end end end
  end
  check('the body climbs over itself',high>12 and long<1.45,('%.0f %.2f'):format(high,long))
  h.x,h.y=fx,fy

  -- The back of a link turns only a little between two pictures, and the neck keeps slack until its blow.
  for _,name in ipairs{'rime_wyrm','orm','river_dragon'} do for a=0,7 do
    clean()
    local m=G.spawn('trial_'..name,fx-3,fy-3)
    local b=m.wyrm.body
    local kx,ky,kz,vx,vy,vz={},{},{},{},{},{}
    local worst,tight,close=0,0,9
    local function look(n) for _=1,n do
      G.time=G.time+1/60 if m.pose then m.pose=max(0,m.pose-1/60) end
      W.follow(m,1/60)
      for i=0,N do
        local x,y,z,ax,ay,az=b.tx[i],b.ty[i],b.tz[i],b.ux[i],b.uy[i],b.uz[i]
        if kx[i] then
          -- The last back, turned with the body into the new direction.
          local l=(vx[i]*x+vy[i]*y+vz[i]*z)/max(.02,1+kx[i]*x+ky[i]*y+kz[i]*z)
          local c=(vx[i]-(kx[i]+x)*l)*ax+(vy[i]-(ky[i]+y)*l)*ay+(vz[i]-(kz[i]+z)*l)*az
          worst=max(worst,math.deg(math.acos(max(-1,min(1,c)))))
        end
        kx[i],ky[i],kz[i],vx[i],vy[i],vz[i]=x,y,z,ax,ay,az
      end
      local n=floor(b.A)
      if n>3 and m.wyrm.pose.hit<.1 then tight=max(tight,sqrt((b.x[0]-b.x[n])^2+(b.y[0]-b.y[n])^2+(b.z[0]-b.z[n])^2)/(n*b.gap)) end
      -- Two links touch at 1 and lie in the same place at 0.
      for i=0,n do for j=i+4,N do close=min(close,sqrt((b.x[i]-b.x[j])^2+(b.y[i]-b.y[j])^2+(b.z[i]-b.z[j])^2)/(b.r[i]+b.r[j])) end end
    end end
    look(20)
    m.fx,m.fy=cos(a*pi/4),sin(a*pi/4)
    look(30)
    for _,q in ipairs{{'roar',1.6},{'heavy',1.4,.8},{'sweep',1.3,.75},{'breath',2}} do G.act(m,q[1],q[2],q[3]) look(floor(q[2]*60)+12) end
    check(name..' does not turn over in direction '..a,worst<60,worst)
    check(name..' keeps a bent neck in direction '..a,tight<.99,tight)
    check(name..' lays its neck on its body in direction '..a,close>.5,close)
  end end

  -- A bite ends at its target on each side of the body.
  for _,name in ipairs{'rime_wyrm','blind_wyrm','orm','river_dragon'} do for a=0,7 do
    clean()
    local m=G.spawn('trial_'..name,fx,fy)
    local best=9
    h.x,h.y=fx+cos(a*pi/4)*2,fy+sin(a*pi/4)*2
    m.target,m.fx,m.fy=h,cos(a*pi/4),sin(a*pi/4)
    for _=1,20 do G.time=G.time+1/60 W.follow(m,1/60) end
    m.wind,m.swing=.5,.5
    for i=1,60 do
      G.time=G.time+1/60
      if m.wind then m.wind=m.wind-1/60 if m.wind<=0 then m.wind=nil end end
      W.follow(m,1/60)
      local x,y,z=W.mouth(m)
      if i>28 then best=min(best,sqrt((x-h.x)^2+(y-h.y)^2)) end
    end
    check(name..' bites its target in direction '..a,best<.6,best)
  end end
  h.x,h.y=fx,fy

  -- A creature that jumps to another place takes its body along.
  clean()
  local m=G.spawn('trial_rime_wyrm',fx,fy)
  local w=m.wyrm
  m.x,m.y=fx+8,fy+6 W.follow(m,1/30)
  for i=1,N do check('body after a jump',gap(m,i)<w.gap*1.5) end
  local x,y=link(m,12) check('body near the creature after a jump',sqrt((x-m.x)^2+(y-m.y)^2)<4)

  -- The closest link.
  for _,i in ipairs{6,9,13} do
    local x,y=link(m,i)
    local a,b=link(m,i-1)
    local c,d=link(m,i+1)
    local l=sqrt((c-a)^2+(d-b)^2)
    local q,far,px,py,r=W.near(m,x-(d-b)/l*.05,y+(c-a)/l*.05)
    check('closest link',abs(q-i)<=1 and far<.12 and r>0 and r<1 and abs(px-x)+abs(py-y)<.3,q)
  end
  local sheep=G.spawn('sheep',fx+3,fy)
  local q,far=W.near(sheep,fx+3,fy+2)
  check('closest link of a sheep',q==0 and abs(far-2)<1e-6 and W.girth(sheep,0)==sheep.r and not sheep.wyrm)
  local mx,my,mz,dx,dy=W.mouth(m)
  x,y=link(m,0)
  check('mouth',sqrt((mx-x)^2+(my-y)^2)<1.4 and mz>2 and mz<60 and abs(dx*dx+dy*dy-1)<1e-6)
  -- A sign, such as the stars of a stun, stands over the head.
  m.stun=2
  local top=W.head(m)
  check('a sign stands over the head',sqrt((top.x-x)^2+(top.y-y)^2)<.8 and top.stun==2 and top.tall>-20 and top.tall<60 and W.head(m)==top and W.head(sheep)==sheep,sqrt((top.x-x)^2+(top.y-y)^2))
  m.stun=0

  -- The ring closes around the hero, becomes smaller and ends.
  local function rule(seconds,each) for _=1,seconds*30 do G.update(1/30,0,0) h.hp=h.max if each then each() end end end
  local function reach(m) local most=0 for i=6,N do local x,y=link(m,i) most=max(most,abs(sqrt((x-fx)^2+(y-fy)^2)-m.wyrm.r)) end return most end
  clean()
  m=G.spawn('trial_orm',fx-4,fy-3) w=m.wyrm
  local told
  check('ring starts',W.ring(m,fx,fy,3.2,{speed=5,fn=function(e,what) told=e==m and what end}))
  rule(9)
  check('ring is closed',told=='ring' and w.on==N and m.hold=='coil',w.on)
  check('links lie on the ring',reach(m)<.4,reach(m))
  local _,far=W.near(m,fx,fy) check('the middle of the ring is free',far>2.1,far)
  W.ring(m,fx,fy,1.9) rule(4)
  check('ring becomes smaller',abs(w.r-1.9)<.01 and reach(m)<.6,reach(m))
  w.time=1 rule(1.5)
  check('ring ends',not w.mode and m.hold~='coil')
  told=nil
  W.ring(m,fx,fy,2.6,{time=2}) rule(8)
  check('ring ends after its time',not w.mode)
  -- A stun and a root hold the ring. The body goes on after them.
  for _,what in ipairs{'stun','root'} do
    clean() m=G.spawn('trial_orm',fx-4,fy-3) w=m.wyrm
    W.ring(m,fx,fy,3,{speed=5}) rule(1.5)
    m[what]=1 rule(1/30) x,y=w.x,w.y rule(.6)
    check('a '..what..' holds the ring',w.x==x and w.y==y and w.speed==0 and w.on<N and w.mode=='ring')
    rule(9) check('the ring goes on after the '..what,w.closed and w.on==N,w.on)
  end
  -- W.free ends each pose that stays.
  for _,name in ipairs{'coil','rise','sleep','gnaw'} do m.hold=name W.free(m) check('W.free ends '..name,not m.hold and not w.mode) end
  local i=World.at(fx,fy)
  for a=0,15 do local j=World.at(fx+cos(a*pi/8)*3,fy+sin(a*pi/8)*3) World.block[j]=2 end
  check('no ring through walls',not W.ring(m,fx,fy,3))
  for a=0,15 do local j=World.at(fx+cos(a*pi/8)*3,fy+sin(a*pi/8)*3) World.block[j]=0 end

  -- A ring with climb winds the body around a pillar. The end of the ring brings it back to the ground.
  clean()
  m=G.spawn('trial_centipede',fx-3,fy-2) w=m.wyrm
  World.block[i]=2
  W.ring(m,fx,fy,1.1,{climb=44,speed=4}) rule(8)
  local _,_,top=link(m,2)
  local _,_,mid=link(m,8)
  local _,_,low=link(m,N)
  check('the body winds up a pillar',w.on==N and top>mid+12 and mid>low+12 and mid<44 and low<12,('%.0f %.0f %.0f'):format(top,mid,low))
  check('it looks at its foe',m.fx*(h.x-m.x)+m.fy*(h.y-m.y)>=0)
  W.free(m) rule(3)
  check('the body lies on the ground after a climb',grounded(w))
  World.block[i]=0
  -- The poses that stay: closed eyes in the sleep, and jaws that work.
  clean()
  m=G.spawn('trial_fafnir',fx,fy) w=m.wyrm
  m.hold='sleep' for _=1,60 do G.time=G.time+1/30 W.follow(m,1/30) end
  check('sleeps',w.body.shut and w.body.z[0]<12,w.body.z[0])
  m.hold='gnaw' local least,open=9,0
  for i=1,120 do G.time=G.time+1/30 W.follow(m,1/30) if i>50 then least,open=min(least,w.body.jaw),max(open,w.body.jaw) end end
  check('gnaws',not w.body.shut and least<.15 and open>.6,least..' '..open)
  m.hold=nil for _=1,60 do G.time=G.time+1/30 W.follow(m,1/30) end
  check('stands up again',not w.body.shut and w.pose.rise==0)
  -- The head of a stunned wyrm hangs and sways from side to side, and it comes up again.
  -- It can lie on a coil of its own body, so only its lowest place counts.
  local calm,low,left,right=w.body.z[0],99,99,-99
  for i=1,120 do
    m.stun=1 G.time=G.time+1/30 W.follow(m,1/30)
    local side=w.body.y[0]*cos(w.body.face)-w.body.x[0]*sin(w.body.face)
    if i>30 then low,left,right=min(low,w.body.z[0]),min(left,side),max(right,side) end
  end
  check('a stunned head hangs',low<calm-2,('%.1f of %.1f'):format(low,calm)) check('a stunned head sways',right-left>8,right-left)
  m.stun=0 for _=1,30 do G.time=G.time+1/30 W.follow(m,1/30) end
  check('the head comes up after a stun',w.body.daze==0 and w.body.z[0]>calm-2,w.body.z[0])
  -- A deed can show such a pose for a time. Other names of deeds lead to the movements of this body.
  G.act(m,'eat',2)
  local head=99
  for i=1,75 do m.pose=max(0,m.pose-1/30) G.time=G.time+1/30 W.follow(m,1/30) if i>20 and i<45 then head=min(head,w.pose.rise) end end
  check('eats for a time',head==1 and w.pose.held=='gnaw' and w.pose.rise==0,head)
  local acts=m.look.acts
  for name,own in pairs{stomp='heavy',dive='heavy',kick='sweep',raise='roar',cast='roar'} do check('the deed '..name,acts[name] and acts[name]==acts[own]) end
  -- The stream of a deed comes out of the mouth.
  local q={x=m.x,y=m.y,dx=1,dy=0,breath={9,9}}
  m.deed,m.fx,m.fy={marks={q}},1,0
  G.act(m,'breath',2)
  for _=1,30 do m.pose=m.pose-1/30 G.time=G.time+1/30 W.follow(m,1/30) end
  local ux,_,uz=W.mouth(m)
  check('the breath starts at the mouth',abs(q.breath[1]-(ux-m.x))<1e-6 and q.breath[2]==uz and uz>20 and q.breath[1]<3,uz)
  m.deed,m.pose=nil,0
  -- It does not walk in its sleep, and a blow wakes it.
  m.hold='sleep' m.wx,m.wy=fx+5,fy+5 x,y=m.x,m.y rule(6) check('sleeps in its place',m.hold=='sleep' and m.x==x and m.y==y)
  G.hurt(m,5,h) rule(.2) check('a blow wakes it',not m.hold and m.target==h)
  -- The body flies through the arc of a jump.
  clean()
  m=G.spawn('trial_rime_wyrm',fx-3,fy) w=m.wyrm
  local high=0
  for i=1,90 do
    local u=max(0,min(1,(i-10)/16))
    m.x,m.hop=fx-3+6*u,u>0 and u<1 and sin(u*pi)*26 or nil
    G.time=G.time+1/30 W.follow(m,1/30)
    for q=4,N do local _,_,z=link(m,q) high=max(high,z) end
  end
  check('a jump lifts the body',high>16,high)
  check('the body lies on the ground after a jump',grounded(w))
  check('the head arrives',sqrt((w.x-m.x)^2+(w.y-m.y)^2)<w.gap+.05,sqrt((w.x-m.x)^2+(w.y-m.y)^2))
  -- In a high leap, the head stays in the view, and it is on the ground at the landing.
  high=0
  for i=1,27 do
    local u=i/27
    m.x,m.hop=fx+3-5*u,u<1 and 90*4*u*(1-u) or nil
    G.time=G.time+1/30 W.follow(m,1/30) high=max(high,w.z)
  end
  check('a high leap stays in the view',high>50 and high<72,high)
  check('the head lands with the blow',w.z<1 and w.high,w.z)

  -- A wyrm that is stunned or rooted does not dig. A dive that has begun goes on.
  clean() m=G.spawn('trial_rime_wyrm',fx-3,fy-2) w=m.wyrm
  for _,what in ipairs{'stun','root'} do
    m[what]=1 check('no dig during a '..what,not W.dig(m,fx+3,fy+2) and not W.burst(m,fx+3,fy+2) and not w.mode) m[what]=0
  end
  W.dig(m,fx+3,fy+2) rule(.3) m.stun=1
  check('a dive goes on',W.dig(m,fx+2,fy+2) and w.mode=='dig' and w.tx==fx+2) rule(4)
  check('the body is below the ground after a stun',m.under)
  -- Nothing reaches a wyrm below the ground, apart from a poison that it took before.
  local hp=m.hp
  h.x,h.y,h.fx,h.fy=m.x-1,m.y,1,0
  check('no aim at a wyrm below the ground',not G.aim(9) and not G.aim(9,true))
  check('no blow reaches a wyrm below the ground',G.hurt(m,50,h)==0 and m.hp==hp)
  check('poison goes on below the ground',G.hurt(m,5)>0 and m.hp<hp)
  local hidden
  local far={}
  function far.hud() hidden=abs(m.x-h.x)>1e5 end
  require 'more.wyrm'.ui(far) x,y=m.x,m.y far.hud()
  check('no dot on the map for a wyrm below the ground',hidden and m.x==x and m.y==y)
  h.x,h.y=fx,fy
  -- One link above the ground is still a link.
  clean() m=G.spawn('trial_rime_wyrm',fx-3,fy-2) w=m.wyrm
  W.dig(m,fx+3,fy+2)
  local least=N+1
  for _=1,240 do
    rule(1/30)
    local n=0 for q=0,N do local _,_,z=link(m,q) if z>-2 then n=n+1 end end
    if n>0 then least=min(least,n) if not W.near(m,m.x,m.y) then error('no link of '..n..' is near') end end
    if m.under and W.near(m,m.x,m.y) then error('a link of a wyrm below the ground is near') end
  end
  check('the body goes down link by link',m.under and least<=2,least)

  -- Into the ground, below it, and out at another place.
  for _,c in ipairs(looks) do local name=c.name if not (trials[name] and trials[name].swim) then
    clean()
    m=G.spawn('trial_'..name,fx-3,fy-2) w=m.wyrm
    local down,up
    check('dig starts',W.dig(m,fx+3,fy+2,{fn=function(e,what) down=what end}))
    check('no ring below the ground',not W.ring(m,fx,fy,3))
    local time=0
    while not down and time<14 do rule(.1) time=time+.1 end
    check(name..' is below the ground',down=='under' and m.under and sqrt((m.x-fx-3)^2+(m.y-fy-2)^2)<1,time)
    m.stun=1
    check('no link and no sign below the ground',not W.near(m,m.x,m.y) and not W.head(m).stun)
    m.stun=0
    check('burst starts',W.burst(m,fx-2,fy+2,{time=.6,dx=1,dy=0,fn=function(e,x,y) up={x,y} end}))
    time=0
    local cry,voice
    voice,G.voice=G.voice,function(e,part) cry=e==m and part end
    while w.mode and time<12 do rule(.1) time=time+.1 end
    G.voice=voice check('a burst has a voice',cry=='call')
    check(name..' comes out at the mark',up and sqrt((up[1]-fx+2)^2+(up[2]-fy-2)^2)<.45,up and up[1]-fx)
    check(name..' is above the ground',not w.mode and not m.under and W.near(m,m.x,m.y),time)
    check(name..' falls in its direction',m.x>fx-1.2 and abs(m.y-fy-2)<2.6,m.x-fx)
    rule(5,function() lead(m,fx+4,fy-4,2.6,1/30) end)
    for q=0,N do local _,_,z=link(m,q) if z<0 then error(name..' keeps a link in the ground') end end
  end end
  -- A wyrm can wait below the ground from the start.
  clean()
  m=G.spawn('trial_blind_wyrm',fx+1,fy+1,{under=true}) rule(1)
  check('starts below the ground',m.under and m.wyrm.phase=='wait' and not W.near(m,m.x,m.y))
  W.burst(m,fx+2,fy+2) rule(4)
  check('comes out for the first time',not m.under and W.near(m,m.x,m.y))
  -- The hero loses a target below the ground. A wyrm that dies there comes up.
  clean()
  m=G.spawn('trial_rime_wyrm',fx+1,fy+1,{under=true}) G.target=m rule(.1)
  check('no target below the ground',G.target~=m)
  G.kill(m,h) rule(3)
  w=m.wyrm
  check('a dead wyrm comes up',w.z==0 and w.body.s[0]==1 and w.body.s[N]==1)
  -- A wyrm above the ground digs before it bursts.
  clean()
  m=G.spawn('trial_rime_wyrm',fx-3,fy-2)
  local hit
  W.burst(m,fx+2,fy+2,{fn=function() hit=true end}) rule(12)
  check('digs before a burst',hit and not m.wyrm.mode)
  -- The ground trembles only when the whole body is below it, also for a burst beside the hole. warn tells the time until the blow.
  clean()
  m=G.spawn('trial_rime_wyrm',fx,fy)
  local warned,shown,blow
  W.burst(m,fx+1,fy+1,{time=.8,warn=function(e,x,y,time) warned,shown=G.time+time,e.under and sqrt((x-fx-1)^2+(y-fy-1)^2)<.4 end,fn=function() blow=G.time end}) rule(12)
  check('the whole body is below the tremble',shown)
  check('the warning ends with the burst',blow and abs(blow-warned)<.09,blow and blow-warned)

  -- The own rules of the creature stop during a ring, and its own function still runs.
  clean()
  local def,calls=X.creatures.trial_orm,0
  def.wyrm=nil def.update=function() calls=calls+1 return false end
  m=G.spawn('trial_orm',fx-4,fy) rule(.5)
  check('own function of a wyrm',calls>5)
  calls=0 W.ring(m,fx,fy,3) rule(.5) check('own function during a ring',calls>5)
  def.wyrm,def.update=nil,nil

  -- The bends of a swimmer go below the water and come out again.
  local sx,sy
  for y=30,D.LAND-30,5 do for x=30,D.W-30,5 do if not sx then
    local ok=true
    for j=-7,7 do for i=-7,7 do ok=ok and World.terrain[World.at(x+i,y+j)]==D.t.water and World.build[World.at(x+i,y+j)]==0 end end
    if ok then sx,sy=x+.5,y+.5 end
  end end end
  check('water for the wyrms',sx)
  clean() h.x,h.y=sx+30,sy
  m=G.spawn('trial_sea_wyrm',sx,sy)
  local low,high=0,0
  for i=1,240 do local a=i/30*.7 lead(m,sx+sin(a)*4,sy+cos(a)*4,2.8,1/30) W.follow(m,1/30) if i>120 then for q=3,N do local _,_,z=link(m,q) if z<0 then low=low+1 elseif z>8 then high=high+1 end end end end
  check('a swimmer shows in bends',low>200 and high>300,low..' '..high)
  -- It dives, moves below the water and comes out with a splash.
  h.x,h.y=sx,sy m.x,m.y=sx-2,sy-2 rule(.5)
  local splash
  check('a swimmer dives',W.burst(m,sx+2,sy+1,{time=.6,fn=function(e,x,y) splash=sqrt((x-sx-2)^2+(y-sy-1)^2) end}))
  local below
  rule(9,function() below=below or m.under end)
  check('a swimmer goes below the water',below)
  check('a swimmer comes out at its mark',splash and splash<.45 and not m.wyrm.mode and not m.under,splash)
  check('a swimmer stays in the water',World.terrain[World.at(m.x,m.y)]==D.t.water)
  h.x,h.y=fx,fy

  -- The parts of the picture. A list replaces the screen, and the stage only counts.
  local fake={budget=950}
  local drawn,shapes,most=0,0,0
  function fake.show(q,now)
    local c=q.cell or {} q.cell=c
    if c.key==q.key and c.look==q.look then return end
    c.key,c.look=q.key,q.look
    if q.pose.body then
      fits(q.look.o.part and 'part '..q.look.o.part or 'ground',q.look,q.angle,q.pose)
      drawn,shapes=drawn+1,shapes+q.look.shapes
    end
  end
  local before=package.loaded.stage
  package.loaded.stage=fake
  local list,lamps={},0
  local draw={push=function(e) list[#list+1]=e end,temp=function() return {} end,lamp=function() lamps=lamps+1 end,visible=function() return true end}
  -- The creatures stand in the list before the packs add their pictures. A fast body skips the pictures of a frame only when film is true.
  local film=false
  local function scene(power)
    list,lamps={},0
    for _,e in ipairs(G.mobs) do e.depth=e.x+e.y list[#list+1]=e if e.wyrm and not film then e.wyrm.new=0 end end
    G.tell('scene',{lampPower=power,list=list},draw)
  end
  local function parts() local n={} for _,e in ipairs(list) do if e.seen then n[#n+1]=e end end return n end
  clean()
  m=G.spawn('trial_gloam_wyrm',fx-4,fy-3) rule(.2) scene()
  check('five parts in the scene',#parts()==5 and drawn==5,#parts()) check('lamps of the gloam wyrm',lamps==4,lamps)
  for _,e in ipairs(list) do if e==m or not (e.depth or e.depth2) then error('the creature of a wyrm stays in the scene') end end
  local shadows=0 for _,e in ipairs(list) do if e.shadow then shadows=shadows+1 end end
  check('a shadow for the links',shadows>10)
  for _,e in ipairs(parts()) do if e.depth2~=e.depth2 or e.z~=e.z then error('the place of a part is not a number') end end
  -- In the dark, the eyes and the feet of the centipede shine.
  scene(.9) check('eyes in the dark',lamps==5,lamps)
  clean() m=G.spawn('trial_centipede',fx-4,fy-3) rule(.2) scene() check('no lamps by day',lamps==0,lamps)
  scene(.9) check('two rows of lights in the dark',lamps==31,lamps)
  clean() m=G.spawn('trial_blind_wyrm',fx-4,fy-3) rule(.2) scene(.9) check('no light from a head without eyes',lamps==0,lamps)
  clean() m=G.spawn('trial_orm',fx-4,fy-3) rule(.2) scene(.9) local awake=lamps
  m.hold='sleep' rule(2) scene(.9) check('no light from closed eyes',awake==1 and lamps==0,awake..' '..lamps)
  -- The weak link shows in its own part only, and it beats.
  clean() m=G.spawn('trial_gloam_wyrm',fx-4,fy-3) rule(.2) scene()
  drawn=0 W.soft(m,10) scene() check('one part shows the weak link',drawn==1 and m.wyrm.body.soft==10,drawn)
  drawn=0 for _=1,90 do rule(1/30) scene() end check('the weak link beats',drawn>10,drawn)
  for _,i in ipairs{0,3,N} do W.soft(m,i) scene() end
  W.soft(m) scene() check('no weak link',not m.wyrm.body.soft)
  clean() m=G.spawn('trial_gloam_wyrm',fx-4,fy-3) rule(1) scene()
  -- A body that lies still needs no new picture.
  local p=parts()
  drawn=0 for _,e in ipairs(p) do e.key0=e.figure.key end
  for _=1,30 do W.follow(m,0) scene() end
  check('no new picture without a movement',drawn==0,drawn)
  -- Around the hero, one part lies behind and one lies in front. The body covers the whole ring.
  W.ring(m,fx,fy,1.6,{speed=5}) rule(8) scene()
  local behind,front=0,0
  for _,e in ipairs(parts()) do if e.depth2<fx+fy-.5 then behind=behind+1 elseif e.depth2>fx+fy+.5 then front=front+1 end end
  check('the hero stands inside the ring',behind>=1 and front>=1,behind..' '..front)
  -- A head that strikes over its own body stands in front of it in the scene.
  h.x,h.y=fx+20,fy+20
  local over=0
  for a=0,7 do
    clean() m=G.spawn('trial_gloam_wyrm',fx-3,fy-3)
    m.fx,m.fy=cos(a*pi/4),sin(a*pi/4) rule(1)
    G.act(m,'sweep',1.2,.6)
    rule(1.1,function()
      scene()
      local b,l=m.wyrm.body,m.wyrm.parts
      for n,p in ipairs(l) do for i=p.from,p.to do if b.on[i]>p.to then
        for q=n+1,#l do if b.on[i]>=l[q].from and b.on[i]<=l[q].to then
          over=over+1
          if p.depth2<l[q].depth2 then error(('the part %d lies on the part %d and stands behind it'):format(n,q)) end
        end end
      end end end
    end)
  end
  check('a head over its own body',over>40,over)
  h.x,h.y=fx,fy
  -- The place of the link j of a part on the screen, as its picture shows it.
  local function seen(p,j) return (p.x-p.y)*16+p.ox[j]-p.ax,(p.x+p.y)*8-p.z-p.lift+p.oy[j]-p.ay end
  -- At a seam, two parts show the same link. Its place in both pictures tells whether the body is whole.
  local function tear(w)
    local worst=0
    for n=1,#w.parts-1 do
      local p,q=w.parts[n],w.parts[n+1]
      if p.on and q.on then
        local ax,ay=seen(p,p.to-p.from)
        local bx,by=seen(q,0)
        worst=max(worst,abs(ax-bx),abs(ay-by))
      end
    end
    return worst
  end
  -- The pictures follow the links. In a run, the body gets its pictures in one frame of two, so the error is larger.
  film=true
  for _,q in ipairs{{1.1,1.3,750},{2.6,3.5,900}} do
    clean() m=G.spawn('trial_gloam_wyrm',fx-4,fy-3) w=m.wyrm
    local worst,apart=0,0
    for i=1,360 do
      if i==60 then drawn,worst=0,0 end
      local a=i/60*.7*q[1]/2.6
      G.time=G.time+1/60
      lead(m,fx+sin(a)*5,fy+sin(2*a)*3.4,q[1],1/60) W.follow(m,1/60) scene()
      for _,e in ipairs(parts()) do for j=0,e.to-e.from do local x,y=seen(e,j) worst=max(worst,abs(x-w.lx[e.from+j]),abs(y-w.ly[e.from+j])) end end
      apart=max(apart,tear(w))
    end
    check('the pictures follow the links at '..q[1],worst<q[2],worst)
    check('no gap at a seam at '..q[1],apart<1.3,apart)
    check('a glide saves pictures at '..q[1],drawn<q[3] and drawn>150,drawn)
  end
  -- With a small budget, a body waits as a whole. All parts show the same moment, and the body that waited longest goes first.
  for _,few in ipairs{100,380} do
    clean() fake.budget=few
    local crowd={}
    for i=1,4 do crowd[i]=G.spawn('trial_gloam_wyrm',fx-4+i*1.6,fy-3+i) end
    for i=1,20 do for _,e in ipairs(crowd) do W.follow(e,1/60) end scene() end
    local apart,late,turns,last=0,0,0,0
    local cell={seen=0}
    crowd[1].figure.cell=cell
    most=0
    for i=1,240 do
      cell.seen=i
      G.time=G.time+1/60
      local a=i/60*.9
      for q,e in ipairs(crowd) do lead(e,fx+cos(a+q)*4,fy+sin(a+q)*4,2.6,1/60) W.follow(e,1/60) end
      shapes=0 scene() most=max(most,shapes)
      if #parts()~=20 then error('a part is absent') end
      for _,e in ipairs(crowd) do apart,late=max(apart,tear(e.wyrm)),max(late,e.wyrm.late) end
      if cell.drawn~=last then turns,last=turns+1,cell.drawn end
    end
    crowd[1].figure.cell=nil
    -- The measurement of the game reads the turns of a body from the figure of its creature.
    check('the turns of a body at a budget of '..few,turns>=55 and turns<=125,turns)
    check('no body tears at a budget of '..few,apart<1.3,apart)
    check('each body gets its turn at a budget of '..few,late<=3,late)
    check('the wyrms keep the budget of '..few,most<=max(237,few*.8),most)
    check('the other figures get a part of the budget of '..few,fake.budget>=few*.3 and fake.budget<few)
  end
  fake.budget,film=950,false clean()
  m=G.spawn('trial_gloam_wyrm',fx-4,fy-3) rule(.2) scene()
  -- The body falls from the head to the tail and then stays.
  G.kill(m,h)
  local b=G.bodies[#G.bodies]
  check('the body keeps its links',b and b.figure and b.figure.wyrm==m.wyrm)
  w=m.wyrm
  rule(.8) check('the head falls first',w.body.fall>.3 and w.body.fall<1)
  local headLow,tailLow=w.body.uz[2],w.body.uz[N-1]
  check('the belly turns from the head to the tail',headLow<tailLow,headLow) rule(2)
  scene() check('a dead wyrm shows',#parts()==5 and w.body.fall==1)
  drawn=0 for _=1,20 do rule(1/30) scene() end check('a dead wyrm lies still',drawn==0,drawn)
  -- A link can lie on another one.
  for i=0,N do if w.body.on[i]==0 and w.body.lift[i]<1 and w.body.z[i]*w.k>16 then error('a dead link hangs in the air') end end
  -- The hero can search a dead wyrm at each link. The body stays where it is.
  local ox,oy=w.x,w.y
  for _,i in ipairs{0,7,14} do
    x,y=link(b,i)
    h.x,h.y=x+.4,y+.3 rule(.1)
    check('the hero searches a dead wyrm at link '..i,sqrt((b.x-h.x)^2+(b.y-h.y)^2)<.75 and w.x==ox and w.y==oy,sqrt((b.x-h.x)^2+(b.y-h.y)^2))
  end
  h.x,h.y=fx,fy
  -- The ring, the bar, the name and the numbers of a blow show at the head. The creature keeps its own place.
  clean()
  m=G.spawn('trial_orm',fx,fy) rule(.2)
  for i=1,60 do lead(m,fx+3,fy,2.6,1/30) W.follow(m,1/30) end
  for i=1,60 do m.fx,m.fy=-1,0 G.time=G.time+1/30 W.follow(m,1/30) end
  x,y=link(m,0)
  m.ring,m.bar={255,0,0},.5 scene()
  local ring,bar
  for _,e in ipairs(list) do if e.ring then ring=e elseif e.bar then bar=e end end
  check('the ring lies below the head',ring and sqrt((ring.x-x)^2+(ring.y-y)^2)<.2 and not m.ring)
  check('the bar shows above the head',bar and sqrt((bar.x-x)^2+(bar.y-y)^2)<.2 and bar.tall>0 and bar.tall<66 and not m.bar,bar and bar.tall)
  local kx,ky,kz,kt=m.x,m.y,m.z,m.tall
  local screen,seen={}
  function screen.hud() seen={m.x,m.y,m.tall} end
  require 'more.wyrm'.ui(screen) screen.hud()
  check('the name shows above the head',sqrt((seen[1]-x)^2+(seen[2]-y)^2)<.2 and seen[3]==bar.tall)
  G.floats={} G.float(m,'7')
  local f=G.floats[1]
  check('a number flies up from the head',f and f.s=='7' and sqrt((f.x-x)^2+(f.y-y)^2)<.2)
  G.floats={} G.float(h,'3') check('a number of the hero',G.floats[1].x==h.x)
  check('the creature keeps its place',m.x==kx and m.y==ky and m.z==kz and m.tall==kt and sqrt((x-kx)^2+(y-ky)^2)>1)
  -- The marks of a creature below the ground stay hidden.
  clean()
  m=G.spawn('trial_rime_wyrm',fx,fy,{under=true}) rule(.1) m.ring,m.bar={255,0,0},.5 scene()
  check('no marks above a wyrm below the ground',not m.ring and not m.bar and #parts()==0)
  for _,e in ipairs(list) do if e.ring or e.bar then error('a mark above a wyrm below the ground') end end
  -- A champion is larger than its kind. The ring of its metal lies at the head, and its name keeps the colour.
  local grow=G.grow
  G.grow=function(l,k) local q={} for n,v in pairs(l) do q[n]=v end q.grown,q.size=(l.grown or 1)*k,l.size*k return q end
  clean()
  m=G.spawn('trial_rime_wyrm',fx,fy) w=m.wyrm
  local size,length=w.k,w.gap
  m.look,m.metal,m.halo,m.broad=G.grow(m.look,1.2),{208,224,242,glow={150,172,205,44}},1.1,1.1
  -- The ring follows the head slowly, so the creature stands still here.
  for i=1,60 do m.fx,m.fy=1,0 G.time=G.time+1/30 W.follow(m,1/30) end
  scene()
  check('a champion is larger',abs(w.k/size-1.2)<1e-6 and abs(w.gap/length-1.2)<1e-6 and abs(gap(m,12)/w.gap-1)<.15,w.k)
  check('the parts of a champion',#parts()==5 and abs(parts()[1].look.size/size-1.2)<1e-6)
  ring=nil for _,e in ipairs(list) do if e.metal then ring=e end end
  x,y=link(m,0)
  check('the metal ring lies below the head',ring and ring.halo==1.1 and sqrt((ring.x-x)^2+(ring.y-y)^2)<.2 and not m.metal and not m.broad)
  function screen.hud() seen=m.metal end
  require 'more.wyrm'.ui(screen) screen.hud()
  check('the name has the colour of the metal',seen and seen[1]==208 and not m.metal)
  G.grow=grow
  -- A whole way below the ground shows holes, mounds and lumps of earth.
  clean()
  m=G.spawn('trial_fafnir',fx-3,fy-2) W.burst(m,fx+2,fy+2)
  local pits,mounds,sprays=0,0,0
  rule(11,function() scene() for _,e in ipairs(list) do local o=e.figure and e.figure.look and e.figure.look.o
    if o then if o.what=='pit' then pits=pits+1 elseif o.what=='mound' then mounds=mounds+1 elseif o.what=='spray' then sprays=sprays+1 end end end end)
  check('the ground breaks',pits>60 and mounds>60 and sprays>20,pits..' '..mounds..' '..sprays)
  package.loaded.stage=before

  -- The rules of a frame make no garbage. The compiler stores its code in the same memory, so it is off here.
  clean()
  m=G.spawn('trial_rime_wyrm',fx,fy)
  for i=1,400 do local a=i/60 lead(m,fx+sin(a)*4,fy+cos(a)*4,2.6,1/60) W.follow(m,1/60) end
  jit.off() jit.flush()
  collectgarbage() collectgarbage'stop'
  local kb=collectgarbage'count'
  for i=1,600 do local a=i/60 m.x,m.y=fx+sin(a)*4,fy+cos(a)*4 W.follow(m,1/60) end
  kb=collectgarbage'count'-kb
  collectgarbage'restart' jit.on()
  check('no garbage in follow',kb<2,kb)

  for _,q in ipairs(grown) do World.thing[q[1]],World.block[q[1]]=q[2],q[3] end
  for _,c in ipairs(looks) do X.creatures['trial_'..c.name]=nil end
  G.look=named
  clean()
end
return T

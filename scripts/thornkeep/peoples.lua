-- The rules test of the elves, the pirates and the Ashkai.
local T={}
-- The most shapes of each figure, with the things that it takes only for one movement. Few of them show at the same time.
local most={
  elf_elder=130,elf_bowyer=100,elf_guard=136,elf_guard_2=136,elf_guard_blade=150,elf_hunter=115,
  pirate_deckhand=130,pirate_deckhand_2=130,pirate_deckhand_3=144,pirate_deckhand_4=144,pirate_deckhand2=130,pirate_gunner=130,pirate_gunner_2=130,pirate_bosun=120,
  pirate_cook=105,ship_cook=92,pirate_captain=146,pirate_lookout=112,orla_marr=150,navigator=100,ship_gunner=110,old_salt=120,
  ashkai_hunter=134,ashkai_huntress=134,ashkai_scout=115,ashkai_singer=105,ashkai_rider_foot=118,ashkai_rider=240,reed_rider=240,ashkai_hunter_bare=118,ashkai_huntress_bare=118,ashkai_huntress_spear=134,ashkai_elder=128,ashkai_elder_2=118,ashkai_carver=112,ashkai_cook=96,ashkai_child_3=92,
  reed_man=95,reed_man_2=118,reed_woman=95,reed_woman_3=108,boatwright=108,boatwright_2=102,eel_cook=96,reed_guard=134,reed_guard_2=146,reed_banker=105,star_mage=145}
function T.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end

function T.test(kit)
  local check=kit.check
  local ffi=require 'ffi'
  local models,cast,motion,Rig=require 'models',require 'cast',require 'motion',require 'rig'
  local abs,max,min,sqrt,pi,cos,sin=math.abs,math.max,math.min,math.sqrt,math.pi,math.cos,math.sin
  local N,Z=Rig.N,Rig.Z
  local HIP,CHEST,HEAD,GROUND,FOOT,HAND,TOOL,ARROW=1,3,4,5,10,16,18,187
  local out=ffi.new('tk_shape[?]',1024)
  local new,old=ffi.new('double[?]',1024*7),ffi.new('double[?]',1024*7)
  local plans={elf=true,pirate=true,ashkai=true,parrot=true}
  local names,looks={},{}
  for _,c in ipairs(cast) do if plans[c.model] and cast[c.name]==c then names[#names+1]=c.name looks[c.name]=models.look(c.model,c.o) end end

  -- Helpers ----------------------------------------------------------------------
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=false,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0,turn=0,hop=0,form=1,blows=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(look,angle,p) ffi.fill(out,ffi.sizeof(out)) return models.trace(look,angle,p,out,0) end
  -- One wrong number makes the whole sum wrong.
  local function good(n)
    local sum=0
    for i=0,n-1 do local s=out[i] sum=sum+abs(s.ax)+abs(s.ay)+abs(s.az)+abs(s.aw)+abs(s.bx)+abs(s.by)+abs(s.bz)+abs(s.bw)+abs(s.cx)+abs(s.cy)+abs(s.cz)+abs(s.cw) end
    return sum<1e9
  end
  -- Write three points and the size of each shape, in pixels at double size. A hidden shape has the size 0.
  local function snap(look,to)
    local k,i=Rig.k,0
    local function point(n,x,y,z,j) local m=N+n*12 to[i+j],to[i+j+1]=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7] end
    for q=0,look.limbCount-1 do
      local l=look.limbs[q]
      point(l.n1,l.x1,l.y1,l.z1,0) point(l.n2,l.x2,l.y2,l.z2,2) point(l.n2,l.x2,l.y2,l.z2,4)
      to[i+6]=Z[l.n1]>0 and max(l.r1*Z[l.n1],l.r2*Z[l.n2])*k or 0 i=i+7
    end
    for q=0,look.eggCount-1 do
      local l=look.eggs[q]
      local m=N+l.n*12
      for j=0,4,2 do point(l.n,l.x,l.y,l.z,j) end
      to[i+6]=Z[l.n]*max(l.rx*sqrt(m[0]^2+m[4]^2+m[8]^2),l.ry*sqrt(m[1]^2+m[5]^2+m[9]^2)) i=i+7
    end
    for q=0,look.faceCount-1 do
      local l=look.faces[q]
      point(l.n1,l.x1,l.y1,l.z1,0) point(l.n2,l.x2,l.y2,l.z2,2) point(l.n3,l.x3,l.y3,l.z3,4)
      to[i+6]=Z[l.n1]>0 and 9 or 0 i=i+7
    end
    return i
  end
  -- Return the largest way of a part between two pictures. A part that grows or goes away does not count.
  local function way(n)
    local d=0
    for i=0,n-1,7 do if new[i+6]>1.5 and old[i+6]>1.5 then for j=i,i+4,2 do d=max(d,(new[j]-old[j])^2+(new[j+1]-old[j+1])^2) end end end
    return sqrt(d)
  end
  -- Return the place of a node, or of a point on its axis, in units of the figure: forward, left and up from the feet or from the node b.
  local function place(n,far,b)
    local m,q=N+n*12,N+(b or GROUND)*12
    local x,y,z=m[3]-q[3]+m[0]*(far or 0),m[7]-q[7]+m[4]*(far or 0),m[11]-q[11]+m[8]*(far or 0)
    local k=q[0]^2+q[4]^2+q[8]^2
    return (q[0]*x+q[4]*y+q[8]*z)/k,(q[1]*x+q[5]*y+q[9]*z)/k,(q[2]*x+q[6]*y+q[10]*z)/k
  end
  -- Return the height of the highest part of the body above the ground, in units of the figure.
  local function top() local z=0 for _,n in ipairs{1,3,4,8,9,12,13} do if Z[n]>0 then z=max(z,(select(3,place(n)))) end end return z end

  -- Return the height of the lowest shape above the ground, in units of the figure.
  local function sunk(look)
    local q,h=N+GROUND*12,1e9
    local k=q[2]^2+q[6]^2+q[10]^2
    local function point(n,x,y,z,r)
      if Z[n]<=0 then return end
      local m=N+n*12
      h=min(h,(q[2]*(m[0]*x+m[1]*y+m[2]*z+m[3]-q[3])+q[6]*(m[4]*x+m[5]*y+m[6]*z+m[7]-q[7])+q[10]*(m[8]*x+m[9]*y+m[10]*z+m[11]-q[11]))/k-r)
    end
    for i=0,look.limbCount-1 do local l=look.limbs[i] if Z[l.n1]>0 and Z[l.n2]>0 then point(l.n1,l.x1,l.y1,l.z1,l.r1) point(l.n2,l.x2,l.y2,l.z2,l.r2) end end
    for i=0,look.faceCount-1 do local l=look.faces[i] point(l.n1,l.x1,l.y1,l.z1,0) point(l.n2,l.x2,l.y2,l.z2,0) point(l.n3,l.x3,l.y3,l.z3,0) end
    return h
  end

  -- Each people -------------------------------------------------------------------
  local rows={
    elf={'elf_elder','elf_smith','elf_bowyer','elf_weaver','elf_herbalist','elf_scholar','elf_innkeeper','elf_stable','elf_ferry','elf_guard','elf_guard_blade','elf_child','elf_child_2','elf_child_3','elf_singer','elf_gardener','elf_hunter'},
    pirate={'pirate_deckhand','pirate_deckhand2','pirate_gunner','pirate_bosun','pirate_cook','pirate_boy','pirate_boy_2','pirate_boy_3','pirate_captain','orla_marr'},
    parrot={'parrot','parrot_fly'},
    ashkai={'ashkai_hunter','ashkai_huntress','ashkai_scout','ashkai_singer','ashkai_rider','ashkai_elder','ashkai_elder_2','ashkai_carver','ashkai_cook','ashkai_child','ashkai_child_2','ashkai_child_3','reed_man','reed_woman','boatwright','eel_cook','reed_guard','star_mage','reed_rider'}}
  for plan,list in pairs(rows) do for _,name in ipairs(list) do check(name..' is of the plan '..plan,cast[name] and cast[name].model==plan) end end
  local needs={
    elf={'flinch','roar','heavy','sweep','throw','leap','cast','raise','greet','sing','play','dance','gather','read','sit','kneel','look','laugh','hop','hide'},
    pirate={'flinch','roar','heavy','sweep','throw','shoot','load','hook','swing','row','dice','drink','sing','dance','carry','cheer','sleep','yield','look','hop','hide'},
    parrot={'flinch','roar','fly','look','sing'},
    ashkai={'flinch','roar','heavy','sweep','throw','blow','rope','leap','sneak','sing','drum','dance1','dance2','dance3','greet','point','carve','sit','cheer','give','kneel','laugh','hop','hide'}}
  -- A second thread draws the figures, so a look holds only numbers, words, truth values and lists of them.
  local function plain(t) for _,v in pairs(t) do local k=type(v) if k=='table' and not plain(v) or k~='table' and k~='number' and k~='string' and k~='boolean' then return false end end return true end
  for _,name in ipairs(names) do
    local look,c=looks[name],cast[name]
    check('the options of '..name..' are plain',plain(c.o))
    check('shapes of '..name,look.shapes-(look.m.face or 0)<=(most[name] or 90),look.shapes)
    check('the number of movements of '..name,#look.acts<=38,#look.acts)
    for _,id in ipairs(needs[look.model]) do check(name..' knows '..id,look.acts[id]) end
    for _,q in ipairs(look.idle or {}) do check('a small movement of '..name,look.acts[q[1]] and q[2]>0) end
  end
  -- The new clothes and weapons belong to these peoples only, so they need no icon.
  local Arms,Clothes=require 'arms',require 'clothes'
  for _,l in ipairs{Arms.order or {},Clothes.order or {}} do for _,id in ipairs(l) do check('no icon for '..tostring(id),id~='elf_bow' and id~='reed_spear' and id~='seashirt' and id~='reedskirt') end end

  -- The pictures -------------------------------------------------------------------
  for _,name in ipairs(names) do
    local look=looks[name]
    local function film(id,list)
      local sane,deep,wide,high=true,0,0,0
      for i,o in ipairs(list) do for a=i%4,7,4 do
        local n=draw(look,a*pi/4,pose(o))
        sane=sane and n<=look.shapes and good(n)
        for i=0,n-1 do if out[i].a<32 then deep=max(deep,abs(out[i].az)+out[i].aw,abs(out[i].bz)+out[i].bw) end end
        local x0,y0,x1,y1=Rig.bounds()
        wide,high=max(wide,x1-x0),max(high,y1-y0)
      end end
      check('numbers of '..name..' '..id,sane)
      check('the picture of '..name..' '..id,wide<=500 and high<=500 and deep<=250,('%d by %d pixels, depth %d'):format(wide,high,deep))
    end
    local list={}
    for i=0,7 do
      local u=i/8
      for _,o in ipairs{{time=u*4},{time=u*4,anger=1},{pace=1,step=u},{pace=1,run=1,step=u},{fall=u+.125},{wind=1-u,hit=u,blows=i%2},{hit=1-u,follow=u,blows=i%2,pace=.5,step=u}} do list[#list+1]=o end
    end
    film('on its feet',list)
    -- A thing that is away leaves no long thorn between a node that shows and one that does not.
    draw(look,1,pose{time=.5})
    local thorn
    for q=0,look.limbCount-1 do
      local l=look.limbs[q]
      if Rig.k>0 and (Z[l.n1]>0)~=(Z[l.n2]>0) then local a,b=N+l.n1*12,N+l.n2*12 if (a[3]-b[3])^2+(a[7]-b[7])^2>20^2 then thorn=l.n1..' '..l.n2 end end
    end
    check(name..' shows no thorn',not thorn,thorn)
    -- The lists of a rider and of a child differ, so a movement counts when the look has it.
    for _,id in ipairs(look.acts) do
      list={}
      for i=0,6 do
        local u=i/6
        local wind,hit,follow=u<.42 and min(1,u*5) or 0,u>=.42 and u<.55 and 1 or 0,u>=.55 and 1-(u-.55)/.45 or 0
        list[#list+1]={act=id,u=u*.99,k=1,at=.5,wind=wind,hit=hit,follow=follow}
        list[#list+1]={act=id,u=u*.99,k=1,free=true}
        if i%2==0 then list[#list+1]={act=id,u=1,k=u,time=u*3.9} end
      end
      list[#list+1]={act=id,u=0,k=.2,at=0,wind=.6,hit=.4}
      film(id,list)
      draw(look,1,pose{time=.5}) snap(look,old)
      draw(look,1,pose{act=id,u=.7,k=0,time=.5})
      local rest=way(snap(look,new))
      check('the end of '..name..' '..id,rest<.1,rest)
    end
  end
  -- Each movement that the brief names shows on a figure of its people.
  for _,name in ipairs{'elf_guard','elf_guard_blade','elf_singer','pirate_deckhand','pirate_gunner','pirate_bosun','orla_marr','ashkai_hunter','ashkai_huntress','ashkai_scout','ashkai_singer','ashkai_carver'} do
    local look=looks[name]
    for _,id in ipairs(needs[look.model]) do if id~='hop' and id~='hide' and (id~='load' or name=='pirate_gunner') then
      local moves=0
      draw(look,1,pose{time=.5}) snap(look,old)
      for i=1,9 do draw(look,1,pose{act=id,u=i/10,k=1,time=.5}) moves=max(moves,way(snap(look,new))) end
      draw(look,1,pose{act=id,u=1,k=1,time=.5}) moves=max(moves,way(snap(look,new)))
      check(name..' moves in '..id,moves>5,moves)
    end end
  end

  -- How each people stands and what its movements do ---------------------------------
  local function at(look,o) draw(look,0,pose(o)) end
  local function height(name) at(looks[name],{}) return (select(3,place(HEAD))) end
  at(models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c}),{})
  local person=select(3,place(HEAD))
  check('an elf is higher than a person',height('elf_guard')>person*1.05 and height('elf_guard')<person*1.14,height('elf_guard')/person)
  -- The bend of the knees: how much lower the hip stands than its place on straight legs.
  local function bend(name) local l=looks[name] at(l,{}) return l.m.hip-(select(3,place(HIP))) end
  check('an elf stands straight, and a pirate has bent knees',bend('elf_guard')<.8 and bend('pirate_deckhand')>bend('elf_guard')+1,('%.2f %.2f'):format(bend('elf_guard'),bend('pirate_deckhand')))
  local function step(name) local l=looks[name] at(l,{}) local _,a=place(FOOT) local _,b=place(FOOT+1) return a-b end
  check('a pirate stands wide',step('pirate_deckhand')>step('elf_guard')+1.5 and step('pirate_deckhand')>step('ashkai_hunter')+1.5,('%.1f %.1f %.1f'):format(step('pirate_deckhand'),step('elf_guard'),step('ashkai_hunter')))
  -- The Ashkai stand on the front of the foot: the axis of the foot points down.
  local function heel(name) at(looks[name],{}) local _,_,a=place(FOOT) local _,_,b=place(FOOT,2) return a-b end
  check('an Ashkai stands on the front of the foot',heel('ashkai_hunter')>heel('elf_guard')+.2 and heel('ashkai_hunter')>.4,('%.2f %.2f'):format(heel('ashkai_hunter'),heel('elf_guard')))
  -- The string comes to the cheek, and the arrow leaves at the blow.
  for _,name in ipairs{'elf_guard','ashkai_huntress'} do
    local l=looks[name]
    at(l,{wind=1}) local x,y,z=place(HAND+1,0,HEAD) local arrow=Z[ARROW]
    check('the hand of '..name..' is at the cheek',sqrt(x*x+y*y+z*z)<5.4 and arrow>0,('%.1f %.1f %.1f %.1f'):format(x,y,z,arrow))
    at(l,{hit=1}) check('the arrow of '..name..' is away',Z[ARROW]==0)
  end
  -- The spear leaves the hand, and the pipe is at the mouth.
  local l=looks.ashkai_hunter
  at(l,{act='throw',u=.45,k=1,at=.5,wind=1}) local held=Z[TOOL]
  at(l,{act='throw',u=.62,k=1,at=.5,follow=.8}) check('the spear flies',held>.9 and Z[TOOL]==0,('%.2f %.2f'):format(held,Z[TOOL]))
  l=looks.ashkai_scout
  at(l,{act='blow',u=.48,k=1,at=.5,wind=1})
  local x,y,z=place(TOOL,-7.4,HEAD)
  check('the pipe is at the mouth',x>0 and x<5 and abs(y)<1.2 and z<0 and z>-3,('%.1f %.1f %.1f'):format(x,y,z))
  -- The rope goes around above the head and then flies far to the front.
  l=looks.ashkai_rider_foot
  local LOOP=148
  at(l,{act='rope',u=.4,k=1,at=.55,wind=1}) local _,_,up=place(LOOP) local _,_,head=place(HEAD)
  at(l,{act='rope',u=.58,k=1,at=.55,follow=.95}) local far,_,low=place(LOOP)
  check('the rope circles above the head and flies',up>head+4 and far>28 and low<16,('%.1f %.1f %.1f %.1f'):format(up,head,far,low))
  -- The left hand and the right hand meet the drum in turn.
  l=looks.ashkai_singer
  local function hands(t) at(l,{act='drum',u=1,k=1,time=t}) local _,_,a=place(HAND) local _,_,b=place(HAND+1) return a,b end
  local l1,r1=hands(0) local l2,r2=hands(2/16)
  check('the hands of the singer drum in turn',r1<r2-1 and l2<l1-1,('%.1f %.1f %.1f %.1f'):format(l1,r1,l2,r2))
  -- The chain of the bosun and the gun of the gunner.
  l=looks.pirate_bosun
  at(l,{act='hook',u=.6,k=1,at=.5,follow=.9}) check('the hook flies on its chain',Z[160]>0 and (select(1,place(165)))>12,(select(1,place(165))))
  at(l,{}) check('the chain is away at rest',Z[160]==0)
  -- The rope of a swing. On a ship the rules draw the rope to the yard, and the state 1 tells it.
  l=looks.orla_marr
  at(l,{act='swing',u=.4,k=1,at=.6,wind=1}) local own=Z[151]
  at(l,{act='swing',u=.4,k=1,at=.6,wind=1,extra=1}) check('one rope for a swing',own==1 and Z[151]==0)

  -- The movements in the game ------------------------------------------------------
  -- The length of each movement and the moment of its blow. The others stay as poses.
  local times={flinch={.35},roar={1.5},heavy={1.5,.8},sweep={1.4,.7},throw={1.5,.8},leap={1.3,.7},cast={1.2,.6},raise={1.2,.6},greet={1.6},gather={2.6},look={2.4},laugh={1.8},cheer={1.5},shift={3},hop={1.3},
    shoot={1.4,.8},load={2.4},hook={1.7,.8},swing={1.5,.8},drink={2},whistle={1},scratch={1.8},fold={2},stomp={1.2,.6},blow={1.5,.8},rope={1.8,1},point={1.8},give={1.8},fly={1.4}}
  local function figure(angle,o)
    local e={def={time=1.2},x=0,y=0,z=0,fx=cos(angle*pi/4+pi/4),fy=sin(angle*pi/4+pi/4),cool=0}
    for k,v in pairs(o or {}) do e[k]=v end
    return e
  end
  for _,name in ipairs{'elf_guard','elf_guard_blade','elf_singer','elf_child','pirate_deckhand','pirate_gunner','pirate_bosun','pirate_boy','orla_marr','parrot','ashkai_hunter','ashkai_huntress','ashkai_scout','ashkai_singer','ashkai_carver','ashkai_rider_foot','ashkai_child'} do
    local look=looks[name]
    for _,id in ipairs(look.acts) do
      local q=times[id]
      local jump,when=0
      for angle=0,7,look.idle and 1 or 2 do
        local e=figure(angle,angle%2==1 and {target={x=9,y=9}} or nil)
        local now,key,a=0
        for _=1,30 do now=now+1/60 a=motion.update(e,look,now,64) a.wait=1e9 end
        draw(look,a.angle,a.pose) snap(look,old)
        local time=q and q[1] or 2.6
        if q then e.poseId,e.poseT,e.pose,e.poseAt=id,time,time,q[2] else e.hold=id end
        for f=1,time*60+30 do
          now=now+1/60
          if q then e.pose=max(0,e.pose-1/60) elseif f>time*60 then e.hold=nil end
          a=motion.update(e,look,now,64) a.wait=1e9
          if a.key~=key then
            key=a.key
            draw(look,a.angle,a.pose)
            local d,t=way(snap(look,new)),f/60
            if not (q and q[2] and t>q[2]-.25 and t<q[2]+.32) and d>jump then jump,when=d,t end
            new,old=old,new
          end
        end
      end
      check('no jump in '..id..' of '..name,jump<80,('%.1f at %.2f'):format(jump,when or 0))
    end
    -- The fall. The body lies on the ground and does not move any more.
    local e=figure(7) local now=0
    local a for _=1,30 do now=now+1/60 a=motion.update(e,look,now,64) end
    draw(look,a.angle,a.pose) snap(look,old)
    local stood,jump,still=top(),0,0
    e.body,e.age=true,0
    for f=1,60*4 do
      now,e.age=now+1/60,e.age+1/60 a=motion.update(e,look,now,64)
      draw(look,a.angle,a.pose)
      local d=way(snap(look,new)) jump=max(jump,d)
      -- The wind still moves the hair and the clothes by less than one pixel.
      if d>2 then still=f end
      new,old=old,new
    end
    check('the fall of '..name,jump<80,jump)
    if look.model~='parrot' then check(name..' does not fall into the ground',sunk(look)>-3.5,sunk(look)) end
    if look.model~='parrot' then check(name..' lies on the ground',top()<stood*.62,top()/stood) end
    check(name..' comes to rest',still<60*3.6,still/60)
  end
  -- No body, blade or shaft goes into the ground, whatever the weapon and the height of a figure.
  for _,name in ipairs(names) do local look=looks[name] if look.model~='parrot' and not look.o.mount then
    local list={'walk','run','fall'} for _,id in ipairs(look.acts) do list[#list+1]=id end
    for _,id in ipairs(list) do
      local q,deep,when=times[id],0,0
      local e=figure(1) local now,a=0
      for _=1,30 do now=now+1/60 a=motion.update(e,look,now,64) a.wait=1e9 end
      if id=='fall' then e.body,e.age=true,0 elseif q then e.poseId,e.poseT,e.pose,e.poseAt=id,q[1],q[1],q[2] elseif look.acts[id] then e.hold=id end
      for f=1,(q and q[1] or 2)*60 do
        now=now+1/60
        if id=='walk' or id=='run' then e.x=e.x+(id=='walk' and 1.7 or 4.6)/60 end
        if e.pose then e.pose=max(0,e.pose-1/60) end
        if e.age then e.age=e.age+1/60 end
        a=motion.update(e,look,now,64) a.wait=1e9
        if f%5==0 then draw(look,a.angle,a.pose) local z=sunk(look) if z<deep then deep,when=z,f/60 end end
      end
      check(name..' stays above the ground in '..id,deep>-4,('%.1f at %.2f'):format(deep,when))
    end
  end end
  -- Two who dance began at different moments, and they still have the same beat.
  for name,id in pairs{ashkai_hunter='dance1',ashkai_singer='drum',elf_singer='dance',pirate_deckhand='sing'} do
    local a,b=figure(1,{hold=id}),figure(1,{hold=id})
    local now,p,q=0
    for i=1,240 do now=now+1/60 p=motion.update(a,looks[name],now,64) if i>70 then q=motion.update(b,looks[name],now,64) end end
    check('one beat for two of '..name,p.time==q.time and p.time>0,('%s %s'):format(p.time,q.time))
  end

  -- The rules that change what a pirate holds
  local captain=require 'more.captain'
  if captain.carry then
    local m={look=looks.pirate_cook} captain.carry(m,'keg') check('the cook carries a keg',m.look.model=='pirate' and m.look.o.haul=='keg' and not m.look.o.ladle)
    captain.carry(m) check('the ladle comes back',m.look==looks.pirate_cook)
  end
  local ship=require 'ship'
  if ship.dress then
    local m={look=looks.pirate_deckhand} ship.dress(m,true)
    check('a pirate holds the wheel',m.look.model=='pirate' and m.look.o.steer and not m.look.o.weapon)
    at(m.look,{}) local _,a,h=place(HAND,0) local _,b=place(HAND+1,0) check('two hands on the wheel',a>4 and b<-4 and h>14,('%.1f %.1f %.1f'):format(a,b,h))
    ship.dress(m,false) check('the cutlass comes back',m.look==looks.pirate_deckhand)
  end
  -- The homes of the peoples show them.
  for who,plan in pairs{reed_guard='ashkai',eel_cook='ashkai',star_mage='ashkai',elf_innkeeper='elf',pirate_lookout='pirate'} do check(who..' shows the new people',cast[who].model==plan) end
  local known={}
  for _,p in ipairs(require 'places'.people) do known[p.name]=true end
  for name,look in pairs(cast.persons) do check(name..' lives in the world and has a look',known[name] and cast[look],look) end
end
return T

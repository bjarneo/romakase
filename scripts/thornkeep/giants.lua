-- The rules test of the giants: each movement of a golem, a treant and a ghost, and the giants that sleep.
local T={}
function T.test(kit)
  local G,X,World,check,run=kit.G,kit.X,kit.World,kit.check,kit.run
  local ffi=require 'ffi'
  local models,cast,motion,Rig,pack=require 'models',require 'cast',require 'motion',require 'rig',require 'more.giants'
  local abs,max,min,sqrt,pi=math.abs,math.max,math.min,math.sqrt,math.pi
  local out,old=ffi.new('tk_shape[?]',1024),ffi.new('tk_shape[?]',1024)
  local names={'ax','ay','az','aw','bx','by','bz','bw','cx','cy','cz','cw'}
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,cast=0,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(look,angle,p,to) ffi.fill(to,ffi.sizeof(to)) return models.trace(look,angle,p,to,0) end
  -- Return true when the first n shapes have good numbers.
  local function good(a,n) for i=0,n-1 do for _,k in ipairs(names) do local v=a[i][k] if v~=v or abs(v)>1e6 then return false end end end return true end
  -- Return the largest difference between the numbers of two pictures.
  local function gap(a,b,n) local d=0 for i=0,n-1 do for _,k in ipairs(names) do d=max(d,abs(a[i][k]-b[i][k])) end end return d end

  -- The pictures -----------------------------------------------------------------
  -- Most shapes of a creature: a wraith comes in groups, and Widow Wind is a lord.
  local most={golem=110,ember_golem=110,ice_golem=110,treant=140,blight=140,wraith=90,widow_wind=260}
  local needs={golem={'flinch','roar','heavy','throw','stomp','sweep','kneel','wake'},treant={'flinch','roar','heavy','sweep','stomp','root','raise','sleep','wake'},
    ghost={'flinch','roar','heavy','sweep','fade','raise','reach','cast','web'}}
  local stays={kneel=true,sleep=true}
  for name,limit in pairs(most) do
    local look=models.look(cast[name].model,cast[name].o)
    check('shapes of '..name,look.shapes-(look.m.face or 0)<=limit,look.shapes)
    for _,id in ipairs(needs[look.model]) do check(name..' knows '..id,look.acts[id]) end
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>0) end
    for _,id in ipairs(look.acts) do
      local size,deep,sane,moves=true,0,true,0
      for i=0,12 do
        -- The rise before the blow, the blow and the way back.
        local u=i/12
        local p=pose{act=id,u=stays[id] and 1 or u,k=stays[id] and u or 1,at=.5,wind=max(0,min(1,u*5))*(u<.42 and 1 or 0),hit=u>=.42 and u<.55 and 1 or 0,follow=u>=.55 and 1-(u-.55)/.45 or 0,time=i/4%4,step=u}
        for a=0,7 do
          local n=draw(look,a*pi/4,p,out)
          sane=sane and good(out,n)
          for j=0,n-1 do if out[j].a<32 then deep=max(deep,abs(out[j].az),abs(out[j].bz)) end end
          local x0,y0,x1,y1=Rig.bounds()
          if x1-x0>400 or y1-y0>400 or x0<-300 or y0<-380 then size=false end
        end
        local n=draw(look,0,p,out)
        draw(look,0,pose{time=p.time},old)
        moves=max(moves,gap(out,old,n))
      end
      -- A blow can come at the first moment of a movement.
      sane=sane and good(out,draw(look,1,pose{act=id,u=0,k=.2,at=0,wind=.6,hit=.4},out))
      check('numbers of '..name..' '..id,sane)
      check('the picture of '..name..' '..id,size and deep<250,deep)
      check(name..' moves in '..id,moves>6,moves)
      -- Without a weight, a movement leaves the normal pose alone.
      local n=draw(look,1,pose{act=id,u=.5,time=.5},out)
      draw(look,1,pose{time=.5},old)
      check('the end of '..name..' '..id,gap(out,old,n)<.01,gap(out,old,n))
    end
  end
  -- Return the height of the highest shape above the ground.
  local function height(look,p) draw(look,0,p,out) local _,y0=Rig.bounds() return -y0 end
  for _,name in ipairs{'golem','ember_golem','ice_golem'} do
    local look=models.look(cast[name].model,cast[name].o)
    check('the heap of '..name,height(look,pose{act='kneel',u=1,k=1})<.62*height(look,pose()))
  end
  -- A roar with a blow gathers first and opens at the blow. Without a blow it opens at once.
  for _,name in ipairs{'golem','treant','blight','wraith','widow_wind'} do
    local look=models.look(cast[name].model,cast[name].o)
    local low,high=height(look,pose{act='roar',u=.45,k=1,at=.55}),height(look,pose{act='roar',u=.6,k=1,at=.55})
    check('the roar of '..name,high>low*1.1 and height(look,pose{act='roar',u=.45,k=1})>low*1.1,high/low)
  end
  -- A ghost turns into mist and comes back. Its hood, node 24, is whole or absent, because small parts of a hood come apart.
  for _,name in ipairs{'wraith','widow_wind'} do for _,id in ipairs{'fade','flinch'} do
    local look=models.look(cast[name].model,cast[name].o)
    local whole,gone,part=0,0,0
    for i=0,60 do
      draw(look,1,pose{act=id,u=i/60*.99,k=min(1,i/8,(60-i)/8)},out)
      local z=Rig.Z[24]
      if z==1 then whole=whole+1 elseif z==0 then gone=gone+1 else part=part+1 end
    end
    check('the hood of '..name..' in '..id,whole>10 and gone>10 and part==0,part)
  end end
  for name,from in pairs{golem='kneel',ice_golem='kneel',treant='sleep',blight='sleep'} do
    local look=models.look(cast[name].model,cast[name].o)
    check('the start of wake',look.joins.wake==from and look.acts[from])
    -- The small stones and leaves of a movement are hidden at its start, so only the shapes with a size count.
    local n=draw(look,1,pose{act=from,u=1,k=1},old)
    draw(look,1,pose{act='wake',u=0,k=1},out)
    local d=0
    for i=0,n-1 do if out[i].aw>.2 and old[i].aw>.2 then d=max(d,abs(out[i].ax-old[i].ax),abs(out[i].ay-old[i].ay)) end end
    check(name..' wakes up from its sleep',d<3,d)
  end
  -- A movement in the game: 60 pictures in one second. from is a pose that stays before the movement, such as sleep.
  local N,Z=Rig.N,Rig.Z
  -- Return the place of a node in the axes of the root: forward, left and up.
  local function place(n)
    local m,k=N+n*12,N[0]^2+N[4]^2+N[8]^2
    local x,y,z=m[3]-N[3],m[7]-N[7],m[11]-N[11]
    return (N[0]*x+N[4]*y+N[8]*z)/k,(N[1]*x+N[5]*y+N[9]*z)/k,(N[2]*x+N[6]*y+N[10]*z)/k
  end
  -- Return the slide of the two feet on the ground, the most pictures without a change before the blow, the largest step of a part
  -- in the last pictures, and the largest step of the stone, node 22, that a golem takes from the ground.
  local function play(name,id,time,at,from)
    local look=models.look(cast[name].model,cast[name].o)
    local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0,hold=from}
    local now=0
    motion.update(e,look,now,64)
    for _=1,90 do now=now+1/60 motion.update(e,look,now,64) end
    e.hold,e.poseId,e.poseT,e.pose,e.poseAt=nil,id,time,time,at
    local low,last,slide=look.model=='golem' and 5 or 4,{},{[20]=0,[21]=0}
    local still,longest,jump,stone=0,0,0,0
    for f=1,time*60+4 do
      now,e.pose=now+1/60,max(0,e.pose-1/60)
      local a=motion.update(e,look,now,64)
      draw(look,a.angle,a.pose,out)
      local moved=0
      for i=1,190 do
        local x,y,z=place(i)
        local q=last[i]
        if q and Z[i]>.05 and q[4]>.05 and abs(N[i*12+3])+abs(N[i*12+7])>0 then
          local d=sqrt((x-q[1])^2+(y-q[2])^2+(z-q[3])^2)
          moved=max(moved,d)
          -- The small stones and the leaves, from node 30 on, fall fast.
          if f/60>time*.8 and (i<30 or look.model=='ghost') then jump=max(jump,d) end
          if i==22 and at and f/60<at-.14 then stone=max(stone,d) end
        end
        if slide[i] and q and z<low and q[3]<low then slide[i]=slide[i]+sqrt((x-q[1])^2+(y-q[2])^2) end
        last[i]={x,y,z,Z[i]}
      end
      still=moved<.02 and still+1 or 0
      if at and f/60<at then longest=max(longest,still) end
    end
    return max(slide[20],slide[21]),longest,jump,stone
  end
  for _,name in ipairs{'golem','ice_golem','treant','blight','wraith','widow_wind'} do
    local look=models.look(cast[name].model,cast[name].o)
    for id,q in pairs{heavy={2.35,1.05},sweep={2,1},stomp={1.8,.9},throw={2.2,1.3},root={1.9,.9},raise={1.9,.9},reach={1.5,.7},cast={1.5,.7},leap={1.4,.7},roar={1.4,.6}} do
      if look.acts[id] then
        local slide,still,jump,stone=play(name,id,q[1],q[2])
        check('the feet of '..name..' in '..id,slide<1.4,slide)
        check(name..' does not freeze before the blow of '..id,still<=6,still)
        check('the end of the movement '..id..' of '..name,jump<6.5,jump)
        if id=='throw' then check('the stone of '..name..' rises without a jump',stone>3 and stone<9,stone) end
      end
    end
    local _,_,jump=play(name,'roar',1.1) check('the end of a roar of '..name,jump<6.5,jump)
    if look.joins then local slide=play(name,'wake',1.3,nil,look.model=='golem' and 'kneel' or 'sleep') check('the feet of '..name..' in wake',slide<1.4,slide) end
  end
  -- The face of a tree that sleeps goes back into the bark.
  do
    local look=models.look('treant',cast.treant.o)
    draw(look,1,pose{act='sleep',u=1,k=1},out) check('a tree that sleeps has no eyes',Z[5]==0 and Z[6]==0)
    draw(look,1,pose(),out) check('a treant that is awake has eyes',Z[5]==1 and Z[6]>0)
  end
  -- The feet of the heavy bodies stay on their place while they stand. The second number is the height of the foot on the ground.
  -- A stride has 64 pictures, so one picture moves the foot by .6 units.
  for name,q in pairs{golem={2.1,4.4},ember_golem={2.2,4.4},treant={1.9,3.4},blight={2.1,3.4}} do
    local speed,low=q[1],q[2]+.4
    local look=models.look(cast[name].model,cast[name].o)
    for _,v in ipairs{speed*.42,speed} do
      local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
      local first,slide,stand=nil,0,0
      local m=N+20*12
      for i=0,420 do
        local d=v*i/60
        e.x,e.y=d*e.fx,d*e.fy
        local a=motion.update(e,look,i/60,64)
        if i>120 then
          draw(look,a.angle,a.pose,out)
          local k=N[0]^2+N[4]^2+N[8]^2
          local x,z=(N[0]*m[3]+N[4]*m[7]+N[8]*m[11])/k,(N[2]*m[3]+N[6]*m[7]+N[10]*m[11])/k
          if z<low then stand=stand+1 first=first or d*motion.TILE/look.size+x slide=max(slide,abs(d*motion.TILE/look.size+x-first)) else first=nil end
        end
      end
      check('the feet of '..name,slide<1.3 and stand>120 and stand<240,slide)
    end
  end

  -- In a turn to the right the left foot pushes back while it stands, and the right foot goes ahead.
  for _,name in ipairs{'golem','treant'} do
    local look=models.look(cast[name].model,cast[name].o)
    local function foot(n,step,turn) draw(look,1,pose{pace=1,step=step,turn=turn},out) return (place(n)) end
    check('a step ahead of '..name,foot(20,.1)>foot(20,.4)+5 and foot(21,.6)>foot(21,.9)+5)
    check('a step around of '..name,foot(20,.1,pi/2)>foot(20,.4,pi/2)+3 and foot(21,.6,pi/2)<foot(21,.9,pi/2)-3)
    check('the last step of '..name..' lifts the foot',select(3,(function() draw(look,1,pose{pace=.5,step=.5},out) return place(20) end)())>5.5)
    -- When the motion module knows the field tread, the whole body turns with steps, and it needs time for them.
    if look.tread then
      local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
      local now,a,most,stepped=0,nil,0,0
      motion.update(e,look,now,64) for _=1,30 do now=now+1/60 a=motion.update(e,look,now,64) end
      local from=a.heading
      e.fx=-e.fx
      for _=1,60 do
        now=now+1/60 local old=a.heading a=motion.update(e,look,now,64)
        most=max(most,abs((a.heading-old+pi)%(2*pi)-pi)*60) stepped=max(stepped,a.pose.pace)
      end
      check('the turn of '..name,most<5 and stepped==1 and abs((a.heading-from+pi)%(2*pi)-pi)>1.5,most)
    end
  end

  -- From one movement to the next ----------------------------------------------------
  do
    local look=models.look('golem',cast.golem.o)
    local e={def={time=1},x=1,y=1,fx=1,fy=0,hold='kneel'}
    local now,a=0,nil
    local function go(t) local low=1 for _=1,t*60 do now=now+1/60 e.pose=max(0,(e.pose or 0)-1/60) a=motion.update(e,look,now) low=min(low,a.pose.k) end return low end
    a=motion.update(e,look,now) check('a giant that comes into view sleeps already',a.pose.act=='kneel' and a.pose.k==1)
    go(.5) check('the heap has no blow',a.pose.at==1)
    e.hold=nil G.act(e,'wake',1.3)
    check('it stands up out of the heap',go(1)==1 and a.pose.act=='wake')
    go(.4) check('it stands',a.pose.act==nil)
    G.act(e,'throw',1.85,1.15) go(.5) check('the moment of a throw',a.pose.act=='throw' and abs(a.pose.at-1.15/1.85)<.001) go(1.6)
    -- A blow can break off a small movement.
    a.wait=.5 go(1) check('a small movement',a.idle and a.pose.act and a.pose.at==1)
    G.act(e,'heavy',2,1) go(.5) check('the moment of a blow after a small movement',a.pose.act=='heavy' and a.pose.at==.5 and not a.idle) go(1.8)
    e.hold='kneel' go(.4) check('a heavy body lies down slowly',a.pose.k>.3 and a.pose.k<.7) go(.6) check('it lies',a.pose.k==1)
    e.hold=nil go(.4) check('and rises slowly',a.pose.act=='kneel' and a.pose.k>.3 and a.pose.k<.7) go(.6) check('it is up',a.pose.act==nil)
  end

  -- The sleep ----------------------------------------------------------------------
  -- Find open land on the map, wide enough for each test.
  local ax,ay
  local function open(x,y) for i=-24,15 do for j=-1,1 do if not World.free(x+i,y+j) then return false end end end return World.free(x-22,y-8) and World.sight(x-1,y,x+14,y) end
  for y=60,440,5 do for x=60,440,5 do if not ax and open(x+.5,y+.5) then ax,ay=x+.5,y+.5 end end end
  check('open land for the giants',ax)
  local h
  local function start(hour) kit.new() kit.strong() kit.clean() h=kit.hero() G.clock=hour*60 h.x,h.y,h.sneak=ax,ay,nil end
  -- Put a giant that sleeps at a place with free sight to the hero.
  local function put(id,dx,o)
    for _=1,60 do
      kit.clean()
      local q={spawner={k=id,alive=1,n=1,t=9}}
      for k,v in pairs(o or {}) do q[k]=v end
      local m=G.spawn(id,h.x+dx,h.y,q)
      if m.asleep then return m end
    end
  end
  for id,q in pairs(pack.sleeps) do
    local c=X.creatures[id]
    start(12)
    local m=put(id,6)
    check(id..' sleeps by day',m and m.hold==q.pose and models.look(cast[c.look].model,cast[c.look].o).acts[q.pose])
    run(4) check(id..' stays asleep',m.asleep and m.x==h.x+6 and not m.target and h.hp==h.max)
    check('nobody fights '..id,not G.hostile(m,h) and not G.aim(9) and G.aim(9,true)==m)
    h.sneak=true h.x=m.x-pack.near+1 run(1) check('a hero who sneaks does not wake '..id,m.asleep)
    h.sneak=nil local said=#G.log
    -- The stones or the leaves that fall off have the colour of the giant.
    local burst,red,green,blue=G.burst,0,0,0
    G.burst=function(x,y,z,n,r,g,b,...) red,green,blue=r,g,b return burst(x,y,z,n,r,g,b,...) end
    run(.1) G.burst=burst
    check(id..' wakes up',not m.asleep and not m.hold and m.poseId=='wake' and m.side=='foe' and #G.log>said and m.met)
    local tone=id=='treant' and green-max(red,blue) or id=='ice_golem' and blue-red or id=='golem' and 40-abs(red-blue) or red-max(green,blue)
    check('the chips of '..id,tone>10,tone)
    local x=m.x run(.8) check(id..' stands up first',m.x==x and h.hp==h.max)
    run(2) check(id..' attacks',m.target==h and (m.x<x or m.wind or (m.pose or 0)>0 or h.hp<h.max))
    -- The blow of the hero is the first one.
    start(12) m=put(id,1.4) h.sneak=true h.fx,h.fy=1,0 h.cool=0
    local o={pure=true}
    local hp=m.hp
    G.hurt(m,10,h,o) check('a blow in the sleep of '..id,abs(hp-m.hp-15)<.01 and o.crit) run(.1) check('the blow wakes '..id,not m.asleep and m.target==h)
    hp=m.hp G.hurt(m,10,h,{pure=true}) check('the next blow on '..id,abs(hp-m.hp-10)<.01)
    m=put(id,14) G.hurt(m,1,nil,{pure=true}) run(.1) check('poison wakes '..id,not m.asleep)
    m=put(id,14) if G.crown then G.crown(m,2) else m.champion=true end run(.1) check('a champion does not sleep, '..id,not m.asleep and m.side=='foe')
    -- A giant that somebody calls is awake.
    kit.clean() for _=1,20 do check(id..' comes to fight',not G.spawn(id,h.x+6,h.y,{target=h,alert=20}).asleep and not G.spawn(id,h.x+6,h.y).asleep) end
    -- A wall hides the hero.
    start(12) m=put(id,2.6) local sight=World.sight World.sight=function() return false end run(1) World.sight=sight check('a wall between the hero and '..id,m.asleep)
  end
  -- A stun does not let the hero strike the same sleeper again and again with the bonus.
  start(12)
  do
    local m=put('golem',1.4) m.stun=2 h.sneak=true
    local hp=m.hp
    G.hurt(m,10,h,{pure=true}) run(.2) check('a stun keeps it asleep',m.asleep) G.hurt(m,10,h,{pure=true})
    check('only the first blow counts more',abs(hp-m.hp-25)<.01,hp-m.hp)
    run(2.4) check('it wakes up after the stun',not m.asleep)
    m=put('treant',1.4) m.hp=5 G.hurt(m,10,h,{pure=true}) run(.1) check('one blow can kill a sleeper',m.dead)
  end
  -- A creature of another pack sleeps when its row has the field sleep. Its own rules go on.
  do
    local own,row={0,0},{}
    for k,v in pairs(X.creatures.troll) do row[k]=v end
    row.id,row.look,row.sleep='test_troll','golem',{pose='kneel',part=1,text='The troll wakes up.'}
    row.update=function(m) own[1]=own[1]+1 if m.lazy then return true end end
    row.harm=function(_,amount) own[2]=own[2]+1 return amount*2 end
    X.creatures.test_troll=row
    start(12)
    local m=put('test_troll',6)
    check('a creature of another pack sleeps',m and m.hold=='kneel') run(1) check('its own rule waits',own[1]==0)
    local hp=m.hp G.hurt(m,10,h,{pure=true}) check('both rules count for a blow',abs(hp-m.hp-30)<.01,hp-m.hp)
    run(.1) check('its line in the journal',not m.asleep and G.log[#G.log][1]:find('The troll wakes up',1,true)) run(.2) check('its own rule goes on',own[1]>0)
    m.lazy=true local x=m.x run(3) check('its own rule can end the frame',m.x==x)
    X.creatures.test_troll=nil kit.clean()
  end
  start(12) local tree,stone=put('treant',9) check('a treant by day',tree) G.clock=22*60 run(.2) check('a treant walks at night',not tree.asleep and tree.side=='foe' and tree.poseId=='wake' and not tree.met)
  check('no treant sleeps at night',not put('treant',9)) stone=put('golem',9) check('a golem sleeps at night',stone) run(1) check('it sleeps on',stone.asleep)
  -- A giant that loses the hero lies down again.
  start(12) stone=put('golem',3) run(.2) check('awake',not stone.asleep) h.x=h.x-22 h.y=h.y-8 stone.target,stone.alert=nil,0
  run(3) check('it looks around first',not stone.asleep) run(pack.lull+8) check('it lies down again',stone.asleep and stone.hold=='kneel' and stone.side=='still')
  for _,id in ipairs{'wraith','widow_wind'} do kit.clean() check('the ground shows through '..id,G.spawn(id,h.x+5,h.y).alpha==200) end
  for _,id in ipairs{'ember_golem','ice_golem','wraith','widow_wind'} do check('the light of '..id,#X.creatures[id].light==4) end
  kit.clean()
end
return T

-- The rules test of the animals of the old tales: the pictures of each movement, the way from one pose to the next, the states of the
-- bodies, the feet on the ground, and the hero on the water horse and below the great ram.
--   luajit scripts/test-thornkeep.lua wildtales          Add the word print to see the measured numbers.
local T={}
-- The most shapes of each look. The part of the rules test that checks the speed calls T.limits.
local most={fox_nine=140,fox_nine_dark=140,penghou=140,xiezhi=140,water_horse=140,water_horse_true=140,water_horse_lake=140,water_horse_true_lake=140,great_ram=140,thunder_ox=200}
function T.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end
function T.test(kit)
  local check,X=kit.check,kit.X
  local ffi=require 'ffi'
  local models,cast,motion,hero,Rig=require 'models',require 'cast',require 'motion',require 'hero',require 'rig'
  local abs,max,min,floor,sqrt,pi,atan2=math.abs,math.max,math.min,math.floor,math.sqrt,math.pi,math.atan2
  local N,Z=Rig.N,Rig.Z
  local out=ffi.new('tk_shape[?]',1024)
  local raw=ffi.cast('float*',out)
  local show=arg and arg[2]=='print' and print or function() end
  local n=models.beast.nodes
  -- The names of the looks in a fixed order.
  local names={'fox_nine','fox_nine_dark','penghou','xiezhi','water_horse','water_horse_true','water_horse_lake','water_horse_true_lake','great_ram','thunder_ox'}
  local looks={}
  for _,name in ipairs(names) do looks[name]=models.look(cast[name].model,cast[name].o) end
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=0,fly=false,u=0,k=0,at=1,hop=0,air=0,glide=0,bank=0,turn=0,gaze=0,under=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  -- A movement at the progress u. Its blow is at 0.45.
  local function play(id,u,o)
    local p=pose(o)
    p.act,p.u,p.k,p.at=id,u,1,.45
    p.wind,p.hit,p.follow=u<.45 and min(1,u*5) or 0,u>=.45 and u<.56 and 1 or 0,u>=.56 and 1-(u-.56)/.44 or 0
    -- Without a moment from the rules there is no blow.
    if p.plain then p.at,p.wind,p.hit,p.follow=1,0,0,0 end
    p.hop=id=='leap' and u>.24 and u<.45 and 1 or 0
    return p
  end
  local function stay(id,o) local p=pose(o) p.act,p.u,p.k=id,1,1 return p end
  -- Return nil for a picture with sound numbers inside the limits, and the reason for any other one.
  local function wrong(look,angle,p)
    ffi.fill(out,look.shapes*60)
    for i=0,models.trace(look,angle,p,out,0)-1 do
      for j=i*15,i*15+11 do if not (abs(raw[j])<=1e6) then return 'a number of shape '..i end end
      if out[i].a<32 and (abs(raw[i*15+2])>250 or abs(raw[i*15+6])>250) then return 'depth' end
    end
    local x0,y0,x1,y1=Rig.bounds()
    if x1-x0>1020 or y1-y0>508 then return 'size '..(x1-x0)..' by '..(y1-y0) end
  end
  -- Place the nodes without a camera: x points forward, y to the left and z up, and the unit is one unit of the model.
  local function place(look,p)
    ffi.fill(N,48) N[0],N[5],N[10]=1,1,1
    Rig.k=1
    for i=0,191 do Z[i]=1 end
    look:move(p)
  end
  local function at(k,x,y,z) local m=N+k*12 x,y,z=x or 0,y or 0,z or 0 return m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11] end
  local function height(k) return N[k*12+11] end
  local function far(k) return N[k*12+3] end
  -- The lowest and the highest point of all shapes that show. only limits the test to the nodes in this table.
  local function span(look,only)
    local low,high=1e9,-1e9
    local function limb(k,x,y,z,r) if Z[k]>.05 and (not only or only[k]) then local _,_,h=at(k,x,y,z) low,high=min(low,h-r*Rig.k),max(high,h+r*Rig.k) end end
    for i=0,look.limbCount-1 do local q=look.limbs[i] if Z[q.n1]>.05 and Z[q.n2]>.05 then limb(q.n1,q.x1,q.y1,q.z1,q.r1*Z[q.n1]) limb(q.n2,q.x2,q.y2,q.z2,q.r2*Z[q.n2]) end end
    for i=0,look.eggCount-1 do local q=look.eggs[i] local m=N+q.n*12 limb(q.n,q.x,q.y,q.z,sqrt((m[8]*q.rx)^2+(m[9]*q.ry)^2+(m[10]*q.rz)^2)*Z[q.n]/Rig.k) end
    return low,high
  end

  -- The nodes that carry a shape. quick has the nodes that jump because they show for a moment only: sparks, lightning, drops and
  -- leaves. Without all, they are not in the list.
  local quick={fox={{56,64}},penghou={{32,48}},waterhorse={{61,69},{70,73},{90,93}},thunderox={{46,60}}}
  local fast={}
  for name,l in pairs(quick) do fast[name]={} for _,q in ipairs(l) do for k=q[1],q[2] do fast[name][k]=true end end end
  local function used(look,all)
    local t={}
    for i=0,look.limbCount-1 do local q=look.limbs[i] t[q.n1],t[q.n2]=true,true end
    for i=0,look.eggCount-1 do t[look.eggs[i].n]=true end
    for i=0,look.faceCount-1 do t[look.faces[i].n1]=true end
    local list={} for k in pairs(t) do if all or not (fast[look.model] or {})[k] then list[#list+1]=k end end
    return list
  end

  -- The looks -------------------------------------------------------------------------
  local needs={
    fox='flinch roar heavy fan cast leap change cry bow sit sleep sweep',
    penghou='flinch roar heavy burst leap bite shake gift root sit howl',
    xiezhi='flinch roar heavy scrape charge gore judge nod guard look',
    waterhorse='flinch roar heavy offer rear bolt buck drag swim shake graze sink',
    greatram='flinch heavy charge graze look kneel',
    thunderox='flinch roar heavy leap slam charge spark swim sleep look'}
  -- The poses that a rule can keep.
  local stays={fox={'fan','bow','sit','sleep'},penghou={'root','sit'},xiezhi={'charge','guard','kneel','lie'},waterhorse={'offer','bolt','swim','sink','lie'},greatram={'charge','kneel','lie'},thunderox={'charge','swim','sleep'}}
  for _,name in ipairs(names) do
    local look=looks[name]
    show(name,look.shapes,#look.acts)
    check('shapes of '..name,look.shapes<=most[name],look.shapes)
    check('number of movements of '..name,#look.acts<=20,#look.acts)
    for id in needs[look.model]:gmatch('%S+') do check(name..' knows '..id,look.acts[id]) end
    check('small movements of '..name,#look.idle>=2)
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>=1) end
    -- The game reads the option light as the lamp of a figure: red, green, blue and the size. A colour in it stops the game at night.
    local lamp=cast[name].o.light
    check('the lamp of '..name,lamp==nil or type(lamp)=='table' and #lamp==4)
    check('the clock of '..name,motion.clocks[look.model]) check('a fall of its own of '..name,look.falls and look.falls>=1)
  end

  -- The movements in 8 directions, with sound numbers inside the limits of a picture ------------
  local states={fox={0,4,9},waterhorse={0,1}}
  for _,name in ipairs(names) do
    local look=looks[name]
    local all,part=used(look,true),used(look)
    for _,extra in ipairs(states[look.model] or {false}) do
      extra=extra or nil
      local text=name..(extra and ' '..extra or '')
      for _,id in ipairs(look.acts) do
        local why
        for i=0,12 do for a=0,7 do why=why or wrong(look,a*pi/4,play(id,i/12,{extra=extra,time=i*.31})) or i%4==0 and wrong(look,a*pi/4,stay(id,{extra=extra,time=i/4})) end end
        check(('the pictures of %s: %s'):format(text,id),not why,why)
        -- The movement shows, and without a weight it leaves the normal pose alone.
        local base,moves={},0
        place(look,pose{extra=extra,time=1})
        for _,k in ipairs(all) do base[k]={at(k,3)} base[k][4]=Z[k] end
        place(look,pose{extra=extra,time=1,act=id,u=.5})
        local gap=0
        for _,k in ipairs(all) do if Z[k]>0 and base[k][4]>0 then local x,y,z=at(k,3) gap=max(gap,abs(x-base[k][1])+abs(y-base[k][2])+abs(z-base[k][3])) end end
        check(('the end of %s: %s'):format(text,id),gap<.02,gap)
        for i=1,9 do place(look,play(id,i/10,{extra=extra,time=1})) for _,k in ipairs(part) do local x,y,z=at(k,3) if Z[k]>0 and base[k][4]>0 then moves=max(moves,abs(x-base[k][1]),abs(y-base[k][2]),abs(z-base[k][3])) end end end
        check(('%s moves in %s'):format(text,id),moves*2*look.size>4 or id=='swim' and extra==1 or look.o.water,moves)
      end
      local why
      for i=0,24 do for a=0,7 do
        for _,p in ipairs{{fall=i/24},{pace=1,step=i/24},{pace=1,run=1,step=i/24},{pace=1,run=2,step=i/24},{time=i/6},{wind=1-i/24,hit=i/24},{pace=1,step=i/24,turn=pi/2}} do p.extra=extra why=why or wrong(look,a*pi/4,pose(p)) end
      end end
      check('the walk and the fall of '..text,not why,why)
    end
  end

  -- From one pose to the next -------------------------------------------------------------
  -- Play the rules of motion.lua at the speed of the handheld and return the longest way of a part that shows, in pixels at double size.
  local STEP=1/60
  -- These movements have a blow. Without a moment from the rules, it is close to the progress 0.45.
  local blows={heavy=true,leap=true,bite=true,gore=true,cast=true,sweep=true,slam=true,spark=true,stomp=true,kick=true,drag=true,rear=true,charge=true}
  local function strikes(p) return p.hit>0 or blows[p.act] and p.u>.38 and p.u<.6 end
  local function longest(look,list,e,seconds,change)
    -- The nodes of a rider lie in the same places as the ones of his mount, so only the mount counts. It carries the seat.
    local body=look.mount or look
    local now,far_,where,old=0,0,nil,nil
    motion.update(e,look,0)
    for i=1,seconds*60 do
      now=now+STEP
      if change then change(e,i*STEP) end
      local a=motion.update(e,look,now)
      -- The handheld shows a new picture 30 times in one second.
      if i%2==0 then
        a.pose.gaze,a.pose.ride=0,look.mount~=nil
        place(body,a.pose)
        local new={}
        for _,k in ipairs(list) do
          if Z[k]>.4 then
            local x,y,z=at(k)
            new[k]={x,y,z}
            local q=old and old[k]
            if q and not old.hit and not strikes(a.pose) then
              local d=sqrt((x-q[1])^2+(y-q[2])^2+(z-q[3])^2)*2*look.size
              if d>far_ then far_,where=d,('node %d at %.2f'):format(k,i*STEP) end
            end
          end
        end
        new.hit=strikes(a.pose)
        old=new
      end
    end
    return far_,where
  end
  local function creature(o) local e={x=0,y=0,z=0,fx=1,fy=0,cool=0,def={time=1.2}} for k,v in pairs(o or {}) do e[k]=v end return e end
  for _,name in ipairs(names) do
    local look=looks[name]
    local list=used(look)
    for _,extra in ipairs(states[look.model] or {false}) do
      extra=extra or nil
      local text=name..(extra and ' '..extra or '')
      for _,id in ipairs(look.acts) do
        for _,at_ in ipairs{false,.5} do
          local far_,where=longest(look,list,creature{extra=extra},2.6,function(e,t)
            if t>=.5 and not e.poseId then e.poseId,e.poseT,e.pose,e.poseAt=id,1.4,1.4,at_ or nil elseif e.pose then e.pose=max(0,e.pose-STEP) end
          end)
          show('way',text,id,at_,far_,where)
          check(('no part of %s jumps in %s'):format(text,id),far_<80,('%.0f %s'):format(far_,where))
        end
      end
      for _,id in ipairs(stays[look.model]) do
        local far_,where=longest(look,list,creature{extra=extra},4,function(e,t) e.hold=t>.4 and t<2.4 and id or nil end)
        show('hold',text,id,far_,where)
        check(('the way in and out of %s: %s'):format(text,id),far_<80,('%.0f %s'):format(far_,where))
        -- The pose also joins a walk.
        far_,where=longest(look,list,creature{extra=extra},4,function(e,t) e.x=e.x+(t>1.4 and t<3 and 4.6*STEP or 0) e.hold=t>.4 and t<2.4 and id or nil end)
        check(('the way from %s to a run of %s'):format(id,text),far_<80,('%.0f %s'):format(far_,where))
      end
      -- A movement that joins a pose starts from it.
      for id,from in pairs(look.joins or {}) do
        local far_,where=longest(look,list,creature{extra=extra,hold=from},4,function(e,t)
          if t>=2 and not e.poseId then e.hold,e.poseId,e.poseT,e.pose=nil,id,1.6,1.6 elseif e.pose then e.pose=max(0,e.pose-STEP) end
        end)
        show('join',text,id,from,far_,where)
        check(('%s of %s starts from %s'):format(id,text,from),far_<80,('%.0f %s'):format(far_,where))
      end
      local far_,where=longest(look,list,creature{extra=extra},4,function(e,t) e.x=e.x+min(8,t*3)*STEP end)
      show('run',text,far_,where) check('no part of '..text..' jumps in a run',far_<80,('%.0f %s'):format(far_,where))
      far_,where=longest(look,list,creature{extra=extra,age=0},3,function(e,t) if t>.5 then e.body,e.age=true,t-.5 end end)
      show('fall',text,far_,where) check('no part of '..text..' jumps in the fall',far_<80,('%.0f %s'):format(far_,where))
    end
  end

  -- A pose makes no tables, no strings and no closures. The smallest round counts, because the compiler takes memory too.
  -- When the compiler gives up on a loop, each pose of this run makes pointers of 24 bytes. Then the compiler starts again.
  -- The smallest table has 64 bytes.
  local function garbage(look,p)
    local least=1e9
    for round=1,16 do
      if round%4==1 and round>1 then if least<20 then break end jit.flush() end
      collectgarbage() collectgarbage('stop')
      local a=collectgarbage('count')
      for i=1,300 do p.u,p.step=i/301,i/60%1 look:move(p) end
      least=min(least,(collectgarbage('count')-a)*1024/300)
      collectgarbage('restart')
    end
    return least
  end
  for _,name in ipairs(names) do
    local look=looks[name]
    local most_,where=0,'-'
    for _,id in ipairs(look.acts) do local b=garbage(look,play(id,.5)) if b>most_ then most_,where=b,id end end
    for _,p in ipairs{{},{pace=1,run=1},{fall=.5},{extra=1}} do local b=garbage(look,pose(p)) if b>most_ then most_,where=b,'rest' end end
    show('garbage',name,most_,where) check('the poses of '..name..' make no tables',kit.lean(most_),('%s %.0f'):format(where,most_))
  end

  -- The body on the ground -------------------------------------------------------------------
  -- The parts of the ground, such as the foam and the water below a dead horse, lie flat at the height 0.
  local flat={waterhorse={{74,87},{98,100}},thunderox={{61,72}}}
  local function body(look) local t={} for _,k in ipairs(used(look)) do t[k]=true end for _,q in ipairs(flat[look.model] or {}) do for k=q[1],q[2] do t[k]=nil end end return t end
  for _,name in ipairs(names) do if not cast[name].o.water then
    local look=looks[name]
    local only=body(look)
    place(look,pose()) local low,high=span(look,only)
    show('stands',name,low,high) check(name..' stands on the ground',abs(low)<.5,low)
    local least,where=0,'-'
    local function test(text,p) place(look,p) local l=span(look,only) if l<least then least,where=l,text end end
    for run=0,2 do for i=0,15 do test('step '..run,pose{step=i/16,pace=1,run=run}) end end
    for i=0,15 do test('fall',pose{fall=i/15}) test('rest',pose{time=i/4}) test('blow',pose{wind=1-i/15,hit=i/15}) end
    for _,id in ipairs(look.acts) do if id~='swim' and id~='sink' then for i=0,20 do test(id,play(id,i/20)) end end end
    show('lowest',name,least,where) check(name..' stays above the ground',least>-1.5,where..' '..least)
    place(look,pose{fall=1}) local a,b=span(look,only)
    show('dead',name,a,b,high) check('a dead '..name..' lies on the ground',a>-1.5 and a<.6 and b<high*.86,b)
  end end
  -- The feet do not slide. A foot that stands keeps its place on the ground while the body moves over it.
  for _,name in ipairs(names) do if not cast[name].o.water then for _,v in ipairs{1,1.7,4.6,8} do
    local look=looks[name]
    local e=creature()
    local feet=look.model=='thunderox' and {13} or {n.paw,n.paw+1,n.paw+2,n.paw+3}
    local first,slide,stand,all={},0,0,0
    place(look,pose()) local sole=height(feet[1])
    for i=0,300 do
      e.x=v*i/60
      local a=motion.update(e,look,i/60,192)
      if i>120 then
        place(look,a.pose)
        for l,k in ipairs(feet) do
          local x,_,z=at(k)
          x=x*look.size+e.x*motion.TILE
          all=all+1
          if z<sole+.12 then stand=stand+1 first[l]=first[l] or x slide=max(slide,abs(x-first[l])) else first[l]=nil end
        end
      end
    end
    show('slide',name,v,slide,stand/all)
    check(('the feet of %s at speed %.1f'):format(name,v),slide<2.6 and stand>all*.12 and stand<all*.85,slide)
  end end end

  -- The fox with nine tails ---------------------------------------------------------------------
  do
    local TAIL,FLAME,MIST=29,56,65
    local function tips() local t={} for i=0,8 do t[i+1]={at(TAIL+i*3+2)} end return t end
    local function lit() local c=0 for i=0,8 do if Z[FLAME+i]>0 then c=c+1 end end return c end
    for _,name in ipairs{'fox_nine','fox_nine_dark'} do
      local look=looks[name]
      check('the slim body of '..name,look.shapes<=130)
      for k=0,9 do
        for _,p in ipairs{{},{pace=1,step=.4},{act='fan',u=1,k=1},{act='sit',u=1,k=1}} do p.extra=k place(look,pose(p)) check(('%s with %d lights'):format(name,k),lit()==k,lit()) end
      end
      place(look,pose()) local rest_,head=tips(),height(n.skull)
      place(look,stay('fan')) local fan,low=tips(),height(n.skull)
      local function wide(t) local a,b=1e9,-1e9 for i=1,9 do a,b=min(a,t[i][2]),max(b,t[i][2]) end return b-a end
      show('fan',name,wide(rest_),wide(fan),head,low)
      check('the fan of '..name,wide(fan)>wide(rest_)*1.25 and wide(fan)>30 and low<head*.8,wide(fan))
      -- Each tail keeps a place of its own in the fan.
      for i=1,8 do local a,b=fan[i],fan[i+1] check('two tails of the fan',sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)>4) end
      -- The tails wave, and each one has its own time.
      local way={}
      for t=0,15 do place(look,pose{time=t/4}) for i,q in ipairs(tips()) do way[i]=way[i] or {} way[i][t]=q[2]-rest_[i][2] end end
      for i=1,9 do
        local far_,apart=0,0
        for t=0,15 do far_=max(far_,abs(way[i][t])) apart=max(apart,abs(way[i][t]-way[i%9+1][t])) end
        check('the wave of a tail',far_>1 and apart>1,far_)
      end
      -- A ball leaves each lit tip after the blow, and new lights grow at the end.
      place(look,play('cast',.3,{extra=5})) local before=lit()
      local gone=0
      for i=45,90 do place(look,play('cast',i/100,{extra=5})) for k=0,4 do if Z[FLAME+k]>0 then gone=max(gone,far(FLAME+k)) end end end
      place(look,play('cast',.8,{extra=5})) local empty=lit()
      place(look,play('cast',.99,{extra=5})) show('cast',name,before,gone,empty,lit())
      check('the balls of '..name,before==5 and gone>28 and empty==0 and lit()==5,gone)
      -- She is small and out of sight in the middle of a change.
      local function long() local a,b,c=at(n.skull) local x,y,z=at(n.rump) return sqrt((a-x)^2+(b-y)^2+(c-z)^2) end
      place(look,pose()) local full=long()
      place(look,play('change',.5)) local mist=0 for k=MIST,MIST+11 do if Z[k]>.5 then mist=mist+1 end end
      show('change',name,long()/full,mist) check('the change of '..name,long()<full*.3 and mist==12,long()/full)
      place(look,play('change',.999)) check(name..' comes back',abs(long()-full)<1,long()/full)
      place(look,stay('sit')) local high=0 for _,q in ipairs(tips()) do high=max(high,q[3]) end
      check('the tails lie around '..name,high<9 and height(n.front)>height(n.rump)+3,high)
      place(look,stay('sleep')) check(name..' sleeps',Z[n.eyes or 25]==0 and height(n.trunk)<look.m.z*.6)
      -- The tails are a nest around her. They lie on the ground on both sides, and the first ones come to her nose.
      local left,right,front,high=0,0,-1e9,0
      for _,q in ipairs(tips()) do left,right,front,high=max(left,q[2]),min(right,q[2]),max(front,q[1]),max(high,q[3]) end
      show('nest',name,left,right,front,high)
      check(name..' sleeps in her tails',high<height(n.trunk)+3 and left>5 and right<-5 and front>far(n.front),high)
    end
    check('the two foxes differ',cast.fox_nine.o.c~=cast.fox_nine_dark.o.c)
  end

  -- The penghou ------------------------------------------------------------------------------------
  do
    local look=looks.penghou
    local CHIP,GIFT=40,49
    check('no tail',cast.penghou.o.tail=='none')
    place(look,pose()) local back=height(n.trunk)
    place(look,stay('root')) show('root',height(n.trunk)/back,height(n.skull)) check('it lies like a stump',height(n.trunk)<back*.62 and height(n.skull)<back*.75,height(n.trunk)/back)
    -- The pale face looks at the ground, so nobody sees it.
    check('the stump hides its face',select(3,at(n.skull,1))-height(n.skull)<-.85,select(3,at(n.skull,1))-height(n.skull))
    -- The paws are under the bark, and the log lies on the ground.
    local paws=0 for l=0,3 do paws=max(paws,Z[n.paw+l],Z[n.lower+l]) end
    local low=span(look) show('log',paws,low) check('the stump hides its paws',paws==0,paws) check('the stump lies on the ground',low>-1 and low<.8,low)
    -- The jaw is wide before the bite, and the head goes far forward with it.
    place(look,pose()) local calm=far(n.skull)
    place(look,play('bite',.4)) local before,gape=far(n.skull),N[n.jaw*12+2]*N[n.skull*12]-N[n.jaw*12]*N[n.skull*12+2]
    place(look,play('bite',.5)) local reach=far(n.skull)
    show('bite',calm,before,reach,gape) check('a long bite',reach>before+5 and reach>calm+2,reach-before) check('a wide mouth',abs(gape)>.6,gape)
    local top,pieces=0,0
    for i=0,20 do place(look,play('burst',i/20)) top=max(top,height(n.front)) if i==1 then for k=CHIP,CHIP+6 do if Z[k]>0 then pieces=pieces+1 end end end end
    place(look,play('burst',.99)) local left=0 for k=CHIP,CHIP+6 do if Z[k]>0 then left=left+1 end end
    -- A piece of the trunk is round wood with bark. A flat board disappears when its edge turns to the player.
    local faces=0 for i=0,look.faceCount-1 do local k=look.faces[i].n1 if k>=CHIP and k<=CHIP+6 then faces=faces+1 end end
    check('the pieces of the trunk are round',faces==0,faces)
    show('burst',top/back,pieces,left) check('it breaks out of a trunk',top>back*1.4 and pieces==7 and left==0,top/back)
    place(look,play('gift',.1)) local early=Z[GIFT]
    place(look,play('gift',.4)) local x1=far(n.skull)
    place(look,play('gift',.7)) local x,_,z=at(GIFT)
    show('gift',early,x1,far(n.skull),x,z) check('it leaves a gift and steps back',Z[GIFT]==1 and z<2.5 and x>far(n.skull)+3 and far(n.skull)<x1-3,x-far(n.skull))
  end

  -- The xiezhi ---------------------------------------------------------------------------------------
  do
    local look=looks.xiezhi
    local HORN=29
    local function lights() local c=0 for k=0,5 do if Z[HORN+k]>0 then if c<k then return -1 end c=c+1 end end return c end
    local function point() local hr=look.m.hr local _,_,z=at(n.skull,hr*3.4,0,hr*3.1) return z end
    place(look,pose()) check('the horn is dark',lights()==0) local high=point()
    local last,all=0,0
    for i=20,62 do place(look,play('judge',i/100,{plain=true})) local c=lights() check('the light climbs from the base',c>=last,c) last=c end
    show('judge',last,high,point()) check('the light reaches the tip',last==6) check('the horn points at the person',point()<high-7,point())
    place(look,play('judge',.99,{plain=true})) check('the light goes out',lights()==0)
    -- A statue does not move.
    place(look,stay('guard',{time=.3})) local a={} for _,k in ipairs(used(look)) do a[k]={at(k)} end
    local d=0 place(look,stay('guard',{time=1.6})) for k,q in pairs(a) do local x,y,z=at(k) d=max(d,abs(x-q[1]),abs(y-q[2]),abs(z-q[3])) end
    show('statue',d) check('the guard is still',d<.02 and height(n.front)>height(n.rump)+3,d)
    place(look,play('gore',.3)) local low=point() place(look,play('gore',.5)) show('gore',low,point()) check('the horn goes up',point()>low+14,point()-low)
    for _,q in ipairs(look.idle) do check('no warning at rest',q[1]~='scrape' and q[1]~='gore' and q[1]~='charge') end
  end

  -- The water horse ------------------------------------------------------------------------------------
  do
    local FOAM=74
    for _,name in ipairs{'water_horse','water_horse_true','water_horse_lake','water_horse_true_lake'} do
      local look=looks[name]
      local only=body(look)
      local lake=cast[name].o.water
      for _,p in ipairs{{},{pace=1,step=.2,run=1},{act='swim',u=1,k=1},{wind=1},{hit=1}} do
        p.extra=1 place(look,pose(p))
        local low,high=span(look,only)
        local legs,foam=0,0 for k=n.paw,n.paw+3 do if Z[k]>0 then legs=legs+1 end end for k=FOAM,FOAM+13 do if Z[k]>0 then foam=foam+1 end end
        show('swim',name,low,high,legs,foam)
        -- The round lower side of a part lies behind the ring of foam.
        check(name..' in the water',low>-3 and high>7 and legs==0 and foam==14,low)
      end
      -- Below the surface nothing is left but bubbles, and the pose tells the rules about it.
      local p=stay('sink',{extra=1}) place(look,p)
      local parts=0 for k in pairs(only) do if Z[k]>0 then parts=parts+1 end end
      show('sink',name,parts,p.under) check(name..' goes below the water',parts==0 and p.under==1 and Z[n.eyes or 25]==0,parts)
      -- A body that rises out of the water shows its back and its whole tail. The tail starts at the croup.
      local TAIL=51
      for id,u in pairs{rear=.4,buck=.42,kick=.5,leap=.5,stomp=.4,heavy=.35} do
        local p=play(id,u,{extra=1}) place(look,p)
        local hairs,gap=0,0
        for i=0,4 do
          if Z[TAIL+i*2]>.4 then hairs=hairs+1 end
          local x,y,z=at(TAIL+i*2) local a,b,c=at(n.rump) gap=max(gap,sqrt((x-a)^2+(y-b)^2+(z-c)^2))
        end
        show('rise',name,id,Z[n.rump],hairs,gap) check(name..' shows its tail in '..id,Z[n.rump]>.9 and hairs==5 and gap<look.m.L+look.m.R,gap)
      end
      -- It rests with its head above the water, and the foam does not fly with it.
      for _,id in ipairs{'lie','kneel','charge','swim'} do place(look,stay(id,{extra=1})) check(name..' keeps its head above the water: '..id,Z[n.skull]==1 and height(n.skull)>1.5,height(n.skull)) end
      place(look,play('leap',.4,{extra=1})) local ring=0 for k=FOAM,FOAM+13 do ring=max(ring,Z[k]) end check(name..' leaves the foam below',ring==0,ring)
      -- A lake look is always in the water, and it does not need the field extra.
      place(look,pose()) check(name..' stands where it should',(Z[n.paw]==0)==(lake or false))
    end
    for _,name in ipairs{'water_horse','water_horse_true'} do
      local look=looks[name]
      place(look,pose()) local head,x0=height(n.skull),far(n.skull)
      place(look,stay('offer')) local x,y=at(n.skull)
      local x1=at(n.skull,look.m.hr*2)
      show('offer',name,height(n.lower+2),height(n.lower+3),x-x0,y,x1-x)
      check(name..' bends one knee and looks back',height(n.front)<height(n.rump)-2 and abs(far(n.paw+2)-far(n.paw+3))>4 and x1<x-1 and y>3,x1-x)
      place(look,play('rear',.4)) check(name..' rears',height(n.front)>height(n.rump)+8 and min(height(n.paw+2),height(n.paw+3))>5)
      local up=0 for i=1,19 do place(look,play('buck',i/20)) up=max(up,min(height(n.paw),height(n.paw+1))) end
      show('buck',name,up) check(name..' throws its hind legs up',up>7,up)
      place(look,stay('bolt',{pace=1,run=2,step=.3})) check(name..' stretches its neck in a wild gallop',height(n.skull)<head*.92 and far(n.skull)>x0,height(n.skull)/head)
    end
    -- The picture cannot hide a rider, so with a rider the horse puts only its head below the water.
    for _,extra in ipairs{0,1} do
      local p=stay('sink',{extra=extra,ride=true}) place(looks.water_horse,p)
      show('dive',extra,p.under,height(n.trunk)) check('the water horse does not take its rider out of sight',p.under>0 and p.under<.3 and Z[n.trunk]>.5 and Z[n.skull]==0 and Z[n.neck]==0,p.under)
    end
    check('the hunter shows its ribs',cast.water_horse_true.o.ribs and not cast.water_horse.o.ribs)
  end

  -- The great ram ----------------------------------------------------------------------------------------
  do
    local ram,look=models.look('beast',cast.ram.o),looks.great_ram
    local function size(l) place(l,pose()) local a,b=at(n.front) local x=at(n.rump) return (a-x)*l.size,height(n.trunk)*l.size end
    local l1,h1=size(ram) local l2,h2=size(look)
    show('ram',l2/l1,h2/h1) check('more than 1.5 times a ram',l2/l1>1.4 and l2/l1<2 and h2/h1>1.4,l2/l1)
    local low=0 for k=34,49 do low=low+height(k)/16 end
    show('fleece',low) check('the fleece almost reaches the ground',low<4.2,low)
    -- The horns have two turns.
    check('the bell swings',(function() place(look,play('ring',.3)) local a=N[50*12+8] place(look,play('ring',.4)) return abs(a-N[50*12+8]) end)()>.1)
  end

  -- The thunder ox -------------------------------------------------------------------------------------------
  do
    local ox,look=models.look('beast',cast.ox.o),looks.thunder_ox
    local EYES,THIGH,HOOF,SPIKE,BOLT,BODY=7,10,13,30,54,1
    local a,b=0,0
    place(ox,pose()) local _,h1=span(ox) a=(select(1,at(n.front))-select(1,at(n.rump)))*ox.size h1=height(n.trunk)*ox.size
    place(look,pose()) b=(far(2)-far(3))*look.size local h2=height(BODY)*look.size
    show('ox',b/a,h2/h1) check('2 times an ox',h2/h1>1.7,h2/h1)
    local legs=0 for i=0,look.limbCount-1 do local q=look.limbs[i] if q.n1==HOOF and Z[HOOF]>0 then legs=1 end end check('one leg',legs==1)
    -- It flies between two landings, and the hoof meets the ground at step 0 and 0.5.
    local fly,most_=0,0
    for i=0,63 do place(look,pose{pace=1,step=i/64}) local z=height(HOOF) if z>2.6 then fly=fly+1 end most_=max(most_,z) end
    show('jump',fly/64,most_) check('its walk is a row of jumps',fly>24 and fly<50 and most_>5,most_)
    for _,s in ipairs{0,.5} do place(look,pose{pace=1,step=s}) check('the landing',height(HOOF)<2,height(HOOF)) end
    local function bolts() local c=0 for k=BOLT,BOLT+6 do if Z[k]>0 then c=c+1 end end return c end
    local seen=0 for i=45,60 do place(look,play('spark',i/100)) seen=max(seen,bolts()) end show('spark',seen) check('lightning around the body',seen>=3,seen)
    -- The lightning of spark goes to the ground on all sides. A bolt has the length 10.
    local hits,lowest,highest=0,1e9,-1e9
    for i=56,76 do
      place(look,play('spark',i/100,{plain=true}))
      for k=BOLT,BOLT+6 do if Z[k]>0 then local _,_,z=at(k,10) hits=hits+1 lowest,highest=min(lowest,z),max(highest,z) end end
    end
    show('strike',hits,lowest,highest) check('the lightning meets the ground',hits>40 and lowest>-1.5 and highest<3.5,lowest..' '..highest)
    place(look,pose()) check('no lightning at rest',bolts()==0) local stand,mane=height(BODY),0 for k=SPIKE,SPIKE+15 do if Z[k]>0 then mane=mane+1 end end check('the mane of sparks',mane>=11,mane)
    place(look,play('slam',.47)) show('slam',height(BODY)/stand) check('the weight goes through the leg',height(BODY)<stand*.72 and height(HOOF)<2,height(BODY)/stand)
    place(look,stay('swim')) local only=body(look) local low,high=span(look,only)
    show('swim',low,high) check('only the back and two lights are above the water',low>-3 and high<17 and Z[EYES]>0 and Z[HOOF]==0 and Z[THIGH]==0,low)
    place(look,stay('sleep')) check('its lamps go out in the sleep',Z[EYES]==0 and height(BODY)<stand*.6)
    place(look,pose{fall=1}) check('its lamps go out in death',Z[EYES]==0 and abs(select(3,at(BODY,0,0,1))-height(BODY))<.5)
    check('a slam comes out of a leap',look.joins.slam=='leap')
  end

  -- The hero on the water horse and below the great ram ----------------------------------------------------------
  local gear={
    robe={body={id='robe'},head={id='hat'},weapon={id='staff'}},
    plate={body={id='plate',mat='silver'},head={id='greathelm',mat='silver'},weapon={id='longsword',mat='ember'},shield={id='kite'},cloak={id='cloak'}},
    bow={body={id='leather'},head={id='hood'},weapon={id='longbow'},cloak={id='cloak'}},
    empty={body={id='plate',mat='silver'},head={id='greathelm',mat='silver'}},
    bare={body={id='plate',mat='silver'}},
  }
  local function rider(name,mount) local o=hero.options({style={skin=1,cut=2,hair=3,shirt=2},gear=gear[name]}) o.mount=cast.mounts[mount] return models.look('human',o) end
  local function sizes() local t={} for j=0,2 do t[j+1]=sqrt(N[j]^2+N[j+4]^2+N[j+8]^2)/2 end return t end
  for _,mount in ipairs{'water_horse','great_ram'} do
    check('the mount '..mount,cast.mounts[mount].model and models.look(cast.mounts[mount].model,cast.mounts[mount]).shapes<=140)
    for _,name in ipairs{'robe','plate','bow'} do
      local look=rider(name,mount)
      local where=name..' on '..mount
      show(where,look.shapes,#look.acts) check('shapes of '..where,look.shapes<=340 and look.mount,look.shapes) check('number of movements of '..where,#look.acts<=38,#look.acts)
      local why,same
      local function test(p) for a=0,7 do why=why or wrong(look,a*pi/4,p) end for _,k in ipairs(sizes()) do if abs(k-(look.m.size or 1))>.01 then same=k end end end
      for _,extra in ipairs{0,1} do
        for _,id in ipairs(look.acts) do for i=0,6 do test(play(id,i/6,{extra=extra})) end end
        for i=0,7 do test(pose{pace=1,run=2,step=i/8,extra=extra}) end
      end
      check('the pictures of '..where,not why,why) check('the size of '..where,not same,same)
    end
    local look=rider('plate',mount)
    local list=used(look.mount)
    if look.mount.m.seat then list[#list+1]=look.mount.m.seat[1] end
    for _,id in ipairs(look.acts) do if look.acts[id]>look.acts.own then
      local far_,where=longest(look,list,creature{hero=true,extra=0},2.6,function(e,t) if t>=.5 and not e.poseId then e.poseId,e.poseT,e.pose=id,1.4,1.4 elseif e.pose then e.pose=max(0,e.pose-STEP) end end)
      show('rider',mount,id,far_,where) check(('a hero on %s in %s'):format(mount,id),far_<80,('%.0f %s'):format(far_,where))
    end end
    -- A person below the great ram hangs between the belly and the ground. The head and the chest lie between the legs of the ram.
    -- He needs both hands, so his weapon, his shield and his cloak are away, and only the ram moves.
    if mount=='great_ram' then
      local CHEST,HEAD=3,4
      local full=look
      look=rider('empty',mount)
      check('a person below the ram has empty hands',full.count==look.count and not full.m.armed and not full.m.guard and full.o.weapon==nil and full.o.cloak==nil,full.count-look.count)
      check('a person below the ram only holds on',look.acts.own==0 and look.acts.shared.charge==2 and look.acts.shared.flinch==2 and not look.acts.drink)
      check('the gear of the hero stays',hero.options({style={},gear=gear.plate}).weapon=='sword')
      look=rider('bare',mount)
      local function below(text,p)
        p.ride=true place(look.mount,p)
        local m=look.mount.m
        local belly,front,hind=height(n.trunk)-m.R,far(n.upper+2),far(n.upper) local _,mid=at(n.trunk)
        if look.acts.shared[p.act]~=1 then p.act,p.wind,p.hit,p.follow=nil,0,0,0 end
        -- A later version of the models keeps the place of the saddle in a node, and the pose of a rider needs its turn.
        local kit=models.kit
        Rig.seat(m.seat[1],m.seat[2],m.seat[3],m.seat[4],1/look.size,look.m.hip,kit.SADDLE)
        if kit.Seat then p.held=0 kit.Seat.turn(p) end
        look:move(p)
        local low=span(look)
        show('below',text,low,belly,height(HEAD),far(HEAD),front,hind)
        check('a person below the ram does not touch the ground: '..text,low>-.5,low)
        return belly,front,hind,mid
      end
      for i=0,7 do below('walk',pose{pace=1,step=i/8}) below('run',pose{pace=1,run=1,step=i/8}) end
      for _,id in ipairs{'graze','look','ring','shake','lie','sniff','kneel','charge'} do for i=0,6 do below(id,play(id,i/6)) end below(id,stay(id)) end
      local belly,front,hind=below('rest',pose())
      check('the head shows below the belly',height(HEAD)<belly and height(CHEST)<belly,belly-height(HEAD))
      check('the head is between the legs',far(HEAD)<front and far(CHEST)>hind,front-far(HEAD))
      -- After the fall he lies beside the ram, on the side of the player, and not in the wool.
      for _,gaze in ipairs{-1.25,1.25} do
        local _,_,_,mid=below('fall',pose{fall=1,gaze=gaze})
        local side=gaze<0 and 1 or -1
        local _,y=at(CHEST)
        show('dead',gaze,y,mid,height(CHEST),height(HEAD))
        check('the dead person lies beside the ram',(y-mid)*side>look.mount.m.R*.9 and height(CHEST)<5 and height(HEAD)<6,y-mid)
      end
    end
  end
end
return T

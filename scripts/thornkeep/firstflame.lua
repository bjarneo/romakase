-- The rules test of the court of the First Fire: the shapes, the pictures, the steps, the blows, the broken plates, the holds and the falls.
-- luajit scripts/test-thornkeep.lua firstflame print   shows the measured numbers.
local T={}
-- The most shapes of each look. The rows of the creatures come from another pack.
function T.limits(kit)
  for name,n in pairs{surtar=260,surtar_sword=60,surtar_chain=60,works_chain=60,bale_guard=140,gloam_lord=170,ash_priest=120,captive=90,captive_woman=90,captive_elder=90} do kit.limits[name]=n end
end

function T.test(kit)
  local check=kit.check
  local ffi=require 'ffi'
  local models,cast,motion,Rig=require 'models',require 'cast',require 'motion',require 'rig'
  local abs,max,min,sqrt,sin,cos,pi=math.abs,math.max,math.min,math.sqrt,math.sin,math.cos,math.pi
  local N,Z=Rig.N,Rig.Z
  local LAST=191
  -- A shape is a row of 15 numbers. The first 12 are its places and its sizes, and the last one holds the colour and the kind.
  local out=ffi.new('tk_shape[?]',1024)
  local raw=ffi.cast('float*',out)
  local show=arg and arg[2]=='print' and print or function() end
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=0,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0,anger=0,turn=0,hop=0,gaze=0,under=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local function figure(name) return models.look(cast[name].model,cast[name].o) end
  -- Place the nodes without a camera: x points forward, y to the left and z up, and the unit is one unit of the model.
  local function place(look,p)
    ffi.fill(N,48) N[0],N[5],N[10]=1,1,1
    Rig.k=1
    for i=0,LAST do Z[i]=1 end
    p.gaze,p.under=0,0
    look:move(p)
  end
  local function at(n,x,y,z)
    local m=N+n*12
    x,y,z=x or 0,y or 0,z or 0
    return m[0]*x+m[1]*y+m[2]*z+m[3]-N[3],m[4]*x+m[5]*y+m[6]*z+m[7]-N[7],m[8]*x+m[9]*y+m[10]*z+m[11]-N[11]
  end
  local function height(n,x,y,z) local _,_,h=at(n,x,y,z) return h end
  local function far(n,x,y,z) return (at(n,x,y,z)) end
  -- Return the lowest point of all solid shapes above the ground. A sword goes into the ground, so its nodes from a to b do not count.
  local function lowest(look,a,b)
    a,b=a or -1,b or -1
    local low,where=1e9
    for i=0,look.limbCount-1 do local q=look.limbs[i] if Z[q.n1]>0 and (q.n1<a or q.n1>b) then
      local v=min(height(q.n1,q.x1,q.y1,q.z1)-q.r1*Z[q.n1],height(q.n2,q.x2,q.y2,q.z2)-q.r2*Z[q.n2]) if v<low then low,where=v,q.n1 end end end
    return low,where
  end
  -- Draw a pose and check each number and the size of the picture. The depth counts with the radius of each shape.
  local size={}
  local function draw(look,name,angle,p,label)
    ffi.fill(out,ffi.sizeof(out))
    local deep=0
    for i=0,models.trace(look,angle,p,out,0)-1 do
      local s=out[i]
      for j=i*15,i*15+11 do local v=raw[j] if v~=v or abs(v)>1e6 then check('a number of '..name..': '..label,false,v) end end
      if s.a<32 then deep=max(deep,abs(s.az)+s.aw,abs(s.bz)+s.bw) end
    end
    local x0,y0,x1,y1=Rig.bounds()
    local w,h=x1-x0,y1-y0
    local q=size[name] or {0,0,0} size[name]=q
    q[1],q[2],q[3]=max(q[1],w),max(q[2],h),max(q[3],deep)
    if w>1020 or h>508 or deep>250 then check('the picture of '..name..': '..label,false,('%.0f by %.0f, depth %.0f'):format(w,h,deep)) end
  end
  -- The rise, the blow and the way back of a movement at the progress u. The weight follows the times of motion.lua.
  local function play(id,u,o)
    local p=pose(o)
    p.act,p.u,p.k,p.time,p.at=id,u,min(1,u*10,(1-u)*7),u*4,.5
    p.wind,p.hit,p.follow=u<.46 and min(1,u*4) or 0,u>=.46 and u<.56 and 1 or 0,u>=.56 and 1-(u-.56)/.44 or 0
    if p.air>0 then p.step=u*3%1 end
    return p
  end
  -- Play a movement with the rules of motion.lua. each(p,t,e) sees each pose.
  local function film(look,o,time,each,change,rate)
    rate=rate or 60
    local e={def={time=1.2},x=0,y=0,z=0,fx=1,fy=0,cool=0}
    for k,v in pairs(o or {}) do e[k]=v end
    motion.update(e,look,0,64)
    for i=1,time*rate do
      if change then change(e,i/rate) end
      if e.pose then e.pose=max(0,e.pose-1/rate) if e.pose==0 then e.pose=nil end end
      each(motion.update(e,look,i/rate,64).pose,i/rate,e)
    end
    return e
  end
  local memory=ffi.new('float[?]',(LAST+1)*12)
  local sizes=ffi.new('float[?]',LAST+1)
  local function keep() ffi.copy(memory,N,ffi.sizeof(memory)) for i=0,LAST do sizes[i]=Z[i] end end
  -- Return the longest way of a joint since keep. A node without a size does not count.
  local function way(to,least)
    local d,n=0,0
    for i=1,to or LAST do if Z[i]>(least or .05) and sizes[i]>(least or .05) then
      local m,q=N+i*12,memory+i*12
      local v=sqrt((m[3]-q[3])^2+(m[7]-q[7])^2+(m[11]-q[11])^2)
      if v>d then d,n=v,i end
    end end
    return d,n
  end

  -- The looks and their movements ----------------------------------------------------------
  -- Each movement with a blow has its length and the moment of the blow. body is the number of the solid nodes of a body.
  local looks={
    surtar={body=24,air=true,blade=50,flames=59,needs={'stand','heavy','sweep','throw','call','lash','wing','stomp','breath','takeoff','dive','land','bound','kneel','sit','roar','flinch','rise2'},
      times={stand={4},heavy={2,1},sweep={2,1},throw={2,1},call={2,1},lash={2,1},wing={2,1},stomp={2,1},breath={2,1},takeoff={1.2},land={1.2,hit=.47},dive={2,.8},roar={2,.6},rise2={3,1.4},flinch={.5}}},
    bale_guard={body=21,needs={'guard','bash','heavy','sweep','open','stomp','roar','flinch','salute'},
      times={bash={1.3,.6},heavy={1.5,.7},sweep={1.5,.7},stomp={1.5,.7},roar={1.8,.6},salute={2.4},flinch={.5}}},
    gloam_lord={body=15,free='rise',needs={'snuff','fade','rise','heavy','reach','split','roar','flinch','burn','sit'},
      times={snuff={2.2,1.2},heavy={1.6,.8},reach={2,.8},split={2.2,.8},roar={1.8,.7},burn={1.4},fade={1.2},rise={1.4},flinch={.5}}},
    ash_priest={body=10,needs={'swing','raise','cast','mend','kneel','heavy','flee','roar','flinch'},
      times={raise={2,.9},cast={1.3,.6},heavy={1.5,.7},mend={2},roar={1.6,.6},flee={1},flinch={.5}}},
    surtar_sword={body=3,free='land',air=true,still=true,needs={'land','shake'},times={land={1.6,.6},shake={1}}},
    surtar_chain={body=33,still=true,needs={'taut','lash'},times={lash={1.4,.6}}},
    works_chain={body=33,still=true,needs={'taut','lash'},times={lash={1.4,.6}}},
    captive={body=17,person=true,needs={'work','free','cheer','cower','flinch'},times={free={3},cheer={2},flinch={.5}}}}
  looks.captive_woman,looks.captive_elder=looks.captive,looks.captive
  local names={'surtar','surtar_sword','surtar_chain','works_chain','bale_guard','gloam_lord','ash_priest','captive','captive_woman','captive_elder'}
  -- The states of e.extra that change the body.
  local states={surtar={0,1,2,3,4,7},gloam_lord={0,1,2},surtar_chain={0,1},works_chain={0,1},captive={0,1}}
  kit.limits={}
  T.limits(kit)
  local function plain(v,where)
    local t=type(v)
    if t=='table' then for k,w in pairs(v) do plain(w,where) end elseif t~='number' and t~='string' and t~='boolean' then check('only plain values in the options of '..where,false,t) end
  end
  for _,name in ipairs(names) do
    local c,own=cast[name],looks[name]
    plain(c.o,name)
    local look=figure(name)
    show(name,'shapes',look.shapes)
    check('shapes of '..name,look.shapes<=kit.limits[name],look.shapes)
    check('number of movements of '..name,#look.acts<=20,#look.acts)
    for _,id in ipairs(own.needs) do check(name..' knows '..id,look.acts[id]) end
    if not own.still then
      check(name..' has small movements',look.idle and #look.idle>=2)
      for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>0,q[1]) end
      check('the shadow follows '..name,models.trunks[cast[name].model])
    end
    -- Each movement in 8 directions and in each state.
    for _,extra in ipairs(states[name] or {0}) do
      for a=0,7 do
        local angle=a*pi/4
        for air=0,own.air and 1 or 0 do for _,id in ipairs(look.acts) do
          for i=0,12 do draw(look,name,angle,play(id,i/12,{air=air,extra=extra}),id..(air>0 and ' in the air' or '')) end
          for i=0,3 do draw(look,name,angle,pose{act=id,u=1,k=1,time=i,extra=extra,air=air,step=i/4},'the hold '..id) end
        end end
        for i=0,11 do
          local v=i/12
          for _,p in ipairs{{step=v,pace=1},{step=v,pace=1,run=1},{time=v*4},{time=v*4,anger=1},{fall=v+1/12},{fall=v+1/12,air=1-v},{wind=1-v,hit=v},{hit=1-v,follow=v},{air=1,step=v},{air=1,step=v,glide=1,bank=v*2-1}} do
            if own.air or not p.air then p.extra=extra draw(look,name,angle,pose(p),'a pose') end
          end
        end
      end
    end
    show(name,('picture %.0f by %.0f, depth %.0f'):format(unpack(size[name])))
    check('the pictures of '..name,size[name][1]>20 and size[name][2]>10)
    -- A movement changes the pose. It starts and ends in the pose at rest. A sword that falls from above and a shadow that rises
    -- from the ground are the exceptions.
    for _,id in ipairs(look.acts) do
      local moves=0
      place(look,pose{act=id,u=own.still and .02 or .3,time=1}) keep()
      place(look,pose{time=1}) check('a movement without a weight, '..name..': '..id,way(own.body)<.01 or own.free==id,(way(own.body)))
      for i=1,11 do
        place(look,play(id,i/12)) keep()
        place(look,pose{time=i/3}) moves=max(moves,(way()))
      end
      check('the movement of '..name..': '..id,moves>.6,moves)
    end
    -- No part goes deep into the ground. The captives have the fall of all people.
    local low,where,node=1e9
    local function test(p,label) place(look,p) local v,n=lowest(look,own.blade,own.flames) if v<low then low,where,node=v,label,n end end
    if not own.still and name~='gloam_lord' then
      for run=0,1 do for i=0,15 do test(pose{step=i/16,pace=1,run=run},'run '..run) end end
      for i=0,15 do test(pose{time=i/4},'rest') test(pose{time=i/4,anger=1},'foe') if not own.person then test(pose{fall=i/15},'fall') end end
      for _,id in ipairs(look.acts) do for i=0,20 do test(play(id,i/20),id) end end
      show(name,'lowest',low,where,'node '..node)
      check(name..' stays above the ground',low>-3.4,where..' '..low..' node '..node)
    end
  end

  -- A goal can be far away: a hero runs from the blow, or the ring of a chain is on another wall.
  for _,q in ipairs{{'gloam_lord','reach'},{'surtar_chain','taut'},{'surtar_chain','lash'},{'works_chain','taut'},{'works_chain','lash'},{'captive','work'}} do
    local look=figure(q[1])
    for _,way in ipairs{1,5,8,12} do for a=0,7 do for i=0,6 do
      local v=a*pi/4
      draw(look,q[1],a%2*pi/4,play(q[2],i/6,{extra=1-i%2,goal={way*cos(v),way*sin(v)}}),q[2]..' to '..way..' tiles')
      draw(look,q[1],a%2*pi/4,pose{act=q[2],u=1,k=1,time=i,goal={way*cos(v),way*sin(v)}},'the hold '..q[2]..' to '..way..' tiles')
    end end end
    show(q[1],'far goals',unpack(size[q[1]]))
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
    local look=figure(name)
    local most,where=0,'-'
    for _,id in ipairs(look.acts) do local b=garbage(look,play(id,.5,{goal={3,1}})) if b>most then most,where=b,id end end
    for _,p in ipairs{{},{pace=1,run=1},{fall=.5},{extra=1}} do local b=garbage(look,pose(p)) if b>most then most,where=b,'rest' end end
    show('garbage',name,most,where) check('the poses of '..name..' make no tables',kit.lean(most),('%s %.0f'):format(where,most))
  end

  -- Movements in the game ------------------------------------------------------------------
  -- Between two pictures, no part goes more than 80 pixels at double size, except in a blow. The end of a movement is soft.
  for _,name in ipairs(names) do
    local look,own=figure(name),looks[name]
    local scale=2*look.size
    for id,q in pairs(own.times) do
      local most,node,when,last,part=0,0,0,0,0
      local had=false
      film(look,{poseId=id,poseT=q[1],pose=q[1],poseAt=q[2]},q[1]+.3,function(p,t)
        place(look,p)
        if had then
          local d,n=way(own.body,.3)
          d=d*scale
          -- The blow takes the last part of its rise. The impact of a landing is a blow too, and hit holds its moment.
          local beat=q[2] or q.hit
          local blow=beat and t>beat-.2 and t<beat+.12
          if not blow and d>most then most,node,when=d,n,t end
          if t>q[1]*.85 and d>last then last,part=d,n end
        end
        keep() had=true
      end,nil,30)
      show(name,id,('longest way %.0f px at %.2f, node %d'):format(most,when,node),('at the end %.0f px, node %d'):format(last,part))
      check(('no part of %s jumps in %s'):format(name,id),most<=80,('%.0f px at %.2f, node %d'):format(most,when,node))
      check(('%s ends %s softly'):format(name,id),last<=30,('%.0f px, node %d'):format(last,part))
    end
    -- A hold comes and goes without a jump, and it stays alive.
    for _,id in ipairs(own.needs) do if not own.times[id] then
      local most,node,when=0,0,0
      local had,moves=false,0
      film(look,{hold=id},4,function(p,t,e)
        place(look,p)
        if had then local d,n=way(own.body,.3) d=d*scale if d>most then most,node,when=d,n,t end if t>1.6 and t<2.5 then moves=max(moves,(way())*scale) end end
        keep() had=true
      end,function(e,t) if t>2.6 then e.hold=nil end end,30)
      show(name,'hold '..id,('longest way %.0f px at %.2f, node %d'):format(most,when,node),('alive %.1f px'):format(moves))
      check(('no part of %s jumps in the hold %s'):format(name,id),most<=80,('%.0f px at %.2f, node %d'):format(most,when,node))
      check(('%s lives in the hold %s'):format(name,id),moves>.2,moves)
    end end
    -- The fall.
    do
      local most,node,when=0,0,0
      local had=false
      local long=look.falls or .54
      film(look,{body=true,age=0},long+.4,function(p,t)
        place(look,p)
        if had then local d,n=way(own.body,.3) d=d*scale if d>most then most,node,when=d,n,t end end
        keep() had=true
      end,function(e) e.age=e.age+1/30 end,30)
      show(name,'fall',long,('longest way %.0f px at %.2f, node %d'):format(most,when,node))
      check('no part of '..name..' jumps in the fall',most<=80,('%.0f px at %.2f, node %d'):format(most,when,node))
    end
  end

  -- The clock of a pose goes from 0 to 4 and starts again. No part may jump then. A part without a size can start at a new place.
  for _,name in ipairs(names) do
    local look,most,part=figure(name),0
    local list={{},{act='swing',u=1,k=1},{act='bound',u=1,k=1},{act='work',u=1,k=1}}
    if looks[name].air then list[#list+1]={air=1,step=.3} end
    if not looks[name].still then list[#list+1]={anger=1} list[#list+1]={pace=1,step=.3} end
    for _,o in ipairs(list) do if not o.act or look.acts[o.act] then
      local last={}
      for i,t in ipairs{3.9999,0} do
        o.time=t
        place(look,pose(o))
        for n=1,LAST do
          local x,y,z=at(n)
          if i==1 then last[n]={x,y,z,Z[n]} else local q=last[n] if Z[n]>.02 and q[4]>.02 then local d=max(abs(q[1]-x),abs(q[2]-y),abs(q[3]-z)) if d>most then most,part=d,n end end end
        end
      end
    end end
    show(name,'clock',most,part)
    check('the clock of '..name..' starts again without a jump',most<.06,most..' node '..tostring(part))
  end

  -- The feet do not slide. A foot that stands keeps its place on the ground while the body moves over it.
  for name,q in pairs{surtar={feet={14,15},speeds={.8,1.4,2.6,4}},bale_guard={feet={12,13},speeds={.8,1.4,2.6}},captive={feet={10,11},speeds={1,1.6}}} do for _,v in ipairs(q.speeds) do
    local look=figure(name)
    place(look,pose())
    local rest={} for _,n in ipairs(q.feet) do rest[n]=height(n) end
    local first,slide,stand,all={},0,0,0
    film(look,nil,5,function(p,t,e)
      if t<2 then return end
      place(look,p)
      for _,n in ipairs(q.feet) do
        local x,_,z=at(n)
        x=x*look.size+e.x*motion.TILE
        all=all+1
        if z<rest[n]+.03 then stand=stand+1 first[n]=first[n] or x slide=max(slide,abs(x-first[n])) else first[n]=nil end
      end
    end,function(e) e.x=e.x+v/60 end)
    show(name,v,'slide',slide,'stands',stand/all)
    check(('the feet of %s at speed %.1f'):format(name,v),slide<2.2*look.size and stand>all*.02 and stand<all*.9,slide..' '..stand/all)
  end end

  -- Surtar ----------------------------------------------------------------------------------
  do
    local HEAD,HAND,SWORD,EDGE,PLATE,CROWN,MANE,CHAIN,WING,FOOT,HEART,LIVE,BURN,BEARD=5,20,50,51,34,73,93,60,126,14,9,24,52,83
    local look=figure('surtar')
    place(look,pose())
    local head=height(HEAD)
    show('surtar','head',head*look.size/32)
    check('Surtar is 2.6 times a person',(head+3)*look.size>=2.6*32,(head+3)*look.size/32)
    -- The wings are closed at rest and fill a hall when they open.
    local function span(p) place(look,p) local low,top=0,0 for n=WING,WING+27 do local _,y=at(n) if Z[n]>.05 then low,top=min(low,y),max(top,y) end end return top-low end
    local shut,open=span(pose()),span(play('roar',.5))
    show('surtar','wings',shut,open,'tiles',open*look.size/motion.TILE)
    check('the wings of Surtar open',open>shut*2 and open*look.size>7*motion.TILE,('%.1f %.1f'):format(shut,open))
    -- The blows.
    place(look,play('heavy',.45)) local up=height(SWORD,20)
    place(look,play('heavy',.53)) local down,ahead=height(SWORD,20),far(SWORD,20)
    show('surtar','heavy',up,down,ahead)
    check('the heavy blow of Surtar',up>head+6 and down<head*.4 and ahead>18,('%.1f %.1f %.1f'):format(up,down,ahead))
    local _,a=0 place(look,play('sweep',.4)) _,a=at(SWORD,26) local _,b=0 place(look,play('sweep',.62)) _,b=at(SWORD,26)
    check('the sweep goes from right to left',a<-10 and b>10,('%.1f %.1f'):format(a,b))
    place(look,play('stomp',.44)) local knee=max(height(FOOT),height(FOOT+1))
    place(look,play('stomp',.54)) check('the foot of Surtar comes down',knee>10 and max(height(FOOT),height(FOOT+1))<5,knee)
    place(look,play('lash',.52)) local reach=0 for i=0,5 do reach=max(reach,far(CHAIN+i,3)) end
    check('the chain of Surtar flies ahead',reach>50,reach)
    -- The hand is empty while the sword is away, and the throw empties it at the blow.
    place(look,pose()) check('the sword is in the hand',Z[SWORD]>.9 and Z[EDGE]>.5)
    for _,extra in ipairs{4,5,6,7} do place(look,pose{extra=extra}) check('the hand is empty',Z[SWORD]<.05 and Z[EDGE]<.05,extra) end
    place(look,play('throw',.3)) check('the sword before the throw',Z[SWORD]>.9)
    place(look,play('throw',.6)) check('the sword leaves the hand',Z[SWORD]<.05,Z[SWORD])
    place(look,play('call',.3,{extra=4})) check('no sword before the call',Z[SWORD]<.05,Z[SWORD])
    place(look,play('call',.7)) check('the sword after the call',Z[SWORD]>.9,Z[SWORD])
    -- Each level takes away plates and adds fire.
    local before,first=99
    for extra=0,3 do
      place(look,pose{extra=extra})
      local plates=0 for n=PLATE,PLATE+15 do if Z[n]>.3 then plates=plates+1 end end
      show('surtar','plates',extra,plates)
      check('the plates of level '..extra,plates<before,plates..' '..before)
      before=plates first=first or plates
    end
    check('most plates break',before<first*.5,before..' of '..first)
    -- In rise2 the plates of the new level break at the blow.
    for extra=1,3 do
      local early,late=0,0
      film(look,{extra=extra,poseId='rise2',poseT=3,pose=3,poseAt=1.4},3.2,function(p,t)
        place(look,p)
        local n=0 for i=PLATE,PLATE+15 do if Z[i]>.3 then n=n+1 end end
        if t>1 and t<1.1 then early=n elseif t>3.1 then late=n end
      end)
      show('surtar','rise2',extra,early,late)
      check('the plates break in rise2 '..extra,early>late,early..' '..late)
    end
    -- The hold bound: both hands are away from the body and the chains go to the ground on both sides.
    place(look,pose{act='bound',u=1,k=1,time=1}) local _,left=at(HAND) local _,right=at(HAND+1)
    show('surtar','bound',right,left)
    check('the chains hold both arms',right<-10 and left>10,('%.1f %.1f'):format(right,left))
    -- He sits on a throne before he stands up, and the movement joins the hold.
    check('the end of the throne',look.joins.stand=='sit')
    place(look,pose{act='sit',u=1,k=1}) keep() local seat=height(1)
    local jump
    film(look,{hold='sit'},5.8,function(p,t) place(look,p) if t>1.02 and t<1.1 then local d=way(24,.3)*2*look.size jump=max(jump or 0,d) end if t<1.2 then keep() end end,
      function(e,t) if t>1 and not e.up then e.up,e.hold,e.poseId,e.poseT,e.pose=true,nil,'stand',4,4 end end)
    show('surtar','throne',seat*look.size,jump)
    check('he gets up from the throne without a jump',jump<30,jump)
    -- He dies: he kneels, and all fire goes out. The sword leaves his hand and does not come back.
    local last,up=9,0
    for i=6,40 do place(look,pose{fall=i/40}) local z=Z[SWORD] up,last=max(up,z-last),z end
    check('the sword does not come back in the fall',up<.01 and last<.05,('%.2f %.2f'):format(up,last))
    place(look,pose{fall=.45}) check('fire in the fall',max(Z[CROWN],Z[MANE],Z[BEARD])>.2)
    for air=0,1 do
      place(look,pose{fall=1,air=air})
      local light=max(Z[EDGE],Z[7],Z[8],Z[HEART])
      for n=CROWN,MANE+11 do light=max(light,Z[n]) end
      for n=BURN,BURN+7 do light=max(light,Z[n]) end
      show('surtar','the light at the end',light,'head',height(HEAD))
      check('the First Fire goes out',light<.05,light)
      check('he ends on his knees',height(HEAD)<head*.85 and height(HEAD)>head*.3,height(HEAD))
    end
    -- In the air, the wings beat, and a glide holds them.
    place(look,pose{air=1,step=.25}) a=height(WING+1) place(look,pose{air=1,step=.75}) check('Surtar beats his wings',abs(height(WING+1)-a)>8,height(WING+1)-a)
    place(look,pose{air=1,glide=1,step=0}) a=height(WING+1) place(look,pose{air=1,glide=1,step=.5}) check('Surtar holds his wings in a glide',abs(height(WING+1)-a)<.5)
  end

  -- His sword and the chains ----------------------------------------------------------------
  do
    local SWORD,EDGE,GLOW=1,2,36
    local look=figure('surtar_sword')
    place(look,pose()) local hilt=height(SWORD)
    check('the sword stands in the ground',hilt>20 and height(SWORD,20)<hilt-15 and Z[EDGE]>.5 and Z[GLOW]>.3,hilt)
    place(look,play('land',.1)) check('the sword falls from above',height(SWORD)>hilt+25,height(SWORD))
    place(look,pose{air=1,step=0}) local x0=far(SWORD,20)-far(SWORD) place(look,pose{air=1,step=.5}) check('the sword turns in the air',x0*(far(SWORD,20)-far(SWORD))<0)
    place(look,pose{air=1,glide=1}) check('the point is ahead',far(SWORD,20)-far(SWORD)>18)
    place(look,pose{fall=1}) check('the fire of the sword goes out',max(Z[EDGE],Z[GLOW])<.05 and Z[SWORD]>.9)
    for name,first in pairs{surtar_chain=1,works_chain=17} do
      look=figure(name)
      for _,goal in ipairs{{3,0},{0,3},{-2,2},{1,0},{5,-1}} do for extra=0,1 do
        place(look,pose{act='taut',u=1,k=1,goal=goal,extra=extra})
        -- The last link ends at the goal.
        local x,y,z=at(first+15,3.7)
        local gx,gy=goal[1]*motion.TILE/look.size,goal[2]*motion.TILE/look.size
        local d=sqrt((x-gx)^2+(y-gy)^2)
        show(name,'taut',goal[1],goal[2],d,z)
        check(('the end of %s at %g,%g'):format(name,goal[1],goal[2]),d<4 and (extra==0 and z<6 or extra==1 and z>22 and z<34),('%.1f %.1f'):format(d,z))
      end end
    end
    look=figure('surtar_chain') place(look,pose{fall=1}) local light=0 for n=1,16 do light=max(light,Z[n]) end check('the fire of the chain goes out',light<.05 and Z[17]>.5,light)
  end

  -- The Bale Guard ---------------------------------------------------------------------------
  do
    local CHEST,HEAD,EYES,HAND,SHIELD,SPEAR=3,5,6,18,22,23
    local TALL=26.5
    local look=figure('bale_guard')
    place(look,pose()) local head=height(HEAD)
    show('bale_guard','head',(head+2)*look.size/32)
    check('the guard is 1.6 times a person',(head+2)*look.size>1.45*32 and (head+2)*look.size<1.9*32,(head+2)*look.size/32)
    -- In the hold guard, the shield goes from the feet to the eyes in front of the body.
    place(look,pose{act='guard',u=1,k=1,time=1})
    local x,y,low=at(SHIELD) local top,eyes=height(SHIELD,0,0,TALL),height(HEAD)
    show('bale_guard','shield',x,y,low,top,eyes)
    check('the shield is a wall from the feet to the eyes',low<3 and top>eyes-3.5 and x>far(CHEST)+2 and abs(y)<4,('%.1f %.1f %.1f %.1f'):format(x,y,low,top))
    -- The hold open takes the shield away from the front, and the light of the shield shows the side.
    place(look,pose{act='open',u=1,k=1,time=1}) x,y=at(SHIELD) show('bale_guard','open',x,y) check('the chest is free in open',y>6,('%.1f %.1f'):format(x,y))
    place(look,play('bash',.45)) x=far(SHIELD,0,0,13) place(look,play('bash',.53)) check('the shield strikes ahead',far(SHIELD,0,0,13)>x+5,far(SHIELD,0,0,13)-x)
    place(look,play('heavy',.45)) local up=height(SPEAR,18) place(look,play('heavy',.53)) check('the spear strikes down',up>head+6 and height(SPEAR,18)<head*.4 and far(SPEAR,18)>14,('%.1f %.1f %.1f'):format(up,height(SPEAR,18),far(SPEAR,18)))
    -- The shield falls last. It still stands when the head lies.
    local lies,falls
    for i=0,60 do
      place(look,pose{fall=i/60})
      if not lies and height(HEAD)<8 then lies=i/60 end
      if not falls and height(SHIELD,0,0,TALL)-height(SHIELD)<TALL*.5 then falls=i/60 end
    end
    -- He goes down and does not rise again.
    local last,up=99,0
    for i=0,30 do place(look,pose{fall=i/60}) local h=height(HEAD) up,last=max(up,h-last),h end
    show('bale_guard','rises in the fall',up) check('the guard does not rise in his fall',up<.6,up)
    show('bale_guard','falls',lies,falls)
    check('the shield falls last',lies and falls and falls>lies+.1,tostring(lies)..' '..tostring(falls))
    check('the eyes go out',Z[EYES]<.05,Z[EYES])
  end

  -- The Gloam Lord ---------------------------------------------------------------------------
  do
    local HEAD,EYES,SMOKE,ORB,SHADE=5,6,18,80,87
    local look=figure('gloam_lord')
    place(look,pose()) local tall=height(HEAD)
    show('gloam_lord','head',(tall+3)*look.size/32)
    check('the lord is 2.1 times a person',(tall+3)*look.size>1.95*32,(tall+3)*look.size/32)
    check('the rise of the lord',look.joins.rise=='fade')
    local seen=0
    film(look,{hold='fade'},2.4,function(p,t) place(look,p) if t>1.6 then seen=max(seen,Z[EYES]) end end)
    check('the lord stays in the ground',seen<.05,seen)
    local last film(look,{poseId='rise',poseT=1.4,pose=1.4},1.8,function(p,t) place(look,p) last=height(HEAD) end)
    check('the lord comes out of the ground',last>tall*.8,last)
    -- The light goes into his hands before the blow and is gone after it.
    place(look,play('snuff',.4)) check('the light in the hands',max(Z[ORB],Z[ORB+1])>.5,Z[ORB])
    place(look,play('snuff',.8)) check('the light is gone',max(Z[ORB],Z[ORB+1])<.05,Z[ORB])
    -- e.extra takes pairs of arms away.
    local function arms(extra) place(look,pose{anger=1,extra=extra}) local n=0 for i=SMOKE,SMOKE+12,4 do if Z[i]>.3 then n=n+1 end end return n end
    show('gloam_lord','arms of smoke',arms(0),arms(1),arms(2))
    check('the arms of smoke',arms(0)==4 and arms(1)==2 and arms(2)==0,arms(0)..arms(1)..arms(2))
    -- Three shadows step away from the body.
    local n=0 place(look,play('split',.75)) for i=0,2 do local x,y=at(SHADE+2*i) if Z[SHADE+2*i]>.3 and sqrt(x*x+y*y)>14 then n=n+1 end end
    check('three shadows step out',n==3,n)
    place(look,pose{fall=1}) check('the lord ends on the ground',height(HEAD)<tall*.4 and Z[EYES]<.05,height(HEAD))
  end

  -- The Ash Priest ---------------------------------------------------------------------------
  do
    local HEAD,EYES,HAND,POT,COAL,ORB=3,4,9,17,18,46
    local look=figure('ash_priest')
    place(look,pose()) local tall=height(HEAD)
    -- The burner circles around the head in the hold swing.
    local x0,x1,y0,y1=99,-99,99,-99
    for i=0,31 do place(look,pose{act='swing',u=1,k=1,time=i/8}) local x,y,z=at(POT) x0,x1,y0,y1=min(x0,x),max(x1,x),min(y0,y),max(y1,y) check('the burner is high',z>tall*.55,z) end
    show('ash_priest','swing',x0,x1,y0,y1)
    check('the burner makes a circle',x1-x0>10 and y1-y0>10,('%.1f %.1f'):format(x1-x0,y1-y0))
    place(look,play('raise',.4)) local low=height(HAND+1) place(look,play('raise',.55)) check('the hand lifts the flame',height(HAND+1)>low+12,height(HAND+1)-low)
    place(look,play('mend',.5)) check('the flame of mend',Z[ORB]>.5,Z[ORB])
    place(look,pose{act='kneel',u=1,k=1}) check('the priest kneels',height(HEAD)<tall*.8,height(HEAD))
    place(look,pose{fall=1}) check('the priest falls to ash',height(HEAD)<tall*.35 and max(Z[COAL],Z[EYES])<.05,height(HEAD))
  end

  -- The captives -----------------------------------------------------------------------------
  do
    local HEAD,HAND,CUFF,DRAG,HAUL,RING,PILE,COLLAR=4,16,160,164,168,178,179,180
    local look=figure('captive')
    place(look,pose()) local tall=height(HEAD)
    check('iron at rest',Z[CUFF]==1 and Z[COLLAR]==1 and Z[DRAG]==1 and Z[HAUL]==0 and Z[PILE]==0)
    place(look,pose{extra=1}) check('a free captive has no iron',Z[CUFF]==0 and Z[CUFF+2]==0 and Z[DRAG]==0 and Z[COLLAR]==0)
    -- In the work, the chain goes from the ring to the hands and moves with them.
    local near,wide=99,-99
    for i=0,15 do
      place(look,pose{act='work',u=1,k=1,time=i/4}) local x,y,z=at(HAND) near,wide=min(near,x),max(wide,x)
      check('the chain of the work',Z[HAUL]==1 and Z[RING]==1)
      local d=99 for h=0,1 do x,y,z=at(HAND+h) local a,b,c=at(HAUL+6) d=min(d,sqrt((a-x)^2+(b-y)^2+(c-z)^2)) end
      check('the chain is in the hands',d<.5,d)
    end
    show('captive','work',near,wide)
    check('the captive pulls',wide-near>6,wide-near)
    -- The iron opens, falls and stays. The hands are free at the end.
    place(look,play('free',.2)) check('iron before free',Z[CUFF]==1)
    place(look,play('free',.5)) check('the iron lies on the ground',Z[CUFF]==0 and Z[PILE]==1 and height(PILE)<1,height(PILE))
    place(look,pose{act='free',u=.75,k=1}) check('both arms go up',min(height(HAND),height(HAND+1))>tall,height(HAND))
    place(look,pose{act='cower',u=1,k=1}) check('the captive is small',height(HEAD)<tall*.72,height(HEAD))
    local r=figure('captive') r=models.look('captive',cast.captive.o) check('three looks',cast.captive_woman and cast.captive_elder and r)
  end

  -- No loose dots ----------------------------------------------------------------------------
  -- A part that is thinner than one pixel breaks into dots beside the figure. Count the groups of fewer than 5 pixels.
  do
    local Sculpt=require 'sculpt'
    local seen=ffi.new('uint8_t[?]',1024*512)
    local stack=ffi.new('int32_t[?]',1024*512)
    local function loose(look,angle,p)
      local n,count=models.trace(look,angle,p,out,0),0
      -- The sparks, the streaks and the mist are dots and clouds on purpose.
      for i=0,n-1 do if out[i].a<96 then if count~=i then out[count]=out[i] end count=count+1 end end
      local x0,y0,x1,y1=Rig.bounds()
      local w,h=math.ceil(x1-x0)+6,math.ceil(y1-y0)+6
      local s=Sculpt.new(w,h,math.floor(3-x0),math.floor(3-y0))
      Sculpt.clear(s) Sculpt.paint(s,out,0,count)
      ffi.fill(seen,w*h)
      local groups=0
      for i=0,w*h-1 do if seen[i]==0 and s.px[i*4+3]>12 then
        local top,area=1,0
        stack[0],seen[i]=i,1
        while top>0 do
          top,area=top-1,area+1
          local j=stack[top]
          for y=-w,w,w do for x=-1,1 do local o=j+x+y if o>=0 and o<w*h and seen[o]==0 and s.px[o*4+3]>12 then seen[o]=1 stack[top]=o top=top+1 end end end
        end
        if area<5 then groups=groups+1 end
      end end
      return groups
    end
    for _,name in ipairs{'surtar','bale_guard','gloam_lord','ash_priest','captive','works_chain'} do
      local look,sum,count=figure(name),0,0
      for a=0,7 do for _,p in ipairs{pose{time=a/2},pose{time=a/2,anger=looks[name].still and 0 or 1},pose{step=a/8,pace=looks[name].still and 0 or 1},play(look.acts.roar and 'roar' or 'flinch',.5)} do sum,count=sum+loose(look,a*pi/4,p),count+1 end end
      show(name,'loose dots',sum/count)
      check(name..' has no loose dots',sum/count<.35,sum/count)
    end
  end
  -- The lamps go out with the fire. more/daemons.lua asks for them in the scene.
  do
    local scene
    local G={mobs={},bodies={},on=function(name,fn) if name=='scene' then scene=fn end end}
    require('more.daemons').game(G)
    local lamps=0
    local far=0
    local view={visible=function() return true end,lamp=function(x,y,z,l) lamps=lamps+1 far=max(far,l[4]) end}
    local function light(name,p)
      lamps,far=0,0
      local look=figure(name)
      G.mobs[1]={x=20,y=30,z=7,lift=0,look=look,figure={look=look,angle=0,pose=p}}
      scene({lampPower=.5,inside=0},view)
      return lamps,far
    end
    for name,n in pairs{surtar=3,surtar_sword=1,surtar_chain=1,bale_guard=2,ash_priest=1,gloam_lord=1} do
      local a,b=light(name,pose())
      show(name,'lamps',a,b)
      check('the light of '..name,a==n and b>10,a..' '..b)
      check('no light after the fall of '..name,light(name,pose{fall=1})==0,lamps)
    end
    check('the flame of mend gives light',light('ash_priest',play('mend',.5))==2,lamps)
    check('the light in the hands of the lord',light('gloam_lord',play('snuff',.4))==3,lamps)
    check('the light that burns him shows at night',light('gloam_lord',play('burn',.4))==2,lamps)
    check('no light of the lord in the ground',light('gloam_lord',pose{act='fade',u=1,k=1,at=.5})==0,lamps)
  end
end
return T

-- The rules test of the daemons: their shapes, their movements, their feet on the ground, the wings, the fire and the shadow.
local T={}
-- The most shapes of each look. The rows of the creatures come from another pack.
function T.limits(kit)
  for name,n in pairs{balewing=170,grimbrand=220,rime_fiend=140,gloam_daemon=140,gloam_seer=140,gloamling=70,cinder_hound=90} do kit.limits[name]=n end
end

function T.test(kit)
  local check=kit.check
  local ffi=require 'ffi'
  local models,cast,motion,Rig,Wings=require 'models',require 'cast',require 'motion',require 'rig',require 'wings'
  local abs,max,min,sqrt,sin,cos,pi=math.abs,math.max,math.min,math.sqrt,math.sin,math.cos,math.pi
  local N,Z=Rig.N,Rig.Z
  local LAST=191
  -- A shape is a row of 15 numbers. The first 12 are its places and its sizes, and the last one holds the colour and the kind.
  local out=ffi.new('tk_shape[?]',1024)
  local raw=ffi.cast('float*',out)
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=0,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0,anger=0,turn=0,hop=0,gaze=0,under=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local function figure(name) return models.look(cast[name].model,cast[name].o) end
  -- Return true for a picture with sound numbers inside the limits. The depth counts with the radius of each shape.
  local function draw(look,angle,p)
    ffi.fill(out,ffi.sizeof(out))
    for i=0,models.trace(look,angle,p,out,0)-1 do
      local s=out[i]
      for j=i*15,i*15+11 do local v=raw[j] if v~=v or abs(v)>1e6 then return false,'a wrong number' end end
      if s.a<32 then
        local deep=max(abs(s.az)+s.aw,abs(s.bz)+s.bw)
        if deep>250 then return false,deep end
      end
    end
    local x0,y0,x1,y1=Rig.bounds()
    return x1-x0<=1020 and y1-y0<=508,x1-x0
  end
  -- Place the nodes without a camera: x points forward, y to the left and z up, and the unit is one unit of the model.
  local function place(look,p)
    ffi.fill(N,48) N[0],N[5],N[10]=1,1,1
    Rig.k=1
    for i=0,LAST do Z[i]=1 end
    look:move(p)
  end
  -- The place of a point of a node in the axes of the root.
  local function at(n,x,y,z)
    local m=N+n*12
    x,y,z=x or 0,y or 0,z or 0
    return m[0]*x+m[1]*y+m[2]*z+m[3]-N[3],m[4]*x+m[5]*y+m[6]*z+m[7]-N[7],m[8]*x+m[9]*y+m[10]*z+m[11]-N[11]
  end
  local function height(n,x,y,z) local _,_,h=at(n,x,y,z) return h end
  local function far(n,x,y,z) return (at(n,x,y,z)) end
  -- Return the lowest point of all solid shapes above the ground.
  local function lowest(look)
    local low=1e9
    for i=0,look.limbCount-1 do local q=look.limbs[i] if Z[q.n1]>0 then low=min(low,height(q.n1,q.x1,q.y1,q.z1)-q.r1*Z[q.n1],height(q.n2,q.x2,q.y2,q.z2)-q.r2*Z[q.n2]) end end
    for i=0,look.eggCount-1 do local q=look.eggs[i] if Z[q.n]>0 then local m=N+q.n*12 low=min(low,height(q.n,q.x,q.y,q.z)-sqrt((m[8]*q.rx)^2+(m[9]*q.ry)^2+(m[10]*q.rz)^2)) end end
    return low
  end
  local show=arg and arg[2]=='print' and print or function() end
  -- The rise, the blow and the way back of a movement at the progress u. The weight follows the times of motion.lua.
  local function play(id,u,o)
    local p=pose(o)
    p.act,p.u,p.k,p.time,p.at=id,u,min(1,u*10,(1-u)*7),u*4,.5
    p.wind,p.hit,p.follow=u<.46 and min(1,u*4) or 0,u>=.46 and u<.56 and 1 or 0,u>=.56 and 1-(u-.56)/.44 or 0
    if p.air>0 then p.step=u*3%1 end
    return p
  end
  -- Play a movement with the rules of motion.lua, 60 steps in one second. each(p,t) sees each pose.
  local function film(look,o,time,each,change)
    local e={def={time=1.2},x=0,y=0,z=0,fx=1,fy=0,cool=0}
    for k,v in pairs(o or {}) do e[k]=v end
    motion.update(e,look,0,64)
    for i=1,time*60 do
      if change then change(e,i/60) end
      if e.pose then e.pose=max(0,e.pose-1/60) if e.pose==0 then e.pose=nil end end
      each(motion.update(e,look,i/60,64).pose,i/60,e)
    end
    return e
  end

  -- The looks and their movements ----------------------------------------------------------
  local names={'balewing','grimbrand','rime_fiend','gloam_daemon','gloam_seer','gloamling','cinder_hound'}
  local needs={
    balewing={'flinch','roar','heavy','sweep','throw','wing','stomp','kneel','takeoff','land','raise','breath','dive','leap','charge'},
    rime_fiend={'flinch','roar','heavy','stomp','breath'},
    gloam_daemon={'flinch','roar','heavy','fade','rise','reach'},
    gloam_seer={'flinch','roar','raise','cast','snuff'},
    gloamling={'flinch','roar','heavy','leap','cower','howl'},
    cinder_hound={'flinch','roar','heavy','pounce','howl','breath'}}
  needs.grimbrand=needs.balewing
  local memory=ffi.new('float[?]',(LAST+1)*12)
  local sizes=ffi.new('float[?]',LAST+1)
  local function keep() ffi.copy(memory,N,ffi.sizeof(memory)) for i=0,LAST do sizes[i]=Z[i] end end
  -- Return the longest way between the last place and this one, for a point 6 units in front of each joint. A hidden node does not count.
  local function way(from,to)
    local d=0
    for n=from or 1,to or LAST do if Z[n]>.05 and sizes[n]>.05 then
      local m,q,v=N+n*12,memory+n*12,0
      for j=0,8,4 do v=v+(m[j+3]+6*m[j]-q[j+3]-6*q[j])^2 end
      d=max(d,sqrt(v))
    end end
    return d
  end
  kit.limits={}
  T.limits(kit)
  local most=kit.limits
  for _,name in ipairs(names) do
    local look=figure(name)
    check('shapes of '..name,look.shapes<=most[name],look.shapes)
    check('number of movements of '..name,#look.acts<=20,#look.acts)
    for _,id in ipairs(needs[name]) do check(name..' knows '..id,look.acts[id]) end
    check(name..' has small movements',#look.idle>=2)
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>0) end
    for _,id in ipairs(look.acts) do for air=0,look.m.wing and 1 or 0 do
      local where=name..(air==1 and ' in the air: ' or ': ')..id
      local moves=0
      for i=0,12 do
        local p=play(id,i/12,{air=air})
        for a=0,7 do local ok,v=draw(look,a*pi/4,p) if not ok then check('the picture of '..where,false,v) end end
        place(look,p) keep()
        place(look,pose{air=air,step=p.step,time=p.time}) moves=max(moves,way())
      end
      show(where,moves)
      check('the movement of '..where,moves>2,moves)
      -- Without a weight, a movement leaves the normal pose of the solid parts alone. The clock of the flames makes whole turns in
      -- a movement, so at the end all parts are in their place. A body that comes out of the ground is the exception.
      if id~='rise' then
        place(look,pose{act=id,u=.3,air=air,time=1}) keep()
        place(look,pose{air=air,time=1}) check('a movement without a weight, '..where,way(1,24)<.001,way(1,24))
        place(look,pose{act=id,u=1,air=air,time=1}) keep()
        place(look,pose{air=air,time=1}) check('the end of '..where,way()<.5,way())
      end
    end end
    -- Each stride, the blow, the fall, a flight and a held pose fit into a picture.
    for a=0,7 do
      for i=0,11 do
        local v=i/12
        for _,p in ipairs{{step=v,pace=1},{step=v,pace=1,run=1},{step=v,pace=1,run=2},{time=v*4},{time=v*4,anger=1},{fall=v+1/12},{wind=1-v,hit=v},{hit=1-v,follow=v},{air=1,step=v},{air=1,step=v,glide=1,bank=v*2-1}} do
          local ok,q=draw(look,a*pi/4,pose(p))
          if not ok then check('a picture of '..name,false,q) end
        end
      end
    end
  end

  -- No part goes deep into the ground. The spikes of a club, a claw or a hand can press 2 units into it.
  -- The plan beast lets the upper joints of the legs sink deeper when the body lies on its side.
  for _,name in ipairs(names) do
    local look=figure(name)
    local low,where=1e9
    local function test(p,label) place(look,p) local v=lowest(look) if v<low then low,where=v,label end end
    for run=0,2 do for i=0,15 do test(pose{step=i/16,pace=1,run=run},'run '..run) end end
    for i=0,15 do test(pose{fall=i/15},'fall') test(pose{time=i/4},'rest') test(pose{time=i/4,anger=1},'foe') test(pose{wind=1-i/15,hit=i/15},'rise') test(pose{hit=1-i/15,follow=i/15},'blow') end
    for _,id in ipairs(look.acts) do for i=0,20 do test(play(id,i/20),id) end end
    show(name,'lowest',low,where)
    check(name..' stays above the ground',low>(name=='cinder_hound' and -3.2 or -2),where..' '..low)
  end

  -- The feet do not slide. A foot that stands keeps its place on the ground while the body moves over it.
  -- feet holds the nodes, and a node stands at its height at rest.
  for name,q in pairs{balewing={feet={16,17},speeds={1,1.7,3.2,4.6}},rime_fiend={feet={16,17},speeds={1,1.7,3}},gloamling={feet={12,13,20,21},speeds={1,1.7,4.6,6}},cinder_hound={feet={16,17,18,19},speeds={1,1.7,4.6,8}}} do for _,v in ipairs(q.speeds) do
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
    check(('the feet of %s at speed %.1f'):format(name,v),slide<1.6*look.size and stand>all*.1 and stand<all*.85,slide)
  end end

  -- Movements in the game. No part jumps at the end of a movement, and both hoofs of a standing body stay in their place.
  for name,list in pairs{
    balewing={heavy={1.8,1},sweep={1.6,.8},throw={1.7,.8},wing={1.6,.8},stomp={1.6,.8},roar={1.8}},grimbrand={heavy={1.8,1},throw={1.7,.8}},
    rime_fiend={heavy={2,1.1},stomp={1.6,.8},breath={1.8,.7},roar={1.6}},gloam_daemon={heavy={1.5,.8},reach={1.5,.7},roar={1.6},flinch={.6}},
    gloam_seer={raise={1.8,.9},cast={1.4,.7},snuff={2,1},flinch={.6}},gloamling={heavy={1.1,.6},howl={1.6},cower={1.2},flinch={.5}},cinder_hound={howl={1.8},breath={1.4,.6}}} do
    local look=figure(name)
    for id,q in pairs(list) do
      local jump,part,had=0,0,false
      film(look,{poseId=id,poseT=q[1],pose=q[1],poseAt=q[2]},q[1]+.2,function(p,t)
        place(look,p)
        -- The last quarter of the movement. The wisps, the sparks and the flames start again and again, so only solid parts count.
        if had and t>q[1]*.8 then for n=1,name=='cinder_hound' and 24 or 30 do if Z[n]>.3 and sizes[n]>.3 then
          local m,o=N+n*12,memory+n*12
          local d=sqrt((m[3]-o[3])^2+(m[7]-o[7])^2+(m[11]-o[11])^2)
          if d>jump then jump,part=d,n end
        end end end
        keep() had=true
      end)
      show(name,id,'last steps',jump,part)
      check(('%s ends %s softly'):format(name,id),jump<3*look.size,('%.2f at the node %d'):format(jump,part))
    end
  end

  -- The great daemons -----------------------------------------------------------------------
  local CHEST,HEAD,JAW,EYES,MAW,HOOF,HAND,SWORD,EDGE,CHAIN,MANE,BURN,SPARK,WING=3,5,6,7,8,16,22,24,25,33,41,59,72,80
  for _,name in ipairs{'balewing','grimbrand','rime_fiend'} do
    local look=figure(name)
    local ice=name=='rime_fiend'
    place(look,pose())
    local head,tip=height(HEAD),height(SWORD,23.4)
    check(name..' stands',lowest(look)>-1.3 and lowest(look)<.3,lowest(look))
    check('the size of '..name,look.size>=1.8 and head*look.size>=1.6*32,head*look.size)
    -- A heavy blow has a high rise and ends at the ground.
    place(look,play('heavy',.45)) local up=height(SWORD,20)
    place(look,play('heavy',.52)) local down,ahead=height(SWORD,20),far(SWORD,20)
    show(name,'heavy',up,down,ahead,head)
    check('the heavy blow of '..name,up>head+4 and down<head*.45 and ahead>16,('%.1f %.1f %.1f'):format(up,down,ahead))
    place(look,play('stomp',.44)) local knee=max(height(HOOF),height(HOOF+1))
    place(look,play('stomp',.52)) check('the hoof of '..name..' comes down',knee>6 and max(height(HOOF),height(HOOF+1))<4,knee)
    -- The mouth opens for a roar, and the head goes up.
    local function gape(p) place(look,p) local a,b=N+JAW*12,N+HEAD*12 return math.acos(max(-1,min(1,a[0]*b[0]+a[4]*b[4]+a[8]*b[8]))) end
    local wide,shut=gape(play('roar',.5)),gape(pose())
    show(name,'mouth',wide,shut)
    check('the mouth of '..name,wide>shut+.25,wide-shut)
  end
  for _,name in ipairs{'balewing','grimbrand'} do
    local look=figure(name)
    local step=Wings.nodes(4)
    -- The way between the tips of the two wings.
    local function span(p)
      place(look,p)
      local w=0
      for j=0,step-1 do local _,a=at(WING+j) local _,b=at(WING+step+j) w=max(w,a-b) end
      return w
    end
    -- The height ends at the top of the skull. The horns do not count.
    place(look,pose()) local tall=height(HEAD)+2.5
    local shut,foe,open=span(pose()),span(pose{anger=1}),max(span(play('roar',.5)),span(pose{air=1,glide=1}))
    show(name,'wings',shut,foe,open,tall)
    check('the closed wings of '..name,shut<24,shut)
    check('the wings of '..name..' open for a foe',foe>shut*2.2,foe)
    check('the wings of '..name..' are wide',open>tall*2.3,open/tall)
    -- A beat is wide on the way down and folded on the way up.
    local top,wide,small,last={},0,1e9
    for i=0,31 do local w=span(pose{air=1,step=i/32}) top[i]=height(WING+1) wide,small=max(wide,w),min(small,w) end
    -- Compare the two widths while the wrist passes the middle of its way.
    local high,low=max(unpack(top,0,31)),min(unpack(top,0,31))
    local falls,rises=0,1e9
    for i=0,31 do if abs(top[i]-(high+low)/2)<(high-low)*.2 then
      local w=span(pose{air=1,step=i/32})
      if top[(i+1)%32]<top[i] then falls=max(falls,w) else rises=min(rises,w) end
    end end
    show(name,'beat',wide,small,falls,rises)
    check('the wings of '..name..' fold on the way up',falls>rises*1.15,falls/rises)
    -- The wings push forward.
    place(look,pose()) local back=far(WING+step-5)
    place(look,play('wing',.52)) check('the wings of '..name..' push forward',far(WING+2)>back+14,far(WING+2)-back)
    -- The chain has 6 links. It flies ahead and comes back.
    place(look,pose()) local near=far(CHAIN+6)
    place(look,play('throw',.52)) local reach=far(CHAIN+6)
    place(look,play('throw',.99)) local home=far(CHAIN+6)
    show(name,'chain',near,reach,home,'tiles',reach*look.size/motion.TILE)
    check('the chain of '..name..' flies ahead',reach>45 and abs(home-near)<14,reach)
    -- All fire goes out in the fall: the mane, the blade, the eyes, the mouth, the chain and the sparks.
    place(look,pose{fall=1})
    local light=0
    for n=EYES,MAW do light=max(light,Z[n]) end
    for n=CHAIN,CHAIN+5 do light=max(light,Z[n]) end
    for n=MANE,MANE+look.m.flames-1 do light=max(light,Z[n]) end
    for n=BURN,BURN+3 do light=max(light,Z[n]) end
    check('the fire of '..name..' goes out',max(light,Z[EDGE],Z[SPARK],Z[SPARK+1])<.05,light)
    place(look,pose()) check('the fire of '..name..' burns',min(Z[MANE],Z[EDGE],Z[CHAIN+5],Z[BURN])>.4)
  end

  -- The shadow ------------------------------------------------------------------------------
  do
    local look=figure('gloam_daemon')
    local CORE,EYE,CLAW,HOLE,PUFF,FOG=4,6,22,104,130,96
    place(look,pose()) local head=height(5)
    check('the gloam daemon has no feet',Z[FOG+6]==1 and height(8)<head*.6)
    place(look,play('heavy',.45)) local up=min(height(CLAW),height(CLAW+1))
    place(look,play('heavy',.52)) check('both claws come down',up>head and max(height(CLAW),height(CLAW+1))<head*.55,up)
    place(look,pose()) local calm=Z[CORE]
    place(look,play('roar',.5)) check('the chest of the gloam daemon opens',Z[CORE]>calm*1.6,('%.2f %.2f'):format(Z[CORE],calm))
    -- The light burns holes into it, and they close again.
    local wide=0
    for i=1,20 do place(look,play('flinch',i/20*.99)) for n=HOLE,HOLE+4 do wide=max(wide,Z[n]) end end
    place(look,play('flinch',.99)) local left=0 for n=HOLE,HOLE+4 do left=max(left,Z[n]) end
    check('the holes of a flinch',wide>.8 and left<.1,('%.2f %.2f'):format(wide,left))
  end
  -- A shadow falls into the ground and stays there until it comes out again. Its hands come first.
  for name,q in pairs{gloam_daemon={head=5,eyes=6,hand=22},gloam_seer={head=2,eyes=3,hand=18},gloamling={head=3,eyes=5,hand=12}} do
    local look=figure(name)
    check('the rise of '..name,look.joins.rise=='fade')
    place(look,pose()) local tall=height(q.head)
    local seen=0
    local e=film(look,{poseId='fade',poseT=1.2,pose=1.2},1.2,function(p,t) place(look,p) if t>1.1 and t<1.19 then seen=max(seen,height(q.head)*min(1,Z[q.eyes]),Z[q.eyes]) end end)
    show(name,'fade',tall,seen)
    check(name..' vanishes',seen<tall*.2,seen)
    seen=0
    film(look,{hold='fade'},2,function(p,t) place(look,p) if t>1 then seen=max(seen,Z[q.eyes]) end end)
    check(name..' stays in the ground',seen<.05,seen)
    -- The rise starts below the ground and ends in the normal pose.
    local first,last,hands
    film(look,{poseId='rise',poseT=1.4,pose=1.4},1.8,function(p,t)
      place(look,p)
      if t<.03 then first=height(q.head)*min(1,Z[q.eyes]) end
      if not hands and height(q.hand)>4 then hands=t end
      last=height(q.head)
    end)
    show(name,'rise',first,last,hands)
    check(name..' comes out of the ground',first<tall*.2 and last>tall*.75 and hands<.5,('%.1f %.1f'):format(first,last))
  end
  do
    local look=figure('gloam_seer')
    local EYE,LID,HANDS,STONE=3,4,18,74
    -- The stones circle, and all of them stay near the body.
    local least,wide=1e9,0
    for i=0,15 do place(look,pose{time=i/4}) for n=STONE,STONE+4 do local x,y,z=at(n) local d=sqrt(x*x+y*y) least,wide=min(least,d),max(wide,d) check('a stone in the air',z>4,z) end end
    show('stones',least,wide)
    check('the stones circle around the seer',least>5 and wide<26,('%.1f %.1f'):format(least,wide))
    place(look,pose()) local calm=height(HANDS)
    place(look,play('raise',.5)) check('the seer raises its arms',height(HANDS)>calm+8 and height(HANDS+1)>calm+8,height(HANDS)-calm)
    place(look,play('cast',.52)) check('the seer casts ahead',far(HANDS)>12,far(HANDS))
  end
  do
    local look=figure('gloamling')
    local HEAD,JAW=3,4
    place(look,pose()) local head=height(HEAD)
    place(look,play('cower',.5)) show('cower',height(HEAD),head)
    check('the gloamling cowers',height(HEAD)<head*.75,height(HEAD))
    place(look,play('howl',.5)) local m=N+HEAD*12
    check('the gloamling howls to the sky',m[8]>.4,m[8])
    place(look,play('leap',.4,{hop=1})) local low=min(height(12),height(13),height(20),height(21))
    check('the gloamling leaves the ground in a leap',low>1.5,low)
  end

  -- The hound: its fire and its smoke -----------------------------------------------------------
  do
    local look=figure('cinder_hound')
    local FLAME,CRACK,EYE,SMOKE,JAW=28,40,25,50,7
    local function light(p) place(look,p) local a=0 for n=FLAME,FLAME+8 do a=max(a,Z[n]) end for n=CRACK,CRACK+4 do a=max(a,Z[n]) end return max(a,Z[EYE]) end
    check('the hound burns',light(pose())>.8)
    check('the fire of the hound goes out',light(pose{fall=1})<.05,light(pose{fall=1}))
    -- The smoke starts at the mouth and goes up.
    local up=0
    for i=0,15 do
      models.trace(look,0,pose{time=i/4},out,0)
      up=max(up,N[JAW*12+7]-N[SMOKE*12+7])
    end
    check('the smoke of the hound',up>5,up)
    local small,big=0,0
    for i=0,7 do place(look,pose{time=i/2}) small=max(small,Z[FLAME+3]) place(look,play('howl',.5,{time=i/2})) big=max(big,Z[FLAME+3]) end
    check('the fire grows in a howl',big>small*1.1,big/small)
  end

  -- The clock of a pose goes from 0 to 4 and starts again. No part may jump then. A part without a size can start at a new place.
  for _,name in ipairs{'balewing','grimbrand','rime_fiend','gloam_daemon','gloam_seer','gloamling','cinder_hound'} do
    local look,most=figure(name),0
    for _,o in ipairs{{},{anger=1},{pace=1,step=.3},{air=1,step=.3}} do
      local last={}
      for i,t in ipairs{3.9999,0} do
        o.time=t
        place(look,pose(o))
        for n=1,LAST do
          local x,y,z=at(n)
          if i==1 then last[n]={x,y,z,Z[n]} else local q=last[n] if Z[n]>.02 and q[4]>.02 then most=max(most,abs(q[1]-x),abs(q[2]-y),abs(q[3]-z)) end end
        end
      end
    end
    show(name,'clock',most)
    check('the clock of '..name..' starts again without a jump',most<.05,most)
  end

  -- No loose dots --------------------------------------------------------------------------------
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
        local top,size=1,0
        stack[0],seen[i]=i,1
        while top>0 do
          top,size=top-1,size+1
          local j=stack[top]
          -- The picture has an empty rim, so each neighbour is inside of it.
          for y=-w,w,w do for x=-1,1 do local o=j+x+y if seen[o]==0 and s.px[o*4+3]>12 then seen[o]=1 stack[top]=o top=top+1 end end end
        end
        if size<5 then groups=groups+1 end
      end end
      return groups
    end
    for _,name in ipairs{'balewing','rime_fiend','gloam_daemon','gloam_seer','gloamling','imp'} do
      local look,sum,count=figure(name),0,0
      for a=0,7 do for i,p in ipairs{pose{time=a/2},pose{time=a/2,anger=1},pose{step=a/8,pace=1},play('roar',.5)} do sum,count=sum+loose(look,a*pi/4,p),count+1 end end
      show(name,'loose dots',sum/count)
      check(name..' has no loose dots',sum/count<.25,sum/count)
    end
  end

  -- Mist and smoke -------------------------------------------------------------------------------
  do
    local Sculpt,Poses=require 'sculpt',require 'poses'
    -- Paint two spots side by side with the painter for the processor. first is the number of the spot that comes first.
    local function paint(kind,first)
      models.mist_trial={build=function(s) for i=0,1 do s.node=1+(first+i)%2 Rig[kind](s,0,0,0,1,1,0xffffff) end end,
        move=function() for i=0,1 do Rig.spot(1+i,0,12*i,0,0) Poses.puff(1+i,20,0,10,i==0 and .5 or .9) end end}
      local n=models.trace(models.look('mist_trial',{}),0,pose(),out,0)
      local s=Sculpt.new(90,60,40,30)
      Sculpt.clear(s) Sculpt.paint(s,out,0,n)
      models.mist_trial=nil
      return s
    end
    -- Compare two pictures. most is the largest difference of two pixels.
    local function differ(a,b) local most,sum=0,0 for i=0,a.w*a.h-1 do most=max(most,abs(a.px[i*4+3]-b.px[i*4+3])) sum=sum+a.px[i*4+3] end return most,sum end
    local most,sum=differ(paint('mist',0),paint('mist',1))
    check('spots of mist join in each order',most==0 and sum>1000,most..' '..sum)
    check('the first pool hides the second one',differ(paint('pool',0),paint('pool',1))>2)
    -- The mist lies low, each puff starts and ends without a picture, and the end of the clock meets its start.
    for name,n in pairs{rime_fiend=41,gloam_daemon=96,gloam_seer=82} do
      local look=figure(name)
      local count=name=='rime_fiend' and 6 or 5
      local top,step,seam=0,0,0
      local last={}
      for i=0,160 do
        place(look,pose{time=i/40})
        for j=n,n+count-1 do
          top=max(top,height(j))
          if last[j] then step=max(step,abs(Z[j]-last[j])) end
          last[j]=Z[j]
        end
        if i%160==0 then for j=n,n+count do local x,y,z=at(j) if i==0 then last[-j]={x,y,z} else local q=last[-j] seam=max(seam,abs(q[1]-x),abs(q[2]-y),abs(q[3]-z)) end end end
      end
      show(name,'mist',top,step,seam)
      check('the mist of '..name,top<6 and step<.06 and seam<.01,('%.1f %.3f %.3f'):format(top,step,seam))
    end
  end

  -- The light of the fire ------------------------------------------------------------------------
  do
    -- The pack gets a game of its own here, so the other packs draw nothing.
    local scene
    local kill
    local G={mobs={},bodies={},on=function(name,fn) if name=='scene' then scene=fn else kill=fn end end}
    require('more.daemons').game(G)
    local lamps={}
    local draw={visible=function() return true end,lamp=function(x,y,z,l) lamps[#lamps+1]={x,y,z,l[4]} end}
    local function light(look,angle,p,power)
      lamps={}
      G.mobs[1]={x=20,y=30,z=7,lift=5,look=look,figure={look=look,angle=angle,pose=p}}
      scene({lampPower=power,inside=0},draw)
      return #lamps
    end
    local look=figure('balewing')
    check('no lamps in the day',light(look,0,pose(),0)==0)
    local off=0
    for a=0,7 do for _,p in ipairs{pose(),pose{anger=1},play('heavy',.45),pose{air=1,step=.3}} do
      check('a lamp for the blade and one for the mane',light(look,a*pi/4,p,.5)==2,#lamps)
      models.trace(look,a*pi/4,p,out,0)
      for i,l in ipairs(look.m.lamps) do
        local m,q=N+l[1]*12,lamps[i]
        -- The scene draws a lamp 10 pixels above its place. The picture of a figure has two pixels for one of the game.
        local x,y=(q[1]-20-q[2]+30)*16,(q[1]-20+q[2]-30)*8-(q[3]-7-5+10)
        off=max(off,abs((m[0]*l[2]+m[1]*l[3]+m[2]*l[4]+m[3])/2-x),abs((m[4]*l[2]+m[5]*l[3]+m[6]*l[4]+m[7])/2-y))
      end
    end end
    show('lamps','largest distance to the flame',off)
    check('the lamps stand on the flames',off<1.5,off)
    light(look,0,pose(),.5) local small=lamps[1][4]
    light(look,0,play('roar',.5),.5) check('the light grows in a roar',lamps[1][4]>small*1.15,lamps[1][4]/small)
    light(models.grow(look,1.5),0,pose(),.5) check('the light of a larger body',abs(lamps[1][4]/small-1.5)<.01,lamps[1][4]/small)
    check('the light goes out',light(look,0,pose{fall=1},.5)==0,#lamps)
    check('no lamps for the ice',light(figure('rime_fiend'),0,pose(),.5)==0)
    -- The game looks for the lamps in each third frame. A blow moves the light of the blade, and a new look has lamps of its own.
    do
      light(look,0,play('heavy',.45),.5) local x,y,z=lamps[1][1],lamps[1][2],lamps[1][3]
      light(look,0,pose(),.5)
      local before,f=lamps[1][3],G.mobs[1].figure
      f.pose=play('heavy',.45)
      for _=1,4 do lamps={} scene({lampPower=.5,inside=0},draw) end
      check('the light follows the blade',abs(before-z)>5 and abs(lamps[1][1]-x)+abs(lamps[1][2]-y)<.01 and abs(lamps[1][3]-z)<.01,('%.1f %.1f'):format(before,z))
      local other=figure('gloamling')
      G.mobs[1].look,f.look,f.pose=other,other,pose()
      lamps={} scene({lampPower=.5,inside=0},draw) check('the lamps of a new look',#lamps==1,#lamps)
      G.mobs[1].look,f.look=look,look
      lamps={} scene({lampPower=.5,inside=0},draw) check('the lamps of the look before',#lamps==2,#lamps)
    end
    -- A dead daemon is a body and no creature any more. Its light goes out with its fire, and it falls out of the air with it.
    local function dying(fall,look,row)
      lamps,G.mobs[1]={},nil
      G.bodies[1]={x=20,y=30,z=7,drop=40,lift=0,look=look,figure={look=look,angle=0,pose=pose{fall=fall},fall=fall}}
      if row then kill{figure=G.bodies[1].figure,def={light=row}} end
      scene({lampPower=.5,inside=0},draw)
      return #lamps,lamps[1] and lamps[1][4] or 0,lamps[1] and lamps[1][3] or 0
    end
    local n,first=dying(.1,look)
    check('the light of a daemon that falls',n==2 and first>small*.8,n..' '..first)
    local _,late=dying(.6,look)
    check('the light becomes weaker in the fall',late<first*.8,late)
    check('no light after the fall',dying(1,look)==0,#lamps)
    -- The light of a row goes out in the same way, also for a body without flames.
    local hound,row=figure('cinder_hound'),{255,116,44,34,fire=true}
    local one,wide=dying(.1,hound,row)
    local _,weak=dying(.8,hound,row)
    check('the light of a row in the fall',one==1 and wide>30 and weak<wide*.5 and dying(1,hound,row)==0 and row[4]==34,wide..' '..weak)
    check('two lights of one body',dying(.1,look,row)==3,#lamps)
    G.bodies[1]=nil
    -- The eyes of the shadows are bright in the dark. They close at the death and in the ground.
    for name,far in pairs{gloam_daemon=28,gloamling=16} do
      local shadow=figure(name)
      check('the eyes of '..name,light(shadow,0,pose(),.5)==1 and lamps[1][4]>8 and lamps[1][4]<far,lamps[1] and lamps[1][4])
      check('no eyes after the fall of '..name,light(shadow,0,pose{fall=1},.5)==0,#lamps)
      check('no eyes in the ground of '..name,light(shadow,0,pose{act='fade',u=1,k=1,at=.5},.5)==0,#lamps)
    end
    -- The eye of the seer becomes bright while it draws the light in, and it is dark after the blow.
    local seer=figure('gloam_seer')
    check('no light in the eye at rest',light(seer,0,pose(),.5)==0,#lamps)
    check('the eye takes the light',light(seer,0,play('snuff',.3),.5)==1 and lamps[1][4]>30,#lamps)
    check('the eye is dark at the end',light(seer,0,play('snuff',.95),.5)==0,#lamps)
  end

  -- The wings of people --------------------------------------------------------------------------
  do
    -- The name stands above the head at rest, and not above the tips of the open wings. The width counts the open wings.
    for name,top in pairs{imp=30,gargoyle=42,daemon=54,harpy=36} do
      local look=models.measure(figure(name))
      check('the height of the name of '..name,look.tall<top and look.wide>look.tall*.55,('%.0f %.0f'):format(look.tall,look.wide))
    end
    local first,step,long=144,Wings.nodes(3),0
    -- The way between the tips of the two wings. A feather is longer than its joint, so long adds its length.
    local function span(look,p) place(look,p) local w=0 for j=0,step-1 do local _,a=at(first+j,long) local _,b=at(first+step+j,long) w=max(w,a-b) end return w end
    for _,name in ipairs{'daemon','imp','gargoyle','harpy'} do
      local look=figure(name)
      local feather=look.m.wing.feather
      step,long=feather and 11 or Wings.nodes(3),feather and 14 or 0
      -- The part limits checks the whole figure. A weapon can have many shapes, so this check counts the shapes of the wings only.
      local o={} for k,v in pairs(look.o) do o[k]=v end o.wings=nil
      local own=look.shapes-models.look(look.model,o).shapes
      check(name..' has wings',own>=10 and own<=50,own)
      for _,id in ipairs{'wing','takeoff','land','dive','shake'} do check(name..' knows '..id,look.acts[id]) end
      local shut,foe,glide=span(look,pose()),span(look,pose{anger=1}),span(look,pose{air=1,glide=1})
      show(name,'wings',shut,foe,glide)
      check('the closed wings of '..name,shut<foe*.62,shut)
      check('the wings of '..name..' in a glide',glide>foe,glide)
      place(look,pose{air=1,glide=1,step=0}) local a=height(first+1)
      place(look,pose{air=1,glide=1,step=.5}) check(name..' holds its wings still in a glide',abs(height(first+1)-a)<.5)
      place(look,pose{air=1,step=.25}) a=height(first+1)
      place(look,pose{air=1,step=.75}) check(name..' beats its wings',a-height(first+1)>4,a-height(first+1))
      -- The heavy blow takes the wings with it.
      place(look,play('heavy',.42)) a=height(first+1)
      place(look,play('heavy',.52)) check('the wings of '..name..' beat down with a blow',a-height(first+1)>3,a-height(first+1))
      for _,run in ipairs{0,1,2} do for i=0,11 do place(look,pose{pace=1,run=run,step=i/12}) check('the wings of '..name..' stay above the ground',lowest(look)>-.8,lowest(look)) end end
      -- A dead body lies on its open wings.
      local wide,top=span(look,pose{fall=1}),-1e9
      for j=0,2*step-1 do top=max(top,height(first+j)) end
      show(name,'dead',wide,top)
      check('the wings of a dead '..name,wide>foe*.7 and top<16,('%.1f %.1f'):format(wide,top))
    end
    -- Each kind of wings works for a person and for a great daemon.
    for _,kind in ipairs{'bat','torn','stone','feather'} do
      local person=models.look('human',{c=0x884422,wings=0x552211,wingKind=kind})
      local ok=true
      for a=0,7 do ok=ok and draw(person,a*pi/4,pose{air=1,step=a/8}) and draw(person,a*pi/4,pose{anger=1}) end
      check('wings of the kind '..kind,ok and person.shapes<=140,person.shapes)
    end
    -- A person without wings has no movement of the wings.
    check('people without wings',not figure('guard').acts.wing and #figure('guard').acts<=24)
  end
end
return T

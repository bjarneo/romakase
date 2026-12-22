-- The rules test of the gryphon: its looks, its movements, its feet on the ground, its wings, and the hero on its back.
local T={}
function T.test(kit)
  local check=kit.check
  local ffi=require 'ffi'
  local models,cast,motion,hero,Rig=require 'models',require 'cast',require 'motion',require 'hero',require 'rig'
  local abs,max,min,sqrt,atan2,pi=math.abs,math.max,math.min,math.sqrt,math.atan2,math.pi
  local N,Z=Rig.N,Rig.Z
  -- The numbers of the nodes in the pack.
  local TRUNK,RUMP,CHEST,SKULL,EYE,PAW,SEAT,WING,FORE,HAND,QUILL,FRONT,BIB,LAST=1,2,3,6,9,23,37,38,40,42,44,77,79,80
  -- A shape is a row of 15 numbers. The first 12 are its places and its sizes, and the last one holds the colour and the kind.
  local out=ffi.new('tk_shape[?]',1024)
  local raw=ffi.cast('float*',out)
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=0,fly=false,u=0,k=0,air=0,glide=0,bank=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local function figure(name) return models.look(cast[name].model,cast[name].o) end
  -- Return true for a picture with sound numbers inside the limits.
  local function draw(look,angle,p)
    -- A shape does not write all numbers of its row, so the old ones go away first.
    ffi.fill(out,look.shapes*60)
    for i=0,models.trace(look,angle,p,out,0)-1 do
      for j=i*15,i*15+11 do local v=raw[j] if v~=v or abs(v)>1e6 then return false end end
      if out[i].a<32 and (abs(raw[i*15+2])>250 or abs(raw[i*15+6])>250) then return false end
    end
    local x0,y0,x1,y1=Rig.bounds()
    return x1-x0<=1020 and y1-y0<=508
  end
  -- Place the nodes without a camera: x points forward, y to the left and z up, and the unit is one unit of the model.
  local function place(look,p)
    ffi.fill(N,48) N[0],N[5],N[10]=1,1,1
    Rig.k=1
    for i=0,191 do Z[i]=1 end
    look:move(p)
  end
  local function at(n) local m=N+n*12 return m[3],m[7],m[11] end
  local function height(n) return N[n*12+11] end
  local function far(n) return N[n*12+3] end
  -- Return the lowest point of all shapes above the ground.
  local function lowest(look)
    local low=1e9
    local function limb(n,x,y,z,r) local m=N+n*12 low=min(low,m[8]*x+m[9]*y+m[10]*z+m[11]-r) end
    for i=0,look.limbCount-1 do local q=look.limbs[i] if Z[q.n1]>0 then limb(q.n1,q.x1,q.y1,q.z1,q.r1) limb(q.n2,q.x2,q.y2,q.z2,q.r2) end end
    for i=0,look.eggCount-1 do local q=look.eggs[i] if Z[q.n]>0 then local m=N+q.n*12 limb(q.n,q.x,q.y,q.z,sqrt((m[8]*q.rx)^2+(m[9]*q.ry)^2+(m[10]*q.rz)^2)) end end
    return low
  end
  local show=arg and arg[1]=='print' and print or function() end

  -- The looks -------------------------------------------------------------------------
  local names={'gryphon','gryphon_white','gryphon_saddled','hippogriff','hippogriff_saddled','winged_tiger'}
  local acts={'flinch','roar','threat','heavy','pounce','rear','kneel','sit','sleep','takeoff','land','dive','preen','look','shake','scratch'}
  local stays={threat=true,kneel=true,sit=true,sleep=true}
  for _,name in ipairs(names) do
    local look=figure(name)
    check('shapes of '..name,look.shapes<=140,look.shapes)
    check('number of movements of '..name,#look.acts<=20,#look.acts)
    for _,id in ipairs(acts) do check(name..' knows '..id,look.acts[id]) end
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>0) end
  end

  -- A look with one colour works with each front, rear and tail.
  for _,front in ipairs{'eagle','tiger'} do for _,rear in ipairs{'lion','tiger','horse'} do for _,tail in ipairs{'tuft','hair','fan'} do
    local look=models.look('gryphon',{c=0xaa7744,front=front,rear=rear,tailEnd=tail})
    check(('a look with %s, %s and %s'):format(front,rear,tail),look.shapes<=140 and draw(look,1,pose{pace=1,step=.3}) and draw(look,1,pose{air=1}))
  end end end

  -- The movements in 8 directions, on the ground and in the air ---------------------------
  -- The rise, the blow and the way back of a movement at the progress u.
  local function play(id,u,o)
    local p=pose(o)
    p.act,p.u,p.k,p.time=id,stays[id] and 1 or u,stays[id] and u or min(1,u*8,(1-u)*6),u*4
    p.wind,p.hit,p.follow=u<.45 and min(1,u*5) or 0,u>=.45 and u<.55 and 1 or 0,u>=.55 and 1-(u-.55)/.45 or 0
    if p.air>0 then p.step=u*3%1 end
    return p
  end
  local memory=ffi.new('float[?]',(LAST+1)*12)
  -- Return the longest way between the last place and this one, for a point 6 units in front of each joint.
  local function way()
    local d=0
    for n=1,LAST do
      local m,q,s=N+n*12,memory+n*12,0
      for j=0,8,4 do s=s+(m[j+3]+6*m[j]-q[j+3]-6*q[j])^2 end
      d=max(d,sqrt(s))
    end
    return d
  end
  for _,name in ipairs(names) do
    local look=figure(name)
    for _,id in ipairs(look.acts) do for air=0,1 do
      local ok,moves=true,0
      for i=0,12 do
        local p=play(id,i/12,{air=air})
        for a=0,7 do ok=draw(look,a*pi/4,p) and ok end
        place(look,p) ffi.copy(memory,N,ffi.sizeof(memory))
        place(look,pose{air=air,step=p.step,time=p.time}) moves=max(moves,way())
      end
      local where=name..(air==1 and ' in the air: ' or ': ')..id
      check('the picture of '..where,ok)
      check('the movement of '..where,moves>4,moves)
      show(where,moves)
      -- Without a weight, a movement leaves the normal pose alone.
      place(look,pose{act=id,u=.5,air=air,time=1}) ffi.copy(memory,N,ffi.sizeof(memory))
      place(look,pose{air=air,time=1}) check('the end of '..where,way()<.001)
    end end
  end

  -- The body on the ground ---------------------------------------------------------------
  for _,name in ipairs{'gryphon','gryphon_white','hippogriff','winged_tiger'} do
    local look=figure(name)
    local low=0
    local function test(p) place(look,p) low=min(low,lowest(look)) end
    for run=0,2 do for i=0,15 do test(pose{step=i/16,pace=1,run=run}) end end
    for i=0,15 do test(pose{fall=i/15}) test(pose{time=i/4}) test(pose{wind=1-i/15,hit=i/15}) end
    -- The rules lift the body in a start and in a landing, so these two may reach lower.
    for _,id in ipairs(acts) do if id~='takeoff' and id~='land' and id~='dive' then for i=0,20 do test(play(id,i/20)) end end end
    show(name,'lowest',low)
    check(name..' stays on the ground',low>-1.5,low)
    place(look,pose()) local back,head,open=height(SEAT-36),height(SKULL),Z[EYE]
    check(name..' stands',lowest(look)>-.4 and back>13 and head>back+6 and open==1,back)
    place(look,play('kneel',1)) show(name,'kneel',height(TRUNK)-back,height(SKULL)-head)
    check(name..' kneels for a rider',height(TRUNK)<back-6 and height(SKULL)>8)
    place(look,play('sit',1)) show(name,'sit',height(CHEST)-height(RUMP))
    check(name..' sits',height(CHEST)>height(RUMP)+7)
    place(look,play('sleep',1)) show(name,'sleep',height(TRUNK)-back,height(SKULL)-head)
    check(name..' sleeps',height(TRUNK)<back-7 and height(SKULL)<head-7 and Z[EYE]==0)
    place(look,play('rear',.5)) show(name,'rear',height(CHEST)-height(RUMP),height(PAW+2),height(PAW+3))
    check(name..' stands on two legs',height(CHEST)>height(RUMP)+9 and min(height(PAW+2),height(PAW+3))>6)
    place(look,pose{fall=1}) show(name,'fall',height(TRUNK)) check(name..' falls',height(TRUNK)<7)
    place(look,play('threat',1)) show(name,'threat',min(height(HAND),height(HAND+1))-height(SKULL))
    check(name..' lifts its wings above its head for a threat',min(height(HAND),height(HAND+1))>height(SKULL)+6)
    -- A blow out of the threat is a leap with both front paws. In the air it is a blow with both claws.
    local reach=max(far(PAW+2),far(PAW+3))
    place(look,pose{act='threat',u=1,k=1,hit=1}) show(name,'leap',min(far(PAW+2),far(PAW+3))-reach,height(PAW+2))
    check(name..' leaps out of a threat',min(far(PAW+2),far(PAW+3))>reach+4 and min(height(PAW+2),height(PAW+3))>5)
    place(look,pose{act='threat',u=1,k=1,air=1,wind=1}) local wrist,claw=height(HAND),height(PAW+2)
    place(look,pose{act='threat',u=1,k=1,air=1,hit=1}) show(name,'blow in the air',wrist-height(HAND),claw-height(PAW+2))
    check(name..' strikes out of a threat in the air',wrist-height(HAND)>12 and claw>height(PAW+2)+4)
    place(look,pose{air=1,glide=1}) show(name,'legs in the air',far(RUMP)-far(PAW),far(RUMP)-far(PAW+1))
    check(name..' stretches its hind legs back in the air',far(RUMP)-max(far(PAW),far(PAW+1))>8)
    -- In the air no paw stands, so the toes hang down in each movement. Only a landing reaches for the ground.
    local least=1
    for _,id in ipairs(look.acts) do if id~='land' then
      place(look,play(id,.4,{air=1})) least=min(least,-N[PAW*12+8],-N[PAW*12+20])
      check(name..' hangs its legs in the air: '..id,-N[PAW*12+8]>.3,-N[PAW*12+8])
    end end
    place(look,play('land',.62,{air=1})) show(name,'toes',least,-N[PAW*12+8])
    check(name..' reaches for the ground',abs(N[PAW*12+8])<.1,N[PAW*12+8])
  end
  do
    -- A bird can turn its neck to its back. The feathers of the chest still hang in front of the body.
    local look=figure('gryphon')
    for _,id in ipairs(look.acts) do
      local most=0
      for i=0,12 do place(look,play(id,i/12)) local m=N+BIB*12 most=max(most,abs(atan2(-m[1],m[5]))) end
      show(id,'chest',most)
      check('the feathers of the chest in the movement '..id,most<.8,most)
    end
  end

  -- The feet do not slide. A foot that stands keeps its place on the ground while the body moves over it.
  for _,name in ipairs{'gryphon','hippogriff','winged_tiger'} do for _,v in ipairs{1,1.7,4.6,8} do
    local look=figure(name)
    local e={def={time=1.2},x=0,y=0,z=0,fx=1,fy=0,cool=0}
    local first,slide,stand,all={},0,0,0
    for i=0,300 do
      e.x=v*i/60
      local a=motion.update(e,look,i/60,192)
      if i>120 then
        place(look,a.pose)
        for l=0,3 do
          local x,_,z=at(PAW+l)
          x,z=x*look.size+e.x*motion.TILE,z-(l<2 and look.m.heel or look.m.foot)
          all=all+1
          if z<.02 then stand=stand+1 first[l]=first[l] or x slide=max(slide,abs(x-first[l])) else first[l]=nil end
        end
      end
    end
    show(name,v,'slide',slide,'stands',stand/all)
    check(('the feet of %s at speed %.1f'):format(name,v),slide<1 and stand>all*.15 and stand<all*.85,slide)
  end end

  -- The wings ---------------------------------------------------------------------------
  do
    local look=figure('gryphon')
    local function span(p) place(look,p) local _,a=at(QUILL) local _,b=at(QUILL+14) return a-b end
    show('span',span(pose()),span(pose{air=1,glide=1}),span(play('roar',.5)))
    check('wings that lie along the body',span(pose())<16)
    check('wings that open',span(pose{air=1,glide=1})>40 and span(play('roar',.5))>24)
    -- One beat of the wings. The outer part follows the arm, the wing folds on its way up, and the body moves against it.
    local arm,tip,body={0,-1e9},{0,-1e9},{0,-1e9}
    for i=0,63 do
      place(look,pose{air=1,step=i/64})
      local m=N+QUILL*12
      for q,z in pairs{[arm]=height(FORE),[tip]=m[8]*14+m[11],[body]=height(TRUNK)} do if z>q[2] then q[1],q[2]=i/64,z end end
    end
    show('beat',arm[1],tip[1],body[1])
    check('the tips lag behind the arm',tip[1]>arm[1] and tip[1]<arm[1]+.25,tip[1])
    check('the body moves against the wings',abs((body[1]-arm[1])%1-.5)<.17,body[1])
    show('fold',span(pose{air=1}),span(pose{air=1,step=.5}))
    check('a wing folds on its way up',span(pose{air=1})<span(pose{air=1,step=.5})-8)
    place(look,play('dive',.3,{air=1}))
    local m=N+QUILL*12
    show('dive',far(QUILL)+14*m[0]-far(WING),far(PAW+2)-far(CHEST),height(CHEST)-height(RUMP))
    check('a dive with the wings back and the claws forward',far(QUILL)+14*m[0]<far(WING)-5 and far(PAW+2)>far(CHEST)+3 and height(CHEST)<height(RUMP)-5)
    for bank=-1,1,2 do
      place(look,pose{air=1,glide=1,bank=bank})
      check('the lean in a turn',(height(HAND)-height(HAND+1))*bank>10,height(HAND)-height(HAND+1))
    end
  end

  -- The hero on its back -------------------------------------------------------------------
  local gear={
    robe={body={id='robe'},head={id='hat'},weapon={id='staff'}},
    plate={body={id='plate',mat='silver'},head={id='greathelm',mat='silver'},weapon={id='longsword',mat='ember'},shield={id='kite'},cloak={id='cloak'}},
    bow={body={id='leather'},head={id='hood'},weapon={id='longbow'},cloak={id='cloak'}},
  }
  local function rider(name,mount)
    local o=hero.options({style={skin=1,cut=2,hair=3,shirt=2},gear=gear[name]})
    o.mount=cast.mounts[mount]
    return models.look('human',o)
  end
  -- Return the lengths of the axes of the rider. They stay the same while the body below him turns.
  local function sizes() local t={} for j=0,2 do t[j+1]=sqrt(N[j]^2+N[j+4]^2+N[j+8]^2)/2 end return t end
  for _,mount in ipairs{'gryphon','gryphon_white','hippogriff'} do
    local o=cast.mounts[mount]
    check('the mount '..mount,o.model=='gryphon' and o.saddle and o.ridden and models.look('gryphon',o).shapes<=140,models.look('gryphon',o).shapes)
    for name in pairs(gear) do
      local look=rider(name,mount)
      local where=name..' on '..mount
      show(where,look.shapes,#look.acts)
      check('shapes of '..where,look.shapes<=340 and look.four and look.mount.m.seat[1]==SEAT,look.shapes)
      check('number of movements of '..where,#look.acts<=38,#look.acts)
      local ok,same=true,true
      local function test(p)
        for a=0,7 do ok=draw(look,a*pi/4,p) and ok end
        for _,k in ipairs(sizes()) do if abs(k-(look.m.size or 1))>.01 then same=false end end
      end
      for _,id in ipairs(look.acts) do for air=0,1 do for i=0,6 do test(play(id,i/6,{air=air})) end end end
      for bank=-1,1 do test(pose{air=1,glide=1,bank=bank}) end
      for i=0,7 do test(pose{pace=1,run=2,step=i/8}) test(pose{air=1,step=i/8}) end
      check('the pictures of '..where,ok) check('the size of '..where,same)
    end
  end
  do
    -- The folded wings lie behind the rider and below his chest.
    local mount=models.look('gryphon',cast.mounts.gryphon)
    local function wings()
      local front,top=-1e9,-1e9
      for i=0,mount.limbCount+mount.eggCount-1 do
        local limb=i<mount.limbCount
        local q=limb and mount.limbs[i] or mount.eggs[i-mount.limbCount]
        for e=1,limb and 2 or 1 do
          local n=limb and q['n'..e] or q.n
          if n>=WING and n<QUILL+28 or n==FRONT or n==FRONT+1 then
            local m=N+n*12
            local x,y,z=limb and q['x'..e] or q.x,limb and q['y'..e] or q.y,limb and q['z'..e] or q.z
            local ex=limb and q['r'..e] or sqrt((m[0]*q.rx)^2+(m[1]*q.ry)^2+(m[2]*q.rz)^2)
            local ez=limb and q['r'..e] or sqrt((m[8]*q.rx)^2+(m[9]*q.ry)^2+(m[10]*q.rz)^2)
            front,top=max(front,m[0]*x+m[1]*y+m[2]*z+m[3]+ex),max(top,m[8]*x+m[9]*y+m[10]*z+m[11]+ez)
          end
        end
      end
      return front,top
    end
    for _,o in ipairs{{},{pace=1,step=.3},{pace=1,run=1,step=.6}} do
      o.ride=true place(mount,pose(o))
      local front,top=wings()
      show('wings',front-far(SEAT),top-height(SEAT))
      check('the wings lie behind the rider',front<far(SEAT)+1.5 and top<height(SEAT)+6,front-far(SEAT))
    end
    -- The blow of a rider does not start the leap of a mount that holds the threat.
    place(mount,pose{act='threat',u=1,k=1,ride=true}) local x,_,z=at(PAW+2)
    place(mount,pose{act='threat',u=1,k=1,ride=true,hit=1}) local x2,_,z2=at(PAW+2)
    check('a mount keeps its threat while the rider strikes',abs(x-x2)+abs(z-z2)<.001,abs(x-x2)+abs(z-z2))
    -- A movement that the hero does not know moves the body below him.
    local look=rider('plate','gryphon')
    for _,id in ipairs{'scream','claw','pounce','threat','rear','takeoff','land','dive','sleep'} do check('a rider and the movement '..id,look.acts[id] and look.acts[id]>look.acts.own) end
  end
  do
    -- The field bank of a hero is his store in the town, so his lean in a turn has the name lean.
    local store={{id='bread',n=2}}
    local e={hero=true,bank=store,lean=1,air=60,x=1,y=1,fx=1,fy=0,def={time=1}}
    local look,now=rider('plate','gryphon'),0
    local function go(t) local a for _=1,t*60 do now=now+1/60 a=motion.update(e,look,now) end return a.pose end
    local p=go(1.5) check('a hero in the air leans into a turn',p.air==1 and p.bank==1 and e.bank==store,p.bank)
    e.lean=-1 p=go(1.5) check('a hero leans to the other side',p.bank==-1,p.bank)
    e.lean=nil p=go(1.5) check('a hero flies straight',p.bank==0,p.bank)
    -- The lean and the progress of a movement change in small and equal steps.
    e.lean=1
    local last,most=0,0
    for _=1,60 do now=now+1/60 local a=motion.update(e,look,now) most=max(most,abs(a.pose.bank-last)) last=a.pose.bank end
    show('lean',most) check('small steps of a lean',most<.14 and last==1,most)
    e.poseId,e.poseT,e.pose='dive',.9,.9
    local least,longest,old=1,0,0
    for i=1,50 do now=now+1/60 e.pose=e.pose-1/60 local u=motion.update(e,look,now).pose.u if i>4 then least,longest=min(least,u-old),max(longest,u-old) end old=u end
    show('progress',least,longest) check('equal steps of a movement of the hero',longest-least<1e-4 and least>0,longest-least)
    e.pose,e.lean=0,nil go(1)
    e.air=nil p=go(1) check('a hero is back on the ground',p.air==0 and p.bank==0)
    local m={bank=-1,glide=1,air=60,x=1,y=1,fx=1,fy=0,def={time=1}}
    local before,step=nil,0
    for i=0,90 do p=motion.update(m,figure('gryphon'),i/60).pose if before then step=max(step,abs(p.bank-before)) end before=p.bank end
    show('lean of a creature',step) check('small steps of the lean of a creature',step<.14,step)
    check('a creature in the air leans into a turn',p.bank==-1 and p.glide==1,p.bank)
  end
end
return T

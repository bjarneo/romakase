-- Creatures that crawl, jump and fly.
return function(kit)
  local G,X,check,ffi,rest=kit.G,kit.X,kit.check,kit.ffi,kit.rest
  local models,motion=require 'models',require 'motion'
  local Rig=models.kit.Rig
  local names={'spider','widow','scorpion','snake','sand_snake','sea_serpent','slime','slime_small','ember_slime','bat','hawk','hen','wisp'}
  local every={}
  for _,name in ipairs(names) do every[#every+1]={name,G.look(name)} end
  -- Later creatures use options that no look has today.
  for _,t in ipairs{
    {'crone','spider',{c=0x4a4450,sign='skull',hair=0x8a8090,fur=0x9a90a0,spikes=0x9a90a0,brood=0x8a5a6a,long=1.15,k=2.2}},
    {'beetle','spider',{claws=true,shell=0x4a7a3a,c=0x3a5a30,k=.9}},{'queen','spider',{sting=true,c=0x5a2a30,brood=0xc8a088,k=1.8}},
    {'rattler','serpent',{c=0x9a8a5a,band=0x5a4a3a,rattle=0xe8dcc0}},{'gull','bird',{c=0xf4f6fa,arm=6,hand=9.6,neck=2,k=.8}},
    {'owl','bird',{c=0x9a7a58,hook=true,crest=0x7a5c40,ruff=0xe8dcc8,fly=14}}
  } do every[#every+1]={t[1],models.look(t[2],t[3])} end
  local a,b=ffi.new('tk_shape[?]',512),ffi.new('tk_shape[?]',512)
  local function trace(look,angle,p,out) ffi.fill(out,ffi.sizeof(out)) return models.trace(look,angle,p,out,0) end
  local function pose(q) local p=rest() p.step,p.time,p.u,p.k,p.air,p.glide,p.bank,p.turn=.3,.4,0,0,0,0,0,0 for k,v in pairs(q or {}) do p[k]=v end return p end
  -- The largest difference between two pictures, in pixels.
  local function apart(n,m)
    if n~=m then return 1e9 end
    local x,y,size,most=ffi.cast('float*',a),ffi.cast('float*',b),ffi.sizeof('tk_shape')/4,0
    for i=0,n-1 do for j=i*size,i*size+11 do most=math.max(most,math.abs(x[j]-y[j])) end end
    return most
  end
  -- A picture has 1024 by 512 pixels, and its depth has a limit too.
  local function fits(look,n)
    local x0,y0,x1,y1=Rig.bounds()
    local deep=0
    for i=0,n-1 do if a[i].a<32 then deep=math.max(deep,math.abs(a[i].az),math.abs(a[i].bz)) end end
    return n>0 and n<=look.shapes and x1-x0<=1020 and y1-y0<=508 and deep<=250
  end
  local moments={{.2,1,0,0},{.45,0,1,0},{.7,0,0,1},{.5,0,0,0},{1,0,0,0}}
  for _,q in ipairs(every) do
    local name,look=q[1],q[2]
    local plan=models[look.model]
    check('movements of '..name,#plan.acts>=5 and #plan.acts<=20 and look.acts.flinch and look.acts.heavy and look.acts.roar)
    for _,row in ipairs(look.idle) do check('small movement of '..name,look.acts[row[1]] and row[2]>1 and row[2]<4) end
    for _,act in ipairs(plan.acts) do
      local moved=0
      for i=0,7 do
        local angle=i*math.pi/4
        for _,t in ipairs(moments) do
          local n=trace(look,angle,pose{act=act,u=t[1],k=1,wind=t[2],hit=t[3],follow=t[4]},a)
          check(('%s of %s fits a picture'):format(act,name),fits(look,n))
          moved=math.max(moved,apart(n,trace(look,angle,pose(),b)))
        end
        -- A movement starts and ends in the normal pose, also when another one breaks it off. Only the bubbles of a slime rise on.
        for _,u in ipairs{0,.4,1} do if u~=.4 or act~='bubble' then
          check(('%s of %s starts and ends in the normal pose'):format(act,name),apart(trace(look,angle,pose{act=act,u=u},a),trace(look,angle,pose(),b))<.01)
        end end
      end
      check(('%s of %s shows'):format(act,name),moved>1.5)
    end
  end
  -- A creature in groups has at most 90 shapes, a strong one 140 and a boss spider 160.
  local most={spider=70,widow=140,sea_serpent=140,queen=140,crone=160}
  for _,q in ipairs(every) do check('shapes of '..q[1],q[2].shapes<=(most[q[1]] or 90),q[2].shapes) end

  -- The place of a node on the axes of the ground, in pixels: to the front and to the left hand of a figure with the angle 0.
  local CE,SE=math.cos(math.rad(30)),math.sin(math.rad(30))
  local function place(n) local m=Rig.N+n*12 return (SE*m[7]+CE*m[11])/2,m[3]/2,(SE*m[11]-CE*m[7])/2 end
  local function creature(name,look) return {x=300,y=300,z=0,fx=1,fy=0,look=look or G.look(name),def=X.creatures[name] or {time=1}} end
  -- A foot that touches the ground stays on its point. Return the longest way of a foot and the number of pictures with a foot down.
  local from,stood,slid={},0,0
  local function stand(n,x,y,down)
    if not down then from[n]=nil
    elseif not from[n] then from[n]={x,y}
    else stood,slid=stood+1,math.max(slid,math.abs(x-from[n][1]),math.abs(y-from[n][2])) end
  end
  -- The first node of the feet, the number of feet and the height at which a foot stands.
  for _,f in ipairs{{40,8,.1,'spider'},{40,8,.1,'widow'},{40,8,.1,'scorpion'},{30,2,.35,'hen'}} do for _,fps in ipairs{30,60} do
    local name=f[4]
    for _,speed in ipairs{1.1,X.creatures[name].speed} do
      local e=creature(name)
      from,stood,slid={},0,0
      for i=1,fps*3 do
        e.x=e.x+speed/fps
        local s=motion.update(e,e.look,i/fps,48)
        if i>fps then
          models.trace(e.look,0,s.pose,a,0)
          for n=0,f[2]-1 do local x,y,z=place(f[1]+n) stand(n,x+(e.x-300)*motion.TILE,y,z<f[3]*e.look.size+.02) end
        end
      end
      check(('the feet of %s do not slide'):format(name),stood>fps and slid<.8,slid)
    end
    -- A body with many legs steps around while it turns.
    if f[2]==8 then for side=-1,1,2 do
      local e=creature(name)
      local steps,turn,last=0,0,0
      from,stood,slid={},0,0
      for i=1,fps*2 do
        local g=i/fps*1.6*side
        e.fx,e.fy=math.cos(g),math.sin(g)
        local s=motion.update(e,e.look,i/fps,48)
        if math.abs(s.step-last)>.5 then steps=steps+1 end last=s.step
        if i>fps/2 then
          turn=turn+s.pose.turn*side/fps/1.5
          models.trace(e.look,0,s.pose,a,0)
          local c,q=math.cos(s.heading),math.sin(s.heading)
          for n=0,7 do local x,y,z=place(f[1]+n) stand(n,x*c+y*q,y*c-x*q,z<.12*e.look.size) end
        end
      end
      check(('%s steps around'):format(name),steps>=3 and turn>.95 and stood>fps*3 and slid<.8,slid)
    end end
  end end
  -- The body of a snake lies in the track of its head, and its tail turns later.
  for _,name in ipairs{'snake','sand_snake'} do
    local e=creature(name)
    local track,off,met={},0,0
    for i=1,240 do
      e.x=e.x+2/60
      local s=motion.update(e,e.look,i/60,48)
      if i>60 then
        models.trace(e.look,0,s.pose,a,0)
        for n=8,22 do
          local x,y=place(n)
          local at=math.floor((x+(e.x-300)*motion.TILE)*2+.5)
          if track[at] then met,off=met+1,math.max(off,math.abs(y-track[at])) else track[at]=y end
        end
      end
    end
    check(('%s follows its head'):format(name),met>1000 and off<.9,off)
    e.fx,e.fy=0,1 for i=241,250 do motion.update(e,e.look,i/60,48) end check(('the tail of %s turns later'):format(name),e.figure.pose.turn>.2)
    for i=251,600 do motion.update(e,e.look,i/60,48) end check(('%s lies straight again'):format(name),e.figure.pose.turn==0)
  end
  -- Wings always beat. A hawk also soars, and it comes down to the ground when it perches.
  for _,want in ipairs{{40,0,'bat'},{8,1,'hawk'}} do
    local name=want[3]
    local e=creature(name)
    local beats,glide,last,jump,clock=0,0,0,0
    local function go(from,to,v)
      for i=from,to do
        e.x=e.x+v/60
        local s=motion.update(e,e.look,i/60,48)
        if s.step<last-.5 then beats=beats+1 end
        last,glide=s.step,math.max(glide,s.pose.glide)
        if e.hold then jump=math.max(jump,math.abs(s.pose.time-(clock or s.pose.time))) clock=s.pose.act and s.pose.time end
      end
    end
    go(1,60,0) check(name..' beats its wings at rest',beats>0) go(61,660,3) check(name..' flies',beats>want[1] and glide==want[2])
    e.hold='perch' go(661,720,0) local still=e.figure.step go(721,750,0) check(name..' folds its wings',e.figure.step==still and e.figure.pose.act=='perch')
    check(name..' comes to rest without a jump',jump<=.125,jump)
    models.trace(e.look,0,e.figure.pose,a,0)
    if name=='hawk' then check('the hawk stands on the ground',math.abs(X.creatures.hawk.fly+select(3,place(30)))<.6) end
    e.hold=nil beats=0 go(751,840,0) check(name..' takes off again',beats>0 and not e.figure.pose.act)
  end
  -- Two moments with the same key show the same picture, so they have the same pose. Each creature also moves a little at rest.
  local fields={'step','pace','run','wind','hit','follow','time','fall','low','act','u','k','air','glide','bank','turn'}
  local seed
  local function dice() seed=(seed*16807)%2147483647 return seed/2147483647 end
  local met,text=0,{}
  for i,q in ipairs(every) do
    local name,look=q[1],q[2]
    local e=creature(name,look)
    local seen,v,g,spin,now,small={},0,0,0,0,false
    seed=i*7919
    for _=1,1200 do now=now+1/60 small=small or motion.update(e,look,now,48).pose.act end check(name..' moves at rest',small)
    local function go(n)
      for _=1,n do
        now,g=now+1/60,g+spin/60
        e.fx,e.fy=math.cos(g),math.sin(g) e.x,e.y=e.x+e.fx*v/60,e.y+e.fy*v/60
        e.pose=math.max(0,(e.pose or 0)-1/60) if e.wind then e.wind=e.wind>1/60 and e.wind-1/60 or nil end
        local s=motion.update(e,look,now,48)
        local key=s.key check('the key of a picture is exact',key%1==0 and key<2^53)
        -- A key below 0 belongs to a picture that shows only once.
        if key>0 then
          text[1]=s.angle for j,f in ipairs(fields) do text[j+1]=tostring(s.pose[f]) end
          local t=table.concat(text,' ')
          if seen[key] then met=met+1 check('one key shows one pose of '..name,seen[key]==t,t) end seen[key]=t
        end
      end
    end
    -- Each movement as a pose that stays, without a blow and with one, on the ground and in the air. One pose stays until the slow
    -- clock is round.
    for _,air in ipairs{0,40} do for _,act in ipairs(look.acts) do
      local long=act=='roar'
      e.hold,e.air=act,air>0 and air or nil go(long and 660 or 90) e.hold=nil go(30)
      for n=1,long and 6 or 2 do G.act(e,act,1,n%2==0 and .6 or nil) go(80) end
    end end
    -- Then a mixture of everything.
    for _=1,40 do
      v,spin=dice()<.4 and 0 or dice()*5,dice()<.5 and 0 or dice()*6-3
      if dice()<.5 then G.act(e,look.acts[1+math.floor(dice()*#look.acts)],.4+dice(),dice()<.5 and .3 or nil) end
      e.hold=dice()<.2 and look.acts[1+math.floor(dice()*#look.acts)] or nil
      if dice()<.2 then e.wind=e.def.time*motion.wind end
      e.air=dice()<.2 and 40 or nil e.glide,e.bank=dice()<.5 and 1 or 0,math.floor(dice()*3)-1
      go(40)
    end
  end
  check('the same picture comes again',met>1000)

  -- No part of a body jumps. The largest way of a node between two pictures, in pixels. A node without a size is out of sight,
  -- and the foam of a snake that swims has no fixed place.
  local before,now={},{}
  local function nodes(look,p,t)
    models.trace(look,.6,p,a,0)
    for i=0,191 do
      local m,z=Rig.N+i*12,Rig.Z[i]
      t[i*3+1],t[i*3+2],t[i*3+3]=m[3]/2,m[7]/2,look.o.swim and i>34 and i<43 and 0 or z
    end
  end
  local function way(s,t)
    local most,at=0,0
    for i=1,576,3 do if s[i+2]>.2 and t[i+2]>.2 then
      local d=math.max(math.abs(s[i]-t[i]),math.abs(s[i+1]-t[i+1]))
      if d>most then most,at=d,(i-1)/3 end
    end end
    return most,at
  end
  for _,q in ipairs(every) do
    local name,look=q[1],q[2]
    local size=look.size
    -- The step and the slow clock start again at 0. A wing beat, a hop and a flame have no seam there.
    for _,pace in ipairs{0,.5,1} do for _,f in ipairs{{'step',1},{'time',4}} do
      nodes(look,pose{pace=pace,[f[1]]=f[2]-1e-5},before) nodes(look,pose{pace=pace,[f[1]]=0},now)
      check(('the %s of %s has no seam'):format(f[1],name),way(before,now)<.1,way(before,now))
    end end
    for _,act in ipairs(look.acts) do
      -- A movement can start while a bite is on its way back, and the rules can stop it at any time. The bubbles of a slime rise on.
      for _,w in ipairs(act=='bubble' and {} or {{1,0,0},{.4,.6,0},{0,.3,.7},{0,0,.4}}) do
        local n=trace(look,1,pose{act=act,u=.3,wind=w[1],hit=w[2],follow=w[3]},a)
        check(('%s of %s takes the blow over without a jump'):format(act,name),apart(n,trace(look,1,pose{wind=w[1],hit=w[2],follow=w[3]},b))<.01)
      end
      -- A creature dies in a pose that stays. At its end, it lies like each other one.
      local worst,most=0,0
      for i=0,120 do
        local t=i/240
        nodes(look,pose{act=act,u=1,k=math.max(0,1-8*t),fall=t<.38 and (t/.38)^1.8 or 1},now)
        if i>0 then most=way(before,now) worst=math.max(worst,most) end
        before,now=now,before
      end
      check(('%s dies in %s without a jump'):format(name,act),worst<(act=='dive' and 4 or 2.2)*size,worst)
    end
    -- The neck of a snake comes down and the wings of a flier beat on when it starts to move.
    if look.bend or look.floats then
      local e,worst=creature(name,look),0
      for i=1,480 do
        if i>240 then e.x=e.x+3/240 end
        local s=motion.update(e,look,i/240,48)
        s.pose.step,s.pose.pace=s.step,s.pace
        nodes(look,s.pose,now) if i>1 then worst=math.max(worst,(way(before,now))) end
        before,now=now,before
      end
      check(name..' starts without a jump',worst<2.2*size,worst)
    end
  end
  -- A body that lands goes down in one movement. It does not press itself down in the air and rise again on the ground.
  for name,node in pairs{slime=2,spider=1,scorpion=1} do
    local look,rise,last=G.look(name),0,99
    for i=0,24 do
      trace(look,0,pose{act='leap',u=.5,k=1,wind=1-i/24,hit=i/24},a)
      local z=select(3,place(node)) rise,last=math.max(rise,z-last),z
    end
    check(name..' lands in one movement',rise<.01,rise)
  end
  -- In the middle of a dive, a snake is out of sight. Its head becomes small in the hole and large again on the way out.
  -- A sea serpent also dips its head into the water on the way back to its place.
  for _,name in ipairs{'snake','sand_snake','sea_serpent'} do for _,pace in ipairs{0,1} do
    local look,turns,most,last=G.look(name),0,0,1
    for i=0,480 do
      local u=i/480
      local p=pose{act='dive',u=math.min(u,.9999),k=1,pace=pace}
      trace(look,0,p,a)
      local size=Rig.Z[1]
      if (size>0)~=(last>0) then turns=turns+1 end most,last=math.max(most,math.abs(size-last)),size
      local seen=size for n=8,32 do seen=seen+Rig.Z[n] end
      -- Its shadow goes with it. A dark shape below the water stays.
      check(name..' is below the ground',u<.43 or u>.57 or seen==0 and p.under==(look.o.swim and 0 or 1),seen)
    end
    check(('the head of %s goes in and comes out'):format(name),(turns==2 or look.o.swim) and last==1 and most<.6,turns..' '..most)
  end end
  -- A creature in the ground can change its body, and a rider can leave a mount that dives. The next body has its full shadow.
  do
    local p=pose{act='dive',u=1,k=1}
    trace(G.look'snake',0,p,a) check('a snake in the ground has no shadow',p.under==1,p.under)
    p.act=nil trace(G.look'wolf',0,p,a) check('the shadow comes back with another body',p.under==0,p.under)
  end
  -- A flier beats its wings in each pose but perch. The clock of a pose runs on until the pose is gone, also when the creature moves.
  for _,q in ipairs{{'wisp','raise'},{'bat','screech'},{'snake','spit'}} do for _,v in ipairs{0,3} do
    local e,jump,last=creature(q[1]),0,nil
    for i=1,240 do
      e.hold=i<120 and q[2] or nil if i>=90 then e.x=e.x+v/60 end
      local step=e.figure and e.figure.step
      local s=motion.update(e,e.look,i/60,48)
      if s.pose.act then
        check(q[1]..' beats on',s.step~=step or q[1]=='snake')
        -- The clock starts again at 0 after 4 cycles.
        local d=last and math.abs(s.pose.time-last) or 0 jump=math.max(jump,math.min(d,4-d))
      end
      last=s.pose.act and s.pose.time
    end
    check(('the clock of %s runs to the end of %s'):format(q[1],q[2]),jump>0 and jump<=.125,jump)
  end end
  do
    -- The clock also runs on when a creature starts a movement on its way.
    local e,jump,last=creature('slime'),0,nil
    for i=1,180 do
      if i==60 then G.act(e,'roar',1) end
      e.x,e.pose=e.x+2/60,math.max(0,(e.pose or 0)-1/60)
      local t=motion.update(e,e.look,i/60,48).pose.time
      local d=last and math.abs(t-last) or 0 jump,last=math.max(jump,math.min(d,4-d)),t
    end
    check('the clock of a slime runs on in a movement',jump>0 and jump<=.125,jump)
  end
  -- Each body can carry a rider in each movement. The rider keeps his spell while the mount turns.
  for _,q in ipairs(every) do
    local name,plan=q[1],q[2].model
    local mount={model=plan} for k,v in pairs(q[2].o) do mount[k]=v end
    local pair=models.look('human',{coat=0x5a3a2a,skin=0xc89a70,mount=mount})
    local out=ffi.new('tk_shape[?]',pair.shapes+4)
    local seat=pair.mount.m.seat
    check('a seat on '..name,seat and #seat==4)
    for i=pair.acts.own+1,#pair.acts do
      local n=models.trace(pair,1,pose{act=pair.acts[i],u=.4,k=1},out,0)
      local x0,y0,x1,y1=Rig.bounds()
      check(('%s carries a rider in %s'):format(name,pair.acts[i]),n>pair.count/2 and x1-x0<=1020 and y1-y0<=508)
    end
    if pair.turn or pair.bend or pair.floats then
      local e=creature(name,pair)
      for i=1,60 do
        e.casting={t=1-i/60,total=1} e.fx,e.fy=math.cos(i/20),math.sin(i/20)
        motion.update(e,pair,i/60,48)
      end
      check('a rider on '..name..' casts his spell',e.figure.pose.cast>.9 and e.figure.pose.turn~=0 and e.figure.pose.turn*3%1==0)
    end
  end
end

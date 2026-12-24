-- The rules test of the spider people, the snake people, the Deep Eye and the four spirits: the pictures of each movement, the way of
-- each part between two pictures, the feet on the ground, and what a player must see in the important poses.
local T={}
-- The most shapes of each look. The part of the rules test that checks the speed calls T.limits.
local names={'silk_drone','silk_blade','silk_matron','coil_spear','coil_seer','coil_mother','deep_eye','earth_spirit','ice_spirit','ember_spirit','storm_spirit'}
local most={silk_matron=150,coil_mother=150,deep_eye=90}
for _,name in ipairs(names) do most[name]=most[name] or 100 end
function T.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end

function T.test(kit)
  local G,X,check=kit.G,kit.X,kit.check
  local ffi=require 'ffi'
  local models,cast,motion,Rig=require 'models',require 'cast',require 'motion',require 'rig'
  local abs,max,min,floor,sqrt,pi,atan2=math.abs,math.max,math.min,math.floor,math.sqrt,math.pi,math.atan2
  local N,Z=Rig.N,Rig.Z
  local FAR=80                 -- The longest way of a part between two pictures, in pixels at double size. A blow is faster.
  local out,old=ffi.new('tk_shape[?]',1024),ffi.new('tk_shape[?]',1024)
  local fields={'ax','ay','az','aw','bx','by','bz','bw','cx','cy','cz','cw'}
  local numbers,FLOATS=ffi.cast('float*',out),ffi.sizeof('tk_shape')/4
  local looks={}
  for _,name in ipairs(names) do looks[name]=models.look(cast[name].model,cast[name].o) end
  -- Run "luajit scripts/test-thornkeep.lua twofolk" with this function as print to see the numbers.
  local show=os.getenv('SHOW') and print or function() end

  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=0,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0,blows=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  -- A pose in the middle of a movement. The blow of the rules lies at its half.
  local function during(id,u,o)
    local p=pose{act=id,u=u,k=1,at=.5}
    p.wind,p.hit,p.follow=motion.blow(u*1.4,.7,.55,.13,.4)
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(look,angle,p,to) ffi.fill(to,ffi.sizeof(to)) return models.trace(look,angle,p,to,0) end
  local function gap(a,b,n) local d=0 for i=0,n-1 do for _,k in ipairs(fields) do d=max(d,abs(a[i][k]-b[i][k])) end end return d end
  -- The numbers that hold a place in the picture, for each kind of shape: a limb, an egg, a face, a dot and a streak.
  local places={[0]={'ax','ay','bx','by'},{'ax','ay'},{'ax','ay','az','aw','bx','by'},{'ax','ay'},{'ax','ay','az','aw','bx','by'}}
  local function shift(a,b,n) local d=0 for i=0,n-1 do for _,k in ipairs(places[floor(a[i].a/32)]) do d=max(d,abs(a[i][k]-b[i][k])) end end return d end
  -- Return true when the picture and its depth stay inside the limits, and all numbers are numbers.
  local function fits(look,p,angle)
    local n=draw(look,angle,p,out)
    local x0,y0,x1,y1=Rig.bounds()
    if n>0 and not (x1-x0<=1004 and y1-y0<=492) then return false,'picture '..(x1-x0)..' by '..(y1-y0) end
    for j=0,n-1 do
      local q=out[j]
      -- The comparison is also false for a number that is not a number.
      for k=j*FLOATS,j*FLOATS+11 do if not (abs(numbers[k])<=1e6) then return false,'number '..fields[k%FLOATS+1] end end
      local kind=floor(q.a/32)
      local d=kind==0 and max(abs(q.az)+q.aw,abs(q.bz)+q.bw) or kind==1 and abs(q.az)+sqrt(q.cy) or kind==3 and abs(q.bx) or kind==2 and max(abs(q.bz),abs(q.bw),abs(q.cy)) or 0
      if d>250 then return false,'depth '..d end
    end
    return true
  end
  -- Place the nodes without a camera: x points forward, y to the left and z up, and the unit is one unit of the model.
  local function place(look,p)
    ffi.fill(N,48) N[0],N[5],N[10]=1,1,1
    Rig.k=1
    for i=0,191 do Z[i]=1 end
    look:move(p)
  end
  local function at(n,x,y,z)
    local m=N+n*12
    x,y,z=x or 0,y or 0,z or 0
    return m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]
  end
  local function height(n) return N[n*12+11] end
  local function front(n) return N[n*12+3] end
  local function size(n,axis) local m=N+n*12 return sqrt(m[axis]^2+m[axis+4]^2+m[axis+8]^2) end
  -- Return the lowest point of all shapes that show, as a height above the ground.
  local function lowest(look)
    local low=1e9
    local function limb(n,x,y,z,r) local _,_,h=at(n,x,y,z) low=min(low,h-r*Z[n]) end
    for i=0,look.limbCount-1 do local q=look.limbs[i] if Z[q.n1]>0 then limb(q.n1,q.x1,q.y1,q.z1,q.r1) limb(q.n2,q.x2,q.y2,q.z2,q.r2) end end
    for i=0,look.eggCount-1 do local q=look.eggs[i] if Z[q.n]>0 then local m=N+q.n*12 limb(q.n,q.x,q.y,q.z,sqrt((m[8]*q.rx)^2+(m[9]*q.ry)^2+(m[10]*q.rz)^2)) end end
    return low
  end

  -- The looks ------------------------------------------------------------------------
  local needs={
    silkfolk={'heavy','sweep','leap','web','cast','raise','roar','flinch','carry','kneel','salute','spin'},
    coilfolk={'heavy','sweep','lash','cast','raise','spit','roar','flinch','coil','kneel','salute','heal'},
    deepeye={'gaze','blink','roar','flinch','heavy','sleep','call'},
    earthspirit={'roar','flinch','heavy','stomp','throw','sweep','kneel','wake','raise','bloom'},
    icespirit={'roar','flinch','heavy','sweep','raise','cast'},stormspirit={'roar','flinch','heavy','sweep','raise','cast'},
    emberspirit={'roar','flinch','heavy','sweep','leap','spit','smoulder','wake'}}
  -- A pose that stays has its full progress while its weight grows.
  local stays={carry=true,kneel=true,coil=true,sleep=true,smoulder=true}
  for _,name in ipairs(names) do
    local look=looks[name]
    check('shapes of '..name,look.shapes>30 and look.shapes-(look.m.face or 0)<=most[name],look.shapes)
    check('number of movements of '..name,#look.acts<=20,#look.acts)
    for _,id in ipairs(needs[look.model]) do check(name..' knows '..id,look.acts[id]) end
    check('small movements of '..name,look.idle and #look.idle>=2)
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>0) end
    check('a fall of its own of '..name,look.falls and look.falls>1)

    -- Each movement stays inside the picture, leaves no trace after its end, and shows.
    for _,id in ipairs(look.acts) do
      local good,why=true
      for i=0,14 do
        local p=during(id,i/14,{time=i*.37%4,blows=i,anger=i%2})
        if stays[id] then p.u,p.k=1,i/14 end
        for a=0,7 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
      end
      check('the pictures of '..name..' in '..id,good,why)
      local n=draw(look,1,pose{act=id,u=.5,time=.5},out)
      draw(look,1,pose{time=.5},old)
      check('the end of '..name..' in '..id,gap(out,old,n)<.01,gap(out,old,n))
      local moves=0
      for i=1,9 do
        n=draw(look,0,during(id,stays[id] and 1 or i/10),out)
        draw(look,0,pose(),old)
        moves=max(moves,gap(out,old,n))
      end
      check(name..' moves in '..id,moves>6,moves)
    end
    local good,why=true
    for i=0,24 do
      local v=i/24
      for _,p in ipairs{pose{fall=v,time=v*4},pose{step=v,pace=1.15,time=v*4},pose{step=v,pace=1.15,run=1,anger=1},pose{step=v,pace=1,turn=1},pose{step=v,pace=1,turn=-1},pose{time=v*4},pose{time=v*4,anger=1},
        pose{wind=v,blows=i},pose{hit=v,follow=1-v,blows=i},pose{follow=v,blows=i,anger=1}} do
        for a=0,7 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
      end
    end
    check('the walk, the blows and the fall of '..name,good,why)
    -- No part goes far into the ground.
    local low,where=9
    local function dig(text,p) place(look,p) local l=lowest(look) if l<low then low,where=l,text end end
    for i=0,12 do
      dig('rest',pose{time=i/3}) dig('walk',pose{step=i/12,pace=1}) dig('run',pose{step=i/12,pace=1,run=1}) dig('fall',pose{fall=i/12}) dig('blow',pose{hit=i/12,follow=1-i/12,blows=i})
      for _,id in ipairs(look.acts) do dig(id,during(id,stays[id] and 1 or i/12,stays[id] and {k=i/12} or nil)) end
    end
    show(('%-13s %3d shapes, lowest %.1f in %s'):format(name,look.shapes,low,where))
    check('the ground below '..name,low>-5.5,('%.1f in %s'):format(low,where))
    -- A movement can go on from the pose that it follows.
    for id,from in pairs(look.joins or {}) do
      local n=draw(look,1,pose{act=from,u=1,k=1},old)
      draw(look,1,pose{act=id,u=0,k=1,joined=true},out)
      check(name..' goes on from '..from,shift(out,old,n)<4,shift(out,old,n))
    end
  end
  check('the light of a spell has a place',models.mouth(looks.deep_eye,0,pose()) and models.mouth(looks.coil_seer,0,pose()) and models.mouth(looks.ember_spirit,0,pose()))
  do
    -- A bolt from the eye starts in front of the body, and it turns with the figure.
    local x,y,z=models.mouth(looks.deep_eye,0,pose()) local u,v=models.mouth(looks.deep_eye,pi,pose())
    check('the place of a bolt',x*x+y*y>.02 and x*u+y*v<0 and z>10,x)
  end

  -- The way of the parts -----------------------------------------------------------------
  -- Write the places of the ends of all shapes: right and down in pixels at double size, and the size of the node.
  local function points(look,to)
    local n=0
    local function put(i,x,y,z,on) local m=N+i*12 to[n],to[n+1],to[n+2]=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],on n=n+3 end
    for i=0,look.limbCount-1 do local p=look.limbs[i] local on=Z[p.n1] put(p.n1,p.x1,p.y1,p.z1,on) put(p.n2,p.x2,p.y2,p.z2,p.n2==p.n1 and on or on*Z[p.n2]) end
    for i=0,look.eggCount-1 do local p=look.eggs[i] put(p.n,p.x,p.y,p.z,Z[p.n]) end
    for i=0,look.faceCount-1 do local p=look.faces[i] local on=Z[p.n1] put(p.n1,p.x1,p.y1,p.z1,on) put(p.n2,p.x2,p.y2,p.z2,on) put(p.n3,p.x3,p.y3,p.z3,on) end
    return n
  end
  -- Two pairs of equal stones circle around the Deep Eye, and in one beat each stone goes to the place of its equal one. For each
  -- point of a stone, list the same points of the equal stones.
  local function twins(name)
    local look,t=looks[name],{}
    if name~='deep_eye' then return t end
    local STONE,STONES=40,4
    for i=0,look.eggCount-1 do
      local n=look.eggs[i].n-STONE
      if n>=0 and n<STONES then
        local list={}
        for j=0,look.eggCount-1 do local m=look.eggs[j].n-STONE if m>=0 and m<STONES and (m-n)%2==0 then list[#list+1]=look.limbCount*2+j end end
        t[look.limbCount*2+i]=list
      end
    end
    return t
  end
  local a,b=ffi.new('float[?]',4096),ffi.new('float[?]',4096)
  -- Play a creature at 60 steps in one second. Return the longest way of a part between two pictures, and the longest one in a blow.
  local function film(name,seconds,each)
    local look=looks[name]
    local same=twins(name)
    local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
    local now,calm,blow,frame=0,0,0
    for f=0,floor(seconds*60) do
      now=now+1/60
      e.pose=max(0,(e.pose or 0)-1/60)
      if e.wind then e.wind=e.wind-1/60 if e.wind<=0 then e.wind=nil end end
      if e.body then e.age=(e.age or 0)+1/60 end
      each(e,f)
      local q=motion.update(e,look,now,64)
      models.trace(look,q.angle,q.pose,out,0)
      local n=points(look,b)
      if f>20 then
        local far=0
        for i=0,n-3,3 do if a[i+2]>.35 and b[i+2]>.35 then
          local d=sqrt((a[i]-b[i])^2+(a[i+1]-b[i+1])^2)
          if d>8 and same[i/3] then for _,j in ipairs(same[i/3]) do d=min(d,sqrt((a[j*3]-b[i])^2+(a[j*3+1]-b[i+1])^2)) end end
          far=max(far,d)
        end end
        if q.hit>0 then blow=max(blow,far) elseif far>calm then calm,frame=far,f end
      end
      a,b=b,a
    end
    return calm,blow,frame
  end
  local times={flinch=.45,roar=1.4,heavy=1.5,sweep=1.3,leap=1.2,web=1.3,cast=1.4,raise=1.6,salute=1.6,spin=3,look=2.6,tap=2,taste=2.4,lash=1.3,spit=1.3,heal=2.2,gaze=1.8,blink=.55,call=2,wake=1.8,shake=1.2,
    stomp=1.3,throw=1.4,bloom=3,knock=2}
  for _,name in ipairs(names) do
    local look=looks[name]
    local worst,label,swift=0,'-',0
    local function test(text,seconds,each)
      local calm,blow,frame=film(name,seconds,each)
      if calm>worst then worst,label=calm,text end
      swift=max(swift,blow)
      check(('the way of the parts of %s in %s'):format(name,text),calm<FAR,('%.0f in frame %d'):format(calm,frame or 0))
    end
    local function go(speed) return function(e) e.x,e.y=e.x+speed/60*e.fx,e.y+speed/60*e.fy end end
    test('rest',13,function() end)
    test('a walk',3,go(1.2)) test('a run',3,go(3.4))
    test('a run with stops',4,function(e,f) if f%100>40 then go(3)(e) end end)
    test('a turn',3,function(e,f) if f%60==40 then local v=f/60*2.1 e.fx,e.fy=math.cos(v),math.sin(v) end end)
    test('blows',5,function(e,f) e.target=f>120 and {x=3,y=3} or nil if f%90==40 then e.wind=.5 end end)
    for _,id in ipairs(look.acts) do
      local time=times[id] or 1.4
      if stays[id] then test('the pose '..id,3.2,function(e,f) if f==25 then e.hold=id elseif f==110 then e.hold=nil end end)
      else
        -- A creature can walk while it acts. Some movements have a moment for the rules, and others are free.
        test(id,time+.9,function(e,f) if f==25 then e.poseId,e.poseT,e.pose,e.poseAt=id,time,time,time*.5 end end)
        test('a free '..id,time+.9,function(e,f) go(1.2)(e) if f==25 then e.poseId,e.poseT,e.pose,e.poseAt=id,time,time,nil end end)
      end
    end
    for id,from in pairs(look.joins or {}) do test(id..' after '..from,6,function(e,f) if f==25 then e.hold=from elseif f==110 then e.hold=nil e.poseId,e.poseT,e.pose,e.poseAt=id,1.8,1.8,nil end end) end
    test('the fall',2.2,function(e,f) if f==25 then e.body,e.age=true,0 end end)
    test('the fall in a run',2.4,function(e,f) if f<60 then go(3.4)(e) elseif f==60 then e.body,e.age=true,0 end end)
    show(('%-13s at most %.0f pixels in %s, and %.0f in a blow'):format(name,worst,label,swift))
    check('a blow of '..name,swift<FAR*1.6,swift)
  end

  -- The feet ------------------------------------------------------------------------------
  -- The first node of the feet, their number, and the height of a foot that stands.
  local feet={silk_drone={48,8,.05},silk_blade={48,8,.05},silk_matron={48,8,.05},ember_spirit={30,4,.05}}
  for name,q in pairs(feet) do
    local look=looks[name]
    for _,v in ipairs{.8,1.6,3} do
      local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
      local first,slide,stands,air={},0,0,0
      for i=0,300 do
        local d=v*i/60
        e.x,e.y=d*e.fx,d*e.fy
        local p=motion.update(e,look,i/60,64).pose
        if i>100 then
          place(look,p)
          local down=0
          for l=0,q[2]-1 do
            local x,_,z=at(q[1]+l)
            x=x*look.size+d*motion.TILE
            if z<q[3] then down=down+1 first[l]=first[l] or x slide,stands=max(slide,abs(x-first[l])),stands+1 else first[l]=nil end
          end
          if down<2 then air=air+1 end
        end
      end
      show(('%-13s at %.1f tiles in one second: a foot slides %.2f pixels, %d feet on the ground'):format(name,v,slide,stands/200))
      check(('the feet of %s at %.1f'):format(name,v),slide<2.6 and stands>q[2]*60 and air<20,('%.2f %d %d'):format(slide,stands,air))
    end
  end

  -- What the player must see ------------------------------------------------------------------
  local HIP,CHEST,HEAD,FORE,HAND,RIGHT,LEFT,NOCK,WIRE,ORB=1,3,4,14,16,18,19,20,21,22
  -- The spider people.
  local function spiders()
    local BODY,REAR,LEG,FOOT,SILK,BUNDLE,THREAD=24,25,32,48,70,71,72
    for _,name in ipairs{'silk_drone','silk_blade','silk_matron'} do
      local look=looks[name]
      place(look,pose())
      local body,head,chest=height(BODY),height(HEAD),front(CHEST)
      local reach={}
      for i=0,7 do
        local x,y,z=at(FOOT+i) local _,_,knee=at(LEG+i)
        reach[i]=sqrt(x*x+y*y)
        check('eight legs of '..name,abs(z)<.05 and (y>0)==(i<4) and reach[i]>8,z)
        check('a high knee of '..name,knee>4)
      end
      check('the high body of '..name,body>8 and head>body+13,head-body)
      check('nothing in the hands of '..name,Z[BUNDLE]==0 and Z[THREAD]==0 and Z[SILK]==0)
      -- The front legs go up in a roar and in a call.
      place(look,during('roar',.5)) check('the front legs of '..name..' in a roar',height(FOOT)>head*.55 and height(FOOT+4)>head*.55,height(FOOT))
      -- The second pair of legs goes up a little, and both arms still go to their own sides.
      -- The bow of the queen needs more room than her free hand.
      local room=name=='silk_matron' and 8 or 4
      local function arms(id,u) place(look,during(id,u)) local _,l,a=at(HAND) local _,r,b=at(HAND+1) return l>6 and r<-6 and abs(l+r)<room and abs(a-b)<room,('%.1f %.1f, %.1f %.1f'):format(l,a,r,b) end
      if name=='silk_blade' then check('both arms of '..name..' while she shoots silk',arms('web',.52)) end
      check('both arms of '..name..' in a roar',arms('roar',.5))
      check('both arms of '..name..' in a call',arms('raise',.6))
      check('the front legs of '..name..' in a call',height(FOOT)>12 and height(HAND)>head and height(HAND+1)>head)
      -- The silk leaves in the blow and goes forward.
      place(look,during('web',.3)) check('no silk of '..name..' before the throw',Z[SILK]==0)
      place(look,during('web',.52)) local x,_,z=at(SILK) local u=at(SILK,16) check('the silk of '..name,Z[SILK]==1 and u>x+9 and z>3,u-x)
      -- She carries a load in front of her chest, and her weapon is on her back.
      place(look,pose{act='carry',u=1,k=1})
      check('the load of '..name,Z[BUNDLE]>.95 and front(BUNDLE)>front(CHEST)+3 and height(BUNDLE)>body+5)
      if name~='silk_matron' then check('the weapon of '..name..' on the back',front(RIGHT)<front(CHEST)) else check('the bow on the back',front(LEFT)<front(CHEST)) end
      place(look,pose{act='kneel',u=1,k=1}) check(name..' kneels',height(BODY)<body-3 and height(HEAD)<head-5 and height(HEAD)>body) for i=0,7 do check('the feet of '..name..' while she kneels',height(FOOT+i)<1.6,height(FOOT+i)) end
      place(look,during('spin',.5)) check('the thread of '..name,Z[THREAD]==1 and front(HAND)>front(CHEST) and front(HAND+1)>front(CHEST))
      place(look,pose{act='salute',u=.64,k=1}) check(name..' bows',front(HEAD)>chest+3 and height(HEAD)<head)
      -- In a jump all legs leave the ground, and the landing brings them back.
      place(look,during('leap',.33)) for i=0,7 do check('the legs of '..name..' in a jump',height(FOOT+i)>1,height(FOOT+i)) end
      place(look,during('leap',.52)) for i=0,7 do check('the landing of '..name,height(FOOT+i)<1,height(FOOT+i)) end
      -- The dead spider lies on the ground, and its legs fold.
      place(look,pose{fall=1})
      check(name..' lies',height(BODY)<4.5 and height(HEAD)<7 and front(HEAD)>chest+6,height(HEAD))
      for i=0,7 do
        local x,y,z=at(FOOT+i)
        check('the legs of '..name..' fold',sqrt(x*x+y*y)<reach[i]*.62 and height(LEG+i)>z+4,sqrt(x*x+y*y)/reach[i])
      end
    end
    -- The warrior turns around herself one time, and both blades cut a full circle.
    local look=looks.silk_blade
    local turn,last,seen=0,nil,{}
    for i=0,200 do
      place(look,during('sweep',i/200))
      local x,y=at(HIP,1) local u,v=at(HIP)
      local g=atan2(y-v,x-u)
      if last then turn=turn+(g-last+pi)%(2*pi)-pi end last=g
      local p,q=at(RIGHT,20) if i>60 and i<170 then seen[floor(atan2(q,p)/pi*4+4)%8]=true end
    end
    check('a full turn of the warrior',abs(turn-2*pi)<.2,turn)
    for i=0,7 do check('the blade passes each side',seen[i],i) end
    -- The left and the right blade strike in turn, and then both.
    local function tip(n) return (at(n,20)) end
    for blow,want in ipairs{'left','both','right'} do
      place(look,pose{hit=1,blows=blow}) local r,l=tip(RIGHT),tip(LEFT)
      check('the blow with '..want,want=='both' and r>25 and l>25 or want=='right' and r>25 and l<12 or want=='left' and l>25 and r<12,('%.0f %.0f'):format(r,l))
    end
    -- The queen draws her bow: the string follows the right hand, and the arrow goes away in the shot.
    look=looks.silk_matron
    place(look,pose{wind=1,blows=1})
    local x,y,z=at(WIRE) local u,v,w=at(HAND+1)
    check('the string in the hand',abs(x-u)+abs(y-v)+abs(z-w)<.5 and Z[NOCK]==1)
    place(look,pose{hit=1,blows=1}) check('the arrow is gone',Z[NOCK]==0)
    -- Her bow does not cross her face when she calls, and the light of a spell shines over her free hand.
    for _,id in ipairs{'roar','raise'} do
      place(look,during(id,.55))
      local _,side=at(HEAD)
      for i=-1,1 do local _,y=at(LEFT,0,0,i*14) check('the bow beside the face in a '..id,y>side+8,('%.1f %.1f'):format(y,side)) end
    end
    place(look,during('cast',.4)) x,y,z=at(ORB) u,v,w=at(HAND+1) check('the light over the hand of the queen',Z[ORB]>.5 and z>w and abs(x-u)+abs(y-v)<4,('%.1f %.1f %.1f'):format(x-u,y-v,z-w))
  end
  spiders()

  -- The snake people.
  local function snakes()
    local LINK,HOOD,TONGUE,VENOM,STONE,MOTE=24,56,57,58,59,80
    for _,name in ipairs{'coil_spear','coil_seer','coil_mother'} do
      local look=looks[name]
      local n=look.m.n
      local function long() local a,b=1e9,-1e9 for i=0,n do a,b=min(a,front(LINK+i)),max(b,front(LINK+i)) end return b-a end
      place(look,pose())
      local waist,head,coil,hood=height(LINK),height(HEAD),long(),size(HOOD,1)
      check('the low body of '..name,height(LINK+9)<6 and height(LINK+n)<7 and coil<19,coil)
      place(look,pose{step=.2,pace=1}) check(name..' glides with a long body',long()>coil*1.9,long())
      -- A fast glide is another picture: the trunk lies low and far ahead of the body.
      local high,ahead,slow=height(HEAD),front(HEAD)-front(LINK),long()
      place(look,pose{step=.2,pace=1,run=1}) check('the fast glide of '..name,height(HEAD)<high-4 and front(HEAD)-front(LINK)>ahead+4 and long()>slow+1.5,('%.1f %.1f %.1f'):format(high-height(HEAD),front(HEAD)-front(LINK)-ahead,long()-slow))
      -- The hood follows the neck, so it does not hang in front of the chest.
      check('the hood of '..name..' in a fast glide',(at(HOOD,0,0,-6))<front(CHEST)+3,(at(HOOD,0,0,-6))-front(CHEST))
      place(look,during('spit',.52)) check('the hood of '..name..' while she spits',(at(HOOD,0,0,-6))<front(CHEST)+3,(at(HOOD,0,0,-6))-front(CHEST))
      -- The body stays whole and above the ground in each movement.
      local whole,above,where=0,9
      local function body(text,p)
        place(look,p)
        for i=0,n-1 do
          local x,y,z=at(LINK+i) local u,v,w=at(LINK+i+1)
          local d=sqrt((x-u)^2+(y-v)^2+(z-w)^2)
          if d>whole then whole,where=d,text end
          above=min(above,z)
        end
      end
      for i=0,20 do
        for _,id in ipairs(look.acts) do body(id,during(id,stays[id] and 1 or i/20,stays[id] and {k=i/20} or nil)) end
        body('fall',pose{fall=i/20}) body('glide',pose{step=i/20,pace=1}) body('start',pose{step=.3,pace=i/20}) body('turn',pose{step=i/20,pace=.5,turn=1})
      end
      show(('%-13s longest link %.1f in %s, lowest link %.1f'):format(name,whole,where,above))
      check('the body of '..name..' stays whole',whole<6.4,('%.1f in %s'):format(whole,where))
      check('the body of '..name..' stays above the ground',above>.25,above)
      -- The hood opens in a roar and in anger.
      place(look,during('roar',.5)) check('the hood of '..name..' in a roar',size(HOOD,1)>hood*1.3 and height(HEAD)>head+2,size(HOOD,1)/hood)
      place(look,pose{anger=1}) check('the hood of '..name..' in anger',size(HOOD,1)>hood*1.08)
      -- She rises high on the coil and strikes down.
      place(look,during('heavy',.39)) local high=height(LINK) check(name..' rises',high>waist+6 and height(HEAD)>head+6,high-waist)
      place(look,during('heavy',.53)) check(name..' strikes down',height(HEAD)<head-3 and front(HEAD)>12,height(HEAD)-head)
      -- The tail sweeps over the ground in front of her, from the left to the right.
      local t={} for i=0,60 do place(look,during('sweep',i/60)) local x,y,z=at(LINK+n) t[i]={x,y,z} end
      local far=0 for i=0,60 do if t[i][1]>far then far=t[i][1] check('the tail of '..name..' is low',t[i][1]<12 or t[i][3]<5) end end
      check('the sweep of '..name,far>18 and t[25][2]>8 and t[42][2]<-4,('%.0f %.0f %.0f'):format(far,t[25][2],t[42][2]))
      place(look,during('lash',.45)) check('the tail of '..name..' rises',height(LINK+n)>16,height(LINK+n))
      place(look,during('lash',.53)) check('the tail of '..name..' strikes',front(LINK+n)>22 and height(LINK+n)<7,front(LINK+n))
      place(look,pose{act='coil',u=1,k=1}) check(name..' is ready in the coil',height(HEAD)<head-3 and size(HOOD,1)<hood and long()<19)
      place(look,pose{act='kneel',u=1,k=1}) check(name..' kneels',height(HEAD)<head-5 and front(HEAD)>4)
      place(look,during('spit',.52)) local x=at(VENOM) check('the poison of '..name,Z[VENOM]==1 and (at(VENOM,16))>x+8)
      place(look,during('spit',.3)) check('no poison of '..name..' before the blow',Z[VENOM]==0)
      -- The lights of the healing climb around the body.
      local lights,top=0,0 for i=0,20 do place(look,during('heal',.3+i*.02)) for j=0,5 do if Z[MOTE+j]>.3 then lights,top=lights+1,max(top,height(MOTE+j)) end end end
      check('the healing of '..name,lights>60 and top>24,lights)
      place(look,pose()) for j=0,5 do check('no light without a spell',Z[MOTE+j]==0) end
      -- The tail follows a turn of the head later.
      place(look,pose()) local x,y=at(LINK+n) place(look,pose{turn=1}) local u,v=at(LINK+n) check('the tail of '..name..' turns later',sqrt((x-u)^2+(y-v)^2)>3)
      -- In the fall the body becomes limp from the waist to the tail.
      local lies={}
      for k=0,100 do place(look,pose{fall=k/100}) for i=0,n do if height(LINK+i)>3.9 then lies[i]=nil else lies[i]=lies[i] or k end end end
      check(name..' lies',height(HEAD)<5 and lies[2] and lies[n])
      local shape={} for k=0,100 do place(look,pose{fall=k/100}) shape[k]={} for i=0,n do shape[k][i]={at(LINK+i)} end end
      -- Find the time at which each link reaches its last place.
      local rest={} for _,i in ipairs{4,10,16,n} do for k=100,0,-1 do local p,q=shape[k][i],shape[100][i] if sqrt((p[1]-q[1])^2+(p[2]-q[2])^2+(p[3]-q[3])^2)>.6 then rest[#rest+1]=k break end end end
      check('the fall of '..name..' goes from the head to the tail',rest[1]<rest[2] and rest[2]<rest[3] and rest[3]<=rest[4],table.concat(rest,' '))
      check(name..' is long after the fall',long()>24)
    end
    -- The stone of the staff grows bright in a spell.
    local look=looks.coil_seer
    place(look,pose()) local calm=Z[STONE] place(look,during('cast',.4)) check('the stone of the staff',Z[STONE]>calm*1.4,Z[STONE])
    -- The tongue shows from time to time.
    local on=0 for i=0,63 do place(look,pose{time=i/16}) if Z[TONGUE]>0 then on=on+1 end end check('the tongue at rest',on>3 and on<40,on)
  end
  snakes()

  -- A fast edge leaves a band behind it, and a weapon at rest leaves none.
  do
    local TRAIL,AGES=100,4
    -- For each look: the node of the edge and its outer point, and true for an edge in each hand.
    local edges={silk_drone={RIGHT,7.4,0,3},silk_blade={RIGHT,21,0,2.6,true},coil_spear={RIGHT,20.5,0,4},coil_seer={RIGHT,22,0,0},coil_mother={HAND+1,6,0,-2.2,true}}
    for name,q in pairs(edges) do
      local look=looks[name]
      local function shows(p) place(look,p) return Z[TRAIL]>0,Z[TRAIL+AGES]>0 end
      check('no streak of '..name..' at rest',not shows(pose()) and not shows(pose{wind=1}) and not shows(pose{follow=1}) and not shows(pose{step=.2,pace=1,run=1}))
      local p=pose{hit=1}
      local first,second=shows(p)
      check('a streak of '..name..' in a blow',first and (not q[5] or not second))
      check('the streak of '..name..' does not change the pose',p.hit==1 and p.wind==0 and p.follow==0 and p.u==0)
      -- The band starts at the edge, and each older place is farther away.
      local x,y,z=at(q[1],q[2],q[3],q[4])
      local last=0
      for i=0,AGES-1 do
        local u,v,w=at(TRAIL+i)
        local d=sqrt((x-u)^2+(y-v)^2+(z-w)^2)
        check('the places of the streak of '..name,d>last and (i>0 or d<30),('%d %.1f %.1f'):format(i,last,d))
        last=d
      end
      check('the length of the streak of '..name,last>12,last)
      if q[5] then first,second=shows(pose{hit=1,blows=1}) check('the other hand of '..name..' cuts',second and not first) end
      check('a streak of '..name..' in the heavy blow',shows(during('heavy',.5)) and not shows(during('heavy',.3)) and not shows(during('heavy',.9)))
    end
    local look=looks.silk_blade
    for i=0,2 do place(look,during('sweep',.54+i*.07)) check('both blades draw a circle',Z[TRAIL]>0 and Z[TRAIL+AGES]>0,i) end
    -- The queen shoots without a streak. Her front legs are the edges in the two great blows.
    look=looks.silk_matron
    local FOOT=48
    local function shows(p) place(look,p) return Z[TRAIL]>0 or Z[TRAIL+AGES]>0 end
    for i=0,10 do check('no streak in a shot of the queen',not shows(pose{hit=i/10,follow=1-i/10,blows=1})) check('no streak in her jump',not shows(during('leap',.4+i*.03))) end
    check('the streaks of her front legs in the heavy blow',shows(during('heavy',.5)) and Z[TRAIL]>0 and Z[TRAIL+AGES]>0 and not shows(during('heavy',.3)) and not shows(during('heavy',.9)))
    place(look,during('heavy',.39)) local _,l,a=at(FOOT) local _,r,b=at(FOOT+4) local _,bow=at(LEFT)
    check('her front legs are high and wide before the heavy blow',a>30 and b>30 and l>12 and r<-12,('%.0f %.0f %.0f %.0f'):format(l,a,r,b))
    check('the bow stays at her side',bow>9,bow)
    place(look,during('heavy',.53)) check('both front legs hit the ground',height(FOOT)<.5 and height(FOOT+4)<.5 and front(FOOT)>20 and front(FOOT+4)>20,front(FOOT))
    -- In the sweep they go up on the side of her free hand and mow over the front to the side of the bow.
    local function mow(u) local on=shows(during('sweep',u)) local x,y,z=at(FOOT) local v,w,h=at(FOOT+4) return (y+w)/2,(z+h)/2,(x+v)/2,on end
    local y,z,x,on=mow(.39) check('the front legs go up on her right side',y<-4 and z>28 and not on,('%.1f %.1f'):format(y,z))
    y,z,x,on=mow(.52) check('they mow over the ground in front of her',abs(y)<4 and z<5 and x>20 and on,('%.1f %.1f %.1f'):format(x,y,z))
    y,z,x,on=mow(.6) check('they end on her left side',y>14 and z<7,('%.1f %.1f'):format(y,z))
  end

  -- The side to which a sweep goes: 1 is from the right hand to the left hand, and -1 is the other way. A deed in the rules has this
  -- sign in its field cut, so that the light on the ground runs with the body.
  do
    local sides={silk_drone=1,silk_blade=1,silk_matron=1,coil_spear=-1,coil_seer=-1,coil_mother=-1,earth_spirit=1,ice_spirit=1,ember_spirit=1,storm_spirit=1}
    -- Write the place of each shape on the ground, seen from above. The figure looks to the bottom of the picture.
    local function floors(look,p,to)
      local n=draw(look,0,p,out)
      for i=0,n-1 do
        local q=out[i]
        local kind=floor(q.a/32)
        if kind==0 then to[i*2],to[i*2+1]=(q.ax+q.bx)/2,(q.ay+q.by)*.25+(q.az+q.bz)*.433
        elseif kind==1 then to[i*2],to[i*2+1]=q.ax,q.ay*.5+q.az*.866
        elseif kind==2 then to[i*2],to[i*2+1]=(q.ax+q.az+q.bx)/3,(q.ay+q.aw+q.by)/6+(q.bz+q.bw+q.cy)*.2887
        else to[i*2]=1e9 end
      end
      return n
    end
    local a,b=ffi.new('float[?]',2048),ffi.new('float[?]',2048)
    for name,side in pairs(sides) do
      local look=looks[name]
      -- Each new body starts in another phase of its slow clock.
      local least=1e18
      for _=1,8 do
        local e={def={time=1.2},x=0,y=0,z=0,cool=0,fx=1,fy=1,poseId='sweep',poseT=1.4,poseAt=.8}
        local sum,count=0,-1
        for k=0,48 do
          e.pose=e.poseT-k/60
          local p=motion.update(e,look,k/60,64).pose
          -- The last moments before the blow tell the side, because the swing is fast there.
          if k>39 then
            local n=floors(look,p,b)
            if n==count then for i=0,n*2-2,2 do if a[i]<1e8 and b[i]<1e8 then local s,f=b[i]-a[i],b[i+1]-a[i+1] sum=sum+(a[i+1]*s-a[i]*f)*(s*s+f*f) end end end
            a,b,count=b,a,n
          end
        end
        least=min(least,sum*side)
      end
      show(('%-13s sweeps with the sign %2d, %.1f million'):format(name,side,least/1e6))
      check('the side of the sweep of '..name,least>1e6,least)
    end
  end

  -- The two peoples have different outlines: high legs with hard points against a coil on the ground.
  do
    local function width(look) draw(look,0,pose(),out) local x0,_,x1=Rig.bounds() return (x1-x0)/look.size end
    for _,s in ipairs{'silk_drone','silk_blade','silk_matron'} do for _,c in ipairs{'coil_spear','coil_seer','coil_mother'} do
      place(looks[s],pose()) local leg=height(24) place(looks[c],pose()) local link=height(24+9)
      check('the bodies of '..s..' and '..c,leg>link*1.6 and width(looks[s])>50,leg/link)
    end end
  end

  -- The Deep Eye.
  local function eye()
    local BODY,BALL,PUPIL,UPPER,CORE,SHINE,PART,STONE,RAY,CRYSTAL=1,2,4,5,7,9,10,40,46,60
    local look=looks.deep_eye
    local function lids() local ax,ay,az=at(5,0,0,1) local bx,by,bz=at(5) local cx,cy,cz=at(6,0,0,1) local dx,dy,dz=at(6) return (ax-bx)*(cx-dx)+(ay-by)*(cy-dy)+(az-bz)*(cz-dz) end
    place(look,pose{anger=1}) local slit=Z[PUPIL]
    place(look,pose()) local calm,edge=Z[PUPIL],lids()
    check('the eye floats',height(BODY)>18 and lowest(look)>1,lowest(look))
    check('the slit is thin in anger',slit<calm*.75,slit)
    place(look,during('blink',.27)) check('the eye blinks',Z[PUPIL]==0 and lids()>edge+.5,lids()-edge)
    place(look,pose{act='gaze',u=1,k=1}) check('the gaze',Z[PUPIL]<=.31 and Z[CORE]>.9 and lids()<edge-.3,Z[PUPIL])
    local rays=0 for i=0,9 do place(look,during('gaze',.2+i*.025)) for j=0,3 do if Z[RAY+j]>.2 then rays=rays+1 end end end check('light gathers before the gaze',rays>20,rays)
    place(look,pose()) check('no light at rest',Z[CORE]==0 and Z[RAY]==0)
    -- The shell closes, and the whole eye falls on the ground.
    place(look,during('heavy',.4)) check('it rises before the fall',height(BODY)>28)
    place(look,during('heavy',.53)) check('it lies on the ground with a closed shell',height(BODY)<15 and Z[PUPIL]==0,height(BODY))
    place(look,pose{act='sleep',u=1,k=1}) check('it sleeps low',height(BODY)<17 and Z[PUPIL]==0 and lowest(look)>-1,height(BODY))
    -- The look goes to the side to which the body turns.
    place(look,pose{turn=1}) local _,left=at(BALL,8) place(look,pose{turn=-1}) local _,right=at(BALL,8) check('the look goes ahead in a turn',left>3 and right<-3,left)
    for i=0,3 do place(look,pose()) local x,y=at(STONE+i) check('the stones circle around it',sqrt(x*x+y*y)>11) end
    -- After the fall five pieces of the shell lie apart, and no light is left.
    place(look,pose{fall=1})
    check('the light goes out',Z[SHINE]==0 and Z[CORE]==0 and Z[CRYSTAL]<=0 and Z[RAY]==0 and height(BODY)<9)
    for i=0,4 do
      local x,y,z=at(PART+i) check('a piece of the shell on the ground',z<12 and sqrt(x*x+y*y)>9,z)
      for j=0,i-1 do local u,v=at(PART+j) check('five pieces',sqrt((x-u)^2+(y-v)^2)>9) end
    end
  end
  eye()

  -- The spirits. Each one has an effect of its own.
  local function spirits()
    local FACE,ARM=3,10
    -- A movement without a moment of the rules shows the same arms as one with a moment.
    for name,hand in pairs{earth_spirit=14,ice_spirit=14,storm_spirit=14} do
      local look=looks[name]
      place(look,pose()) local calm=height(hand)
      for _,id in ipairs{'raise','heavy'} do place(look,pose{act=id,u=id=='raise' and .7 or .45,k=1,free=true}) check('a free '..id..' of '..name,height(hand)>calm+8,height(hand)-calm) end
      local p=pose{act='raise',u=.6,k=1,free=true} place(look,p) check('the pose of '..name..' keeps the numbers of the rules',p.wind==0 and p.hit==0 and p.follow==0 and p.at==1)
    end
    -- Earth: stones circle, the tree comes into flower, and the dead spirit is a hill with flowers.
    local look=looks.earth_spirit
    local TREE,RING,PETAL,FLOWER=60,72,80,88
    local function stones() local h,r=0,0 for i=0,5 do local x,y,z=at(RING+i) h,r=h+z/6,r+sqrt(x*x+y*y)/6 end return h,r end
    place(look,pose()) local high,wide=stones() local top=height(FACE)
    check('six stones circle around the earth spirit',wide>16 and high>14 and Z[FLOWER]==0)
    place(look,pose{wind=1}) local _,near=stones() check('the stones gather before a blow',near<wide-3)
    place(look,pose{hit=1}) local low,out=stones() check('the stones jump away in a blow',out>wide+4 and low<high-4)
    place(look,during('raise',.5)) check('the stones rise in a call',stones()>high+9)
    place(look,during('bloom',.55)) check('the tree comes into flower',Z[FLOWER]>.95)
    place(look,pose{act='kneel',u=1,k=1}) check('the hill sleeps',height(FACE)<top-5 and stones()<8 and height(TREE+1)>height(TREE)+6,height(FACE))
    place(look,pose{fall=1}) local h=stones() check('the dead hill is in flower',Z[FLOWER]>.95 and h<2.5 and height(TREE+1)>5)
    local fall=0 for i=0,31 do place(look,pose{time=i/8}) for j=0,5 do if Z[PETAL+j]>.5 then fall=fall+1 end end end check('petals fall',fall>90,fall)
    -- Ice: shards circle, and the figure bursts into pieces.
    look=looks.ice_spirit
    local TIP,CROWN,SHARD,HEART=60,72,80,97
    place(look,pose()) local head=height(FACE)
    for i=0,4 do local x,y,z=at(SHARD+i) check('the shards circle',sqrt(x*x+y*y)>12 and z>10) end
    for i=0,6 do local _,_,z=at(TIP+i) check('the icicles hang above the ground',z>.5 and z<height(2)) end
    place(look,pose{fall=.1}) check('the ice spirit stands in its last light',height(FACE)>head-6 and Z[HEART]>1.3,Z[HEART])
    place(look,pose{fall=1})
    local pieces,span={FACE,2,ARM,ARM+1,ARM+2,ARM+3,ARM+4,ARM+5,CROWN,SHARD,SHARD+1,SHARD+2,SHARD+3,SHARD+4},0
    for _,n in ipairs(pieces) do local x,y,z=at(n) check('a piece of ice on the ground',z<4.5 and Z[n]>.5,z) span=max(span,sqrt(x*x+y*y)) end
    check('the pieces lie apart',span>14 and Z[HEART]==0,span)
    -- Storm: a whirl from the belly to the ground, lightning, and a pool that stays.
    look=looks.storm_spirit
    local WHIRL,BOLT,RAIN,POOL=60,72,96,104
    place(look,pose()) check('the whirl of the storm',height(WHIRL)>12 and height(WHIRL+7)<2.5 and height(FACE)>32 and Z[POOL]==0,height(FACE))
    for i=1,7 do check('the rings of the whirl',height(WHIRL+i)<height(WHIRL+i-1)) end
    local flash,dark,sides=0,0,{}
    for i=0,63 do
      place(look,pose{time=i/16})
      local on=0 for j=0,2 do if Z[BOLT+j*4]>0 then on=on+1 sides[j]=true end end
      if on>0 then flash=flash+1 check('a bolt ends at the ground',on>1 or height(BOLT+3)<3 or height(BOLT+7)<3 or height(BOLT+11)<3) else dark=dark+1 end
    end
    check('lightning from time to time',flash>8 and dark>24 and sides[0] and sides[1] and sides[2],flash)
    local rise=0 for i=0,31 do place(look,during('roar',.5,{time=i/8})) for j=0,2 do if Z[BOLT+j*4]>0 then rise=rise+1 end end end check('more lightning in a roar',rise>flash*.5,rise)
    place(look,pose{fall=1}) check('only a pool stays',Z[POOL]==1 and Z[2]==0 and Z[FACE]==0 and Z[WHIRL]==0 and Z[RAIN]==0 and Z[BOLT]==0 and size(POOL,0)>.95)
    -- Ember: the fire goes with its breath, its steps burn, and dead coal has no flame.
    look=looks.ember_spirit
    local EYES,BREATH,FAN,PRINT,RINGFIRE,FIRE,TORCH=3,4,5,56,68,104,53
    local function burns() local n=0 for i=0,7 do n=n+Z[FIRE+i] end return n+Z[TORCH]+Z[FAN] end
    place(look,pose()) local calm=burns() check('the ember spirit burns',calm>6 and Z[BREATH]==0 and Z[RINGFIRE]==0 and Z[PRINT]==0,calm)
    place(look,during('roar',.5)) check('the fire grows in a roar',burns()>calm*1.15,burns())
    local prints=0 for i=0,15 do place(look,pose{step=i/16,pace=1}) for j=0,3 do if Z[PRINT+j]>0 then prints=prints+1 check('a flame on the ground',height(PRINT+j)<1.5) end end end check('the steps burn',prints>20,prints)
    place(look,during('spit',.52)) local x=at(BREATH) check('the breath of fire',Z[BREATH]>.5 and (at(BREATH,24))>x+12)
    place(look,during('heavy',.52)) check('a ring of fire',Z[RINGFIRE]>.8 and Z[RINGFIRE+7]>.8)
    place(look,pose{act='smoulder',u=1,k=1}) check('it smoulders with closed eyes',burns()<calm*.65 and Z[EYES]==0 and height(1)<6,burns())
    place(look,pose{fall=1}) check('dead coal',burns()==0 and Z[EYES]==0,burns())
    local turn,last=0
    for i=0,200 do place(look,during('sweep',i/200)) local x,y=at(15) local u,v=at(12) local g=atan2(y-v,x-u) if last then turn=turn+(g-last+pi)%(2*pi)-pi end last=g end
    check('the tail draws a full circle',abs(turn-2*pi)<.3,turn)
  end
  spirits()

  -- The rules ---------------------------------------------------------------------------------
  -- Each figure comes to the hero, strikes, acts, dies and leaves a body.
  kit.new() kit.strong() kit.clean()
  local h=kit.hero()
  for _,name in ipairs(names) do
    X.creatures.trial_folk={id='trial_folk',name='Trial',side='foe',hp=120,lo=1,hi=2,ar=5,speed=2,time=1.2,reach=1.4,sight=9,size=most[name]>100 and 3 or 2,xp=1,gold=0,look=name,voice='ghost'}
    kit.clean() h.hp=h.max
    local m=G.spawn('trial_folk',h.x+3,h.y)
    for _=1,8 do if h.hp==h.max then kit.run(1) end end
    check(name..' reaches the hero',h.hp<h.max and sqrt((m.x-h.x)^2+(m.y-h.y)^2)<2.4)
    for _,id in ipairs(looks[name].acts) do G.act(m,id,.4,.2) kit.run(.5) end
    m.hp=1 G.hurt(m,60,h,{}) check(name..' falls',m.dead and #G.bodies>0) kit.run(2)
  end
  X.creatures.trial_folk=nil
  kit.clean()
end
return T

-- The rules test of the young dragon: the egg, its two small sizes, the grown one, and the hero on its back.
local T={}
local kinds={'fire','frost','storm','bog'}
-- The most shapes of each look.
local most={dragon_egg=90,hatchling=90,youngling=120,dragon_mount=156}
function T.limits(kit) kit.limits.dragon_egg=most.dragon_egg for name,n in pairs(most) do for _,k in ipairs(kinds) do kit.limits[name..'_'..k]=n end end end
function T.test(kit)
  local check=kit.check
  local ffi=require 'ffi'
  local models,cast,motion,hero,Rig=require 'models',require 'cast',require 'motion',require 'hero',require 'rig'
  local pack=require 'more.hatchling'
  local abs,max,min,floor,sqrt,pi,sin,cos=math.abs,math.max,math.min,math.floor,math.sqrt,math.pi,math.sin,math.cos
  local N,Z=Rig.N,Rig.Z
  local show=arg and arg[2]=='print' and print or function() end
  -- The numbers of the nodes of the small sizes and of the egg.
  local TRUNK,HIPS,CHEST,SKULL,EYE,LID,SHUT,PAW,TAIL,WING,FLAME,PUFF,FLY,FOOD,CAP=1,2,3,5,10,14,16,28,32,40,56,60,63,64,65
  local dragon=models.dragon.nodes

  -- Pictures ------------------------------------------------------------------------
  local out,old=ffi.new('tk_shape[?]',1024),ffi.new('tk_shape[?]',1024)
  local FLOATS=ffi.sizeof('tk_shape')/4
  local numbers=ffi.cast('float*',out)
  local fields={'ax','ay','az','aw','bx','by','bz','bw','cx','cy','cz','cw'}
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=0,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0,turn=0,hop=0,form=1}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local function figure(name) local c=assert(cast[name],name) return models.look(c.model,c.o) end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(look,angle,p,to) ffi.fill(to,ffi.sizeof(to)) return models.trace(look,angle,p,to,0) end
  local function gap(a,b,n) local d=0 for i=0,n-1 do for _,k in ipairs(fields) do d=max(d,abs(a[i][k]-b[i][k])) end end return d end
  -- Return true when the picture and its depth stay inside the limits, and all numbers are numbers.
  local function fits(look,p,angle)
    local n=draw(look,angle,p,out)
    local x0,y0,x1,y1=Rig.bounds()
    if not (x1-x0<=1004 and y1-y0<=492) then return false,'picture '..(x1-x0)..' by '..(y1-y0) end
    for j=0,n-1 do
      local q=out[j]
      -- The comparison is also false for a number that is not a number.
      for k=j*FLOATS,j*FLOATS+11 do if not (abs(numbers[k])<=1e6) then return false,'number '..fields[k%FLOATS+1] end end
      local kind=floor(q.a/32)
      local d=kind==0 and max(abs(q.az)+q.aw,abs(q.bz)+q.bw) or kind==1 and abs(q.az)+sqrt(q.cy) or kind==3 and abs(q.bx) or max(abs(q.bz),abs(q.bw),abs(q.cy))
      if d>250 then return false,'depth '..d end
    end
    return true
  end
  -- Place the nodes without a camera: x points forward, y to the left and z up, in units of the model.
  -- The left side of the figure faces the camera, and with away=true the right one does.
  local function place(look,p,away)
    ffi.fill(N,48) N[0],N[5],N[10]=1,1,1
    -- A plan asks this number for the side of the camera. It is so small that it does not change a height.
    N[9]=away and -.002 or .002
    Rig.k=1
    for i=0,191 do Z[i]=1 end
    look:move(p)
  end
  local function at(n,x,y,z) local m=N+n*12 x,y,z=x or 0,y or 0,z or 0 return m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11] end
  local function height(n) return N[n*12+11] end
  local function apart(a,b,c,x,y,z) return sqrt((a-x)^2+(b-y)^2+(c-z)^2) end
  -- Return the lowest point of all shapes above the ground, without the flame, the smoke, the fly and the meat.
  local function lowest(look,to)
    local low=1e9
    local function limb(n,x,y,z,r) if n<=to and Z[n]>0 then local m=N+n*12 low=min(low,m[8]*x+m[9]*y+m[10]*z+m[11]-r*Z[n]) end end
    for i=0,look.limbCount-1 do local q=look.limbs[i] limb(q.n1,q.x1,q.y1,q.z1,q.r1) limb(q.n2,q.x2,q.y2,q.z2,q.r2) end
    for i=0,look.eggCount-1 do local q=look.eggs[i] local m=N+q.n*12 limb(q.n,q.x,q.y,q.z,sqrt((m[8]*q.rx)^2+(m[9]*q.ry)^2+(m[10]*q.rz)^2)) end
    return low
  end

  -- The looks -----------------------------------------------------------------------
  check('the kinds',#pack.kinds==4)
  local small={'flinch','roar','heavy','leap','play','roll','sneeze','beg','eat','sit','sleep','wake','flutter','takeoff','land','cheer','look','scratch','shake','greet'}
  local needs={dragon_egg={'shake','knock','hatch'},hatchling=small,youngling=small,dragon_mount={'greet'}}
  for _,id in ipairs(models.dragon.acts) do table.insert(needs.dragon_mount,id) end
  local looks={'dragon_egg'}
  for size,limit in pairs(most) do for _,kind in ipairs(kinds) do
    local name=size..'_'..kind
    looks[#looks+1]=name
    local look=figure(name)
    check('shapes of '..name,look.shapes<=limit,look.shapes)
    check('number of movements of '..name,#look.acts==#needs[size] and #look.acts<=21,#look.acts)
    for _,id in ipairs(needs[size]) do check(name..' knows '..id,look.acts[id]) end
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>=.9) end
  end end
  table.sort(looks)
  check('shapes of the grey egg',figure('dragon_egg').shapes<=60)

  -- Some tools give a simple pose, without the numbers for the air, a turn and a movement. It shows the same picture.
  for _,name in ipairs{'dragon_egg_fire','hatchling_fire','youngling_frost','dragon_mount_bog'} do
    local look=figure(name)
    for _,o in ipairs{{},{step=.3,pace=1},{step=.7,pace=1.15,run=1},{wind=1},{hit=1},{fall=1}} do
      local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=false,fly=false}
      for k,v in pairs(o) do p[k]=v end
      local n=draw(look,.5,p,old)
      check('a simple pose of '..name,draw(look,.5,pose(o),out)==n and gap(out,old,n)<.001)
    end
  end

  -- Every movement in 8 directions, on the ground and in the air ----------------------
  local stays={beg=true,sit=true,sleep=true,eat=true,raise=true,kneel=true,pant=true}
  for _,name in ipairs(looks) do
    local look=figure(name)
    local egg,states=look.model=='dragon_egg',{0}
    if egg then states={0,1,2,3} elseif name:match('^hatchling') then states={0,1} end
    for _,extra in ipairs(states) do
      local e=extra>0 and extra or nil
      for _,id in ipairs(look.acts) do for air=0,egg and 0 or 1 do
        local good,why,moves=true,nil,0
        for i=0,14 do
          local u=i/14
          local w,h,f=motion.blow(u*1.4,.7,.55,.13,.4)
          local p=pose{act=id,u=stays[id] and 1 or u,k=stays[id] and u or min(1,u*8,(1-u)*6),at=.5,wind=w,hit=h,follow=f,time=i*.37%4,extra=e,air=air,free=i%2==0}
          for a=0,7 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
          local n=draw(look,1,p,out)
          draw(look,1,pose{time=p.time,extra=e,air=air},old)
          moves=max(moves,gap(out,old,n))
        end
        local where=('%s %d %s%s'):format(name,extra,air==1 and 'in the air ' or '',id)
        check('the pictures of '..where,good,why)
        -- An open shell is empty, so nothing shakes it or knocks in it.
        local still=egg and extra==3 and id~='hatch'
        check((still and 'no ' or 'the ')..'movement '..where,still and moves==0 or not still and moves>3,moves)
        -- Without a weight, a movement leaves the normal pose alone. The plan dragon has its own test for its movements.
        if look.model~='dragon_mount' or id=='greet' then
          local n=draw(look,1,pose{act=id,u=.5,time=.5,extra=e,air=air},out)
          draw(look,1,pose{time=.5,extra=e,air=air},old)
          check('the end of '..where,gap(out,old,n)<.01,gap(out,old,n))
        end
      end end
      local good,why=true
      for i=0,24 do
        local list={pose{fall=i/24,extra=e},pose{time=i/6,extra=e}}
        if not egg then
          for run=0,2 do list[#list+1]=pose{step=i/24,pace=1.15,run=run,extra=e} end
          for _,o in ipairs{{pace=1,turn=pi/2},{pace=1,turn=-pi/2},{air=1},{air=1,glide=1},{air=1,glide=1,bank=1},{air=1,glide=.5,bank=-1}} do o.step,o.time,o.extra=i/24,i/6,e list[#list+1]=pose(o) end
        end
        for _,p in ipairs(list) do for a=0,7 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end end
      end
      check('the ways of '..name..' '..extra,good,why)
    end
  end

  -- One animal that grows -----------------------------------------------------------
  for _,kind in ipairs(kinds) do
    local egg,first,second,grown,ridden=cast['dragon_egg_'..kind].o,cast['hatchling_'..kind].o,cast['youngling_'..kind].o,cast['dragon_mount_'..kind].o,cast.mounts['dragon_mount_'..kind]
    check('the mount '..kind,ridden and ridden.model=='dragon_mount' and ridden.saddle and ridden.trim and not grown.saddle)
    for _,k in ipairs{'c','belly','wing','arm','back','bone','eye','fire','sign','mark'} do
      check(('the colour %s of %s in each size'):format(k,kind),first[k] and first[k]==second[k] and first[k]==grown[k] and first[k]==ridden[k] and first[k]==egg[k])
    end
    -- Count the shapes in the colour of the sign that lie on the skull, and measure the horns.
    local function sign(look,skull)
      local n=0
      for i=0,look.limbCount-1 do local q=look.limbs[i] if q.n1==skull and q.a>=16 and q.r*65536+q.g*256+q.b==first.sign then n=n+1 end end
      return n
    end
    local function horns(look,skull)
      local far=0
      for i=0,look.limbCount-1 do local q=look.limbs[i] if q.n1==skull and q.y1*q.y1>.5 and q.z2>q.z1 and q.r*65536+q.g*256+q.b==first.bone then far=max(far,apart(q.x2,q.y2,q.z2,0,q.y2,0)*look.size) end end
      return far
    end
    local a,b,c=figure('hatchling_'..kind),figure('youngling_'..kind),figure('dragon_mount_'..kind)
    local n=sign(a,SKULL) check('the sign of '..kind,n>0 and n==sign(b,SKULL) and n==sign(c,dragon.skull),n)
    local h1,h2,h3=horns(a,SKULL),horns(b,SKULL),horns(c,dragon.skull)
    show(kind,'horns',h1,h2,h3) check('the horns of '..kind..' grow',h1>4 and h2>h1*1.2 and h3>h2*1.2,h3)
    for _,q in ipairs{egg,a,b,c} do if q.shapes then models.measure(q) end end
    local e=figure('dragon_egg_'..kind) models.measure(e)
    show(kind,'tall',e.tall,a.tall,b.tall,c.tall)
    check('the sizes of '..kind,a.tall<b.tall*.75 and b.tall<c.tall and a.tall<22 and b.tall<36,a.tall)
  end
  do
    -- The hatchling is as high as the knee of the hero, and the second size is as high as a dog.
    local h=models.measure(models.look('human',hero.options{hero=true,style={skin=1,cut=2,hair=3,shirt=2},gear={}}))
    local a,b,dog=models.measure(figure'hatchling_fire'),models.measure(figure'youngling_fire'),cast.hound and models.measure(figure'hound') or cast.dog and models.measure(figure'dog') or cast.wolf and models.measure(figure'wolf')
    show('hero',h.tall,'hatchling',a.tall,'youngling',b.tall,'dog',dog and dog.tall)
    check('the hatchling beside the hero',a.tall<h.tall*.5,a.tall/h.tall)
  end

  -- The body on the ground -----------------------------------------------------------
  local function play(id,u,o)
    local p=pose(o)
    p.act,p.u,p.k,p.time=id,stays[id] and 1 or u,stays[id] and u or min(1,u*8,(1-u)*6),u*4
    return p
  end
  for _,name in ipairs{'hatchling_fire','youngling_storm'} do
    local look=figure(name)
    local low,where=0,'-'
    local function test(text,p) for side=0,1 do place(look,p,side==1) local z=lowest(look,WING+15) if z<low then low,where=z,text end end end
    for run=0,1 do for i=0,15 do test('run '..run,pose{step=i/16,pace=1,run=run}) end end
    for i=0,30 do test('fall',pose{fall=i/30}) test('rest',pose{time=i/8}) test('bite',pose{wind=1-i/30,hit=i/30}) end
    for _,id in ipairs(look.acts) do for i=0,40 do test(id,play(id,i/40)) end end
    show(name,'lowest',low,where)
    check(name..' stays on the ground',low>-1.6,where..' '..low)
    place(look,pose()) local back,head=height(TRUNK),height(SKULL)
    check(name..' stands with open eyes',abs(lowest(look,WING+15))<.5 and head>back+2 and Z[EYE]==1 and Z[SHUT]==0 and Z[LID]==0)
    for _,n in ipairs{FLAME,PUFF,FLY,FOOD,CAP} do check('no extra part of '..name..' at rest',Z[n]==0,n) end
    -- The body of a small one is full of a large head: the eyes are far apart and stand above the snout.
    place(look,play('sit',1)) check(name..' sits',height(CHEST)>height(HIPS)+1.2,height(CHEST)-height(HIPS))
    place(look,play('beg',1)) local paw=min(height(PAW+2),height(PAW+3))
    show(name,'beg',height(SKULL)-head,paw) check(name..' sits up',height(SKULL)>head+1.5 and paw>3 and Z[EYE]==1,height(SKULL)-head)
    -- In sleep the body lies in a ring with closed eyes. In the picture, the end of the tail covers the nose from each direction.
    place(look,play('sleep',1)) check(name..' lies down to sleep',height(TRUNK)<back-1 and Z[EYE]==0 and Z[SHUT]==1)
    for a=0,7 do
      Rig.view(a*pi/4,2*look.size) look:move(play('sleep',1))
      local x,y,z=at(SKULL,look.m.snout+1,0,0)
      local near,front=1e9,0
      for i=0,8 do
        local b,c,d=at(TAIL+5,-i/8*look.m.leaf)
        local e=sqrt((b-x)^2+(c-y)^2)/2
        if e<near then near,front=e,d-z end
      end
      show(name,'sleep',a,near,front)
      check(name..' covers its nose',near<3 and front>0,('%d %.1f %.1f'):format(a,near,front))
    end
    -- On its back it shows the belly, and all paws are in the air.
    place(look,play('roll',.5)) check(name..' lies on its back',N[TRUNK*12+10]<-.8 and min(height(PAW),height(PAW+1),height(PAW+2),height(PAW+3))>height(TRUNK),N[TRUNK*12+10])
    place(look,pose{fall=1}) check(name..' lies on its side',abs(N[TRUNK*12+10])<.4 and Z[EYE]==0 and height(SKULL)<head-1)
    -- The run is the one of a puppy: the back paws land in front of the place that the front paws leave.
    local hind,front=-1e9,1e9
    for i=0,63 do place(look,pose{step=i/64,pace=1,run=1}) hind=max(hind,(at(PAW)),(at(PAW+1))) front=min(front,(at(PAW+2)),(at(PAW+3))) end
    show(name,'run',hind,front) check('the back paws of '..name..' overtake the front paws',hind>front+3,hind-front)
    -- The walk waddles from side to side.
    local a,b=0,0
    for i=0,31 do place(look,pose{step=i/32,pace=1}) local r=N[TRUNK*12+9] a,b=max(a,r),min(b,r) end
    show(name,'waddle',a,b) check(name..' waddles',a>.1 and b<-.1 and abs(a+b)<.03,a)
  end
  do
    -- Its own ideas: a flame in a sneeze, meat, a fly, smoke, and a line in place of an open eye.
    local look=figure'hatchling_frost'
    local flame,food,fly,puff,jump=0,0,0,0,0
    place(look,pose()) local top=height(SKULL)
    for i=0,100 do
      place(look,play('sneeze',i/100)) flame,puff=max(flame,Z[FLAME]),max(puff,Z[PUFF])
      place(look,play('eat',1,{u=i/100})) food=max(food,Z[FOOD])
      place(look,play('leap',i/100)) fly,jump=max(fly,Z[FLY]),max(jump,height(PAW))
    end
    check('the ideas of a hatchling',flame>.5 and puff>.3 and food==1 and fly==1 and jump>4,jump)
    -- A jump of the rules lifts the whole body. Then the own jump of leap stays away.
    local high=0 for i=0,100 do local p=play('leap',i/100) p.hop=1 place(look,p) high=max(high,height(HIPS)) end
    local own=0 for i=0,100 do place(look,play('leap',i/100)) own=max(own,height(HIPS)) end
    show('leap',own,high) check('one jump at a time',own>high+2,own-high)
    -- The cone of the breath comes with the blow, and without a blow in the middle of a movement of the rules.
    place(look,pose{act='heavy',u=.5,k=1,hit=1}) check('the breath of a hatchling',Z[FLAME]>.5)
    place(look,pose{act='heavy',u=.55,k=1,free=true}) check('the breath without a blow',Z[FLAME]>.5)
    place(look,pose{act='heavy',u=.2,k=1,wind=1}) check('no breath before the blow',Z[FLAME]==0)
  end

  -- The player sees the sail of an open wing also when the figure looks at him ----------
  for _,name in ipairs{'hatchling_fire','youngling_frost'} do
    local look=figure(name)
    -- Return the part of the skin of both wings that the camera sees, from 0 to 1.
    local function sail(angle,p)
      local seen,all=0,0
      Rig.view(angle,2*look.size) look:move(p)
      for side=0,1 do for _,q in ipairs{{1,2,3},{1,3,4},{0,1,4}} do
        local n=WING+side*8
        local a,b,c=at(n+q[1]) local d,e,f=at(n+q[2]) local g,h,i=at(n+q[3])
        d,e,f,g,h,i=d-a,e-b,f-c,g-a,h-b,i-c
        local x,y,z=e*i-f*h,f*g-d*i,d*h-e*g
        seen,all=seen+abs(z),all+sqrt(x*x+y*y+z*z)
      end end
      return seen/all
    end
    local least,where=1,'-'
    local function test(text,p) for _,a in ipairs{0,1,7} do local v=sail(a*pi/4,p) if v<least then least,where=v,text..' '..a end end end
    test('roar',play('roar',.5)) test('breath',pose{act='heavy',u=.5,k=1,hit=1}) test('glide',pose{air=1,glide=1})
    for i=0,11 do test('flight',pose{air=1,step=i/12}) test('run',pose{pace=1,run=1,step=i/12}) end
    show(name,'sail',least,where) check('the open wings of '..name..' from the front',least>.3,where..' '..least)
  end

  -- The piece of shell on the head ----------------------------------------------------
  do
    local look=figure'hatchling_bog'
    place(look,pose{extra=1}) check('a piece of shell on the head',Z[CAP]==1 and height(CAP)>height(SKULL)+3)
    place(look,pose{extra=0}) check('no shell',Z[CAP]==0)
    place(look,play('shake',.5,{extra=1})) check('a shake at rest keeps the shell',height(CAP)>height(SKULL)+2)
    -- A shake of the rules throws it off, and it lands on the ground behind the body.
    local far,last=0
    for i=0,60 do
      place(look,play('shake',i/60,{extra=1,free=true}))
      local x,y,z=at(CAP) if last then far=max(far,apart(x,y,z,last[1],last[2],last[3])) end last={x,y,z}
      if i==50 then show('cap',x,z) check('the shell lies on the ground',x<-3 and z<2 and z>.5,z) end
    end
    for _,id in ipairs(look.acts) do for i=0,20 do place(look,play(id,i/20,{extra=1})) check('the shell above the ground in '..id,height(CAP)>.8,height(CAP)) end end
    local young=figure'youngling_bog' place(young,pose{extra=1}) check('the second size has no shell',young.shapes>0 and Z[CAP]==0)
  end

  -- Movements in the game: 60 pictures in one second ---------------------------------
  local function creature(o) local e={x=300,y=300,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0,def={time=1.2}} for k,v in pairs(o or {}) do e[k]=v end return e end
  -- Return the nodes that carry a shape, without the fire, the smoke, the fly and the meat, which come and go.
  local loose={[FLAME]=true,[FLAME+1]=true,[FLAME+2]=true,[PUFF]=true,[PUFF+1]=true,[FLY]=true,[FOOD]=true}
  local function parts(look)
    local l,seen={},{}
    local function add(n) if not seen[n] and not (look.model=='hatchling' and loose[n]) then seen[n]=true l[#l+1]=n end end
    for i=0,look.limbCount-1 do add(look.limbs[i].n1) add(look.limbs[i].n2) end
    for i=0,look.eggCount-1 do add(look.eggs[i].n) end
    return l
  end
  -- Play a creature. each(e,frame) can change it before each picture. Return the longest way of a part between two pictures,
  -- in pixels at double size, and the name of the part.
  local function film(look,seconds,each,e)
    e=e or creature()
    local list,now,last=parts(look),e.now or 0,{}
    local far,which=0,0
    for f=0,floor(seconds*60) do
      now=now+1/60
      e.pose=max(0,(e.pose or 0)-1/60)
      each(e,f)
      local p=motion.update(e,look,now,48).pose
      place(look,p)
      for _,n in ipairs(list) do
        local t=last[n] or {}
        local x,y,z=at(n)
        local d=Z[n]>0 and t[4] and t[4]>0 and apart(x,y,z,t[1],t[2],t[3])*look.size*2 or 0
        if d>far then far,which=d,n end
        last[n]=t t[1],t[2],t[3],t[4]=x,y,z,Z[n]
      end
    end
    e.now=now
    return far,which
  end
  local function start(id,time) return function(e,f) if f==60 then e.poseId,e.poseT,e.pose=id,time,time end end end
  local times={play=3.6,roll=3.8,sneeze=2.6,leap=2.8,scratch=2.6,flutter=3.2,look=2.6,beg=3.4,sit=4.5,cheer=2,greet=2.4,roar=1.2,wake=2.4,sleep=4,eat=3,takeoff=1,land=1.2,shake=1.1,flinch=.4,heavy=1.2,hatch=4.4,knock=1.5}
  -- The limit is 80 pixels for every figure. A small body has lower limits, because its parts are close to each other.
  for name,limit in pairs{hatchling_fire=42,youngling_frost=64,dragon_egg_storm=40,dragon_mount_bog=80} do
    local look=figure(name)
    for _,id in ipairs(look.acts) do
      if not (id=='heavy' or look.model=='dragon_mount' and not (id=='greet' or id=='look' or id=='kneel' or id=='eat')) then
        local far,n=film(look,(times[id] or 1.6)+2,start(id,times[id] or 1.6))
        show(name,id,far,n)
        check(('the steps of %s in %s'):format(name,id),far<limit,far..' at '..n)
        if stays[id] then
          far,n=film(look,4,function(e,f) e.hold=f>30 and f<150 and id or nil end)
          show(name,'hold '..id,far,n)
          check(('the way into %s and out of it, %s'):format(id,name),far<limit*.6,far..' at '..n)
        end
      end
    end
  end
  for _,name in ipairs{'hatchling_storm','youngling_bog'} do
    local look=figure(name)
    local limit=name:match('^young') and 64 or 42
    -- It wakes from the pose of its sleep.
    check('the start of wake',look.joins.wake=='sleep' and look.held>.5)
    local n=draw(look,1,pose{act='sleep',u=1,k=1},old)
    draw(look,1,pose{act='wake',u=0,k=1,joined=true},out)
    check(name..' wakes up from its sleep',gap(out,old,n)<1.5,gap(out,old,n))
    for text,each in pairs{
      ['sleep and wake']=function(e,f) e.hold=f>20 and f<200 and 'sleep' or nil if f==200 then e.poseId,e.poseT,e.pose='wake',2.4,2.4 end end,
      ['a walk that stops for a movement']=function(e,f) if f<90 then e.x=e.x+1.4/60 end if f==84 then e.poseId,e.poseT,e.pose='greet',2.4,2.4 end end,
      ['a run that stops']=function(e,f) if f<90 then e.x=e.x+5/60 end end,
      ['a flight with a start and a landing']=function(e,f)
        if f==20 then e.poseId,e.poseT,e.pose='takeoff',1,1 end
        if f==44 then e.air=1 elseif f==200 then e.air=nil e.poseId,e.poseT,e.pose='land',1.2,1.2 end
        if e.air then e.air=e.air+1 e.x=e.x+4/60 end
      end,
      ['a flinch in its sleep']=function(e,f) e.hold=f>20 and f<150 and 'sleep' or nil if f==150 then e.poseId,e.poseT,e.pose='flinch',.4,.4 end end,
    } do
      local far,n=film(look,6,each)
      show(name,text,far,n)
      check(text..' of '..name,far<limit,far..' at '..n)
    end
  end

  -- A long movement shows 30 pictures in one second, so the player sees each beat of the small wings.
  for _,q in ipairs{{'hatchling_fire','flutter',3.2,30},{'youngling_bog','play',3.6,30},{'dragon_egg_frost','hatch',4.4,30},{'drake','look',3.2,22}} do
    local look=figure(q[1])
    local e,n,m,u,key=creature(),0,0,nil,nil
    motion.update(e,look,0,48)
    e.poseId,e.poseT,e.pose=q[2],q[3],q[3]
    for i=1,floor(q[3]*60) do
      e.pose=max(0,q[3]-i/60)
      local a=motion.update(e,look,i/60,48)
      if a.pose.u~=u then n,u=n+1,a.pose.u end
      if a.key~=key then m,key=m+1,a.key end
    end
    show(q[1],q[2],'steps',n/q[3],'pictures',m/q[3])
    check(('the steps of %s in %s'):format(q[1],q[2]),q[4]==30 and n/q[3]>28 and m/q[3]<34 or q[4]<30 and n/q[3]<q[4],n/q[3])
  end

  -- At rest it plays each 4 to 10 seconds, and it knows all of its ideas.
  for name,least in pairs{hatchling_fire=9,youngling_bog=9} do
    local look=figure(name)
    local e,now=creature(),0
    local begins,seen,kindsSeen,before={},{},0,nil
    for _=1,1200*60 do
      now=now+1/60
      local p=motion.update(e,look,now,48).pose
      if p.act and not before then
        begins[#begins+1]=now
        if not seen[p.act] then seen[p.act]=true kindsSeen=kindsSeen+1 end
      end
      before=p.act
    end
    local short,long=1e9,0
    for i=2,#begins do short,long=min(short,begins[i]-begins[i-1]),max(long,begins[i]-begins[i-1]) end
    show(name,'waits',short,long,#begins,kindsSeen)
    check(name..' plays each 4 to 10 seconds',short>=4 and long<=10.1,('%.1f to %.1f'):format(short,long))
    check(name..' knows many ideas',kindsSeen>=least,kindsSeen)
  end
  do
    -- A figure without a wait of its own keeps the long one.
    local look=figure'drake'
    local e,now,last,short=creature(),0,nil,1e9
    local before
    for _=1,600*60 do
      now=now+1/60
      local p=motion.update(e,look,now,48).pose
      if before and not p.act then last=now elseif p.act and not before and last then short=min(short,now-last) end
      before=p.act
    end
    show('the wait of a drake',short) check('another animal keeps its wait',look.m.wait==nil and short>5.9 and short<9,short)
  end

  -- The paws do not slide. In a run the way of a paw on the ground can be a little too long.
  for _,name in ipairs{'hatchling_fire','youngling_fire'} do
    local look=figure(name)
    for _,v in ipairs{.6,1.2,1.7,3.4,4.6,6.5} do
      local e=creature{x=0,y=0,fx=1,fy=0}
      local first,slide,stand,all={},0,0,0
      for i=0,360 do
        e.x=v*i/60
        local a=motion.update(e,look,i/60,192)
        if i>120 then
          place(look,a.pose)
          for l=0,3 do
            local x,_,z=at(PAW+l)
            x,all=x+e.x*motion.TILE,all+1
            if z<look.m.foot+.03 then stand=stand+1 first[l]=first[l] or x slide=max(slide,abs(x-first[l])) else first[l]=nil end
          end
        end
      end
      show(name,v,'slide',slide,'stands',stand/all)
      check(('the paws of %s at speed %.1f'):format(name,v),slide<(v<2 and .3 or 2.2) and stand>all*(v<2 and .4 or .02),slide)
    end
    -- In a turn on the spot, each paw stays on its place while the body turns above it.
    local e=creature{fx=1,fy=0}
    local first,slide,angle={},0,0
    for i=0,240 do
      angle=angle+4/60 e.fx,e.fy=(cos(angle)-sin(angle))/sqrt(2),(cos(angle)+sin(angle))/sqrt(2)
      local a=motion.update(e,look,i/60,192)
      if i>60 then
        place(look,a.pose)
        for l=0,3 do
          local x,y,z=at(PAW+l)
          x,y=x*cos(a.heading)+y*sin(a.heading),x*sin(a.heading)-y*cos(a.heading)
          if z<look.m.foot+.03 then first[l]=first[l] or {x,y} slide=max(slide,apart(x,y,0,first[l][1],first[l][2],0)) else first[l]=nil end
        end
      end
    end
    show(name,'turn',slide) check('the paws of '..name..' in a turn',slide<2.4,slide)
  end

  -- Closed eyes are lines. In a happy or a sleeping face their outer ends hang down, and in pain they rise.
  for _,name in ipairs{'hatchling_frost','youngling_fire'} do
    local look=figure(name)
    for _,q in ipairs{{'cheer',.2,-1},{'greet',.3,-1},{'roll',.4,-1},{'sleep',1,-1},{'eat',1,-1,.75},{'flinch',.5,1},{'shake',.5,1}} do
      place(look,pose{act=q[1],u=q[2],k=1,time=q[4] or 0})
      for e=0,1 do
        local d=1-2*e
        local m=N+SHUT*12+e*12
        -- The slope against the head, so that a head on its side has the same face.
        local h=N+SKULL*12
        local slope=d*(m[1]*h[2]+m[5]*h[6]+m[9]*h[10])
        check('the closed eyes of '..name..' in '..q[1],Z[SHUT+e]==1 and slope*q[3]>.1,slope)
      end
    end
  end

  -- The egg -----------------------------------------------------------------------------
  do
    local GLOW,SHELL,PIT,NOSE,CRACK,BAND=42,43,44,45,50,74
    -- SHELL is the cap, and its scales have the numbers from 84 to 89.
    for _,kind in ipairs(kinds) do
      local look=figure('dragon_egg_'..kind)
      local function state(extra,o) o=o or {} o.extra=extra place(look,pose(o)) end
      state(0) check('a closed egg',Z[GLOW]==0 and Z[CRACK]==0 and Z[PIT]==0 and Z[SKULL]==0 and Z[NOSE]==0)
      show('egg',height(SHELL)+3) check('an egg of 14 pixels',abs(height(SHELL)+3-14)<1,height(SHELL)+3)
      local dark,light=9,0
      for i=0,15 do state(1,{time=i/16}) dark,light=min(dark,Z[GLOW]),max(light,Z[GLOW]) end
      check('a warm egg with a light that beats',dark>.9 and light>dark+.03 and Z[CRACK]==0,light-dark)
      state(2) check('an egg with cracks',Z[GLOW]>0 and Z[CRACK]==1 and Z[CRACK+1]==1 and Z[PIT]==0)
      state(3) check('an open shell',Z[GLOW]==0 and Z[CRACK]==0 and Z[PIT]==1 and Z[SKULL]==0)
      local down=0 for i=0,7 do if height(BAND+i)<2 then down=down+1 end end check('scales in the straw',down==5,down)
      -- The young dragon has the cap on its head, so the open shell does not show a second one.
      check('one cap',Z[SHELL]==0 and Z[84]==0 and Z[89]==0)
      state(2,{act='hatch',u=.99,k=.3}) check('the cap goes down with the head',Z[SHELL]>0 and height(SHELL)>height(SKULL)+3)
      state(2,{fall=1}) check('the cap of a broken egg lies in the straw',Z[SHELL]==1 and height(SHELL)<4)
      -- The nose comes first, then the head with the cap on it.
      local first,head,paws=nil,nil,nil
      for i=0,99 do
        state(2,{act='hatch',u=i/100,k=1})
        if Z[NOSE]>0 then first=first or i end if Z[SKULL]>0 then head=head or i end if Z[48]>0 then paws=paws or i end
        if head then check('only one head',Z[NOSE]==0) end
      end
      show('hatch',first,head,paws) check('the order of a hatch',first and head and paws and first<head and head<paws and first>25 and head<62,first)
      local x,y,z=at(SKULL) local a,b,c=at(SHELL)
      check('the shell on the head at the end of the hatch',c>z+3 and apart(x,y,0,a,b,0)<3 and z>9,c-z)
      -- The rules can change the state at any moment of the hatch, and the picture stays the same.
      for i=0,20 do for _,q in ipairs{{2,3},i>10 and {0,3} or {2,3}} do
        local n=draw(look,1,pose{act='hatch',u=i/21,k=1,extra=q[1]},old)
        check('the state in a hatch',draw(look,1,pose{act='hatch',u=i/21,k=1,extra=q[2]},out)==n and gap(out,old,n)<.01,i)
      end end
      -- The best side of the shell looks at the camera from all directions.
      local n=draw(look,0,pose{time=1},old)
      for a=1,7 do draw(look,a*pi/4,pose{time=1},out) check('the front of an egg',gap(out,old,n)<.1,gap(out,old,n)) end
    end
    local look=figure'dragon_egg'
    check('an egg without a kind has no young dragon',not look.m.young and look.shapes<figure'dragon_egg_fire'.shapes-20)
    place(look,pose{act='hatch',u=.9,k=1}) check('an egg without a kind opens and is empty',Z[SHELL]==1 and height(SHELL)<4 and Z[PIT]==1)
  end
  do
    -- The light on the ground. The rules ask the body plan for it in the moment scene, so each state and each movement has its own.
    -- Return the smallest and the largest light of a creature in the given seconds, and the time of the largest one.
    local function shine(name,extra,act,time,body)
      local look=figure(name)
      local e={x=0,y=0,z=0,fx=1,fy=0,cool=0,def={},extra=extra,body=body,poseId=act,poseT=act and time or nil,pose=act and time or nil}
      local least,most,when=1e9,0,nil
      motion.update(e,look,0,64)
      e.figure.wait=1e9
      for i=1,floor(time*60) do
        if e.pose then e.pose=max(0,e.pose-1/60) end
        motion.update(e,look,i/60,64)
        local l=models[look.model].light(e)
        local v=l and l[4] or 0
        least=min(least,v) if v>most then most,when=v,i/60/time end
        if l then check('the light of '..name,l[1]<256 and l[2]<256 and l[3]<256 and l[1]+l[2]+l[3]>300) end
      end
      return least,most,when
    end
    for _,kind in ipairs(kinds) do
      local egg='dragon_egg_'..kind
      local _,closed=shine(egg,0,nil,3) local _,open=shine(egg,3,nil,3) local _,fallen=shine(egg,2,nil,3,true)
      check('no light from a closed, an open or a fallen egg',closed==0 and open==0 and fallen==0)
      local a,b=shine(egg,1,nil,3) local c,d=shine(egg,2,nil,3)
      show('light',a,b,c,d) check('the light of a warm egg beats',a>12 and b>a+5 and b<=26 and c>a+4 and d<=26,a)
      local _,burst,when=shine(egg,2,'hatch',4.4)
      show('light of a hatch',burst,when) check('light bursts out of the shell',burst>38 and burst<50 and when>.54 and when<.59,burst)
      for _,name in ipairs{'hatchling_','youngling_'} do
        local _,most,at=shine(name..kind,0,'sneeze',2.6)
        local _,none=shine(name..kind,0,'roar',1.2)
        check('the light of a sneeze',most>45 and most<=60 and at>.36 and at<.44 and none==0,most)
      end
    end
  end

  -- The grown one -----------------------------------------------------------------------
  local TOES=dragon.toes
  for _,kind in ipairs(kinds) do
    local name='dragon_mount_'..kind
    local look=figure(name)
    -- The body of the plan dragon moves in the same way. Only greet is new.
    local plain=models.look('dragon',cast[name].o)
    local save=ffi.new('float[?]',192*12)
    for _,id in ipairs(models.dragon.acts) do for air=0,1 do
      local d=0
      for i=0,6 do
        local w,h,f=motion.blow(i*.2,.7,.55,.13,.4)
        local p=pose{act=id,u=i/6,k=1,at=.5,wind=w,hit=h,follow=f,time=i/2,air=air}
        place(plain,p) ffi.copy(save,N,ffi.sizeof(save)) place(look,p)
        for j=0,(TAIL+10)*12-1 do d=max(d,abs(save[j]-N[j])) end
      end
      check('the movement '..id..' of '..name,d<.001,d)
    end end
    -- Its feet are pale, its eyes have a light, and it has two claws for each foot.
    local paws,claws,eyes=0,0,0
    for i=0,look.eggCount-1 do local q=look.eggs[i] if q.n>=TOES and q.n<TOES+4 and q.r*65536+q.g*256+q.b==cast[name].o.belly then paws=paws+1 end end
    for i=0,look.limbCount-1 do local q=look.limbs[i] if q.n1>=TOES and q.n1<TOES+4 and q.n2==q.n1 then claws=claws+1 end end
    for i=0,look.dotCount-1 do if look.dots[i].n==dragon.eyes then eyes=eyes+1 end end
    check('the paws and the eyes of '..name,paws==4 and claws==8 and eyes==6,('%d %d %d'):format(paws,claws,eyes))
  end
  do
    local look=figure'dragon_mount_fire'
    -- A trot: the feet of a diagonal leave the ground together.
    local same,other=0,0
    for i=0,31 do
      place(look,pose{step=i/32,pace=1,run=1})
      local a,b,c,d=height(TOES),height(TOES+1),height(TOES+2),height(TOES+3)
      same,other=max(same,abs(a-d),abs(b-c)),max(other,abs(a-c),abs(b-d))
    end
    show('trot',same,other) check('a trot',same<2.2 and other>2.4,same)
    -- The greeting: the neck comes down to the hands of the hero, and the front legs bend. It is over at the end.
    place(look,pose()) local top,body=height(SKULL-1),height(dragon.body)
    place(look,pose{act='greet',u=.5,k=1}) show('greet',top,height(dragon.skull),body-height(dragon.body))
    check('the greeting of the grown one',height(dragon.skull)<top*.72 and height(dragon.skull)>5 and height(dragon.body)<body-1 and Z[dragon.eyes]==0)
    place(look,pose{act='greet',u=.9,k=1}) check('it looks at the hero',Z[dragon.eyes]==1)
  end

  -- The hero on its back ------------------------------------------------------------------
  local gear={
    robe={body={id='robe'},head={id='hat'},weapon={id='staff'}},
    plate={body={id='plate',mat='silver'},head={id='greathelm',mat='silver'},weapon={id='longsword',mat='ember'},shield={id='kite'},cloak={id='cloak'}},
    bow={body={id='leather'},head={id='hood'},weapon={id='longbow'},cloak={id='cloak'}},
    -- The gear with the most shapes.
    full={body={id='robe'},head={id='helm'},weapon={id='reaver',mat='ember',marks={fire=10}},shield={id='kite'},cloak={id='cloak'},charm={id='charm'},ring={id='ring'}},
  }
  local function rider(name,mount)
    local o=hero.options({hero=true,style={skin=1,cut=2,hair=3,shirt=2},gear=gear[name]})
    o.mount=cast.mounts[mount]
    return models.look('human',o)
  end
  for _,kind in ipairs(kinds) do
    local mount='dragon_mount_'..kind
    for name in pairs(gear) do
      local look=rider(name,mount)
      local where=name..' on '..mount
      show(where,look.shapes,#look.acts)
      -- A knight in full plate already has more than 340 shapes on a drake. The grown one never needs more than a drake.
      local most=name=='full' and 340 or max(340,rider(name,'drake').shapes)
      check('shapes of '..where,look.shapes<=most,look.shapes..' of '..most)
      check('number of movements of '..where,#look.acts<=38 and look.acts.greet>look.acts.own,#look.acts)
      local good,why=true
      local function test(p) for a=0,7 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end end
      for _,id in ipairs(look.acts) do for air=0,1 do for i=0,4 do test(pose{act=id,u=i/4*.99,k=1,air=air,wind=i<2 and 1 or 0,hit=i==2 and 1 or 0,follow=i>2 and .5 or 0,time=i*.7}) end end end
      for bank=-1,1 do test(pose{air=1,glide=1,bank=bank}) end
      for i=0,7 do test(pose{pace=1,run=2,step=i/8}) test(pose{pace=1,run=1,step=i/8}) test(pose{air=1,step=i/8}) end
      check('the pictures of '..where,good,why)
    end
  end
  do
    -- Below its rider the body stands, and the head comes back to his leg, on the side that the player sees.
    local look=models.look('dragon_mount',cast.mounts.dragon_mount_storm)
    local seat=look.m.seat
    place(look,pose{ride=true}) local body=height(dragon.body)
    for side=0,1 do
      place(look,pose{act='greet',u=.5,k=1,ride=true},side==1)
      local x,y,z=at(dragon.skull,5) local a,_,c=at(seat[1],seat[2],seat[3],seat[4])
      show('greet below a rider',x-a,y,z-c)
      y=side==1 and -y or y
      check('a greeting below a rider',abs(x-a)<5 and y>6 and y<11.5 and abs(z-c)<5 and abs(height(dragon.body)-body)<.6,('%.1f %.1f %.1f'):format(x-a,y,z-c))
    end
    -- A dragon that the hero raised needs no reins.
    local reins=0 for i=0,look.limbCount-1 do if look.limbs[i].n1>=94 then reins=reins+1 end end check('no reins',reins==0)
    check('the saddle',look.shapes>=150 and look.shapes<=156,look.shapes)
  end
end
return T

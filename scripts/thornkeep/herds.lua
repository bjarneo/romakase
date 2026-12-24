-- The rules test of the bodies from the plain and the mire: the pictures of each movement, the feet, the way into a pose and out of
-- it, and the parts that the rules use, such as the tongue of a giant frog.
local T={}
-- The most shapes of each look. A centaur has the trunk of a person on the body of a horse, and a rider comes with the mount.
local most={centaur_spear=170,centaur_bow=170,centaur_mare=170,centaur_chief=170,centaur_foal=170,ridge_lizard=140,reed_rider=260,
  crocodile=90,crocodile_old=140,giant_frog=90,hyena=90,hyena_matron=90,bison=90,antelope=90,gull=90,crow=90,vulture=90,owl=90,rooster=90,
  marsh_heron=90,scorpion_queen=140,beetle=90,beetle_copper=90,beetle_blight=90}
function T.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end

function T.test(kit)
  local check=kit.check
  local ffi=require 'ffi'
  local models,cast,motion,Rig,hero=require 'models',require 'cast',require 'motion',require 'rig',require 'hero'
  local abs,max,min,floor,sqrt,pi,sin,cos,acos=math.abs,math.max,math.min,math.floor,math.sqrt,math.pi,math.sin,math.cos,math.acos
  local N,Z=Rig.N,Rig.Z
  local TILE,TAU=motion.TILE,2*pi
  local out,old=ffi.new('tk_shape[?]',1024),ffi.new('tk_shape[?]',1024)
  local fields={'ax','ay','az','aw','bx','by','bz','bw','cx','cy','cz','cw'}
  local numbers,FLOATS=ffi.cast('float*',out),ffi.sizeof('tk_shape')/4
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,cast=0,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0,turn=0,hop=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local looks={}
  local function get(name) looks[name]=looks[name] or models.look(cast[name].model,cast[name].o) return looks[name] end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(look,angle,p,to) ffi.fill(to,ffi.sizeof(to)) return models.trace(look,angle,p,to,0) end
  local function gap(a,b,n) local d=0 for i=0,n-1 do for _,k in ipairs(fields) do d=max(d,abs(a[i][k]-b[i][k])) end end return d end
  -- The place of a point on a node in the axes of the ground: forward, to the left and up, in units of the model.
  local function place(n,x,y,z)
    local m,k=N+n*12,N[0]^2+N[4]^2+N[8]^2
    x,y,z=x or 0,y or 0,z or 0
    local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3]-N[3],m[4]*x+m[5]*y+m[6]*z+m[7]-N[7],m[8]*x+m[9]*y+m[10]*z+m[11]-N[11]
    return (N[0]*a+N[4]*b+N[8]*c)/k,(N[1]*a+N[5]*b+N[9]*c)/k,(N[2]*a+N[6]*b+N[10]*c)/k
  end
  local function move(look,p) Rig.view(0,2*look.size) look:move(p) end
  local function height(n) local _,_,z=place(n) return z end
  -- Return true when the picture and its depth stay inside the limits, and all numbers are numbers.
  local function fits(look,p,angle)
    local n=draw(look,angle,p,out)
    local x0,y0,x1,y1=Rig.bounds()
    if not (x1-x0<=1004 and y1-y0<=492) then return false,'picture '..(x1-x0)..' by '..(y1-y0) end
    for j=0,n-1 do
      local q=out[j]
      -- The numbers of a shape stand in the order of fields. The comparison is also false for a number that is not a number.
      for k=j*FLOATS,j*FLOATS+11 do if not (abs(numbers[k])<=1e6) then return false,'number '..fields[k%FLOATS+1] end end
      local kind=floor(q.a/32)
      local d=kind==0 and max(abs(q.az)+q.aw,abs(q.bz)+q.bw) or kind==1 and abs(q.az)+sqrt(q.cy) or kind==3 and abs(q.bx) or max(abs(q.bz),abs(q.bw),abs(q.cy))
      if d>250 then return false,'depth '..d end
    end
    return true
  end

  -- The movements of the design --------------------------------------------------
  local needs={
    centaur={'scrape','charge','heavy','sweep','rear','kick','throw','drink','sway','cheer','greet','sit','roar','flinch','look'},
    ridge_lizard={'stomp','ram','charge','fan','roar','flinch','leap','sleep','drink','look','shake'},
    reedfolk={'roar','flinch','heavy','throw'},ashkai={'roar','flinch','heavy','sweep','throw','rope'},
    crocodile={'lurk','leap','heavy','roll','sweep','gape','roar','flinch'},
    giant_frog={'tongue','swallow','leap','swell','lurk','heavy','flinch','roar'},
    hyena={'laugh','bite','leap','circle','heavy','howl','roar','flinch','dig'},
    bison={'heavy','charge','roar','flinch','graze'},antelope={'leap','stott','flinch','graze'},
    fowl={'crow','feed','hop','call','peck','preen','look','heavy','roar','flinch'},heron={'stand','fish','peck','preen','look','heavy','roar','flinch'},
    spider={'heavy','sweep','burrow','roar','flinch','leap'},beetle={'heavy','burrow','leap','roar','flinch','snap'}}
  local names={}
  for name in pairs(most) do names[#names+1]=name end
  table.sort(names)
  for _,name in ipairs(names) do
    local look,plan=get(name),cast[name].model
    check('shapes of '..name,look.shapes-(look.m.face or 0)<=most[name],look.shapes)
    if models.trunks then check('the shadow of '..name..' follows the body',models.trunks[look.mount and cast[name].o.mount.model or plan]) end
    for _,id in ipairs(needs[plan]) do check(name..' knows '..id,look.acts[id]) end
    check('movements of '..name,#look.acts<=38 and (look.mount or #look.acts<=20),#look.acts)
    if not look.mount then check(name..' has small movements',#(look.idle or {})>=(plan=='fowl' and look.m.fly and 1 or plan=='spider' and 2 or 3)) end
    for _,q in ipairs(look.idle or {}) do
      check('a small movement of '..name,look.acts[q[1]] and q[2]>0)
      if q[3] then
        -- The body stands still between these two parts of the movement, so the game needs no new pictures there.
        local n=draw(look,1,pose{act=q[1],u=q[3],k=1,time=1.25},old)
        for i=1,4 do draw(look,1,pose{act=q[1],u=q[3]+(q[4]-q[3])*i/4,k=1,time=1.25},out) check(name..' stands still in '..q[1],gap(out,old,n)<.05,gap(out,old,n)) end
      end
    end
    -- 15 moments and 8 directions for each movement, with a blow and without one.
    for _,id in ipairs(look.acts) do
      local good,why=true
      for i=0,14 do
        local u=i/14
        local w,h,f=motion.blow(u*1.4,.7,.55,.13,.4)
        for kind=1,2 do
          local p=pose{act=id,u=i==14 and 1 or u,k=min(1,.4+i*.2),at=.5,free=kind==2,wind=kind==1 and w or 0,hit=kind==1 and h or 0,follow=kind==1 and f or 0,time=i*.37%4,far=i%3>0 and i%3*1.7 or nil,which=i%3,hop=i>4 and i<8 and 1 or 0}
          for a=(kind+i)%2,7,2 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
        end
      end
      check('the pictures of '..name..' '..id,good,why)
      -- Without a weight, a movement leaves the normal pose alone. A bird at rest turns its head with the slow clock, but not at 0.
      local time=plan=='fowl' and 0 or .5
      local n=draw(look,1,pose{act=id,u=.5,time=time},out)
      draw(look,1,pose{time=time},old)
      check('the end of '..name..' '..id,gap(out,old,n)<.01,gap(out,old,n))
      -- Each movement shows.
      local moves=0
      for i=1,9 do
        local w,h,f=motion.blow(i*.14,.7,.55,.13,.4)
        n=draw(look,0,pose{act=id,u=i/10,k=1,at=.5,wind=w,hit=h,follow=f},out)
        draw(look,0,pose(),old)
        moves=max(moves,gap(out,old,n))
      end
      check(name..' moves in '..id,moves>3.5,moves)
    end
    local good,why=true
    for i=0,16 do
      for _,p in ipairs{pose{fall=i/16},pose{step=i/16,pace=1.15},pose{step=i/16,pace=1.15,run=1},pose{step=i/16,pace=1.15,run=2},pose{step=i/16,pace=1,turn=pi/2},pose{time=i/4},
        pose{step=i/16,air=1,time=i/4},pose{step=i/16,air=1,glide=1,bank=1}} do
        for a=i%2,7,2 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
      end
    end
    check('the walk, the flight and the fall of '..name,good,why)
  end

  -- The ground --------------------------------------------------------------------------
  -- Return how far the lowest shape of a look is below the ground, in pixels at scale 1. The third column of the node 0
  -- points up. An owl has its place in the air, so the test leaves it out.
  local function below(look,p)
    Rig.view(0,look.size) look:move(p)
    local k=1/look.size
    local ux,uy,uz=N[2]*k,N[6]*k,N[10]*k
    local least,part=99
    local function up(m,x,y,z) return (m[0]*x+m[1]*y+m[2]*z+m[3]-N[3])*ux+(m[4]*x+m[5]*y+m[6]*z+m[7]-N[7])*uy+(m[8]*x+m[9]*y+m[10]*z+m[11]-N[11])*uz end
    for i=0,look.limbCount-1 do
      local q=look.limbs[i]
      local a,b=Z[q.n1],Z[q.n2]
      if a>0 and b>0 then
        local h=min(up(N+q.n1*12,q.x1,q.y1,q.z1)-q.r1*a*look.size,up(N+q.n2*12,q.x2,q.y2,q.z2)-q.r2*b*look.size)
        if h<least then least,part=h,'the node '..q.n2 end
      end
    end
    for i=0,look.eggCount-1 do
      local q=look.eggs[i]
      if Z[q.n]>0 then
        local m=N+q.n*12
        local a,b,c=(m[0]*ux+m[4]*uy+m[8]*uz)*q.rx,(m[1]*ux+m[5]*uy+m[9]*uz)*q.ry,(m[2]*ux+m[6]*uy+m[10]*uz)*q.rz
        local h=up(m,q.x,q.y,q.z)-sqrt(a*a+b*b+c*c)*Z[q.n]
        if h<least then least,part=h,'the node '..q.n end
      end
    end
    return least,part
  end
  -- These movements go under the ground or the water. The heron strikes a fish below its feet.
  local under={lurk=true,burrow=true,dive=true,fish=true}
  for _,name in ipairs(names) do
    local look=get(name)
    if not look.mount and name~='owl' then
      local least,where=99,''
      local function test(text,p) local h,part=below(look,p) if h<least then least,where=h,text..' '..part end end
      for i=0,20 do
        local u=i/20
        local w,h,f=motion.blow(u*1.4,.7,.55,.13,.4)
        test('fall',pose{fall=u}) test('blow',pose{wind=w,hit=h,follow=f})
        for run=0,2 do test('gait '..run,pose{step=u,pace=1,run=run}) end
        for _,id in ipairs(look.acts) do if not under[id] then
          test(id,pose{act=id,u=u*.99,k=min(1,u*8,(1-u)*8),at=.5,time=u*2,wind=w,hit=h,follow=f}) test(id,pose{act=id,u=1,k=1,time=u*2})
        end end
      end
      -- A scorpion keeps the poses of the plan spider.
      check('no part of '..name..' goes into the ground',least>(name=='scorpion_queen' and -9 or -4.4),('%s %.1f'):format(where,least))
    end
  end

  -- The movements in the game: 60 pictures in one second ------------------------------
  -- Play a movement from rest to rest. A hold stays for one second. Return the largest step of a part between two pictures, in pixels
  -- at double size, apart from the moment of a blow and of a jump.
  local function play(name,id,time,at,before)
    local look=get(name)
    local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0,hold=before,air=look.m.fly and 60 or nil}
    local now,last,jump,where=0,{},0,''
    motion.update(e,look,now,64)
    for _=1,90 do now=now+1/60 motion.update(e,look,now,64) end
    if time then e.hold,e.poseId,e.poseT,e.pose,e.poseAt=nil,id,time,time,at else e.hold=id end
    local hops=id=='leap' or id=='stott' or id=='hop'
    for f=1,(time or 1.4)*60+50 do
      now=now+1/60
      if time then e.pose=max(0,e.pose-1/60) elseif f==72 then e.hold=nil end
      if hops and at then local v=(f/60-at+.3)/.3 e.hop=v>0 and v<1 and 60*v*(1-v) or 0 end
      local a=motion.update(e,look,now,64)
      Rig.view(a.angle,2*look.size) look:move(a.pose)
      local quiet=not at or abs(f/60-at)>.2 and not (hops and f/60>at-.5 and f/60<at+.2)
      for n=1,189 do
        local x,y,q=N[n*12+3],N[n*12+7],last[n]
        if q then
          if quiet and Z[n]>.3 and q[3]>.3 then local d=sqrt((x-q[1])^2+(y-q[2])^2) if d>jump then jump,where=d,id..' node '..n..' at '..f end end
          q[1],q[2],q[3]=x,y,Z[n]
        else last[n]={x,y,Z[n]} end
      end
    end
    return jump,where
  end
  for _,name in ipairs(names) do
    local look=get(name)
    local far,where=0,''
    local function test(...) local d,text=play(name,...) if d>far then far,where=d,text end end
    if not look.mount then
      for _,id in ipairs(look.acts) do test(id,1.6,.8) test(id,1.4) test(id) end
      check('no part of '..name..' jumps',far<80,('%s %.0f'):format(where,far))
    end
  end

  -- The way of the feet: a foot that stands stays in its place while the body moves on. The feet of a pair hold the left side first.
  local feet={centaur={46,47,48,49},hyena={16,17,18,19},bison={16,17,18,19},antelope={16,17,18,19},ridge_lizard={16,17},crocodile={16,17,18,19},
    giant_frog={17,18,23,24},fowl={30,31},heron={30,31},beetle={41,42,43,45,46,47},spider={40,41,42,43,44,45,46,47}}
  -- A pace of the game, in tiles a second: a walk, a trot and a run. A gull and a rooster do not run faster than their steps allow.
  local paces={fowl={.6,1.4,2.6},heron={.6,1.4,3.2}}
  for _,name in ipairs(names) do
    local look,list=get(name),feet[cast[name].model]
    if list and not look.m.fly then
      for _,v in ipairs(paces[cast[name].model] or {.7,2,3.8}) do
        local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
        local rows,low,step={},{},0
        local last={}
        for i=0,300 do
          local d=v*i/60
          e.x,e.y=d*e.fx,d*e.fy
          local a=motion.update(e,look,i/60,64)
          if i>120 then
            Rig.view(0,2*look.size) look:move(a.pose)
            local r={}
            for j,n in ipairs(list) do
              local x,y,z=place(n)
              r[j]={x+d*TILE/look.size,y,z}
              low[j]=min(low[j] or 99,z)
            end
            -- No part jumps in a gait.
            for n=1,60 do
              local x,y=N[n*12+3],N[n*12+7]
              if last[n] and last[n][3]>.3 and Z[n]>.3 then step=max(step,sqrt((x-last[n][1])^2+(y-last[n][2])^2)) end
              last[n]={x,y,Z[n]}
            end
            rows[#rows+1]=r
          end
        end
        local slide,stand,first=0,0,{}
        for _,r in ipairs(rows) do for j,q in ipairs(r) do
          if q[3]<low[j]+.12 then
            stand=stand+1
            first[j]=first[j] or q
            slide=max(slide,sqrt((q[1]-first[j][1])^2+(q[2]-first[j][2])^2)*look.size)
          else first[j]=nil end
        end end
        check(name..' does not slide at '..v,slide<2.4 and stand>#rows*#list*.12,('%.2f of %d'):format(slide,stand))
        check('no part of '..name..' jumps at the speed '..v,step<40,step)
      end
    end
  end

  -- A pose that joins the one before it --------------------------------------------------
  -- A hunter in the water comes out of the pose in which it waits.
  for _,name in ipairs{'crocodile','crocodile_old','giant_frog'} do
    local look=get(name)
    local far,where=play(name,'leap',1.4,.7,'lurk')
    check(name..' leaps from the water without a jump',far<80,where)
    move(look,pose{act='lurk',u=1,k=1})
    local eyes,back=height(name=='giant_frog' and 9 or 38),height(1)
    move(look,pose())
    check(name..' lies low in the water',eyes<4.5 and back<2 and eyes<height(name=='giant_frog' and 9 or 38)*.6,eyes)
    local p=pose{act='lurk',u=1,k=1}
    local n,all=draw(look,7,p,out),draw(look,7,pose(),old)
    check('the most of '..name..' is under the water',n<all*.6 and p.under>.7,('%d of %d'):format(n,all))
    -- The legs go into the body before the body gets smaller. If they do not, the picture shows thin bones on the way down.
    local first,last,thin=name=='giant_frog' and 11 or 8,name=='giant_frog' and 24 or 19,0
    for i=0,40 do
      move(look,pose{act='lurk',u=1,k=i/40})
      if Z[1]<.95 then for n=first,last do thin=max(thin,Z[n]) end end
    end
    check(name..' folds its legs before its body goes under',thin<.05,thin)
  end

  -- What the rules use -------------------------------------------------------------------
  do -- Centaurs. The human plan uses the nodes 1 to 21, and the horse stands on 31 to 54.
    local HIP,CHEST,TOOL,TRUNK,FRONT,PAW=1,3,18,31,33,46
    local spear,chief=get('centaur_spear'),get('centaur_chief')
    check('the chief is 1.2 times as large',abs(chief.size/spear.size-1.2)<.001,chief.size/spear.size)
    do -- The skull hangs before the belly of the chief, where no arm hides it, and it stays there when he falls.
      local HANG=83
      for k=0,4 do
        move(chief,pose{fall=k/4,time=.3})
        local v,h=N+HANG*12,N+HIP*12
        local x=(h[0]*(v[3]-h[3])+h[4]*(v[7]-h[7])+h[8]*(v[11]-h[11]))/(h[0]^2+h[4]^2+h[8]^2)
        check('the skull of the chief hangs before the belly',x>4.5 and height(HANG)>1.8,('%.1f %.1f'):format(x,height(HANG)))
      end
    end
    for _,name in ipairs{'centaur_spear','centaur_bow','centaur_mare','centaur_chief','centaur_foal'} do
      local look=get(name)
      -- The way from the middle of the horse to the waist and to the chest, in the axes of the front part of the horse
      local function waist()
        local f,h=N+FRONT*12,N+HIP*12
        local x,y,z=h[3]-f[3],h[7]-f[7],h[11]-f[11]
        local k=f[0]^2+f[4]^2+f[8]^2
        return (f[0]*x+f[4]*y+f[8]*z)/k,(f[1]*x+f[5]*y+f[9]*z)/k,(f[2]*x+f[6]*y+f[10]*z)/k
      end
      move(look,pose())
      local x0,y0,z0=waist()
      local worst,where=0
      local function test(text,p)
        move(look,p)
        local x,y,z=waist()
        local d=sqrt((x-x0)^2+(y-y0)^2+(z-z0)^2)
        if d>worst then worst,where=d,text end
      end
      for i=0,16 do
        local w,h,f=motion.blow(i/16*1.4,.7,.55,.13,.4)
        for run=0,2 do test('gait '..run,pose{step=i/16,pace=1.15,run=run}) end
        test('blow',pose{wind=w,hit=h,follow=f}) test('fall',pose{fall=i/16})
        for _,id in ipairs(look.acts) do test(id,pose{act=id,u=i/16,k=1,at=.5,time=i/4,wind=w,hit=h,follow=f}) test(id,pose{act=id,u=1,k=1,time=i/4}) end
      end
      check('the waist of '..name..' stays on the horse',worst<4.2,('%s %.1f'):format(where or '',worst))
      -- The trunk stays calm above the wild legs.
      local low,high,paws,top=99,-99,99,-99
      for i=0,31 do
        move(look,pose{step=i/32,pace=1.15,run=2})
        local a,b=height(CHEST),height(PAW+3) low,high,paws,top=min(low,a),max(high,a),min(paws,b),max(top,b)
      end
      check('the trunk of '..name..' is calm in a gallop',high-low<(top-paws)*.62,('%.1f of %.1f'):format(high-low,top-paws))
      -- One hoof scrapes three times.
      local strokes,before,way=0
      for i=0,60 do
        move(look,pose{act='scrape',u=i/60,k=1})
        local most=0
        for l=0,3 do local x=place(PAW+l) most=l==0 and x or most end
        local x=place(PAW+2) local x2=place(PAW+3)
        local v=x+x2
        if before then local s=v-before if s<-.35 and way~=-1 then strokes,way=strokes+1,-1 elseif s>.35 then way=1 end end
        before=v
      end
      check(name..' scrapes three times',strokes>=3 and strokes<=4,strokes)
    end
    -- The person can bring hair and cloth that hang free. Air and wind move them, but no part of the horse. The roots of the hair
    -- stay at the head, also when a movement turns the head after the plan of the person.
    for _,name in ipairs{'centaur_spear','centaur_bow','centaur_mare','centaur_chief','centaur_foal'} do
      local look=get(name)
      local still,moved,loose={},0,0
      for _,id in ipairs{'rest','charge','sway','drink','roar','shake'} do for i=0,4 do
        local act=id~='rest' and id or nil
        local function state(air) return pose{act=act,u=i/4,k=act and 1 or 0,step=i/5,pace=1,run=1,time=i,flow=air,swing=air,gust=air,flap=air*.4} end
        move(look,state(0)) for n=TRUNK*12,(TRUNK+24)*12-1 do still[n]=N[n] end
        move(look,state(1)) for n=TRUNK*12,(TRUNK+24)*12-1 do moved=max(moved,abs(N[n]-still[n])) end
        for _,q in ipairs(look.m.man.m.tails or {}) do
          local x,y,z=place(q.node,q.x,q.y,q.z)
          local a,b,c=place(q.n)
          loose=max(loose,abs(x-a),abs(y-b),abs(z-c))
        end
      end end
      check('the hair of '..name..' does not move the horse',moved<.001,moved)
      check('the hair of '..name..' stays at the head',loose<.05,loose)
    end
    -- From the front, the trunk does not hide the horse of a centaur: the croup is beside it, and the trunk looks ahead.
    for _,name in ipairs{'centaur_spear','centaur_bow','centaur_mare','centaur_chief','centaur_foal'} do
      local look=get(name)
      local function croup(p) Rig.view(0,2*look.size) look:move(p) local t,h,c=N+(TRUNK+1)*12,N+HIP*12,N+CHEST*12 return abs(t[3]-h[3])/look.size,c[0]/sqrt(c[0]^2+c[4]^2+c[8]^2) end
      local away,turn=croup(pose()) local far,round=croup(pose{pace=1,run=1,step=.2})
      check('the horse of '..name..' shows from the front',away>11 and far>6 and abs(turn)<.3 and abs(round)<.4,('%.1f %.2f %.1f %.2f'):format(away,turn,far,round))
    end
    -- No point of a weapon goes into the ground, and in a charge the spear points ahead.
    for _,name in ipairs{'centaur_spear','centaur_chief'} do
      local look=get(name)
      local least,where=99
      for i=0,16 do for run=0,2 do for _,id in ipairs{'charge','rest'} do
        move(look,pose{act=id~='rest' and id or nil,u=1,k=id=='rest' and 0 or 1,step=i/16,pace=1.15,run=run})
        local _,_,z=place(TOOL,look.m.tip,0,0)
        if z<least then least,where=z,id..' '..run end
      end end end
      check('the weapon of '..name..' stays above the ground',least>-.4,('%s %.1f'):format(where,least))
    end
    -- The game asks the look of an archer for the look of its arrow.
    for _,name in ipairs{'centaur_bow','centaur_mare'} do
      local look=get(name)
      local ok,arrow=pcall(hero.arrow,{source={look=look}})
      check('the arrow of '..name,ok and arrow and arrow.shapes>0,arrow)
      check('a pose of '..name..' that stays takes half a second',look.held==.5,look.held)
    end
    move(spear,pose{act='charge',u=1,k=1,step=.3,pace=1.15,run=2})
    local x,y,z=place(TOOL,spear.m.tip,0,0)
    local a,b,c=place(TOOL)
    check('the spear points ahead in a charge',x-a>12 and x-a>2*abs(z-c) and x-a>2*abs(y-b),('%.1f %.1f %.1f'):format(x-a,y-b,z-c))
  end
  do -- The tongue of the frog reaches the foe, and it holds what the rules give it.
    local TIP=27
    local look=get('giant_frog')
    local unit=TILE/look.size
    for _,far in ipairs{1.5,2.5,4} do
      move(look,pose{act='tongue',u=.5,k=1,at=.5,wind=0,hit=1,follow=0,far=far})
      local x=place(TIP)
      check('the tongue reaches '..far..' tiles',Z[TIP]>.9 and abs(x+3-far*unit)<2,x/unit)
    end
    local e={2.5,-1.2}
    move(look,pose{act='tongue',u=.5,k=1,at=.5,hit=1,goal=e})
    local x,y=place(TIP)
    check('the tongue goes to its goal',abs(x-2.5*unit)<1 and abs(y+1.2*unit)<1,('%.1f %.1f'):format(x/unit,y/unit))
    -- The prey comes nearer, so the rules move the goal while the tongue comes back.
    e[1],e[2]=1.5,-.4
    move(look,pose{act='tongue',u=.7,k=1,at=.5,follow=.5,goal=e,extra=1})
    x,y=place(TIP)
    check('the tongue holds the prey',abs(x-1.5*unit)<1 and abs(y+.4*unit)<1,('%.1f %.1f'):format(x/unit,y/unit))
    move(look,pose()) check('the tongue is in the mouth at rest',Z[TIP]==0)
  end
  do -- A crocodile turns around its own axis two times, and its belly shows two times.
    local look=get('crocodile')
    local turns,over=0,false
    for i=0,60 do
      move(look,pose{act='roll',u=i/60*.99,k=1})
      local up=N[1*12+10]*N[10]+N[1*12+6]*N[6]+N[1*12+2]*N[2]
      if up<0 and not over then turns=turns+1 end
      over=up<0
    end
    check('the crocodile rolls two times',turns==2 and not over,turns)
    -- The upper side of the lower jaw turns away from the head while the mouth is open.
    local function mouth(p) move(look,p) local a,b=N+5*12,N+6*12 return acos(max(-1,min(1,(a[0]*b[0]+a[4]*b[4]+a[8]*b[8])/(a[0]^2+a[4]^2+a[8]^2)))) end
    local shut,open=mouth(pose()),mouth(pose{act='gape',u=1,k=1})
    check('the crocodile holds its mouth open',open>shut+.6,('%.2f %.2f'):format(open,shut))
  end
  do -- The ridge lizard: a calm head, a fin that tells its mood, and room for a rider with heavy gear.
    local SKULL,RIB=5,34
    local look=get('ridge_lizard')
    local low,high,x0,x1=99,-99,99,-99
    for i=0,31 do
      move(look,pose{step=i/32,pace=1.15,run=1})
      local x,_,z=place(SKULL) low,high,x0,x1=min(low,z),max(high,z),min(x0,x),max(x1,x)
    end
    check('the head of the lizard stays still in a run',high-low<1 and x1-x0<1.5,('%.2f %.2f'):format(high-low,x1-x0))
    local function fin(p) move(look,p) local _,_,a=place(RIB+3) local _,_,b=place(RIB+3,0,0,18) return b-a end
    local rest,open,fast=fin(pose()),fin(pose{act='fan',u=.5,k=1}),fin(pose{step=.3,pace=1,run=1})
    check('the fin opens in anger and lies flat in a run',open>rest+2.5 and fast<rest-5,('%.1f %.1f %.1f'):format(open,rest,fast))
    move(look,pose{act='sleep',u=1,k=1}) check('it lies down to sleep',height(1)<6.5,height(1))
    -- One foot goes far up before a stamp and comes down on the ground.
    local FOOT=16
    local function feet(p) move(look,p) local l,r=height(FOOT),height(FOOT+1) return max(l,r),min(l,r) end
    local base=feet(pose())
    local up,other=feet(pose{act='stomp',u=.4,k=1,wind=1})
    local down=feet(pose{act='stomp',u=.55,k=1,hit=1})
    check('the lizard lifts one foot for a stamp',up>base+8 and other<base+1 and down<base+1.5,('%.1f %.1f %.1f %.1f'):format(base,up,other,down))
    local o={mount=cast.mounts.ridge_lizard}
    for k,v in pairs(cast.knight.o) do if k~='mount' then o[k]=v end end
    look=models.look('human',o)
    check('a knight on the lizard has '..look.shapes..' shapes',look.shapes<=340,look.shapes)
    local good,why=true
    for i=0,15 do for a=0,7 do
      for _,p in ipairs{pose{step=i/16,pace=1.15,run=1},pose{step=i/16,pace=1,wind=1},pose{act='leap',u=i/15,k=1,hop=i>4 and i<9 and 1 or 0}} do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
    end end
    check('the pictures of a rider on the lizard',good,why)
    -- The rider sits on the saddle and does not touch the head or the fin of the mount.
    check('the saddle has a place',look.mount.m.seat and look.mount.m.ridden and not get('ridge_lizard').m.ridden)
  end
  do -- Birds
    local HEAD,FOOT=2,30
    local rooster,vulture,heron=get('rooster'),get('vulture'),get('marsh_heron')
    move(rooster,pose()) local rest=height(HEAD)
    move(rooster,pose{act='crow',u=.6,k=1}) check('the rooster stretches its neck for the call',height(HEAD)>rest+3,height(HEAD)-rest)
    move(vulture,pose()) rest=height(HEAD)
    local low=99
    for i=0,20 do move(vulture,pose{act='feed',u=i/20*.99,k=1}) low=min(low,height(HEAD)) end
    check('the head of the vulture goes down to its food',low<3.4 and low<rest*.5,low)
    move(heron,pose{act='stand',u=1,k=1}) check('the heron stands on one leg',height(FOOT)>6 and height(FOOT+1)<.6,height(FOOT))
    low=99
    local held=0
    for i=0,40 do move(heron,pose{act='fish',u=i/40*.99,k=1}) low=min(low,height(HEAD)) held=max(held,Z[44]) end
    check('the heron strikes a fish',low<2.6 and held==1,low)
    move(heron,pose()) check('it holds no fish at rest',Z[44]==0)
    check('the owl keeps to the air',get('owl').m.fly and get('owl').floats~=false)
  end
  do -- Beetles have six legs, and their covers open.
    local COVER=72
    for _,name in ipairs{'beetle','beetle_copper','beetle_blight'} do
      local look=get(name)
      -- The nodes 40 to 47 are the feet of the plan spider. Two of them have no shapes here.
      local feet,count={},0
      for j=0,look.limbCount-1 do local n=look.limbs[j].n2 if n>=40 and n<=47 and not feet[n] then feet[n],count=true,count+1 end end
      check(name..' has six legs',count==6 and not feet[40] and not feet[44],count)
      move(look,pose())
      local _,a=place(COVER,-6,0,0)
      move(look,pose{act='roar',u=.5,k=1})
      local _,b=place(COVER,-6,0,0)
      check(name..' opens its covers',abs(b-a)>1.5,b-a)
    end
  end
  do -- An antelope that lies keeps a high head and looks around.
    local SKULL=5
    local look=get('antelope')
    move(look,pose{act='lie',u=1,k=1}) local body,head=height(1),height(SKULL)
    check('the head of a lying antelope is high',head>body+5,('%.1f %.1f'):format(head,body))
    local low,high=9,-9
    for i=0,40 do move(look,pose{act='lie',u=1,k=1,time=i*.5}) local x,y=place(SKULL,1,0,0) local a,b=place(SKULL) low,high=min(low,math.atan2(y-b,x-a)),max(high,math.atan2(y-b,x-a)) end
    check('it looks around',high-low>.3,high-low)
  end
  do -- The mouth of a hyena is open before the teeth close, and a bison lifts its head for the call.
    local SKULL,JAW=5,7
    local function gape(look,p) move(look,p) local a,b=N+SKULL*12,N+JAW*12 return acos(max(-1,min(1,(a[0]*b[0]+a[4]*b[4]+a[8]*b[8])/(a[0]^2+a[4]^2+a[8]^2)))) end
    for _,name in ipairs{'hyena','hyena_matron'} do
      local look=get(name)
      local shut=gape(look,pose())
      for _,id in ipairs{'heavy','bite'} do
        local open=gape(look,pose{act=id,u=.4,k=1,wind=1})
        check(name..' opens its mouth before '..id,open>shut+.3,('%.2f %.2f'):format(open,shut))
      end
    end
    local look=get('bison')
    local shut=gape(look,pose()) local rest=height(SKULL)
    local open=gape(look,pose{act='roar',u=.5,k=1}) local up=height(SKULL)
    check('the bison lifts its open mouth for the call',up>rest+2 and open>shut+.2,('%.1f %.1f %.2f %.2f'):format(up,rest,open,shut))
  end
  do -- The beard of a bison hangs from the chin and swings in a walk. It folds below a low head and stays above the ground.
    local JAW,BEARD=7,31
    local look=get('bison')
    local low,least=-99,99
    for i=0,20 do for _,id in ipairs{'graze','lie','wallow','sniff','roar'} do
      move(look,pose{act=id,u=i/20,k=1,time=i*.1})
      least=min(least,height(BEARD)) low=max(low,height(BEARD)-height(JAW))
    end end
    check('the beard of the bison hangs above the ground',least>-.1 and low<1.5,('%.1f %.1f'):format(least,low))
    local a,b=99,-99
    for i=0,15 do move(look,pose{step=i/16,pace=1}) local x=place(BEARD) local y=place(JAW) a,b=min(a,x-y),max(b,x-y) end
    check('the beard of the bison swings',b-a>.8,b-a)
  end
  do -- A hyena does not take its eyes off the foe while it walks around him.
    local SKULL=5
    for _,name in ipairs{'hyena','hyena_matron'} do
      local look=get(name)
      for _,q in ipairs{{0,2},{0,-2},{1.5,1.5},{2,0}} do
        move(look,pose{act='circle',u=1,k=1,goal=q,step=.3,pace=1})
        local x,y=place(SKULL,1,0,0)
        local a,b=place(SKULL)
        local want,is=math.atan2(q[2],q[1]),math.atan2(y-b,x-a)
        check(name..' looks at its foe',abs(want-is)<.45,('%.2f %.2f'):format(want,is))
      end
    end
  end
end
return T

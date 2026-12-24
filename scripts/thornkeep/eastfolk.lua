-- The rules test of the figures from the old tales of the bamboo land: the pictures of each movement, the steps, the states of the
-- bodies, and a short fight with trial creatures.
local T={}
-- The most shapes of each look. The part of the rules test that checks the speed calls T.limits.
local most={jiangshi=90,jiangshi_old=100,oni_red=130,oni_blue=140,kappa=90,karakasa=90,karakasa_friend=90,ushi_oni=140}
function T.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end
function T.test(kit)
  local G,X,check=kit.G,kit.X,kit.check
  local ffi=require 'ffi'
  local models,cast,motion,Rig=require 'models',require 'cast',require 'motion',require 'rig'
  local abs,max,min,floor,sqrt,pi,sin,cos=math.abs,math.max,math.min,math.floor,math.sqrt,math.pi,math.sin,math.cos
  local N,Z=Rig.N,Rig.Z
  local out,old=ffi.new('tk_shape[?]',1024),ffi.new('tk_shape[?]',1024)
  local fields={'ax','ay','az','aw','bx','by','bz','bw','cx','cy','cz','cw'}
  local numbers,FLOATS=ffi.cast('float*',out),ffi.sizeof('tk_shape')/4
  -- The length of a tile in pixels.
  local TILE=22.63
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,cast=0,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local function look(name) return models.look(cast[name].model,cast[name].o) end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(l,angle,p,to) ffi.fill(to,ffi.sizeof(to)) return models.trace(l,angle,p,to,0) end
  local function gap(a,b,n) local d=0 for i=0,n-1 do for _,k in ipairs(fields) do d=max(d,abs(a[i][k]-b[i][k])) end end return d end
  -- The place of a point on a node in units of the model: forward, to the left and up.
  local function where(n,x,y,z)
    local m,k=N+n*12,N[0]^2+N[4]^2+N[8]^2
    x,y,z=x or 0,y or 0,z or 0
    local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3]-N[3],m[4]*x+m[5]*y+m[6]*z+m[7]-N[7],m[8]*x+m[9]*y+m[10]*z+m[11]-N[11]
    return (N[0]*a+N[4]*b+N[8]*c)/k,(N[1]*a+N[5]*b+N[9]*c)/k,(N[2]*a+N[6]*b+N[10]*c)/k
  end
  -- The direction of an axis of a node on the axes of the root: 0 is x, 1 is y and 2 is z.
  local function axis(n,i)
    local m,k=N+n*12+i,N[0]^2+N[4]^2+N[8]^2
    return (N[0]*m[0]+N[4]*m[4]+N[8]*m[8])/k,(N[1]*m[0]+N[5]*m[4]+N[9]*m[8])/k,(N[2]*m[0]+N[6]*m[4]+N[10]*m[8])/k
  end
  local function far(ax,ay,az,bx,by,bz) return sqrt((ax-bx)^2+(ay-by)^2+(az-bz)^2) end
  local function height(l,p) draw(l,0,p,out) local _,y0=Rig.bounds() return -y0 end
  local function width(l,p) draw(l,0,p,out) local x0,_,x1=Rig.bounds() return x1-x0 end

  -- The movements that the rules of the later packs need. A pose in stays has no end.
  local needs={
    jiangshi={'flinch','roar','heavy','sweep','leap','grab','drain','search','shy','rest','rise','dawn'},
    oni={'flinch','roar','heavy','sweep','stomp','throw','laugh','cover','drink','sit','dance','carry'},
    kappa={'flinch','roar','heavy','stomp','threat','grab','leap','bow','weak','refill','swim','eat','sit','wave','laugh'},
    karakasa={'flinch','roar','heavy','snap','float','spin','lick','shake','sleep','cheer','look'},
    ushi_oni={'flinch','roar','heavy','leap','tongue','gore','drink','calm','swim'}}
  local stays={drain=true,rest=true,cover=true,sit=true,dance=true,carry=true,weak=true,swim=true,float=true,sleep=true,calm=true}
  -- Water, breath, steam, drops and rings start again and again on a new place, so the check of the steps between two pictures skips them.
  local loose={jiangshi={28,31},oni={24,24},kappa={24,31},karakasa={80,82},ushi_oni={23,25}}
  local steam={ushi_oni={64,69}}

  -- The pictures -----------------------------------------------------------------
  local function fits(l,p,angle)
    local n=draw(l,angle,p,out)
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
  for name,limit in pairs(most) do
    local l=look(name)
    check('shapes of '..name,l.shapes-(l.m.face or 0)<=limit,l.shapes)
    for _,id in ipairs(needs[l.model]) do check(name..' knows '..id,l.acts[id]) end
    check('the number of movements of '..name,#l.acts<=20,#l.acts)
    check('the small movements of '..name,#l.idle>=2 and #l.idle<=4)
    for _,q in ipairs(l.idle) do check('a small movement of '..name,l.acts[q[1]] and q[2]>0 and not stays[q[1]]) end
    -- The place of the mouth, in tiles ahead and in pixels above the ground. Breath and wine go there.
    local x,y,up=models.mouth(l,0,pose())
    check('the mouth of '..name,x and x+y>.1 and x+y<2.2 and up>10 and up<60,x and ('%.2f %.1f'):format(x+y,up))
    for extra=0,name=='kappa' and 1 or 0 do
      for _,id in ipairs(l.acts) do
        local good,why,moves=true,nil,0
        for i=0,14 do
          local u=i/14
          local w,h,f=motion.blow(u*1.4,.7,.55,.13,.4)
          for _,p in ipairs{pose{act=id,u=stays[id] and 1 or u,k=stays[id] and u or 1,at=.5,wind=w,hit=h,follow=f,time=i*.37%4,extra=extra,start=extra},
            pose{act=id,u=stays[id] and 1 or u,k=1,time=i*.37%4,extra=extra,start=1-extra},pose{act=id,u=stays[id] and 1 or u,k=1,step=u,pace=1,run=i%2,extra=extra,stand=0}} do
            for a=0,7 do local ok,text=fits(l,p,a*pi/4) if not ok then good,why=false,text end end
          end
          local n=draw(l,0,pose{act=id,u=stays[id] and 1 or u,k=1,at=.5,wind=w,hit=h,follow=f,extra=extra},out)
          draw(l,0,pose{extra=extra},old)
          moves=max(moves,gap(out,old,n))
        end
        check('the pictures of '..name..' '..id,good,why)
        check(name..' moves in '..id,moves>8,moves)
        -- Without a weight, a movement leaves the normal pose alone.
        local n=draw(l,1,pose{act=id,u=stays[id] and 1 or .5,time=.5,extra=extra,start=extra},out)
        draw(l,1,pose{time=.5,extra=extra},old)
        check('the end of '..name..' '..id,gap(out,old,n)<.01,gap(out,old,n))
      end
      local good,why=true
      for i=0,24 do
        for _,p in ipairs{pose{fall=i/24,extra=extra},pose{step=i/24,pace=1.15,extra=extra},pose{step=i/24,pace=1.15,run=1,extra=extra},pose{step=i/24,pace=1,run=1,turn=pi/2,extra=extra},pose{time=i/6,extra=extra}} do
          for a=0,7 do local ok,text=fits(l,p,a*pi/4) if not ok then good,why=false,text end end
        end
      end
      check('the walk and the fall of '..name,good,why)
    end
  end

  -- The steps between two pictures ---------------------------------------------------
  local heads={jiangshi=3,oni=4,kappa=5,karakasa=2,ushi_oni=4}
  local down={['jiangshi rest']=true,['oni sit']=true,['kappa sit']=true,['ushi_oni calm']=true,['ushi_oni swim']=true}
  -- Play a movement with 60 pictures in one second. Return the longest way of a part between two pictures at double size.
  -- A blow is fast on purpose, so its pictures do not count. see gets the time and the pose of each picture. late is the number of
  -- frames that the figure waits before it starts, because a figure at rest does not get a new picture in each frame.
  local function hidden(l,n) local a,b=loose[l.model],steam[l.model] return n>=a[1] and n<=a[2] or b and n>=b[1] and n<=b[2] end
  local function play(l,change,time,see,late)
    local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
    local now,last,longest,which,blow=0,{},0,nil,false
    for _=1,60+(late or 0) do now=now+1/60 motion.update(e,l,now,64) end
    for f=0,time*60 do
      now=now+1/60
      change(e,f/60)
      local a=motion.update(e,l,now,64)
      draw(l,a.angle,a.pose,out)
      if see then see(f/60,a.pose) end
      local fast=a.pose.hit>0
      for n=1,190 do
        local q,m=last[n],N+n*12
        if not q then q={0,0,0} last[n]=q end
        local x,y=m[3],m[7]
        if f>0 and not (fast or blow) and Z[n]>.05 and q[3]>.05 and not hidden(l,n) then
          local d=sqrt((x-q[1])^2+(y-q[2])^2)
          if d>longest then longest,which=d,n..' at '..f/60 end
        end
        q[1],q[2],q[3]=x,y,Z[n]
      end
      blow=fast
    end
    return longest,which
  end
  for name in pairs(most) do
    local l=look(name)
    for _,id in ipairs(l.acts) do
      local change=stays[id] and function(e,t) e.hold=t<1.6 and id or nil end
        or function(e,t) if t==0 then e.poseId,e.poseT,e.pose,e.poseAt=id,2,2,(id=='heavy' or id=='sweep' or id=='stomp' or id=='throw' or id=='grab' or id=='snap' or id=='tongue' or id=='gore') and 1 or nil end e.pose=max(0,2-t) end
      -- The parts that come or go between two pictures.
      local sizes,most={},0
      local function see()
        local count=0
        for n=1,190 do
          if not hidden(l,n) and abs(Z[n]-(sizes[n] or Z[n]))>.75 then count=count+1 end
          sizes[n]=Z[n]
        end
        most=max(most,count)
      end
      local d,which=play(l,change,2.6,see)
      check('no part of '..name..' jumps in '..id,d<=80,('%.0f %s'):format(d,which))
      -- The water closes over a swimmer and opens again, so his limbs do not come or go at once.
      if id=='swim' then
        for late=1,24 do sizes={} d=max(d,(play(l,change,2.6,see,late))) end
        check(name..' goes into the water and comes out of it',d<=45 and most<3,('%.0f %d'):format(d,most))
      end
    end
    -- A creature that dies in a pose that stays falls from there. When it lies, sits or swims, it does not stand up first.
    for _,id in ipairs(l.acts) do if stays[id] then
      local before,top,under=0,-99,false
      local d,which=play(l,function(e,t) if t<1.4 then e.hold=id else e.hold,e.body,e.age=nil,true,t-1.4 end end,3.4,function(t)
        local _,_,h=where(heads[l.model])
        if t<1.4 then before=h else top=max(top,h) under=under or Z[heads[l.model]]==0 end
      end)
      check('no part of '..name..' jumps when it dies in '..id,d<=60,('%.0f %s'):format(d,which))
      if down[l.model..' '..id] then check(name..' does not stand up when it dies in '..id,top<before+6,('%.1f %.1f'):format(before,top)) end
      if name=='kappa' and id=='swim' then check('a dead kappa goes under and comes up again',under and Z[5]==1 and top>before+6,top) end
    end end
    -- The rules of a champion let the jump end soon after its blow. Then he stands, and he does not show the end of a normal blow.
    do
      local tip=l.model=='karakasa' and 24 or heads[l.model]
      local x0,y0,z0,most=nil,nil,nil,0
      play(l,function(e,t) if t==0 then e.poseId,e.poseT,e.poseAt='leap',.95,.75 end e.pose=max(0,.95-t) end,1.3,function(t)
        local x,y,z=where(tip)
        if not x0 then x0,y0,z0=x,y,z elseif t>.97 then most=max(most,far(x,y,z,x0,y0,z0)) end
      end)
      check(name..' stands after its jump',most<2.4,('%.1f'):format(most))
    end
    local d,which=play(l,function(e,t) e.body,e.age=true,t end,(l.falls or 1)+.6)
    check('no part of '..name..' jumps in its fall',d<=80,('%.0f %s'):format(d,which))
    -- It starts to walk, runs and stops.
    d,which=play(l,function(e,t) e.x=e.x+(t<1.4 and 1.6 or t<2.8 and 3.6 or 0)/60*e.fx end,4)
    check('no part of '..name..' jumps in its walk',d<=80,('%.0f %s'):format(d,which))
  end

  -- The feet -------------------------------------------------------------------------
  -- Walk with the speed v, or turn on the spot with spin in radians in one second. Return the longest slide of a foot on the ground
  -- in pixels, and the number of pictures with a foot on the ground. Each foot is a node with the highest place that counts as ground.
  local function steps(l,feet,v,spin)
    local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
    local first,slide,stands,high={},0,0,0
    for i=0,420 do
      local t=i/60
      local d=v*t
      if spin~=0 then local a=pi/4+spin*t e.fx,e.fy=cos(a),sin(a) else e.x,e.y=d*e.fx,d*e.fy end
      local a=motion.update(e,l,t,64)
      if i>150 then
        Rig.view(a.angle,2*l.size) l:move(a.pose)
        local ca,sa=cos(a.angle),sin(a.angle)
        for j,q in ipairs(feet) do
          local x,y,z=where(q[1],q[3],0,q[4])
          high=max(high,z)
          -- The place in the world.
          x=x+d*TILE/l.size
          x,y=-sa*x+ca*y,ca*x+sa*y
          if z<q[2] then
            local f=first[j]
            if not f then f={x,y} first[j]=f end
            slide,stands=max(slide,sqrt((x-f[1])^2+(y-f[2])^2)*l.size),stands+1
          else first[j]=nil end
        end
      end
    end
    return slide,stands,high
  end
  local claws={}
  for n=0,7 do claws[n+1]={56+n,.12,1,-7.4} end
  local feet={jiangshi={{24,1.62},{25,1.62}},oni={{18,1.64},{19,1.64}},kappa={{22,1.44},{23,1.44}},karakasa={{22,4.42}},ushi_oni=claws}
  for name in pairs(most) do
    local l=look(name)
    for _,v in ipairs{.8,1.4,2.2,3} do
      local slide,stands,high=steps(l,feet[l.model],v,0)
      check('the feet of '..name..' at speed '..v,slide<1.9 and stands>100 and high>3,('%.2f %d %.1f'):format(slide,stands,high))
    end
    -- A picture has 64 directions in a turn on two feet, and 32 for eight legs. The feet slide in the time between two of them.
    local most=l.model=='ushi_oni' and 7.2 or 2.6
    for _,v in ipairs{-1.4,.8,2} do
      local slide,stands=steps(l,feet[l.model],0,v)
      check('the feet of '..name..' in a turn '..v,slide<most and stands>60,('%.2f %d'):format(slide,stands))
    end
  end

  -- The size ---------------------------------------------------------------------------
  local person=height(look 'ranger',pose())
  local function size(name,node,z) local l=look(name) Rig.view(0,2*l.size) l:move(pose()) local _,_,h=where(node,0,0,z) return h*l.size/(person/(2*cos(pi/6))) end
  -- The top of the head without the horns, the dish and the tip.
  for name,q in pairs{oni_red={4,4.8,1.45,1.95},oni_blue={4,4.8,1.45,1.95},kappa={9,1,.62,.9},karakasa={2,24.5,1.1,1.6},karakasa_friend={2,24.5,1.1,1.6},jiangshi={3,4,.85,1.15}} do
    local h=size(name,q[1],q[2])
    check('the height of '..name,h>=q[3] and h<=q[4],('%.2f'):format(h))
  end

  -- The jiangshi ------------------------------------------------------------------------
  for _,name in ipairs{'jiangshi','jiangshi_old'} do
    local l=look(name)
    local function place(p) Rig.view(0,2*l.size) l:move(p) end
    local top,apart,bends=0,0,0
    for i=0,48 do
      for run=0,1 do
        place(pose{step=i/48,pace=1,run=run})
        local _,y1,z1=where(24) local _,y2,z2=where(25)
        top,apart=max(top,z1),max(apart,abs(z1-z2),abs(y1-y2)-3.4)
      end
    end
    check(name..' hops with closed legs',top>8 and apart<.2,('%.1f %.2f'):format(top,apart))
    for _,id in ipairs(l.acts) do for i=0,8 do
      place(pose{act=id,u=stays[id] and 1 or i/8,k=1,at=.5,wind=i<4 and 1 or 0,hit=i==4 and 1 or 0,follow=i>4 and 1 or 0,time=i*.4})
      local ax,ay,az=axis(1,2) local bx,by,bz=axis(2,2)
      bends=max(bends,abs(ax-bx),abs(ay-by),abs(az-bz))
    end end
    check('the body of '..name..' never bends',bends<.01,bends)
    place(pose())
    local x,_,z=where(12) local _,_,shoulder=where(8)
    check('the arms of '..name..' point straight forward',x>9 and abs(z-shoulder)<2.5,('%.1f %.1f'):format(x,z-shoulder))
    place(pose{act='rest',u=1,k=1}) local _,_,z=where(3)
    check(name..' lies in its coffin',z<9,z)
    -- He stands up from the pose in which he lies, and he drinks from the pose in which he holds the hero.
    check('the start of rise',l.joins.rise=='rest' and l.joins.drain=='grab')
    local n=draw(l,1,pose{act='rest',u=1,k=1},old)
    draw(l,1,pose{act='rise',u=0,k=1},out)
    check(name..' stands up from its rest',gap(out,old,n)<4,gap(out,old,n))
  end
  -- The oni -------------------------------------------------------------------------------
  for _,name in ipairs{'oni_red','oni_blue'} do
    local l=look(name)
    local function place(p) Rig.view(0,2*l.size) l:move(p) end
    -- The distance of the left hand to the club, and the height of the thick end.
    local function hold()
      local x,y,z=where(12,1.4) local best=1e9
      for i=-4,5 do best=min(best,far(x,y,z,where(20,i))) end
      local _,_,low=where(20,20.8)
      return best,low
    end
    place(pose{act='heavy',u=.5,k=1,at=.55,wind=1})
    local near,high=hold()
    check(name..' lifts the club with both hands',near<2.6 and high>28,('%.1f %.1f'):format(near,high))
    place(pose{act='heavy',u=.55,k=1,at=.55,hit=1})
    local near2,low=hold()
    check(name..' hits the ground with the club',near2<2.6 and low<4.5 and low>0,('%.1f %.1f'):format(near2,low))
    -- One foot stamps before the blow.
    local stamp=0
    for i=0,50 do place(pose{act='heavy',u=i/100,k=1,at=.55,wind=1}) local _,_,z=where(18) stamp=max(stamp,z) end
    check(name..' stamps before the blow',stamp>7,stamp)
    -- The hands are on the eyes, and the club is on the ground.
    place(pose{act='cover',u=1,k=1})
    local ex,ey,ez=where(4,4.6,0,.4)
    local d=max(far(ex,ey,ez,where(12,2.4)),far(ex,ey,ez,where(13,2.4)))
    local _,_,z=where(20)
    check(name..' covers the eyes',d<6.5 and Z[6]==0 and z<4,('%.1f %.1f'):format(d,z))
    place(pose{act='carry',u=1,k=1}) local _,_,z=where(21)
    check(name..' carries a barrel',Z[21]==1 and z>26,z)
    -- The barrel comes from the ground beside him and goes around the chest, both in carry and in drink.
    for id=1,name=='oni_red' and 2 or 1 do
      local near,first=99,nil
      play(l,id==1 and function(e,t) e.hold=t<1.4 and 'carry' or nil end or function(e,t) e.poseId,e.poseT,e.pose='drink',2.6,max(0,2.6-t) end,2.7,function()
        if Z[21]>0 then
          local x,y,z=where(3,0,0,7)
          near=min(near,far(x,y,z,where(21)))
          if not first then _,_,first=where(21) end
        end
      end)
      check('the barrel of '..name..' starts on the ground',first and first<6 and near>8,('%.1f %.1f'):format(first or 99,near))
    end
    -- The club stays behind when he stands, and it is on his shoulder when he walks.
    place(pose{pace=1,step=.2}) local _,_,high=where(20)
    for _,id in ipairs{'cover','dance'} do
      place(pose{act=id,u=1,k=1,pace=1,step=.2,stand=0}) local x,y,z=where(20) local a,b,c=where(13,1.4)
      check('the club of '..name..' goes with him in '..id,abs(z-high)<5 and far(x,y,z,a,b,c)<8,('%.1f %.1f %.1f'):format(z,high,far(x,y,z,a,b,c)))
    end
    -- In a fall it needs a third of a second to the ground.
    place(pose{fall=.12}) local _,_,z1=where(20) place(pose{fall=.3}) local _,_,z2=where(20)
    check('the club of '..name..' falls',z1>10 and z2<4,('%.1f %.1f'):format(z1,z2))
    place(pose{act='drink',u=.55,k=1}) check('the drink of '..name,(Z[21]==1)==(name=='oni_red'))
  end
  -- The kappa -------------------------------------------------------------------------------
  do
    local l=look 'kappa'
    local DISH,WATER=9,10
    local function place(p) Rig.view(0,2*l.size) l:move(p) end
    -- The dish stays level in a walk and in a run, because he guards the water.
    local tilt=0
    for i=0,40 do for run=0,1 do place(pose{step=i/40,pace=1,run=run}) local _,_,z=axis(DISH,2) tilt=max(tilt,math.acos(min(1,z))) end end
    check('the dish of the kappa stays level',tilt<.22,tilt)
    place(pose()) check('the full dish',Z[WATER]==1)
    place(pose{extra=1}) check('the empty dish',Z[WATER]==0)
    -- The water runs out in the bow, and it comes back at the water.
    place(pose{act='bow',u=.36,k=1,start=0}) local _,_,z=axis(DISH,2)
    check('the bow of the kappa',z<.1 and Z[WATER]==1,z)
    place(pose{act='bow',u=.47,k=1,start=0}) check('the water runs out',Z[WATER]==0 and Z[25]>.5)
    place(pose{act='bow',u=.36,k=1,start=1,extra=1}) check('an empty dish stays empty in a bow',Z[WATER]==0)
    place(pose{act='refill',u=.4,k=1,start=1,extra=1}) local dry=Z[WATER]
    place(pose{act='refill',u=.6,k=1,start=1,extra=1}) check('the dish is full again',dry==0 and Z[WATER]==1)
    -- Only the head and the shell show in the water, and he has no shadow there.
    local p=pose{act='swim',u=1,k=1}
    place(p) check('the kappa swims',Z[12]==0 and Z[3]==0 and Z[18]==0 and Z[4]==1 and Z[5]==1 and Z[DISH]==1 and p.under==1)
    -- The rings run out from him.
    local function ring(t) place(pose{act='swim',u=1,k=1,time=t}) return far(0,0,0,axis(28,0)) end
    check('the rings on the water grow',ring(.8)>ring(.4)+1.5,('%.1f %.1f'):format(ring(.4),ring(.8)))
    -- A kappa that fell out of sight lies as each other one.
    local a=pose{act='swim',u=1,k=1} place(a) a.act,a.u,a.k,a.fall=nil,0,0,1 place(a) local _,_,z1=where(1) place(pose{fall=1}) local _,_,z2=where(1)
    check('an old picture does not change the fall',abs(z1-z2)<.01,('%.1f %.1f'):format(z1,z2))
    -- In the roar the arms go back, and in the threat they go up.
    place(pose{act='roar',u=.5,k=1}) local x,_,low=where(16) place(pose{act='threat',u=.5,k=1}) local _,_,high=where(16)
    check('the roar of the kappa is not its threat',x<0 and high>low+6,('%.1f %.1f %.1f'):format(x,low,high))
    -- He eats all of the cucumber.
    local long
    place(pose{act='eat',u=.12,k=1}) long=sqrt(axis(24,0)^2+select(2,axis(24,0))^2+select(3,axis(24,0))^2)
    place(pose{act='eat',u=.75,k=1}) check('the cucumber gets shorter',Z[24]>0 and sqrt(axis(24,0)^2+select(2,axis(24,0))^2+select(3,axis(24,0))^2)<.4*long)
    place(pose{act='eat',u=.9,k=1}) check('the cucumber is gone',Z[24]==0)
    -- One leg goes up to the side before the stamp.
    place(pose{act='stomp',u=.5,k=1,at=.55,wind=1}) local _,y,z=where(23)
    check('the stamp of the kappa',z>8 and y<-9,('%.1f %.1f'):format(z,y))
  end
  -- The umbrella ------------------------------------------------------------------------------
  for _,name in ipairs{'karakasa','karakasa_friend'} do
    local l=look(name)
    local function place(p) Rig.view(0,2*l.size) l:move(p) end
    -- The width of the paper.
    local function wide(p) place(p) local a,b=1e9,-1e9 for n=48,54 do local _,y=where(n) a,b=min(a,y),max(b,y) end return b-a end
    local rest,open,shut=wide(pose()),wide(pose{act='snap',u=.55,k=1,at=.5,hit=1}),wide(pose{act='snap',u=.45,k=1,at=.5,wind=1})
    check(name..' opens with a jerk',open>2.1*rest and shut<.75*rest,('%.1f %.1f %.1f'):format(shut,rest,open))
    check(name..' is open while it floats',wide(pose{act='float',u=1,k=1})>1.9*rest)
    local _,_,z=where(22) check(name..' hangs in the air',z>8,z)
    check(name..' is closed while it sleeps',wide(pose{act='sleep',u=1,k=1})<.75*rest and Z[4]==0)
    check(name..' is closed after its fall',wide(pose{fall=1})<.8*rest)
    -- The paper opens on the way down of a hop, and it closes on the way up.
    local least,largest=1e9,0
    for i=0,40 do local w=wide(pose{step=i/40,pace=1}) least,largest=min(least,w),max(largest,w) end
    check('the paper of '..name..' lifts and falls',largest>1.7*least,largest/least)
    -- The eye blinks and looks around.
    local shut,left,right=0,0,0
    for i=0,31 do place(pose{time=i/8}) if Z[4]==0 then shut=shut+1 end end
    for i=0,40 do place(pose{act='look',u=i/40,k=1}) local x,y=axis(4,0) local a=math.atan2(y,x) left,right=max(left,a),min(right,a) end
    check('the eye of '..name,shut>0 and shut<6 and left>.7 and right<-.7,('%d %.2f %.2f'):format(shut,left,right))
  end
  -- The ushi-oni --------------------------------------------------------------------------------
  do
    local l=look 'ushi_oni'
    local function place(p) Rig.view(0,2*l.size) l:move(p) end
    place(pose{act='tongue',u=.55,k=1,at=.5,hit=1}) local x,y,z=where(15)
    check('the tongue reaches 4 tiles far along a line',abs(x*l.size/TILE-4)<.25 and abs(y)<1 and z<3,('%.2f %.1f %.1f'):format(x*l.size/TILE,y,z))
    place(pose{act='tongue',u=.45,k=1,at=.5,wind=1}) local back=where(4)
    place(pose()) check('the head goes back before the tongue',back<where(4)-3)
    place(pose()) local _,_,z=where(1)
    place(pose{act='calm',u=1,k=1}) local _,_,low=where(1)
    check('it lies down when it is calm',low<z-5 and Z[7]==1 and Z[8]==0,z-low)
    local p=pose{act='swim',u=1,k=1}
    place(p) check('it swims',Z[40]==0 and Z[48]==0 and Z[56]==0 and Z[2]==1 and Z[4]==1 and p.under==1)
    place(pose{act='heavy',u=.45,k=1,at=.5,wind=1}) local _,_,a=where(56,1,0,-7.4) local _,_,b=where(60,1,0,-7.4)
    check('two front legs go up',a>28 and b>28,('%.1f %.1f'):format(a,b))
    -- The feet fold over the body at the end of a fall.
    place(pose{fall=1}) local r=0 for n=0,7 do local x,y=where(56+n) r=max(r,sqrt(x*x+y*y)) end
    check('the legs fold in the fall',r<14,r)
  end

  -- A fight ----------------------------------------------------------------------------------------
  -- Trial creatures with these looks fight the hero in the rules of the game. The rows go away at the end.
  local h=kit.new() kit.strong()
  local waits={jiangshi='rest',oni='cover',kappa='weak',karakasa='float',ushi_oni='calm'}
  for name in pairs(most) do
    kit.clean()
    local id='trial_'..name
    X.creatures[id]={id=id,name='Trial',side='foe',hp=4000,lo=1,hi=2,ar=5,speed=2.6,time=1.2,reach=name=='ushi_oni' and 2.4 or 1.5,sight=9,size=name=='ushi_oni' and 3 or 2,xp=1,gold=0,look=name}
    h.hp,h.dead=h.max,nil
    local list={}
    for i=1,3 do list[i]=G.spawn(id,h.x+3+i*.6,h.y+(i-2)*1.4,{target=h,alert=20}) end
    local m=list[1]
    local l=look(name)
    local blows,held,x,y=0,0,m.x,m.y
    for i=1,240 do
      if i==60 then G.act(m,'heavy',1.4,.7) elseif i==130 then G.act(m,'roar',1.2) elseif i==170 then m.hold=waits[l.model] end
      kit.run(1/30) h.hp=h.max
      for _,q in ipairs(list) do
        local a=motion.update(q,l,i/30,64)
        draw(l,a.angle,a.pose,out)
        if a.pose.wind>0 then blows=blows+1 end
        if a.pose.act==waits[l.model] and a.pose.u==1 then held=held+1 end
      end
    end
    check(name..' fights',blows>20 and held>20 and abs(m.x-x)+abs(m.y-y)>.4,blows..' '..held)
    X.creatures[id]=nil
  end
  kit.clean()
end
return T

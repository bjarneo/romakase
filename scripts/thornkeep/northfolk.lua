-- The rules test of the old tales of the north. It checks the pictures of the draugr, the stone dwarfs, the rime giant and the troll
-- with three heads. It also checks the signs in their movements that a player reads in a fight, and the looks of stone.
local T={}
-- The most shapes of each look. The part of the rules test that checks the speed calls T.limits.
local most={draugr=90,draugr_chief=140,stone_dwarf=90,stone_dwarf_guard=90,stone_dwarf_smith=90,rime_giant=140,three_troll=230,
  stone_dwarf_stone=140,stone_dwarf_guard_stone=140,stone_dwarf_smith_stone=140,three_troll_stone=230}
function T.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end
function T.test(kit)
  local G,X,check,run=kit.G,kit.X,kit.check,kit.run
  local ffi=require 'ffi'
  local models,cast,motion,Rig,Stone=require 'models',require 'cast',require 'motion',require 'rig',require 'stone'
  local abs,max,min,floor,sqrt,pi,sin,cos=math.abs,math.max,math.min,math.floor,math.sqrt,math.pi,math.sin,math.cos
  local N,Z=Rig.N,Rig.Z
  local out,old=ffi.new('tk_shape[?]',1024),ffi.new('tk_shape[?]',1024)
  local fields={'ax','ay','az','aw','bx','by','bz','bw','cx','cy','cz','cw'}
  local numbers,FLOATS=ffi.cast('float*',out),ffi.sizeof('tk_shape')/4
  local HIP,CHEST,HEAD,SHIN,FOOT,HAND,TOOL,WORLD=1,3,4,8,10,16,18,191
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=false,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local function look(name) return models.look(cast[name].model,cast[name].o) end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(s,angle,p,to) ffi.fill(to,ffi.sizeof(to)) return models.trace(s,angle,p,to,0) end
  local function gap(a,b,n) local d=0 for i=0,n-1 do for _,k in ipairs(fields) do d=max(d,abs(a[i][k]-b[i][k])) end end return d end
  -- Place the body for a pose. Then return the place of a point on a node, in units of the model: forward, to the left and up.
  local function place(s,p) p.gaze=0 Rig.view(0,2*s.size) s:move(p) end
  local function where(n,x,y,z)
    local m,w,k=N+n*12,N+WORLD*12,N[0]^2+N[4]^2+N[8]^2
    x,y,z=x or 0,y or 0,z or 0
    local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3]-w[3],m[4]*x+m[5]*y+m[6]*z+m[7]-w[7],m[8]*x+m[9]*y+m[10]*z+m[11]-w[11]
    return (a*w[0]+b*w[4]+c*w[8])/k,(a*w[1]+b*w[5]+c*w[9])/k,(a*w[2]+b*w[6]+c*w[10])/k
  end
  local function height(n) local _,_,z=where(n) return z end
  -- far is the way from the middle of the node a to a point of the node b. apart is the way between a point of a and a point of b.
  local function far(a,b,x,y,z) local i,j,k=where(a) local l,m,n=where(b,x,y,z) return sqrt((i-l)^2+(j-m)^2+(k-n)^2) end
  local function apart(a,x,y,z,b,u,v,w) local i,j,k=where(a,x,y,z) local l,m,n=where(b,u,v,w) return sqrt((i-l)^2+(j-m)^2+(k-n)^2) end
  -- A movement with its blow at the part at of the time.
  local function blow(id,u,at,o)
    local w,h,f=motion.blow(u*2,at*2,max(.12,at*1.1),.13,max(.24,2-at*2-.17))
    local p=pose{act=id,u=u,k=1,at=at,wind=w,hit=h,follow=f}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end

  -- The pictures -----------------------------------------------------------------
  local people={'draugr','draugr_chief','stone_dwarf','stone_dwarf_guard','stone_dwarf_smith','rime_giant','three_troll'}
  local needs={draugr={'flinch','roar','heavy','sweep','grab','burn','collapse','lie','blink','rise'},
    stone_dwarf={'flinch','roar','heavy','sweep','stomp','throw','cover','petrify','forge','count','drink','sit','salute','cheer'},
    rime_giant={'flinch','roar','heavy','sweep','stomp','throw','gaze','crushed','shrug','look','scratch'},
    three_troll={'flinch','roar','heavy','sweep','stomp','shout','throw','sniff','cover','petrify','argue','knock'}}
  local stays={lie=true,cover=true,forge=true,sit=true,crushed=true,petrify=true,count=true}
  -- Return true when the picture and its depth stay inside the limits, and all numbers are numbers.
  local function fits(s,p,angle)
    local n=draw(s,angle,p,out)
    local x0,y0,x1,y1=Rig.bounds()
    if not (x1-x0<=1020 and y1-y0<=508) then return false,'picture '..(x1-x0)..' by '..(y1-y0) end
    for j=0,n-1 do
      local q=out[j]
      -- The numbers of a shape stand in the order of fields. The comparison is also false for a number that is not a number.
      for k=j*FLOATS,j*FLOATS+11 do if not (abs(numbers[k])<=1e6) then return false,'number '..fields[k%FLOATS+1] end end
      local kind=floor(q.a/32)
      local d=kind==0 and max(abs(q.az),abs(q.bz),q.az+q.aw,q.bz+q.bw) or kind==1 and abs(q.az)+sqrt(q.cy) or kind==3 and abs(q.bx) or max(abs(q.bz),abs(q.bw),abs(q.cy))
      if d>250 then return false,('depth %.0f at %.2f of %s from %.0f'):format(d,p.u,p.act or 'rest',angle/pi*4) end
    end
    return true
  end
  for _,name in ipairs(people) do
    local s=look(name)
    check('shapes of '..name,s.shapes-(s.m.face or 0)<=most[name],s.shapes)
    check('the list of movements of '..name,#s.acts<=20,#s.acts)
    for _,id in ipairs(needs[s.model]) do check(name..' knows '..id,s.acts[id]) end
    check(name..' has 2 to 4 small movements',#s.idle>=2 and #s.idle<=4)
    for _,q in ipairs(s.idle) do check('a small movement of '..name,s.acts[q[1]] and q[2]>0) end
    for _,id in ipairs(s.acts) do
      local good,why,moves=true,nil,0
      for i=0,14 do
        local u=i/14*.99
        for turn=0,stays[id] and 2 or 1 do
          -- With a blow, without a blow, and as a pose that stays.
          local p=turn==0 and blow(id,u,.55) or pose{act=id,u=turn==2 and 1 or u,k=turn==2 and min(1,i/6) or 1,free=true}
          p.time,p.anger,p.which,p.goal,p.joined=i*.37%4,i%2,i%4,i%3==0 and {3,1-i%5*.5} or nil,s.joins and s.joins[id]~=nil or nil
          p.striker=p.which
          for a=0,7 do local ok,text=fits(s,p,a*pi/4) if not ok then good,why=false,text end end
        end
        local p=pose{act=id,u=stays[id] and 1 or u,k=1,wind=1}
        local n=draw(s,0,p,out)
        draw(s,0,pose(),old)
        moves=max(moves,gap(out,old,n))
      end
      check('the pictures of '..name..' '..id,good,why)
      check(name..' moves in '..id,moves>8,moves)
      -- Without a weight, a movement leaves the normal pose alone. Stone and a body on the ground do not go back.
      if id~='petrify' and id~='collapse' and id~='rise' and id~='blink' and id~='lie' then
        local n=draw(s,1,pose{act=id,u=.5,time=.5},out)
        draw(s,1,pose{time=.5},old)
        -- The pillar that falls on a giant is in the air at this moment.
        if s.model~='rime_giant' or id~='crushed' and id~='shrug' then check('the end of '..name..' '..id,gap(out,old,n)<.01,gap(out,old,n)) end
      end
    end
    local good,why=true
    for i=0,24 do
      for _,p in ipairs{pose{fall=i/24},pose{step=i/24,pace=1.15},pose{step=i/24,pace=1.15,run=1,anger=1},pose{time=i/6},pose{wind=min(1,i/8),hit=i>8 and 1 or 0,anger=1}} do
        for a=0,7 do local ok,text=fits(s,p,a*pi/4) if not ok then good,why=false,text end end
      end
    end
    check('the walk, the blow and the fall of '..name,good,why)
    -- The dead body lies on the ground, and it does not go through it.
    place(s,pose()) local up,feet=height(HEAD),height(FOOT)
    place(s,pose{fall=1}) check('the fall of '..name,height(HEAD)<up*.5 and height(HEAD)>0 and height(HIP)>0,height(HEAD)/up)
    check('the feet of '..name..' stand on the ground',feet>1 and feet<3.2,feet)
    -- The place of the voice, of the breath and of the look.
    for _,id in ipairs{'','roar','gaze','shout'} do if id=='' or s.acts[id] then
      local x,y,lift=models.mouth(s,.7,id=='' and pose() or blow(id,.6,.55))
      check('the mouth of '..name,x and abs(x)<3 and abs(y)<3 and lift>up*s.size*.4 and lift<up*s.size*1.6,lift)
    end end
  end

  -- The movements in the game ------------------------------------------------------
  -- Write the ends of all shapes of a body to a list, in pixels of a picture at double size.
  local function list() return {n=0,x=ffi.new('double[?]',1024),y=ffi.new('double[?]',1024),z=ffi.new('double[?]',1024),size=ffi.new('double[?]',1024),node=ffi.new('int[?]',1024)} end
  local function ends(s,c)
    local n=0
    local function put(k,x,y,z,r)
      local m=N+k*12
      c.x[n],c.y[n],c.z[n],c.size[n],c.node[n]=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11],r*Z[k],k
      n=n+1
    end
    for i=0,s.limbCount-1 do local p=s.limbs[i] put(p.n1,p.x1,p.y1,p.z1,p.r1) put(p.n2,p.x2,p.y2,p.z2,p.r2) end
    for i=0,s.eggCount-1 do local p=s.eggs[i] put(p.n,p.x,p.y,p.z,min(p.rx,p.ry,p.rz)) end
    for i=0,s.faceCount-1 do local p=s.faces[i] put(p.n1,p.x1,p.y1,p.z1,1) put(p.n2,p.x2,p.y2,p.z2,1) put(p.n3,p.x3,p.y3,p.z3,1) end
    c.n=n
  end
  -- Play a row of movements as the rules do it, with 60 pictures in one second. Each one has a name, a time, the moment of its blow
  -- and the pose that stays. run ends it sooner. Return the largest step of a part outside the blows, with its node and its movement.
  -- Then return the slide of the feet and the longest time without a change before a blow, in pictures.
  local function film(s,rows,see)
    local e={def={time=1.4},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0,target={x=2,y=0}}
    local now,a,b=0,list(),list()
    local step,node,part,slide,still,longest=0,0,nil,0,0,0
    local fx,fy,fz={},{},{}
    motion.update(e,s,now,64)
    for _=1,60 do now=now+1/60 motion.update(e,s,now,64) end
    draw(s,0,e.figure.pose,out) ends(s,a)
    for _,q in ipairs(rows) do
      local id,time,at=q[1],q[2],q[3]
      e.hold=q.hold
      if id=='dies' then e.body,e.age=true,0 elseif id then e.poseId,e.poseT,e.pose,e.poseAt=id,time,time,at end
      for f=1,(q.run or time)*60 do
        now=now+1/60
        e.pose=max(0,(e.pose or 0)-1/60)
        if e.body then e.age=e.age+1/60 end
        local g=motion.update(e,s,now,64)
        draw(s,0,g.pose,out) ends(s,b)
        local t=f/60
        local moved=0
        for i=0,b.n-1 do if a.size[i]>.3 and b.size[i]>.3 then moved=max(moved,(a.x[i]-b.x[i])^2+(a.y[i]-b.y[i])^2+(a.z[i]-b.z[i])^2)
          if not (at and t>at-.16 and t<at+.2) and moved>step*step then step,node,part=sqrt(moved),b.node[i],(id or q.hold or 'rest')..' '..t end end end
        if at and t<at then still=moved<.0025 and still+1 or 0 longest=max(longest,still) end
        for l=0,1 do
          local x,y,z=where(FOOT+l)
          if fx[l] and z<2 and fz[l]<2 and not e.body then slide=max(slide,sqrt((x-fx[l])^2+(y-fy[l])^2)*s.size) end
          fx[l],fy[l],fz[l]=x,y,z
        end
        if see then see(id or q.hold,t,g.pose,s) end
        a,b=b,a
      end
    end
    return step,node,part,slide,longest
  end
  -- The movements with a blow, their time and the moment of the blow.
  local blows={heavy={1.7,.9},sweep={1.5,.75},stomp={1.6,.9},throw={2.2,1.2},gaze={2.4,1.4},shout={1.7,.9},sniff={2.4,1.6},grab={1.3,.6}}
  local plain={flinch=.4,roar=1.6,burn=2.4,jerk=1.1,hand=4,look=3,count=4.6,drink=3.4,salute=1.6,cheer=1.8,stroke=3.4,shift=3.2,scratch=2.7,chime=2.4,argue=3.4,knock=2.6}
  -- The lowest point of the weapon above the ground, in pixels of the model. K.ground keeps it there.
  local function lowest(s) local h=1e9 local t=s.m.tips for i=1,#t,4 do h=min(h,select(3,where(TOOL,t[i],t[i+1],t[i+2]))-t[i+3]) end return h end
  for _,name in ipairs(people) do
    local s=look(name)
    -- With a foe and without one, no blade, no hammer and no club goes into the ground.
    for _,anger in ipairs{0,1} do
      local low,when=1e9,''
      for i=0,31 do
        for _,p in ipairs{pose{step=i/32,pace=1,anger=anger},pose{step=i/32,pace=1.15,run=1,anger=anger},pose{time=i/8,anger=anger}} do
          place(s,p) local h=lowest(s) if h<low then low,when=h,'at rest and in the walk' end
        end
      end
      for _,id in ipairs(s.acts) do for i=0,40 do
        place(s,blows[id] and blow(id,i/41,.55,{anger=anger}) or pose{act=id,u=i/41,k=1,anger=anger})
        local h=lowest(s) if h<low then low,when=h,id end
      end end
      check('the weapon of '..name..' stays above the ground',low>-2.8,('%.1f %s'):format(low,when))
    end
    for _,id in ipairs(s.acts) do
      local q=blows[id]
      if q then
        local step,node,part,slide,still=film(s,{{id,q[1],q[2]},{nil,.3}})
        check(name..' moves without a jump in '..id,step<64,('%.0f pixels of node %d in %s'):format(step,node,part))
        check('the feet of '..name..' in '..id,slide<1.2,slide)
        -- The longest rest before a blow is the high point of a heavy weapon.
        check(name..' does not freeze before the blow of '..id,still<=20,still)
      elseif plain[id] then
        local step,node,part,slide=film(s,{{id,plain[id]},{nil,.3}})
        check(name..' moves without a jump in '..id,step<52,('%.0f pixels of node %d in %s'):format(step,node,part))
        check('the feet of '..name..' in '..id,slide<1.2,slide)
      end
    end
  end
  -- A body that dies in the middle of a movement goes on from its pose. A raised weapon comes down at once, so only the movements
  -- without a blow count here.
  for _,name in ipairs(people) do
    local s=look(name)
    for _,id in ipairs(s.acts) do
      if plain[id] or stays[id] then
        local first=stays[id] and {nil,1.5,hold=id} or {id,plain[id],run=plain[id]*.45}
        local step,node,part=film(s,{first,{'dies',2.6}})
        check(name..' dies in '..id..' without a jump',step<64,('%.0f pixels of node %d in %s'):format(step,node,part))
        check(name..' lies on the ground after '..id,height(HEAD)<13,height(HEAD))
      end
    end
  end
  -- A hard hit breaks off a normal blow. The raised hand comes down in more than one picture. The limit is in pixels of the model.
  for _,name in ipairs(people) do
    local s=look(name)
    local worst,when=0,''
    for _,act in ipairs{'flinch','heavy','roar'} do for cut=6,26,5 do
      local e={def={time=1.4},x=0,y=0,z=0,fx=1,fy=0,cool=0}
      local x,y,z
      for i=1,60 do
        e.pose=max(0,(e.pose or 0)-1/60)
        if e.wind then e.wind=max(.001,e.wind-1/60) end
        if i==10 then e.wind=1.4*motion.wind elseif i==10+cut then
          local time=act=='flinch' and .3 or 1.4
          e.wind,e.poseId,e.poseT,e.pose,e.poseAt=nil,act,time,time,act=='heavy' and .8 or nil
        end
        place(s,motion.update(e,s,i/60,64).pose)
        local a,b,c=where(HAND+1)
        if i>=10+cut and i<30+cut then local d=sqrt((a-x)^2+(b-y)^2+(c-z)^2) if d>worst then worst,when=d,act..' after '..cut end end
        x,y,z=a,b,c
      end
    end end
    check('a hit breaks off the blow of '..name,worst<21.5,('%.1f in %s'):format(worst,when))
  end
  -- A blow with a moment from the rules has no second follow-through: nothing of it is left at the start and at the end.
  for _,name in ipairs(people) do for id,f in pairs(look(name).m.moves) do if f.curve and blows[id] then
    for _,u in ipairs{.02,.9} do
      local w,h,g=f.curve(u,pose{act=id,u=u,k=1,at=.5},f)
      check('the blow '..id..' of '..name..' is over',(id=='throw' or id=='gaze' or id=='sniff') or w+h+g==0,w+h+g)
    end
  end end end
  -- The shadow and the rings of the game follow the hips of the living bodies, and a body of stone has no such node.
  if models.trunks then
    for _,name in ipairs(people) do check('the shadow of '..name..' follows the body',models.trunks[cast[name].model]==HIP) end
    check('the shadow of a stone stays',not models.trunks.stone)
    local s=look('draugr')
    local p=pose{act='lie',u=1,k=1} models.trace(s,.8,p,out,0) check('the shadow of a body on the ground',p.wayx~=0 or p.wayy~=0)
    p=pose() models.trace(s,.8,p,out,0) check('the shadow of a body at rest',p.wayx==0 and p.wayy==0)
  end
  -- The poses with a beat get at least 12 new pictures in one second, and a body of stone gets none.
  local function pictures(s,hold)
    local e={def={time=1.4},x=0,y=0,z=0,fx=1,fy=0,cool=0,hold=hold}
    local n,key=0,nil
    for i=0,180 do
      local a=motion.update(e,s,i/60,64)
      if i>120 and a.key~=key then n=n+1 end
      key=a.key
    end
    return n
  end
  for name,hold in pairs{stone_dwarf_smith='forge',stone_dwarf_guard='cover',rime_giant='crushed',three_troll='cover'} do
    local n=pictures(look(name),hold) check('the pictures of '..name..' in '..hold,n>=12 and n<=24,n)
  end
  for name,most in pairs{draugr=4,stone_dwarf=5,rime_giant=9,three_troll=13} do local n=pictures(look(name)) check('the pictures of '..name..' at rest',n>1 and n<=most,n) end
  for _,name in ipairs{'stone_dwarf_stone','three_troll_stone'} do check('one picture is enough for '..name,pictures(look(name))==0) end
  -- The strong ones leave a streak behind the weapon. It starts at the point of the weapon and stays inside the picture.
  local TRAIL,tips=110,{draugr_chief=18,rime_giant=26,three_troll=23}
  for _,name in ipairs(people) do
    local s,tip=look(name),tips[name]
    check('the streak of '..name,(s.trailCount>0)==(tip~=nil) and (s.swing==true)==(tip~=nil))
    if tip then for _,id in ipairs{'','heavy','sweep'} do
      local good,why,near,wide=true,nil,0,0
      for i=0,16 do
        local t=1-.13+i*.012
        local function weights(t) return motion.blow(t,1,.9,.13,.5) end
        local w,h,f=weights(t)
        local p=pose{act=id~='' and id or nil,u=t/2,k=id~='' and 1 or 0,at=.5,wind=w,hit=h,follow=f,trail=1,anger=1}
        for j=0,8 do p.past[j*3],p.past[j*3+1],p.past[j*3+2]=weights(max(1-.13,t-j*.008)) end
        for a=0,7 do local ok,text=fits(s,p,a*pi/4) if not ok then good,why=false,text end end
        place(s,p)
        check('the streak of '..name..' shows',Z[TRAIL]==1)
        near,wide=max(near,apart(TRAIL,0,0,0,TOOL,tip,0,0)),max(wide,apart(TRAIL,0,0,0,TRAIL+16,0,0,0))
      end
      check('the streak of '..name..' '..id,good,why)
      check('it starts at the weapon of '..name,near<4,near)
      check('it is as long as the way of the weapon of '..name,wide>16 and wide<90,wide)
    end end
    place(s,pose{act='heavy',u=.5,k=1,at=.5,hit=1}) check('no streak without a way',Z[TRAIL]<=0 or not tip)
  end
  -- The breath of a roar is a cloud of balls: both ends of each capsule lie on one point, and the balls touch each other
  -- also while the cloud fades.
  for name,count in pairs{draugr=4,draugr_chief=4,rime_giant=5} do
    local s=look(name)
    local seen,round,whole=0,true,true
    local unit=name=='rime_giant' and 1 or 2.1
    for i=6,30 do
      place(s,pose{act='roar',u=i/40,k=1})
      for j=80,79+count do if Z[j]>.3 then
        local a,b,c=where(j,0,0,0) local d,e,f=where(j,3,0,2)
        seen,round=seen+1,round and abs(a-d)+abs(b-e)+abs(c-f)<.001
        whole=whole and (j==80 or far(80,j)<(Z[80]+Z[j])*unit)
      end end
    end
    check('the breath of '..name..' is a cloud',seen>20 and round,seen)
    check('the breath of '..name..' stays in one piece',whole)
  end
  -- Snow and earth splash up at a stomp, at a heavy blow and at each step, and nothing of it stays.
  for name,n in pairs{rime_giant=80,three_troll=60} do
    local s=look(name)
    local function drops(p) place(s,p) local k=0 for i=0,4 do if Z[n+i]>.3 then k=k+1 end end return k end
    for _,id in ipairs{'stomp','heavy'} do
      check('no splash before the '..id..' of '..name,drops(blow(id,.4,.55))==0)
      check('a splash at the '..id..' of '..name,drops(blow(id,.6,.55))==5,drops(blow(id,.6,.55)))
      check('the splash of '..name..' goes away',drops(blow(id,.98,.55))==0)
    end
    check('a splash at a step of '..name,drops(pose{step=.06,pace=1})==4 and drops(pose{step=.4,pace=1})==0)
    if name=='three_troll' then check('no earth flies while the troll rests',drops(pose{time=1.3})==0) end
  end
  -- The club goes up on an arc when a foe comes into view. The anger has 7 steps.
  for _,name in ipairs{'rime_giant','three_troll'} do
    local s=look(name)
    local x,y,z
    for i=0,7 do
      place(s,pose{anger=i/7})
      local a,b,c=where(TOOL,24,0,0)
      if x then local d=sqrt((a-x)^2+(b-y)^2+(c-z)^2)*2*s.size check('the club of '..name..' goes up without a jump',d<80,d) end
      x,y,z=a,b,c
    end
  end

  -- The feet stay in their places while they stand. The right leg of a draugr drags, so only his left foot counts.
  for name,speeds in pairs{draugr={.7,1.4,2},draugr_chief={.8,1.6,2.4},stone_dwarf={.8,1.4,2.6},rime_giant={.8,1.6,2.4},three_troll={.7,1.4,2.2}} do
    local s=look(name)
    for _,v in ipairs(speeds) do
      local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
      local px,pz={{},{}},{{},{}}
      for i=0,360 do
        local d=v*i/60
        e.x,e.y=d*e.fx,d*e.fy
        local a=motion.update(e,s,i/60,64)
        if i>120 then
          place(s,a.pose)
          for l=0,1 do local x,_,z=where(FOOT+l) px[l+1][i],pz[l+1][i]=x+d*motion.TILE/s.size,z end
        end
      end
      for l=1,s.model=='draugr' and 1 or 2 do
        -- A foot stands while it is at its lowest place.
        local low,first,slide,stands=1e9,nil,0,0
        for i=121,360 do low=min(low,pz[l][i]) end
        for i=121,360 do
          if pz[l][i]<low+.12 then first=first or px[l][i] slide,stands=max(slide,abs(px[l][i]-first)*s.size),stands+1 else first=nil end
        end
        check('foot '..l..' of '..name..' at speed '..v,slide<2.4 and stands>30 and low>1 and low<2.4,('slides %.1f, stands %d, height %.2f'):format(slide,stands,low))
      end
    end
  end

  -- The draugr ---------------------------------------------------------------------
  local EYE=28
  for _,name in ipairs{'draugr','draugr_chief'} do
    local s=look(name)
    -- He falls, lies there, takes a hit and a fire on the ground, blinks and gets up.
    local top,down=0,true
    place(s,pose()) local up=height(HEAD)
    local rows={{'collapse',1.3,hold='lie'},{nil,1.5,hold='lie'},{'flinch',.3,hold='lie'},{nil,.6,hold='lie'},{'burn',1.6,hold='lie'},{nil,.6,hold='lie'},{'blink',1.4,hold='lie'},{'rise',1.7},{nil,.6}}
    local dark,lit,early,late,last=0,true,0,0,nil
    local step,node,part=film(s,rows,function(id,t,p)
      if id=='collapse' and t<1 or id=='rise' or not id then return end
      -- A hit and a fire lift his head a little.
      if height(HEAD)>11.5 or height(HIP)>6 then down=false end
      local on=Z[EYE]>.5
      if id=='blink' then
        if last~=nil and on~=last then if t<.7 then early=early+1 else late=late+1 end end
        last=on
        if not on then dark=dark+1 end
      elseif not on then lit=false end
    end)
    check('the way of '..name..' to the ground and back',step<34,('%.0f pixels of node %d in %s'):format(step,node,part))
    check(name..' stays on the ground until he rises',down)
    check('the eyes of '..name..' stay lit on the ground',lit)
    check('the eyes of '..name..' blink faster and faster',early>=2 and late>early and dark>10,early..' '..late)
    place(s,pose()) check(name..' stands again',abs(height(HEAD)-up)<.01)
    -- A pause between blink and rise does not lift him, and the rules can also let him go without the movement rise.
    check('no gap before '..name..' rises',film(s,{{'collapse',1.3,hold='lie'},{nil,.5,hold='lie'},{'blink',1.4},{'rise',1.7},{nil,.3}})<34)
    check(name..' gets up on his own',film(s,{{nil,2,hold='lie'},{nil,2}})<40)
    -- He cannot fall again while he lies there.
    check(name..' does not fall two times',film(s,{{'collapse',1.3,hold='lie'},{nil,.8,hold='lie'},{'collapse',1.3,hold='lie'},{nil,.4,hold='lie'}})<34)
    -- The cloak lies on his back, so the mail does not come through it when he bends.
    local CLOTH,near,at=64,1e9,''
    for _,id in ipairs{'heavy','burn','roar','grab','sweep'} do for i=0,24 do
      place(s,blows[id] and blow(id,i/25,.55) or pose{act=id,u=i/25,k=1})
      for c=0,1 do
        local a,b,z=where(CLOTH+4+c) local d,e,f=where(CLOTH+5+c)
        local l,m,n=where(2,2.2,0,-.2)
        local far=sqrt(((a+d)/2-l)^2+((b+e)/2-m)^2+((z+f)/2-n)^2)
        if far<near then near,at=far,id..' '..i/25 end
      end
    end end
    check('the cloak of '..name..' hangs outside of the body',near>5.6,('%.1f in %s'):format(near,at))
    -- He lies on his back with his face to the sky, and the weapon is in his hand.
    local p=pose{act='lie',u=1,k=1}
    place(s,p)
    local x=where(HEAD) local hip=where(HIP) local foot=where(FOOT)
    check(name..' lies on his back',x<hip-6 and foot>hip+6)
    check(name..' keeps his weapon',far(HAND+1,TOOL)<4,far(HAND+1,TOOL))
    for a=0,7 do
      draw(s,a*pi/4,pose{act='lie',u=1,k=1},out)
      -- The axis of the face, from the camera: a number above 0 points to the player.
      check('the player sees the eyes of '..name,N[HEAD*12+8]/(2*s.size)>.25,N[HEAD*12+8]/(2*s.size))
    end
    -- The eyes go out only when he is dead, on his feet and also on the ground.
    place(s,pose{fall=.5}) check('the eyes of '..name..' in his last fall',Z[EYE]==1)
    place(s,pose{fall=1}) check('the eyes of '..name..' go out',Z[EYE]==0)
    local after
    film(s,{{'collapse',1.3,hold='lie'},{nil,.5,hold='lie'},{'dies',1.6}},function(id) after=Z[EYE] if id=='dies' then check(name..' dies on the ground',height(HEAD)<9.5) end end)
    check('the eyes of '..name..' go out on the ground',after==0)
    -- The right foot drags: it never leaves the ground, and the left one does.
    local left,right=0,0
    for i=0,31 do place(s,pose{step=i/32,pace=1}) left,right=max(left,height(FOOT)),max(right,height(FOOT+1)) end
    check('the dragging leg of '..name,right<3.4 and left>4.4,('%.1f %.1f'):format(left,right))
  end
  -- The head hangs until he sees a foe, and it jerks up.
  do
    local s=look('draugr')
    place(s,pose()) local _,_,low=where(HEAD,4,0,0)
    place(s,pose{anger=1}) local _,_,high=where(HEAD,4,0,0) check('a foe lifts the head of a draugr',high>low+1.2,high-low)
    place(s,pose{act='jerk',u=.3,k=1}) local x,_,z=where(HEAD,4,0,0) place(s,pose()) local x2,_,z2=where(HEAD,4,0,0)
    check('the head of a draugr jerks up',z>z2+1.5,z-z2)
  end

  -- The stone dwarfs ----------------------------------------------------------------
  -- The brightness of the head of the hammer: green and blue rise when it turns from red to white.
  for _,name in ipairs{'stone_dwarf','stone_dwarf_smith'} do
    local s=look(name)
    local function heat(p) place(s,p) local q=s.faces[s.m.hot] return q.r,q.g,q.b end
    local r,g,b=heat(pose())
    check('the hammer of '..name..' is red',r>180 and g<90 and b<60,r..' '..g..' '..b)
    r,g,b=heat(blow('heavy',.44,.5)) check('it is white before a heavy blow',r>240 and g>220 and b>200,r..' '..g..' '..b)
    r,g,b=heat(blow('heavy',.05,.5)) check('it is red at the start of a heavy blow',g<110 and b<90,r..' '..g..' '..b)
    r,g,b=heat(blow('sweep',.44,.5)) check('it stays red in a sweep',g<90 and b<60,r..' '..g..' '..b)
    r,g,b=heat(pose{anger=1}) check('it is red again',r>180 and g<90 and b<60)
  end
  local SMILE,FACE,COIN,MUG,TONGS,ANVIL=32,35,60,64,66,68
  for _,name in ipairs{'stone_dwarf','stone_dwarf_guard','stone_dwarf_smith'} do
    local s=look(name)
    place(s,pose()) local up=height(HEAD)
    check(name..' does not smile',Z[SMILE]<.1)
    place(s,pose{extra=1}) check(name..' smiles at a customer',Z[SMILE]==1 and Z[FACE]==1)
    -- Light: he bends down, and his arm or his shield is in front of his face.
    place(s,pose{act='cover',u=1,k=1}) check(name..' bends in the light',height(HEAD)<up-3,up-height(HEAD))
    local x=where(HEAD) local ax,ay,az=where(name=='stone_dwarf_guard' and 33 or 14)
    local bx,by,bz=where(HAND)
    check(name..' hides his face',max(ax,bx)>x+3 and min(abs(by),abs(ay))<5 and max(az,bz)>height(HEAD)-5,('%.1f %.1f %.1f, head %.1f %.1f'):format(bx,by,bz,x,height(HEAD)))
    place(s,pose{act='count',u=.5,k=1}) check(name..' counts gold',Z[COIN]==1 and far(HAND,COIN)<6 and Z[SMILE]==1)
    place(s,pose{act='drink',u=.55,k=1}) check(name..' drinks',Z[MUG]==1 and far(HEAD,MUG)<8.5 and Z[FACE]==1,far(HEAD,MUG))
    place(s,pose()) check(name..' puts the mug away',Z[MUG]==0 and Z[COIN]==0)
    place(s,pose{act='sit',u=1,k=1}) check(name..' sits',height(HIP)<5 and height(HEAD)<up-4)
    -- He is almost as wide as high.
    draw(s,0,pose(),out) local x0,y0,x1,y1=Rig.bounds()
    check('the form of '..name,(x1-x0)/(y1-y0)>.6,(x1-x0)/(y1-y0))
  end
  -- The blow of the smith lands on the iron that lies on his anvil.
  do
    local s=look('stone_dwarf_smith')
    local near=1e9
    for i=0,63 do
      place(s,pose{act='forge',u=1,k=1,time=i/16})
      check('the anvil stands on the ground',height(ANVIL)>1 and height(ANVIL)<2.4 and far(TONGS,ANVIL)<14)
      near=min(near,apart(TOOL,9,0,-3.5,TONGS,8,0,0))
    end
    check('the hammer meets the iron',near<2.5,near)
  end

  -- Stone ---------------------------------------------------------------------------
  local function grey(q) return max(q.r,q.g,q.b)-min(q.r,q.g,q.b)<=14 end
  -- Return the number of shapes with a colour on the lower and on the upper half of a body.
  local function coloured(s)
    local low,high=0,0
    local alive=s.m.alive or {}
    for i=0,s.limbCount-1 do local q=s.limbs[i]
      if not grey(q) and not alive[q.r*65536+q.g*256+q.b] then if height(q.n1)<height(HIP) then low=low+1 else high=high+1 end end
    end
    return low,high
  end
  for _,name in ipairs{'stone_dwarf','stone_dwarf_guard','stone_dwarf_smith','three_troll'} do
    local s,t=look(name),look(name..'_stone')
    check('shapes of '..name..' as stone',t.shapes<=most[name..'_stone'] and t.shapes>s.shapes,t.shapes)
    -- The feet stop first. Then the stone climbs to the head.
    place(s,pose())
    local paint={} for i=0,s.limbCount-1 do local q=s.limbs[i] paint[i]={q.r,q.g,q.b,q.a} end
    local low0,high0=coloured(s)
    place(s,pose{act='petrify',u=.1,k=1}) local low,high=coloured(s) check(name..' has colours at first',low+high>=low0+high0-4,low+high-low0-high0)
    place(s,pose{act='petrify',u=.5,k=1}) low,high=coloured(s) check('the feet of '..name..' are stone first',low<low0*.5 and high>high0*.3,low..' '..high)
    local last=1e9
    for i=2,9 do place(s,pose{act='petrify',u=i/10,k=1}) low,high=coloured(s) check('the stone climbs on '..name,low+high<=last+3) last=low+high end
    place(s,pose{act='petrify',u=.96,k=1}) low,high=coloured(s) check(name..' is stone',low+high==0,low+high)
    -- The look of stone goes on from this pose, so the change does not show.
    local d=0
    local spots={}
    place(s,pose{act='petrify',u=.99,k=1}) for n=1,85 do spots[n]={where(n)} end
    place(t,pose()) for n=1,85 do local x,y,z=where(n) if Z[n]>0 then d=max(d,abs(x-spots[n][1]),abs(y-spots[n][2]),abs(z-spots[n][3])) end end
    check('the stone of '..name..' keeps the pose',d<.02,d)
    -- The colours come back in the next life.
    place(s,pose())
    local same=true for i=0,s.limbCount-1 do local q=s.limbs[i] if q.r~=paint[i][1] or q.g~=paint[i][2] or q.b~=paint[i][3] or q.a~=paint[i][4] then same=false end end
    check('the colours of '..name..' come back',same)
    -- Stone never moves.
    local n=draw(t,1,pose(),old)
    for _,p in ipairs{pose{time=1.3},pose{act='flinch',u=.4,k=1},pose{wind=1},pose{step=.4,pace=1},pose{anger=1,which=2}} do check(name..' as stone does not move',draw(t,1,p,out)==n and gap(out,old,n)==0) end
    check(name..' as stone has no small movement',not t.idle and #t.acts==0)
    -- The stone falls apart into a heap.
    draw(t,0,pose(),out) local _,y0=Rig.bounds()
    for i=0,24 do for a=0,7 do check('the pictures of the heap of '..name,fits(t,pose{fall=i/24},a*pi/4)) end end
    draw(t,0,pose{fall=1},out) local _,y1=Rig.bounds()
    check('the heap of '..name,y1>y0*.62,y1/y0)
  end
  -- The plants of the troll live on.
  do
    local s,t=look('three_troll'),look('three_troll_stone')
    local green=0
    for i=0,t.limbCount-1 do local q=t.limbs[i] if q.g>q.r+20 and q.g>q.b+20 then green=green+1 end end
    for i=0,t.eggCount-1 do local q=t.eggs[i] if q.g>q.r+20 and q.g>q.b+20 then green=green+1 end end
    check('the moss and the pines on the stone',green>=12 and next(s.m.alive),green)
  end
  -- Each person and each animal can become stone. The trial rows live only here.
  for name,still in pairs{farmer=false,knight=false,noble=false,healer=false,mage={act='cast',u=.4},orc=false,wolf=false,deer=false,spider=false,boar=false} do
    local row
    Stone.look(function(id,model,o) row={model=model,o=o} check('the name of a stone',id==name..'_stone') end,name..'_stone',cast[name],still or nil)
    local s=models.look(row.model,row.o)
    local body=look(name)
    check('shapes of a stone '..name,s.shapes>30 and s.shapes<body.shapes+40,s.shapes)
    for i=0,s.limbCount-1 do local q=s.limbs[i] if not (grey(q) or q.g>q.r+15) then check('a stone '..name..' is grey',false,q.r..' '..q.g..' '..q.b) end end
    local good,why=true
    for a=0,7 do for _,p in ipairs{pose(),pose{fall=.4},pose{fall=1}} do local ok,text=fits(s,p,a*pi/4) if not ok then good,why=false,text end end end
    check('the pictures of a stone '..name,good,why)
    models.mouth(s,.7,pose())
    -- The living one keeps its colours.
    local colour=0 for i=0,body.limbCount-1 do if not grey(body.limbs[i]) then colour=colour+1 end end
    check('the living '..name..' has colours',colour>4,colour)
  end
  check('a stone needs a figure',not pcall(Stone.look,function() end,'x',nil) and not pcall(Stone.look,function() end,'x',{model='human',o={mount={}}}))

  -- The rime giant -------------------------------------------------------------------
  do
    local s=look('rime_giant')
    local GLINT,BEAM,ICE,BLOCK,PILLAR,CHIN=26,29,30,86,88,5
    place(s,pose{anger=1}) local up,rest=height(HEAD),where(HEAD)
    -- The look: the head goes down, the icicles hit each other for a full second, and then the eyes shine white.
    local low,turns,shine,early,late,last,way=1e9,0,0,0,0,nil,0
    film(s,{{'gaze',2.4,1.4}},function(_,t)
      if t<1.24 then
        low=min(low,height(HEAD))
        early=max(early,Z[BEAM],Z[GLINT])
        local _,y=where(ICE+3,9,0,0)
        if t>.3 then
          if last then local d=y-last if abs(d)>.05 then if d*way<0 then turns=turns+1 end way=d end end
          last=y
        end
      elseif t>1.42 and t<1.7 then
        late=max(late,height(HEAD)) shine=max(shine,min(Z[BEAM],Z[GLINT],Z[GLINT+1]))
        check('the eyes are white',s.limbs[s.m.eyes].r>240)
      end
    end)
    check('the head of the giant goes down before the look',low<up-4,up-low)
    check('the icicles rattle for a second',turns>=12,turns)
    check('no light before the look',early==0,early)
    check('the head goes up and both eyes shine',late>low+5 and shine>.8,late-low)
    place(s,pose()) check('the light goes out',Z[BEAM]==0 and Z[GLINT]==0 and s.limbs[s.m.eyes].r<160)
    -- The pillar lies on his back while he pushes on one knee, and it is gone when he stands again.
    place(s,pose{act='crushed',u=1,k=1}) check('one knee on the ground',height(SHIN+1)<5.2 and height(SHIN)>5 and height(HEAD)<up-5 and Z[PILLAR]==1,height(SHIN+1))
    check('the pillar lies on his back',far(PILLAR,CHEST)<14 and height(PILLAR)>height(CHEST),far(PILLAR,CHEST))
    local step,node,part=film(s,{{nil,1.5,hold='crushed'},{'shrug',1.8},{nil,.4}})
    check('the giant throws the pillar off',step<40 and Z[PILLAR]==0,('%.0f pixels of node %d in %s'):format(step,node,part))
    -- A hit shakes him below the pillar, and the pillar stays. He can get up at once after it.
    local least=1e9
    step,node,part=film(s,{{nil,1.5,hold='crushed'},{'flinch',.3,hold='crushed'},{nil,.5,hold='crushed'}},function(_,t,p) if p.below then least=min(least,Z[PILLAR]) end end)
    check('the pillar stays after a hit',step<24 and least==1 and Z[PILLAR]==1,('%.0f pixels of node %d in %s'):format(step,node,part))
    step,node,part=film(s,{{nil,1.5,hold='crushed'},{'flinch',.3,hold='crushed'},{'shrug',1.8},{nil,.4}})
    check('the giant gets up after a hit',step<40 and Z[PILLAR]==0,('%.0f pixels of node %d in %s'):format(step,node,part))
    -- He dies while the pillar comes down, and after a hit below it.
    for _,q in ipairs{{{nil,.45,hold='crushed'}},{{nil,1.5,hold='crushed'},{'flinch',.3,hold='crushed',run=.15}}} do
      q[#q+1]={'dies',2.6}
      step,node,part=film(s,q)
      check('the giant dies below the pillar',step<48 and Z[PILLAR]==1 and height(HEAD)<13,('%.0f pixels of node %d in %s'):format(step,node,part))
    end
    -- The light of the look is in front of his face, so a player behind him does not see it.
    for _,q in ipairs{{0,true},{4,false}} do
      draw(s,q[1]*pi/4,blow('gaze',.64,.55),out)
      check('the light of the look from '..q[1],(Z[BEAM]>.5)==q[2] and (Z[GLINT]>.5)==q[2],Z[BEAM])
    end
    -- The block of ice is in his hand until the blow.
    place(s,blow('throw',.42,.55)) check('the block in his hand',Z[BLOCK]==1 and far(HAND,BLOCK)<9 and height(BLOCK)>25,far(HAND,BLOCK))
    place(s,blow('throw',.6,.55)) check('the block flies',Z[BLOCK]==0)
    place(s,blow('throw',.05,.55)) check('the block is in the ground at first',Z[BLOCK]==0)
    -- Seven icicles that hang down.
    for i=0,6 do place(s,pose()) local _,_,a=where(ICE+i) local _,_,b=where(ICE+i,5,0,0) check('an icicle hangs down',b<a-4) end
    -- He falls like a tree: his body stays straight while he tips.
    for _,f in ipairs{.5,.6,.7} do
      place(s,pose{fall=f})
      local x,_,z=where(HIP) local x1,_,z1=where(CHEST) local x2,_,z2=where(FOOT)
      local a,b=math.atan2(x1-x,z1-z),math.atan2(x-x2,z-z2)
      check('the giant falls stiffly',abs(a-b)<.55,a-b)
    end
    -- The ground shakes under each step: the body is lowest shortly after a foot meets the ground.
    local dip,when=1e9,0
    for i=0,31 do place(s,pose{step=i/64,pace=1}) if height(HEAD)<dip then dip,when=height(HEAD),i/64 end end
    check('each step shakes the giant',when>.02 and when<.26,when)
    check('he is as high as 1.8 persons',s.size>1.7 and up*s.size>40,up*s.size)
    check('he looks around',s.acts.look and rest)
  end

  -- The troll with three heads ----------------------------------------------------------
  do
    local s=look('three_troll')
    local SKULL,JAW,NOSE,EYES,ROCK,WAVE,CLUB=27,30,33,36,66,78,18
    local count={2,2,3}
    local base=s.o.nose
    -- Return the head with a red nose, 0 for none, and false for more than one.
    local function red()
      local h,all=0,0
      for i=1,3 do
        local n=0
        for j=s.m.nose[i],s.m.nose[i]+count[i]-1 do local q=s.limbs[j] if q.r>225 and q.g<100 and q.b<80 and q.a==16 then n=n+1 end end
        if n==count[i] then h=h==0 and i or false elseif n>0 then return false end
        all=all+n
        if n==0 then local q=s.limbs[s.m.nose[i]] if q.r~=floor(base/65536) or q.g~=floor(base/256)%256 or q.a~=0 then return false end end
      end
      -- The red of a nose does not paint another part of the troll.
      for i=0,s.limbCount-1 do local q=s.limbs[i] if q.r>225 and q.g<100 and q.b<80 and q.a==16 then all=all-1 end end
      return all==0 and h
    end
    -- The nose turns red within .2 seconds and gets its colour back.
    for h=1,3 do
      local p=pose{which=h}
      for i=1,12 do p.time=i/60 place(s,p) end
      check('the head that acts next, '..h,red()==h,red())
      -- It looks at the foe, also when the others look around.
      local a=N+(SKULL+h-1)*12
      local w=N+WORLD*12
      local k=N[0]^2+N[4]^2+N[8]^2
      check('head '..h..' turns to the foe',(a[0]*w[0]+a[4]*w[4]+a[8]*w[8])/k>.9)
      p.which=nil for i=1,12 do p.time=i/60 place(s,p) end
      check('the nose of head '..h..' is calm again',red()==0,red())
      -- In a normal blow, the head that the rules chose has the red nose.
      p=pose{striker=h,wind=1} for _=1,12 do place(s,p) end check('head '..h..' strikes',red()==h)
    end
    for id,h in pairs{shout=1,throw=2,sniff=3} do
      local p
      film(s,{{id,blows[id][1],blows[id][2]}},function(_,t) if abs(t-blows[id][2]-.1)<.01 then p=red() end end)
      check(id..' belongs to head '..h,p==h,p)
    end
    -- Each head looks around in its own time.
    local way={{},{},{}}
    for i=0,31 do
      place(s,pose{time=i/8})
      for h=1,3 do local x,y=where(SKULL+h-1) local a,b=where(SKULL+h-1,1,0,0) way[h][i]=math.atan2(b-y,a-x) end
    end
    for h=1,3 do
      local lo,hi=9,-9 for i=0,31 do lo,hi=min(lo,way[h][i]),max(hi,way[h][i]) end
      check('head '..h..' looks around',hi-lo>.6,hi-lo)
      local other=h%3+1
      local d=0 for i=0,31 do d=max(d,abs(way[h][i]-way[other][i])) end
      check('the heads '..h..' and '..other..' look at different places',d>.6,d)
    end
    -- The nose finds the place of the hero.
    for _,g in ipairs{{3,2},{3,0},{2,-2}} do
      local p=pose{act='sniff',k=1,at=.66,goal=g}
      for i=0,60 do p.u=i/60*.75 place(s,p) end
      local x,y=where(SKULL+2) local a,b=where(SKULL+2,1,0,0)
      local cx,cy=where(CHEST) local dx,dy=where(CHEST,1,0,0)
      local d=math.atan2(b-y,a-x)-math.atan2(dy-cy,dx-cx)-max(-1.2,min(1.2,math.atan2(g[2],g[1])))
      check('the nose points to the hero',abs(d)<.12,d)
    end
    -- The stone, the waves of the voice, and the hands on the ears.
    place(s,blow('throw',.42,.55)) check('the stone in the left hand',far(HAND,ROCK)<9 and Z[ROCK]==1,far(HAND,ROCK))
    place(s,blow('throw',.6,.55)) check('the stone flies',Z[ROCK]==0)
    place(s,blow('shout',.4,.5)) check('no wave before the shout',Z[WAVE]==0)
    place(s,blow('shout',.6,.5)) check('a wave leaves the mouth',Z[WAVE]>.3)
    place(s,pose{act='cover',u=1,k=1})
    check('the hands cover the ears',far(HAND,SKULL,.2,5.5,2)<3 and far(HAND+1,SKULL+2,.2,-5.5,2)<3,far(HAND,SKULL,.2,5.5,2))
    check('the tree lies on the ground',height(CLUB)<5 and select(3,where(CLUB,20,0,0))<6)
    -- Three voices: the mouths open one after the other.
    local top,when={0,0,0},{}
    film(s,{{'roar',1.8}},function(_,t) for h=0,2 do local _,_,a=where(SKULL+h,3,0,-3) local _,_,b=where(JAW+h,3,0,-3) if a-b>top[h+1]+.01 then top[h+1],when[h+1]=a-b,t end end end)
    check('three voices, one after the other',when[1]<when[2] and when[2]<when[3] and min(top[1],top[2],top[3])>1.2,('%.1f %.1f %.1f'):format(when[1],when[2],when[3]))
    -- The eyes of the heads go out one after the other in his last fall.
    local dead={}
    for i=0,40 do place(s,pose{fall=i/40}) for h=1,3 do if not dead[h] and Z[EYES+h-1]==0 then dead[h]=i end end end
    check('the heads die one after the other',dead[1] and dead[2] and dead[3] and dead[3]<dead[1] and dead[1]<dead[2])
    -- The nose of one head never goes through the skull of another one.
    local tips={{5.4,0,-1.2},{6,0,-4.6},{11.6,0,-2.4}}
    for _,id in ipairs{'','argue','roar','shout','sniff','scratch','cover','throw','heavy','sweep','stomp','knock','petrify'} do
      local near,who=1e9,''
      local p=pose()
      for i=0,62 do
        local q=id=='' and pose{time=i/16} or blows[id] and blow(id,i/63,.55) or pose{act=id,u=i/63,k=1}
        for k,v in pairs(q) do p[k]=v end
        if id=='' then p.act=nil end
        place(s,p)
        for h=1,3 do for o=1,3 do if o~=h then for t=.5,1,.25 do
          local d=far(SKULL+o-1,NOSE+h-1,tips[h][1]*t,0,tips[h][3]*t)
          if d<near then near,who=d,h..' and '..o..' at '..i end
        end end end end
      end
      check('the noses in '..(id=='' and 'rest' or id),near>5.4,('%.1f %s'):format(near,who))
    end
    check('the great figure of the north',s.size>=2 and s.shapes>150)
  end

  -- In the game --------------------------------------------------------------------------
  -- The rows of the creatures come with a later part. These trial rows show that the rules can use the looks.
  local before=0 for _ in pairs(X.creatures) do before=before+1 end
  local rows={draugr='orc',draugr_chief='troll',stone_dwarf='orc',stone_dwarf_guard='orc',stone_dwarf_smith='orc',rime_giant='ettin',three_troll='ettin'}
  for name,like in pairs(rows) do
    local id='test_'..name
    local c={}
    for k,v in pairs(X.creatures[like]) do c[k]=v end
    c.id,c.look=id,name
    X.creatures[id]=c
    kit.new() kit.strong() kit.clean()
    local h=kit.hero()
    h.max,h.hp=1e6,1e6
    local m=G.spawn(id,h.x+1.6,h.y,{target=h,alert=60})
    m.hp,m.max=1e6,1e6
    local now=0
    local function go(t)
      for _=1,t*30 do run(1/30) now=now+1/30 local a=motion.update(m,look(name),now,64) check('a picture of '..name..' in the game',fits(look(name),a.pose,a.angle)) end
    end
    go(3) check(name..' fights the hero',h.hp<1e6)
    for _,act in ipairs{'heavy','roar',name=='rime_giant' and 'gaze' or name=='three_troll' and 'shout' or name:find('draugr') and 'grab' or 'stomp'} do
      G.act(m,act,1.6,act~='roar' and .8 or nil) go(.5)
      check(name..' shows '..act,m.figure.pose.act==act,m.figure.pose.act) go(1.4)
    end
    X.creatures[id]=nil
    kit.clean()
  end
  local after=0 for _ in pairs(X.creatures) do after=after+1 end
  check('no trial row stays',after==before,after-before)
end
return T

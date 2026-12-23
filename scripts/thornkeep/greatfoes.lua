-- The rules test of the great foes of the land: Medusa, Old Scree, Hrym of the Ice, the Drowned Queen and her sailors.
local T={}
-- The most shapes of each figure.
local most={medusa=200,old_scree=230,hrym=230,drowned_queen=200,drowned_sailor=90,drowned_sailor_anchor=90,drowned_sailor_harpoon=90}
function T.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end

function T.test(kit)
  local G,X,check=kit.G,kit.X,kit.check
  local ffi=require 'ffi'
  local models,cast,motion,Rig=require 'models',require 'cast',require 'motion',require 'rig'
  local abs,max,min,sqrt,pi,floor,cos,sin=math.abs,math.max,math.min,math.sqrt,math.pi,math.floor,math.cos,math.sin
  local N,Z=Rig.N,Rig.Z
  local HIP,CHEST,HEAD,FOOT,FORE,HAND,GROUND,TOOL,GUARD=1,3,4,10,14,16,5,18,19
  local out=ffi.new('tk_shape[?]',1024)
  local new,old=ffi.new('double[?]',1024*7),ffi.new('double[?]',1024*7)
  local names,looks={'medusa','old_scree','hrym','drowned_queen','drowned_sailor','drowned_sailor_anchor','drowned_sailor_harpoon'},{}
  for _,name in ipairs(names) do local c=cast[name] looks[name]=models.look(c.model,c.o) end
  local function show(...) if os.getenv'SHOW' then print(...) end end

  -- Helpers ----------------------------------------------------------------------
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=false,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0,turn=0,hop=0,form=1,blows=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(look,angle,p) ffi.fill(out,ffi.sizeof(out)) return models.trace(look,angle,p,out,0) end
  -- One wrong number makes the whole sum wrong.
  local function good(n)
    local sum=0
    for i=0,n-1 do local s=out[i] sum=sum+abs(s.ax)+abs(s.ay)+abs(s.az)+abs(s.aw)+abs(s.bx)+abs(s.by)+abs(s.bz)+abs(s.bw)+abs(s.cx)+abs(s.cy)+abs(s.cz)+abs(s.cw) end
    return sum<1e9
  end
  -- Write three points and the size of each shape, in pixels at double size. A hidden shape has the size 0.
  local function snap(look,to)
    local k,i=Rig.k,0
    local function point(n,x,y,z,j) local m=N+n*12 to[i+j],to[i+j+1]=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7] end
    for q=0,look.limbCount-1 do
      local l=look.limbs[q]
      point(l.n1,l.x1,l.y1,l.z1,0) point(l.n2,l.x2,l.y2,l.z2,2) point(l.n2,l.x2,l.y2,l.z2,4)
      to[i+6]=Z[l.n1]>0 and max(l.r1*Z[l.n1],l.r2*Z[l.n2])*k or 0 i=i+7
    end
    for q=0,look.eggCount-1 do
      local l=look.eggs[q]
      local m=N+l.n*12
      for j=0,4,2 do point(l.n,l.x,l.y,l.z,j) end
      to[i+6]=Z[l.n]*max(l.rx*sqrt(m[0]^2+m[4]^2+m[8]^2),l.ry*sqrt(m[1]^2+m[5]^2+m[9]^2)) i=i+7
    end
    for q=0,look.faceCount-1 do
      local l=look.faces[q]
      point(l.n1,l.x1,l.y1,l.z1,0) point(l.n2,l.x2,l.y2,l.z2,2) point(l.n3,l.x3,l.y3,l.z3,4)
      to[i+6]=Z[l.n1]>0 and 9 or 0 i=i+7
    end
    return i
  end
  -- Return the largest way of a part between two pictures. A part that grows or goes away does not count.
  local function way(n)
    local d=0
    for i=0,n-1,7 do if new[i+6]>1.5 and old[i+6]>1.5 then for j=i,i+4,2 do d=max(d,(new[j]-old[j])^2+(new[j+1]-old[j+1])^2) end end end
    return sqrt(d)
  end
  -- Return the place of a node, or of a point on its axis, in units of the figure: forward, left and up from the feet or from the node b.
  local function place(n,far,b)
    local m,q=N+n*12,N+(b or GROUND)*12
    local x,y,z=m[3]-q[3]+m[0]*(far or 0),m[7]-q[7]+m[4]*(far or 0),m[11]-q[11]+m[8]*(far or 0)
    local k=q[0]^2+q[4]^2+q[8]^2
    return (q[0]*x+q[4]*y+q[8]*z)/k,(q[1]*x+q[5]*y+q[9]*z)/k,(q[2]*x+q[6]*y+q[10]*z)/k
  end
  -- Return the direction of an axis of a node: 0 is its way forward and 2 its way up.
  local function axis(n,i)
    local m,q=N+n*12+i,N+GROUND*12
    local k=q[0]^2+q[4]^2+q[8]^2
    return (q[0]*m[0]+q[4]*m[4]+q[8]*m[8])/k,(q[1]*m[0]+q[5]*m[4]+q[9]*m[8])/k,(q[2]*m[0]+q[6]*m[4]+q[10]*m[8])/k
  end
  local function tall() local _,y0=Rig.bounds() return -y0 end
  -- Return the height of the highest part of the body above the ground, in units of the figure.
  local function top() local z=0 for _,n in ipairs{1,3,4,8,9,12,13} do if Z[n]>0 then z=max(z,(select(3,place(n)))) end end return z end
  local function far(a,b) local x,y,z=place(a) local u,v,w=place(b) return sqrt((x-u)^2+(y-v)^2+(z-w)^2) end

  -- The pictures -----------------------------------------------------------------
  local needs={
    medusa={'flinch','roar','heavy','sweep','shot','volley','gaze','cast','raise','wing','leap','hiss','hide','sit','comb'},
    scree={'flinch','roar','heavy','sweep','stomp','throw','crack','kneel','sleep','wake'},
    hrym={'flinch','roar','heavy','sweep','slam','throw','breath','stomp','guard','break','kneel'},
    sea_queen={'flinch','roar','heavy','sweep','cast','raise','sing','grab','sink','rise','weep'},
    sailor={'flinch','roar','heavy','sweep','grab','sink','rise'}}
  -- The numbers in e.extra that a body knows.
  local extras={old_scree={1,2,3,4},hrym={1}}
  for _,name in ipairs(names) do
    local look=looks[name]
    check('shapes of '..name,look.shapes<=most[name],look.shapes)
    check('the number of movements of '..name,#look.acts<=20,#look.acts)
    for _,id in ipairs(needs[look.model]) do check(name..' knows '..id,look.acts[id]) end
    check('the small movements of '..name,#look.idle>=2 and #look.idle<=4)
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>1) end
    -- A second core draws a figure from its options, so they hold only numbers, words and tables of them.
    local function plain(t) for k,v in pairs(t) do local kind=type(v) if kind=='table' and not plain(v) or kind=='function' or kind=='userdata' or kind=='cdata' then return false end end return true end
    check('the options of '..name,plain(cast[name].o))
    -- Look at a list of poses from 8 sides.
    local deepest,widest=0,0
    local function film(id,list)
      local sane,deep,wide,high=true,0,0,0
      for _,o in ipairs(list) do for a=0,7 do
        local n=draw(look,a*pi/4,pose(o))
        sane=sane and n<=look.shapes and good(n)
        for i=0,n-1 do if out[i].a<32 then deep=max(deep,abs(out[i].az)+out[i].aw,abs(out[i].bz)+out[i].bw) end end
        local x0,y0,x1,y1=Rig.bounds()
        wide,high=max(wide,x1-x0),max(high,y1-y0)
      end end
      check('numbers of '..name..' '..id,sane)
      check('the picture of '..name..' '..id,wide<=1000 and high<=500 and deep<=250,('%d by %d pixels, depth %d'):format(wide,high,deep))
      deepest,widest=max(deepest,deep),max(widest,wide)
    end
    local list={}
    for i=0,7 do
      local u=i/8
      for _,o in ipairs{{time=u*4},{time=u*4,anger=1},{pace=1,step=u},{pace=1,step=u,anger=1},{pace=1,run=1,step=u},{fall=u+.125},{wind=1-u,hit=u,blows=i%2},{hit=1-u,follow=u,blows=i%2,pace=.5,step=u}} do
        list[#list+1]=o
        for _,extra in ipairs(extras[name] or {}) do local q={extra=extra} for k,v in pairs(o) do q[k]=v end list[#list+1]=q end
      end
    end
    film('on its feet',list)
    for _,id in ipairs(look.acts) do
      list={}
      for i=0,12 do
        local u=i/12
        local wind,hit,follow=u<.42 and min(1,u*5) or 0,u>=.42 and u<.55 and 1 or 0,u>=.55 and 1-(u-.55)/.45 or 0
        list[#list+1]={act=id,u=u*.99,k=1,at=.5,wind=wind,hit=hit,follow=follow,extra=i%5}
        list[#list+1]={act=id,u=u*.99,k=1,free=true}
        if i%2==0 then list[#list+1]={act=id,u=1,k=u,time=u*3.9,anger=i%4/2} end
        if i%3==0 then list[#list+1]={act=id,u=1,k=1,pace=1,step=u,time=u*3} end
      end
      -- A blow can come at the first moment of a movement.
      list[#list+1]={act=id,u=0,k=.2,at=0,wind=.6,hit=.4}
      film(id,list)
      -- A movement shows, and without a weight it leaves the normal pose alone.
      local moves,rest=0,0
      draw(look,1,pose{time=.5}) snap(look,old)
      for i=1,9 do draw(look,1,pose{act=id,u=i/10,k=1,time=.5}) moves=max(moves,way(snap(look,new))) end
      draw(look,1,pose{act=id,u=1,k=1,time=.5}) moves=max(moves,way(snap(look,new)))
      draw(look,1,pose{act=id,u=.7,k=0,time=.5}) rest=way(snap(look,new))
      check(name..' moves in '..id,moves>6,moves)
      -- A plate or a piece of ice that falls does not wait for the weight of the pose.
      if id~='crack' and id~='break' then check('the end of '..name..' '..id,rest<.1,rest) end
    end
    show(name,look.shapes..' shapes','width '..floor(widest),'depth '..floor(deepest))
  end

  -- The garbage ------------------------------------------------------------------------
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
    local most,where=0,'rest'
    for _,id in ipairs(look.acts) do local b=garbage(look,pose{act=id,k=1,at=.5}) if b>most then most,where=b,id end end
    for _,o in ipairs{{},{pace=1,run=1},{fall=.5},{fall=1}} do local b=garbage(look,pose(o)) if b>most then most,where=b,o.fall and 'fall' or 'rest' end end
    show(name,'garbage',most,where)
    check('the poses of '..name..' make no tables',kit.lean(most),('%s %.0f'):format(where,most))
  end

  -- The movements in the game ------------------------------------------------------
  -- The length of each movement and the moment of its blow. The poses that stay have no row.
  local times={
    medusa={flinch={.4},roar={1.6},heavy={1.4,.8},sweep={1.4,.8},shot={1.4,.8},volley={2.6,2.6*.4},gaze={2.4,2.4*.62},cast={1.5,1.5*.55},raise={1.8,1.8*.6},wing={1.2,.65},leap={1.6,1.6*.78},hiss={1.4},hide={2.6}},
    scree={flinch={.5},roar={2},heavy={2.2,1.3},sweep={2.2,1.3},stomp={2,1.2},throw={3,1.9},crack={2.4,1.2},wake={4}},
    hrym={flinch={.45},roar={1.9},heavy={1.8,1.05},sweep={1.8,1.05},slam={1.7,1},throw={2.4,1.5},breath={3,3*.42},stomp={1.6,.95},['break']={2,2*.42}},
    sea_queen={flinch={.45},roar={1.8},heavy={1.6,.95},sweep={1.6,.95},cast={1.7,1.7*.55},raise={2,1},grab={1.7,.85},rise={1.8}},
    sailor={flinch={.4},roar={1.5},heavy={1.4,.8},sweep={1.4,.8},grab={1.3,.65},rise={2}}}
  local function figure(angle,o)
    local e={def={time=1.2},x=0,y=0,z=0,fx=cos(angle*pi/4+pi/4),fy=sin(angle*pi/4+pi/4),cool=0}
    for k,v in pairs(o or {}) do e[k]=v end
    return e
  end
  -- Play a movement with 60 pictures in one second. from is a pose that stays before it. Return the largest way of a part between
  -- two pictures, without the cut and the way back of a blow, the way of a foot on the ground, and the lowest foot.
  local function play(look,id,time,at,angle,from,more)
    local e=figure(angle,more) e.hold=from
    local now=0
    local a=motion.update(e,look,now,64)
    a.wait=1e9
    for _=1,130 do now=now+1/60 a=motion.update(e,look,now,64) end
    draw(look,a.angle,a.pose) snap(look,old)
    e.hold,e.poseId,e.poseT,e.pose,e.poseAt=nil,id,time,time,at
    local most,when,slide,last,low,key=0,0,{0,0},{},1e9,nil
    for f=1,time*60+20 do
      now,e.pose=now+1/60,max(0,e.pose-1/60)
      a=motion.update(e,look,now,64)
      if a.key~=key then
        key=a.key
        draw(look,a.angle,a.pose)
        local d,t=way(snap(look,new)),f/60
        local blow=at and t>at-.2 and t<at+.35
        if id=='volley' then for _,b in ipairs(models.medusa.beats) do blow=blow or abs(t-b*time)<.12 end end
        if not blow and d>most then most,when=d,t end
        for i=1,2 do
          local x,y,z=place(FOOT+i-1)
          local q=last[i]
          if q and z<2.6 and q[3]<2.6 then slide[i]=slide[i]+sqrt((x-q[1])^2+(y-q[2])^2) end
          last[i]={x,y,z} low=min(low,z)
        end
        new,old=old,new
      end
    end
    return most,max(slide[1],slide[2]),low,when
  end
  for _,name in ipairs(names) do
    local look=looks[name]
    for _,id in ipairs(look.acts) do
      local q=times[look.model][id]
      if not q then for _,r in ipairs(look.idle) do if r[1]==id then q={r[2]} end end end
      if q then
        local most,slide,low,when=0,0,1e9,0
        for a=0,7 do
          -- From half of the sides the figure has a foe.
          local d,s,z,t=play(look,id,q[1],q[2],a,look.joins and look.joins[id],a>3 and {target={x=9,y=9}})
          if d>most then most,when=d,t end
          slide,low=max(slide,s),min(low,z)
        end
        show(name,id,('jump %.1f at %.2f, slide %.1f, low %.2f'):format(most,when,slide,low))
        check('no jump in '..id..' of '..name,most<80,('%.1f at %.2f'):format(most,when))
        check('the feet of '..name..' in '..id,slide<10,slide)
        if id~='rise' then check('the feet of '..name..' stay on the ground in '..id,low>1 and low<2,low) end
      end
    end
    -- A figure at rest: the breath and all small movements.
    local e=figure(7)
    local now,most,seen,key=0,0,{},nil
    local a=motion.update(e,look,now,64)
    draw(look,a.angle,a.pose) snap(look,old)
    for _=1,60*90 do
      now=now+1/60 a=motion.update(e,look,now,64)
      a.wait=min(a.wait,1)
      if a.pose.act then seen[a.pose.act]=true end
      if a.key~=key then
        key=a.key
        draw(look,a.angle,a.pose) most=max(most,way(snap(look,new)))
        new,old=old,new
      end
    end
    show(name,'rest',most)
    check('the rest of '..name,most<45,most)
    for _,q in ipairs(look.idle) do check('the small movement '..q[1]..' of '..name,seen[q[1]]) end
    -- The fall. A body that lies on the ground is lower than half of the figure, and it does not move any more.
    e=figure(7) now=0
    a=motion.update(e,look,now,64)
    for _=1,30 do now=now+1/60 a=motion.update(e,look,now,64) end
    draw(look,a.angle,a.pose) snap(look,old)
    local stood=top()
    e.body,e.age,most=true,0,0
    local still,when
    for f=1,60*5 do
      now,e.age=now+1/60,e.age+1/60 a=motion.update(e,look,now,64)
      draw(look,a.angle,a.pose)
      local d=way(snap(look,new)) if d>most then most,when=d,f/60 end
      if d>.01 then still=f end
      new,old=old,new
    end
    show(name,'fall',most,when,top()/stood,still/60)
    check('the fall of '..name,most<80,('%.1f at %.2f'):format(most,when))
    check(name..' lies on the ground',top()<stood*.6,top()/stood)
    check(name..' comes to rest',still<60*4.6,still/60)
  end

  -- From one state to another ------------------------------------------------------
  -- The rules can break off a movement or a pose at each moment, also with the death. The body has .06 seconds for the way
  -- between two movements, so a weapon moves far in one picture, but no part jumps to its new place.
  for _,name in ipairs(names) do
    local look=looks[name]
    local states,most,what={{'rest'},{'blow'},{'dead'}},0,''
    for _,id in ipairs(look.acts) do local q=times[look.model][id] states[#states+1]={id,q and q[1] or nil,q and q[2]} end
    local function enter(e,q)
      e.hold,e.pose,e.poseId,e.poseAt,e.wind=nil,nil,nil,nil,nil
      if q[1]=='blow' then e.wind=1.2*motion.wind elseif q[1]=='dead' then e.body,e.age=true,0
      elseif q[2] then e.poseId,e.poseT,e.pose,e.poseAt=q[1],q[2],q[2],q[3] elseif q[1]~='rest' then e.hold=q[1] end
    end
    for i,from in ipairs(states) do for j,to in ipairs(states) do
      if from~=to and from[1]~='dead' and not (look.joins and look.joins[to[1]]) then
        local e=figure((i+j)%8,j%2==0 and {target={x=9,y=9}} or nil)
        local now,key=0,nil
        local a
        local function step(count)
          now=now+1/60
          if e.pose then e.pose=max(0,e.pose-1/60) end
          if e.wind then e.wind=e.wind-1/60 if e.wind<=0 then e.wind=nil end end
          if e.body then e.age=e.age+1/60 end
          a=motion.update(e,look,now,64) a.wait=1e9
          if count and a.key~=key then
            key=a.key
            draw(look,a.angle,a.pose)
            local d=way(snap(look,new)) new,old=old,new
            if count>1 and d>most then most,what=d,from[1]..' to '..to[1] end
          end
        end
        for _=1,20 do step() end
        enter(e,from)
        for _=1,from[2] and floor(from[2]*(20+(i*7+j*3)%30)) or from[1]=='blow' and 15 or 60 do step() end
        step(1) enter(e,to) for _=1,12 do step(2) end
      end
    end end
    show(name,'change',most,what)
    check('the changes of '..name,most<120*look.size,('%d pixels from %s'):format(most,what))
  end

  -- The clock of a pose goes from 0 to 4 and starts again. No part may jump then.
  for _,name in ipairs(names) do
    local look,most=looks[name],0
    for _,o in ipairs{{},{anger=1},{pace=1,step=.3},{act=look.acts[8],u=1,k=1}} do
      o.time=3.9999 draw(look,1,pose(o)) snap(look,old)
      o.time=0 draw(look,1,pose(o)) most=max(most,way(snap(look,new)))
    end
    show(name,'clock',most)
    check('the clock of '..name..' starts again without a jump',most<.5,most)
  end

  -- The feet ---------------------------------------------------------------------
  -- A foot that stands keeps its place while the body walks and runs over it. The queen has no feet.
  for _,name in ipairs(names) do if looks[name].model~='sea_queen' then
    local look=looks[name]
    local walk,run=look.stride[3],look.stride[4]
    -- Old Scree takes one step in about a second, so he is slow: up to 2.2 tiles in one second.
    for _,v in ipairs(name=='old_scree' and {9.5,14,19} or {walk*.6,walk*.9,run*1.1}) do
      local e=figure(0)
      local first,slide,stand=nil,0,0
      v=v*look.size
      for i=0,360 do
        local d=v*i/60/motion.TILE
        e.x,e.y=d*e.fx,d*e.fy
        local a=motion.update(e,look,i/60,64)
        if i>90 then
          draw(look,a.angle,a.pose)
          local x,_,z=place(FOOT)
          x=x+d*motion.TILE/look.size
          -- The heel of a runner goes up first, so only a foot that lies flat counts.
          if z<2 then stand=stand+1 first=first or x slide=max(slide,abs(x-first)) else first=nil end
        end
      end
      show(name,'feet',v/motion.TILE,slide,stand)
      check(('the feet of %s at %d pixels in one second'):format(name,v),slide<2.6 and stand>20,('%.2f, %d'):format(slide,stand))
    end
  end end

  -- No loose dots ------------------------------------------------------------------
  -- A part that is thinner than one pixel breaks into dots beside the figure. Count the groups of fewer than 5 pixels.
  do
    local Sculpt=require 'sculpt'
    local seen,stack=ffi.new('uint8_t[?]',1024*512),ffi.new('int32_t[?]',1024*512)
    local function loose(look,angle,p)
      local n,count=draw(look,angle,pose(p)),0
      -- The mist and the pools are soft on purpose.
      for i=0,n-1 do if out[i].a<96 then if count~=i then out[count]=out[i] end count=count+1 end end
      local x0,y0,x1,y1=Rig.bounds()
      local w,h=math.ceil(x1-x0)+6,math.ceil(y1-y0)+6
      if w*h>1024*512 or w<7 then return 0 end
      local s=Sculpt.new(w,h,floor(3-x0),floor(3-y0))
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
    for _,name in ipairs(names) do
      local look,sum,count=looks[name],0,0
      local list={{},{time=1.3},{pace=1,step=.2},{pace=1,step=.7},{fall=.5},{fall=.9}}
      for _,id in ipairs(look.acts) do for _,u in ipairs{.25,.6,1} do list[#list+1]={act=id,u=u,k=1,at=.5} end end
      for i,o in ipairs(list) do for a=0,3 do local n=loose(look,(a+i%2/2)*pi/2,o) if n>1 then show(name,'dots',n,o.act or i,o.u or '',a) end sum,count=sum+n,count+1 end end
      show(name,'loose dots',sum/count)
      check(name..' has no loose dots',sum/count<.25,sum/count)
    end
  end

  -- Medusa -------------------------------------------------------------------------
  do
    local look=looks.medusa
    local STAR,ARROW,SNAKE=44,47,64
    -- Return the way of the tip of each snake between two poses, the largest and the smallest one.
    local function tips() local l={} for i=0,8 do l[i+1]={place(SNAKE+i*4+2)} end return l end
    local function moved(a,b) local most,least=0,1e9 for i=1,9 do local d=sqrt((a[i][1]-b[i][1])^2+(a[i][2]-b[i][2])^2+(a[i][3]-b[i][3])^2) most,least=max(most,d),min(least,d) end return most,least end
    draw(look,1,pose()) local a=tips() local stood=top() local eyes=select(3,place(HEAD))
    draw(look,1,pose{time=.5}) local _,least=moved(a,tips())
    check('each snake moves at rest',least>.3,least)
    -- Each snake has its own time: after the same time, the ways of the snakes differ.
    local ways={} for i=0,8 do ways[i+1]=select(3,place(SNAKE+i*4+2))-a[i+1][3] end table.sort(ways) check('the snakes do not move together',ways[9]-ways[1]>1,ways[9]-ways[1])
    -- The gaze: the snakes point to the front and stop, the head goes down and up, and the light of the eyes comes at the blow.
    draw(look,1,pose{act='gaze',u=.4,k=1,at=.62}) a=tips() local low=select(3,place(HEAD))
    local front=1 for i=0,8 do front=min(front,(axis(SNAKE+i*4+2,0))) end
    check('all snakes point to the front',front>.6,front)
    draw(look,1,pose{act='gaze',u=.44,k=1,at=.62}) local most=moved(a,tips()) check('the snakes stop',most<.8,most)
    check('no light before the blow',Z[STAR]==0)
    local down=1 for i=30,56 do draw(look,1,pose{act='gaze',u=i/100,k=1,at=.62}) down=min(down,(select(3,axis(HEAD,0)))) check('no light before the blow at '..i,Z[STAR]==0) end
    check('the head goes down first',down<-.35,down)
    draw(look,1,pose{act='gaze',u=.66,k=1,at=.62,follow=.9}) check('the light of the gaze',Z[STAR]>0 and Z[STAR+1]>0)
    check('the head is up in the gaze',(select(3,axis(HEAD,0)))>-.15,(select(3,axis(HEAD,0))))
    -- One arrow lies on the string before each shot of a volley, and none lies there after it.
    for i,b in ipairs(models.medusa.beats) do
      draw(look,1,pose{act='volley',u=b-.015,k=1,at=.4}) local before=Z[ARROW]
      draw(look,1,pose{act='volley',u=b+.015,k=1,at=.4}) check('arrow '..i..' of a volley',before>0 and Z[ARROW]==0,before..' '..Z[ARROW])
    end
    -- The head of the arrow shows before the bow when the string is back.
    for _,q in ipairs{{'shot',.5,.57},{'volley',.39,.4}} do
      draw(look,1,pose{act=q[1],u=q[2],k=1,at=q[3]}) local x=place(ARROW,22,HAND+1) check('the arrow of '..q[1]..' is long enough',Z[ARROW]>0 and x>3,x)
    end
    draw(look,1,pose{act='volley',u=.5,k=1,at=.4}) check('she shoots from the air',select(3,place(FOOT))>4,(select(3,place(FOOT))))
    draw(look,1,pose{act='shot',u=.5,k=1,at=.57}) local before=Z[ARROW] draw(look,1,pose{act='shot',u=.62,k=1,at=.57,follow=.8}) check('the arrow leaves the bow',before>0 and Z[ARROW]==0)
    -- Both hands lie before her eyes.
    draw(look,1,pose{act='hide',u=.5,k=1})
    for i=0,1 do local x,y,z=place(HAND+i,0,HEAD) check('hand '..i..' hides the face',x>1 and abs(y)<4.5 and z>-3 and z<4,('%.1f %.1f %.1f'):format(x,y,z)) end
    draw(look,1,pose{act='sit',u=1,k=1}) check('she sits',top()<stood*.85,top()/stood)
    local near=1e9 for i=30,70 do draw(look,1,pose{act='comb',u=i/100,k=1}) near=min(near,far(HAND+1,SNAKE+4*4+2)) end check('she strokes a snake',near<4.5,near)
    local function wide() local x0,_,x1=Rig.bounds() return x1-x0 end
    draw(look,1,pose()) local shut,open=wide(),0 for i=2,8 do draw(look,1,pose{act='leap',u=i/10,k=1,at=.78}) open=max(open,wide()) end check('the wings open in the leap',open>shut*1.4,open/shut)
    draw(look,1,pose{act='leap',u=.6,k=1,at=.78})
    check('she leaves the ground',select(3,place(FOOT))>4)
    -- The fall: the body lies still, and the snakes still move. At the end, all of them are still.
    draw(look,1,pose{fall=.7}) a=tips() local x,y,z=place(HIP)
    draw(look,1,pose{fall=.74}) most=moved(a,tips()) local u,v,w=place(HIP)
    check('the snakes fall last',most>1 and sqrt((x-u)^2+(y-v)^2+(z-w)^2)<.3,('%.2f and %.2f'):format(most,sqrt((x-u)^2+(y-v)^2+(z-w)^2)))
    draw(look,1,pose{fall=.99}) a=tips() draw(look,1,pose{fall=1}) most=moved(a,tips()) check('the snakes are still at the end',most<.1,most)
    local high=0 for i=0,8 do high=max(high,(select(3,place(SNAKE+i*4+2)))) end check('the snakes lie on the ground',high<6,high)
  end

  -- The shield of Medusa -------------------------------------------------------------
  do
    local arms=require 'arms'
    check('the shield of Medusa',arms.shields.medusa_shield and arms.guard('medusa_shield').name=='medusa_shield')
    local with,none=models.look('human',{board='medusa_shield',shield=0xd8923c}),models.look('human',{})
    check('the shapes of the shield',with.shapes-none.shapes<=20,with.shapes-none.shapes)
  end

  -- Old Scree ------------------------------------------------------------------------
  do
    local look=looks.old_scree
    local CORE,PLATE,PINE,WATER,STONE,FIRE,ROCK=22,24,30,36,44,64,62
    local function plates() local n=0 for i=0,3 do if Z[PLATE+i]>0 then n=n+1 end end return n end
    draw(look,1,pose()) local stood=top()
    check('two fires burn in his head',Z[FIRE]>0 and Z[FIRE+1]>0)
    check('a lamp in his head',look.m.lamps and #look.m.lamps>=1 and look.fire>.5)
    for extra=0,4 do draw(look,1,pose{extra=extra}) check(extra..' lost plates',plates()==4-extra and (Z[CORE]>0)==(extra>0),plates()) end
    -- The rules raise e.extra at the start of crack. The plate is there until the blow, and it lies on the ground after it.
    for extra=1,4 do
      draw(look,1,pose{act='crack',u=.4,k=1,at=.5,extra=extra}) check('plate '..extra..' before the blow',plates()==5-extra,plates())
      draw(look,1,pose{act='crack',u=.72,k=1,at=.5,extra=extra}) local z=select(3,place(PLATE+extra-1)) check('plate '..extra..' falls',plates()==5-extra and z<3,z)
      draw(look,1,pose{act='crack',u=.98,k=1,at=.5,extra=extra}) check('plate '..extra..' is gone',plates()==4-extra,plates())
    end
    draw(look,1,pose{act='sleep',u=1,k=1}) local asleep=top()
    check('he is a hill in his sleep',asleep<stood*.55,asleep/stood)
    check('his fires are out in his sleep',Z[FIRE]==0 and look.fire<.05,look.fire)
    local pine=select(3,place(PINE+2,0)) check('the pine stands on the hill',pine>asleep,('%.1f and %.1f'):format(pine,asleep))
    -- He puts one arm on the ground and stands up.
    local hand=1e9 for i=20,55 do draw(look,1,pose{act='wake',u=i/100,k=1}) hand=min(hand,(select(3,place(HAND))),(select(3,place(HAND+1)))) end
    check('a hand on the ground',hand<6,hand)
    draw(look,1,pose{act='wake',u=.97,k=1}) check('he stands',top()>stood*.9,top()/stood)
    -- One step of the walk takes about one second.
    local e=figure(0) local first,last
    for i=0,600 do e.x,e.y=1.3*i/60*e.fx,1.3*i/60*e.fy motion.update(e,look,i/60,64) if i==120 then first=e.figure.step elseif i>120 then last=e.figure.step end if i%30==0 and i>120 then e.sum=(e.sum or 0)+(last-(e.before or first))%1 e.before=last end end
    local step=8/(e.sum*2) show('scree step',step) check('one step takes a second',step>.75 and step<1.25,step)
    -- The pine bends in the wind, and the water runs out of the crack.
    local x0,x1=1e9,-1e9 for i=0,16 do draw(look,1,pose{time=i/4}) local x=place(PINE+2) x0,x1=min(x0,x),max(x1,x) end check('the pine bends',x1-x0>.5,x1-x0)
    check('the waterfall',Z[WATER]>0 and select(3,place(WATER))>select(3,place(WATER+3))+8)
    draw(look,1,pose{act='throw',u=.55,k=1,at=.63}) check('a rock in his hands',Z[ROCK]>0) draw(look,1,pose{act='throw',u=.68,k=1,at=.63,follow=.8}) check('the rock flies',Z[ROCK]==0)
    draw(look,1,pose{act='kneel',u=1,k=1}) check('he kneels',top()<stood*.8,top()/stood)
    local n=0 draw(look,1,pose{fall=1}) for i=0,7 do if Z[STONE+i]>2 and select(3,place(STONE+i))<5 then n=n+1 end end check('boulders stay after the fall',n==8,n)
    check('the fires go out',Z[FIRE]==0 and look.fire<.05)
  end

  -- Hrym -----------------------------------------------------------------------------
  do
    local look=looks.hrym
    local ICE,CAPE,SHARD,BALL,SNOW,R=48,60,72,84,94,14.6
    local function pieces() local n=0 for i=0,9 do if Z[SHARD+i]>0 then n=n+1 end end return n end
    draw(look,1,pose()) local stood=top()
    check('the shield is whole',pieces()==10,pieces())
    draw(look,1,pose{extra=1}) check('the broken shield',pieces()==3,pieces())
    draw(look,1,pose{act='break',u=.3,k=1,at=.42,extra=1}) check('the shield before the blow',pieces()==10,pieces())
    draw(look,1,pose{act='break',u=.5,k=1,at=.42,extra=1}) local away=0 for i=0,9 do if Z[SHARD+i]>0 then away=max(away,far(SHARD+i,GUARD)) end end check('the ice flies apart',away>8,away)
    draw(look,1,pose{act='break',u=.98,k=1,at=.42,extra=1}) check('three pieces stay',pieces()==3,pieces())
    -- The guard: the shield covers him from the shin to the neck.
    draw(look,1,pose{act='guard',u=1,k=1}) local x,y,z=place(GUARD) local hx=place(HEAD)
    check('the shield covers him',x>hx+1 and abs(y)<5 and z-R<4 and z+R>top()*.8,('%.1f %.1f %.1f, head %.1f, top %.1f'):format(x,y,z,hx,top()))
    draw(look,1,pose{act='slam',u=.62,k=1,at=.58,follow=.8}) check('the edge of the shield hits the ground',select(3,place(GUARD))<R+1.2,(select(3,place(GUARD))))
    local function snow() local n=0 for i=0,11 do if Z[SNOW+i]>.3 then n=n+1 end end return n end
    draw(look,1,pose()) check('no storm at rest',snow()==0)
    draw(look,1,pose{act='breath',u=.35,k=1,at=.42}) check('no storm before the blow',snow()<=2,snow())
    for _,u in ipairs{.5,.6,.7,.8} do draw(look,1,pose{act='breath',u=u,k=1,at=.42}) check('the storm at '..u,snow()>=7,snow()) end
    -- The oar stands beside him while he throws, and the sail stays behind his back when he leans.
    draw(look,1,pose{act='throw',u=.5,k=1,at=.62}) check('the oar stands in the ground',Z[TOOL]>.9 and select(3,place(TOOL,20))>20,Z[TOOL])
    for _,q in ipairs{{'breath',.6},{'heavy',.66},{'roar',.5}} do
      draw(look,1,pose{act=q[1],u=q[2],k=1,at=.55}) local least=1e9
      local cx,_,cz=place(CHEST) local hx,_,hz=place(HIP)
      for j=1,3 do local x,_,z=place(CAPE+j*3+1) local t=max(0,min(1,(cz-z)/max(1,cz-hz))) least=min(least,cx+(hx-cx)*t-x) end
      check('the sail is behind him in '..q[1],least>5,least)
    end
    draw(look,1,pose{act='throw',u=.5,k=1,at=.62}) check('a ball of ice in his hand',Z[BALL]>0) draw(look,1,pose{act='throw',u=.68,k=1,at=.62,follow=.8}) check('the ice flies',Z[BALL]==0)
    draw(look,1,pose{act='kneel',u=1,k=1}) check('he kneels',top()<stood*.85,top()/stood)
  end

  -- The Drowned Queen ------------------------------------------------------------------
  do
    local look=looks.drowned_queen
    local HAIR,WATER,POOL,CROWN,TEAR=48,116,150,155,114
    local function hands() local n=0 for i=0,3 do if Z[WATER+i*6]>0 and select(3,place(WATER+i*6+2))>4 then n=n+1 end end return n end
    draw(look,1,pose()) local head=select(3,place(HEAD))
    local up=0 for i=0,7 do if select(3,place(HAIR+i*5+4))>head then up=up+1 end end check('her hair floats up',up>=6,up)
    -- She glides: the hips keep their height, and the pool goes with her.
    local low,high=1e9,-1e9 for i=0,8 do draw(look,1,pose{pace=1,step=i/8}) local z=select(3,place(HIP)) low,high=min(low,z),max(high,z) end check('she glides',high-low<1,high-low)
    for _,o in ipairs{{},{pace=1,step=.4},{act='heavy',u=.5,k=1},{act='sink',u=1,k=1},{fall=1}} do draw(look,1,pose(o)) local x,y=place(POOL) check('the pool is below her',Z[POOL]>0 and abs(x)<4 and abs(y)<4,('%.1f %.1f'):format(x,y)) end
    check('no hand of water at rest',(function() draw(look,1,pose()) return hands()==0 end)())
    draw(look,1,pose{act='raise',u=.6,k=1,at=.5}) check('the trident stands in the pool',Z[TOOL]>.9,Z[TOOL]) check('four hands of water',hands()==4,hands())
    draw(look,1,pose{act='grab',u=.55,k=1,at=.5}) local x=place(WATER+2) check('one hand of water before her',hands()==1 and x>8,('%d at %.1f'):format(hands(),x))
    draw(look,1,pose{act='sink',u=1,k=1}) local n=0 for i=1,150-1 do if Z[i]>.05 and i~=5 then n=n+1 end end show('queen sink',n) check('only the pool is there',tall()<40,tall())
    local seen=0 for i=0,99 do draw(look,1,pose{act='weep',u=i/100,k=1}) if Z[TEAR]>.2 or Z[TEAR+1]>.2 then seen=seen+1 end end check('she weeps',seen>20,seen)
    -- She becomes water. Only the crown and the trident stay on the pool.
    draw(look,1,pose{fall=.98}) check('she is water',Z[HEAD]==0 and Z[CHEST]==0 and Z[HIP]==0 and Z[HAIR]==0)
    check('the crown and the trident stay',Z[CROWN]>0 and Z[TOOL]>0 and select(3,place(TOOL))<4)
  end

  -- The drowned sailors ------------------------------------------------------------------
  check('the sailors take three looks in turn',#cast.drowned_sailor.others==2 and cast[cast.drowned_sailor.others[1]] and cast[cast.drowned_sailor.others[2]])
  for _,name in ipairs{'drowned_sailor','drowned_sailor_anchor','drowned_sailor_harpoon'} do
    local look=looks[name]
    local TAILS,LAMP,POOL=24,46,68
    draw(look,1,pose()) local stood=top()
    check('the lamp of '..name,look.m.lamps[1][1]==LAMP and Z[LAMP]>0 and look.fire>.8 and look.m.lamps[1][6][2]>200 and look.m.lamps[1][5]>20,look.fire)
    local x=place(CHEST) local tail=place(TAILS+2) local gap=x-tail
    -- He leans against the current, and it pulls his clothes back.
    draw(look,1,pose{pace=1,step=.3}) local cx,_,cz=place(CHEST) local hx,_,hz=place(HIP) tail=place(TAILS+2)
    check(name..' leans against the current',cx-hx>(cz-hz)*.4,(cx-hx)/(cz-hz))
    check('the current pulls the clothes of '..name,cx-tail>gap+4,('%.1f and %.1f'):format(cx-tail,gap))
    draw(look,1,pose{act='sink',u=1,k=1}) local n=0 for i=1,79 do if Z[i]>0 and i~=5 and i~=POOL then n=n+1 end end
    show(name,'sink',n) check('only the wet place of '..name..' is there',Z[LAMP]==0 and Z[HEAD]==0 and Z[TOOL]==0 and Z[POOL]>0)
    draw(look,1,pose{act='rise',u=.95,k=1}) check(name..' stands',top()>stood*.9)
    draw(look,1,pose{fall=.6}) local burns=look.fire draw(look,1,pose{fall=1}) check('the lamp of '..name..' goes out last',burns>.5 and look.fire<.05,('%.2f and %.2f'):format(burns,look.fire))
    local fx=0 for i=45,60 do draw(look,1,pose{act='grab',u=i/100,k=1,at=.5}) fx=max(fx,(place(HAND))) end check('the hand of '..name..' reaches out',fx>13,fx)
  end

  -- The shadow and the rings of the scene follow the hips of a body.
  if models.trunks then for _,name in ipairs(names) do check('the shadow of '..name,models.trunks[looks[name].model]==1) end end

  -- With the rules -------------------------------------------------------------------
  -- A trial creature of each look stands, moves and falls in the game. No row stays in the data.
  kit.new() kit.clean()
  local h=G.hero
  for _,name in ipairs(names) do
    local row={} for k,v in pairs(X.creatures.troll) do row[k]=v end
    row.look,row.name=name,'Trial'
    X.creatures.trial=row
    local m=G.spawn('trial',h.x+6,h.y)
    check('a trial '..name,m)
    G.act(m,'roar',1.2,.5) kit.run(.5)
    check(name..' roars in the game',m.poseId=='roar' and m.pose>0)
    m.hold=looks[name].acts[#looks[name].acts] kit.run(.5)
    m.dead=true kit.clean()
    X.creatures.trial=nil
  end
end
return T

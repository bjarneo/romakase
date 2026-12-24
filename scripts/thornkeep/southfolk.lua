-- The rules test of the people of the far south: the sown men, the cyclops, the minotaur and the headless giant.
local T={}
-- The most shapes of each figure. The sown men come in groups, and one captain leads them.
local most={sown_man=90,sown_captain=112,cyclops=130,minotaur=185,headless_giant=180}
function T.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end

function T.test(kit)
  local G,X,check=kit.G,kit.X,kit.check
  local ffi=require 'ffi'
  local models,cast,motion,Rig=require 'models',require 'cast',require 'motion',require 'rig'
  local abs,max,min,sqrt,pi,floor,cos,sin,atan2=math.abs,math.max,math.min,math.sqrt,math.pi,math.floor,math.cos,math.sin,math.atan2
  local N,Z=Rig.N,Rig.Z
  local CHEST,HEAD,FOOT,HAND,GROUND,TOOL,GUARD=3,4,10,16,5,18,19
  local out=ffi.new('tk_shape[?]',1024)
  local new,old=ffi.new('double[?]',1024*7),ffi.new('double[?]',1024*7)
  local names,looks={'sown_man','sown_captain','cyclops','minotaur','headless_giant'},{}
  for _,name in ipairs(names) do local c=cast[name] looks[name]=models.look(c.model,c.o) end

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
    sown={'flinch','roar','heavy','sweep','bash','throw','raise','sprout','wall','quarrel','salute'},
    cyclops={'flinch','roar','heavy','sweep','stomp','throw','hurt_eye','blind','grope','clear','drink','sleep','wake','sit','count'},
    minotaur={'flinch','roar','heavy','sweep','stomp','scrape','charge','gore','stuck','free','listen','sniff'},
    headless={'flinch','roar','heavy','sweep','bash','stomp','salute','beat','spin','guard','open','laugh','honour'}}
  for _,name in ipairs(names) do
    local look=looks[name]
    check('shapes of '..name,look.shapes-(look.m.face or 0)<=most[name],look.shapes)
    check('the number of movements of '..name,#look.acts<=20,#look.acts)
    for _,id in ipairs(needs[look.model]) do check(name..' knows '..id,look.acts[id]) end
    check('the small movements of '..name,#look.idle>=2 and #look.idle<=4)
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>1) end
    -- Look at a list of poses from 8 sides.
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
      check('the picture of '..name..' '..id,wide<=500 and high<=500 and deep<=250,('%d by %d pixels, depth %d'):format(wide,high,deep))
    end
    local list={}
    for i=0,7 do
      local u=i/8
      for _,o in ipairs{{time=u*4},{time=u*4,anger=1},{time=u*4,extra=1},{pace=1,step=u},{pace=1,step=u,anger=1,extra=1},{pace=1,run=1,step=u},{fall=u+.125},{wind=1-u,hit=u,blows=i%2},{hit=1-u,follow=u,blows=i%2,pace=.5,step=u}} do list[#list+1]=o end
    end
    film('on its feet',list)
    for _,id in ipairs(look.acts) do
      list={}
      for i=0,12 do
        local u=i/12
        local wind,hit,follow=u<.42 and min(1,u*5) or 0,u>=.42 and u<.55 and 1 or 0,u>=.55 and 1-(u-.55)/.45 or 0
        list[#list+1]={act=id,u=u*.99,k=1,at=.5,wind=wind,hit=hit,follow=follow}
        list[#list+1]={act=id,u=u*.99,k=1,free=true}
        if i%2==0 then list[#list+1]={act=id,u=1,k=u,time=u*3.9,anger=i%4/2,extra=i%4/2} end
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
      check(name..' moves in '..id,moves>8,moves)
      check('the end of '..name..' '..id,rest<.1,rest)
    end
  end

  -- The movements in the game ------------------------------------------------------
  -- The length of each movement and the moment of its blow. The poses that stay have no row.
  local times={flinch={.35},roar={1.5},heavy={1.5,.8},sweep={1.5,.8},stomp={1.5,.8},bash={1.1,.55},throw={2.8,1.9},gore={1.2,.6},scrape={1.4},free={1.4},spin={1.5,.55},beat={2.4},
    salute={2},laugh={2.2},hurt_eye={1.6},grope={1.6},drink={2.6},wake={2.2},clear={1.6},sprout={2},quarrel={2},raise={1.2,.5},leap={1.1,.6}}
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
    for _=1,100 do now=now+1/60 a=motion.update(e,look,now,64) end
    draw(look,a.angle,a.pose) snap(look,old)
    e.hold,e.poseId,e.poseT,e.pose,e.poseAt=nil,id,time,time,at
    local most,slide,last,low,key=0,{0,0},{},1e9,nil
    for f=1,time*60+20 do
      now,e.pose=now+1/60,max(0,e.pose-1/60)
      a=motion.update(e,look,now,64)
      if a.key~=key then
        key=a.key
        draw(look,a.angle,a.pose)
        local d,t=way(snap(look,new)),f/60
        local blow=at and t>at-.16 and t<at+.3
        if id=='beat' then for _,b in ipairs(models.headless.beats) do blow=blow or abs(t-b*time)<.1 end end
        if not blow then most=max(most,d) end
        for i=1,2 do
          local x,y,z=place(FOOT+i-1)
          local q=last[i]
          if q and z<2.6 and q[3]<2.6 then slide[i]=slide[i]+sqrt((x-q[1])^2+(y-q[2])^2) end
          last[i]={x,y,z} low=min(low,z)
        end
        new,old=old,new
      end
    end
    return most,max(slide[1],slide[2]),low
  end
  for _,name in ipairs(names) do
    local look=looks[name]
    for _,id in ipairs(look.acts) do
      local q=times[id]
      if not q then for _,r in ipairs(look.idle) do if r[1]==id then q={r[2]} end end end
      if q then
        local most,slide,low=0,0,1e9
        for a=0,7 do
          -- From half of the sides the figure has a foe.
          local d,s,z=play(look,id,q[1],q[2],a,look.joins and look.joins[id],a>3 and {target={x=9,y=9}})
          most,slide,low=max(most,d),max(slide,s),min(low,z)
        end
        check('no jump in '..id..' of '..name,most<80,most)
        -- The man who turns to his neighbour and the giant in his full turn step around.
        if id~='spin' and id~='quarrel' then check('the feet of '..name..' in '..id,slide<8.5,slide) end
        if id~='sprout' then check('the feet of '..name..' stay on the ground in '..id,low>1.3 and low<2,low) end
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
    check('the rest of '..name,most<45,most)
    for _,q in ipairs(look.idle) do check('the small movement '..q[1]..' of '..name,seen[q[1]]) end
    -- The fall. A body that lies on the ground is lower than half of the figure, and it does not move any more.
    e=figure(7) now=0
    a=motion.update(e,look,now,64)
    for _=1,30 do now=now+1/60 a=motion.update(e,look,now,64) end
    draw(look,a.angle,a.pose) snap(look,old)
    local stood=top()
    e.body,e.age,most=true,0,0
    local still
    for f=1,60*4 do
      now,e.age=now+1/60,e.age+1/60 a=motion.update(e,look,now,64)
      draw(look,a.angle,a.pose)
      local d=way(snap(look,new)) most=max(most,d)
      if d>.01 then still=f end
      new,old=old,new
    end
    check('the fall of '..name,most<80,most)
    check(name..' lies on the ground',top()<stood*.6,top()/stood)
    check(name..' comes to rest',still<60*3.6,still/60)
  end

  -- A champion ---------------------------------------------------------------------
  -- It is 1.2 times larger. The picture and the depth of the scene hold it in each pose.
  for _,name in ipairs(names) do
    local look=models.grow(looks[name],1.2)
    local deep,wide,high=0,0,0
    local function film(o)
      for a=0,7 do
        local n=draw(look,a*pi/4,pose(o))
        for i=0,n-1 do if out[i].a<32 then deep=max(deep,abs(out[i].az)+out[i].aw,abs(out[i].bz)+out[i].bw) end end
        local x0,y0,x1,y1=Rig.bounds()
        wide,high=max(wide,x1-x0),max(high,y1-y0)
      end
    end
    for i=0,9 do
      local u=i/10
      film{fall=u+.1} film{wind=1-u,hit=u,blows=i%2} film{hit=1-u,follow=u,blows=i%2} film{pace=1,run=1,step=u}
      for _,id in ipairs(look.acts) do film{act=id,u=u,k=1,at=.5} end
    end
    check('the champion of '..name,wide<=508 and high<=508 and deep<=256,('%d by %d pixels, depth %d'):format(wide,high,deep))
  end

  -- From one state to another ------------------------------------------------------
  -- The rules can break off a movement or a pose at each moment, also with the death. The body has .06 seconds for the way
  -- between two movements, so a weapon moves far in one picture, but no part jumps to its new place.
  for _,name in ipairs(names) do
    local look=looks[name]
    local states,most,what={{'rest'},{'blow'},{'dead'}},0,''
    for _,id in ipairs(look.acts) do local q=times[id] states[#states+1]={id,q and q[1] or nil,q and q[2]} end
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
    if os.getenv'SHOW' then print(name,most,what) end
    check('the changes of '..name,most<175,('%d pixels from %s'):format(most,what))
  end

  -- The feet ---------------------------------------------------------------------
  -- A foot that stands keeps its place while the body walks and runs over it.
  for _,name in ipairs(names) do
    local look=looks[name]
    local walk,run=look.stride[3],look.stride[4]
    for _,v in ipairs{walk*.5,walk*.9,run*1.1} do
      local e=figure(0)
      local first,slide,stand,now=nil,0,0,0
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
      check(('the feet of %s at %d pixels in one second'):format(name,v),slide<2.4 and stand>20,('%.2f, %d'):format(slide,stand))
    end
  end
  -- The men march in step: the first step of each man has the same phase.
  for _,name in ipairs{'sown_man','sown_captain'} do
    local step
    for i=1,4 do
      local e=figure(0)
      motion.update(e,looks[name],0,64)
      for f=1,30 do e.x=e.x+.03 motion.update(e,looks[name],f/60,64) end
      step=step or e.figure.step
      check('the march of '..name,abs(e.figure.step-step)<.01)
    end
  end

  -- The sown men -------------------------------------------------------------------
  do
    local look=looks.sown_man
    local BLADE,CREST=28,30+10
    draw(look,1,pose()) local stood=tall()
    draw(look,1,pose{act='sprout',u=0,k=0}) check('nobody stands on a tooth before it grows',tall()<stood*.2,tall()/stood)
    -- The point of the spear comes first, then the crest, the shield and the man.
    local first={}
    for i=0,99 do
      draw(look,1,pose{act='sprout',u=i/100,k=1})
      for id,n in pairs{spear=BLADE,crest=CREST+4,shield=GUARD,head=HEAD,hips=1} do if not first[id] and Z[n]>.6 and (id~='spear' or select(3,place(n,6))>1) then first[id]=i/100 end end
    end
    check('the way out of the ground',first.spear and first.spear<first.crest and first.crest<=first.head and first.head<=first.hips and first.shield>first.spear and first.shield<=first.hips,
      ('spear %s, crest %s, head %s, shield %s, hips %s'):format(first.spear,first.crest,first.head,first.shield,first.hips))
    check('the spear shows early',first.spear<.15,first.spear)
    draw(look,1,pose{act='sprout',u=.99,k=1}) check('the sown man stands',tall()>stood*.95)
    -- The wall: he is lower, the shield stands before him, and the spear points forward.
    draw(look,1,pose{act='wall',u=1,k=1})
    local x,y=place(GUARD) local hx=place(HEAD) local a,_,c=axis(TOOL,0)
    check('the wall is low',tall()<stood*.85,tall()/stood)
    check('the shield covers the man',x>hx+1 and abs(y)<4,('%.1f %.1f'):format(x-hx,y))
    -- The shield has the radius 7.3. It goes from the shin to the neck, and it does not touch the ground.
    local low,high=select(3,place(GUARD))-7.3,select(3,place(CHEST))
    check('the height of the shield in the wall',low>.4 and low<5 and low+14.6>high-1,('%.1f to %.1f, chest %.1f'):format(low,low+14.6,high))
    -- The cloak of the captain hangs behind the strips of his skirt.
    for _,o in ipairs{{act='wall',u=1,k=1},{act='wall',u=1,k=1,pace=1,step=.3},{anger=1},{act='sweep',u=.5,k=1},{pace=1,run=1,step=.6}} do
      draw(looks.sown_captain,1,pose(o))
      local cloth,strip=-1e9,1e9
      for i=71,73 do cloth=max(cloth,(place(i+4))) end for i=30,39 do strip=min(strip,(place(i))) end
      check('the cloak in '..(o.act or 'a step'),cloth<strip-1,('%.1f and %.1f'):format(cloth,strip))
    end
    check('the spear of the wall',a>.9 and abs(c)<.3,a)
    -- Three blows on the shield in a roar. A blow lands when the shaft lies on the front of the shield.
    local n,near=0,false
    for i=0,99 do
      draw(look,1,pose{act='roar',u=i/100,k=1})
      local on=false
      for q=-4,20 do local x,y,z=place(TOOL,q,GUARD) on=on or x>1 and x<4 and y*y+z*z<36 end
      if on and not near then n=n+1 end
      near=on
    end
    check('the blows on the shield',n==3,n)
    -- He turns to his neighbour and pushes him.
    local turn=0 for i=0,20 do draw(look,1,pose{act='quarrel',u=i/20*.99,k=1}) local a,b=axis(1,0) turn=max(turn,atan2(b,a)) end
    check('a quarrel',turn>.8,turn)
  end

  -- The cyclops --------------------------------------------------------------------
  do
    local look=looks.cyclops
    local EYE,IRIS,ROCK,JAR=58,59,86,87
    local function open() return Z[IRIS]>0 end
    draw(look,1,pose()) local stood=tall()
    check('the eye is open',open())
    -- A hurt eye stays shut in each movement, also with a foe.
    for i,o in ipairs{{},{anger=1},{time=2.2},{pace=1,step=.3},{pace=1,run=1,step=.6,anger=1},{act='heavy',u=.4,k=1},{act='count',u=.3,k=1},{act='roar',u=.5,k=1,anger=1},{act='blind',u=1,k=1},{act='grope',u=.4,k=1},{wind=1}} do
      o.extra=1 draw(look,1,pose(o)) check('the hurt eye '..i,not open())
    end
    draw(look,1,pose{act='hurt_eye',u=.02,k=.2,extra=1}) check('the eye before the pain',open())
    draw(look,1,pose{act='hurt_eye',u=.5,k=1,extra=1}) check('the eye in pain',not open() and far(HAND,EYE)<8 and far(HAND+1,EYE)<8,far(HAND,EYE))
    draw(look,1,pose{act='clear',u=.05,k=1}) check('the eye before he wipes it',not open())
    draw(look,1,pose{act='clear',u=.9,k=1}) check('he sees again',open())
    draw(look,1,pose{act='hurt_eye',u=.98,k=1,extra=1}) snap(look,old)
    draw(look,1,pose{extra=1}) check('a hurt giant stays blind',way(snap(look,new))<30)
    -- The pupil stays on the foe while the head turns.
    draw(look,1,pose{act='look',u=.4,k=1,anger=1}) local _,b=axis(IRIS,0) check('the eye stays on the foe',abs(b)<.35,b)
    draw(look,1,pose{act='look',u=.4,k=1}) _,b=axis(IRIS,0) check('the eye looks around',abs(b)>.6,b)
    -- The rock is above the head for one second before the throw, and it leaves the hands with the blow.
    local held=0
    for i=0,99 do
      draw(look,1,pose{act='throw',u=i/100,k=1,at=1.9/2.8})
      local _,_,z=place(ROCK) local _,_,h=place(HEAD)
      if Z[ROCK]>0 and z>h+3 then held=held+.028 end
    end
    check('the rock above the head',held>.7,held)
    draw(look,1,pose{act='throw',u=.75,k=1,at=1.9/2.8,follow=.8}) check('the rock flies',Z[ROCK]==0)
    draw(look,1,pose{act='drink',u=.5,k=1}) check('he drinks from a jar',Z[JAR]>0 and far(JAR,HEAD)<14,far(JAR,HEAD))
    -- The jar breaks into red shards where it lands.
    local shards,crumbs=0,0 for i=60,99 do draw(look,1,pose{act='drink',u=i/100,k=1}) for q=96,99 do shards=max(shards,Z[q]) end for q=90,94 do crumbs=max(crumbs,Z[q]) end end
    check('the shards of the jar',shards>1 and crumbs==0,('%.1f, crumbs %.1f'):format(shards,crumbs))
    -- Earth jumps up at the foot that comes down and at the head of the club. Before the blow there is none.
    for id,n in pairs{stomp=FOOT+1,heavy=TOOL} do
      local before,after,near=0,0,1e9
      for i=0,54 do draw(look,1,pose{act=id,u=i/100,k=1,at=.55}) for q=90,94 do before=max(before,Z[q]) end end
      draw(look,1,pose{act=id,u=.62,k=1,at=.55})
      local x,y=place(n,n==TOOL and 16 or 0)
      for q=90,94 do if Z[q]>.3 then after=after+1 local a,b=place(q) near=min(near,sqrt((a-x)^2+(b-y)^2)) end end
      check('the earth at '..id,before==0 and after>=4 and near<12,('%.1f, %d at %.1f'):format(before,after,near))
    end
    draw(look,1,pose{act='sleep',u=1,k=1}) check('he sits while he sleeps',tall()<stood*.8 and not open(),tall()/stood)
    local low,high=1e9,0 for i=0,16 do draw(look,1,pose{act='sleep',u=1,k=1,time=i/4}) local _,_,z=place(CHEST) low,high=min(low,z),max(high,z) end
    check('the breath of the sleeper',high>low,high-low)
    local x=1e9 for i=0,40 do draw(look,1,pose{act='grope',u=i/40*.99,k=1}) x=min(x,(select(3,place(HAND+1)))) end check('he feels the ground',x<4 and x>1,x)
  end

  -- The minotaur --------------------------------------------------------------------
  do
    local look=looks.minotaur
    -- Return the height of the head, and the direction of the horns: forward and up.
    local function horns()
      local a,_,b=axis(HEAD,0) local c,_,d=axis(HEAD,2)
      return (select(3,place(HEAD))),4.8*a+9.4*c,4.8*b+9.4*d
    end
    draw(look,1,pose()) local z0,f,u=horns()
    check('the horns at rest',u>f,('%.1f %.1f'):format(f,u))
    draw(look,1,pose{act='charge',u=1,k=1,pace=1,run=1,step=.2})
    local z z,f,u=horns() check('the horns point forward in a charge',z<z0*.6 and f>u*1.8,('%.2f, %.1f %.1f'):format(z/z0,f,u))
    draw(look,1,pose{act='stuck',u=1,k=1})
    z,f,u=horns() check('the horns are in the pillar',z<z0*.8 and f>u,('%.2f, %.1f %.1f'):format(z/z0,f,u))
    draw(look,1,pose{act='gore',u=.45,k=1,at=.5}) local before=horns()
    draw(look,1,pose{act='gore',u=.55,k=1,at=.5}) z,f,u=horns()
    check('the horns go up in an arc',z>before+8 and u>f,z-before)
    -- One hoof goes back over the ground two times.
    local n,back=0,false
    for i=0,99 do draw(look,1,pose{act='scrape',u=i/100,k=1}) local x=place(FOOT) if x<-1 and not back then n,back=n+1,true elseif x>3 then back=false end end
    check('the hoof scrapes two times',n==2,n)
    -- The steam of each nostril is one cloud: the three puffs at its head touch until they leave
    -- the nose, and they are larger than the puff at the nose.
    local seen,gap,thick=0,0,true
    for i=4,40 do
      draw(look,1,pose{act='scrape',u=i/100,k=1})
      for first=90,95,5 do for n=first+2,first+4 do if Z[first]>0 and Z[n]>.3 then
        local near=1e9
        for q=first+2,first+4 do if q~=n and Z[q]>.3 then near=min(near,far(n,q)-Z[n]-Z[q]) end end
        seen=seen+1 thick=thick and Z[n]>Z[first]
        if near<1e9 then gap=max(gap,near) end
      end end end
    end
    check('the steam is one cloud',seen>30 and gap<.3 and thick,('%d, gap %.2f'):format(seen,gap))
    -- One ear turns to a sound and the head stays where it is.
    draw(look,1,pose()) local a=axis(28,1) draw(look,1,pose{act='listen',u=.14,k=1}) check('the ear turns',abs(axis(28,1)-a)>.4)
    -- The axe lies on the ground while the horns are in the pillar.
    draw(look,1,pose{act='stuck',u=1,k=1}) check('the axe on the ground',select(3,place(TOOL))<3)
    draw(look,1,pose{act='roar',u=.6,k=1}) check('the head goes back',select(3,axis(HEAD,0))>.5)
  end

  -- The headless giant ----------------------------------------------------------------
  do
    local look=looks.headless_giant
    local MOUTH=66
    -- The least way from the head of the axe to the front of the shield. It touches the boss at 5.
    local function apart()
      local best=1e9
      for q=6,17 do local x,y,z=place(TOOL,q,GUARD) best=min(best,sqrt(x*x+max(0,abs(y)-3)^2+max(0,abs(z)-6)^2)) end
      return best
    end
    -- The dance: at each beat, the axe is at the shield. Between two beats it is far away.
    local beats=models.headless.beats
    check('the beats have one rhythm',#beats==3 and abs(beats[2]-beats[1]-1/3)<.001 and abs(beats[3]-beats[2]-1/3)<.001 and abs(1-beats[3]-beats[1])<.001)
    for i,b in ipairs(beats) do
      draw(look,1,pose{act='beat',u=b,k=1}) local d=apart()
      draw(look,1,pose{act='beat',u=b-.12,k=1}) local before=apart()
      check('beat '..i,d<5.8 and before>d+6,('%.1f, %.1f before'):format(d,before))
    end
    -- The beats come at the same time with 30 and with 60 pictures in one second.
    local function dance(rate)
      local e=figure(1) local now,list,near=0,{},false
      motion.update(e,look,now,64)
      e.poseId,e.poseT,e.pose=('beat'),2.4,2.4
      for f=1,2.4*rate do
        now,e.pose=now+1/rate,max(0,e.pose-1/rate)
        local a=motion.update(e,look,now,64) draw(look,a.angle,a.pose)
        local d=apart()
        if d<6.5 and not near then list[#list+1],near=f/rate,true elseif d>9 then near=false end
      end
      return list
    end
    local slow,fast=dance(30),dance(60)
    check('three beats',#slow==3 and #fast==3,#slow..' and '..#fast)
    for i,b in ipairs(beats) do check('the moment of beat '..i,abs(slow[i]-b*2.4)<.07 and abs(fast[i]-b*2.4)<.07,('%.3f and %.3f'):format(slow[i],fast[i])) end
    -- The spin goes once around: the body passes all directions and ends where it began.
    local seen,last,sum={},nil,0
    for i=0,200 do
      local u=min(.99,i/200)
      draw(look,0,pose{act='spin',u=u,k=max(0,min(1,u*15,(1-u)*10)),at=.55/1.5})
      local a,b=axis(1,0)
      local angle=atan2(b,a)
      if last then local d=(angle-last+pi)%(2*pi)-pi sum=sum+d check('the spin does not jump',abs(d)<.5,d) end
      last=angle seen[floor(angle/(pi/4)+.5)%8]=true
    end
    check('the spin goes once around',abs(sum-2*pi)<.4 and #seen==7 and seen[0],sum)
    -- The shield does not hide the face in the dance and in the roar. These are the two sides that show the face. The shield is
    -- 5.8 wide to each side, it is 10.6 high to each end, and it has cut corners. free counts the eyes and the mouth that it leaves free.
    local EYE=42
    local function free(o)
      local count=0
      for _,side in ipairs{pi/4,7*pi/4} do
        draw(look,side,pose(o))
        local g=N+GUARD*12
        local turn=g[1]*g[6]-g[2]*g[5]
        for _,n in ipairs{EYE,EYE+1,MOUTH} do
          local m=N+n*12
          local x,y=m[3]-g[3],m[7]-g[7]
          local a,b=(x*g[6]-y*g[2])/turn,(y*g[1]-x*g[5])/turn
          if m[11]>g[11] or abs(b)>10.6 or abs(a)>5.8-.3*max(0,abs(b)-5.2) then count=count+1 end
        end
      end
      return count
    end
    for _,u in ipairs{.09,.36,.42,.68,.76} do local n=free{act='beat',u=u,k=1} check('the face in the dance at '..u,n==6,n) end
    for _,u in ipairs{.4,.55,.7} do local n=free{act='roar',u=u,k=1} check('the face in the roar at '..u,n==6,n) end
    -- The guard covers him, and after the turn the shield is open.
    draw(look,1,pose{act='guard',u=1,k=1}) local x,y=place(GUARD) check('the shield before him',x>8 and abs(y)<4,('%.1f %.1f'):format(x,y))
    draw(look,1,pose{act='open',u=1,k=1}) x,y=place(GUARD) check('the shield hangs down',y>8,y)
    draw(look,1,pose()) local m,q=N+MOUTH*12,N[MOUTH*12+2]^2+N[MOUTH*12+6]^2+N[MOUTH*12+10]^2
    draw(look,1,pose{act='roar',u=.6,k=1}) check('the mouth over the belly',(m[2]^2+m[6]^2+m[10]^2)>q*9)
    draw(look,1,pose()) local stood=tall()
    draw(look,1,pose{act='honour',u=1,k=1}) check('he kneels',tall()<stood*.85 and select(3,place(TOOL))<3,tall()/stood)
    draw(look,1,pose{act='salute',u=.5,k=1}) check('the axe before the chest',far(TOOL,CHEST)<14,far(TOOL,CHEST))
  end

  -- The shadow and the rings of the scene follow the hips of a body, when the table of models.lua exists.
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

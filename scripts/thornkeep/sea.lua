-- The rules test of the monsters that rise from the water: the water line, the foam, the pictures of each movement and the rules of G.sea.
local T={}
function T.test(kit)
  local G,X,World,check=kit.G,kit.X,kit.World,kit.check
  local ffi=require 'ffi'
  local models,cast,motion,sculpt,Rig,Sea=require 'models',require 'cast',require 'motion',require 'sculpt',require 'rig',require 'more.sea'
  local abs,max,min,floor,ceil,sqrt,pi,sin,cos=math.abs,math.max,math.min,math.floor,math.ceil,math.sqrt,math.pi,math.sin,math.cos
  local CE,SE=cos(math.rad(30)),sin(math.rad(30))
  local TILE=16*sqrt(2)
  local out,old=ffi.new('tk_shape[?]',512),ffi.new('tk_shape[?]',512)
  local fields={'ax','ay','az','aw','bx','by','bz','bw','cx','cy','cz','cw'}
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,cast=0,fly=false,u=0,k=0,air=0,glide=0,bank=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local function kind(q) return floor(q.a/32) end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(look,angle,p,to) ffi.fill(to,ffi.sizeof(to)) return models.trace(look,angle,p,to,0) end
  local function gap(a,b,n) local d=0 for i=0,n-1 do for _,k in ipairs(fields) do d=max(d,abs(a[i][k]-b[i][k])) end end return d end
  -- The highest place of the solid shapes above the water, in pixels of the picture.
  local function top(n)
    local h=0
    for i=0,n-1 do
      local q=out[i]
      if kind(q)==0 then h=max(h,q.az*SE-q.ay*CE+q.aw,q.bz*SE-q.by*CE+q.bw) elseif kind(q)==1 then h=max(h,q.az*SE-q.ay*CE+sqrt(q.cy))
      elseif kind(q)==7 and q.g==0 then local _,high=require 'skins'.reach(out,i) h=max(h,high) end
    end
    return h
  end
  -- The size of the first ring of foam. A long blow has a wave of its own.
  local function foam(n) for i=0,n-1 do if kind(out[i])==5 and out[i].a%32<16 then return out[i].cw,out[i].cx end end return 0 end

  -- The water line and the waves in rig.lua and sculpt.lua ---------------------------
  models.sea_trial={build=function(s,o)
    s.m.wet=o.wet
    s.node=1 Rig.wave(s,0,0,0,10,10,12,0xffffff) Rig.pool(s,0,0,0,10,10,0x102030)
    s.node=2 Rig.ball(s,0,0,0,6,0x808080) Rig.egg(s,0,0,0,5,5,5,0x808080) Rig.tri(s,{-6,-6,0},{6,-6,0},{0,6,4},0x808080) Rig.dot(s,0,0,0,0x808080)
  end,move=function(s,p) Rig.spot(1,0,0,0,0) Rig.spot(2,0,0,0,p.low) s.tide=p.time end}
  local land,wet=models.look('sea_trial',{}),models.look('sea_trial',{wet=true})
  check('waves count as shapes',land.shapes==6 and wet.shapes==6)
  local n=draw(wet,.4,pose{low=20,time=1.5},out)
  check('a body above the water shows',n==6 and kind(out[0])==5 and kind(out[1])==5 and out[1].a%32>=16,n)
  check('the foam keeps the clock and the power',out[0].cx==1.5 and out[0].cw==1)
  for i=2,5 do check('a wet shape has a mark',out[i].a%16==4,out[i].a) end
  local x0,y0,x1,y1=Rig.bounds()
  check('a ring is twice as wide as high',abs(x1-x0-88)<1 and abs(y1-22)<1,(x1-x0)..' '..y1)
  n=draw(wet,.4,pose{low=-20},out)
  check('a body below the water takes no place',n==2 and kind(out[0])==5,n)
  x0,y0,x1,y1=Rig.bounds() check('and no room',y1-y0<48,y1-y0)
  n=draw(land,.4,pose{low=-20},out)
  check('a body on land has no water line',n==6 and out[3].a%16==0,n)
  -- The painter for the processor cuts the picture at the water.
  local function paint(look,angle,p)
    local n=draw(look,angle,p,out)
    local a,b,c,d=Rig.bounds()
    local s=sculpt.new(ceil(c-a)+4,ceil(d-b)+4,floor(2-a),floor(2-b))
    s.angle,s.side,s.top=angle+Rig.turn,Rig.side,Rig.top
    sculpt.clear(s) sculpt.paint(s,out,0,n)
    return s
  end
  -- Return the numbers of solid pixels above and below the water, and of pixels with foam.
  local function count(s)
    local up,down,soft=0,0,0
    for y=0,s.h-1 do for x=0,s.w-1 do
      local i=y*s.w+x
      if s.z[i]>-1e8 then
        if s.z[i]*SE-(y+.5-s.oy)*CE>=0 then up=up+1 else down=down+1 end
      elseif s.px[i*4+3]>0 then soft=soft+1 end
    end end
    return up,down,soft
  end
  -- Return the part of the lower edge of a body that has foam below it. Only the edge at the water counts.
  local function hug(s)
    local all,foamy=0,0
    for x=0,s.w-1 do
      local y=s.h-1
      while y>=0 and s.z[y*s.w+x]<=-1e8 do y=y-1 end
      if y>=0 and abs(s.z[y*s.w+x]*SE-(y+.5-s.oy)*CE)<2 then
        all=all+1
        for d=1,min(10,s.h-1-y) do if s.px[((y+d)*s.w+x)*4+3]>=8 then foamy=foamy+1 break end end
      end
    end
    return foamy/max(1,all)
  end
  local a,b,c=count(paint(wet,.4,pose{low=0}))
  local d,e=count(paint(land,.4,pose{low=0}))
  check('half of a ball is above the water',a>40 and b==0 and e>20 and a<d+e,a..' '..b..' '..d..' '..e)
  check('the foam shows around it',c>60,c)
  -- The side of a ship hides what is behind it and below its rail. A ship behind the body hides nothing.
  local side,slant
  models.sea_wall={build=function(s) s.m.wet=true s.node=1 Rig.limb(s,-10,0,0,30,0,0,8,8,0x808080) Rig.wave(s,0,0,0,30,30,12,0xffffff) end,
    move=function() Rig.spot(1,0,0,0,0) if side then Rig.wall(side,side<20 and 12 or 60,slant) end end}
  local log=models.look('sea_wall',{})
  local function seen(angle) local a,_,c=count(paint(log,angle,pose{})) return a,c end
  local all,froth=seen(0)
  side=10 local part,less=seen(0) check('a ship hides a part of a body and of its foam',part>all*.1 and part<all*.8 and less<froth*.8,all..' '..part..' '..froth..' '..less)
  side=60 check('a high side hides all',seen(0)==0)
  check('but not a body that faces away',seen(pi)>all*.8) check('and not a body beside it',seen(pi/2)>all*.8)
  -- Foam lies on the water, so it ends at the hull in each direction. The number counts the foam on the wrong side.
  local function spill(angle)
    local s,all,wrong=paint(log,angle,pose{}),0,0
    local c,d=cos(s.angle),sin(s.angle)
    for y=0,s.h-1 do for x=0,s.w-1 do
      local i=y*s.w+x
      if s.z[i]<=-1e8 and s.px[i*4+3]>0 then
        all=all+1
        if side and s.side+d*(x+.5-s.ox)-2*c*(y+.5-s.oy)<0 then wrong=wrong+1 end
      end
    end end
    return wrong,all
  end
  for i=0,7 do
    local angle=i*pi/4
    side=nil local _,free=spill(angle) side=16
    local wrong,rest=spill(angle)
    check('no foam lies on a ship in direction '..i,wrong==0 and rest>free*.2 and rest<free*.95,wrong..' '..rest..' '..free)
  end
  -- A side with a turn leaves more to see on the left or on the right.
  local function middle(angle) local s,sum,n=paint(log,angle,pose{}),0,0 for y=0,s.h-1 do for x=0,s.w-1 do if s.z[y*s.w+x]>-1e8 then sum,n=sum+x+.5-s.ox,n+1 end end end return sum/n end
  side=10 local straight=middle(0) slant=.6 local right=middle(0) slant=-.6 local left=middle(0) slant=nil
  check('the side of a ship can have a turn',abs(straight)<.5 and right>1 and left<-1,left..' '..straight..' '..right)
  side=nil check('the next picture has no ship',seen(0)==all)
  models.sea_trial,models.sea_wall=nil,nil

  -- The pictures ---------------------------------------------------------------
  local most={kraken_arm=60,sea_horror=60,black_head=120,kraken_head=120,water_horse_head=120}
  local needs={'burst','sink','under','lurk','roar','heavy','sweep','flinch','grab'}
  local heads={black_head=true,kraken_head=true,water_horse_head=true}
  -- These movements read e.extra: the way to a mast or a person, the height of a deck, the hand, and the way to the side of a ship.
  local deck,rail,stern=Sea.pack(0,20,false,30),Sea.pack(0,20,true,30),Sea.pack(0,37,false,52)
  local extras={grab={Sea.pack(40),Sea.pack(64,20,false,14),stern},heavy={deck,rail,stern},sweep={deck,rail,stern},raise={deck,rail,stern},lift={Sea.pack(60),Sea.pack(64,20,false,14)}}
  local way,high,left,side=Sea.given(Sea.pack(57,19.6,true,14))
  check('one number holds four',way==57 and high==20 and left and side==14 and Sea.given(nil)==0)
  way,high,left,side=Sea.given(Sea.pack(500,-3,false,99)) check('and each one has a limit',way==127 and high==0 and not left and side==63)
  for _,t in ipairs{-.75,-.4,0,.05,.75} do
    local a,b,c,d,e=Sea.given(Sea.pack(33,20,true,14,t)) check('the turn of a side has steps of .05',a==33 and b==20 and c and d==14 and abs(e-t)<.001,e)
  end
  check('a ship can have no turn',select(5,Sea.given(Sea.pack(33,20,true,14)))==0)
  -- Return true when the picture and its depth stay inside the limits, and all numbers are numbers.
  local function fits(look,p,angle)
    local n=draw(look,angle,p,out)
    local x0,y0,x1,y1=Rig.bounds()
    if not (x1-x0<=1004 and y1-y0<=492) then return false,'picture '..(x1-x0)..' by '..(y1-y0) end
    if n<1 then return false,'nothing to see' end
    for j=0,n-1 do
      local q=out[j]
      local sum=abs(q.ax)+abs(q.ay)+abs(q.az)+abs(q.aw)+abs(q.bx)+abs(q.by)+abs(q.bz)+abs(q.bw)+abs(q.cx)+abs(q.cy)+abs(q.cz)+abs(q.cw)
      if not (sum<1e6) then return false,'shape '..j..' is not a number' end
      local a,d=q.a,0
      if a<32 then d=max(abs(q.az)+q.aw,abs(q.bz)+q.bw) elseif a<64 then d=abs(q.az)+sqrt(q.cy) elseif a<96 then d=max(abs(q.bz),abs(q.bw),abs(q.cy)) elseif a<128 then d=abs(q.bx) elseif a>=224 and q.g==0 then d=require 'skins'.reach(out,j) end
      if d>250 then return false,'depth '..d end
      if a<128 and a%16<4 then return false,'a shape without a water line' end
    end
    return true
  end
  for name,limit in pairs(most) do
    local look=models.look(cast[name].model,cast[name].o)
    check('shapes of '..name,look.shapes<=limit,look.shapes)
    check(name..' stands in the water',look.m.wet and look.waveCount>=3)
    for _,id in ipairs(needs) do check(name..' knows '..id,look.acts[id]) end
    if heads[name] then for _,id in ipairs{'raise','blind'} do check(name..' knows '..id,look.acts[id]) end end
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>0) end
    for _,id in ipairs(look.acts) do
      local good,why=true
      for i=0,9 do
        local u=i/9
        local w,h,f=motion.blow(u*1.4,.7,.55,.13,.4)
        local p=pose{act=id,u=u,k=1,wind=w,hit=h,follow=f,time=i*.37%4}
        for round=0,extras[id] and #extras[id] or 0 do
          p.extra=round>0 and extras[id][round] or nil
          for a=0,7 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
        end
      end
      check('the pictures of '..name..' '..id,good,why)
      -- Without a weight, a movement leaves the normal pose alone. The way up and the way down are places, not weights.
      if id~='under' then
        local n=draw(look,1,pose{act=id,u=id=='burst' and 1 or id=='sink' and 0 or .5,time=.5},out)
        local m=draw(look,1,pose{time=.5},old)
        check('the end of '..name..' '..id,n==m and gap(out,old,n)<.01,gap(out,old,min(n,m)))
      end
    end
    local good,why=true
    for i=0,12 do
      for _,p in ipairs{pose{fall=i/12},pose{step=i/12,pace=1.15,time=i/3},pose{step=i/12,pace=1.15,run=1},pose{time=i/3}} do
        for a=0,7 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
      end
      local w,h,f=motion.blow(i/12*1.4,.7,.55,.13,.4)
      for a=0,7 do local ok,text=fits(look,pose{wind=w,hit=h,follow=f,time=i/3},a*pi/4) if not ok then good,why=false,text end end
    end
    check('the rest, the way, the light blow and the fall of '..name,good,why)

    -- Each movement shows, and the slow clock moves the body and the foam.
    for _,id in ipairs(look.acts) do
      local moves=0
      for i=1,9 do
        local w,h,f=motion.blow(i*.14,.7,.55,.13,.4)
        local n=draw(look,0,pose{act=id,u=i/10,k=1,wind=w,hit=h,follow=f},out)
        local m=draw(look,0,pose{},old)
        moves=max(moves,n==m and gap(out,old,n) or 99)
      end
      check(name..' moves in '..id,moves>4,moves)
    end
    draw(look,0,pose{time=1},out) local _,tide=foam(look.shapes) check('the waves of '..name..' follow the slow clock',tide==1)

    -- Nothing jumps from one place to another, except the drops. A weak ring of foam counts less.
    local drop,ring,last={},{},{}
    for i=0,look.dotCount-1 do if look.dots[i].h>2 then drop[look.dots[i].n]=true end end
    for i=0,look.waveCount-1 do ring[look.waves[i].n]=true end
    for n=1,191 do last[n]={0,0,0,0} end
    for _,id in ipairs(look.acts) do
      if id~='heavy' and id~='sweep' and id~='under' then
        local most,which=0
        for i=0,300 do
          local u=i/300
          Rig.view(0,2*look.size) look:move(pose{act=id,u=u,k=(id=='burst' or id=='sink') and 1 or min(1,u*6,(1-u)*6),time=u})
          for n=1,191 do
            local m,z,q=Rig.N+n*12,Rig.Z[n],last[n]
            if i>0 and z>0 and q[4]>0 and not drop[n] then
              local d=(abs(m[3]-q[1])+abs(m[7]-q[2])+abs(m[11]-q[3]))*(ring[n] and min(1,z,q[4]) or 1)
              if d>most then most,which=d,n end
            end
            q[1],q[2],q[3],q[4]=m[3],m[7],m[11],z
          end
        end
        check('nothing jumps in '..name..' '..id,most<36,which and which..' '..most)
      end
    end

    -- The body leaves the water and goes back.
    local rest=top(draw(look,0,pose{},out))
    check(name..' stands high above the water',rest>(name=='water_horse_head' and 50 or 110),rest)
    check('below the water, only the water moves',top(draw(look,0,pose{act='under',k=1,u=1},out))==0 and foam(look.shapes)<.5)
    check('it hides before it comes up',top(draw(look,0,pose{act='burst',u=0,k=1},out))==0)
    check('and after it sinks',top(draw(look,0,pose{act='sink',u=1,k=1},out))==0)
    local wild,drops=0,0
    for i=1,9 do
      local n=draw(look,0,pose{act='burst',u=i/10,k=1},out)
      wild=max(wild,(foam(n)))
      for j=0,n-1 do if kind(out[j])==3 and out[j].aw>=4 then drops=drops+1 end end
    end
    check('the water of '..name..' foams in a rise',wild>1.5,wild)
    check('drops fall in a rise of '..name,drops>=8,drops)
    check(name..' looks out of the water',top(draw(look,0,pose{act='lurk',k=1,u=1},out))<rest*.75)
    -- No pixel of the body is below the water.
    for _,p in ipairs{pose{act='burst',u=.25,k=1},pose{act='heavy',hit=1,k=1,u=.6},pose{act='sink',u=.5,k=1}} do
      local a,b=count(paint(look,pi/4*3,p))
      check(name..' ends at the water',a>60 and b==0,a..' '..b)
    end

    -- Foam lies around the body at rest, in a roar and after the fall.
    for _,q in ipairs{{pose{time=.7},.35},{pose{time=.7,act='roar',u=.5,k=1},.7},{pose{time=.7,fall=1},.25}} do
      local part=0
      for a=0,1 do part=part+hug(paint(look,(a*3+1)*pi/4,q[1]))/2 end
      check('foam lies around '..name,part>q[2],part)
    end

    -- From the water, up and back, through the state of a figure. The body never shows between two movements.
    local e={x=300,y=300,fx=1,fy=0,def={time=1},hold='under'}
    local now,seen=0,0
    local function go(t,limit)
      for _=1,floor(t*60+.5) do
        now=now+1/60 e.pose=max(0,(e.pose or 0)-1/60)
        local a=motion.update(e,look,now)
        seen=top(models.trace(look,a.angle,a.pose,out,0))
        if limit and seen>limit then return false end
      end
      return true
    end
    go(.3) check(name..' starts below the water',go(.5,0),seen)
    e.hold=nil G.act(e,'burst',1.4)
    check('the rise starts below the water',go(.05,2),seen) go(1.6) check(name..' is up',seen>rest*.8,seen)
    G.act(e,'sink',1.2) e.hold='under' go(1.1) check(name..' is gone',seen==0,seen)
    check('it stays below',go(1,0),seen)
    e.hold=nil G.act(e,'burst',1) go(.4) check('it comes back at once',seen>rest*.4,seen)
  end

  -- The hand of the black head and the arm meet the place of their blow, and the grip closes around the mast and the person.
  local N=Rig.N
  -- e is a way along the front of the node.
  local function where(look,node,e)
    local m,k=N+node*12,2*look.size
    e=e or 0
    local a,b,c=m[3]+m[0]*e,m[7]+m[4]*e,m[11]-N[11]+m[8]*e
    return (b*SE+c*CE)/k,a/k,(c*SE-b*CE)/k
  end
  local function place(look,p) Rig.view(0,2*look.size) look:move(p) end
  local arm,head=models.look('arm',cast.kraken_arm.o),models.look('dome',cast.black_head.o)
  place(arm,pose{act='heavy',hit=1,k=1})
  local x,y,z=where(arm,22) check('the arm falls along a line',x>85 and abs(y)<6 and z>=-2 and z<8,x..' '..y..' '..z)
  for _,id in ipairs{'heavy','sweep'} do
    local low,high=99,-99
    for i=0,6 do
      place(arm,pose{act=id,hit=i<3 and i/2 or 0,wind=i<3 and 1-i/2 or 0,follow=i>2 and (7-i)/4 or 0,k=1,extra=deck})
      -- The thick part goes up beside the ship. From the rail on, the arm is above the deck.
      for j=0,12 do x,_,z=where(arm,10+j) if x>32 then low=min(low,z) end if j==12 and i==2 then high=x end end
    end
    check('an arm goes over a rail and onto a deck in '..id,low>18 and high>50,low..' '..high)
  end
  for _,q in ipairs{{20,0},{34,0},{48,0},{64,0},{34,20},{48,20},{57,20},{64,20}} do
    place(arm,pose{act='grab',k=1,extra=Sea.pack(q[1],q[2],false,14)})
    local near,far,low=99,0,99
    for i=8,11 do x,y,z=where(arm,10+i) local r=sqrt((x-q[1])^2+y^2) near,far,low=min(near,r),max(far,r),min(low,z) end
    check('the arm winds around the mast',near>3 and far<12 and low>q[2]+8,q[1]..' '..near..' '..far..' '..low)
    if q[2]>0 then
      -- The bow of the arm is above the rail where it crosses the side of the ship.
      local a,c=0,0
      for i=1,12 do local b,_,d=where(arm,10+i) if a<16 and b>=16 then c=min(c==0 and 99 or c,d) end a=b end
      check('and goes over the rail',c>29,c)
    end
    place(arm,pose{act='lift',k=1,extra=Sea.pack(q[1])})
    near,far=99,0
    for i=8,11 do x,y,z=where(arm,10+i) local r=sqrt((x-q[1])^2+y^2) near,far=min(near,r),max(far,r) end
    check('and around a person above the water',near>2 and far<12 and z>24,near..' '..far..' '..z)
  end
  for i=0,1 do
    local hand=Sea.pack(0,0,i==0)
    place(head,pose{act='heavy',hit=1,k=1,extra=hand})
    local x,y,z=where(head,24+i) check('a hand falls flat on the water',x>55 and abs(y)<20 and z>0 and z<8,x..' '..y..' '..z)
    place(head,pose{act='heavy',hit=1,k=1,extra=Sea.pack(0,20,i==0,44)}) x,y,z=where(head,24+i) check('or on a deck',x>55 and z>20 and z<29,x..' '..z)
    place(head,pose{act='heavy',wind=1,k=1,extra=hand}) x,y,z=where(head,24+i) check('it was high above the head',z>95,z)
    place(head,pose{act='raise',k=1,extra=hand}) x,y,z=where(head,24+i) check('and it can stay there',z>95,z)
    place(head,pose{act='grab',k=1,extra=Sea.pack(0,20,false,44)}) x,y,z=where(head,24+i) check('both hands hold the rail',abs(z-32)<3 and x>35,z)
  end
  -- A body that holds a ship keeps its hands and its arms out of the hull. The ship is on the other side of a line, and turn turns this line.
  do
    local kraken=models.look('dome',cast.kraken_head.o)
    local deck=20
    -- Return how deep a node is in the hull. Nobody sees a node below the water.
    local function depth(look,n,side,turn,r)
      local x,y,z=where(look,n)
      return z<-10 and -99 or min((x-side)*cos(turn)-y*sin(turn)+r,deck-z+r)
    end
    local moves={{'rest'},{'burst'},{'sink'},{'lurk'},{'roar'},{'flinch'},{'blind'},{'grab'},{'raise'},{'fall'},{'wind','heavy'},{'hit','heavy'},{'follow','heavy'},{'wind','sweep'},{'hit','sweep'},{'follow','sweep'},{'wind'},{'hit'},{'follow'}}
    for name,look in pairs{black=head,kraken=kraken} do
      local side=look.m.side
      for _,q in ipairs(moves) do
        local id,act=q[1],q[2]
        local worst,at=0
        for i=0,20 do for _,turn in ipairs{0,.5,-.5} do
          local v=i/20
          local p=pose{time=.3*i,extra=Sea.pack(0,deck,i%2==0,side,turn,1)}
          if id=='fall' then p.fall=v elseif id=='wind' or id=='hit' or id=='follow' then p[id],p.act,p.k=v,act,act and 1 or 0 elseif id~='rest' then p.act,p.u,p.k=id,v,(id=='burst' or id=='sink') and 1 or min(1,2*v) end
          place(look,p)
          if name=='black' then for n=24,25 do for t=0,4 do worst=max(worst,depth(look,36+(n-24)*5+t,side,0,0)) end worst=max(worst,depth(look,n,side,0,2)) end
          elseif id~='wind' and id~='hit' and id~='follow' and id~='raise' and id~='grab' then for n=21,50 do worst=max(worst,depth(look,n,side,turn,0)) end end
        end end
        check('the '..name..' stays out of the hull in '..id..' '..(act or ''),worst<7,worst)
      end
    end
    -- Each arm of the crown is a mesh, and each corner of it follows two joints. A curled arm has short links. The skin and the
    -- suckers must stay beside the link between their two joints. The root of an arm has a radius of 15 units with its skin.
    local Skins=require 'skins'
    local loose,ends=0,{}
    for i=0,40 do for _,act in ipairs{'heavy','sweep','flinch','lurk'} do
      local w,q,f=0,0,0
      if act=='heavy' or act=='sweep' then w,q,f=motion.blow(i*.035,.7,.55,.13,.4) end
      local n=draw(kraken,0,pose{act=act,u=i/40,k=1,wind=w,hit=q,follow=f,extra=Sea.pack(0,i%2==0 and deck or 37,false,52,0,1)},out)
      for j=0,n-1 do
        local o=out[j]
        if kind(o)==7 and o.g==0 and Skins.all()[o.r].name=='kraken_limb' then
          -- The picture is larger than the model. The size of an axis across the arm gives the scale.
          local skin,v,scale=Skins.bend(out,j)
          scale=sqrt(o.ay^2+o.by^2+o.cy^2)
          for k=0,skin.bones-1 do
            local m,x=out[j+k],-skin.bone[k].back[3]
            ends[k]={m.ax*x+m.aw,m.bx*x+m.bw,m.cx*x+m.cw}
          end
          for k=0,skin.corners-1 do
            local c=skin.corner[k]
            local a,b=ends[c.b1],ends[c.b2]
            local x,y,z=b[1]-a[1],b[2]-a[2],b[3]-a[3]
            local e,g,h=v[k*6]-a[1],v[k*6+1]-a[2],v[k*6+2]-a[3]
            local t=max(0,min(1,(e*x+g*y+h*z)/max(1e-6,x*x+y*y+z*z)))
            -- The skin behind the last joint is the tip. It is 10 units long.
            local far=sqrt((e-t*x)^2+(g-t*y)^2+(h-t*z)^2)/scale-(c.b2==skin.bones-1 and c.w==255 and 10 or 0)
            loose=max(loose,far)
          end
        end
      end
    end end
    check('the skin of an arm stays beside its links',loose>10 and loose<17,loose)
    for i=0,1 do
      -- Here the head looks at the viewer over the ship, so the back of the hand shows above the rail.
      place(head,pose{extra=Sea.pack(0,deck,false,44,0,1)}) local x,_,z=where(head,24+i) check('a hand at rest holds the rail',abs(x-45)<3 and abs(z-39)<2,x..' '..z)
      Rig.view(1.6,2*head.size) head:move(pose{extra=Sea.pack(0,deck,false,44,0,1)}) z=select(3,where(head,24+i)) check('it lies on the rail when the ship is beside the head',abs(z-32)<1,z)
      place(head,pose{extra=Sea.pack(0,deck,false,44,0,0)}) x,_,z=where(head,24+i) check('without a hold it lies in the water',abs(z)<3,z)
    end
    place(kraken,pose{act='lurk',k=1,extra=Sea.pack(0,deck,false,52,0,1)}) local high=-99
    for n=21,50 do local _,_,z=where(kraken,n) high=max(high,z) end check('no arm of a kraken that lurks stays at the hull',high<0,high)
    place(kraken,pose{fall=1,extra=Sea.pack(0,deck,false,52,0,1)}) high=-99
    for n=21,50 do local _,_,z=where(kraken,n) high=max(high,z) end check('and no arm of a dead one',high<0,high)
  end
  -- The marks cover what the figure hits. Each one is a line, a cone or a circle around the last links or around the hand.
  for name,q in pairs{arm=arm,black=head,kraken=models.look('dome',cast.kraken_head.o),horse=models.look('dome',cast.water_horse_head.o)} do
    for id,shape in pairs(Sea.bodies[name].marks) do
      local act=id~='bite' and id or nil
      local list=name=='arm' and {15,16,17,18,19,20,21,22} or name=='black' and {25,36+5,37+5,38+5} or name=='kraken' and (act and {23,28,33,38,43,48} or {18}) or {14}
      local bad
      for i=0,act=='sweep' and 4 or 1 do
        place(q,pose{act=act,hit=act=='sweep' and 1-i/4 or 1-i*.3,follow=act=='sweep' and i/4 or i*.3,k=1})
        for _,n in ipairs(list) do
          local x,y,z=where(q,n,name=='horse' and 26 or 0)
          local d=sqrt(x*x+y*y)
          local free=shape[1]=='line' and (x>shape[2]+2 or abs(y)>shape[3]+2) or shape[1]=='cone' and (d>shape[2]+6 or abs(math.atan2(y,x))>shape[3]+.25)
            or shape[1]=='circle' and (x-shape[3])^2+(y+shape[4])^2>(shape[2]+4)^2
          if z<30 and x>0 and free then bad=n..' '..x..' '..y..' '..z end
        end
      end
      check('the mark of '..name..' '..id..' covers the blow',not bad,bad)
    end
  end

  -- The rules --------------------------------------------------------------------
  kit.new() kit.strong() kit.clean()
  local h=G.hero
  G.travel(32.5,392.5,true) h.boat=true h.x,h.y=32,392 kit.clean()
  X.creatures.sea_trial={id='sea_trial',name='Trial of the water',hp=300,lo=5,hi=9,ar=0,speed=0,time=1.4,reach=3,sight=9,gold=0,side='foe',size=4,swim=true,xp=10,look='black_head',update=function() return true end}
  local function put(look,dx,dy) local m=G.spawn('sea_trial',h.x+dx,h.y+dy,{look=models.look(cast[look].model,cast[look].o)}) G.face(m,h.x,h.y) return m end
  local m=put('black_head',-2,-2)
  local sea=G.sea
  check('a body in the water has no shadow',m.shadow==nil and m.boat and World.z(m.x,m.y)==m.z)
  local dry=G.spawn('hen',h.x,h.y) check('a hen keeps its shadow',dry.shadow) table.remove(G.mobs)
  sea.hide(m) G.target=m kit.run(.1)
  check('nobody aims at a hidden body',sea.deep(m) and m.deep and m.side=='calm' and G.target==nil and G.aim(6)==nil)
  G.particles={} sea.rise(m,1.2) check('the water flies up',#G.particles>12)
  kit.run(.6) check('a body that rises is a foe',not m.deep and m.side=='foe' and G.aim(6)==m)
  kit.run(1.2) check('it stays up',not sea.deep(m) and m.side=='foe')
  G.shake=0 G.act(m,'heavy',1.6,.8) kit.run(.7) check('no wave before the blow',G.shake==0) kit.run(.2) check('the blow shakes the ship',G.shake>0)
  kit.run(1)
  -- A raised hand falls at once. It does not go down to rise again.
  local function stand(t,e) e=e or m for _=1,floor(t*60+.5) do G.update(1/60,0,0) motion.update(e,e.look,G.time) end end
  m.figure=nil sea.raise(m,{left=true})
  stand(1) check('the hand is up',m.figure.pose.act=='raise' and m.figure.pose.k==1 and select(3,Sea.given(m.extra)))
  sea.strike(m,1.5,.7) local low=9
  for _=1,30 do stand(1/60) local p=m.figure.pose low=min(low,max(p.wind,p.act=='raise' and p.k or 0)) end
  check('the hand stays up before the blow',m.hold==nil and low>.95,low)
  check('it is the same hand',select(3,Sea.given(m.extra)))
  G.shake=0 stand(.25) check('the blow lands at its time',G.shake>0 and m.figure.pose.hit+m.figure.pose.follow>.9)
  check('a blow lies on top of what is in front',m.depth2>m.x+m.y+3,m.depth2)
  stand(1.2) check('the hand comes back',(m.pose or 0)<=0 and m.figure.pose.follow==0)
  stand(.2) check('then the body forgets the blow',m.extra==nil and m.depth2==nil)
  -- A blow on a deck makes no wave, and it lies on top of the ship.
  G.shake=0 G.particles={} sea.strike(m,1.5,.7,{deck=17}) stand(.8)
  local way,high,left,side=Sea.given(m.extra)
  check('a blow can land on a deck',way==0 and high==20 and not left and side==44 and G.shake==0 and m.depth2>m.x+m.y+6,m.depth2)
  -- A body in front of a ship lies on top of it even before it reaches over the rail, because the bow is nearer to the viewer.
  G.face(m,m.x-1,m.y-1) stand(.2) check('a body in front of a ship lies on top of it',m.depth2>m.x+m.y+6,m.depth2) G.face(m,h.x,h.y)
  stand(1) sea.strike(m,1.5,.7,{act='sweep',deck=17,side=50}) stand(.8) check('and a sweep too',m.poseId=='sweep' and select(4,Sea.given(m.extra))==50)
  -- The rules measure a ship: its deck, the way to its side and the turn of this side at the bow.
  local hull={beam=function(u) return u>2 and max(0,2-(u-2)*.8) or 2 end,floorAt=function(u) return u<-2.2 and 32 or 17 end}
  local s={hull=hull,x=m.x+4,y=m.y,fx=0,fy=1}
  G.face(m,m.x+1,m.y) local o=sea.beside(m,s)
  check('the ship is 2 tiles away',abs(o.side/TILE-2)<.1 and o.deck==17 and abs(o.turn)<.1,o.side..' '..o.turn)
  s.x,s.y=m.x+3,m.y-3 o=sea.beside(m,s) check('the side of the bow has a turn',o.turn<-.3 and o.side/TILE>1.7,o.side/TILE..' '..o.turn)
  s.fx,s.fy=0,-1 s.y=m.y+3 o=sea.beside(m,s) check('on both sides of a ship',o.turn>.3,o.turn)
  m.look=models.look('arm',cast.kraken_arm.o) check('an arm does not reach as far as a head',sea.beside(m,s)==nil) m.look=models.look('dome',cast.black_head.o)
  s.y=m.y-3 o=sea.beside(m,s) check('the deck is high at the stern',o.deck==32 and abs(o.turn)<.01,o.deck)
  s.x,s.y,s.fx,s.fy=m.x+6,m.y,1,0 o=sea.beside(m,s) check('the stern is a side too',abs(o.side/TILE-1.5)<.1 and abs(o.turn)<.01,o.side/TILE..' '..o.turn)
  s.x=m.x-6 check('a ship behind the body is not in reach',sea.beside(m,s)==nil)
  s.x,s.fx,s.fy=m.x+4,0,1 sea.raise(m,{ship=s}) way,high,left,side=Sea.given(m.extra) check('a blow can name a ship',high==20 and side==45,high..' '..side)
  sea.strike(m,1,.5,{ship=s,left=true}) check('with a hand',select(3,Sea.given(m.extra)))
  -- A body knows its ship until it hides. At rest it holds the hull, and it follows the ship.
  local function grasp() local _,deck,_,side,_,hug=Sea.given(m.extra) return deck,side,hug end
  sea.hide(m) stand(.1) check('a hidden body forgets the ship',m.beside==nil and m.extra==nil)
  local deck,hug
  sea.rise(m,1,{ship=s}) deck,side,hug=grasp() check('a body can know the ship when it rises',deck==20 and side==45 and hug==1,m.extra)
  stand(1.6) deck,side,hug=grasp() check('and it holds the ship at rest',m.pose==0 and deck==20 and side==45 and hug==1,m.extra)
  s.x=s.x+.4 stand(.13) local _,near=grasp() stand(.7) _,side=grasp() check('it follows a ship that moves, in small steps',near==48 and abs(side-54)<=1,near..' '..side)
  sea.strike(m,1,.5) check('the next blow needs no option',select(2,grasp())>50) stand(1.4)
  s.x=s.x+9 stand(.3) _,side,hug=grasp() check('it lets go of a ship that leaves',side>50 and hug>0 and hug<1,side..' '..hug) stand(.5) check('and then it forgets the way',m.extra==nil and m.beside==s,m.extra)
  s.x=s.x-9 stand(.3) _,side,hug=grasp() check('it takes the ship again',side>50 and hug>0 and hug<1,side..' '..hug) stand(.7) check('with its whole hold',select(3,grasp())==1)
  s.sunk=1 stand(1) check('a ship that sinks gives no hold',m.extra==nil) s.sunk=nil
  sea.hide(m) stand(.1) sea.rise(m,1) stand(1.2)
  s.x=m.x+4.6 check('the hands reach a ship 2.6 tiles away',sea.beside(m,s)) s.x=m.x+5 check('but not a ship 3 tiles away',sea.beside(m,s)==nil)
  s.x=m.x+9 sea.raise(m,{ship=s}) check('without a ship in reach, the blow meets the water',m.extra==nil) m.hold=nil m.beside=nil G.face(m,h.x,h.y)
  stand(1.2)
  -- The line of the side goes through the rail where the viewer sees the foot of an arm. Past the ends of the ship, it hides nothing.
  do
    local a,s=put('kraken_arm',0,3),{hull=hull}
    local seen,past,far,open=0,0,0,-1
    for i=0,15 do for j=0,11 do for d=-1,1,2 do
      s.fx,s.fy=cos(i*pi/8),sin(i*pi/8)
      local u=-4.2+j*.65
      local v=d*(hull.beam(u)+.65)
      s.x,s.y,a.fx,a.fy=a.x-u*s.fx-v*s.fy,a.y-u*s.fy+v*s.fx,-d*s.fy,d*s.fx
      if a.fx+a.fy>.1 then
        local o=sea.beside(a,s)
        local x,y=a.fx*cos(o.turn)-a.fy*sin(o.turn),a.fy*cos(o.turn)+a.fx*sin(o.turn)
        local hit
        for t=0,300 do
          local dx,dy=a.x+t*.0141-s.x,a.y+t*.0141-s.y
          local p,q=dx*s.fx+dy*s.fy,dx*s.fy-dy*s.fx
          if abs(p)<4.5 and abs(q)<=hull.beam(p) then hit=t*.0141 break end
        end
        if hit then seen,far=seen+1,max(far,abs((hit-a.fx*o.side/TILE)*x+(hit-a.fy*o.side/TILE)*y)) else past,open=past+1,max(open,(x+y)/sqrt(2)) end
      end
    end end end
    check('the line of the side follows the view of the player',seen>100 and far<.12,seen..' '..far)
    check('it hides nothing past the ends of a ship',past>5 and open<.2,past..' '..open)
    a.dead=true
  end
  -- The measures grow with the size of a look, so a champion meets the same mast and the same deck.
  do
    local a=put('kraken_arm',-2,2)
    local small=a.look
    local large={} for k,v in pairs(small) do large[k]=v end large.size=small.size*1.2
    local x,y=a.x+2.2,a.y
    sea.lift(a,x,y,{deck=17}) local far,low=Sea.given(a.extra) local px,_,pz=sea.held(a)
    local _,_,_,o=sea.mark(a,'heavy') a.look=large
    sea.lift(a,x,y,{deck=17}) local near,flat=Sea.given(a.extra) local qx,_,qz=sea.held(a)
    check('a large arm needs a shorter way',far==50 and near==41 and low==20 and flat==16,far..' '..near..' '..low..' '..flat)
    check('and it holds a person at the same place',abs(px-x)<.05 and abs(qx-x)<.05 and qz>pz,px..' '..qx..' '..x)
    local _,_,_,q=sea.mark(a,'heavy') check('its mark is longer',abs(q.r-1.2*o.r)<.001 and abs(q.half-1.2*o.half)<.001,o.r..' '..q.r)
    a.broad,a.halo=.6,.6 G.tell('champion',a) check('the ring of a champion lies around its foam',abs(a.halo-1.2*sea.body(a).ring)<.001 and a.broad==a.halo,a.halo)
    a.dead=true
  end
  sea.raise(m,{deck=99,side=5}) way,high,left,side=Sea.given(m.extra) check('a place that no figure can serve moves to the next one',high==37 and side==34,high..' '..side) m.hold=nil
  stand(1.2)
  -- A hard hit does not stop the way up or down.
  sea.sink(m,1) stand(.4) G.act(m,'flinch',.3) stand(.1) check('a hit does not stop a sink',m.poseId=='sink' and m.pose<.55,m.pose)
  stand(.4) check('and the body goes on its way',m.side=='calm') stand(.5) check('it stays below the water',sea.deep(m) and m.hold=='under')
  sea.rise(m,1) stand(.3) G.act(m,'flinch',.3) stand(.1) check('nor a rise',m.poseId=='burst' and m.pose<.65) stand(1)
  G.act(m,'flinch',.3) stand(.1) check('later the hit shows',m.poseId=='flinch') stand(1)
  sea.sink(m,1) kit.run(.5) check('it sinks',m.side=='foe') kit.run(.4) check('then nobody can hit it',m.side=='calm') kit.run(2) check('it goes on to stay below the water',sea.deep(m) and m.hold=='under')
  -- The marks lie on the ground in front of the body.
  G.face(m,m.x+1,m.y)
  local form,x,y,o=sea.mark(m,'heavy',{left=true,time=1})
  check('the mark of a hand is a circle',form=='circle' and x>m.x+3 and y<m.y and o.r<1.1 and o.source==m and o.kind=='water' and o.time==1,x-m.x..' '..y-m.y)
  form,x,y,o=sea.mark(m,'sweep') check('the mark of a sweep is a cone',form=='cone' and x==m.x and y==m.y and o.r>4 and o.half>.9 and o.dx==1 and o.dy==0)
  -- A body that has no water line stays the same.
  m=put('black_head',2,2) m.look=models.look('human',{}) sea.hide(m) kit.run(.1) check('a person is not a body in the water',m.side=='foe')
  -- Without a window, a look is only a name.
  m.look='sea_horror' check('a name of a look is enough',sea.body(m).power==Sea.bodies.arm.power) m.look='kraken_head' check('and for a head',sea.body(m).reach==84)
  m.look='guard' check('but a guard is dry',sea.body(m)==nil)
  kit.clean()
  local k=put('kraken_arm',-1,1)
  check('an arm holds a mast',sea.wrap(k,k.x+1.5,k.y) and k.hold=='grab' and abs(Sea.given(k.extra)-1.5*TILE)<=1 and k.fx==1)
  k.figure=nil stand(.5,k) check('its picture lies on top of the mast',k.depth2>k.x+k.y+1.5,k.depth2)
  sea.free(k) check('and lets go',k.hold==nil) stand(.05,k) check('the arm knows the way until it is back',k.extra) stand(.5,k) check('then it forgets the mast',k.extra==nil and k.depth2==nil)
  check('a mast can be too far away',sea.wrap(k,k.x+3.2,k.y,{deck=17})==false and k.hold==nil and k.extra==nil)
  check('an arm goes over the rail to a mast',sea.wrap(k,k.x,k.y+2.5,{deck=17})) way,high,left,side=Sea.given(k.extra) check('with the measures of the ship',way==57 and high==20 and side==14)
  sea.free(k) sea.lift(k,k.x,k.y+1.5) local x,y,z=sea.held(k)
  check('an arm holds a person in the air',k.hold=='lift' and abs(x-k.x)<.01 and abs(y-k.y-1.5)<.1 and z>14,z)
  sea.free(k) k.hold='under' sea.free(k) check('a hidden arm stays hidden',k.hold=='under') k.hold=nil
  k.figure=nil sea.wrap(k,k.x-1,k.y-1) stand(.5,k) check('a grip to the back stays behind',k.depth2==nil) sea.free(k)
  -- A deck means nothing to the water horse.
  local w=put('water_horse_head',2,-2) sea.strike(w,1,.5,{deck=17}) stand(.6,w) check('a water horse knows no ship',w.poseId=='heavy' and w.extra==nil)
  sea.pull(w) stand(.5,w) check('and it holds without a ship',w.hold=='grab' and w.extra==nil) kit.clean()
  G.mobs[1]=k
  -- The light of the eyes, and the hero in a boat behind a large body.
  local lamps=0
  local pen={visible=function() return true end,lamp=function() lamps=lamps+1 end}
  local scene={lampPower=1,inside=0} G.tell('scene',scene,pen) check('an arm has no light',lamps==0) check('the hero shows through a body in the water',scene.hero==h)
  h.boat=nil scene.hero=nil G.tell('scene',scene,pen) check('but not on foot',scene.hero==nil) h.boat=true
  local g=put('sea_horror',1,1) g.figure=k.figure G.tell('scene',scene,pen) check('its suckers light the night',lamps==1) scene.lampPower=0 G.tell('scene',scene,pen) check('but not the day',lamps==1)
  scene.lampPower=1 sea.hide(g) kit.run(.1) G.tell('scene',scene,pen) check('and not below the water',lamps==1)
  g.figure=nil k.figure=nil
  -- A dead body falls slowly, and the water flies up where it falls.
  G.kill(k,h) local body=G.bodies[#G.bodies]
  kit.run(.5) check('a large body falls slowly',body.age>.1 and body.age<.24 and not body.wetted,body.age)
  G.particles={} kit.run(.3) check('and splashes when it meets the water',body.wetted and #G.particles>6,#G.particles)
  kit.run(1.1) check('and then lies still',body.age>.56,body.age)
  -- A body that appears late in a step has the age 0. A negative age gives a figure without a place.
  body.age,body.falls=0,true G.tell('update',1/30) check('the age is never negative',body.age==0,body.age)
  -- A body that dies on its way down does not come up again.
  for u,want in pairs{[.1]=0,[.55]=.28,[.8]=.38} do
    k=put('black_head',2,2) sea.sink(k,1) stand(u,k) G.kill(k,h) body=G.bodies[#G.bodies] kit.run(.04)
    check('a death at '..u..' of a sink starts at the height of the body',body.figure==k.figure and abs(body.age-want)<.06,body.age)
  end
  -- The trial scene for the measurement of the speed starts, and its bodies take turns.
  local prepare
  Sea.trial{scene=function(_,_,f) prepare=f end,go=function(x,y) G.travel(x,y,true) return G.hero end,alone=kit.clean,hour=function() end,weather=function() end}
  local step,seen=prepare(),{}
  for i=0,239 do step(i/30) kit.run(1/30) for _,q in ipairs(G.mobs) do seen[q.hold or q.poseId or '']=true end end
  check('the trial scene shows 9 bodies',#G.mobs==9,#G.mobs)
  for _,id in ipairs{'heavy','roar','sweep','flinch','burst','raise','grab'} do check('the trial scene shows '..id,seen[id]) end
  kit.clean() X.creatures.sea_trial=nil h.boat=nil
end
return T

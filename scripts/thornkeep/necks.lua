-- The rules test of the bodies with many heads: the pictures of each movement, the states of the heads and the rules of G.necks.
local T={}
-- The most shapes of each look. The part of the rules test that checks the speed calls T.limits.
local most={hydra=260,hydra_young=90,eight_heads=260}
function T.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end
function T.test(kit)
  local G,X,check=kit.G,kit.X,kit.check
  local ffi=require 'ffi'
  local models,cast,motion,Rig=require 'models',require 'cast',require 'motion',require 'rig'
  local abs,max,min,floor,sqrt,pi,sin=math.abs,math.max,math.min,math.floor,math.sqrt,math.pi,math.sin
  local N,Z=Rig.N,Rig.Z
  local out,old=ffi.new('tk_shape[?]',1024),ffi.new('tk_shape[?]',1024)
  local fields={'ax','ay','az','aw','bx','by','bz','bw','cx','cy','cz','cw'}
  local numbers,FLOATS=ffi.cast('float*',out),ffi.sizeof('tk_shape')/4
  local PLAIN=3^9
  -- The state of the heads as a text with one letter for each head: A awake, X no neck, Z asleep, a to f small,
  -- S a fresh stump, 1 to 6 a stump that swells, B burnt.
  local function heads(t)
    local low,high=0,0
    for i=#t,1,-1 do
      local c=t:sub(i,i)
      local a,b=0,0
      if c=='X' then b=7 elseif c=='Z' then a=2 elseif c=='S' then a=1 elseif c=='B' then a,b=1,7
      elseif c:match('%d') then a,b=1,tonumber(c) elseif c:match('[a-f]') then b=c:byte()-96 end
      low,high=low*3+a,high*8+b
    end
    return low+high*PLAIN
  end
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,cast=0,fly=false,u=0,k=0,at=1,air=0,glide=0,bank=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  -- A shape does not write all numbers of its row, so the old ones go away first.
  local function draw(look,angle,p,to) ffi.fill(to,ffi.sizeof(to)) return models.trace(look,angle,p,to,0) end
  local function gap(a,b,n) local d=0 for i=0,n-1 do for _,k in ipairs(fields) do d=max(d,abs(a[i][k]-b[i][k])) end end return d end
  -- The place of a point on a node, in units of the model: forward, to the left and up.
  local CE,SE=math.cos(math.rad(30)),math.sin(math.rad(30))
  local function where(look,node,x,y,z)
    local m=N+node*12
    local k=2*look.size
    x,y,z=x or 0,y or 0,z or 0
    local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]-N[11]
    return (b*SE+c*CE)/k,a/k,(c*SE-b*CE)/k
  end
  local NECK,EACH,HEAD,EYE,MOUTH,GLOW,SCAR=56,12,6,8,9,10,11
  local function node(i,part) return NECK+(i-1)*EACH+part end
  local function place(look,p) Rig.view(0,2*look.size) look:move(p) end
  local function head(look,i,x) return where(look,node(i,HEAD),x) end

  -- The pictures ---------------------------------------------------------------
  local needs={'bite','heavy','roar','breath','sweep','flinch','drink','sleep','turn','wake','grow','stomp','look','quarrel','shake'}
  local states={hydra={'AAAAAAAAA','ASZa6BXAA','ZZZZZZZZZ','333333333'},hydra_young={'AAA','Z4A','ZZZ','abc'},eight_heads={'AAAAAAAA','ZASA3AXb','ZZZZZZZZ','XXXAAXXX'}}
  -- The state that shows a movement best.
  local shows={hydra={wake='ZZZZZZZZZ',grow='AaAAAAAbA'},hydra_young={wake='ZZZ',grow='aAb'},eight_heads={wake='ZZZZZZZZ',grow='AAcAAAdA'}}
  local stays={sleep=true}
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
      local d=kind==7 and (q.g==0 and require 'skins'.reach(out,j) or 0) or kind==0 and max(abs(q.az)+q.aw,abs(q.bz)+q.bw) or kind==1 and abs(q.az)+sqrt(q.cy) or kind==3 and abs(q.bx) or max(abs(q.bz),abs(q.bw),abs(q.cy))
      if d>250 then return false,'depth '..d end
    end
    return true
  end
  for name,limit in pairs(most) do
    local look=models.look(cast[name].model,cast[name].o)
    check('shapes of '..name,look.shapes<=limit,look.shapes)
    for _,id in ipairs(needs) do check(name..' knows '..id,look.acts[id]) end
    for _,q in ipairs(look.idle) do check('a small movement of '..name,look.acts[q[1]] and q[2]>0) end
    for _,state in ipairs(states[name]) do
      local extra=heads(state)
      for _,id in ipairs(look.acts) do
        local good,why=true
        for i=0,14 do
          local u=i/14
          local w,h,f=motion.blow(u*1.4,.7,.55,.13,.4)
          local p=pose{act=id,u=stays[id] and 1 or u,k=stays[id] and u or 1,at=.5,wind=w,hit=h,follow=f,time=i*.37%4,blows=i,far=i%3>0 and i%3*1.6 or nil,extra=extra,which=i%4==3 and 1+i%look.m.n or nil}
          for a=0,7 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
        end
        check('the pictures of '..name..' '..state..' '..id,good,why)
        -- Without a weight, a movement leaves the normal pose alone.
        local n=draw(look,1,pose{act=id,u=.5,time=.5,extra=extra},out)
        draw(look,1,pose{time=.5,extra=extra},old)
        check('the end of '..name..' '..state..' '..id,gap(out,old,n)<.01,gap(out,old,n))
      end
      local good,why=true
      for i=0,24 do
        for _,p in ipairs{pose{fall=i/24,extra=extra},pose{step=i/24,pace=1.15,extra=extra},pose{step=i/24,pace=1.15,run=1,extra=extra},pose{step=i/24,pace=1,turn=pi/2,extra=extra},pose{time=i/6,extra=extra}} do
          for a=0,7 do local ok,text=fits(look,p,a*pi/4) if not ok then good,why=false,text end end
        end
      end
      check('the walk and the fall of '..name..' '..state,good,why)
    end
    -- Each movement shows.
    for _,id in ipairs(look.acts) do
      local moves,extra=0,heads(shows[name][id] or states[name][1])
      for i=1,9 do
        local w,h,f=motion.blow(i*.14,.7,.55,.13,.4)
        local n=draw(look,0,pose{act=id,u=stays[id] and 1 or i/10,k=1,at=.5,wind=w,hit=h,follow=f,extra=extra},out)
        draw(look,0,pose{extra=extra},old)
        moves=max(moves,gap(out,old,n))
      end
      check(name..' moves in '..id,moves>8,moves)
    end
    -- It wakes from the pose of its sleep.
    check('the start of wake',look.joins.wake=='sleep' and look.held>.5)
    local n=draw(look,1,pose{act='sleep',u=1,k=1},old)
    draw(look,1,pose{act='wake',u=0,k=1,joined=true},out)
    check(name..' wakes up from its sleep',gap(out,old,n)<4,gap(out,old,n))
    -- The heads and the body that are up already stay up while the other heads wake.
    local some=heads(('ZA'):rep(5):sub(1,look.m.n))
    place(look,pose{extra=some}) local _,_,z=head(look,2) local _,_,body=where(look,1)
    place(look,pose{act='wake',u=.15,k=1,extra=some}) local _,_,z2=head(look,2) local _,_,body2=where(look,1)
    check('a head of '..name..' that is up stays up',abs(z-z2)<2 and abs(body-body2)<1,('%.1f %.1f'):format(z-z2,body-body2))
    -- The feet stay in their places while they stand.
    for _,v in ipairs{.6,1.2,2} do
      local e={def={time=1.2},x=0,y=0,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
      local first,slide,stands={},0,0
      for i=0,360 do
        local d=v*i/60
        e.x,e.y=d*e.fx,d*e.fy
        local a=motion.update(e,look,i/60,64)
        if i>120 then
          place(look,a.pose)
          for l=0,3 do
            local x,_,z=where(look,12+l)
            x=x+d*22.63/look.size
            if z<look.m.foot+.1 then first[l]=first[l] or x slide,stands=max(slide,abs(x-first[l])*look.size),stands+1 else first[l]=nil end
          end
        end
      end
      check('the feet of '..name..' at speed '..v,slide<1.8 and stands>300,slide)
    end
  end

  -- A rider sits on the back behind the necks, also in a robe and also when the body lies.
  for _,who in ipairs{'knight','mage'} do for name in pairs(most) do
    local o={mount=setmetatable({model='necks'},{__index=cast[name].o})}
    for k,v in pairs(cast[who].o) do o[k]=v end
    local look=models.look('human',o)
    for a=0,7 do for _,p in ipairs{pose(),pose{step=.3,pace=1},pose{act='sleep',u=1,k=1}} do
      local good,why=fits(look,p,a*pi/4) check(who..' on '..name,good,why)
    end end
    local m=look.mount.m
    place({size=look.mount.m.size,move=function(_,p) look.mount:move(p) end},pose())
    local x,_,z=where({size=m.size},m.seat[1],m.seat[2],m.seat[3],m.seat[4])
    local c=where({size=m.size},2) check('the seat on '..name,x<c-3 and z>m.z+4,z)
  end end

  -- The heads --------------------------------------------------------------------
  local look=models.look('necks',cast.hydra.o)
  local gold,n=look.o.gold,look.m.n
  local function count(state) return draw(look,0,pose{extra=heads(state)},out) end
  check('a neck that is not there',count('XAAAAAAAA')<count('AAAAAAAAA') and count('XXXXXXXXA')<count('XAAAAAAAA'))
  check('a stump has no head',count('SAAAAAAAA')<count('AAAAAAAAA'))
  place(look,pose{extra=heads('AZSBaXAAA')})
  check('closed eyes',Z[node(1,EYE)]==1 and Z[node(2,EYE)]==0 and Z[node(2,HEAD)]>0)
  check('a stump',Z[node(3,HEAD)]==0 and Z[node(3,MOUTH)]>0 and Z[node(3,SCAR)]==0)
  check('a burnt stump',Z[node(4,SCAR)]>0 and Z[node(4,GLOW)]==0)
  check('a small head',Z[node(5,HEAD)]>0 and Z[node(5,HEAD)]<1)
  check('no neck',Z[node(6,0)]==0 and Z[node(6,HEAD)]==0)
  -- The body lies when all heads sleep. A body that has only stumps still stands.
  local function stands(state) place(look,pose{extra=heads(state)}) local _,_,z=where(look,1) return z>look.m.z-1 end
  check('the body lies',stands'AAAAAAAAA' and stands'ZZZZAZZZZ' and stands'333333333' and stands'BBBBBBBBB' and not stands'ZZZZZZZZZ' and not stands'ZZ3BXZZZZ')
  local last=0
  for level=0,6 do
    place(look,pose{extra=heads('AA'..(level==0 and 'S' or level)..'AAAAAA')})
    check('the stump swells',Z[node(3,GLOW)]>last) last=Z[node(3,GLOW)]
  end
  -- The heads fill a fan at rest, and they do not stand in one line.
  place(look,pose())
  local high,front={},{}
  for i=1,n do front[i],_,high[i]=head(look,i) end
  check('the outer heads are low',high[1]<high[3] and high[3]<high[gold] and high[n]<high[n-2] and high[n-2]<high[gold])
  local line=true for i=2,n do if abs(front[i]-front[i-1])>3 then line=false end end check('no straight line',not line)
  -- Each head sways in its own time.
  local paths={}
  for i=1,n do paths[i]={} end
  for k=0,15 do place(look,pose{time=k/4}) for i=1,n do local _,y,z=head(look,i) paths[i][k]={y,z} end end
  for i=1,n do local d=0 for k=0,15 do d=max(d,abs(paths[i][k][1]-paths[i][0][1])+abs(paths[i][k][2]-paths[i][0][2])) end check('head '..i..' sways',d>1.5,d) end

  -- The movements of the heads -----------------------------------------------------
  -- Return the head that lifts itself most before a blow.
  local function biter(o)
    local rest,best,most={},nil,0
    o.time=0
    place(look,pose{extra=o.extra}) for i=1,n do local _,_,z=head(look,i) rest[i]=z end
    o.wind=1 place(look,pose(o))
    for i=1,n do local _,_,z=head(look,i) if Z[node(i,HEAD)]>0 and z-rest[i]>most then best,most=i,z-rest[i] end end
    return best
  end
  local seen,kinds={},0
  for blows=1,n do local i=biter{blows=blows} if not seen[i] then seen[i]=true kinds=kinds+1 end end
  check('each blow takes the next head',kinds==n,kinds)
  for i=1,n do check('the chosen head bites',biter{blows=3,which=i,act='bite',u=.3,k=1}==i) end
  check('a stump does not bite',biter{blows=0,which=2,extra=heads('ASAAAAAAA')}~=2 and biter{blows=0,which=2,extra=heads('XAXXXXXXX')}==2)
  -- The way from the chest to a head, on the ground: forward and to the side.
  local function stretch(i) local x,y=head(look,i) local a,b=where(look,2) return x-a+abs(y-b) end
  -- The head comes from its own side and ends beside its target, at the height of the chest. The other heads draw back.
  local calm={} place(look,pose()) for i=1,n do local _,_,z=head(look,i) calm[i]={z,stretch(i)} end
  for i=1,n do for _,far in ipairs{2,2.6,3.2} do
    place(look,pose{which=i,hit=1,far=far})
    local x,y,z=head(look,i,6)
    x,y,z=x*look.size-far*22.63,y*look.size,z*look.size
    check('the bite of head '..i,abs(x)<8 and abs(y)<9 and y*(i-gold)>=0 and z>9 and z<24,('%.0f %.0f %.0f'):format(x,y,z))
    for j=1,n do if j~=i then check('the others draw back',stretch(j)<calm[j][2]-1.5,stretch(j)-calm[j][2]) end end
    -- Before the bite it stands above all others, which duck.
    place(look,pose{which=i,wind=1,far=far})
    local _,_,top=head(look,i)
    for j=1,n do if j~=i then local _,_,h=head(look,j) check('the biting head stands above the others',top>h+6 and h<calm[j][1]-.3,top-h) end end
  end end
  -- The wave: each head has its lowest place later than the head before it.
  local when,low={},{}
  for i=1,n do low[i]=1e9 end
  for k=0,100 do
    place(look,pose{act='heavy',u=k/100,k=1,at=.5})
    for i=1,n do local _,_,z=head(look,i) if z<low[i]-.01 then low[i],when[i]=z,k end end
  end
  for i=2,n do check('the wave runs from side to side',when[i]>when[i-1] and low[i]<9,low[i]) end
  local function heights(o) place(look,pose(o)) local t={} for i=1,n do _,_,t[i]=head(look,i) end return t end
  local rest,roar,sleep=heights{},heights{act='roar',u=.5,k=1},heights{act='sleep',u=1,k=1}
  for i=1,n do check('all heads rise in the roar',roar[i]>rest[i]) check('all heads lie in the sleep',sleep[i]<5) end
  -- The necks fall one after the other: the outer ones first, and the gold one last.
  local fallen={}
  for k=0,120 do
    local t=heights{fall=k/120}
    for i=1,n do if not fallen[i] and t[i]<6 then fallen[i]=k end end
  end
  for i=1,n do check('each neck falls',fallen[i]) if i~=gold then check('the gold head falls last',fallen[i]<fallen[gold]) end end
  for i=2,gold do check('the outer necks fall first',fallen[i]>fallen[i-1] and fallen[n+1-i]>fallen[n+2-i]) end
  local dead=heights{fall=1} for i=1,n do check('the dead heads lie on the ground',dead[i]<5) end

  -- The player sees each head in the rise of a blow. The view has 320 by 240 pixels, and the hero stands 3.2 tiles to the south.
  for name in pairs(most) do
    local look=models.look('necks',cast[name].o)
    for id,p in pairs{rest=pose(),roar=pose{act='roar',u=.5,k=1},wave=pose{act='heavy',u=.4,k=1,at=.5,wind=1},breath=pose{act='breath',u=.38,k=1,at=.45,wind=1},bite=pose{wind=1,far=3.2}} do
      place(look,p)
      for i=1,look.m.n do local y=134-3.2*22.63/2+N[node(i,HEAD)*12+7]/2 check(('the view of head %d of %s in %s'):format(i,name,id),y>0,y) end
    end
  end

  -- Other bodies: 2 to 9 heads of both kinds, with one tail or eight.
  for count=2,9 do for _,kind in ipairs{'snake','dragon'} do for _,tails in ipairs{1,8} do
    local look=models.look('necks',{heads=count,head=kind,tails=tails,links=tails>1 and 4 or 8,c=0x406080})
    local good,why=true
    for _,p in ipairs{pose(),pose{act='heavy',u=.5,k=1,at=.5,hit=1},pose{act='roar',u=.5,k=1},pose{act='quarrel',u=.5,k=1},pose{act='drink',u=.5,k=1},pose{fall=1}} do local ok,text=fits(look,p,5.5) if not ok then good,why=false,text end end
    check(('a %s with %d heads and %d tails'):format(kind,count,tails),good and look.shapes<=300,why or look.shapes)
  end end end
  check('too many heads',not pcall(models.look,'necks',{heads=10,c=0x406080}) and not pcall(models.look,'necks',{heads=3,tails=8,links=8,c=0x406080}))

  -- Heads do not go through each other: the least distance of two heads, in parts of the room that one head needs.
  local function apart(look,p)
    place(look,p)
    local m,t,least=look.m,{},9
    for i=1,m.n do
      if Z[node(i,HEAD)]>.99 then
        local x,y,z=head(look,i,.4*m.room)
        for _,q in ipairs(t) do least=min(least,sqrt((x-q[1])^2+(y-q[2])^2+(z-q[3])^2)/m.room) end
        t[#t+1]={x,y,z}
      end
    end
    return least
  end
  for name in pairs(most) do
    local look=models.look('necks',cast[name].o)
    local least,where=9
    local function test(text,p) local d=apart(look,p) if d<least then least,where=d,text end end
    for k=0,15 do test('rest',pose{time=k/4}) test('walk',pose{step=k/16,pace=1.1,time=k/4}) end
    for i=1,look.m.n do for k=0,3 do
      test('bite',pose{which=i,wind=k/3,hit=1-k/3,time=k,far=2.6}) test('drink',pose{act='drink',which=i,u=.4,k=1,time=k}) test('look',pose{act='look',which=i,u=.2+k*.2,k=1,time=k})
    end end
    for k=0,30 do test('wave',pose{act='heavy',u=k/30,k=1,at=.5}) end
    check('the heads of '..name..' keep apart',least>.8,least and ('%s %.2f'):format(where,least))
  end

  -- Movements that follow each other -------------------------------------------------
  -- Play a creature at 60 steps in one second. Return the longest way of a head in one step after the frame from, in units of the model.
  local function film(look,seconds,from,each,e)
    e=e or {x=300,y=300,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0,def={time=1.6}}
    local now,longest,old=e.now or 0,0,{}
    for f=0,floor(seconds*60) do
      now=now+1/60
      e.pose=max(0,(e.pose or 0)-1/60)
      if e.wind then e.wind=e.wind-1/60 if e.wind<=0 then e.wind=nil end end
      -- A foe that goes back to its lair starts again with all heads at once, and nobody sees that. Then each returns true.
      if each(e,f) then old={} end
      local p=motion.update(e,look,now,48).pose
      -- The comparison starts at the frame from, so the heads need no place before it.
      if f>=from then place(look,p) end
      for i=1,f>=from and look.m.n or 0 do
        local t=old[i] or {}
        local on=Z[node(i,HEAD)]>0
        local x,y,z=head(look,i)
        if on and t[1] then longest=max(longest,sqrt((x-t[1])^2+(y-t[2])^2+(z-t[3])^2)) end
        old[i]=t
        t[1],t[2],t[3]=on and x,y,z
      end
    end
    e.now=now
    return longest
  end
  for name in pairs(most) do
    local look=models.look('necks',cast[name].o)
    local function jump(text,limit,from,each) local far=film(look,3,from,each) check(('%s of %s'):format(text,name),far<limit,far) end
    local function after(f0,id,time) return function(e,f) if f==30 then e.wind=1.6*.42 end if f==f0 then e.wind=nil G.act(e,id,time) end end end
    -- At rest the heads sway, and from time to time a small movement plays.
    local far=film(look,20,0,function() end) check('the heads of '..name..' at rest',far<6,far)
    -- A bite lands in frame 69.
    jump('a flinch in the rise of a bite',10,40,after(60,'flinch',.5)) jump('heads that grow in the rise of a bite',10,40,after(60,'grow',1.4))
    jump('a flinch after a bite',16,73,after(74,'flinch',.5)) jump('a roar after a bite',16,73,after(74,'roar',1.4))
    jump('sleep and wake',4,0,function(e,f) if f==5 then e.hold='sleep' end if f==100 then e.hold=nil G.act(e,'wake',2.4) end end)
    -- A head that is still on its way back strikes again. The next blow belongs to the next head.
    local e={x=300,y=300,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0,def={time=1.6}}
    film(look,.5,0,function(e,f) if f==0 then e.wind=.4 end end,e) local first=e.figure.blows
    film(look,.2,0,function(e,f) if f==0 then e.wind=.4 end end,e) check('the same head of '..name..' strikes again',e.figure.blows==first)
    film(look,2,0,function() end,e) film(look,.2,0,function(e,f) if f==0 then e.wind=.4 end end,e) check('the next head of '..name,e.figure.blows==first+1)
    check('the pictures of the sway of '..name,not look.fine==(look.size<1.2))
  end

  -- The engine -----------------------------------------------------------------------
  do
    models.many={held=1,joins={wake='sleep'},acts={'bite','sleep','wake'},build=function(s) s.m.falls=2 s.node=1 Rig.ball(s,0,0,5,4,0x808080) end,move=function() Rig.spot(1,0,0,0,5) end}
    local look=models.look('many',{}) models.many=nil
    local e={x=300,y=300,fx=1,fy=0,def={time=1}}
    local now,a=0
    local function go(t) for _=1,floor(t*60+.5) do now=now+1/60 e.pose=max(0,(e.pose or 0)-1/60) a=motion.update(e,look,now) end end
    go(.1)
    local key=a.key e.which=3 go(1/60) check('another head needs a new picture',a.key~=key and a.pose.which==3) e.which=nil go(.1)
    e.target={x=303,y=304} G.act(e,'bite',1,.5) go(.2)
    local blows=a.pose.blows check('the distance of the target',a.pose.far==5 and blows>0)
    check('the moment of the blow',a.pose.at==.5) go(1.2)
    e.target=nil G.act(e,'bite',1,.5) go(.2) check('the number of the blow',a.pose.blows==blows+1 and a.pose.far==nil) go(1.2)
    G.act(e,'bite',1) go(.3) check('a movement without a blow has no moment',a.pose.at==1) go(1)
    e.hold='sleep' go(.5) check('a heavy body lies down slowly',a.pose.act=='sleep' and abs(a.pose.k-.5)<.1,a.pose.k) go(1) check('it lies',a.pose.k==1)
    e.hold=nil G.act(e,'wake',1) go(.05) check('it wakes from this pose',a.pose.act=='wake' and a.pose.k==1) go(1.4) check('it stands',not a.pose.act)
    e.hold='sleep' go(2) e.hold=nil go(.5) check('it stands up slowly without a movement',a.pose.act=='sleep' and abs(a.pose.k-.5)<.1) go(1) check('it stood up',not a.pose.act)
    -- A long fall. The dead body keeps the last state of the heads.
    e.extra=5 go(.1)
    local body={body=true,x=e.x,y=e.y,fx=1,fy=0,figure=e.figure,age=0,def=e.def}
    local keys,pictures,last,rises={},0,-1,true
    for _=1,150 do
      now,body.age=now+1/60,body.age+1/60
      a=motion.update(body,look,now)
      if a.pose.fall<last or a.pose.fall>1 then rises=false end last=a.pose.fall
      if body.age>.9 and body.age<1.1 then check('the time of a long fall',abs(a.pose.fall-body.age/2)<.02) end
      if not keys[a.key] then keys[a.key]=true pictures=pictures+1 end
    end
    check('a long fall',rises and last==1 and pictures>70 and pictures<90,pictures)
    check('a body keeps its state',a.pose.extra==5)
    local key=a.key
    for _=1,90 do now,body.age=now+1/60,body.age+1/60 if motion.update(body,look,now).key~=key then key=nil end end
    check('a body that lies needs no new picture',key)
  end

  -- The rules ------------------------------------------------------------------------
  local K=G.necks
  kit.new() kit.strong() kit.clean()
  local h=kit.hero()
  X.creatures.trial_hydra={id='trial_hydra',name='Hydra',side='foe',hp=900,lo=1,hi=2,ar=5,speed=2,time=1.6,reach=2.6,sight=0,size=5,xp=1,gold=0,look='hydra',update=function(m,dt) K.update(m,dt) end}
  local m=G.spawn('trial_hydra',h.x+4,h.y)
  local function wait(t) for _=1,floor(t*30+.5) do m.pose=max(0,(m.pose or 0)-1/30) K.update(m,1/30) end end
  local function due(e) return e.necks and e.necks.due end
  local function free() return not due(m) and not m.which and not m.goal end
  check('all heads at first',K.count(m)==9 and K.count(m,'awake')==9 and K.gold(m)==5)
  -- Each state goes into the number and comes back, and it leaves the other heads alone.
  local all={'asleep','stump','burnt','small','none','awake'}
  for _,state in ipairs(all) do for i=1,9 do
    K.set(m,i,state) check('the state '..state,K.state(m,i)==state and K.count(m,state)==i and m.extra%1==0 and m.extra<2^53 and tonumber(tostring(m.extra))==m.extra)
  end end
  check('the normal state is 0',m.extra==0)
  K.set(m,9,'stump',4) K.set(m,2,'asleep') local s,level=K.state(m,9) check('the level of a stump',s=='stump' and level==4 and m.extra==heads('AZAAAAAA4')) K.set(m,9,'awake') K.set(m,2,'awake')
  for k=1,9 do K.start(m,k) check('a hydra with '..k..' necks',K.count(m)==k and K.count(m,'awake')==k and K.state(m,5)=='awake') end
  K.start(m,0) check('one neck at least',K.count(m)==1) K.start(m,20) check('nine necks at the start',K.count(m)==9)
  -- A rule refuses a head in the wrong state, and it changes nothing.
  for name,right in pairs{cut={awake=true,small=true,asleep=true},burn={stump=true},grow={stump=true},drink={awake=true},wake={asleep=true}} do
    for _,state in ipairs(all) do
      K.start(m,9) K.set(m,3,state)
      local old=m.extra
      local ok=K[name](m,3)
      check(name..' with a head that is '..state,ok==(right[state] or false) and (ok or m.extra==old and free()))
    end
  end
  K.start(m,9) check('nobody cuts the gold head',not K.cut(m,5) and K.state(m,5)=='awake' and m.poseId~=nil)
  check('nobody wakes a creature that is awake',not K.wake(m)) for i=1,9 do K.set(m,i,'burnt') end check('stumps do not drink',not K.drink(m))
  -- A cut neck swells and grows two heads.
  K.start(m,5) m.wind=1
  local i=K.near(m,m.x+m.fy*9,m.y-m.fx*9,'awake') check('the nearest head',i==9,i)
  check('a cut neck',K.cut(m,i) and K.state(m,i)=='stump' and K.count(m)==5 and K.count(m,'awake')==4 and m.poseId=='flinch' and not m.wind)
  wait(K.swell*.6) local _,level=K.state(m,i) check('it swells',level>=3 and level<=5,level)
  wait(K.swell*.4+.1) check('two heads grow',K.count(m,'small')==2 and K.count(m)==6 and m.poseId=='grow')
  check('one movement at a time',not K.drink(m,1) and not K.wake(m) and not K.grow(m,9))
  wait(1.4) check('two new heads',K.count(m,'awake')==6 and K.count(m)==6 and free())
  -- Fire stops the growth.
  K.cut(m,i) wait(2) K.burn(m,i) wait(9) check('a burnt neck',K.state(m,i)=='burnt' and K.count(m)==6 and K.count(m,'awake')==5)
  -- Two cuts at one time grow one after the other, and there are never more than nine necks.
  K.start(m,9) K.cut(m,1) K.cut(m,2) wait(K.swell+.1) check('one pair at a time',K.count(m,'small')==1 and K.count(m,'stump')==1) wait(4) check('nine necks at most',K.count(m)==9 and K.count(m,'awake')==9)
  local cut=K.near(m,m.x+m.fx*3,m.y+m.fy*3,'awake',K.gold(m)) check('the gold head can stay out',cut and cut~=5)
  -- The growth waits for the end of a bite, but not for a creature that bites all the time.
  K.start(m,9) K.cut(m,1) wait(K.swell-.2) m.wind=1 wait(1) check('the growth waits for a bite',K.state(m,1)=='stump') m.wind=nil wait(.1) check('then it goes on',K.state(m,1)=='small')
  K.start(m,9) K.cut(m,1) for _=1,9 do m.wind=1 wait(1) end check('it does not wait for ever',K.state(m,1)=='awake')
  -- A head drinks and sleeps in front of its barrel. It wakes again.
  m.wind=nil
  K.start(m,9)
  check('a head drinks',K.drink(m,2,3)) wait(1.9) check('it still drinks',K.state(m,2)=='awake' and m.which==2) wait(.3) check('it sleeps',K.state(m,2)=='asleep' and K.count(m,'asleep')==1) wait(1) check('the next bite is free',free())
  K.drink(m,nil,3) wait(3.1) check('all heads sleep',K.count(m,'asleep')==9)
  K.wake(m,2) wait(2.5) check('one head wakes',K.state(m,2)=='awake' and K.count(m,'asleep')==8) K.wake(m) wait(2.5) check('all heads wake',K.count(m,'awake')==9 and m.extra==0)
  m.hold='sleep' check('the end of a sleep',K.wake(m) and not m.hold and m.poseId=='wake') wait(2.5) check('it stands',free())
  -- A creature that sleeps does not drink and grows no heads. A cut wakes it.
  K.cut(m,1) wait(1) m.hold='sleep' check('no drink in a sleep',not K.drink(m) and not K.drink(m,2) and not K.grow(m,1)) wait(9) check('no head grows in a sleep',K.state(m,1)=='stump' and m.hold=='sleep')
  check('a cut in a sleep',K.cut(m,2) and not m.hold and m.poseId=='wake') wait(12) check('the heads grow after a sleep',K.count(m,'awake')==9)
  -- A movement that breaks off changes no head.
  K.drink(m,2,3) wait(1) G.act(m,'roar',1.4) wait(4) check('a drink that breaks off',K.state(m,2)=='awake' and free())
  K.drink(m,2,3) wait(1) K.cut(m,2) wait(.1) check('a cut head stops its drink',K.state(m,2)=='stump' and free() and m.poseId=='flinch') wait(9)
  K.drink(m,nil,3) wait(1) K.cut(m,2) wait(2.5) check('the other heads drink on',K.state(m,2)=='stump' and K.count(m,'asleep')==8)
  -- A head that is more than half up stays awake, and a head that grows keeps its size.
  K.start(m,9) K.set(m,2,'asleep') K.wake(m,2) wait(.4) G.act(m,'roar',1.4) wait(4) check('a wake that breaks off early',K.state(m,2)=='asleep' and free())
  K.wake(m,2) wait(1) G.act(m,'roar',1.4) wait(4) check('a wake that breaks off late',K.state(m,2)=='awake' and free())
  K.start(m,9) K.cut(m,2) wait(K.swell+.3) G.act(m,'roar',1.4) wait(.2) check('a growth that breaks off',K.state(m,2)=='small' and free()) wait(4) check('the small head grows on',K.state(m,2)=='awake')
  K.start(m,9) K.cut(m,2) wait(K.swell+1) G.act(m,'roar',1.4) wait(.2) local s,level=K.state(m,2) check('the size of a growth that breaks off',s=='small' and level>=5,level) wait(4)
  -- A save keeps only the number of the state. The wounds and the small heads go on from there.
  m.necks,m.which,m.pose=nil,nil,0
  m.extra=heads('BA4AaZAAA') wait(1.6) check('a small head of a save',K.state(m,5)=='awake' and K.state(m,1)=='burnt' and K.state(m,6)=='asleep' and K.state(m,3)=='stump')
  wait(K.swell*3/7) check('a stump of a save',K.state(m,3)~='stump') wait(2) check('the heads after a save',K.count(m,'awake')==7)
  -- The rules write only their own fields into a creature. Another name can belong to the engine, such as known for a champion.
  local c,act=G.spawn('trial_hydra',h.x-4,h.y),G.act
  local fields={extra=true,which=true,goal=true,hold=true,necks=true,pose=true,poseId=true,poseT=true}
  for k in pairs(c) do fields[k]=true end
  local function go(t) for _=1,t*30 do c.pose=max(0,c.pose-1/30) K.update(c,1/30) end end
  -- The engine writes more fields when it starts a movement, so a short form of G.act takes its place here.
  G.act=function(e,id,time) e.poseId,e.poseT,e.pose=id,time,time end
  K.cut(c,1) go(8) K.drink(c,2,3,K.place(c,2)) go(4) K.wake(c,2) go(3) K.cut(c,3) K.burn(c,3) c.hold='sleep' K.wake(c) go(3)
  G.act=act
  local other for k in pairs(c) do if not fields[k] then other=k end end
  check('the rules write only their own fields',not other and K.state(c,3)=='burnt' and K.count(c,'awake')==8,other)

  -- The barrel of each head. The snout goes into its top, which is 14 pixels high, also when the barrel stands one tile beside the normal place.
  for name in pairs(most) do
    local look=models.look('necks',cast[name].o)
    local e={def={look=name},look=look,x=300,y=300,z=0,fx=.6,fy=.8}
    -- A point of the figure in the world, and its height in pixels.
    local function world(i,x) local a,b,z=head(look,i,x) local k=look.size/22.63 return e.x+(a*e.fx+b*e.fy)*k,e.y+(a*e.fy-b*e.fx)*k,z*look.size end
    for i=1,look.m.n do
      local bx,by=K.place(e,i)
      for q=0,8 do
        local x,y=bx+(q>0 and .99*K.reach*math.cos(q*pi/4) or 0),by+(q>0 and .99*K.reach*sin(q*pi/4) or 0)
        e.extra=0
        check('a barrel for head '..i..' of '..name,K.drink(e,i,3,x,y) and e.which==i and e.goal)
        local p=pose{act='drink',which=i,u=.5,k=1,goal=e.goal}
        place(look,p)
        local a,b,z=world(i,look.m.nose[i])
        check('the snout in the barrel',sqrt((a-x)^2+(b-y)^2)<.12 and z>9 and z<15,('%.2f %.1f'):format(sqrt((a-x)^2+(b-y)^2),z))
        for angle=0,7 do local good,why=fits(look,p,angle*pi/4) check('the picture of a far barrel',good,why) end
        -- The state changes to asleep while the head is in the barrel, so the picture does not jump.
        p.u=.68 place(look,p) local a,b,c=head(look,i)
        K.set(e,i,'asleep') p.extra=e.extra place(look,p) local u,v,w=head(look,i)
        check('the head falls asleep in the barrel',abs(a-u)+abs(b-v)+abs(c-w)<1.5,abs(a-u)+abs(b-v)+abs(c-w))
        e.necks,e.goal,e.which=nil,nil,nil
      end
      e.extra=0 check('a barrel that is too far away',not K.drink(e,i,3,bx+K.reach+.1,by) and not due(e) and not e.goal)
      -- The head that sleeps lies in front of its barrel.
      place(look,pose{extra=heads(('Z'):rep(look.m.n))})
      local a,b,z=world(i,look.m.nose[i]) local d=sqrt((a-bx)^2+(b-by)^2)*22.63
      check('a head beside its barrel',z<9 and d>4 and d<20,('%.1f %.1f'):format(z,d))
      local _,_,z=K.middle(e,i) check('the middle of a neck',z>5 and z<80,z)
    end
    -- All heads drink at once. For a champion, the places are farther away.
    K.drink(e) place(look,pose{act='drink',u=.5,k=1}) for i=1,look.m.n do local bx,by=K.place(e,i) local a,b=world(i,look.m.nose[i]) check('all heads of '..name..' drink',sqrt((a-bx)^2+(b-by)^2)<.6,sqrt((a-bx)^2+(b-by)^2)) end
    local x,y=K.place(e,1) e.look=setmetatable({size=look.size*1.3},{__index=look}) local u,v=K.place(e,1)
    check('a champion of '..name,abs(sqrt((u-e.x)^2+(v-e.y)^2)/sqrt((x-e.x)^2+(y-e.y)^2)-1.3)<.01)
  end

  -- Each movement can break off each other one, and a cut can break off a bite. No head moves much faster than in a normal strike.
  for name in pairs(most) do
    local look=models.look('necks',cast[name].o)
    local n,order=look.m.n,look.m.order
    local function act(id) return function(e) G.act(e,id,1.5,.8) end end
    local first={{'a bite',function(e) e.wind=.67 end},{'a wave',act('heavy')},{'a roar',act('roar')},{'a sip',function(e) local x,y=K.place(e,1) K.drink(e,1,3,x+.6,y) end},
      {'a drink',function(e) K.drink(e,nil,3) end},{'a wake',function(e) K.wake(e) end,'asleep'},{'a growth',function(e) K.grow(e,1) end,'stump'}}
    local second={{'a bite of head 2',function(e) e.which=2 e.wind=.67 end},{'a wave',act('heavy')},{'a roar',act('roar')},{'a flinch',act('flinch')},{'a stop',function(e) e.pose,e.wind=0,nil end},{'a stun',function(e) e.wind,e.still=nil,60 end},
      -- The head that bites is the next one from the middle outward. Nobody can cut the gold head.
      {'a cut',function(e) if not K.cut(e,order[(e.figure.blows or 0)%n+1]) then K.cut(e,1) end end}}
    local function play(a,b,when)
      return film(look,(when+(b and b[1]=='a stun' and 200 or 10))/60,b and when-1 or 0,function(e,f)
        if f==0 and a[3]=='asleep' then for i=1,n do K.set(e,i,a[3]) end elseif f==0 and a[3] then K.set(e,1,a[3],6) end
        if f==20 then a[2](e) elseif f==when and b then b[2](e) end
        -- A creature does not call its rules in a stun.
        G.time=G.time+1/60
        if (e.still or 0)>0 then e.still=e.still-1 else K.update(e,1/60) end
      end,{def={look=name,time=1.6},look=look,x=300,y=300,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0,target={x=302,y=302}})
    end
    local limit=1.25*max(play(first[1],nil,90),play(first[2],nil,120))
    for _,a in ipairs(first) do for _,b in ipairs(second) do for _,when in ipairs{45,63,95} do
      if a[1]~=b[1] then local far=play(a,b,when) check(('%s of %s in frame %d after %s'):format(b[1],name,when,a[1]),far<limit,('%.1f of %.1f'):format(far,limit)) end
    end end end
  end

  -- A long play with cuts, fire, barrels and movements in any order. The heads always have a state, no head jumps, and nothing stays open.
  for name in pairs(most) do
    local look=models.look('necks',cast[name].o)
    local n,gold=look.m.n,cast[name].o.gold
    local e={def={look=name,time=1.6},look=look,x=300,y=300,z=0,fx=sqrt(.5),fy=sqrt(.5),cool=0}
    local good,why,kind=true
    local acts={'heavy','roar','breath','sweep','flinch','stomp','look','quarrel','shake'}
    math.randomseed(5)
    local far=film(look,90,0,function(e,f)
      local again
      K.update(e,1/60)
      if f%13==0 and f<4500 then
        local q,i=math.random(1,14),math.random(1,n)
        if q<3 then K.cut(e,i) elseif q==3 then K.burn(e,i) elseif q==4 then K.drink(e,i,2.4) elseif q==5 then K.drink(e) elseif q==6 then K.wake(e) elseif q==7 then K.wake(e,i)
        elseif q==8 and not due(e) then G.act(e,acts[math.random(1,#acts)],1.6,.8) elseif q==9 and not e.wind and (e.pose or 0)<=0 then e.wind=.7 elseif q==10 and math.random()<.2 then K.start(e,math.random(1,n)) again=true end
      end
      local count=0
      for i=1,n do local s=K.state(e,i) if s~='none' then count=count+1 end if i==gold and s~='awake' and s~='asleep' then good,why=false,'the gold head is '..s end end
      if count<1 or count>n or e.extra and (e.extra%1~=0 or e.extra<0) then good,why=false,count end
      return again
    end,e)
    check('a long play of '..name,good,why) check('no head of '..name..' jumps',far<22,far)
    check('nothing stays open in '..name,not due(e) and not e.which and not e.goal and K.count(e,'small')==0 and K.count(e,'stump')==0,K.count(e,'stump'))
  end

  -- The creature calls the rules on its own, and its body keeps the heads.
  K.start(m,9) m.pose=0
  K.cut(m,3) kit.run(K.swell+2) check('the game grows a head',K.state(m,3)=='awake')
  K.set(m,3,'burnt') motion.update(m,look,G.time) G.hurt(m,9999,h,{pure=true})
  local body=G.bodies[#G.bodies] check('a dead hydra',m.dead and body and body.figure==m.figure)
  body.age=0 check('the dead heads',motion.update(body,look,G.time).pose.extra==heads('AABAAAAAA'))
  X.creatures.trial_hydra=nil
  kit.clean()
end
return T

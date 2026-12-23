-- Dragons, in each of their movements and with each of their options.
return function(kit)
  local G,check,shapes,sound,strong=kit.G,kit.check,kit.shapes,kit.sound,kit.strong
  local models,cast,motion,hero,rig=require 'models',require 'cast',require 'motion',require 'hero',require 'rig'
  -- h is the hero of the test. new starts a new game with another one.
  local h
  local function new(calling) h=kit.new(calling) return h end
  new() strong()
  local dragon=models.dragon
  local n,N,Z,pi,abs,min,max=dragon.nodes,rig.N,rig.Z,math.pi,math.abs,math.min,math.max
  -- Place the nodes without a camera. A node then holds its place forward, to the left and above the ground in units of the body.
  local function bare(look,p) for i=0,11 do N[i]=i%5==0 and 1 or 0 end rig.k=0 look:move(p) end
  local function at(k) return N[k*12+3],N[k*12+7],N[k*12+11] end
  -- The motion module gives the pose, so that it has every field that a body plan can read.
  local function pose(o) local p=motion.update({x=300,y=300,fx=1,fy=0,def={time=1}},G.look('drake'),0).pose p.step,p.time=0,0 for k,v in pairs(o) do p[k]=v end return p end
  -- A movement at u. Its blow is in the middle.
  local function moving(act,u,air) return pose{act=act,u=u,k=1,air=air,wind=u<.45 and 1 or 0,hit=u>=.45 and u<.6 and 1 or 0,follow=u>=.6 and 1.6*(1-u) or 0} end
  local function mouth() local a,b=N+n.jaw*12,N+n.skull*12 return math.acos(min(1,a[0]*b[0]+a[4]*b[4]+a[8]*b[8])) end
  local parts={n.body,n.skull,n.jaw,n.toes,n.toes+1,n.arm+1,n.arm+6,n.arm+22,n.tail+9}
  local function change(name,o) local q={} for k,v in pairs(cast[name].o) do q[k]=v end for k,v in pairs(o) do q[k]=v end return models.look('dragon',q) end
  check('movements of a dragon',#dragon.acts==20)
  local count=0
  for _,c in ipairs(cast) do if c.model=='dragon' then
    count=count+1
    local look,name=G.look(c.name),c.name
    local two,still=look.m.two,{}
    check('shapes of '..name,look.shapes<=(look.size<1.5 and 150 or 260),look.shapes)
    for _,q in ipairs(look.idle) do check('small movement of '..name,look.acts[q[1]] and q[2]>=1) end
    bare(look,pose{})
    for i=0,two and 1 or 3 do local _,_,z=at(n.toes+i) check(name..' stands on its feet',z>.8 and z<1.1,z) end
    if two then for i=0,1 do local _,_,z=at(n.arm+1+16*i) check(name..' stands on its wrists',z>.5 and z<1,z) end end
    check('closed mouth of '..name,mouth()<.05 and Z[n.fire]==0 and Z[n.eyes]==1)
    for _,k in ipairs(parts) do still[k]={at(k)} end
    for _,act in ipairs(dragon.acts) do
      local far=0
      for u=.1,.91,.2 do
        bare(look,moving(act,u))
        for k=n.neck,n.tail+9 do if k<=n.neck+6 or k>=n.tail then local _,_,z=at(k) check(('%s stays above the ground in %s'):format(name,act),z>.3,z) end end
        for k=n.toes,n.toes+(two and 1 or 3) do local _,_,z=at(k) check(('the feet of %s in %s'):format(name,act),z>.8,z) end
        for k,q in pairs(still) do local x,y,z=at(k) far=max(far,abs(x-q[1]),abs(y-q[2]),abs(z-q[3])) end
      end
      check(('%s shows %s'):format(name,act),far>3,far)
      for a=0,7 do for _,u in ipairs{.3,.5,.7} do
        check(('%s in %s'):format(name,act),sound(look,moving(act,u),a*pi/4) and sound(look,moving(act,u,1),a*pi/4))
      end end
    end
  end end
  check('dragons',count>=9)
  -- The largest dragon fits into a picture of 1024 by 512 pixels with a depth of 250. The depth is largest between two of the 8 directions.
  for _,name in ipairs{'great_dragon','white_wyrm'} do
    local look=change(name,{scale=3})
    local w,h,deep=0,0,0
    local function measure(p,a)
      local c=models.trace(look,a*pi/8,p,shapes,0)
      local x0,y0,x1,y1=rig.bounds() w,h=max(w,x1-x0),max(h,y1-y0)
      for i=0,c-1 do local q=shapes[i] if q.a<32 then deep=max(deep,abs(q.az)+q.aw,abs(q.bz)+q.bw) end end
    end
    for a=0,15 do
      for i=0,7 do measure(pose{air=1,step=i/8},a) measure(pose{air=1,step=i/8,glide=1,bank=i%3-1},a) measure(pose{anger=1,step=i/8,pace=i%2,run=i%3},a) end
      for _,act in ipairs(dragon.acts) do for u=.02,.99,.04 do measure(moving(act,u),a) measure(moving(act,u,1),a) end end
    end
    check('the size of the largest dragon',look.size==3 and w<1024 and h<512 and deep<250,('%d %d %.1f'):format(w,h,deep))
  end
  -- Each movement tells what happens.
  for _,name in ipairs{'drake','wyvern','great_dragon'} do
    local look=G.look(name)
    local two=look.m.two
    local function see(act,u,k,o) local p=moving(act,u) for a,b in pairs(o or {}) do p[a]=b end bare(look,p) return at(k) end
    bare(look,pose{})
    local sx,_,sz=at(n.skull) local _,_,bz=at(n.body) local tip=n.arm+6 local _,_,tz=at(tip)
    local _,_,z=see('roar',.6,n.skull) check(name..' roars with a high head and an open mouth',z>sz+2 and mouth()>.5) local _,_,w=at(tip) check(name..' raises its wings in a roar',w>tz+15,w-tz)
    -- A foe in front sees the skin of an open wing, and not its edge. The number is the area of the skin in the picture at angle 0.
    local function flat(k) local x,y,z=at(k) return y,.866*z-.5*x end
    for act,u in pairs{roar=.6,raise=1,breath=.7,land=.4,stretch=.5} do
      see(act,u,tip,{wind=0,hit=0})
      local area,a,b=0,flat(n.arm+1)
      for j=tip,tip+2 do local c,d=flat(j) local e,f=flat(j+1) area=area+abs((c-a)*(f-b)-(d-b)*(e-a))/2 end
      check(('the skin of the wings of %s in %s'):format(name,act),area>120,area)
    end
    local _,_,up=see('heavy',.3,n.body) local _,_,down=see('heavy',.5,n.body) check(name..' rises and stamps',up>bz+3 and down<bz-1)
    if not two then local _,_,a=see('heavy',.3,n.toes+2) local _,_,b=see('heavy',.3,n.toes) local _,_,c=see('heavy',.5,n.toes+2) check(name..' stamps with its front feet',a>8 and b<1.1 and c<1.1) end
    local _,_,up=see('stomp',.3,n.body) for i=0,two and 1 or 3 do local _,_,z=at(n.toes+i) check(name..' lifts all its feet',z>5,z) end
    local _,_,down=see('stomp',.5,n.body) local _,_,w=at(two and n.arm+1 or tip) check(name..' falls flat with its wings',up>bz+5 and down<bz-3 and w<4,('%.1f %.1f %.1f'):format(up-bz,down-bz,w))
    for i=0,two and 1 or 3 do local _,_,z=at(n.toes+i) check(name..' lands on its feet',z<1.1,z) end
    local _,_,z=see('leap',.35,n.toes) check(name..' jumps',z>1.5,z) local _,_,z=see('leap',.5,n.toes) check(name..' lands after a jump',z<1.1,z)
    local _,a=see('sweep',.3,n.tail+9) local x,b=see('sweep',.65,n.tail+9) check('the tail of '..name..' goes around',a<-10 and b>8 and x>-30)
    -- The glow starts at the chest, climbs up the neck without a gap and reaches the mouth before the blow.
    local mx,_,mz=see('breath',.44,n.fire,{at=.45}) check('the glow of '..name..' shows between the teeth',mouth()>.2 and Z[n.fire]>.5 and mz>sz)
    local last,seen=1e9,true
    for i=1,24 do
      local x,_,z=see('breath',i/25*.45,n.fire,{at=.45})
      local d=math.sqrt((x-mx)^2+(z-mz)^2) if i==1 then check('the glow of '..name..' starts at the chest',d>16 and z<mz-9,d) end
      seen,last=seen and Z[n.fire]>.3 and d<last+.1,d
    end
    check('a glow climbs up the neck of '..name,seen and last<.1,last)
    -- A raised foot stands beside the head and is free of the body. Then it strikes in front of the chest.
    local paw=two and n.arm+17 or n.toes+3
    local x,y,z=see('claw',.3,paw) check(name..' raises a claw',z>bz+(two and 2 or 0) and y<(two and -9 or -5.5),('%.1f %.1f'):format(y,z-bz))
    local x2,y2,z2=see('claw',.5,paw) check('the claw of '..name..' strikes',x2>x+3 and x2>14 and y2>y+6 and z2<z-6,('%.1f %.1f %.1f'):format(x2-x,y2-y,z2-z))
    local _,l=see('breath',.5,n.skull,{hit=0,follow=1}) local _,r=see('breath',.9,n.skull,{follow=.2}) check('the head of '..name..' goes from left to right',l>4 and r<-2.5,l..' '..r)
    -- The breath starts at the mouth. At angle 0 the way ahead is x+y, and the left hand is on the side of x-y.
    for a,o in pairs{[1]={u=.5,hit=1},[-1]={u=.8,follow=.3}} do
      local p=pose(o) p.act,p.k='breath',1
      local x,y,lift=models.mouth(look,0,p) local ahead,side=(x+y)/math.sqrt(2),(x-y)/math.sqrt(2)
      check('the mouth of '..name..' in a breath',ahead>1.2*look.size and side*a>.1 and abs(side)<ahead*.42 and lift>5*look.size and lift<16*look.size,('%.2f %.2f %.1f'):format(ahead,side,lift))
      local x2,y2=models.mouth(look,pi,p) check('a dragon that faces the other way',abs(x+x2)<.01 and abs(y+y2)<.01)
    end
    local fx,_,fz=see('breath',.7,n.skull,{follow=.5}) check('the breath of '..name..' goes forward',fx>sx+5 and fz<sz-6 and mouth()>.5 and Z[n.fire]>.5)
    local a=see('wing',.3,tip) local b=see('wing',.5,tip) check('the wings of '..name..' beat to the front',b>a+20)
    local far,_,low=see('bite',.5,n.skull,{act=nil,u=0,k=0}) local far2=see('bite',.3,n.skull,{act=nil,u=0,k=0}) check('the bite of '..name,far>sx+5 and far2<sx and low<sz-5)
    local _,_,z=see('kneel',1,n.body) check(name..' kneels',z<bz-5)
    local x,y=see('sleep',1,n.skull) local ex,ey=at(n.tail+9) check(name..' curls up and shuts its eyes',Z[n.eyes]==0 and (x-ex)^2+(y-ey)^2<120 and y>5)
    local _,_,z=see('pant',1,n.skull) check(name..' hangs its head',z<sz-8) local _,_,z=see('eat',1,n.skull) check(name..' eats from the ground',z<sz-10)
    local _,_,z=see('takeoff',.3,n.body) check(name..' crouches for a start',z<bz-1.5)
    -- The jump and the dive end with their blow.
    for _,q in ipairs{{'leap'},{'dive',1}} do
      bare(look,pose{act=q[1],air=q[2],u=.97,k=.5}) local _,_,a=at(n.skull) local _,_,w=at(tip) bare(look,pose{air=q[2]}) local _,_,b=at(n.skull) local _,_,v=at(tip) check(('%s of %s does not come back'):format(q[1],name),abs(a-b)<2.5 and abs(w-v)<8,('%.1f %.1f'):format(a-b,w-v))
    end
    -- In the air the body moves against the beat, and a glide holds the wings.
    local least,most,wing1,wing2=1e9,-1e9
    for i=0,15 do bare(look,pose{air=1,step=i/16}) local _,_,b=at(n.body) local _,_,w=at(tip) if w<least then least,wing1=w,b end if w>most then most,wing2=w,b end local _,_,f=at(n.toes) check(name..' draws its legs in',f>.8) end
    check('the wings of '..name..' beat',most-least>25 and wing1>wing2+1.5)
    bare(look,pose{air=1,glide=1,step=.1}) local _,_,a=at(tip) bare(look,pose{air=1,glide=1,step=.6}) local _,_,b=at(tip) check('a glide of '..name,abs(a-b)<.01)
    bare(look,pose{air=1,glide=1,bank=1}) local _,_,a=at(tip) local _,_,b=at(tip+16) check(name..' leans to the right hand',a>b+10)
    bare(look,pose{fall=1}) local x,y,z=at(n.body) local _,foot=at(n.toes) check(name..' falls on its side',z<bz-5 and foot>8 and Z[n.eyes]==0)
    -- A death has parts: a cry with the head up, the legs that give way, the fall to the side, and the left wing that comes down last.
    local _,_,cry=see(nil,0,n.skull,{fall=.28,wind=0,k=0}) local open=mouth() local _,_,b=at(n.body) check(name..' cries out',cry>sz+1.5 and open>.4 and b>bz-1.5,('%.1f %.1f %.1f'):format(cry-sz,open,b-bz))
    local _,_,b=see(nil,0,n.body,{fall=.5,wind=0,k=0}) local up=N[n.body*12+10] check('the legs of '..name..' give way first',b<bz-3 and up>.8,('%.1f %.2f'):format(b-bz,up))
    local x,y=see(nil,0,tip,{fall=.84,wind=0,k=0}) local _,_,a=at(n.body) local u,v=see(nil,0,tip,{fall=1,wind=0,k=0}) local _,_,b=at(n.body) local way=math.sqrt((x-u)^2+(y-v)^2)
    check('one wing of '..name..' settles after the body',way>4 and abs(a-b)<.3,('%.1f %.1f'):format(way,a-b))
  end
  check('a large body falls slowly',G.look('drake').falls>.7 and G.look('great_dragon').falls>G.look('drake').falls+.3)
  -- An angry dragon holds its wings half open. A wyvern stays on its wrists and lifts the fingers of its wings.
  for _,c in ipairs(cast) do if c.model=='dragon' then
    local look,name=G.look(c.name),c.name
    local two,tip=look.m.two,n.arm+6
    for _,o in ipairs{{},{pace=1,run=0,step=.3},{pace=1,run=1,step=.7}} do
      bare(look,pose(o)) local _,y,z=at(tip) local shut=mouth()
      o.anger=1 bare(look,pose(o)) local _,y2,z2=at(tip)
      check(name..' opens its wings in anger',two and z2>z+2 or not two and y2>y+5 and z2>z+3,('%.1f %.1f'):format(y2-y,z2-z)) check(name..' shows its teeth',mouth()>shut+.05)
      if two and not o.pace then for i=0,1 do local _,_,z=at(n.arm+1+16*i) check(name..' stays on its wrists',z>.5 and z<1,z) end end
      for k=n.neck,n.tail+9 do if k<=n.neck+6 or k>=n.tail then local _,_,z=at(k) check(name..' stays above the ground in anger',z>.3,z) end end
      for a=0,7 do check(name..' in anger',sound(look,pose(o),a*pi/4)) end
    end
    -- An open wing is not a thin line at any angle. The number is the area of its skin in the picture. A wyvern in anger stands on its wings.
    local open={turn={air=1,glide=1,bank=1},roar={act='roar',k=1,u=.6},raise={act='raise',k=1,u=.5}}
    if not two then open.anger,open.bite,open.flinch={anger=1},{anger=1,wind=1},{anger=1,act='flinch',k=1,u=.5} end
    for text,o in pairs(open) do
      bare(look,pose(o))
      for a=0,7 do
        local c,s=math.cos(a*pi/4),math.sin(a*pi/4)
        local function flat(k) local x,y,z=at(k) return c*y-s*x,.5*(c*x+s*y)-.866*z end
        local most=0
        for i=0,16,16 do
          local area,x,y=0,flat(n.arm+1+i)
          for j=tip+i,tip+i+2 do local p,q=flat(j) local e,f=flat(j+1) area=area+abs((p-x)*(f-y)-(q-y)*(e-x))/2 end
          most=max(most,area)
        end
        check(('the wing of %s in %s at angle %d'):format(name,text,a),most>45,most)
      end
    end
    -- A blow and the other movements take over from the anger. A flinch does not.
    for _,q in ipairs{{'sweep',.5},{'heavy',.3},{'roar',.6},{'kneel',1}} do
      local p=moving(q[1],q[2]) if q[1]=='roar' or q[1]=='kneel' then p.wind,p.hit,p.follow=0,0,0 end
      bare(look,p) local x,y,z=at(tip) p.anger=1 if p.wind+p.hit>0 then p.at=.45 end bare(look,p) local u,v,w=at(tip)
      check(('%s of %s in anger'):format(q[1],name),abs(x-u)+abs(y-v)+abs(z-w)<.01)
    end
  end end
  do
    -- The anger comes with a foe, and it leaves when the foe is gone. Every state has its own key.
    local look=G.look('drake')
    local e={x=300,y=300,fx=1,fy=0,def={time=1}}
    local now,a,seen=0,nil,{}
    local function go(t) for _=1,math.floor(t*60+.5) do now=now+1/60 a=motion.update(e,look,now) local p=a.pose local text=('%g %g %g'):format(p.time,p.anger,p.fall) check('the key of the anger is exact',a.key%1==0 and a.key<2^53 and (not seen[a.key] or seen[a.key]==text)) seen[a.key]=text end end
    go(.5) check('a calm dragon',a.pose.anger==0) e.target={} go(.4) check('an angry dragon',a.pose.anger==1 and a.pose.fall==0)
    e.target=nil go(.5) check('the anger leaves slowly',a.pose.anger>.3 and a.pose.anger<.7) go(.7) check('the anger ends',a.pose.anger==0)
    e.wind=.4 go(.35) check('a blow shows the anger',a.pose.anger==1) e.wind,e.target=nil,{}
    -- The drop from the air gains speed until the body meets the ground. The body that lies still keeps one picture.
    e.air=60 go(.5) e.air,e.body,e.age=nil,true,0
    local function fall(t) for _=1,math.floor(t*60+.5) do now=now+1/60 e.age=e.age+1/60 a=motion.update(e,look,now) end end
    fall(look.falls*.42) check('a slow start of the drop',a.fall>.15 and a.fall<.35 and a.pose.anger<1,a.fall) fall(look.falls*.45) check('the body is on the ground',a.fall==1 and a.pose.fall<1)
    fall(.3) local key,pictures=a.key,0 for _=1,300 do fall(1/60) if a.key~=key then pictures=pictures+1 end end check('a dead dragon keeps its picture',pictures==0 and a.pose.fall==1 and a.pose.anger==0,pictures)
    local rider={hero=true,x=300,y=300,fx=1,fy=0,def={time=1}} for i=0,30 do motion.update(rider,look,i/60) end check('the mount of the hero is calm',rider.figure.pose.anger==0)
    -- A dragon that sleeps does not lie down in front of the player. A dragon that starts to sleep does.
    local s={x=300,y=300,fx=1,fy=0,def={time=1},hold='sleep'} local q=motion.update(s,look,0) check('a sleeping dragon comes into view',q.pose.act=='sleep' and q.pose.k==1 and q.pose.u==1)
    s={x=300,y=300,fx=1,fy=0,def={time=1}} motion.update(s,look,0) s.hold='sleep' q=motion.update(s,look,.1) check('a dragon lies down slowly',q.pose.act=='sleep' and q.pose.k<.3)
    -- A run does not start in one picture.
    s={x=300,y=300,fx=1,fy=0,def={time=1}} motion.update(s,look,0)
    for i=1,20 do s.x=s.x+8/60 q=motion.update(s,look,i/60) if i==1 then check('a soft start of a run',q.pose.pace<.3) end end check('a run',q.pose.pace>=1)
  end
  -- No part of the body jumps between two pictures, and the way back after a blow has small steps too.
  for _,name in ipairs{'drake','wyvern'} do
    local look=G.look(name)
    local function smooth(text,most,count,go)
      local last,far={},0
      for i=0,count do
        bare(look,go(i/count,i))
        for k=1,n.arm+31 do if k~=n.fire then
          local x,y,z=at(k) local q=last[k]
          if q then far=max(far,math.sqrt((x-q[1])^2+(y-q[2])^2+(z-q[3])^2)) end
          last[k]={x,y,z}
        end end
      end
      check(('%s moves without a jump in %s'):format(name,text),far<most,far)
    end
    smooth('death',7.5,32,function(u) return pose{fall=u} end)
    smooth('sleep',4,30,function(u) return pose{act='sleep',u=1,k=u} end)
    local e={x=300,y=300,fx=1,fy=0,def={time=1},poseId='breath',poseT=2.8,pose=2.8,poseAt=.8}
    local function frame(i) e.pose=max(0,2.8-i/60) return motion.update(e,look,i/60).pose end
    for i=0,65 do frame(i) end
    smooth('the end of a breath',4,110,function(_,i) return frame(66+i) end)
    local e={x=300,y=300,fx=1,fy=0,def={time=1},air=60}
    for i=0,60 do motion.update(e,look,i/60) end
    e.air,e.body=nil,true
    smooth('a death in the air',8,60,function(_,i) e.age=i/60 return motion.update(e,look,1+i/60).pose end)
  end
  -- Each option builds a body, and small ones stay cheap.
  for _,horns in ipairs{'back','curled','crown','antler','none'} do for _,crest in ipairs{'spikes','plates','sail','none'} do
    for i,tail in ipairs{'spade','spikes','club','fin','sting','none'} do
      local look=change('drake',{horns=horns,crest=crest,tailEnd=tail,legs=i%2==0 and 2 or nil,young=i%3/2,frill=i==1 and 0xff8040 or nil})
      check(('a drake with %s, %s and %s'):format(horns,crest,tail),look.shapes<=175 and sound(look,moving('roar',.5),1) and sound(look,pose{air=1,step=.3},4),look.shapes)
    end
  end end
  for _,o in ipairs{{horns='wrong'},{tailEnd='wrong'}} do local good,text=pcall(change,'drake',o) check('a clear message for a wrong name',not good and text:find('unknown name')) end
  local child,grown=change('drake',{young=1,k=.62}),G.look('drake')
  bare(child,pose{}) local x=at(n.skull) bare(grown,pose{}) check('a young dragon has a short neck and a large head',x<at(n.skull)-2 and child.m.head>grown.m.head*1.3)
  check('a large body lies down slowly',G.look('great_dragon').held>G.look('drake').held+.2)
  -- A rider sits in front of the wings and stays still while the drake strikes.
  local gear=h.gear
  for _,id in ipairs{'drake','frost_drake','squall_drake'} do for _,weapon in ipairs{'longbow','longsword'} do
    h.gear={} for slot,id in pairs{body='plate',weapon=weapon,head='greathelm',cloak='cloak'} do h.gear[slot]=G.item(id,1) end
    local o=hero.options(h) o.mount=cast.mounts[id]
    local pair=models.look('human',o)
    check('a rider on '..id,pair.shapes<=340 and pair.body=='dragon' and pair.four and pair.tread>0 and pair.acts.own<#pair.acts,pair.shapes)
    check('the seat on '..id,pair.mount.m.seat[2]>4 and pair.mount.o.saddle)
    local x,y,lift=models.mouth(pair,0,moving('breath',.5)) check('the mouth of '..id..' with a rider',x+y>2 and lift>5)
    for _,act in ipairs(pair.acts) do for a=0,7 do for _,air in ipairs{0,1} do
      local p=moving(act,.5,air) p.trail=1 for j=0,8 do p.past[j*3],p.past[j*3+1]=j/8,1-j/8 end check(('the rider on %s in %s'):format(id,act),sound(pair,p,a*pi/4))
      local streak=false for i=0,pair.shapes-1 do if pair.acts[act]>pair.acts.own and math.floor(shapes[i].a/32)==rig.STREAK then streak=true end end
      check('no streak of a sword that rests',not streak and p.trail==1 and p.act==act)
      for i=0,pair.shapes-1 do shapes[i].a=0 end
    end end end
  end end
  h.gear=gear
  check('a wolf has no place for a breath',models.mouth(G.look('wolf'),0,pose{})==nil)
  -- The caller multiplies the place of the mouth by the field grown of a larger look, so the function does not.
  do
    local look=G.look('drake')
    local x,y,lift=models.mouth(look,1,moving('breath',.5))
    local x2,y2,lift2=models.mouth(setmetatable({grown=2,size=look.size*2},{__index=look}),1,moving('breath',.5))
    check('the mouth of a larger look',x==x2 and y==y2 and lift==lift2)
  end
  -- A dragon turns on the spot with steps, and its feet do not slide.
  for _,name in ipairs{'drake','wyvern','dragon'} do
    local look=G.look(name)
    local e={x=300,y=300,fx=1,fy=0,def={time=1}}
    local a=motion.update(e,look,0)
    e.fx,e.fy=-1,0
    local foot,way,drift,steps,seen={},0,0,0,{}
    for i=1,110 do
      local before=a.heading
      a=motion.update(e,look,i/60,64)
      local p=a.pose
      local text=('%f %f %f %f %f %f'):format(a.angle,p.step,p.pace,p.run,p.time,p.turn)
      check('the key of a turn is exact',a.key%1==0 and a.key<2^53 and (not seen[a.key] or seen[a.key]==text)) seen[a.key]=text
      way=way+abs((a.heading-before+pi)%(2*pi)-pi)*look.tread
      bare(look,p)
      for l=0,1 do
        local x,y,z=at(n.toes+l)
        -- The heading counts clockwise, so the left hand lies against it.
        x,y=(x*math.cos(a.heading)+y*math.sin(a.heading))*look.size,(x*math.sin(a.heading)-y*math.cos(a.heading))*look.size
        local q=foot[l]
        if z>1.02 then foot[l]=nil elseif q then drift=drift+math.sqrt((x-q[1])^2+(y-q[2])^2) q[1],q[2]=x,y else steps=steps+1 foot[l]={x,y} end
      end
      if i==8 then check(name..' needs time to turn',abs((a.heading-3*pi/4+pi)%(2*pi)-pi)>.5) end
    end
    check(name..' ends its turn',abs((a.heading-3*pi/4+pi)%(2*pi)-pi)<.01 and a.pace==0 and a.pose.turn==0)
    check(name..' steps in a turn',steps>=4,steps) check('the feet of '..name..' do not slide',drift<way*.6,drift/way)
  end
  -- The hero stores things in a field with the name bank, so his lean in the air is a different field.
  local e={hero=true,bank={},x=300,y=300,fx=1,fy=0,def={time=1},air=60,lean=1}
  for i=0,60 do motion.update(e,G.look('drake'),i/60) end check('the hero leans in a turn',e.figure.pose.bank==1)
end

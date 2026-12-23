-- Animals with four legs, in each of their movements.
return function(kit)
  local G,check,strong,clean,sound,rest=kit.G,kit.check,kit.strong,kit.clean,kit.sound,kit.rest
  local models,cast,motion,rig=require 'models',require 'cast',require 'motion',require 'rig'
  -- h is the hero of the test. new starts a new game with another one.
  local h
  local function new(calling) h=kit.new(calling) return h end
  new() strong()
  local beast=models.beast
  local n,N,pi=beast.nodes,rig.N,math.pi
  local up,out=math.cos(math.rad(30)),math.sin(math.rad(30))
  -- The place of a point on a node: forward, to the left and above the ground.
  local function place(k,x,y,z)
    local m=N+k*12
    local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]
    return b*out+c*up,a,c*out-b*up
  end
  local function lowest(look)
    local z=1e9
    for i=0,look.limbCount-1 do
      local p=look.limbs[i]
      local _,_,a=place(p.n1,p.x1,p.y1,p.z1) local _,_,b=place(p.n2,p.x2,p.y2,p.z2)
      z=math.min(z,a-p.r1,b-p.r2)
    end
    for i=0,look.eggCount-1 do
      local p=look.eggs[i]
      local m=N+p.n*12
      local a,b,c=m[8]*out-m[4]*up,m[9]*out-m[5]*up,m[10]*out-m[6]*up
      local _,_,q=place(p.n,p.x,p.y,p.z)
      z=math.min(z,q-math.sqrt((a*p.rx)^2+(b*p.ry)^2+(c*p.rz)^2))
    end
    return z
  end
  -- A movement at u. Its blow is in the middle.
  local function moving(act,u)
    local p=rest()
    p.act,p.u,p.k,p.hop=act,u,1,(act=='pounce' or act=='leap') and u>.2 and u<.5 and 1 or 0
    p.wind,p.hit,p.follow=u<.45 and 1 or 0,u>=.45 and u<.6 and 1 or 0,u>=.6 and 1.6*(1-u) or 0
    return p
  end
  local function mouth(look,p)
    rig.view(0,1) look:move(p)
    local a,b=N+n.jaw*12,N+n.skull*12
    return math.acos(math.max(-1,math.min(1,a[0]*b[0]+a[4]*b[4]+a[8]*b[8])))
  end
  check('movements of an animal',#beast.acts<=20)
  -- The most shapes of the animals that come in groups and of the bears. Any other animal has the limit of a boss.
  local most={wolf=90,dire_wolf=90,frost_wolf=90,boar=90,war_boar=90,rat=90,panther=90,sheep=90,ram=90,ox=90,deer=90,stag=90,rabbit=90,horse=90,nightmare=100,bear=60,white_bear=90,saddled=120}
  local count=0
  for _,c in ipairs(cast) do if c.model=='beast' then
    count=count+1
    local look,name,still=G.look(c.name),c.name,{}
    check('shapes of '..name,look.shapes<=(most[name] or 260),look.shapes)
    check('small movements of '..name,#look.idle>=(c.o.idle and 1 or 3)) for _,q in ipairs(look.idle) do check('small movement of '..name,look.acts[q[1]] and q[2]>=.5) end
    rig.view(0,1) look:move(rest()) check(name..' stands on the ground',math.abs(lowest(look))<.3,lowest(look))
    for k=n.trunk,n.tail do still[k]={place(k,0,0,0)} end
    for _,act in ipairs(beast.acts) do
      local far=0
      for u=.1,.91,.1 do
        rig.view(0,1) look:move(moving(act,u))
        check(('%s stays above the ground in %s'):format(name,act),lowest(look)>-.6,lowest(look))
        for k,q in pairs(still) do local x,y,z=place(k,0,0,0) far=math.max(far,math.abs(x-q[1]),math.abs(y-q[2]),math.abs(z-q[3])) end
      end
      check(('%s shows %s'):format(name,act),far>look.m.leg4*.08,far)
      for a=0,7 do for _,u in ipairs{.3,.5,.7} do check(('%s in %s'):format(name,act),sound(look,moving(act,u),a*pi/4)) end end
    end
    local dead=rest() dead.fall=1 rig.view(0,1) look:move(dead) check('a dead '..name..' lies on the ground',lowest(look)>-.6 and lowest(look)<.3,lowest(look))
    check('closed mouth of '..name,mouth(look,rest())<.01)
    for _,act in ipairs{'roar','howl','heavy','breath'} do local wide=0 for u=.1,.91,.1 do wide=math.max(wide,mouth(look,moving(act,u))) end check(name..' opens its mouth in '..act,wide>.3 or act=='heavy' and look.m.heavy=='gore',wide) end
    if look.m.strike=='bite' then local p=rest() p.wind=1 check('bite of '..name,mouth(look,p)>.5) end
    -- A wide blow goes from the left to the right with a front paw in the air, or with the head.
    local function around(u)
      rig.view(0,1) look:move(moving('sweep',u))
      local _,y,z=place(look.m.strike=='paw' and n.paw+2 or n.skull,look.m.strike=='paw' and 0 or look.m.hr*1.5,0,0)
      return y/look.m.L,z/look.m.leg4
    end
    local left,high=around(.3) local right=around(.5)
    check('the wide blow of '..name,left>.35 and right<-.25 and (look.m.strike~='paw' or high>.6),left..' '..right)
    -- The hind paws stand on the ground in the rise of a kick. They fly out behind the body and stay there after the blow.
    local function hind(u)
      rig.view(0,1) look:move(u and moving('kick',u) or rest())
      local x1,_,z1=place(n.paw,0,0,0) local x2,_,z2=place(n.paw+1,0,0,0)
      return (x1+x2)/2/look.m.leg4,(z1+z2)/2/look.m.leg4
    end
    local x0,z0=hind()
    for _,q in ipairs{{.3,0,.02},{.5,1.3,3},{.6,1,3},{1,0,.02}} do local x,z=hind(q[1]) check(('kick of %s at %.1f'):format(name,q[1]),z-z0>=q[2]-.02 and z-z0<=q[3] and (q[2]==0 or x-x0<-.6),z-z0) end
    -- A bow brings the head down between the front legs, and the croup stays up.
    local _,_,head=place(n.skull,0,0,0) local _,_,croup=place(n.rump,0,0,0)
    local bow=moving('kneel',1) bow.wind,bow.hit,bow.follow=0,0,0 rig.view(0,1) look:move(bow)
    local _,_,low=place(n.skull,0,0,0) local _,_,high=place(n.rump,0,0,0)
    check('bow of '..name,(low<head*.7 or c.o.kind=='rat') and high>croup*.95,low/head)
    -- Most animals with hoofs lie down in sit. The other ones have the shoulders high above the croup.
    -- As a short movement, sit starts and ends at the normal pose, and the head turns to both sides.
    local function sit(u)
      local p=moving('sit',u) p.wind,p.hit,p.follow=0,0,0 rig.view(0,1) look:move(p)
      local _,_,a=place(n.front,0,0,0) local _,_,b=place(n.rump,0,0,0)
      local _,y=place(n.skull,0,0,0) local _,y1=place(n.skull,1,0,0)
      return (a-b)/look.m.hip,b/look.m.z,y1-y
    end
    local slope,down,ahead=sit(1)
    check(name..' sits',down<.95 and math.abs(ahead)<.01 and (look.m.hoof and not look.m.haunches and math.abs(slope)<.2 or slope>.5),slope)
    local _,z1,left=sit(.34) local _,z2,right=sit(.67) check(name..' looks to both sides',z1<.95 and z2<.95 and left>.5 and right<-.5,left..' '..right)
    for u=0,.99,.99 do local _,z=sit(u) check('the ends of a short sit of '..name,math.abs(z*look.m.z-croup)<.2,z*look.m.z-croup) end
    -- In the warning of a charge, a front paw scrapes the ground. After the run, the head hangs low and the paws stand apart.
    local function part(act,u,w,f,at,pace)
      local p=moving(act,u) p.wind,p.hit,p.follow,p.at,p.pace,p.run,p.step=w,0,f,at,pace or 0,2,.3 rig.view(0,1) look:move(p)
      local x,y=place(n.paw+3,0,0,0) local _,_,z=place(n.skull,0,0,0)
      check(('%s of %s at %.2f stays above the ground'):format(act,name,u),lowest(look)>-.6,lowest(look))
      return x,z,math.abs(y)
    end
    local front,back=-99,99 for u=.08,.36,.01 do local x=part('charge',u,1,0,.4) front,back=math.max(front,x),math.min(back,x) end
    check(name..' scrapes the ground',front-back>look.m.leg4*.6,(front-back)/look.m.leg4)
    local _,_,beside=part('charge',.1,1,0,.4) part('charge',.6,0,.8,.4,1)
    local _,tired,apart=part('charge',.8,0,.4,.4)
    check('the rest of '..name..' after a charge',(tired<head*.87 or c.o.kind=='rat') and apart>beside+look.m.leg4*.1,tired/head)
    -- The same rest follows a big blow, but only when the animal has the time for it.
    for _,act in ipairs{'heavy','pounce','rear','stomp'} do
      local _,z1=part(act,.75,0,.4,.5) local _,z2=part(act,.75,0,.4,.7)
      check(('the rest of %s after %s'):format(name,act),c.o.kind=='rat' or z1<z2*.85 and z1<head*.87,z1/z2)
    end
    -- The raised front paws come out of the chest, also on short legs. 1 is the radius of the chest.
    for act,least in pairs{rear=1.4,stomp=1.15} do
      local far=0
      for u=.25,.4,.01 do
        part(act,u,1,0,.45)
        local x0,y0,z0=place(n.trunk,look.m.hip,0,0) local x1,y1,z1=place(n.trunk,look.m.hip+1,0,0)
        for paw=n.paw+2,n.paw+3 do
          local x,y,z=place(paw,0,0,0) x,y,z=x-x0,y-y0,z-z0
          -- Behind the shoulders, only the way from the middle line of the body counts.
          local back=math.min(0,x*(x1-x0)+y*(y1-y0)+z*(z1-z0))
          far=math.max(far,math.sqrt(math.max(0,x*x+y*y+z*z-back*back))/look.m.R)
        end
      end
      check(('%s shows its front paws in %s'):format(name,act),far>least,far)
    end
    -- The body sways in a long warning, so the animal is never still before its blow.
    for _,act in ipairs{'heavy','rear','stomp','kick','sweep'} do
      local low,high=99,-99
      for u=.2,.36,.01 do part(act,u,1,0,.7) local _,y=place(n.skull,0,0,0) low,high=math.min(low,y),math.max(high,y) end
      check(('%s sways in the warning of %s'):format(name,act),high-low>look.m.L*.015,(high-low)/look.m.L)
    end
  end end
  check('animals',count>=17)
  -- A wrong name in a row of a pack gives an error with this name.
  for key,value in pairs{kind='wolv',ears='sharp',tail='brush',horn='bul',strike='bit',heavy='rais'} do
    local ok,why=pcall(models.look,'beast',{c=0x808080,[key]=value})
    check('wrong name of '..key,not ok and why:find(value,1,true),why)
  end
  -- A look can have parts of its own, and an animal without a tail is possible.
  local plain={kind='wolf',c=0x808080,tail='none'}
  local bare=models.look('beast',plain).shapes
  plain.saddle=0x4a2a22 check('a light saddle has 12 shapes',models.look('beast',plain).shapes==bare+12) plain.saddle=nil
  plain.more=function(s) s.node=40 rig.ball(s,0,0,0,1,0xffffff) end
  plain.moves=function(s,p) rig.spot(40,n.skull,0,0,9+p.time) end
  local own=models.look('beast',plain)
  rig.view(0,1) own:move(rest())
  local x,y,z=place(40,0,0,0) local x2,y2,z2=place(n.skull,0,0,9)
  check('parts of its own',own.shapes==bare+1 and math.abs(x-x2)+math.abs(y-y2)+math.abs(z-z2)<.001)
  -- The direction of a node on the ground, from the picture itself. It is 0 down the picture and pi/2 to the left, like a heading.
  local function points(k)
    local m=N+k*12
    return math.atan2(-m[0],m[4]*out+m[8]*up)
  end
  -- An animal turns on the spot with steps. A paw that stands on the ground stays there, and equal keys give equal pictures.
  for _,name in ipairs{'wolf','bear','horse','ox','deer','rat'} do
    local look=G.look(name)
    local e={x=300,y=300,fx=1,fy=0,def={time=1}}
    local a=motion.update(e,look,0)
    e.fx,e.fy=-1,0
    local foot,steps,way,drift,seen,lead,count={},0,0,0,{},0,0
    for i=1,150 do
      -- It walks on for the last 60 pictures.
      if i>90 then e.x=e.x-1.7/60 end
      local before=a.heading
      a=motion.update(e,look,i/60,64)
      local p=a.pose
      local text=('%f %f %f %f %f %f'):format(a.angle,p.step,p.pace,p.run,p.time,p.turn)
      check('the key of a turn is exact',a.key%1==0 and a.key<2^53 and (not seen[a.key] or seen[a.key]==text)) seen[a.key]=text
      if i<=90 then
        local s=(a.heading-before+pi)%(2*pi)-pi
        way=way+math.abs(s)*look.tread
        rig.view(a.angle,look.size) look:move(p)
        check(name..' points along its heading',math.abs((points(n.trunk)-a.angle+pi)%(2*pi)-pi)<.3)
        check('the side of a turn',s*p.turn>=0)
        if p.turn~=0 then lead,count=lead+((points(n.skull)-a.angle+pi)%(2*pi)-pi)*(p.turn<0 and -1 or 1),count+1 end
        for l=0,3 do
          -- The place of the paw on the ground, from its place in the picture.
          local _,_,z=place(n.paw+l,0,0,0)
          local x,y=N[(n.paw+l)*12+3],(N[(n.paw+l)*12+7]+z*up)/out
          local q=foot[l]
          if z>(look.m.foot+.12)*look.size then if q then drift=drift+math.sqrt((q[3]-q[1])^2+(q[4]-q[2])^2) end foot[l]=nil
          elseif q then q[3],q[4]=x,y else steps=steps+1 foot[l]={x,y,x,y} end
        end
      end
      if i==6 then check(name..' needs time to turn',a.heading~=before and math.abs(a.heading-3*pi/4)>.5) end
      if i==90 then check(name..' ends its turn',math.abs(a.heading-3*pi/4)<.001 and a.pace==0 and p.turn==0) end
      if i==150 then check(name..' walks on',a.pace>.4 and p.turn==0) end
    end
    check(name..' steps in a turn',steps>=8,steps) check('the paws of '..name..' do not slide',drift<way*.5,drift/way)
    check(name..' looks into the turn',lead/count>.3,lead/count)
  end
  -- The short legs of a small animal make at most 6 strides in one second in a turn.
  for _,name in ipairs{'rabbit','rat'} do
    local look,e=G.look(name),{x=300,y=300,fx=1,fy=0,def={time=1}}
    local a,most=motion.update(e,look,0),0
    e.fx=-1
    -- The first picture brings the legs to the start of a stride.
    for i=1,60 do local before=a.step a=motion.update(e,look,i/60) if i>1 then most=math.max(most,(a.step-before)%1*60) end end
    check(name..' turns with quiet steps',most>1 and most<=6.01,most)
  end
  -- An animal that is alone walks, rests and shows small movements. A person breaks them off at once.
  for _,id in ipairs{'sheep','horse','wolf','bear','rabbit'} do
    new() strong() clean()
    local m=G.spawn(id,h.x+9,h.y+9)
    local look,still,count,last=G.look(m.def.look),0,0
    h.shade=true
    for i=1,240*30 do
      G.updateMob(m,1/30)
      local a=motion.update(m,look,i/30)
      if a.pace==0 then still=still+1 end
      if a.act and a.act~=last then count=count+1 end
      last=a.act
    end
    check(id..' walks and rests',still>240*30*.5 and still<240*30*.97,still/240/30)
    check(id..' shows small movements',count>=16,count)
    h.shade=nil
    for i=1,240 do motion.update(m,look,240+i/30) if m.figure.idle and m.figure.k==1 then break end end
    check(id..' is in a small movement',m.figure.idle)
    m.x,m.y,m.hx,m.hy,m.think=h.x+1.2,h.y,h.x,h.y,0
    -- The creature can start another movement, such as a jump. k is the weight of the small one.
    local away,wind,k,small=0,false,1,m.figure.act
    for i=1,45 do G.updateMob(m,1/30) local a=motion.update(m,look,249+i/30) k=a.act==small and a.k or 0 wind=wind or m.wind or m.pose>0 away=math.max(away,G.dist(m,h)) end
    if id=='wolf' or id=='bear' then check(id..' attacks at once',m.target==h and wind and k==0) elseif id=='rabbit' then check('a rabbit runs away at once',away>3.5 and k==0,away) end
  end
  -- Only an animal at rest and without a rider counts the time to its next small movement three times as fast.
  do
    local look,e=G.look('horse'),{x=300,y=300,fx=1,fy=0,def={time=1},hold='lie'}
    local a=motion.update(e,look,0)
    for i=1,30 do motion.update(e,look,i/30) end
    local before=a.still for i=31,300 do motion.update(e,look,i/30) end check('a pose that stays keeps the time',a.still==before)
    e.hold=nil for i=301,320 do motion.update(e,look,i/30) end check('an animal at rest',a.still>before and look.often)
    check('a rider keeps his own time',not models.look('human',{mount=cast.mounts.horse}).often)
  end
  -- A blow ends a small movement in less than 0.15 seconds, so that the player sees the warning.
  for _,name in ipairs{'wolf','bear','horse','boar'} do
    local look,e,t=G.look(name),{x=300,y=300,fx=1,fy=0,def={time=1}},0
    local a=motion.update(e,look,0)
    for i=1,60*60 do t=t+1/60 motion.update(e,look,t) if a.idle and a.k==1 then break end end
    check(name..' at rest',a.idle and a.k==1)
    e.wind=motion.wind for i=1,9 do t=t+1/60 e.wind=e.wind-1/60 motion.update(e,look,t) end check('the warning of '..name,a.k==0 and not a.pose.act and a.pose.wind>0,a.k)
  end
  -- A mount below a rider at rest makes small movements that the rider does not know. A blow, a ride and a person on foot end them.
  for id,mount in pairs(cast.mounts) do if not mount.model then
    local look,foot=models.look('human',{mount=mount}),models.look('human',{})
    local seen,moves={},0
    for _,q in ipairs(look.idle) do check('the list of a rider on '..id,not seen[q[1]] and q[1]~='sit' and look.acts[q[1]]) seen[q[1]]=true if look.acts[q[1]]>look.acts.own then moves=moves+1 end end
    check('small movements of the mount '..id,moves>=2,moves)
    local e,t={x=300,y=300,fx=1,fy=0,hero=true,def={time=1}},0
    local a=motion.update(e,look,0)
    local function go(v,l) t=t+1/60 e.x=e.x+v/60 return motion.update(e,l or look,t) end
    local function wait() for i=1,60*240 do go(0) if a.idle and a.k==1 and a.act>look.acts.own then return i end end end
    check('a rider at rest on '..id,(wait() or 0)>=2.9*60)
    for i=1,12 do go(6) end check('the head of '..id..' comes up slowly',a.k>.2 and a.pace>0) for i=1,20 do go(6) end check('the ride of '..id,a.k==0)
    for i=1,40 do go(0) end wait()
    e.swingT,e.swingAt=1,motion.contact for i=1,9 do e.swingAt=e.swingAt-1/60 go(0) end check('a blow from the saddle of '..id,a.k==0 and not a.pose.act and a.pose.wind>0)
    e.swingT,e.swingAt=nil,nil for i=1,60 do go(0) end wait()
    go(0,foot) check('on foot after '..id,not a.act and a.k==0 and not a.pose.act)
  end end
  -- A rider keeps his size and his place on the back in each movement that only the mount knows.
  for id,mount in pairs(cast.mounts) do if (mount.model or 'beast')=='beast' then
    local pair=models.look('human',{mount=mount})
    for _,act in ipairs(beast.acts) do if pair.acts[act]>pair.acts.own then for _,u in ipairs{.3,.5,.7} do
      for a=0,7 do check(('rider of %s in %s'):format(id,act),sound(pair,moving(act,u),a*pi/4)) end
      check('the size of a rider',math.abs(math.sqrt(N[2]^2+N[6]^2+N[10]^2)-2*(pair.m.size or 1))<.01)
    end end end
  end end
end

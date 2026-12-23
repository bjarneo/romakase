-- The rules test of the mounts: their bodies, the saddle, the legs and the hands of a rider, the way into the saddle and out of it, the
-- fall over the side, and the riders who are foes. With the word print after the name of the part, it writes what it measures.
local T={}
local foes={'orc_rider','orc_rider_cleaver','pale_knight','pale_knight_blade'}
function T.limits(kit) for _,name in ipairs(foes) do kit.limits[name]=260 end end
function T.test(kit)
  local check=kit.check
  local ffi=require 'ffi'
  local models,cast,motion,hero,Rig=require 'models',require 'cast',require 'motion',require 'hero',require 'rig'
  local abs,max,min,sqrt,sin,cos,asin,pi=math.abs,math.max,math.min,math.sqrt,math.sin,math.cos,math.asin,math.pi
  local N,Z=Rig.N,Rig.Z
  -- The nodes of a person, of a beast and of the saddle.
  local CHEST,HEAD,SHIN,FOOT,HAND,TOOL=3,4,8,10,16,18
  local TRUNK,RUMP,FRONT,NECK,SKULL,PAW=1,2,3,4,5,16
  local SADDLE,GROUND,REIN,STIRRUP=models.kit.SADDLE,models.kit.GROUND,146,148
  local out=ffi.new('tk_shape[?]',2048)
  local show=arg and arg[1]=='print' and print or function() end
  local ids={'horse','wolf','boar','nightmare','bear','great_wolf','great_stag','unicorn'}

  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=0,fly=false,u=0,k=0,air=0,glide=0,bank=0,at=1,turn=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local sets={robe={body='robe',weapon='staff'},plate={body='plate',weapon='longsword',shield='kite'},bow={body='leather',weapon='longbow'},hand={}}
  local function person(set,mount)
    local g={} for slot,id in pairs(sets[set]) do g[slot]={id=id,n=1} end
    local o=hero.options{style={skin=1,cut=2,hair=3,shirt=2},gear=g}
    o.mount=mount
    return models.look('human',o)
  end
  local function rider(set,id) return person(set,cast.mounts[id]) end
  -- Draw a pose. The nodes then hold the places of the rider, of the saddle and of the ground below the mount.
  local function draw(look,p,angle) return models.trace(look,angle or .6,p,out,0) end
  -- A point of the node n in the axes of the node q, in pixels of the rider.
  local function at(n,q,x,y,z)
    local m,v=N+n*12,N+q*12
    x,y,z=x or 0,y or 0,z or 0
    local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3]-v[3],m[4]*x+m[5]*y+m[6]*z+m[7]-v[7],m[8]*x+m[9]*y+m[10]*z+m[11]-v[11]
    local k=1/(Rig.k*sqrt(v[0]*v[0]+v[4]*v[4]+v[8]*v[8]))
    return (v[0]*a+v[4]*b+v[8]*c)*k,(v[1]*a+v[5]*b+v[9]*c)*k,(v[2]*a+v[6]*b+v[10]*c)*k
  end
  local function apart(a,b) local x,y,z=at(a,b) return sqrt(x*x+y*y+z*z) end
  -- Place the nodes of a beast without a camera: x points forward, y to the left and z up, in units of the model.
  local function place(look,p) ffi.fill(N,48) N[0],N[5],N[10]=1,1,1 Rig.k=1 for i=0,191 do Z[i]=1 end look:move(p) end

  -- The bodies and the saddle -------------------------------------------------------------
  for name,most in pairs{dire_wolf=90,war_boar=90,nightmare=100,white_bear=90,great_wolf=100,great_stag=90,unicorn=100} do
    local look=models.look('beast',cast[name].o)
    check('shapes of '..name,look.shapes<=most,look.shapes)
    check('movements of '..name,look.acts.rear and look.acts.kick and look.acts.charge and look.acts.shake)
  end
  for _,id in ipairs(ids) do
    local o=cast.mounts[id]
    check('the saddle of '..id,o.saddle)
    local bare,cloth={},{} for k,v in pairs(o) do bare[k],cloth[k]=v,v end
    bare.saddle,cloth.cloth=nil,0x12ab56
    local look,naked,other=models.look('beast',o),models.look('beast',bare),models.look('beast',cloth)
    show(id,'shapes',look.shapes)
    check('the saddle of '..id..' has 12 shapes',look.shapes==naked.shapes+12 and look.shapes<=111,look.shapes)
    local hue=0 for i=0,other.eggCount-1 do local q=other.eggs[i] if abs(q.r-0x12)<1.5 and abs(q.g-0xab)<1.5 then hue=hue+1 end end
    check('the colour of the blanket of '..id,other.shapes==look.shapes and hue==1,hue)
    local pair=rider('plate',id)
    for _,act in ipairs{'mount','dismount','thrown','whistle','rear','kick','charge','shake','roar'} do check(('a rider on %s knows %s'):format(id,act),pair.acts[act]) end
    check('the names of a rider on '..id,#pair.acts<=38,#pair.acts)
  end
  do
    -- A row without a wish keeps the body of the animal. Iron adds 14 shapes.
    local o={} for k,v in pairs(cast.war_boar.o) do o[k]=v end
    local plain=models.look('beast',o).shapes
    o.iron=0x808490 check('the iron of a mount',models.look('beast',o).shapes==plain+14)
  end
  -- An armour covers a part of the coat, so the coat leaves out these shapes. The armour has 28 shapes, and a rider needs up to 243 of the 340.
  for _,id in ipairs{'nightmare','unicorn'} do
    local o={} for k,v in pairs(cast.mounts[id]) do o[k]=v end
    local plain=models.look('beast',o).shapes
    o.barding,o.saddle='steel',nil
    local less=plain-12-models.look('beast',o).shapes check('the coat of '..id..' below an armour',less>=14,less)
  end

  -- The reins of an armour go to the hands of the rider, and its stirrups follow his feet. A horn takes the place of the spike.
  for _,id in ipairs(ids) do
    local iron={id='barding',n=1,mat='iron'}
    local o=hero.options{style={skin=1,cut=2,hair=3,shirt=2},gear={body={id='robe',n=1},steed=iron}}
    o.mount=hero.barded(cast.mounts[id],iron)
    local look=models.look('human',o)
    local reins,stirrups=0,0
    for i=0,look.mount.limbCount-1 do
      local n=look.mount.limbs[i].n2
      if n==REIN or n==REIN+1 then reins=reins+1 elseif n==STIRRUP or n==STIRRUP+1 then stirrups=stirrups+1 end
    end
    draw(look,pose{pace=1,run=2,step=.3})
    local far=0
    for i=0,1 do
      local a,b=N+(REIN+i)*12,N+(HAND+i)*12
      far=max(far,sqrt((a[3]-b[3])^2+(a[7]-b[7])^2+(a[11]-b[11])^2)/Rig.k)
    end
    show(id,'armour',look.shapes,reins,stirrups,far)
    check('the reins of an armour on '..id,reins==2 and stirrups==2 and far<.1,('%d %d %.1f'):format(reins,stirrups,far))
    check('the horn of '..id,not look.mount.m.horned==(id~='unicorn'))
  end

  -- The legs of a rider ---------------------------------------------------------------------
  -- Collect the shapes of the mount below a rider. Straps and thin horns do not count for the legs. thin asks for them too.
  local body={}
  local function collect(look,p,thin)
    local a,b,c,d,e=look.limbCount,look.eggCount,look.faceCount,look.dotCount,look.trailCount
    look.limbCount,look.eggCount,look.faceCount,look.dotCount,look.trailCount=0,0,0,0,0
    local n,count=draw(look,p),0
    look.limbCount,look.eggCount,look.faceCount,look.dotCount,look.trailCount=a,b,c,d,e
    for i=0,n-1 do
      local s=out[i]
      local kind=math.floor(s.a/32)
      if kind==0 and max(s.aw,s.bw)>(thin or 1.1)*Rig.k then
        count=count+1 body[count]={s.ax,s.ay,s.az,s.aw,s.bx-s.ax,s.by-s.ay,s.bz-s.az,s.bw-s.aw}
      elseif kind==1 then
        -- Turn the sums of the squared axes into the form that tests a point.
        local xx,xy,xz,yy,yz,zz=s.aw,s.bx,s.by,s.bz,s.bw,s.cy
        local A,B,C=yy*zz-yz*yz,xz*yz-xy*zz,xy*yz-xz*yy
        local D=1/max(1e-6,xx*A+xy*B+xz*C)
        count=count+1 body[count]={s.ax,s.ay,s.az,egg=true,A*D,B*D,C*D,(xx*zz-xz*xz)*D,(xy*xz-xx*yz)*D,(xx*yy-xy*xy)*D}
      end
    end
    for i=count+1,#body do body[i]=nil end
  end
  -- The way from a point to the nearest shape in pixels of the rider. It is below 0 inside the body.
  local function gap(n,x,y,z)
    local m=N+n*12
    x,y,z=x or 0,y or 0,z or 0
    local X,Y,Q=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]
    local best=1e9
    for _,q in ipairs(body) do
      local a,b,c=X-q[1],Y-q[2],Q-q[3]
      local v
      if q.egg then
        local r=sqrt(max(0,q[4]*a*a+q[7]*b*b+q[9]*c*c+2*(q[5]*a*b+q[6]*a*c+q[8]*b*c)))
        v=r<.01 and -9 or sqrt(a*a+b*b+c*c)*(1-1/r)
      else
        local u=max(0,min(1,(a*q[5]+b*q[6]+c*q[7])/max(.01,q[5]^2+q[6]^2+q[7]^2)))
        v=sqrt((a-u*q[5])^2+(b-u*q[6])^2+(c-u*q[7])^2)-q[4]-u*q[8]
      end
      best=min(best,v)
    end
    return best/Rig.k
  end
  -- The shin has its knee at the node SHIN and its ankle at the node FOOT.
  local function leg(i)
    local a,b,best=N+(SHIN+i)*12,N+(FOOT+i)*12,min(gap(SHIN+i),gap(FOOT+i),gap(FOOT+i,2.6))
    local x,y,z=a[3],a[7],a[11]
    for j=1,3 do
      local u=j/4
      a[3],a[7],a[11]=x+(b[3]-x)*u,y+(b[7]-y)*u,z+(b[11]-z)*u
      best=min(best,gap(SHIN+i))
      a[3],a[7],a[11]=x,y,z
    end
    return best
  end
  local gaits={{'rest',0,0},{'walk',1,0},{'trot',1,1},{'gallop',1,2}}
  for _,id in ipairs(ids) do
    local least,foot,rein,face=9,0,0,9
    for _,set in ipairs{'robe','plate','bow','hand'} do
      local look=rider(set,id)
      for _,g in ipairs(gaits) do for i=0,15 do
        local p=pose{pace=g[2],run=g[3],step=i/16,time=i/8}
        collect(look,p)
        least=min(least,leg(0),leg(1))
        -- The feet stand in the stirrups, and the hands without a weapon hold the reins.
        foot=max(foot,apart(FOOT,STIRRUP),apart(FOOT+1,STIRRUP+1))
        local r=look.m.reins
        if r==2 then rein=max(rein,apart(HAND,REIN),apart(HAND+1,REIN+1))
        elseif r==1 then rein=max(rein,apart(HAND,REIN),apart(HAND,REIN+1)) elseif r==3 then rein=max(rein,apart(HAND+1,REIN),apart(HAND+1,REIN+1)) end
        -- Neither the neck nor the horns nor the flames come to the face of the rider.
        collect(look,p,.1)
        face=min(face,gap(HEAD))
      end end
    end
    show(id,'leg',least,'stirrup',foot,'reins',rein,'face',face)
    check('the legs of a rider stay outside of '..id,least>-.1,least)
    check('the feet in the stirrups of '..id,foot<2.4,foot)
    check('the reins of '..id,rein<1.6,rein)
    check('the face of a rider on '..id,face>2.2,face)
  end

  -- The movements of the mount with a rider: the feet stay in the stirrups, and on a mount that rears he lifts his weapon.
  for _,id in ipairs(ids) do
    local look,foot,least=rider('plate',id),0,9
    for _,act in ipairs{'rear','kick','charge','shake','roar'} do
      for i=0,12 do
        local u=i/12
        local p=pose{act=act,u=u,k=min(1,u*8,(1-u)*6),wind=u<.45 and min(1,u*5) or 0,hit=u>=.45 and u<.55 and 1 or 0,follow=u>=.55 and 1-(u-.55)/.45 or 0,at=.5}
        collect(look,p)
        foot,least=max(foot,apart(FOOT,STIRRUP),apart(FOOT+1,STIRRUP+1)),min(least,leg(0),leg(1))
      end
    end
    draw(look,pose{act='rear',u=.4,k=1,wind=1,at=.5})
    local _,_,tip=at(TOOL,GROUND,12) local _,_,head=at(HEAD,GROUND)
    show(id,'stirrup',foot,'leg',least,'weapon above the head',tip-head)
    check('the feet of a rider while '..id..' moves',foot<2.4,foot)
    check('the legs of a rider while '..id..' moves',least>-1.6,least)
    check('a rider lifts his weapon when '..id..' rears',tip>head+4,tip-head)
  end

  -- The robe of a rider covers his knees. Its hem hangs between the seat and the ground, outside of the shin, and a gallop lifts its back end.
  for _,id in ipairs(ids) do
    local look=rider('robe',id)
    check('the robe of a rider on '..id,look.m.rings and not look.m.robe)
    for i=0,1 do
      -- The lowest row of the cloth on this side: q is its front end and r its back end.
      local d,g=1-2*i for _,n in ipairs(look.m.rings) do if n.side==d then g=n end end
      local q,r=g.n+(d>0 and 0 or g.count),g.n+(d>0 and g.count or 0)
      local function hem(p)
        draw(look,p)
        local x,y,z=at(q,SADDLE) local u,v,w=at(r,SADDLE) local _,b,c=at(SHIN+i,SADDLE) local _,_,f=at(FOOT+i,SADDLE)
        local out=-9 for j=0,g.count do local _,y=at(g.n+j,SADDLE) out=max(out,d*y) end
        return x,z,u,w,c>z and z>f and out>d*b-.5 and d*v>0
      end
      local x,z,u,w,fits=hem(pose())
      local x2,z2,u2,w2=hem(pose{pace=1,run=2,step=.3})
      show(id,'robe',i,'rest',x-u,z-w,'gallop',x2-u2,z2-w2)
      check('the hem of a robe on '..id, x-u>4 and x2-u2>x-u and w2-z2>w-z+1,('%.2f %.2f %.2f %.2f'):format(x-u,w-z,x2-u2,w2-z2))
    end
  end

  -- Each back has its own way -----------------------------------------------------------------
  do
    local roll,rise,bend={},{},{}
    for _,id in ipairs(ids) do
      local look=models.look('beast',cast.mounts[id])
      local a,low,high,near,far=0,1e9,-1e9,1e9,-1e9
      for i=0,31 do
        place(look,pose{pace=1,run=0,step=i/32}) a=max(a,abs(asin(N[TRUNK*12+9])))
        place(look,pose{pace=1,run=2,step=i/32})
        local z=N[TRUNK*12+11]
        low,high=min(low,z),max(high,z)
        local l=0 for j=3,11,4 do l=l+(N[RUMP*12+j]-N[FRONT*12+j])^2 end
        near,far=min(near,sqrt(l)),max(far,sqrt(l))
      end
      roll[id],rise[id],bend[id]=a,(high-low)/look.m.leg4,(far-near)/look.m.L
      show(id,'roll',a,'rise',rise[id],'bend',bend[id])
    end
    check('a bear rolls',roll.bear>roll.horse*2 and roll.bear>.05,roll.bear)
    check('a wolf bends',bend.great_wolf>bend.horse*1.3 and bend.wolf>bend.horse*1.3,bend.wolf)
    check('a stag springs',rise.great_stag>rise.horse*1.3 and rise.great_stag>rise.bear*1.6,rise.great_stag)
    -- A rider leans forward in a gallop.
    for _,id in ipairs(ids) do
      local look=rider('hand',id)
      local function lean(p) draw(look,p) local x,_,z=at(CHEST,GROUND) local a,_,b=at(HEAD,GROUND) return math.atan2(a-x,b-z) end
      local still,most=lean(pose()),0
      for i=0,7 do most=most+lean(pose{pace=1,run=2,step=i/8})/8 end
      show(id,'lean',still,most) check('a rider on '..id..' leans forward in a gallop',most>still+.12,most-still)
    end
  end

  -- Into the saddle and out of it ---------------------------------------------------------------
  local marks={CHEST,HEAD,HAND,HAND+1,FOOT,FOOT+1}
  local function outline(q) local l={} for i,n in ipairs(marks) do l[i]={at(n,q)} end return l end
  -- The longest way of a part between two pictures. most limits the parts, and 2 asks for the chest and the head only.
  local function way(a,b,most) local d=0 for i=1,most or #a do d=max(d,sqrt((a[i][1]-b[i][1])^2+(a[i][2]-b[i][2])^2+(a[i][3]-b[i][3])^2)) end return d end
  local TILE=22.63             -- One tile on the ground in pixels.
  for _,id in ipairs(ids) do for _,side in ipairs{-1,1} do
    local foot,look=person 'plate',rider('plate',id)
    -- The hero walks to the side of the mount and looks at it. The rules then give him the place and the direction of the mount.
    local e={hero=true,x=10,y=10+.8*-side,fx=0,fy=side,def={time=1}}
    local now=0
    for _=1,30 do now=now+1/60 motion.update(e,foot,now) end
    draw(foot,e.figure.pose,e.figure.angle)
    local tall=select(3,at(HEAD,0))
    e.x,e.y,e.fx,e.fy=10,10,1,0
    e.poseId,e.poseT,e.pose='mount',.45,.45
    local last,step,trunk,low,sink,first=nil,0,0,9,0,nil
    local shown={}
    local function next()
      now=now+1/60 e.pose=max(0,e.pose-1/60)
      local a=motion.update(e,look,now)
      draw(look,a.pose,a.angle)
      local l=outline(GROUND)
      if last then step,trunk=max(step,way(l,last)),max(trunk,way(l,last,2)) end
      for i=5,6 do low=min(low,l[i][3]) end
      last=l
      return a.pose
    end
    local high
    for i=1,30 do
      local p=next()
      if i==1 then
        first=last
        local x=(last[5][1]+last[6][1])/2/TILE local y=(last[5][2]+last[6][2])/2/TILE
        show(id,side,'start',x,y,last[2][3]-tall)
        -- With fx=1 the left hand of the mount points to -y of the map.
        check('the way into the saddle of '..id..' starts at the old place',abs(x)<.12 and abs(y-side*.8)<.12 and last[5][3]<3.6 and abs(last[2][3]-tall)<3,('%.2f %.2f'):format(x,y))
      end
      shown[i]=p.load or 0
      sink=max(sink,p.load or 0)
      high=max(high or 0,last[1][3])
    end
    local ended=last
    draw(look,pose{ride=true},e.figure.angle)
    show(id,side,'step',step,trunk,'low',low,'load',sink,'end',way(outline(GROUND),ended))
    -- The leg that swings over the back is the fastest part.
    check('the way into the saddle of '..id..' has no jump',step<9.6 and trunk<3.6,('%.2f %.2f'):format(step,trunk))
    check('the feet stay above the ground beside '..id,low>1.2,low)
    check(id..' bends below the weight',sink>.8 and shown[1]==0 and shown[30]<.05,sink)
    check('the end of the way into the saddle of '..id,way(outline(GROUND),ended)<1.6,way(outline(GROUND),ended))
    -- Out of the saddle, to the side that goal names.
    e.goal={0,side*.8}
    e.poseId,e.poseT,e.pose='dismount',.35,.35
    last,step,trunk,low=nil,0,0,9
    for _=1,20 do next() end
    local x,y=(last[5][1]+last[6][1])/2/TILE,(last[5][2]+last[6][2])/2/TILE
    show(id,side,'dismount',step,trunk,low,x,y,last[2][3]-tall)
    check('the way out of the saddle of '..id,step<11.8 and trunk<4.6 and low>1.2,('%.2f %.2f'):format(step,trunk))
    check('a rider stands beside '..id,abs(y-side*.8)<.14 and abs(x)<.14 and abs(last[2][3]-tall)<3.4 and max(last[5][3],last[6][3])<4.6,('%.2f %.2f'):format(x,y))
  end end
  -- Without a goal, he gets off on the side that the player sees.
  do
    local look=rider('plate','horse')
    for a=0,7 do
      local angle=a*pi/4+pi/8
      draw(look,pose{act='dismount',u=.99,k=1},angle)
      local ground,left=N[GROUND*12+7],N[FOOT*12+7]
      check('the side of a rider who gets off',left>ground,a)
    end
  end

  -- The cloak lies on the back of a rider who bends forward on his way, and it does not go through his body.
  for _,id in ipairs{'wolf','great_stag','unicorn'} do
    local g={body={id='plate',n=1},cloak={id='cloak',n=1},weapon={id='longsword',n=1}}
    local o=hero.options{style={skin=1,cut=2,hair=3,shirt=2},gear=g}
    o.mount=cast.mounts[id]
    local look,deep=models.look('human',o),-9
    for _,act in ipairs{'mount','dismount'} do for i=0,20 do
      draw(look,pose{act=act,u=i/20*.99,k=1})
      -- The middle of the cloak in its second row, at the height of the ribs.
      deep=max(deep,(at(look.m.cape.n+5+2,CHEST)))
    end end
    show(id,'cloak',deep) check('the cloak of a rider on the way to '..id,deep<-1.4,deep)
  end

  -- A rider who dies with his mount lies beside it. Neither his weapon nor his hands go into the ground.
  for _,id in ipairs(ids) do for _,set in ipairs{'plate','robe'} do
    local look=rider(set,id)
    local tip,hand=9,9
    for i=0,12 do
      draw(look,pose{fall=i/12})
      tip=min(tip,select(3,at(TOOL,GROUND,look.o.tip or 14)))
      if i>5 then hand=min(hand,select(3,at(HAND,GROUND)),select(3,at(HAND+1,GROUND))) end
    end
    local _,away=at(CHEST,GROUND)
    show(id,set,'fall',tip,hand,away) check(('the weapon of a dead rider: %s %s'):format(id,set),tip>.5 and hand>.8 and away<-9,('%.2f %.2f %.2f'):format(tip,hand,away))
  end end
  -- The marks around a shield use the nodes of the seat after the seat is done, so they move no part of the rider.
  do
    local function marked(n)
      local g={} for slot,id in pairs(sets.plate) do g[slot]={id=id,n=1} end
      local o=hero.options{style={skin=1,cut=2,hair=3,shirt=2},gear=g}
      o.mount,o.wards=cast.mounts.unicorn,n
      return models.look('human',o)
    end
    local plain,marks,most=marked(nil),marked(3),0
    check('three marks around the shield of a rider',marks.shapes==plain.shapes+3,marks.shapes-plain.shapes)
    for _,p in ipairs{{},{pace=1,run=2,step=.4},{act='mount',u=.5,k=1},{act='dismount',u=.4,k=1},{fall=.5},{fall=1}} do
      draw(plain,pose(p))
      local was={} for n=0,19 do for j=3,11,4 do was[#was+1]=N[n*12+j] end end
      draw(marks,pose(p))
      local i=0 for n=0,19 do for j=3,11,4 do i=i+1 most=max(most,abs(N[n*12+j]-was[i])) end end
    end
    check('the marks of a shield move no part of a rider',most<1e-6,most)
  end
  -- The two nodes between a mount and its rider belong to no body plan.
  for _,c in ipairs(cast) do
    local s,clear=models.look(c.model,c.o),true
    for _,f in ipairs{s,s.mount or s} do
      local function other(n) if n==SADDLE or n==GROUND then clear=false end end
      for i=0,f.limbCount-1 do other(f.limbs[i].n1) other(f.limbs[i].n2) end
      for i=0,f.eggCount-1 do other(f.eggs[i].n) end
      for i=0,f.faceCount-1 do other(f.faces[i].n1) other(f.faces[i].n2) other(f.faces[i].n3) end
    end
    check('the nodes of the seat stay free in '..c.name,clear)
  end

  -- The fall over the side ----------------------------------------------------------------------
  -- The height above the ground in pixels. The root turns with the body, so this measure uses the axes of the camera.
  local function high(n,x) n=N+n*12 x=x or 0 return ((n[8]*x+n[11])*.5-(n[4]*x+n[7])*sqrt(.75))/Rig.k end
  for _,set in ipairs{'plate','robe','bow','hand'} do
    local look=person(set)
    draw(look,pose()) local stand=outline(0)
    local last,step,low,tip,turned=nil,0,9,9,9
    for i=0,54 do
      draw(look,pose{act='thrown',u=min(.99,i/54),k=1})
      local l={}
      for j,n in ipairs(marks) do l[j]={N[n*12+3]/Rig.k,N[n*12+7]/Rig.k,N[n*12+11]/Rig.k} low=min(low,high(n)-(n==HEAD and 1.6 or 0)) end
      -- The bow hangs beside the body, so only a blade and a staff count.
      if set=='plate' or set=='robe' then tip=min(tip,high(TOOL,look.o.tip or 14)) end
      if last then step=max(step,way(l,last)) end
      -- The way of the head above the chest is below 0 while the body stands on its head.
      turned,last=min(turned,high(HEAD)-high(CHEST)),l
    end
    local ended=outline(0)
    show(set,'thrown',step,low,tip,turned,'end',way(ended,stand))
    check('a fall from the saddle: '..set,turned<-3 and low>1.1 and tip>1 and step<9.5,('%.2f %.2f %.2f %.2f'):format(turned,low,tip,step))
    check('a thrown rider stands up: '..set,way(ended,stand)<1.5,way(ended,stand))
    draw(look,pose{act='whistle',u=.5,k=1})
    local near=min(apart(HAND,HEAD),apart(HAND+1,HEAD))
    show(set,'whistle',near) check('a hand at the mouth in a whistle: '..set,near<5.3,near)
  end

  -- Flames, breath and light ----------------------------------------------------------------------
  do
    local function moves(name,from,to)
      local look,most=models.look('beast',cast[name].o),0
      local old={}
      for t=0,3 do
        place(look,pose{time=t/4+.05})
        for n=from,to do local x,y,z=N[n*12+3],N[n*12+7],N[n*12+11] local q=old[n] if q then most=max(most,abs(x-q[1])+abs(y-q[2])+abs(z-q[3])) end old[n]={x,y,z} end
      end
      return most,look
    end
    local a,mare=moves('nightmare',60,85) local b,horned=moves('unicorn',28,57) local c,wolf=moves('great_wolf',100,100)
    show('flames',a,'light',b,'breath',c)
    check('the flames of a nightmare move at rest',a>.8 and mare.fine,a)
    check('the mane of a unicorn moves at rest',b>.4,b)
    check('the breath of a great wolf',c>1,c)
    -- The wind of a gallop lays the hair and the flames back.
    for look,n in pairs{[mare]=65,[horned]=35} do
      place(look,pose()) local x=N[n*12+3]-N[NECK*12+3]
      place(look,pose{pace=1,run=2,step=.3}) check('the wind in a mane',N[n*12+3]-N[NECK*12+3]<x-1.5,x)
    end
    -- The breath leaves the nose, and a dead wolf has none.
    place(wolf,pose{time=1.75}) local far=0 for j=3,11,4 do far=far+(N[100*12+j]-N[SKULL*12+j])^2 end
    check('the place of the breath',sqrt(far)<wolf.m.hr*4 and Z[100]>0,sqrt(far))
    place(wolf,pose{time=1.75,fall=1}) check('a dead wolf does not breathe',Z[100]==0)
    -- A mount that shines gives its light to the pair, also to a hero. The light of a burning weapon comes first.
    for name,light in pairs{nightmare=true,unicorn=true,pale_knight=true} do check('the light of '..name,models.look(cast[name].model,cast[name].o).light,light) end
    local h={style={skin=1,cut=2,hair=3,shirt=2},gear={},skills={},dirty=true}
    check('a hero has the light of his mount',hero.look(h,4).light==cast.mounts.nightmare.light and hero.look(h).light==nil)
    h.gear.weapon={id='emberfang',n=1} h.dirty=true
    local light=hero.look(h,4).light check('the light of a burning blade',light and light~=cast.mounts.nightmare.light)
  end

  -- The riders who are foes ----------------------------------------------------------------------------
  for _,name in ipairs(foes) do
    local c=cast[name]
    local look=models.look(c.model,c.o)
    show(name,look.shapes)
    check('shapes of '..name,look.shapes<=260,look.shapes)
    check(name..' rides',look.mount and look.mount.m.tack and c.o.mount.iron)
    for _,act in ipairs{'heavy','sweep','charge','roar','rear'} do check(name..' knows '..act,look.acts[act]) end
    -- A rider without his beast is a person of his own, and he stands on the ground.
    local o={} for k,v in pairs(c.o) do o[k]=v end o.mount=nil
    local walker=models.look('human',o)
    check(name..' on foot',walker.shapes==look.shapes-look.mount.count and draw(walker,pose{pace=1,step=.3})>0 and draw(walker,pose{fall=1})>0)
  end
  for name,other in pairs{orc_rider='orc_rider_cleaver',pale_knight='pale_knight_blade'} do
    check('the second look of '..name,cast[name].others[1]==other and cast[other].model=='human')
    local beast=cast[name..'_beast']
    check('the beast of '..name,beast and beast.model=='beast' and beast.o.saddle and beast.o.iron and beast.o.k==cast[name].o.mount.k)
  end
  do
    -- In a charge the lance points ahead.
    local c=cast.pale_knight
    local look=models.look('human',c.o)
    draw(look,pose{act='charge',u=1,k=1,pace=1,run=2,step=.2})
    local x,y,z=at(TOOL,GROUND,20) local a,b,d=at(TOOL,GROUND)
    show('lance',x-a,y-b,z-d) check('the lance in a charge',x-a>16 and abs(z-d)<9 and abs(y-b)<8,x-a)
  end
end
return T

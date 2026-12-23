-- The beasts that carry a rider: the dire wolf, the war boar, the nightmare, the white bear, the great wolf, the great stag and the unicorn.
-- All of them use the plan beast of models.lua. This file adds their coats, their flames, their light and their iron.
local P={}
local sin,cos,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
local TAU=2*pi

-- The lance of a rider. Its shaft gets thin toward the head, and an iron cup covers the hand.
function P.models(M,kit)
  require('arms').weapon('lance','spear',24.2,{16,0,22.4,0},function(d)
    local rod,ring,tri=d.rod,d.ring,d.tri
    rod(-8.6,-2.6,1.25,1,0x3c2a34) rod(-3,3,.85,.85,0x54342c) rod(2.8,12.6,1.5,1.05,0xc9d2cc) rod(12.4,20,1.05,.66,0x2f6a4c)
    ring(3,2.5,1.1,d.d) ring(4.4,1.9,.8,d.c) ring(-8.6,1.6,.7,d.d) ring(12.6,1.4,.5,d.f)
    d.leaf(.7,{19.4,.8,21,1.45,24.2})
    -- A long flag with two ends flies below the head.
    tri(d.s,{18.6,0,.7},{15,0,.8},{10.8,.6,4.4},0x2f8a5c) tri(d.s,{18.6,0,.7},{10.8,.6,4.4},{13,.4,6.6},0x3fa46e)
  end,{sign={5.2,0,11.8,0}})
end

function P.cast(add,C)
  local M,Rig=require 'models',require 'rig'
  local limb,egg,dot,bond,streak=Rig.limb,Rig.egg,Rig.dot,Rig.bond,Rig.streak
  local spot,N,Z=Rig.spot,Rig.N,Rig.Z
  local n=M.beast.nodes
  local TRUNK,RUMP,FRONT,NECK,SKULL,JAW,UPPER,LOWER,PAW,TAIL=n.trunk,n.rump,n.front,n.neck,n.skull,n.jaw,n.upper,n.lower,n.paw,n.tail
  local EAR=26
  local ink,bone=0x1a1026,0xf1e6c8
  -- The nodes of this file. A lock of hair and a flame have a middle and an end that move on their own.
  local LOCK,FLAME,MIST=28,60,100

  -- Hair ----------------------------------------------------------------------------
  -- Two shapes with one number have no dark line between them. So the tufts of a coat are one soft mass, and only its edge is ragged.
  local function new(s) return s.n%120+1 end
  local function tuft(s,id,k,x,y,z,dx,dy,dz,r,c,glow) s.n=id-1 s.node=k limb(s,x,y,z,x+dx,y+dy,z+dz,r,r*.22,c,glow) end
  -- The number of the first egg on a node. A tuft with this number grows out of that part of the body.
  local function skin(s,k) for _,q in ipairs(s.eggs) do if q[7]==k then return q.id end end return new(s) end
  -- The number of the waist between the croup and the chest.
  local function waist(s) for _,q in ipairs(s.limbs) do if q[9]==RUMP and q[10]==FRONT then return q.id end end return new(s) end
  -- A mane in rings around the neck. Each row holds its place on the neck, the radius, the length of the hair, the number of the tufts,
  -- their width and the turn of the first one. hue(g) gives the colour for an angle, and 0 is the top of the neck.
  -- sag pulls the hair down, one is true for rows that have no dark line between them, short makes the lower hair shorter, and out turns it away
  -- from the neck.
  local function mane(s,m,rows,hue,sag,one,short,out)
    out=out or .62
    local l=sqrt(m.nx*m.nx+m.nz*m.nz)
    local ax,az=m.nx/l,m.nz/l
    local id
    for _,q in ipairs(rows) do
      id=one and id or new(s)
      for i=1,q[4] do
        local g=(i-.5)/q[4]*TAU-pi+(q[6] or 0)
        local ox,oy,oz=-az*cos(g),sin(g),ax*cos(g)
        -- The hair below the neck is shorter, so it does not hide the front legs.
        local r,v=q[2],q[3]*(1-.3*max(0,-cos(g))*(short or 1))
        tuft(s,id,NECK,m.nx*q[1]+ox*r,oy*r*.94,m.nz*q[1]+oz*r,(-ax+ox*out)*v,oy*out*v,(-az+oz*out-(sag or .3))*v,q[5],hue(g))
      end
      s.n=id
    end
  end

  -- Tufts on the first links of a tail.
  local function brushy(s,m,c1,c2)
    local R=m.R
    local id=new(s)
    for i=0,1 do for d=-1,1,2 do tuft(s,id,TAIL+i,.6,d*R*.2,R*.12,-2.8,d*R*.32,-.9,R*.34,(i+d)%3==0 and c1 or c2) end end
  end

  -- Give the parts of a body on these nodes one number, so that no dark line cuts the coat. big leaves out the small parts.
  local function fuse(s,id,nodes,big)
    for _,q in ipairs(s.limbs) do if nodes[q[9]] and nodes[q[10]] and max(q[4],q[8])>(big or 0) then q.id=id end end
    for _,q in ipairs(s.eggs) do if nodes[q[7]] and max(q[4],q[5],q[6])>(big or 0) then q.id=id end end
  end
  -- A smooth coat: the trunk, the head with the neck, and each leg from the thigh to the hoof have no dark lines at their joints.
  local trunk,crown={[TRUNK]=true,[RUMP]=true,[FRONT]=true},{[NECK]=true,[SKULL]=true,[EAR]=true,[EAR+1]=true}
  local function smooth(s,m)
    for l=0,3 do s.n=s.n%120+1 fuse(s,s.n,{[UPPER+l]=true,[LOWER+l]=true,[PAW+l]=true},m.lr*.8) end
    fuse(s,skin(s,FRONT),trunk) fuse(s,skin(s,SKULL),crown,m.hr*.3)
  end
  -- Place a node at a point of its parent, moved by a way in the world. b is the pitch of the parent.
  local function drift(k,parent,b,x,y,z,dx,dy,dz)
    local c,e=cos(b),sin(b)
    spot(k,parent,x+dx*c-dz*e,y+dy,z+dx*e+dz*c)
  end
  -- Lift a node that is below the height r above the ground. Hair on the ground lies farther back.
  local function above(k,r)
    local a=N+k*12
    local low=r-(.866*(N[7]-a[7])+.5*(a[11]-N[11]))/Rig.k
    if low>0 then for j=0,2 do a[j*4+3]=a[j*4+3]+N[j*4+2]*low-N[j*4]*low*.5 end end
  end
  -- A soft cloud with n sides around its middle. The node turns to the viewer, and size is its radius.
  local function puff(s,k,n,level,c)
    for i=1,n do
      local a,b=i*TAU/n,(i+1)*TAU/n
      streak(s,{0,0,0,k,level},{cos(a),sin(a),0,k,0},{cos(b),sin(b),0,k,0},c)
    end
  end
  local function float(k,size,turn)
    local m,c,e=N+k*12,cos(turn)*size*Rig.k,sin(turn)*size*Rig.k
    m[0],m[1],m[2]=c,-e,0 m[4],m[5],m[6]=e,c,0 m[8],m[9],m[10]=0,0,size*Rig.k
  end

  -- The white bear ------------------------------------------------------------------
  local function bear(s,m)
    local R,o,hr=m.R,s.o,m.hr
    local pale,shade=o.c,o.shade
    local body,head=skin(s,FRONT),skin(s,SKULL)
    -- The trunk, the shoulders and the thighs are one smooth coat. The head and the neck are another one.
    fuse(s,body,trunk) for l=0,3 do fuse(s,body,{[UPPER+l]=true},m.lr*1.55) end
    fuse(s,head,crown,.9)
    for d=-1,1,2 do
      -- Long hair hangs from the belly, the elbows and the haunches. A tuft starts inside the body, so only its end shows.
      for i=0,4 do tuft(s,body,TRUNK,5.4-i*2.5,d*R*.62,-R*.2,-2.2,-d*R*.06,-R*(.82+.06*(i%2)),2.5,i%2==0 and o.belly or shade) end
      for i=0,1 do tuft(s,body,UPPER+2+(1-d)/2,-R*.3,d*R*.1,-R*(.35+i*.34),-2.1,d*.3,-1.5,1.35,i==0 and pale or shade) end
      tuft(s,body,RUMP,-R*.7,d*R*.62,-R*.12,-2,d*.4,-2.6,2,pale) tuft(s,body,RUMP,-R*.35,d*R*.72,-R*.5,-1.8,d*.4,-2.2,1.7,shade)
      -- The collar of the neck lies on the shoulders.
      tuft(s,head,NECK,m.nx*.3,d*2.5,m.nz*.3-.4,-3.4,d*1.7,-2.6,2,pale) tuft(s,head,NECK,m.nx*.42,d*1.3,m.nz*.4-2.4,-1.2,d*.5,-2.9,1.5,shade)
    end
    tuft(s,body,RUMP,-R*.95,0,R*.3,-1.9,0,-2,1.8,pale)
    -- A broad black nose.
    s.node=SKULL egg(s,hr*o.snout+hr*.34,0,-hr*.3,.8,1.05,.8,ink)
    s.n=body+40
  end

  -- The great wolf ------------------------------------------------------------------
  local function greatWolf(s,m)
    local o,hr=s.o,m.hr
    mane(s,m,{{.86,2.5,3.4,8,1.5,.2},{.5,2.9,4,8,1.8,.6},{.1,3.1,4.4,7,1.95,.1}},
      function(g) local v=abs((g+pi)%TAU-pi) return v<.8 and o.back or v<1.75 and o.c or o.bib end,.2,false,1.7)
    brushy(s,m,o.c,o.back)
    -- A scar crosses the left eye.
    s.node=SKULL
    limb(s,hr*.5,hr*.5,hr*.86,hr*.96,hr*.66,hr*.2,.36,.3,0xc09c98) limb(s,hr*1.02,hr*.64,hr*.06,hr*1.2,hr*.6,-hr*.42,.32,.2,0xc09c98)
    -- Its breath stands white in the air.
    puff(s,MIST,8,9,0xe4ecf4)
  end
  -- A breath comes with each slow beat of the clock. It leaves the nose, grows and goes up. A runner breathes twice as often and leaves it behind.
  local function breathing(s,p,q)
    local m=s.m
    local wind=p.pace*(1-p.fall)*min(1,.4+.4*p.run)
    local v=((p.time*(wind>.3 and 2 or 1)+.3)%1)/.7
    if v<1 and p.fall<.3 and (p.chill or 1)>.5 then
      drift(MIST,SKULL,q.face,m.nose+.5,0,m.drop-.4,1.4+4.2*v-9*v*wind,sin(v*3)*.5,-.6+2.8*v*v-1.5*v*wind)
      float(MIST,1.1+2.5*v,v*.8)
      Z[MIST]=1
    else Z[MIST]=0 end
  end

  -- The dire wolf --------------------------------------------------------------------
  local function direWolf(s,m)
    local o,hr=s.o,m.hr
    mane(s,m,{{.62,2.5,4,8,1.5,.3},{.14,2.9,4.6,7,1.7,0}},
      function(g) local v=abs((g+pi)%TAU-pi) return v<.9 and o.crest or v<1.9 and o.back or o.bib end)
    brushy(s,m,o.back,o.crest)
    -- Bristles stand on the shoulders and along the back.
    local R,id=m.R,new(s)
    for i=0,2 do tuft(s,id,FRONT,R*(.5-i*.62),(i%2-.5)*.6,R*(1.02-.06*i),-2.5,(i%2-.5)*.7,2.9-.3*i,1.25,i==1 and o.back or o.crest) end
    for i=0,2 do tuft(s,id,i==0 and TRUNK or RUMP,i==0 and -1 or R*(1-i*.55),(i%2-.5)*.5,R*(i==0 and .96 or .86-.04*i),-2.2,(.5-i%2)*.6,2-.35*i,1.05,i==1 and o.back or o.crest) end
    s.n=id
    -- Its upper teeth stand out of the closed mouth, and one eye has a scar.
    s.node=SKULL
    for d=-1,1,2 do limb(s,hr*(o.snout-.34),d*hr*.36,-hr*.5,hr*(o.snout-.32),d*hr*.4,-hr*.84,.42,.12,bone) end
    limb(s,hr*.72,-hr*.56,hr*.78,hr*1.02,-hr*.72,-hr*.1,.28,.18,0xc08a84)
  end

  -- The war boar --------------------------------------------------------------------
  local function warBoar(s,m)
    local o,hr,R=s.o,m.hr,m.R
    local a,w=skin(s,FRONT),waist(s)
    -- Long bristles hang from the shoulders and the flanks.
    for d=-1,1,2 do
      for i=0,2 do tuft(s,a,FRONT,R*(.7-i*.55),d*R*.62,R*(.42-i*.08),-2.6,d*1.7,-3,1.8,i==1 and o.c or o.back2) end
      for i=0,1 do tuft(s,w,TRUNK,-.2-i*3,d*R*.66,0,-3,d*1.1,-2.4,2,i==0 and o.back2 or o.c) end
    end
    s.n=a+30
    -- The long tusks go out and up. Two short ones stand behind them. A dead head lies on them.
    m.cheek=1.5
    local x,z=hr*(o.snout-.5),-hr*.36
    s.node=JAW
    for d=-1,1,2 do
      limb(s,x-hr*.1,d*hr*.4,z,x+hr*.22,d*hr*.86,z+hr*.3,hr*.2,hr*.17,0xe8d8b4)
      limb(s,x+hr*.22,d*hr*.86,z+hr*.3,x+hr*.34,d*hr*.98,z+hr*.92,hr*.17,hr*.12,bone)
      limb(s,x+hr*.34,d*hr*.98,z+hr*.92,x+hr*.1,d*hr*.84,z+hr*1.44,hr*.12,.1,bone)
      limb(s,x-hr*.34,d*hr*.46,z+hr*.1,x-hr*.24,d*hr*.72,z+hr*.72,hr*.14,.1,0xe8d8b4)
    end
  end

  -- Iron ----------------------------------------------------------------------------
  -- The option iron is the colour of the plates of a mount that carries a foe, and iron2 the colour of their edges. They have 14 shapes.
  local function plates(s,m)
    local o,hr,R=s.o,m.hr,m.R
    local c,e=o.iron,o.iron2 or 0x5c6070
    local nr,nx,nz=o.nr or R*.62,m.nx,m.nz
    local snout,drop=hr*(o.snout or 1.7),-hr*(o.kind=='horse' and 1.14 or .45)
    -- A plate with a spike lies on the face.
    s.node=SKULL
    limb(s,hr*.35,0,hr*.46,snout-hr*.3,0,drop+hr*.42,hr*.62,hr*.34,c)
    limb(s,hr*.9,0,hr*.62,hr*1.5,0,hr*1.5,hr*.24,.1,e)
    -- Rings of iron cover the upper side of the neck.
    s.node=NECK
    for i=0,2 do local u=.74-i*.33 egg(s,nx*u-.4,0,nz*u+nr*.3,1.5,nr*1.22,nr*1.12,i%2==0 and c or e) end
    -- The shoulders, the chest and the haunches.
    local ax,ay,ah=R*1.28*(o.front or 1),R*(o.front or 1),(o.hump or 0)*.4
    s.node=FRONT
    egg(s,ax*.42,0,ah+R*.26,ax*.72,ay*.94,R*.62,c) egg(s,ax*.42,0,ah-R*.36,ax*.72,ay*.88,R*.56,e)
    for d=-1,1,2 do egg(s,-R*.05,d*ay*.6,ah+R*.24,R*.74,R*.5,R*.82,c) end
    s.node=RUMP
    for d=-1,1,2 do egg(s,-R*.1,d*R*.56*(o.hind or 1),R*.26,R*.82,R*.5,R*.78,c) end
    egg(s,-R*.2,0,R*.62,R*.9,R*.34,R*.5,e)
    -- A spike stands on each shoulder.
    s.node=FRONT
    for d=-1,1,2 do limb(s,0,d*ay*.86,ah+R*.7,-.8,d*ay*1.3,ah+R*1.32,.9,.1,e) end
  end
  -- Return the function more of a look. It adds the coat, and then the iron of a mount that wears it.
  local function dress(coat) return function(s,m) coat(s,m) if s.o.iron then plates(s,m) end end end

  -- Hair and flames that move ---------------------------------------------------------
  -- A flame: a bright root, an end and a dark edge behind it. at is its first node of two. The option fire holds the three colours.
  local red={0xffb52c,0xff6a1a,0xc42a16}
  local function flame(s,id,parent,x,y,z,at,r,small)
    local c=s.o.fire or red
    s.n=id-1 bond(s,parent,x,y,z,at,0,0,0,r,r*.9,c[1],true)
    s.n=id-1 bond(s,at,0,0,0,at+1,0,0,0,r*.92,.12,c[2],true)
    if not small then s.n=id-1 bond(s,parent,x-r*.7,y,z-r*.1,at,-r*.8,0,r*.5,r*.9,.2,c[3],true) end
  end
  -- Move it. dx, dz is the way to its end at rest, and phase tells when it is long. The wind of a run lays it back.
  local function burn(p,parent,b,x,y,z,at,l,rise,phase,wind,fall)
    local t=TAU*(p.time*2+phase)
    local v=l*(1+.24*sin(t)+.14*sin(2.5*t+1))*(1-.45*fall)
    local sway=sin(t*1.5+phase*9)
    local a=rise*(1-.72*wind)*(1-fall)
    local dx,dz=-cos(a)*v,sin(a)*v
    drift(at,parent,b,x,y,z,dx*.42,sway*.35,dz*.5+.2)
    drift(at+1,parent,b,x,y,z,dx+sway*.3,sway*.9,dz+sin(t*2)*.4)
  end

  -- The nightmare -------------------------------------------------------------------
  -- Tell whether plates cover the body. The coat then leaves out the shapes below them, because a rider with his mount has 340 shapes at most.
  -- iron is the iron of this file, and barding is an armour that the hero puts on his mount.
  local function covered(s) return s.o.iron or s.o.barding end
  -- Its fires: the place on the neck and the croup, the size, the length and the angle above the horizontal.
  local manes={{1.06,1.02,1.1,5,1.25},{.86,1.12,1.4,6.2,1.2},{.62,1.16,1.6,7,1.12},{.36,1.16,1.6,6.8,1.02},{.08,1.1,1.45,6,.92},{-.22,1,1.2,4.6,.8}}
  local tails={{0,0,1.6,12,.12},{.5,1,1.3,9,.42},{-.4,-1,1.25,8.6,-.12},{.6,0,1.25,7.4,.78}}
  local function nightmare(s,m)
    s.fine=true
    local nr,nx,nz=s.o.nr,m.nx,m.nz
    local id,hot,iron=new(s),s.o.fire or red,covered(s)
    for i,q in ipairs(manes) do flame(s,id,NECK,nx*q[1]-.4,(i%2-.5)*.5,nz*q[1]+nr*q[2]*.7,FLAME+i*2-2,q[3],iron or i==1 or i==6) end
    -- A small flame stands between the ears.
    if not iron then flame(s,id,SKULL,m.hr*.1,0,m.hr*.7,FLAME+20,.8,true) end
    for i,q in ipairs(tails) do flame(s,id+1,RUMP,m.tx+q[1],q[2]*.5,m.tz,FLAME+10+i*2,q[3],i==4) end
    for l=0,3 do
      s.n=id+2
      bond(s,PAW+l,-.5,0,-.5,FLAME+22+l,0,0,0,m.lr*1.02,.14,hot[2],true)
      s.n=id+2
      bond(s,PAW+l,.1,0,-1.2,FLAME+22+l,-.1,0,-.8,m.lr*.7,.12,hot[1],true)
    end
    s.n=id+4
    -- Embers shine through the skin of the shoulders and the haunches. Iron covers them.
    if not iron then for d=-1,1,2 do
      s.node=FRONT limb(s,.9,d*3.45,1.4,-.9,d*3.75,-.6,.34,.2,0xff4a1a,true) limb(s,-.9,d*3.75,-.6,-.2,d*3.5,-2.2,.24,.12,0xff4a1a,true)
      s.node=RUMP limb(s,1.2,d*3.5,1.8,-.4,d*3.8,.2,.34,.2,0xff4a1a,true) limb(s,-.4,d*3.8,.2,.5,d*3.55,-1.6,.24,.12,0xff4a1a,true)
    end end
    -- Smoke comes out of the nose and rises from the mane.
    puff(s,MIST,6,8,0x3e3440) puff(s,MIST+1,6,7,0x3a2e3a)
  end
  local function burning(s,p,q)
    local m=s.m
    local fall,pace=p.fall,p.pace*(1-p.fall)
    local wind=pace*min(1,.35+.45*p.run)
    local b,c=q.pitch+q.neck,q.pitch
    local nr,nx,nz=s.o.nr,m.nx,m.nz
    for i,v in ipairs(manes) do burn(p,NECK,b,nx*v[1]-.4,(i%2-.5)*.5,nz*v[1]+nr*v[2]*.7,FLAME+i*2-2,v[4],v[5],i*.37,wind,fall) end
    burn(p,SKULL,q.face,m.hr*.1,0,m.hr*.7,FLAME+20,2.8,1.3,.2,wind,fall)
    for i,v in ipairs(tails) do burn(p,RUMP,c,m.tx+v[1],v[2]*.5,m.tz,FLAME+10+i*2,v[4],v[5]+.4*q.tail,i*.29,wind,fall) end
    for l=0,3 do
      local t=TAU*(p.time*3+l*.27)
      drift(FLAME+22+l,PAW+l,0,-.5,0,-.5,-1.3-2.2*wind+.4*sin(t),.3*sin(t*2),(2.6+.8*sin(t+1))*(1-.55*wind)*(1-.6*fall))
    end
    for i=0,1 do
      local v=(i*.45+p.time*1.5)%1
      if i==0 then drift(MIST,SKULL,q.face,m.nose+.6,0,m.drop,1+2.6*v-7*v*wind,sin(v*5)*.6,-.8+5*v-3*v*wind)
      else drift(MIST+1,FLAME+7,b,0,0,0,-1.5-3*v-7*v*wind,sin(v*5+2),.5+7.5*v*(1-.7*wind)) end
      float(MIST+i,(i==0 and 1.3 or 1.9)+2.6*v,v*2+i)
      Z[MIST+i]=fall<.5 and v<.82 and 1 or 0
    end
  end

  -- The unicorn ---------------------------------------------------------------------
  -- A lock of its mane: the place on the neck, the side, the length, the width and the colour. The colours run from silver to rose.
  local silver,rose,pearl=0xb0c2ee,0xdcb2dc,0xccd2e2
  local locks={{1.04,1,7.4,1.2,silver},{.92,-1,7.8,1.25,pearl},{.78,1,9.2,1.4,rose},{.62,-1,9.6,1.45,silver},{.46,1,9.6,1.45,pearl},{.3,-1,8.8,1.4,rose},{.12,1,7.6,1.3,silver},{-.06,-1,6.6,1.2,pearl}}
  local brush={{0,16.5,1.5,pearl},{1,14.4,1.3,rose},{-1,15,1.3,silver},{.4,12,1.15,pearl}}
  local function unicorn(s,m)
    local nr,nx,nz,hr=s.o.nr,m.nx,m.nz,m.hr
    smooth(s,m)
    local id,iron=new(s),covered(s)
    -- Plates cover the lower half of the neck and the shoulders.
    for i=1,iron and 5 or #locks do
      local q,k=locks[i],LOCK+i*2-2
      local x,z=nx*q[1]-.5,nz*q[1]+nr*.86
      s.n=id-1+i%2 bond(s,NECK,x,q[2]*.35,z,k,0,0,0,q[4],q[4]*.92,q[5],true)
      s.n=id-1+i%2 bond(s,k,0,0,0,k+1,0,0,0,q[4]*.9,.16,q[5],true)
    end
    -- The hair on the forehead.
    if not iron then s.n=id-1 bond(s,SKULL,-hr*.05,0,hr*.8,LOCK+17,0,0,0,.95,.2,silver,true) end
    for i=1,iron and 3 or #brush do
      local q,k=brush[i],LOCK+15+i*3
      s.n=id+1+i%2 bond(s,RUMP,m.tx+.3,q[1]*.4,m.tz,k,0,0,0,q[3]*.9,q[3],q[4],true)
      s.n=id+1+i%2 bond(s,k,0,0,0,k+1,0,0,0,q[3],q[3]*.82,q[4],true)
      s.n=id+1+i%2 bond(s,k+1,0,0,0,k+2,0,0,0,q[3]*.8,.16,q[4],true)
    end
    s.n=id+5
    -- The horn has two strands that turn around each other. horned tells an armour that the forehead has no place for a spike.
    m.horned=true
    local l,r=hr*3.5,hr*.2
    for j=0,1 do
      local x1,y1,z1,r1
      local steps=iron and 3 or 4
      for i=0,steps do
        local u=i/steps
        local a,v=TAU*1.15*u+j*pi,r*(1-u)*.62
        local x,y,z=hr*.72+u*l*.66-cos(a)*v*.75,sin(a)*v,hr*.6+u*l*.75+cos(a)*v*.66
        local w=r*(1.02-.88*u)
        if i>0 then s.node=SKULL s.n=id+5+j limb(s,x1,y1,z1,x,y,z,r1,w,j==0 and 0xf6ead0 or 0xd8a848,true) end
        x1,y1,z1,r1=x,y,z,w
      end
    end
    s.n=id+9
    -- Long hair covers the hoofs, and a soft light lies around them.
    for l=0,3 do
      if not iron then tuft(s,id+9,PAW+l,-.5,0,.9,-1.2,0,-2.1,1.15,0xe6e6e8) end
      puff(s,MIST+l,4,8,0xbcd2ff)
    end
  end
  -- The light lies on the ground below the hoof of the leg l, and it is small below a raised one. size is its radius for a hoof on the ground.
  local function halo(l,foot,size)
    local a,g=N+(PAW+l)*12,N+(MIST+l)*12
    local high=.866*(N[7]-a[7])/Rig.k+.5*(a[11]-N[11])/Rig.k
    local v=max(0,1-max(0,high-foot)*.12)*size
    -- The way down from the hoof goes along the axis z of the root.
    for j=0,2 do g[j*4],g[j*4+1],g[j*4+2],g[j*4+3]=N[j*4]*v,N[j*4+1]*v,N[j*4+2]*v,a[j*4+3]-N[j*4+2]*high end
    Z[MIST+l]=v>.4 and 1 or 0
  end
  local function flowing(s,p,q)
    local m=s.m
    local fall,pace,run=p.fall,p.pace*(1-p.fall),min(2,p.run)
    local flow=pace*min(1,.22+.42*run)
    local b,c=q.pitch+q.neck,q.pitch
    local nr,nx,nz=s.o.nr,m.nx,m.nz
    local t,beat=TAU*p.time,TAU*p.step
    for i,v in ipairs(locks) do
      local k,d=LOCK+i*2-2,v[2]
      local x,y,z=nx*v[1]-.5,d*.35,nz*v[1]+nr*.86
      -- The hair falls to both sides of the neck. In a run it flows back in a long wave.
      local w1,w2=sin(t+i*.7)*.35+flow*.7*sin(beat*2-i*.8),sin(t+i*.7-1.1)*.6+flow*1.1*sin(beat*2-i*.8-1.4)
      local l=v[3]
      -- The low locks lie on the shoulders, which are wider than the neck.
      local side=(1-flow*.62)*(1-.5*fall)*(1.3-.3*v[1])
      drift(k,NECK,b,x,y,z,-l*(.16+.36*flow),d*(nr*.95)*side+w1*.3,-l*(.26-.36*flow)*(1-fall)+w1*flow)
      drift(k+1,NECK,b,x,y,z,-l*(.3+.72*flow),d*(nr*1.3)*side+w2*.5,-l*(.94-1.02*flow)*(1-fall)+w2*flow)
      if fall==0 then above(k,v[4]) above(k+1,.3) end
    end
    drift(LOCK+17,SKULL,q.face,-m.hr*.05,0,m.hr*.8,m.hr*(.75-1.6*flow),m.hr*.3+.3*sin(t),m.hr*(-.35+.5*flow))
    for i,v in ipairs(brush) do
      local k=LOCK+15+i*3
      local x,y,z=m.tx+.3,v[1]*.4,m.tz
      local l=v[2]*(1-.2*fall)
      local w=sin(t+i)*.5+flow*sin(beat*2-i*.5)
      local wag=q.wag*2+.6*sin(t*.5+i*.3)
      local up=min(1.2,flow+max(0,q.tail)*.6+fall*.8)
      drift(k,RUMP,c,x,y,z,-l*(.2+.14*up),v[1]*.5+wag*.2,l*(.06+.1*up)*(1-fall)+w*.2)
      drift(k+1,RUMP,c,x,y,z,-l*(.34+.34*up),v[1]*.9+wag*.7,-l*(.3-.34*up)*(1-fall)+w*.6)
      drift(k+2,RUMP,c,x,y,z,-l*(.42+.58*up),v[1]*1.1+wag*1.2,-l*(.82-.84*up)*(1-fall)+sin(t+i-1.2)*.5+flow*1.3*sin(beat*2-i*.5-1.5))
      if fall==0 then above(k,v[3]) above(k+1,v[3]) above(k+2,.3) end
    end
    for l=0,3 do halo(l,m.foot,(4.6+.5*sin(t*2+l*1.6))*(1-fall)) end
  end

  -- The great stag ------------------------------------------------------------------
  local function stag(s,m)
    local o,hr,R=s.o,m.hr,m.R
    m.horns=.62
    -- Wide antlers with nine points on each side.
    local dark,tip=o.hornc,0xf6ecd2
    for d=-1,1,2 do
      s.node=SKULL
      local id=new(s)
      local function beam(x1,y1,z1,x2,y2,z2,r1,r2,c) s.n=id-1 limb(s,x1,d*y1,z1,x2,d*y2,z2,r1,r2,c or dark) end
      -- The beam goes out and forward, so it stays away from a rider.
      local z=hr*.7
      beam(.1,.9,z,-.9,3.8,z+2.8,.95,.84) beam(-.9,3.8,z+2.8,-.7,7.2,z+5.6,.84,.74)
      beam(-.7,7.2,z+5.6,1,9.7,z+9,.74,.56) beam(1,9.7,z+9,3.9,10.5,z+12,.56,.16,tip)
      beam(.1,1.8,z+1,4.4,3.1,z+2.8,.62,.16,tip) beam(-.8,4,z+3,3.6,5.6,z+5.2,.62,.16,tip)
      beam(-.7,7,z+5.5,3.2,7.6,z+8.2,.6,.16,tip) beam(-.8,6.4,z+5,-2.9,7.8,z+8.8,.58,.16,tip)
      beam(.7,9.2,z+8.3,-.7,11.6,z+11.8,.52,.14,tip)
      s.n=id
    end
    -- A dark mane hangs from the neck and the chest.
    mane(s,m,{{.78,1.9,3.9,7,1.35,.2},{.4,2.4,4,7,1.6,.65},{.05,2.9,3.5,7,1.85,.2}},
      function(g) local v=abs((g+pi)%TAU-pi) return v<.7 and o.mane or v<2 and (floor(v*2.4)%2==0 and o.ruff1 or o.mane) or o.ruff3 end,.42,false,.7,.6)
  end

  -- The rows ------------------------------------------------------------------------
  local function with(o,q) local t={} for k,v in pairs(o) do t[k]=v end for k,v in pairs(q) do t[k]=v end return t end
  local dire={kind='wolf',c=0x5a5c6a,belly=0x82828c,len=10.2,girth=4,leg=8.6,lr=1.35,head=3.6,snout=2,neck=4,neckz=3.2,nr=2.5,crest=0x1e1c28,back=0x302f3e,bridge=0x3c3a4a,muzzle=0x787682,cheek=0x6c6a76,sock=0x3e3c4a,bib=0x8a8892,fur=1.05,eye=0xffc42a,front=1.18,hind=.9,k=1.12,more=dress(direWolf)}
  local boar={kind='boar',c=0x5c4034,back2=0x523830,belly=0x70503e,len=9.6,girth=5.2,leg=6.4,lr=1.55,legs=0x3e2c28,head=3.8,snout=1.85,muzzle=0x80604e,disc=0xb88a78,neck=2.6,neckz=-.5,hump=2,crest=0x241a22,ridge=3.8,fur=.6,eye=0xff7a2a,k=1.24,more=dress(warBoar)}
  local mare={kind='horse',bare=true,c=0x2a2230,belly=0x201a28,len=10.6,girth=4.1,leg=11.8,lr=1.25,sock=0x181420,hoofs=0x4a2a28,head=3,snout=2.1,neck=4.4,neckz=7.8,nr=2.2,crest=0xff5a2a,nose=0x181420,eye=0xff3418,flame=true,light={255,112,36,52,fire=true},k=1.22,idle={{'scratch',1.6},{'look',2.6},{'shake',1.1},{'sniff',2.6}},more=dress(nightmare),moves=burning}
  local white={kind='bear',c=0xdedcd4,shade=0xc6c4bc,belly=0xb8b6b2,len=10.4,girth=5.6,leg=7.2,lr=2.2,legs=0xd4d3ca,sock=0xe4e2d8,head=3.7,snout=1.72,snoot={.62,.5},muzzle=0xe0dace,neck=5.4,neckz=2.2,nr=3.1,hump=.9,rump=.5,ear=.8,inner=0x6e6a72,claws=0x3a3440,cheek=0xdad9d0,k=1.2,more=dress(bear)}
  local great={kind='wolf',c=0xa8aab2,belly=0xe2e2de,back=0x686c80,len=9.8,girth=4,leg=8.8,lr=1.36,head=3.5,snout=1.95,neck=4,neckz=3.8,nr=2.5,crest=0x5c6074,bridge=0x747889,muzzle=0xe6e5e0,cheek=0xe0e0dc,sock=0xe6e6e2,bib=0xe8e7e2,fur=1,eye=0x8ae0ff,front=1.2,hind=.94,k=1.45,more=dress(greatWolf),moves=breathing}
  local hart={kind='deer',c=0x74503a,belly=0xa88a6a,len=9.2,girth=4,leg=11.4,lr=1.2,head=2.9,snout=1.9,neck=3.4,neckz=7.2,nr=2.3,hornc=0xb09468,muzzle=0x9c7a5c,patch=0xd0b890,back=0x4e3426,mane=0x3a2820,ruff1=0x3e2a20,ruff3=0x4e382a,sock=0x4a3426,k=1.2,more=dress(stag)}
  local uni={kind='horse',bare=true,c=0xe4e4e6,belly=0xc8c8ca,len=10.4,girth=3.9,leg=13.4,lr=1.08,sock=0xe6e6e8,hoofs=0xd8b060,head=2.8,snout=2.1,neck=4.2,neckz=8,nr=2.05,crest=silver,nose=0xa89ca8,eye=0x4a64d8,shine=true,light={196,208,255,44},k=1.29,more=dress(unicorn),moves=flowing}
  -- These rows of cast.lua get their bodies here.
  C.dire_wolf.o,C.war_boar.o,C.nightmare.o,C.white_bear.o=dire,boar,mare,white
  add('great_wolf','beast',great,84,70) add('great_stag','beast',hart,84,84) add('unicorn','beast',uni,84,84)
  -- Riders who are foes -----------------------------------------------------------------
  local HEAD,CHEST=4,3
  -- An orc on a war boar with iron plates. He wears a collar of fur. A pot of iron with a tail of red hair covers his head, or he shows a knot of black hair.
  local function orc(s,m)
    local o,hr=s.o,3.35*s.o.head
    local id=new(s)
    for i=0,6 do
      local g=(i-3)*.72+pi
      tuft(s,id,CHEST,cos(g)*3.2-.4,sin(g)*4.6,1.9,cos(g)*2.6,sin(g)*2.9,-2.6,1.9,i%2==0 and 0xb4a894 or 0x8e8272)
    end
    s.n=id s.node=HEAD
    if o.pot then
      egg(s,-.3,0,hr*.46,hr*1.05,hr*1.04,hr*.78,o.pot) egg(s,-.2,0,hr*.34,hr*1.16,hr*1.14,hr*.15,0x8e909c)
      limb(s,hr*1.02,0,hr*.42,hr*1.1,0,-hr*.22,.62,.5,0x8e909c)
      limb(s,-.4,0,hr*1.1,-.8,0,hr*1.75,.85,.5,0x8e909c)
      limb(s,-.8,0,hr*1.7,-3.4,0,hr*1.6,.8,1.25,0xa82c22) limb(s,-3.4,0,hr*1.6,-5.6,0,hr*.55,1.25,.3,0xa82c22)
    else
      limb(s,-.8,0,hr*.9,-1.5,0,hr*1.5,1.15,1,0xe4d6b0)
      limb(s,-1.5,0,hr*1.45,-3.4,0,hr*1.75,1.05,1.4,0x1e1822) limb(s,-3.4,0,hr*1.75,-6,0,hr*.5,1.4,.3,0x1e1822)
    end
  end
  local tack={saddle=0x3a2a24,cloth=0x7a2a22,trim=0x3a2a28}
  local steed=with(boar,with(tack,{iron=0x7a7e8c,iron2=0x4a4c58}))
  local rider=with(C.orc.o,{head=1.14,shirt=0x6a4c38,legs=0x34323e,boots=0x221d28,pauldron=0x6a6e7c,bracer=0x5c6070,belt=0x8a2a22,pot=0x5c606c,weapon='spear',shape='spear',metal=0xa8acb8,more=orc,mount=steed})
  add('orc_rider','human',rider,76,84)
  add('orc_rider_cleaver','human',with(rider,{weapon='axe',shape='cleaver',pot=false,shirt=0x574438,pauldron=0x7a4a3a,bracer=0x6a4430}),76,84)
  C.orc_rider.others={'orc_rider_cleaver'}

  -- The pale knight. Two horns stand on his closed helm, a pale light burns behind its slit, and his cape is torn.
  -- The cape has three rows: the shoulders, the hip and the hem. Points of cloth hang from the hem. A tail of hair flies behind the helm.
  local CAPE,HAIR=64,80
  local function pale(s,m)
    local o,hr=s.o,2.78
    local w=m.w
    local c,d=o.cape,o.cape2
    local function at(j,i) if j==0 then return {-2.2-.45*(4-i*i),i*1.9*w,1.2-.3*i*i,CHEST} end return {0,0,0,CAPE+(j-1)*5+i+2} end
    for i=-2,1 do
      local v=i%2==0 and c or d
      for j=0,1 do Rig.quad(s,at(j,i),at(j,i+1),at(j+1,i+1),at(j+1,i),v) end
      Rig.tri(s,at(2,i),at(2,i+1),{0,0,0,CAPE+10+i+2},v)
    end
    -- The helm covers the face. Its front goes forward to an edge.
    s.node=HEAD
    local white,edge=o.pale,o.edge
    egg(s,0,0,.6,hr*1.46,hr*1.24,hr*1.36,white)
    egg(s,1.2,0,-.9,hr*1.1,hr*1,hr*.98,white)
    egg(s,-.2,0,-hr*1.02,hr*1.2,hr*1.16,.7,edge)
    limb(s,hr*1.24,-hr*.78,.4,hr*1.24,hr*.78,.4,.74,.74,0x10201a) limb(s,hr*1.46,0,0,hr*1.4,0,-hr*.86,.34,.3,0x10201a)
    for i=-1,1,2 do dot(s,hr*1.4,i*hr*.42,.4,0x8affc4,2.6,2,1) end
    for i=-1,1,2 do
      limb(s,-.4,i*2.7,2.4,-1.2,i*6,4.4,1.35,1.1,0xe8e4d0) limb(s,-1.2,i*6,4.4,-.4,i*7.7,8,1.1,.72,0xe8e4d0) limb(s,-.4,i*7.7,8,1.4,i*6.9,11.4,.72,.14,0x9ab8a4)
    end
    local id=new(s)
    s.n=id-1 bond(s,HEAD,-.6,0,hr*1.3,HAIR,0,0,0,.8,1.2,0x2f8a5c) s.n=id-1 bond(s,HAIR,0,0,0,HAIR+1,0,0,0,1.2,1,0x2f8a5c) s.n=id-1 bond(s,HAIR+1,0,0,0,HAIR+2,0,0,0,1,.2,0x24704a)
    s.n=id
  end
  -- Move the cape and the hair. The place of a node in the axes of the root comes first.
  local function place(k)
    local a,v=N+k*12,1/(Rig.k*Rig.k)
    local x,y,z=(a[3]-N[3])*v,(a[7]-N[7])*v,(a[11]-N[11])*v
    return N[0]*x+N[4]*y+N[8]*z,N[1]*x+N[5]*y+N[9]*z,N[2]*x+N[6]*y+N[10]*z
  end
  local function billow(s,p)
    local x,y,z=place(CHEST)
    local flow=min(1,p.pace*(1-p.fall)*(p.ride and .38+.5*min(1,p.run*.6) or .3+.6*min(1,p.run))+.3*(p.hit+p.follow))
    local t,beat=TAU*p.time,TAU*p.step
    local back,drop=2.6+13*flow,19-8*flow*flow
    drop=drop*(1-.6*p.fall)
    for j=1,3 do
      local u=j==1 and .42 or j==2 and .78 or 1.12
      for i=-2,j==3 and 1 or 2 do
        local side=j==3 and i+.5 or i
        local wave=sin(2*beat-4.4*u+side*.9)*flow*1.7+sin(t-2.4*u+side*1.3)*.5
        local e=side*side*.25
        spot(CAPE+(j-1)*5+i+2,0,x-2.6+e*(.8+1.4*u)-u*back-sin(min(1,u)*pi)*(.6+1.4*flow)+wave*u,
          y+side*(1.9+1.1*u)+wave*.4*u,max(1.2,z+.8-u*(drop-2*e*u)+sin(min(1,u)*pi)*2.2*flow+wave*.5*u))
      end
    end
    x,y,z=place(HEAD)
    for i=0,2 do
      local u=(i+1)/3
      local wave=(sin(2*beat-2.6*u)*flow*1.1+sin(t-2*u)*.5)*u
      spot(HAIR+i,0,x-1.4-u*(4.5+3.5*flow),y+wave,z+4.4+2.2*sin(u*pi*.8)-u*u*(6.5-5*flow)+wave*.5)
    end
  end
  local ghostly={0xb8f6c8,0x3fd488,0x14805a}
  local dark={saddle=0x2a2026,cloth=0x1f5a42,trim=0xd0d6d0,strap=0x1c1a20,iron=0xc8d0ca,iron2=0x3f6a54,fire=ghostly,light={110,240,180,56},eye=0x7affb8}
  local knight={skin=0x6a7a70,shirt=0x3c4844,legs=0x2c3834,sleeve=0x3c4844,boots=0x26302c,greave=0xd0d6d0,chest=0xd8ddd6,pauldron=0xe0e4de,bracer=0xc4ccc4,glove=0x6a7a70,pale=0xdde2dc,edge=0x2f7a54,cape=0x256a4c,cape2=0x1a4c38,trim=0x2f8a5c,
    weapon='spear',shape='lance',metal=0xdfe8e2,streak=0x7affb8,shield=0x1f5a42,board='kite',rim=0xdde2dc,crest=0xdde2dc,wide=1.12,k=1.1,more=pale,moves=billow,mount=with(mare,dark)}
  add('pale_knight','human',knight,84,96)
  add('pale_knight_blade','human',with(knight,{weapon='sword',shape='runeblade',metal=0x9affd0}),84,96)
  C.pale_knight.others={'pale_knight_blade'}
  -- The beasts that stay when their riders fall.
  add('orc_rider_beast','beast',steed,60,60) add('pale_knight_beast','beast',with(mare,dark),64,68)

  -- The hero rides these bodies. The colours belong to the leather, the blanket and its border.
  C.mounts.wolf=with(dire,{saddle=0x4a3026,cloth=0x5a2a34,trim=0xb8a888})
  C.mounts.boar=with(boar,{saddle=0x4a3026,cloth=0x4a5a3a,trim=0xc0a468})
  C.mounts.nightmare=with(mare,{saddle=0x3a2026,cloth=0x4a1626,trim=0xd89a4a,strap=0x1c1218})
  C.mounts.bear=with(white,{saddle=0x6a3e28,cloth=0x2c5a86,trim=0xe0b858,strap=0x6e4630})
  C.mounts.great_wolf=with(great,{saddle=0x5a3a2a,cloth=0x2f4a72,trim=0xd0d2d8,strap=0x4e3428})
  C.mounts.great_stag=with(hart,{saddle=0x5a3a24,cloth=0x3c6640,trim=0xe0c070})
  C.mounts.unicorn=with(uni,{saddle=0x8a6248,cloth=0x5a4a94,trim=0xf0cc70,strap=0x7a5a48})
end
return P

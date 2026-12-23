-- The grown dragon of the hero. The plan dragon gives the body, the wings and the 20 movements.
-- This file adds what it had as a young animal: the sign on the forehead, the large eyes and the pale paws. It also greets the hero.
local sin,cos,max,min,floor,sqrt,atan2=math.sin,math.cos,math.max,math.min,math.floor,math.sqrt,math.atan2
return function(M,kit,Y)
  local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
  local dot,N,Z=Rig.dot,Rig.N,Rig.Z
  local joint,spot=Rig.joint,Rig.spot
  local track,read,bump=Y.track,Y.read,Y.bump
  local D=M.dragon
  local BODY,CHEST,LINK,TAIL,SKULL,JAW,EYES,TOES=D.nodes.body,3,D.nodes.neck,D.nodes.tail,D.nodes.skull,D.nodes.jaw,D.nodes.eyes,D.nodes.toes
  local LIDS,REIN=EYES+1,94

  -- The size of each sign on the narrow forehead.
  local large={flame=1.05,star=.8,bolt=.95,clover=.68}
  -- Give a shape of the plan another colour, ask for its colour, and take shapes away.
  local function paint(q,c) q.r,q.g,q.b=floor(c/65536),floor(c/256)%256,c%256 end
  local function has(q,c) return q.r*65536+q.g*256+q.b==c end
  local function cut(list,test) for i=#list,1,-1 do if test(list[i]) then table.remove(list,i) end end end
  local function build(s,o)
    D.build(s,o)
    local h,ink=s.m.head,0x1a1026
    -- The shapes of the plan change where they can, because a new shape on top of an old one costs time.
    -- The feet become pale paws. The numbers of an egg are its place, its three sizes and its node.
    for _,q in ipairs(s.eggs) do
      if q[7]>=TOES and q[7]<TOES+4 then q[1],q[3],q[4],q[5],q[6]=.8,-.05,1.95,1.7,1.05 paint(q,o.sock or o.belly) end
    end
    -- The brows take the colour of the skin, so the sign and the eyes stand alone. The numbers of a limb are two places with a radius and two nodes.
    for _,q in ipairs(s.limbs) do
      if q[9]==SKULL and has(q,o.back) then q[3],q[4],q[7],q[8]=1.85*h,.95*h,1.42*h,.6*h paint(q,o.c) end
    end
    -- The middle claw of a foot shows one pixel, so it goes away.
    cut(s.limbs,function(q) return q[9]>=TOES and q[9]<TOES+4 and q[2]==0 and has(q,o.bone) end)
    if o.saddle then
      -- The hero needs no reins for a dragon that he raised. His legs cover three spikes, the seat and the front of the saddle.
      cut(s.limbs,function(q) return q[9]==REIN or has(q,o.back) and (q[9]==LINK or q[9]==LINK+1 or q[9]==BODY and q[1]>3) or q[9]==BODY and has(q,o.trim) end)
      cut(s.eggs,function(q) return q[7]==BODY and q[1]>4 end)
      -- Two long plates cover the belly in place of three.
      cut(s.eggs,function(q) return q[7]==CHEST and q[1]==0 and q[3]<-1 end)
      for _,q in ipairs(s.eggs) do if has(q,o.belly) and (q[7]==CHEST or q[7]==BODY) then q[4]=4 end end
    end
    -- Large eyes with a light take the place of the small ones.
    cut(s.dots,function(q) return q[7]==EYES end)
    for d=-1,1,2 do
      s.node=EYES
      dot(s,2.9*h,d*1.75*h-.25,1*h,o.eye,2.6,3,3) dot(s,3.1*h,d*1.85*h-.1,.9*h,ink,2.9,2,2) dot(s,3.1*h,d*1.85*h-.1,.9*h,0xffffff,3.2,1,1)
      s.node=LIDS dot(s,2.9*h,d*1.75*h-.25,.6*h,ink,2.6,3,1)
    end
    s.node=SKULL Y.signs[o.mark](s,2.5*h,2.4*h,large[o.mark]*h,o.sign)
    s.node=TAIL+9 Y.leaf(s,1.15,o.wing)
  end

  -- The places of the links in root coordinates, and the way back into the nodes.
  local px,py,pz={},{},{}
  local function place(n)
    local m=N+n*12
    local a,b,c=m[3]-N[3],m[7]-N[7],m[11]-N[11]
    local k=1/(N[0]*N[0]+N[4]*N[4]+N[8]*N[8])
    return (N[0]*a+N[4]*b+N[8]*c)*k,(N[1]*a+N[5]*b+N[9]*c)*k,(N[2]*a+N[6]*b+N[10]*c)*k
  end
  -- It hears the hero, bends its neck down to him, rubs its head on his hand with closed eyes, and looks at him.
  local down=track{0,0,.08,-.12,.3,1,.76,1,.94,-.06,1,0}
  local reach=track{0,0,.1,.2,.3,1,.74,1,.92,.1,1,0}
  -- The rise of each link of the neck in a greeting.
  local BOW={.95,1.15,.8,.1,-.45,-.5}
  -- A rider sits behind the neck. So the neck goes round to one side, and the head comes back to his leg.
  local BACK,ROUND={.69,.85,1.06,.76,.22,-.25},{.05,.27,1.19,2.1,2.43,2.57}

  local function move(s,p)
    local act,k=p.act,p.k or 0
    if act~='greet' or k<=0 then return D.move(s,p) end
    local m,u=s.m,p.u or 0
    local stay=u>=1
    if stay then u=.4+.3*(.5-.5*cos(TAU*p.time/4)) end
    local w,e=read(down,u)*k,read(reach,u)*k
    -- The front legs bend a little, as in a kneel. Below a rider the body stands, and the greeting goes to the side of the camera.
    local ride=p.ride
    local side=ride and (N[9]<-1e-3 and -1 or 1) or 0
    p.act,p.k=not ride and 'kneel' or nil,ride and 0 or max(0,w)*.34
    D.move(s,p)
    p.act,p.k=act,k
    local rub=bump(.34,.42,.62,.72,u)*k
    local a=(stay and p.time*2 or u*5)*TAU
    -- The neck.
    for i=1,7 do px[i],py[i],pz[i]=place(LINK+i-1) end
    local x,y,z=px[1],py[1],pz[1]
    local yaw
    for i=1,6 do
      local dx,dy,dz=px[i+1]-px[i],py[i+1]-py[i],pz[i+1]-pz[i]
      local flat=sqrt(dx*dx+dy*dy)
      local l=sqrt(flat*flat+dz*dz)
      local rise=atan2(dz,flat)
      yaw=atan2(dy,dx)
      rise=rise+((ride and BACK or BOW)[i]-rise)*max(0,w)-.5*min(0,w)*(i<5 and 1 or 0)
      yaw=yaw+.1*rub*sin(a)*i/6+side*ROUND[i]*max(0,w)
      local up=max(sin(rise)*l,m.least[i]-z)
      local c=sqrt(max(0,l*l-up*up))
      joint(LINK+i-1,ROOT,x,y,z,yaw,-atan2(up,c),0)
      x,y,z=x+c*cos(yaw),y+c*sin(yaw),z+up
    end
    local nod=.14+.04*e-.36*bump(.68,.78,.9,1,u)*k
    joint(LINK+6,ROOT,x,y,z,yaw,-.2,0)
    -- The cheek of a mount lies at the leg of its rider. Then it looks up at him.
    if ride then nod=nod+(.4-.55*bump(.68,.78,.9,1,u))*max(0,w) end
    joint(SKULL,ROOT,x,y,z,yaw+.16*rub*sin(a+.8),nod+.12*rub*sin(a*2),.38*rub*sin(a))
    joint(JAW,SKULL,0,0,-.5,0,.03,0)
    spot(EYES,SKULL,0,0,0) spot(LIDS,SKULL,0,0,0)
    local shut=rub>.4 or bump(.84,.86,.88,.9,u)>.5
    Z[EYES],Z[LIDS]=shut and 0 or 1,shut and 1 or 0
    -- The end of the tail wags like that of the hatchling.
    for i=1,10 do px[i],py[i],pz[i]=place(TAIL+i-1) end
    x,y,z=px[1],py[1],pz[1]
    for i=1,9 do
      local dx,dy,dz=px[i]-px[i+1],py[i]-py[i+1],pz[i+1]-pz[i]
      local flat=sqrt(dx*dx+dy*dy)
      yaw=atan2(dy,dx)+.75*e*(i/9)^1.5*sin(a*1.5-i*.35)
      joint(TAIL+i-1,ROOT,x,y,z,yaw,atan2(dz,flat),0)
      x,y,z=x-flat*cos(yaw),y-flat*sin(yaw),z+dz
      if i==9 then joint(TAIL+9,ROOT,x,y,z,yaw,-.06,0) end
    end
  end
  if jit then jit.off(move) end

  local acts={}
  for i,name in ipairs(D.acts) do acts[i]=name end
  acts[#acts+1]='greet'
  M.dragon_mount={build=build,move=move,nodes=D.nodes,acts=acts,idle={{'look',2.6},{'greet',3.4},{'stretch',2.4},{'snort',1.4}}}
end

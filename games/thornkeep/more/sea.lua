-- Monsters that rise from the water: the arms of the kraken and large heads at the water line.
-- Such a body is wet, so its picture ends at the water. Each arm is a creature of its own.
local P={}
local sin,cos,pi,max,min,abs,floor,sqrt,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt,math.atan2
local TAU=2*pi

-- The measures of the bodies in pixels of the ground. power is the strength of a splash, and reach is the end of a heavy blow.
-- side is the normal way to the side of a ship, and board is the part of a movement from which the body reaches over its rail.
-- The water horse lives in lakes and has neither. voice is the family of its cries. ring is the radius of the foam in tiles.
-- glow is the light of the eyes, eye is its way to the front, and high is its height.
-- marks holds the ground that each blow covers: a line with its length and half its width, a cone with its length and half its angle,
-- or a circle with its radius, its way to the front and its way to the side of the hand.
P.bodies={
  arm={power=.7,reach=94,side=14,board=.1,ring=.7,voice='coil',marks={heavy={'line',108,9},sweep={'cone',92,1.35}}},
  black={power=1.3,reach=76,side=44,board=.4,ring=2.3,voice='blackhead',glow={255,214,124,44},eye=32,high=36,marks={heavy={'circle',22,80,9},sweep={'cone',92,1.05}}},
  kraken={power=2,reach=84,side=52,board=.4,ring=2.6,voice='kraken',glow={248,222,120,62},eye=36,high=20,marks={heavy={'circle',64,58,0},sweep={'cone',112,1.25},bite={'circle',24,58,0}}},
  horse={power=.6,reach=46,ring=.95,voice='nokk',glow={216,240,180,36},eye=14,high=18,marks={heavy={'circle',18,46,0},sweep={'cone',58,1.3},bite={'circle',14,38,0}}},
}
-- One number tells a figure what it needs from the rules, and it is e.extra. All lengths are in units of the model:
-- a way to the front, the height of a deck above the water, the hand of the black head, the way to the side of a ship, the turn of this side,
-- and the hold on the ship. The turn is the angle between the front of the body and the way straight through the side.
-- It has steps of .05 and goes to .75. The hold goes from 0 to 1. With it, the hands of a body at rest lie on the hull and not in the water.
-- 0 is no way, no deck, the right hand, no ship, no turn and no hold.
local function whole(v,most) return max(0,min(most,floor((v or 0)+.5))) end
function P.pack(way,deck,left,side,turn,hug)
  return whole(way,127)+128*whole(deck,127)+(left and 16384 or 0)+32768*whole(side,63)+2097152*whole((turn or 0)*20+(turn and 16 or 0),31)+67108864*whole((hug or 0)*31,31)
end
function P.given(n)
  n=n or 0
  local turn=floor(n/2097152)%32
  return n%128,floor(n/128)%128,floor(n/16384)%2>0,floor(n/32768)%64,turn>0 and (turn-16)*.05 or 0,floor(n/67108864)/31
end
local given=P.given
local RAIL=9                           -- The rail of a ship is this much higher than its deck.
-- The least and the greatest way of an arm to a mast or to a person.
P.near,P.far=16,64
-- The place of a person in the grip of an arm: the way to the front and the height above the water.
function P.held(n)
  local d=given(n)
  d=d==0 and 34 or max(P.near,min(P.far,d))
  return d,sqrt(5200-(d-2)^2)-16
end
function P.models(M,kit)
  local Rig,ROOT=kit.Rig,kit.ROOT
  local limb,egg,tri,dot,bond,wave,pool=Rig.limb,Rig.egg,Rig.tri,Rig.dot,Rig.bond,Rig.wave,Rig.pool
  local joint,spot,stretch,wall,Z,N=Rig.joint,Rig.spot,Rig.stretch,Rig.wall,Rig.Z,Rig.N
  local white,deep,water=0xeef6f8,0x0c2030,0xd4ecf4

  -- Give a look the measures of its body.
  local function wade(s,name)
    local m=s.m
    m.size,m.wet=s.o.k or 1,true
    for k,v in pairs(P.bodies[name]) do m[k]=v end
  end
  local function clamp(u) return max(0,min(1,u)) end
  -- A soft step from 0 to 1 while u runs from a to b.
  local function ease(u,a,b) u=max(0,min(1,(u-a)/(b-a))) return u*u*(3-2*u) end
  local function mix(a,b,u) return a+(b-a)*u end
  -- Place a node with its x axis along d and its z axis close to o. The inner side of an arm is its negative z axis.
  local function link(n,parent,x,y,z,dx,dy,dz,ox,oy,oz)
    local l=1/max(1e-6,sqrt(dx*dx+dy*dy+dz*dz))
    dx,dy,dz=dx*l,dy*l,dz*l
    l=ox*dx+oy*dy+oz*dz
    ox,oy,oz=ox-l*dx,oy-l*dy,oz-l*dz
    l=1/max(1e-6,sqrt(ox*ox+oy*oy+oz*oz))
    ox,oy,oz=ox*l,oy*l,oz*l
    local ux,uy,uz=oy*dz-oz*dy,oz*dx-ox*dz,ox*dy-oy*dx
    local m,q=N+n*12,N+parent*12
    local a,b,c=q[0],q[1],q[2]
    m[0],m[1],m[2],m[3]=a*dx+b*dy+c*dz,a*ux+b*uy+c*uz,a*ox+b*oy+c*oz,a*x+b*y+c*z+q[3]
    a,b,c=q[4],q[5],q[6]
    m[4],m[5],m[6],m[7]=a*dx+b*dy+c*dz,a*ux+b*uy+c*uz,a*ox+b*oy+c*oz,a*x+b*y+c*z+q[7]
    a,b,c=q[8],q[9],q[10]
    m[8],m[9],m[10],m[11]=a*dx+b*dy+c*dz,a*ux+b*uy+c*uz,a*ox+b*oy+c*oz,a*x+b*y+c*z+q[11]
  end
  -- The place of a body in a rise and in a sink. 0 is below the water and 1 is the normal place.
  -- The weight of the movement does not count here. With it, a body below the water would show between two movements.
  local function rise(p)
    local act,u=p.act,p.u
    if act=='burst' then return ease(u,.04,.3)+.12*sin(pi*clamp((u-.16)/.5))
    elseif act=='sink' then return 1+.05*sin(pi*clamp(u/.3))-1.05*ease(u,.2,.88)
    elseif act=='under' then return 0 end
    return 1
  end

  -- An arm of the kraken ------------------------------------------------------------
  -- Seven long links carry a curl of five short ones. The first link starts below the water.
  -- The angles lean and turn place the links: lean is 0 for an upright link and grows to the front, and turn is its way around the arm.
  local FOAM,DROP,LINK,MAST=1,5,10,30
  local LONG={[0]=15,14,13,12,11,10,9,6.6,5.8,5,4.4,3.8}
  local SLIM={[0]=8.4,7.8,7.1,6.3,5.5,4.7,4,3.4,2.9,2.4,2,1.6,1}
  local CLUB={[0]=8.2,7.4,6.5,5.6,4.7,3.9,3.3,3.1,4,4.9,4.6,3.2,.8}
  -- The movements run in the interpreter, and there a table is much faster than an array of ffi.
  local function row(n) local t={} for i=0,n do t[i]=0 end return t end
  local lean,side,turn=row(11),row(11),row(11)
  local X,Y,H=row(12),row(12),row(12)
  local OX,OY,OH=row(12),row(12),row(12)   -- The back of each link.
  -- The angles of the links in a blow: bent back, flat on the water, over a rail and flat on a deck, a light slap, and a sweep.
  local BACK={[0]=-.12,-.2,-.36,-.56,-.78,-1,-1.2,-1.62,-2.05,-2.5,-2.95,-3.4}
  local FLAT={[0]=.62,1.25,1.72,1.66,1.6,1.58,1.57,1.57,1.52,1.42,1.25,1.0}
  local DECK={[0]=0,.2,.7,1.35,1.76,1.76,1.66,1.6,1.5,1.4,1.25,1.05}
  local LIFT={[0]=-.05,-.12,-.24,-.4,-.56,-.7,-.8,-1.1,-1.5,-1.95,-2.4,-2.9}
  local SLAP={[0]=.25,.55,.85,1.15,1.4,1.58,1.74,1.95,2.15,2.3,2.4,2.4}
  local WHIP={[0]=.05,.35,.8,1.25,1.5,1.6,1.62,1.55,1.4,1.2,1,.8}
  local OVER={[0]=0,.1,.35,.95,1.45,1.7,1.8,1.8,1.7,1.5,1.3,1.1}   -- A sweep over a rail.
  -- held is the time in seconds to take a pose that stays and to leave it.
  M.arm={acts={'burst','sink','under','lurk','roar','heavy','sweep','flinch','grab','lift','raise','curl','feel'},idle={{'curl',2.6},{'feel',3.4}},held=.35,build=function(s,o)
    local m=s.m
    -- The arm with a club has hooks and spikes in place of the last suckers and the dark spots.
    local club=o.hook
    local wide=club and CLUB or SLIM
    wade(s,'arm')
    m.wide=wide
    if o.lit then m.glow,m.eye,m.high={130,226,180,34},10,44 end
    s.node=FOAM wave(s,0,0,0,8,8,15,white)
    s.node=FOAM+1 wave(s,0,0,0,40,6,16,white)
    s.node=FOAM+2 pool(s,0,0,0,17,17,deep)
    for i=0,11 do
      local r,q,l=wide[i],wide[i+1],LONG[i]
      s.node=LINK+i
      -- The whole skin has one number, so no ink shows at the joints.
      s.n=0 bond(s,LINK+i,0,0,0,LINK+i+1,0,0,0,r,q,o.c)
      if i<10 then s.n=1 bond(s,LINK+i,0,0,-r*.42,LINK+i+1,0,0,-q*.42,r*.74,q*.74,o.under) end
      s.n=2+i*4
      if i<7 then
        for j=0,1 do
          local v=.25+j*.5
          local a=r+(q-r)*v
          egg(s,l*v,(1-2*j)*a*.42,-a*.96,a*.5,a*.5,a*.24,o.sucker,o.lit)
          if i<(club and 2 or 4) then dot(s,l*v,(1-2*j)*a*.42,-a*1.2,o.hole,1.5,a>6 and 3 or 2,a>6 and 3 or 2) end
        end
        if i%2==1 then
          if club then limb(s,l*.6,0,r*.7,l*.1,0,r*1.75,r*.34,.3,club) else egg(s,l*.5,(i%4-2)*r*.24,r*.6,l*.42,r*.66,r*.42,o.band) end
        end
      elseif i<11 then
        if club then
          if i<10 then for d=-1,1,2 do limb(s,l*.6,d*r*.7,-r*.5,-l*.1,d*r*1.35,-r*1.5,r*.32,.3,club) end end
        else egg(s,l*.5,0,-r*.88,r*.55,r*.55,r*.35,o.sucker) end
      end
    end
    s.node=MAST limb(s,0,0,0,0,0,44,3,2.8,o.mast or 0x6a4a30)
    for i=0,4 do s.node=DROP+i dot(s,-1,0,0,water,1,i%2==0 and 4 or 3,i%2==0 and 5 or 4) end
  end,move=function(s,p)
    local act,u,k=p.act,p.u,p.k
    local w,q,f,fall=p.wind,p.hit,p.follow,p.fall
    local b=TAU*p.time*.25
    local h=rise(p)
    local WIDE=s.m.wide
    s.tide=p.time
    local way,deck,_,ship,slant=given(p.extra)
    if ship>0 then wall(ship,deck+RAIL,slant) end
    for i=0,11 do
      local v=min(1,i/6)
      lean[i]=.02+(.1+.4*v)*sin(b-2.6*v)+.12*v*sin(2*b-4*v+1)+.4*v*v-.3*p.pace*v
      side[i],turn[i]=(.06+.22*v)*sin(b-2.2*v+2),0
      if i>6 then lean[i]=lean[6]+(i-6)*(.78+.16*sin(2*b-3)) end
    end
    local grow,up,yaw=1,0,0
    -- A blow. The base moves first and the tip follows. On the way back the tip drags over the water.
    local all=w+q+f
    local high=(all>0 or act=='feel') and deck or 0
    if all>0 then
      local back,hit=LIFT,SLAP
      local low
      if act=='heavy' then back,hit,low=BACK,FLAT,DECK elseif act=='sweep' then back,hit,low=WHIP,WHIP,OVER end
      local on=(q+f)/all
      local past=(q+2*f)/all
      for i=0,11 do
        local v=min(1,i/6)
        local a=ease(on*1.4-v*.4,0,1)
        local to=hit[i]
        if low and high>0 then to=mix(to,low[i],min(1,high/12)) end
        to=mix(back==hit and to or back[i],to,a)
        local t=w+q>0 and all or clamp(f*1.6-.6*(1-v))
        if act=='sweep' then
          -- The base turns first. Each link stays behind the one below it.
          local a=1.4*(1-max(0,min(2,past*1.35-.7*v)))*t
          if i==0 then yaw=a end
          turn[i]=a-yaw
          if i<7 then to=to-.35*w*v end
        end
        lean[i],side[i]=mix(lean[i],to,t),side[i]*(1-t)
      end
      if act=='heavy' then grow,up=1+.1*w,9*w end
    end
    if act=='raise' then
      -- The arm bends back and stays there until it falls. It keeps the pose while the blow starts.
      local a=max(k,w)
      for i=0,11 do lean[i],side[i]=mix(lean[i],BACK[i]+.05*sin(3*b-i*.5),a),side[i]*(1-a) end
      grow,up=1+.1*a,9*a
    elseif act=='burst' then
      -- The tip comes first and the arm is straight. Then the tip curls.
      local a=ease(u,.3,.72)
      for i=0,11 do lean[i],side[i]=lean[i]*a+.06*sin(u*26-i*.8)*(1-a),side[i]*a end
    elseif act=='sink' then
      -- It bends back, opens and goes down straight, so its tip leaves through the ring of foam.
      local a,e=ease(u,0,.35),1-ease(u,.38,.66)
      for i=0,11 do lean[i],side[i]=mix(lean[i],(i<7 and -.02-.05*i or -.32-(i-6)*1.05)*e+.05*(1-e)*sin(u*22-i*.8),a),side[i]*(1-a) end
    elseif act=='roar' then
      -- The arm stands high and swings from side to side. Each link follows the one below it.
      local a=k*ease(u,0,.16)
      local t=u*TAU*3.4
      for i=0,11 do
        local v=min(1,i/6)
        local e=i<7 and v or 1+(i-6)*.22
        lean[i]=mix(lean[i],-.08*v+.1*e*sin(2*t-i*.7),a)
        side[i]=mix(side[i],.62*e*sin(t-i*.42),a)
      end
      grow,up=1+.14*a,6*a
    elseif act=='flinch' then
      for i=0,11 do lean[i]=lean[i]+k*(i<7 and -.75+.28*i or .9+(i-6)*.3) end
      up=-9*k
    elseif act=='curl' then
      local e=k*sin(pi*u)
      for i=0,11 do lean[i]=lean[i]+e*(i<7 and -.02*i or -.12+(i-6)*.34) end
    elseif act=='feel' then
      -- The arm bends over and its tip touches the water or the deck twice.
      -- On a ship, it goes up first and bends over the rail.
      local e,t=k*ease(u,0,.3)*(1-ease(u,.75,1)),min(1,high/20)
      for i=0,11 do local v=min(1,i/6) lean[i],side[i]=lean[i]+e*(mix(.25+1.05*v,1.3*v*v,t)-.08*sin(TAU*u*3)*v-(i>6 and (i-6)*.5 or 0)),side[i]+e*.3*v*sin(TAU*u*1.5) end
    end
    if yaw~=0 then joint(ROOT,ROOT,0,0,0,yaw,0,0) end
    -- An arm that lurks beside a ship leans back, so its curl stays out of the hull.
    local shy=act=='lurk' and ship>0 and k or 0
    if shy>0 then for i=0,11 do lean[i]=lean[i]-.22*shy end end
    local over=ease(fall,0,.6)
    if fall>0 then
      -- A dead arm falls back on the water with its inner side up.
      for i=0,11 do
        local v=min(1,i/6)
        local a=ease(fall*2-(1-v)*.2,0,1)
        lean[i],side[i]=mix(lean[i],i<7 and -1.1-.5*v or -1.62+(i-6)*.1,a),mix(side[i],.3*sin(i*.9),a)
      end
    end
    local x,y,z=-2-18*shy,0,-13+up-(1-h)*112-(act=='lurk' and 47*k or 0)
    local lies=act=='heavy' and (q>0 and 1 or ease(f,0,.45)) or 0
    for i=0,12 do
      -- A link that lies on the water or on a deck does not go through it. At the end of the way back, it goes down slowly.
      if lies>0 and i>2 then z=mix(z,max(z,high+WIDE[i]*(high>0 and .95 or .1)),lies)
      elseif high>0 and i>3 then z=max(z,mix(z,high+WIDE[i]+2,act=='feel' and k or min(1,all))) end
      if fall>0 and i>2 then z=max(z,mix(-60,-WIDE[i]*.1,over)) end
      X[i],Y[i],H[i]=x,y,z
      local j=min(i,11)
      local a,c,t=lean[j],side[j],turn[j]
      OX[i],OY[i],OH[i]=-cos(a)*cos(t),-cos(a)*sin(t),sin(a)
      if i<12 then
        local l=LONG[i]*grow
        local r=sin(a)*cos(c)*l
        x,y,z=x+r*cos(t),y+r*sin(t)+sin(c)*l,z+cos(a)*cos(c)*l
      end
    end
    if fall>.6 then
      -- Then the thick part goes down, and the thin part stays on the surface.
      local a=ease(fall,.6,1)
      local x,y=8,0
      for i=0,12 do
        if i>4 then x,y=x-LONG[i-1]*.9,y+LONG[i-1]*.42*sin(i*1.1) end
        X[i],Y[i],H[i]=mix(X[i],i>4 and x or 6-2*i,a),mix(Y[i],y,a),mix(H[i],i>4 and -WIDE[i]*.1 or -30+4*i,a)
      end
    end
    Z[MAST]=0
    if act=='grab' then
      -- The arm reaches the mast and winds around it. A piece of the mast is in this picture, because it hides the links behind it.
      -- A far mast stands on a ship. There, more links go up beside the ship and over the rail, and fewer links wind around the mast.
      local d=way==0 and 32 or max(P.near,min(P.far,way))
      local n=d>52 and 6 or d>44 and 5 or d>36 and 4 or 3
      local far=ease(d,30,44)
      local a,z=2.35,29+2*sin(b)+max(0,deck-14)
      local r,foot=3+WIDE[n]*.96,z-5
      local ex,ey=d+r*cos(a),r*sin(a)
      for i=0,12 do
        local x,y,h,ox,oy
        if i<=n then
          local v=i/n
          -- The arm pulls at the wood, so its lower part goes slack and taut.
          x,y,h=mix(-2,ex,v*v*(1.8-.8*v)),ey*v*v+2.4*v*(1-v)*sin(b),-13+(z+13)*v*(1.35-.35*v)+9*v*(1-v)*sin(2*b+1)
          if far>0 then
            -- The way over a rail is a bow with its highest point close to the ship.
            local c,e=2*v*(1-v),v*v
            x,h=mix(x,-2*(1-v)^2-8*c+ex*e,far),mix(h,-13*(1-v)^2+(z+36)*c+z*e+3*c*sin(2*b+1),far)
          end
          ox,oy=-1,.6*v
        else
          a=a-1.2
          r=(3+WIDE[i]*.9)*(1+.03*sin(2*b))
          z=z+1.1+.27*(WIDE[i]+WIDE[i-1])
          -- The tip lets go of the wood and points out.
          if i==12 then r=r+3.5+1.5*sin(2*b) z=z+1.5+2.5*sin(2*b+1.2) end
          x,y,h=d+r*cos(a),r*sin(a),z
          ox,oy=cos(a-.6),sin(a-.6)
        end
        X[i],Y[i],H[i]=mix(X[i],x,k),mix(Y[i],y,k),mix(H[i],h,k)
        OX[i],OY[i],OH[i]=mix(OX[i],ox,k),mix(OY[i],oy,k),OH[i]*(1-k)
      end
      spot(MAST,ROOT,d,0,way>0 and foot or -4) Z[MAST]=k
      if way==0 then stretch(MAST,1,1,1.9) end
    elseif act=='lift' then
      -- The thin end closes around a person and holds him high above the water.
      local d,z=P.held(p.extra)
      local n=.5+.5*sin(3*b)
      d,z=d+1.6*sin(b),z+2.4*sin(2*b)
      local a,r=2.5,4.2+WIDE[6]*.8-.5*n
      local ex,ey=d+r*cos(a),r*sin(a)
      for i=0,12 do
        local x,y,h,ox,oy
        if i<7 then
          -- The thick part goes up first and then bends over to the front.
          local v=i/6
          local e=v*v*(3-2*v)
          x,y,h=mix(-2,ex,.35*v*v+.65*e)-7*sin(pi*v),ey*e+3*sin(pi*v)*sin(b+1),mix(-13,z,1-(1-v)^1.7)+7*sin(pi*v)*v
          ox,oy=-1,.4*v
        else
          a=a-LONG[i-1]/r*.92
          r=4.2+WIDE[i]*.8-.5*n
          z=z+1.2
          x,y,h=d+r*cos(a),r*sin(a),z
          ox,oy=cos(a-.5),sin(a-.5)
        end
        X[i],Y[i],H[i]=mix(X[i],x,k),mix(Y[i],y,k),mix(H[i],h,k)
        OX[i],OY[i],OH[i]=mix(OX[i],ox,k),mix(OY[i],oy,k),OH[i]*(1-k)
      end
    end
    for i=0,12 do
      local j=min(i,11)
      link(LINK+i,ROOT,X[i],Y[i],H[i],X[j+1]-X[j],Y[j+1]-Y[j],H[j+1]-H[j],OX[i],OY[i],OH[i])
    end
    -- The ring lies where the arm goes through the water.
    local i=0
    while i<11 and H[i+1]<0 do i=i+1 end
    local a=clamp(-H[i]/max(.01,H[i+1]-H[i]))
    local r=mix(WIDE[i],WIDE[i+1],a)/8
    local gone=1-ease(H[12],-2,4)
    local wild=act=='burst' and 1.5*sin(pi*clamp(u/.55)) or act=='sink' and .8*sin(pi*u) or act=='roar' and .6*k or act=='flinch' and .7*k or .9*sin(pi*fall)
    spot(FOAM,ROOT,mix(X[i],X[i+1],a)*(1-gone)-2*p.pace,mix(Y[i],Y[i+1],a)*(1-gone),0)
    spot(FOAM+2,FOAM,0,0,0)
    r=mix(r,.8+.8*wild,gone)
    stretch(FOAM,r*(1+.3*p.pace),r,1)
    stretch(FOAM+2,mix(r,1,gone),mix(r,1,gone),1)
    Z[FOAM],Z[FOAM+2]=mix(1+wild+.5*q+.4*p.pace,.34+1.1*wild,gone),mix(1,.6,gone)
    -- A long wave runs away from the line of the blow.
    local hit=act=='heavy' and high==0 and max(q,f) or 0
    if fall>.5 then
      -- The water plays around the part that floats.
      local a,b=X[12]-X[5],Y[12]-Y[5]
      local l=sqrt(a*a+b*b)
      if l>1 then link(FOAM+1,ROOT,(X[5]+X[12])*.5,(Y[5]+Y[12])*.5,0,a,b,0,0,0,1) stretch(FOAM+1,l*.0135+.05,1.15,1) end
      Z[FOAM+1]=l>1 and .8*ease(fall,.6,.95) or 0
    elseif act=='grab' then
      spot(FOAM+1,ROOT,32,0,0) stretch(FOAM+1,.11,.72,1) Z[FOAM+1]=way>0 and 0 or .7*k
    else
      spot(FOAM+1,ROOT,50,0,0)
      stretch(FOAM+1,1.05+.12*(1-hit),q>0 and .8+f or 1.8+1.4*(1-f),1)
      Z[FOAM+1]=q>0 and 1.6*hit or 1.6*hit*hit
    end
    for i=0,4 do
      local t,x,y,z=-1,0,0,0
      if act=='burst' then
        -- First the water flies up around the arm, and then it drips from the curl.
        local a=i*2.5+.6
        t=(u-.07-.02*i)/.3
        if t<1 then x,y,z=cos(a)*(8+15*t),sin(a)*(8+15*t),(74+i*8)*t*(1-t)
        else t=(u-.42-.05*i)/.32 local j=7+i%4 x,y,z=X[j]+t*3,Y[j],H[j]-4-H[j]*t*t end
      elseif hit>0 then
        -- The blow throws up water on both sides of its line.
        local d=i%2*2-1
        t=q>0 and .2*f or .2+1.7*(1-f)
        x,y,z=18+17*i+4*t,d*(7+13*t),(86-9*i)*t*(1-t)
      end
      spot(DROP+i,ROOT,x,y,z)
      Z[DROP+i]=t>0 and t<1 and 1 or 0
    end
  end}

  -- A large head at the water line ----------------------------------------------------
  -- The option form selects the head. Each form has its own shapes and its own movements.
  local forms={}
  M.dome={acts={'burst','sink','under','lurk','roar','heavy','sweep','flinch','grab','raise','blind','look','blink','shake'},held=.5,
    build=function(s,o) wade(s,o.form) forms[o.form].build(s,o) end,
    move=function(s,p)
      local _,deck,_,ship,slant=given(p.extra)
      if ship>0 then wall(ship,deck+RAIL,slant) end
      forms[s.o.form].move(s,p)
    end}

  -- Bend an arm of two bones from a shoulder to a hand. The elbow points along p. Return the elbow and the hand.
  local function elbow(sx,sy,sz,x,y,z,a,b,px,py,pz)
    local dx,dy,dz=x-sx,y-sy,z-sz
    local d=max(.01,sqrt(dx*dx+dy*dy+dz*dz))
    dx,dy,dz=dx/d,dy/d,dz/d
    d=max(abs(a-b)+.1,min(d,(a+b)*.995))
    local u=(a*a-b*b+d*d)/(2*d)
    local t=px*dx+py*dy+pz*dz
    px,py,pz=px-t*dx,py-t*dy,pz-t*dz
    t=sqrt(max(0,a*a-u*u))/max(.01,sqrt(px*px+py*py+pz*pz))
    return sx+dx*u+px*t,sy+dy*u+py*t,sz+dz*u+pz*t,sx+dx*d,sy+dy*d,sz+dz*d
  end

  -- The black head: a smooth skull, two pale eyes and two arms with webbed hands. Pairs hold the left side first.
  local HEAD,EYE,CORE,MAW,SHEEN,CHEST=10,11,13,17,18,19
  local UPPER,FORE,HAND,FINGER,TIP,RUN=20,22,24,26,36,50
  local SPRAY=70
  -- The radius of a ball at the water. h is the height of its middle and r its radius.
  local function cut(h,r) return h>-r and h<r and sqrt(r*r-h*h) or 0 end
  -- The place of a hand: its wrist, the way of the fingers, the back of the hand, the bend of the fingers and their spread.
  local grip={[0]=row(10),row(10)}
  local function hold(i,k,x,y,z,dx,dy,dz,bx,by,bz,curl,spread)
    local g=grip[i]
    g[0],g[1],g[2],g[3],g[4],g[5]=mix(g[0],x,k),mix(g[1],y,k),mix(g[2],z,k),mix(g[3],dx,k),mix(g[4],dy,k),mix(g[5],dz,k)
    g[6],g[7],g[8],g[9],g[10]=mix(g[6],bx,k),mix(g[7],by,k),mix(g[8],bz,k),mix(g[9],curl,k),mix(g[10],spread,k)
  end
  -- A hand is beside the hull at the height z with its fingers up. All ways between the water and the rail go through this place.
  local function aside(i,k,ship,z) hold(i,k,ship-19,(1-2*i)*42,z,.15,0,1,-1,0,.2,.6,1.1) end
  -- A hand comes up beside the hull. Then it holds the rail at x.
  local function cling(i,k,ship,x,rail)
    local d=1-2*i
    if ship>0 then aside(i,ease(k,0,.5),ship,rail+2) k=ease(k,.35,1) end
    hold(i,k,x,d*31,rail+3,1,-d*.05,.12,0,0,1,1.05,1.25)
  end
  -- A hand goes back to its place in the water while f runs from 1 to 0. On a ship, it goes over the rail and down beside the hull.
  -- With hug, it goes only to the rail.
  local function back(i,f,b,ship,rail,hug)
    local d=1-2*i
    f=1-f
    if ship>0 then
      hold(i,ease(f,0,.35),ship-8,d*30,rail+16,.8,-d*.2,.1,-.2,0,1,.5,1.2)
      hold(i,ease(f,.3,.85)*hug,ship+3,d*31,rail+3,1,-d*.05,.12,0,0,1,1.05,1.25)
      aside(i,ease(f,.3,.6)*(1-hug),ship,rail)
      f=ease(f,.52,1)*(1-hug)
    end
    hold(i,f,34+1.5*sin(b*2+i*2),d*50,.4+.8*sin(b+i),1,-d*.42,-.14,0,0,1,.3,1)
  end
  forms.black={build=function(s,o)
    local c,m=o.c,s.m
    m.idle={{'look',2.8},{'blink',1.3}}
    -- A ring lies around the body, two lie around the hands, and two lie around the upper arms while they go down.
    s.node=FOAM wave(s,0,0,0,34,50,26,white)
    for i=0,1 do s.node=FOAM+1+i wave(s,0,0,0,10,10,18,white) s.node=FOAM+4+i wave(s,0,0,0,10,10,12,white) end
    s.node=FOAM+3 pool(s,0,0,0,54,68,deep)
    -- One number for the whole body, so that no ink cuts the smooth skin.
    s.node=CHEST
    s.n=0 limb(s,-4,0,-70,-4,0,-12,40,36,c)
    for d=-1,1,2 do s.n=9 egg(s,-7,d*36,-10,19,19,19,c) end
    s.node=HEAD
    s.n=0 limb(s,-3,0,-8,-1,0,16,33,27.5,c)
    s.n=0 egg(s,-1,0,38,32,28.6,28.6,c)
    s.n=1
    for i=0,1 do
      s.node=EYE+i egg(s,0,0,0,2.4,6.4,4.6,o.eye,true)
      s.node=CORE+i egg(s,1.7,0,0,1.6,3.6,2.8,0xfff8d8,true)
    end
    -- The maw shows only in a roar. It lies flat on the skin.
    s.node=MAW egg(s,0,0,0,1.6,13,14,0x1c0a16) egg(s,.7,0,-1.5,1.6,9.6,10.4,0x64162a)
    for i=0,8 do
      local up=i<5 and 1 or -1
      local v=i<5 and i-2 or i-6.5
      local y,z=v*4.1,up*sqrt(max(0,1-(v*4.1/12.6)^2))*13.4
      tri(s,{2.2,y-1.7,z},{2.2,y+1.7,z},{2.8,y*.86,z-up*6.4},0xe8e6d6,1)
    end
    -- The spot is the top of an egg that comes out of the skin a little, so its rim has no shadow.
    s.node=SHEEN s.n=0 egg(s,0,0,-12.6,20,13,13.6,o.gloss) s.n=0 egg(s,1,1.4,-5.6,8,4.6,7.4,o.shine)
    for i=0,1 do
      local d=1-2*i
      bond(s,UPPER+i,0,0,0,FORE+i,0,0,0,11,7.2,c) bond(s,FORE+i,0,0,0,HAND+i,-2,0,0,7.2,4.8,c)
      s.node=HAND+i
      egg(s,5,0,0,9,8.4,4,c)
      for j=0,4 do
        local a,b=FINGER+i*5+j,TIP+i*5+j
        bond(s,a,0,0,0,b,0,0,0,2.7,2.2,c) s.node=b limb(s,0,0,0,j==4 and 7 or 9,0,0,2.2,.7,c)
      end
      for j=0,2 do
        local a,b,e,f={0,0,0,TIP+i*5+j},{0,0,0,TIP+i*5+j+1},{0,0,0,FINGER+i*5+j},{0,0,0,FINGER+i*5+j+1}
        tri(s,a,b,e,o.web) tri(s,e,f,b,o.web)
      end
    end
    for i=0,5 do bond(s,RUN+i*2,0,0,0,RUN+i*2+1,0,0,0,.6,1.5,water) end
    for i=0,7 do s.node=SPRAY+i dot(s,-1,0,0,water,1,i%2==0 and 4 or 3,i%2==0 and 5 or 4) end
  end,move=function(s,p)
    local act,u,k=p.act,p.u,p.k
    local w,q,f,fall=p.wind,p.hit,p.follow,p.fall
    local all=w+q+f
    local b=TAU*p.time*.25
    local h=rise(p)
    s.tide=p.time
    local x,z=0,7+1.3*sin(b)
    local yaw,pitch,roll=.06*sin(b+1),.03*sin(b),.025*sin(b+2)
    -- shut closes the eyes, anger lowers the lids, jaw opens the mouth, and gaze moves the light in the eyes.
    local shut,anger,jaw,gaze=0,0,0,.6*sin(b-.6)
    local _,deck,left,ship,slant,hug=given(p.extra)
    local rail,free=deck+RAIL,1-hug
    -- Behind a ship, the hands at rest lie higher, so that their backs show above the rail.
    local lift=hug>0 and 7*hug*(1-min(1,all))*ease((N[4]*cos(slant)-N[5]*sin(slant))*2/Rig.k,.45,.65) or 0
    local pace=min(1,p.pace)
    for i=0,1 do
      local d=1-2*i
      local g=grip[i]
      g[0],g[1],g[2],g[3],g[4],g[5]=34+1.5*sin(b*2+i*2),d*50,.4+.8*sin(b+i),1,-d*.42,-.14
      g[6],g[7],g[8],g[9],g[10]=0,0,1,.3+.08*sin(b+i*2),1
      if pace>0 then
        -- It swims with its arms. Each hand flies to the front over the water and pulls below it, and the hands take turns.
        local a=TAU*(p.step+i*.5)
        local c,e=-cos(a),sin(a)
        hold(i,pace,22+44*c,d*(54+8*e),e>0 and 30*e or 18*e,.9-.3*abs(e),-d*.15,-.15-.5*c*c,.2*e,0,1,.28+.3*max(0,-c),.7)
        roll,yaw,z=roll+d*.075*e*pace,yaw-d*.05*c*pace,z+1.2*abs(e)*pace
      end
    end
    x,pitch=x+5*pace,pitch+.1*pace
    -- Beside a ship, both hands lie on its rail.
    if hug>0 then for i=0,1 do cling(i,hug,ship,ship+3-.4*lift,rail+lift) end end
    -- The right hand strikes, or the left hand when the rules ask for it.
    local i=left and 0 or 1
    local d=1-2*i
    if all>0 then
      if act=='heavy' then
        -- The hand rises above the head and falls flat on the water.
        hold(i,min(1,w*1.15),-10,d*34,122,.5,-d*.1,.9,-.9,0,.5,.55,1.5)
        local t=ease(q+f,0,.35)
        hold(i,t,68-10*max(0,1-f*1.4)*(q>0 and 0 or 1),d*9,(deck>0 and deck+4 or 1.5)+7*sin(pi*clamp(1-f))*(q>0 and 0 or 1),1,0,-.03,0,0,1,.03,1.7)
        x,z,pitch,roll=x-5*w+9*(q+f),z+11*w-9*q,pitch-.12*w+.2*(q+f),roll+d*.12*w-d*.1*(q+f)
        anger=max(anger,all)
        if ship>0 then cling(1-i,min(1,all*1.4)*free,ship,ship+3,rail) end
        if q==0 and f>0 then back(i,f,b,ship,rail,hug) end
      elseif act=='sweep' then
        -- The hand flies over the water from one side to the other, and the head turns with it.
        -- On a ship it flies over the rail.
        local up=deck>0 and deck+4 or 0
        hold(i,min(1,w*1.15),-26,d*88,26+.4*up,.2,d*.9,.3,-.4,d*.2,.9,.3,1.4)
        hold(i,ease(q,0,.6),66,d*14,9+up,.95,-d*.2,.05,.1,d*.8,.5,.12,1.4)
        hold(i,q>0 and f or f>.6 and 1 or f/.6,34,-d*46,10+up,.7,-d*.7,0,.3,d*.6,.7,.3,1.2)
        if ship>0 then cling(1-i,min(1,w*1.4)*(1-q)*free,ship,ship+3,rail) end
        yaw,roll,z,x=yaw+d*(.5*w-.05*q-.5*f),roll+d*(.1*w-.14*f),z+5*w,x-3*w+5*q
        anger=max(anger,all)
      elseif not act then
        hold(i,min(1,w*1.15),20,d*66,44,.5,-d*.2,.85,-.7,d*.5,.4,.5,1.3)
        hold(i,ease(q+f,0,.5),64,d*12,ship>0 and deck+5 or 5,1,-d*.1,-.1,0,d*.3,1,.1,1.5)
        if q==0 and f>0 then back(i,f,b,ship,rail,hug) end
        x,z,yaw,pitch=x-2*w+5*(q+f),z+4*w-2*q,yaw+d*(.2*w-.12*(q+f)),pitch-.05*w+.1*(q+f)
        anger=max(anger,.6*all)
      end
    end
    local low=0
    if act=='burst' then
      -- The skull comes first. Then the hands come out and fall on the water.
      for i=0,1 do
        local d=1-2*i
        local a=ease(u,.24+.05*i,.62+.05*i)
        local g=grip[i]
        if hug>0 then
          -- Beside a ship, they come up along the hull and fall on the rail.
          aside(i,1,ship,-64) cling(i,a,ship,ship+3,rail) g[2]=g[2]+18*sin(pi*a)
        else
          g[0],g[1],g[2]=g[0]-10*(1-a),g[1],mix(-64,g[2],a)+62*sin(pi*a)*(1-.1*a)
          g[5],g[9]=g[5]+.8*sin(pi*a),g[9]+.5*sin(pi*a)
        end
      end
      pitch=pitch-.16*sin(pi*clamp(u/.6))
      shut=1-ease(u,.34,.5)
    elseif act=='sink' then
      -- The hands go last. They stand out of the water with open fingers.
      local e,a=ease(u,.06,.46),ease(u,.58,.92)
      for i=0,1 do local d=1-2*i hold(i,e,25,d*(46+3*sin(b*2+i)),42-86*a,.3,d*.15,1,-1,0,.3,.2+.4*a,1.6) end
      shut=ease(u,.05,.25)
      pitch=pitch+.1*sin(pi*clamp(u/.6))
    elseif act=='under' then for i=0,1 do grip[i][2]=-64 end
    elseif act=='lurk' then
      low=37*k
      for i=0,1 do aside(i,ease(k,0,.35)*hug,ship,rail) grip[i][2]=grip[i][2]-(50+rail*hug)*k end
      gaze=gaze+k*.8*sin(2*b)
    elseif act=='roar' then
      -- It rises to its chest, lifts both hands and opens its mouth. The mouth does not show in other poses.
      -- The head swings from side to side, and the hands claw at the air in turns.
      local a=k*ease(u,0,.2)
      local n,t=sin(u*58)*a,sin((u-.1)*TAU*2.2)*a
      for i=0,1 do local d=1-2*i hold(i,a,3+5*t*d,d*(64-2*t*d),88+13*t*d,.55-.25*t*d,d*.1,.8,-.85,0,.5,.7+.3*t*d,1.7) end
      x,z,pitch,yaw,roll=x-3*a,z+7*a+1.5*abs(t),pitch-.2*a+.02*n,yaw+.24*t,roll-.1*t
      jaw,anger=a*(.88+.12*abs(t)+.05*n),a
    elseif act=='flinch' then
      x,z,pitch,yaw=x-7*k,z-3*k,pitch-.24*k,yaw+.2*k
      shut=k
      for i=0,1 do local d=1-2*i hold(i,k,26,d*56,26,.6,d*.2,.7,-.7,0,.7,.7,1.4) end
    elseif act=='grab' then
      -- Both hands hold the rail of a ship and pull it.
      local pull=k*(1+sin(2*b))*.5
      for i=0,1 do
        cling(i,k*free,ship,(ship>0 and ship+3 or 47)-4*pull,deck>0 and rail or 14)
        grip[i][0]=grip[i][0]-4*pull*hug
      end
      x,z,pitch=x+5*k-3*pull,z+3*k-2*pull,pitch+.16*k-.06*pull
      anger=.7*k
    elseif act=='raise' then
      -- One hand stays high above the head before it falls. It stays while the next blow starts.
      local k=max(k,w)
      hold(i,k,-4+3*sin(b*2),d*34+3*sin(b),116+3*sin(b*2+1),.55,-d*.1,.85,-.9,0,.5,.45+.15*sin(b*2),1.6)
      if ship>0 then cling(1-i,k*free,ship,ship+3,rail) end
      x,z,pitch,roll=x-4*k,z+10*k,pitch-.1*k,roll+d*.12*k
      anger=k
    elseif act=='blind' then
      -- Smoke closes its eyes. It turns away and hides its face behind a hand.
      local n=sin(b*4)*k
      hold(i,k,44,-d*2+3*n,46+2*n,.05,-d*.75,.62,1,0,.1,.35,1.3)
      yaw,pitch,x,z=yaw-d*.34*k+.06*n,pitch+.1*k,x-5*k,z-7*k
      shut=k
    elseif act=='look' then
      local e=k*sin(TAU*u)
      yaw,roll,gaze=yaw+.6*e,roll+.08*e,gaze*(1-k)+1.4*e
    elseif act=='blink' then shut=k*max(0,sin(TAU*u*2-.4)*3-1.6)
    elseif act=='shake' then
      -- It shakes the water from its skull.
      local e=k*sin(u*42)
      yaw,roll,z,shut=yaw+.24*e,roll+.2*e,z+4*k,.7*k
    end
    if fall>0 then
      -- One hand reaches up once more. Then the head rolls over and only its crown stays above the water.
      local a=ease(fall,.1,1)
      x,z,roll,pitch,yaw=x-6*a,z-52*a,roll-d*.55*a,pitch-.25*a,yaw*(1-a)
      hold(i,min(1,fall*3),30,d*30,76,.2,0,1,-1,0,.2,.6,1.5)
      hold(i,ease(fall,.45,1),29,d*45,-1.5,.6,d*.8,-.02,0,0,-1,.35,.8)
      aside(1-i,ease(fall,0,.3)*hug,ship,rail)
      hold(1-i,a,20,-d*50,-40,1,0,-1,0,0,1,.3,.5)
      shut=min(1,fall*2.5)
    end
    z=z-(1-h)*93-low
    joint(CHEST,ROOT,x*.5,0,z*.75,yaw*.4,0,roll*.3)
    joint(HEAD,ROOT,x,0,z,yaw,pitch,roll)
    shut=clamp(shut)
    for i=0,1 do
      local d=1-2*i
      -- The eye lies on the skull. It leans in anger, opens wide in a roar and closes to a line.
      joint(EYE+i,HEAD,27.2,d*13.6,35,d*.5,-.05,d*(.1+.4*anger)*(1-shut))
      stretch(EYE+i,1,1+.12*jaw,max(.12,(1-.16*anger+.5*jaw)*(1-shut)))
      spot(CORE+i,EYE+i,0,gaze*1.5-d*.2,0)
      if shut>.7 then Z[CORE+i]=0 end
      if fall>.4 then Z[EYE+i]=0 end
    end
    joint(MAW,HEAD,25.4,0,15,0,-.05,0) stretch(MAW,1,.45+.55*jaw,.12+.88*jaw) Z[MAW]=jaw>.12 and 1 or 0
    -- The wet skin shines on the side of the light, so this spot does not turn with the head.
    local g=1/Rig.k
    local vx,vy,vz=-.4*g,-.67*g,.62*g
    local m=HEAD*12
    local ax,ay,az=N[m+8],N[m+9],N[m+10]
    local lx,ly,lz=N[m]*vx+N[m+4]*vy+ax*vz,N[m+1]*vx+N[m+5]*vy+ay*vz,N[m+2]*vx+N[m+6]*vy+az*vz
    vx,vy,vz=ax*g,ay*g,az*g
    g=1/sqrt((32*lx)^2+(28.6*ly)^2+(28.6*lz)^2)
    link(SHEEN,HEAD,1024*g*lx-1,818*g*ly,818*g*lz+38,ly*vz-lz*vy,lz*vx-lx*vz,lx*vy-ly*vx,lx,ly,lz)
    local splash=act=='heavy' and deck==0 and max(q,f) or 0
    for j=0,1 do
      local d=1-2*j
      local g=grip[j]
      local sx,sy,sz=x*.5-6,d*36,z*.75-6
      -- A raised hand lifts its shoulder.
      sz=sz+.16*max(0,g[2])
      local ex,ey,ez,wx,wy,wz=elbow(sx,sy,sz,g[0],g[1],g[2],44,46,-.55,d*.95,.5-1.6*fall)
      link(UPPER+j,ROOT,sx,sy,sz,ex-sx,ey-sy,ez-sz,0,0,1)
      link(FORE+j,ROOT,ex,ey,ez,wx-ex,wy-ey,wz-ez,0,0,1)
      link(HAND+j,ROOT,wx,wy,wz,g[3],g[4],g[5],g[6],g[7],g[8])
      for t=0,4 do
        local n,m=FINGER+j*5+t,TIP+j*5+t
        if t<4 then
          local v=t-1.5
          joint(n,HAND+j,11-abs(v),v*4.5,0,v*.2*g[10],g[9]*.8,0) joint(m,n,10-abs(v)*.8,0,0,0,g[9],0)
        else joint(n,HAND+j,2,-d*7,-1,-d*.75*g[10],g[9]*.6,0) joint(m,n,8,0,0,0,g[9]*.8,0) end
      end
      -- The hand or the arm goes through the water here, or it is close to the water. The ring moves to the end that is closer.
      local a=abs(wz)/(abs(wz)+abs(ez)+.01)*ease(abs(wz),2,9)
      local wet=wz*ez<0 and 1 or 1-ease(min(abs(wz),abs(ez)),5,16)
      local hit=j==i and splash or 0
      spot(FOAM+1+j,ROOT,mix(wx+7,ex,a),mix(wy,ey,a),0)
      -- The ring around a forearm is smaller than the ring around a hand.
      local r=mix(1,.6,ease(abs(wz),2,9))+hit*(q>0 and .6+.6*f or .9+1.5*(1-f))
      stretch(FOAM+1+j,r,r,1)
      Z[FOAM+1+j]=wet*(.86+.14*sin(b+j))+(q>0 and 2 or 2.2*f)*hit*wet
      -- An upper arm goes through the water when only one of its ends is below it. The foam of the shoulder covers its first part.
      a=sz*ez<0 and sz/(sz-ez) or 0
      spot(FOAM+4+j,ROOT,mix(sx,ex,a),mix(sy,ey,a),0) Z[FOAM+4+j]=ease(a,.25,.5)*ease(abs(ez),0,5)
    end
    -- The ring follows the widest part of the body at the water: the shoulders, the chest, the neck or the skull.
    local cx,cy,cz=x-1+sin(pitch)*cos(roll)*38,-sin(roll)*38,z+38*cos(pitch)*cos(roll)
    local chest,arm=cut(z*.75-12,36),cut(z*.75-10,19)
    local skull,neck=cut(cz,28.6),z>-16 and 33-5.5*clamp((8-z)/24) or cut(z+16,27.5)
    local gone=ease(-cz,24,30)
    local wild=act=='burst' and 1.5*sin(pi*clamp(u/.6)) or act=='sink' and .9*sin(pi*u) or act=='roar' and .8*k or act=='flinch' and .4*k or .5*q+.9*sin(pi*fall)
    local a=ease(z,-24,-8)
    local round=max(chest,neck)
    local rx,ry=mix(max(round,skull*1.12),12,gone),mix(max(round,skull,36*min(1,arm/9)+arm),12,gone)
    -- The ring stays behind a body that swims.
    spot(FOAM,ROOT,mix(mix(cx,x*.5-4,a)-2*pace,0,gone),mix(mix(cy,0,a),0,gone),0) stretch(FOAM,rx/34*(1+.04*pace),ry/50,1) Z[FOAM]=mix(1+wild+.7*pace,.36+wild,gone)
    spot(FOAM+3,ROOT,mix(cx,-4,a)-6*pace,mix(cy,0,a),0) stretch(FOAM+3,mix(.62,1,a)*(1+.2*pace),mix(.5,1,a),1) Z[FOAM+3]=mix(1,.7,gone)
    -- Water runs down the skull in a rise.
    for j=0,5 do
      local t=act=='burst' and (u-.12-.05*(j%3))/.5 or -1
      local on=t>0 and t<1
      Z[RUN+j*2],Z[RUN+j*2+1]=on and 1 or 0,on and 1 or 0
      if on then
        local a=j*1.05+.35
        for e=0,1 do
          local v=.25+1.5*t+e*(.42-.2*t)
          spot(RUN+j*2+e,HEAD,32.2*sin(v)*cos(a)-1,28.8*sin(v)*sin(a),38+28.8*cos(v))
        end
      end
    end
    for j=0,7 do
      local t,x,y,h=-1,0,0,0
      if act=='burst' then
        local a=j*.785+.3
        t=(u-.08-.02*(j%4))/.42
        x,y,h=cos(a)*(34+20*t),sin(a)*(46+20*t),(130+j%3*26)*t*(1-t)
      elseif splash>0 then
        local a=j*.785+.2
        t=q>0 and .22*f or .22+1.6*(1-f)
        x,y,h=74+cos(a)*(10+22*t),d*9+sin(a)*(10+22*t),(110+j%3*24)*t*(1-t)
      elseif act=='shake' and k>.3 and u<.85 then
        local a=j*.785+u*3
        t=(u*2.2+j*.17)%1
        x,y,h=cos(a)*(26+30*t),sin(a)*(26+30*t),52*(1-t*t)+50*t*(1-t)
      end
      spot(SPRAY+j,ROOT,x,y,h) Z[SPRAY+j]=t>0 and t<1 and 1 or 0
    end
  end}

  -- The head of the kraken: a large mantle, two eyes with a slit, and a beak in the middle of a crown of six arms.
  -- The crown opens upward, so the suckers show on its upper side.
  local MANTLE,FACE,GAZE,SLIT,BLINK,BILL,JAW,THROAT,CROWN,RING,SHAFT=10,11,12,14,16,18,19,20,21,4,51
  -- The way around the beak of the three arms on one side, from the front to the back.
  local AROUND={[0]=.5,1.25,1.95}
  local THICK={[0]=9.6,8.6,6.8,4.6,1.5}
  -- Five points of an arm of the crown: the way from the beak and the height. In rest, raised, flat and curled in.
  local REST_R,REST_H={[0]=8,27,48,67,76},{[0]=-3,9,3,.5,13}
  local HIGH_R,HIGH_H={[0]=9,20,32,46,60},{[0]=0,22,42,56,52}
  local DOWN_R,DOWN_H={[0]=9,30,52,73,92},{[0]=2,6,4,2.5,1}
  local HOLD_H={[0]=0,16,24,20,6}
  local rail={[0]=0,.6,1,1,1}            -- The arms rise with the rail that they hold.
  local SHUT_R,SHUT_H={[0]=12,21,20,11,2},{[0]=0,15,30,38,33}
  -- The large eggs of the body give the ring of foam its size: the place along the body, the height and the three radii.
  local BULK={[0]={-20,18,46,42,46},{-36,30,34,33,38},{-52,4,27,29,26},{18,6,29,31,25}}
  -- A point on an egg and the way out of its skin. t runs from the top down and f runs around.
  local function skin(x,y,z,a,b,c,t,f)
    local nx,ny,nz=sin(t)*cos(f),sin(t)*sin(f),cos(t)
    x,y,z=x+a*nx,y+b*ny,z+c*nz
    nx,ny,nz=nx/a,ny/b,nz/c
    local l=1/sqrt(nx*nx+ny*ny+nz*nz)
    return x,y,z,nx*l,ny*l,nz*l
  end
  forms.kraken={build=function(s,o)
    local c=o.c
    local cx,cz,ra,rb,rc=-20,18,46,42,46
    local m=s.m
    m.idle={{'look',2.8},{'blink',1.2}}
    s.node=FOAM wave(s,0,0,0,60,46,28,white)
    s.node=FOAM+1 wave(s,0,0,0,24,28,14,white)
    s.node=FOAM+2 pool(s,0,0,0,84,68,deep)
    for i=0,5 do s.node=RING+i wave(s,0,0,0,6,6,11,white) end
    s.node=MANTLE
    -- One number for the whole skin, so that no ink cuts the body.
    s.n=0 egg(s,cx,0,cz,ra,rb,rc,c)
    s.n=0 egg(s,-36,0,30,34,33,38,c)
    s.n=0 egg(s,-52,0,4,27,29,26,c)
    s.node=FACE
    s.n=0 egg(s,18,0,6,29,31,25,c)
    for i=0,1 do
      local d=1-2*i
      -- The eye lies in a socket, and the lid is a fold of the skin above it.
      s.node=FACE s.n=0 limb(s,22,d*22,17,10,d*14,20,13,14,c)
      s.node=GAZE+i s.n=1 egg(s,0,0,0,7,9.4,9.4,o.eye,true)
      s.node=SLIT+i s.n=1 egg(s,5.4,0,0,1.9,1.9,6.6,0x1c0e10)
      s.node=GAZE+i dot(s,7,2.6,4,0xfffbe8,2,3,3)
      s.node=BLINK+i s.n=0 egg(s,0,0,0,9.4,12.6,8,c)
    end
    -- The beak has a hook, a lower half and a red throat. A thick lip lies around it.
    s.node=THROAT s.n=4 egg(s,-3,0,0,7,17,13,o.band) egg(s,4,0,0,7,10.5,9,0x3a0c14) egg(s,9,0,-2,7,4.6,3,0xa84048)
    s.node=BILL s.n=8 limb(s,0,0,0,11,0,4.5,11.5,9.4,o.horn) s.n=8 limb(s,11,0,4.5,25,0,-6.5,9.2,1.2,o.horn)
    s.node=JAW s.n=10 limb(s,0,0,-1,16,0,-1,10,3.4,o.tip)
    for i=0,5 do
      for j=0,3 do
        local a,b=CROWN+i*5+j,CROWN+i*5+j+1
        local r,q=THICK[j],THICK[j+1]
        s.n=12+i*5 bond(s,a,0,0,0,b,0,0,0,r,q,c)
        if j<2 then
          s.n=13+i*5 bond(s,a,0,0,-r*.42,b,0,0,-q*.42,r*.74,q*.74,o.under)
        end
        if j>0 and (i<4 and j<3 or j<2) then
          s.node=a
          for e=0,1 do s.n=14+i*5 egg(s,2+e*9,(1-2*e)*r*.36,-r*1.02,r*.36,r*.36,r*.16,o.sucker) end
        end
      end
    end
    -- Rocks, weed and shells grow on the back.
    s.node=MANTLE
    s.n=50
    -- A crag has a ring of six points at its foot and a ridge of two points at its top.
    local function crag(t,f,r,h,c)
      local x,y,z,nx,ny,nz=skin(cx,0,cz,ra,rb,rc,t,f)
      local l=1/sqrt(nz*nz+nx*nx)
      local ux,uy,uz=nz*l,0,-nx*l
      local vx,vy,vz=ny*uz-nz*uy,nz*ux-nx*uz,nx*uy-ny*ux
      local function at(e,g,h) return {x+ux*e+vx*g+nx*h,y+uy*e+vy*g+ny*h,z+uz*e+vz*g+nz*h} end
      local top={[0]=at(r*.34,-r*.3,h),at(-r*.3,r*.34,h*.74)}
      local ring={}
      for i=0,5 do
        local a=i*TAU/6+2.2
        local q=r*(.78+.1*((i*2+1)%5))
        ring[i]=at(cos(a)*q,sin(a)*q,-4)
      end
      for i=0,5 do tri(s,ring[i],ring[(i+1)%6],top[i<3 and 1 or 0],c) end
      tri(s,ring[3],top[0],top[1],c) tri(s,ring[0],top[0],top[1],c)
    end
    -- Moss covers the skin around the rocks.
    s.n=0 egg(s,-22,1,46,24,20,19.6,o.weed)
    crag(.2,2.2,13,13,o.rock)
    s.n=62 egg(s,-4,-4,60,7,8,5.5,o.stone) s.n=63 egg(s,-24,-17,57,8,8,7,o.rock) s.n=64 egg(s,-12,13,60,5,6,4.4,o.stone)
    -- The back has a skin of its own. A point there is on its egg.
    local function hide(t,f)
      if cos(f)<-.6 then return skin(-36,0,30,34,33,38,t,f) end
      return skin(cx,0,cz,ra,rb,rc,t,f)
    end
    local function weed(t,f,n,step,c)
      local x,y,z,nx,ny,nz=hide(t,f)
      for i=1,n do
        local a,b,d,e,g,h=hide(t+step*i,f+.1*((i*5+n)%3-1))
        s.n=70 limb(s,x+nx,y+ny,z+nz,a+e,b+g,d+h,2.4-(i-1)*.8,2.4-i*.8,c)
        x,y,z,nx,ny,nz=a,b,d,e,g,h
      end
    end
    -- The strands hang down from the rocks.
    weed(.4,.5,2,.34,o.weed) weed(.44,.95,2,.4,o.leaf) weed(.42,-1.05,2,.38,o.leaf)
    -- An old harpoon with a broken shaft.
    s.node=SHAFT limb(s,0,0,0,-12,-16,24,1.6,1.4,o.wood)
    -- Dark patches lie in the skin. Each one is a smaller copy of the egg around it that comes out by less than one pixel, so it is flat.
    s.node=MANTLE
    for _,q in ipairs{{.95,1.5,.78},{1.24,.8,.62},{.92,-1.6,.8},{1.22,-.95,.6},{.6,3.0,.8},{1.12,2.45,.66},{1.2,-2.5,.7}} do
      local t,f,m=q[1],q[2],q[3]
      local back=cos(f)<-.6
      local ax,az,a,b,d=back and -36 or cx,back and 30 or cz,back and 34 or ra,back and 33 or rb,back and 38 or rc
      local x,y,z,nx,ny,nz=skin(ax,0,az,a,b,d,t,f)
      s.n=0 egg(s,ax+(1-m)*(x-ax)+nx*.8,(1-m)*y+ny*.8,az+(1-m)*(z-az)+nz*.8,a*m,b*m,d*m,o.band)
    end
    -- A row of spines runs down the back.
    for i=0,3 do
      local x,y,z,nx,ny,nz
      if i<3 then x,y,z,nx,ny,nz=hide(.6+.31*i,pi) else x,y,z,nx,ny,nz=skin(-52,0,4,27,29,26,.62,pi) end
      local l=11+5*sin(1+i)
      s.n=80+i limb(s,x-nx*3,y,z-nz*3,x+nx*l*.75-l*.25,y,z+nz*l*.75+l*.4,5-i*.5,.6,o.horn)
    end
    for i=0,4 do s.node=SPRAY+i dot(s,-1,0,0,water,1,i%2==0 and 4 or 3,i%2==0 and 5 or 4) end
  end,move=function(s,p)
    local act,u,k=p.act,p.u,p.k
    local w,q,f,fall=p.wind,p.hit,p.follow,p.fall
    local all=w+q+f
    local b=TAU*p.time*.25
    local h=rise(p)
    s.tide=p.time
    local _,deck,_,ship,slant,hug=given(p.extra)
    local pace=min(1,p.pace)
    -- A swim is a row of strokes, and each one pushes the body to the front.
    local x,z=pace*(2+2.5*sin(2*TAU*p.step)),1.2*sin(b)
    local yaw,pitch,roll=.03*sin(b+1),.02*sin(b)+pace*(.04+.03*sin(2*TAU*p.step+.8)),.02*sin(b+2)+.035*pace*sin(TAU*p.step)
    local open,shut,narrow=.12+.05*sin(b*2),.14,.1*sin(b)
    local look=.5*sin(b-.6)
    -- The parts of the four poses of the crown. turn and drag move the roots and the tips around the beak. hold bends the arms to the front.
    local high,down,curl,turn,drag,shake,hold=0,0,0,0,0,0,0
    if all>0 then
      if act=='heavy' then
        -- It lifts its beak out of the water, and the crown opens upward. Then all falls on the water.
        high,down=w,q+f
        x,z,pitch,open=x-7*w+10*(q+f),z+17*w-3*q,pitch-.34*w+.2*(q+f),open+1.05*w-.1*(q+f)
        shut=shut-.1*w
      elseif act=='sweep' then
        -- The crown rises on one side. Then it flies around the beak, low over the water, and the tips follow the roots.
        high,down=.72*w+.24*q+.1*f,.5*q+.6*f
        turn,drag=.95*w-.35*q-1.05*f,1.1*w+.45*q-1.2*f
        yaw,roll,z,x=yaw+.3*w-.08*q-.26*f,roll+.12*w-.12*f,z+5*w,x+5*q
      elseif not act then
        -- A light blow is one bite.
        x,z,pitch,open=x-7*w+14*(q+f),z+5*w-q,pitch-.16*w+.16*(q+f),open+.9*w-.12*q
        high=.35*w
      end
    end
    -- In a blow on a ship, it lifts its beak over the rail, and the arms stay above the deck.
    -- On the way there and back it pulls its face in and curls its arms, so nothing goes through the hull.
    local aboard,tuck,short=0,0,1
    if ship>0 then
      if act=='heavy' or act=='sweep' then
        if q>0 then aboard=1 elseif f>0 then aboard,tuck=1-ease(1-f,.4,.75),sin(pi*(1-f)) else aboard,tuck=ease(w,0,.6),sin(pi*clamp(w/.8)) end
      elseif act=='raise' then aboard,tuck=ease(max(k,w),0,.6),sin(pi*clamp(max(k,w)/.8))
      elseif act=='grab' then tuck=sin(pi*clamp(k/.8)) end
      x,z,curl=x-5*tuck-9*(q+f)*aboard,z+18*aboard*(act=='raise' and 0 or act=='heavy' and 1-.8*w or 1),.85*tuck
      -- On a higher deck, the arms reach less far, because the picture has no room for more depth.
      short=1-.0085*max(0,deck-20)*(act=='grab' and k or aboard)
      tuck=20*tuck
    end
    if act=='burst' then
      -- The rocks come first. Then the arms fly up and fall on the water.
      high=sin(pi*clamp((u-.16)/.66))
      open=open+.8*sin(pi*clamp((u-.3)/.5))
      shut=1-.86*ease(u,.34,.46)
      pitch=pitch-.22*sin(pi*clamp(u/.7))
    elseif act=='sink' then
      -- Beside a ship, it pulls its arms in, so that no tip stays at the hull.
      high,curl=.8*ease(u,.05,.5)*(1-hug),hug*ease(u,.05,.4)
      shut=max(shut,ease(u,.12,.3))
      pitch=pitch+.14*ease(u,.1,.5)
    elseif act=='lurk' then curl=k*hug
    elseif act=='roar' then
      -- The crown opens and swings from side to side, and the beak closes twice.
      local a=k*ease(u,0,.2)
      local t=sin((u-.1)*TAU*2.2)*a
      shake=a*sin(u*60)
      high,turn,drag=a*(.95-.12*abs(t)),.14*t,.75*t
      open=open+a*(1-.42*max(0,sin(u*TAU*2.2-1)))+.05*shake
      x,z,pitch,yaw,roll=x-4*a,z+13*a+1.5*abs(t),pitch-.3*a+.012*shake,yaw-.1*t,roll+.07*t
      narrow,shut=mix(narrow,1,a),shut*(1-a)
    elseif act=='raise' then
      -- The crown stays open before it falls.
      local k=max(k,w)
      high,open=k*(.96+.04*sin(b*2)),open+k*(.9+.12*sin(b*3))
      x,z,pitch=x-7*k,z+16*k,pitch-.32*k
    elseif act=='flinch' then
      curl,shut=k,max(shut,k)
      x,z,pitch,open=x-9*k,z-6*k,pitch-.14*k,open*(1-k)
    elseif act=='grab' then
      -- The arms hold a ship in front of the beak and pull it. The beak opens and bites.
      hold=k
      open=open+k*(.62+.5*sin(b*2))
      x,z,pitch=x+k*(4.5-2.5*sin(b*2)),z+6*k,pitch-.1*k+.05*k*sin(b*2)
      narrow=mix(narrow,.7,k)
    elseif act=='blind' then
      shut,narrow=max(shut,k*(.92+.08*sin(b*4))),mix(narrow,1,k)
      x,z,pitch,yaw=x-5*k,z-8*k,pitch+.1*k,yaw+.12*k*sin(b*2)
      curl=.35*k
    elseif act=='look' then
      look=look+1.8*k*sin(TAU*u) yaw=yaw+.12*k*sin(TAU*u) shut=shut-.1*k
    elseif act=='blink' then shut=max(shut,k*max(0,sin(TAU*u*2-.4)*3-1.6))
    elseif act=='shake' then
      -- A shiver runs through the mantle and down to the tips of the arms.
      local e=k*sin(u*42)
      yaw,roll,pitch,shake,narrow=yaw+.05*e,roll+.08*e,pitch-.05*k,4*e,mix(narrow,.6,k)
      high=.22*k
    end
    if fall>0 then
      -- It opens its beak once more. Then it rolls to one side, and only a low back with its rocks stays.
      local a=ease(fall,.25,1)
      high,open=max(high,sin(pi*clamp(fall/.6))*.8),mix(open,.75,ease(fall,0,.3))
      -- Beside a ship, it pulls its arms in, so that they do not fall through the hull.
      down,curl=max(down,ease(fall,.45,1)*(1-hug)),max(curl,hug*ease(fall,.1,.5))
      x,z,roll,pitch=x-6*a,z+9*sin(pi*clamp(fall/.5))-41*a,roll+.62*a,pitch-.2*sin(pi*clamp(fall/.6))+.08*a
      shut,narrow=mix(shut,.55,a),-1.6*a
    end
    shut=clamp(shut)
    local dip=(1-h)*100+(act=='lurk' and 41*k or 0)
    z=z-dip
    local g=1+.018*sin(b+.6)
    joint(MANTLE,ROOT,x,0,z,yaw,pitch,roll) stretch(MANTLE,g,g,1+.02*sin(b+.9))
    -- After the death, the face goes below the water first and the shaft of the harpoon breaks.
    joint(FACE,ROOT,x-tuck,0,z-22*ease(fall,.5,.95),yaw*1.4,pitch*1.2,roll)
    -- In a sink, the shaft leaves the surface together with the skin around it.
    spot(SHAFT,MANTLE,-46,-22,48) local a=min(1-ease(fall,.3,.7),ease(z,-50,-34)) stretch(SHAFT,a,a,a) if a<.05 then Z[SHAFT]=0 end
    for i=0,1 do
      local d=1-2*i
      joint(GAZE+i,FACE,28.5,d*26.5,19,d*.62,-.1,0)
      joint(SLIT+i,GAZE+i,0,look*1.8,0,look*.2,0,d*-.18)
      stretch(SLIT+i,1,1-.45*narrow,1)
      -- The lid turns around the eye when it closes.
      joint(BLINK+i,GAZE+i,mix(-4.5,1.2,shut),0,mix(9.4,.5,shut),0,mix(-.35,0,shut),d*-.34*(1-shut)) stretch(BLINK+i,1,1,mix(1,1.25,shut))
    end
    joint(THROAT,FACE,39,0,6,0,-.05,0) stretch(THROAT,1,1,.55+.5*open)
    joint(BILL,FACE,38,0,8,0,-.05-.8*open,0)
    joint(JAW,FACE,38,0,2,0,.02+.62*open,0)
    -- The arms of a dead kraken slide below the water, and the roots go first.
    local gone=ease(fall,.55,1)
    -- Beside a ship, the arms at rest climb the side of its hull. sx and sy show the way straight through the side.
    local climb,sx,sy=hug*(1-max(aboard,hold)),cos(slant),-sin(slant)
    for i=0,5 do
      local d,n=1-i%2*2,floor(i/2)
      local lag=b-1.3*n-i%2*.8
      -- A raised crown is open to the front, so that the beak shows.
      local t=d*mix(mix(AROUND[n],.82+.46*n,high),.34+.3*n,hold)
      local reach=short+hold*(.08-.02*n)
      -- The strokes run along each side from the front to the back, and the two sides take turns.
      local stroke=TAU*(p.step-n/3+i%2*.5)
      local swim=pace*(1-max(high,down))*(1-hold)
      for j=0,4 do
        local v=j/4
        local r,h=REST_R[j]+1.5*sin(lag-v)*v,REST_H[j]+(j==3 and 1 or 2.6)*sin(lag-3.4*v)*min(1,v*2)
        r,h=r+(HIGH_R[j]-r)*high,h+(HIGH_H[j]-h)*high
        r,h=r+(DOWN_R[j]-r)*down,h+(DOWN_H[j]-h)*down
        r,h=r+(SHUT_R[j]-r)*curl,h+(SHUT_H[j]-h)*curl
        r,h=r*reach,h+hold*(HOLD_H[j]+rail[j]*max(0,deck+RAIL-14)+2*sin(b*2-n)-h)
        -- The arm winds to the side on its way out. A dead arm drifts.
        local a=t+yaw+mix(turn,drag,v)+(d*.3*v*(1-1.6*hold)+.22*sin(lag+1-4*v)*v)*(1-.7*down*(1-fall))+.05*v*shake+.5*v*fall*sin(i*2.1)
        if swim>0 then
          -- The arm pulls along the water to the back, and its tip follows late. Then it goes to the front through the air.
          local o=stroke-.9*v
          r,h,a=r+swim*4*v*sin(o),h+swim*(15*max(0,sin(o))*v-2.5*max(0,-sin(o))*v),a+swim*d*(.08+.3*v)*cos(o)
        end
        X[j],Y[j],H[j]=40+x-tuck+r*cos(a),r*sin(a),h-dip*(act=='lurk' and .8+.7*hug or 1)-(26-8*v+34*hug)*gone
        if climb>0 then
          local e=climb*max(0,(X[j]-ship)*sx+Y[j]*sy+THICK[j]+1)
          X[j],Y[j],H[j]=X[j]-e*sx,Y[j]-e*sy,H[j]+.9*e
        end
        if aboard>0 then H[j]=max(H[j],mix(H[j],deck+THICK[j]+1,aboard*ease(X[j],ship-24,ship-6))) end
      end
      for j=0,4 do
        local e=min(j,3)
        local dx,dy,dz=X[e+1]-X[e],Y[e+1]-Y[e],H[e+1]-H[e]
        local l=1/max(.01,sqrt(dx*dx+dy*dy))
        link(CROWN+i*5+j,ROOT,X[j],Y[j],H[j],dx,dy,dz,dz*dx*l,dz*dy*l,-(dx*dx+dy*dy)*l)
        -- The suckers of a short link move together, so that none leaves the skin.
        stretch(CROWN+i*5+j,min(1,sqrt(dx*dx+dy*dy+dz*dz)/16),1,1)
      end
      -- Foam lies at the bend before the tip, which is the lowest part of the arm. When one of the two is below the water,
      -- the foam moves to the place where the arm goes through it. The roots have the ring of the beak.
      local c,e=H[3],H[4]
      local near=c*e<0 and ease(abs(e),0,4) or 0
      a=near>0 and near*c/(c-e) or 0
      local wet=.9*max(near,1-(c>0 and ease(c,3,8) or ease(-c,1,5)))*(1+1.1*down)
      local r=mix(THICK[3],THICK[4],a)/5+.1
      spot(RING+i,ROOT,mix(X[3],X[4],a),mix(Y[3],Y[4],a),0) stretch(RING+i,r,r,1) Z[RING+i]=wet
    end
    -- The ring follows the outline of the body at the water line. It grows slowly around a part that comes to the water.
    local cp,sp,cr,sr=cos(pitch),sin(pitch),cos(roll),sin(roll)
    local mx,my=cp*BULK[0][1]+sp*cr*BULK[0][2],-sr*BULK[0][2]
    local x0,x9,y0,y9=mx,mx,my,my
    for i=0,3 do
      local e=BULK[i]
      local up=(z+cp*cr*e[2]-sp*e[1])/e[5]
      if up>-1 and up<1 then
        local cut=sqrt(1-up*up)
        local ex,ey,v=cp*e[1]+sp*cr*e[2],-sr*e[2],ease(cut,0,.5)
        x0,x9=min(x0,mix(mx,ex-e[3]*cut,v)),max(x9,mix(mx,ex+e[3]*cut,v))
        y0,y9=min(y0,mix(my,ey-e[4]*cut,v)),max(y9,mix(my,ey+e[4]*cut,v))
      end
    end
    local a=ease(z,-34,-10)
    gone=ease(-z,50,68)
    -- The spines go last, so the foam that stays reaches from them to the rocks.
    local rx,ry=mix(max(12,(x9-x0)*.5),36,gone),mix(max(12,(y9-y0)*.55),21,gone)
    local wild=act=='burst' and 1.5*sin(pi*clamp(u/.6)) or act=='sink' and .9*sin(pi*u) or act=='roar' and .8*k or .6*q+.9*sin(pi*fall)
    x0,y0=x+(x0+x9)*.5,(y0+y9)*.5
    cr,sr=cos(yaw),sin(yaw)
    joint(FOAM,ROOT,mix(x0*cr-y0*sr,-34,gone),mix(x0*sr+y0*cr,0,gone),0,yaw,0,0) stretch(FOAM,rx/60,ry/46,1) Z[FOAM]=mix(1+wild+.7*pace,.36+wild,gone)
    spot(FOAM+1,ROOT,41+x,0,0) Z[FOAM+1]=a*(.7+.6*open+1.4*(act=='heavy' and q+f or 0))
    spot(FOAM+2,ROOT,mix(mix(-16,8,a),-34,gone),0,0) stretch(FOAM+2,mix(.6,1,a),mix(.62,1,a),1) Z[FOAM+2]=mix(1,.7,gone)
    for j=0,4 do
      local t,x,y,h=-1,0,0,0
      if act=='burst' then
        local a=j*1.257+.3
        t=(u-.08-.02*j)/.42
        x,y,h=cos(a)*(44+22*t)-10,sin(a)*(40+22*t),(130+j%3*26)*t*(1-t)
      elseif act=='heavy' and deck==0 and q+f>0 then
        local a=(j-2)*.62
        t=q>0 and .22*f or .22+1.6*(1-f)
        x,y,h=50+cos(a)*(50+26*t),sin(a)*(50+26*t),(120+j%3*24)*t*(1-t)
      end
      spot(SPRAY+j,ROOT,x,y,h) Z[SPRAY+j]=t>0 and t<1 and 1 or 0
    end
  end}

  -- The water horse: a small dark head with ears, pale eyes that never blink, and a mane of weed that lies on the water.
  local NECK,SKULL,CHIN,EAR,PALE,MANE=10,14,15,16,18,22
  -- Nine strands start along the neck. Odd ones fall to the right.
  local STRANDS=9
  forms.horse={build=function(s,o)
    local c=o.c
    local m=s.m
    m.idle={{'look',2.6},{'shake',1.2}}
    s.node=FOAM wave(s,0,0,0,11,10,18,white)
    s.node=FOAM+1 wave(s,0,0,0,5,5,10,white)
    s.node=FOAM+2 pool(s,0,0,0,40,36,deep)
    s.n=0 bond(s,NECK,0,0,0,NECK+1,0,0,0,11,10,c)
    s.n=0 bond(s,NECK+1,0,0,0,NECK+2,0,0,0,10,8.8,c)
    s.n=0 bond(s,NECK+2,0,0,0,NECK+3,0,0,0,8.8,7.4,c)
    -- The throat is paler. The ridge of the nose is wet.
    for i=0,1 do s.n=0 bond(s,NECK+i,4.4,0,-1.5,NECK+i+1,4,0,-1.8,7.4-i*.8,6.6-i*.9,o.throat) end
    s.node=SKULL
    s.n=0 egg(s,3,0,.5,10,7.6,8,c)
    s.n=0 limb(s,9,0,.5,25,0,-2.6,6.4,4.5,c)
    s.n=0 egg(s,27,0,-3.2,5,5.4,4.8,c)
    s.n=1 limb(s,12,0,6.2,23,0,1.6,1.7,1.1,o.shine)
    egg(s,17,0,-6,10,3.6,2.4,0x2a0c14)
    for d=-1,1,2 do
      s.n=0 egg(s,6,d*3.4,-4.6,8,4.2,6.2,c)
      s.n=0 limb(s,3,d*5.4,7,13,d*5.4,4.4,2.8,1.8,c)
      s.n=4 egg(s,30.4,d*2.8,-1.6,1.5,1.5,1.7,0x05090a)
    end
    for i=0,4 do
      local v=i-2
      tri(s,{29-abs(v)*1.5,v*1.7-.9,-6},{29-abs(v)*1.5,v*1.7+.9,-6},{28.6-abs(v)*1.4,v*1.6,-10},o.tooth,0)
    end
    for i=0,1 do
      s.node=PALE+i egg(s,0,0,0,3.2,2.6,3.2,o.eye,true) s.n=8 egg(s,.3,1.2-2.4*i,.2,1.7,1.7,1.7,0xfcfff0,true)
      s.node=EAR+i s.n=0 limb(s,0,0,0,0,0,9.5,2.7,.4,c)
    end
    s.node=CHIN
    s.n=12 limb(s,0,0,0,19,0,-.6,4.4,3.1,c) egg(s,11,0,2.6,8,2.4,1.5,0x8a3444)
    for i=0,2 do tri(s,{20.6,(i-1)*1.9-.9,1.6},{20.6,(i-1)*1.9+.9,1.6},{20.8,(i-1)*1.8,5},o.tooth,0) end
    -- Wet weed falls over the forehead.
    s.node=SKULL
    for i=0,2 do
      local y=(i-1)*2.7
      s.n=20 limb(s,-2,y*.7,8.6,6,y,8.6,2,1.6,i==1 and o.leaf or o.weed) s.n=20 limb(s,6,y,8.6,14+i%2*3,y*1.25,6.2-i%2*1.2,1.6,.5,i==1 and o.leaf or o.weed)
    end
    for i=0,STRANDS-1 do for j=0,2 do
      s.n=30+i*3 bond(s,MANE+i*4+j,0,0,0,MANE+i*4+j+1,0,0,0,2.5-j*.6,1.9-j*.6,(i+floor(i/3))%2==0 and o.weed or o.leaf)
    end end
    for i=0,5 do s.node=SPRAY+i dot(s,-1,0,0,water,1,i%2==0 and 4 or 3,i%2==0 and 5 or 4) end
  end,move=function(s,p)
    local act,u,k=p.act,p.u,p.k
    local w,q,f,fall=p.wind,p.hit,p.follow,p.fall
    local all=w+q+f
    local b=TAU*p.time*.25
    local h=rise(p)
    s.tide=p.time
    -- The place of the back of the head, its turn, and the mouth. The neck follows.
    -- A swimmer pushes its head to the front with each beat of the hidden legs.
    local pace,beat=min(1,p.pace),TAU*p.step*2
    local px,pz=-2+1.2*sin(b)+pace*(5+3.4*sin(beat)),15+1.1*sin(b+1)+pace*1.6*cos(beat)
    local yaw,pitch,roll,jaw,shut=.09*sin(b+2),.44+.05*sin(b)-pace*(.12-.11*sin(beat+.7)),.04*sin(b+.5)+.05*pace*sin(TAU*p.step),.03,0
    local pin,ear=.15*p.pace,.25*max(0,sin(b*2+1))
    -- The four ways of the mane: it hangs, flares, flies and reaches.
    local flare,fly,reach,lag=0,0,0,0
    if all>0 then
      if act=='heavy' then
        -- The neck comes out of the water. Then the head falls on the prey with an open mouth.
        px,pz,pitch=px-9*w+27*(q+f),pz+37*w-2*(q+f),pitch-.5*w+.1*(q+f)
        jaw,pin,flare=jaw+.75*w+.25*f*(1-f),max(pin,w+q),.3*w
      elseif act=='sweep' then
        -- The head turns fast, and the wet mane flies in a half circle.
        yaw,roll=yaw+1.2*w-.45*q-1.35*f,roll+.35*w-.45*f
        px,pz,pitch=px-2*w+2*(q+f),pz+13*w+9*(q+f),pitch-.1*w+.16*(q+f)
        fly,lag,pin=q+min(1,f*1.5)*(1-q),.75*q+.8*f,1
        flare=.35*w
      elseif not act then
        px,pz,pitch=px-9*w+17*(q+f),pz+9*w+(q+f),pitch-.32*w+.02*(q+f)
        jaw,pin=jaw+.6*w,max(pin,w+q)
      end
    end
    local dip=(1-h)*62
    if act=='burst' then
      local a=sin(pi*clamp((u-.12)/.6))
      pz,pitch,jaw=pz+22*a,pitch-.75*a,jaw+.6*sin(pi*clamp((u-.25)/.4))
      flare=.55*a
    elseif act=='sink' then
      -- The nose goes first and the eyes go last.
      pitch=pitch+.35*ease(u,.05,.45)
    elseif act=='lurk' then
      px,pz,pitch=px-2*k,pz-12.5*k,pitch-.3*k
      pin=pin+.2*k
    elseif act=='roar' then
      -- The scream goes up, and the head and the mane swing from side to side.
      local a=k*ease(u,0,.2)
      local n,t=sin(u*58)*a,sin((u-.1)*TAU*2.2)*a
      px,pz,pitch=px-5*a,pz+27*a-3*abs(t),pitch-1*a+.2*abs(t)+.03*n
      jaw,pin,flare=jaw+a*(.95-.3*abs(t))+.05*n,a,a
      yaw,roll,lag=yaw+.42*t,roll-.16*t,-.7*t
    elseif act=='raise' then
      local k=max(k,w)
      px,pz,pitch,jaw,flare=px-8*k,pz+35*k,pitch-.35*k,jaw+k*(.4+.15*sin(b*3)),.25*k
      pin=k
    elseif act=='flinch' then
      px,pz,pitch,yaw,roll=px-10*k,pz+7*k,pitch-.7*k,yaw+.45*k,roll+.3*k
      flare,pin=.7*k,k
    elseif act=='grab' then
      -- The mane runs over the water and holds what is in front. The head stays up and pulls.
      reach=k
      px,pz,pitch=px-k*(9+2.5*sin(b*2)),pz+k*(12+1.5*sin(b*2)),pitch-.1*k
      jaw,pin=jaw+k*(.45+.1*sin(b*2)),k
    elseif act=='blind' then
      px,pz,pitch,yaw,shut=px-6*k,pz-3*k,pitch+.32*k,yaw-.75*k+.1*k*sin(b*4),k
      pin=k
    elseif act=='look' then
      local e=k*sin(TAU*u)
      yaw,pitch,pz=yaw+.75*e,pitch-.16*k,pz+4*k
      ear=ear+.5*k*max(0,sin(u*40))
    elseif act=='shake' then
      local e=k*sin(u*42)
      yaw,roll,pz,pitch=yaw+.22*e,roll+.5*e,pz+5*k,pitch-.1*k
      flare,lag=.8*k*abs(e)+.2*k,.8*e
      pin=.6*k
    elseif act=='blink' then ear=ear+.8*k*max(0,sin(u*50))
    end
    if fall>0 then
      -- The head rolls over and lies on the water in its mane.
      local a=ease(fall,.15,1)
      pz=mix(pz+16*sin(pi*clamp(fall/.55)),1,a)
      px,pitch,roll,yaw=mix(px,-3,a),mix(pitch-.6*sin(pi*clamp(fall/.6)),.05,a),roll+1.3*a,yaw-.5*a
      jaw=.5*sin(pi*clamp(fall/.7))+.14*a
      pin,flare=1,max(flare,.4*sin(pi*clamp(fall/.7)))
    end
    pz=pz-dip
    -- The neck is a bow from its root to the back of the head, and it turns half of the way.
    local bx,bz=-17,-11-.55*dip-10*ease(fall,.3,1)
    local ny=.62*yaw
    local cy,sy=cos(ny),sin(ny)
    local tx,ty,tz=bx+(px-bx)*cy,(px-bx)*sy,pz
    local mx,mz=bx+1.5,mix(bz,pz,.8)
    for i=0,3 do
      local t=i<3 and i*.36 or 1
      local a,c,e=(1-t)*(1-t),2*t*(1-t),t*t
      spot(NECK+i,ROOT,a*bx+c*mx+e*tx,e*ty,a*bz+c*mz+e*tz)
    end
    joint(SKULL,ROOT,tx,ty,tz,yaw,pitch,roll)
    joint(CHIN,SKULL,7,0,-7.6,0,.06+.75*jaw,0)
    for i=0,1 do
      local d=1-2*i
      joint(EAR+i,SKULL,-3.5,d*4.4,5.6,d*(.3+.5*ear*(1-i)),-.35-.95*clamp(pin),d*(-.42+.2*pin))
      joint(PALE+i,SKULL,9.6,d*5.9,3.6,0,0,0) stretch(PALE+i,1,1,max(.14,1-shut))
      if fall>.45 then Z[PALE+i]=0 end
    end
    for i=0,STRANDS-1 do
      local d,e=1-i%2*2,(i-4)*.25
      -- The strand starts on the crest of the neck.
      local t=.34+.08*i
      local a,c,g=(1-t)*(1-t),2*t*(1-t),t*t
      local x,y,z=a*bx+c*mx+g*tx,g*ty,a*bz+c*mz+g*tz
      local vx,vz=(1-t)*(mx-bx)+t*(tx-mx),(1-t)*(mz-bz)+t*(tz-mz)
      local l=7.5/max(.01,sqrt(vx*vx+vz*vz))
      x,y,z=x-vz*l*cy,y-vz*l*sy+d*2,z+max(0,vx)*l
      local n=MANE+i*4
      if reach>0 and i<6 then spot(n,ROOT,mix(x,-13+i,reach),mix(y,d*8,reach),mix(z,2+i,reach)) else spot(n,ROOT,x,y,z) end
      for j=1,3 do
        -- Weed falls to its side. On the water it lies flat and moves with the waves.
        local hx,hy,hz=-.55-.15*j-.66*p.pace-.1*(i%3),d*(1.1-.28*j-.6*p.pace),j==1 and -.1 or -.95
        hx,hy,hz=hx+(-.5-hx)*flare,hy+(d*(1.1+.2*e)-hy)*flare,hz+(.75-.5*j-hz)*flare
        if fly>0 then
          local o=yaw+lag*(.55+.45*j/3)+e*.8
          hx,hy,hz=hx+(cos(o)-hx)*fly,hy+(sin(o)-hy)*fly,hz+(.14-.12*j-hz)*fly
        end
        local o=sin(b*2-j*1.2-i*.9)*.3+lag*(1-fly)*.4
        hx,hy=hx-hy*o,hy+hx*o
        local l=(j==1 and 8 or 10+i%3)*(1+.55*fly)/max(.3,sqrt(hx*hx+hy*hy+hz*hz))
        -- The ends lie half in the water.
        local low=1-.45*j+.6*sin(b*2-j-i)
        local v=z+hz*l
        -- A strand that meets the water keeps its length and runs along the surface. It goes down with a head that sinks.
        if v<low and dip<30 then
          local e=1-ease(dip,8,30)
          l=l*(1+.45*e*min(1,(low-v)/9)) v=mix(v,low,e)
        end
        x,y,z=x+hx*l,y+hy*l,v
        if reach>0 and i<6 then
          -- Six strands run along the water on both sides and close around the prey.
          local g=floor(i/2)
          local q=sin(b*2-j+g*1.3+d)
          spot(n+j,ROOT,mix(x,(j==1 and 3 or j==2 and 25 or 43)+2*g+q,reach),mix(y,d*(j==1 and 15+2*g or j==2 and 15-2*g or 1-4*g)+2*q,reach),mix(z,(j==1 and 1.5 or j==2 and 3 or 5)+(j+1)*g+1.2*q,reach))
        else spot(n+j,ROOT,x,y,z) end
      end
    end
    local gone=ease(-bz,30,44)
    local wild=act=='burst' and .75*sin(pi*clamp(u/.6)) or act=='sink' and .4*sin(pi*u) or act=='roar' and .45*k or act=='flinch' and .3*k or act=='shake' and .3*k or .4*(act=='sweep' and 0 or q)+.5*sin(pi*fall)
    -- The neck goes through the water a little in front of its root.
    spot(FOAM,ROOT,mix(-15+.35*max(0,-pz+12)-2*pace,0,gone),0,0) local a=mix(1,.95,gone)*(1+.55*wild) stretch(FOAM,a*(1+.15*pace),a,1) Z[FOAM]=mix(1+wild+.5*pace,.36+wild,gone)
    local nose=pz-sin(pitch)*29-3
    spot(FOAM+1,ROOT,tx+cos(pitch)*cos(yaw)*27,ty+cos(pitch)*sin(yaw)*27,0)
    Z[FOAM+1]=max(0,1-abs(nose)/7)*(.62+.12*sin(b*2))+(act=='heavy' and (q>0 and 1.4 or 1.6*f) or 0)
    a=1+(act=='heavy' and (q>0 and .5 or min(1,3*f)*(1.8-f)) or 0) stretch(FOAM+1,a,a,1)
    spot(FOAM+2,ROOT,-4,0,0) stretch(FOAM+2,mix(1,.8,gone),mix(1,.8,gone),1) Z[FOAM+2]=mix(1,.7,gone)
    for j=0,5 do
      local t,x,y,h=-1,0,0,0
      local a=j*1.047+.3
      if act=='burst' then
        t=(u-.08-.02*(j%3))/.4
        x,y,h=cos(a)*(12+18*t)-6,sin(a)*(12+18*t),(110+j%3*22)*t*(1-t)
      elseif act=='heavy' and q+f>0 then
        t=q>0 and .22*f or .22+1.6*(1-f)
        x,y,h=50+cos(a)*(7+18*t),sin(a)*(7+18*t),(84+j%3*18)*t*(1-t)
      elseif act=='shake' and k>.3 and u<.85 then
        t=(u*2.4+j*.17)%1
        x,y,h=cos(a)*(8+26*t)-4,sin(a)*(8+26*t),24*(1-t*t)+26*t*(1-t)
      end
      spot(SPRAY+j,ROOT,x,y,h) Z[SPRAY+j]=t>0 and t<1 and 1 or 0
    end
  end}
  if jit then for _,q in pairs(forms) do jit.off(q.move) end end
end
function P.cast(add)
  add('kraken_arm','arm',{c=0x7a3a34,band=0x5c2428,under=0xb4745e,sucker=0xf0d4b4,hole=0x8a4a42},96,120)
  add('sea_horror','arm',{c=0x4e3270,under=0x8a5f9c,sucker=0x9cecc4,lit=true,hole=0x2f6a62,hook=0xeadcc0},96,120)
  add('black_head','dome',{form='black',c=0x0e1836,web=0x22305a,eye=0xffd06a,gloss=0x1c2a52,shine=0x5a70a8},180,150)
  add('kraken_head','dome',{form='kraken',c=0x7a3a34,band=0x5c2428,under=0xb4745e,sucker=0xf0d4b4,eye=0xf2dc6a,horn=0xd8bc84,tip=0x9a7248,
    rock=0x6c6e74,stone=0x575a60,weed=0x3a5a34,leaf=0x5a7a3a,wood=0x8a6a44},220,170)
  add('water_horse_head','dome',{form='horse',c=0x1a2c28,throat=0x2c443c,shine=0x5c8478,eye=0xdcefb4,tooth=0xe4e0c8,weed=0x304e30,leaf=0x507034},110,100)
end
function P.motion(T)
  T.others.arm,T.clocks.arm={40,1},1
  T.others.dome,T.clocks.dome={40,1},1
end

-- Voices ----------------------------------------------------------------------------
-- Each kind of body has a family of its own. synth.lua explains the layers and their numbers. Without families, the game has no voices yet.
function P.voices(_,families)
  if not families then return end
  -- The first swell of a voice, a cry, and a voice that gathers strength for a blow.
  local cry,rise={0,0,.06,1,.5,.7,1,0},{0,0,.3,.5,.65,1,.8,.8,1,0}
  -- Bubbles rise to the surface. Their pitch goes up.
  local bubble={bend=2,fall=.035,loose=.8}
  local function bubbles(q) for k,v in pairs(bubble) do q[k]=q[k] or v end q[1]='knock' return q end
  -- An arm has no throat. Its skin creaks like a wet rope, and water runs off.
  local rope={190,520,1250,2300,3600}
  families.coil={size=4,
    call={rate=8000,len=1.15,{'air',hz={0,260,.2,1300,.6,800,1,340},wide=1.2,env={0,0,.08,1,.35,.5,1,0}},{'throat',vol=.8,hz={0,26,.35,62,.6,44,1,24},open=.12,mouth={0,rope},damp=.5,bright=.5,rough=.4,env={0,0,.2,1,.7,.7,1,0}},bubbles{vol=.5,rate={0,26,1,9},hz={240,700}}},
    hurt={rate=8000,len=.32,{'air',hz={0,700,.2,1700,1,420},wide=1,env=cry},{'throat',hz={0,70,.3,128,1,46},open=.14,mouth={0,rope},damp=.5,bright=.5,rough=.4,env=cry}},
    blow={rate=8000,len=.75,{'throat',hz={0,28,.65,104,1,60},open=.12,mouth={0,rope},damp=.5,bright=.5,rough=.4,env=rise},{'air',vol=.9,hz={0,240,.7,1500,1,500},wide=1,env=rise}},
    fall={rate=8000,len=1.1,{'throat',hz={0,92,.3,46,1,14},open=.12,mouth={0,rope},damp=.5,bright=.5,rough=.5,env=cry},{'air',at=.3,len=.5,hz={0,1500,1,320},wide=1.3,env={0,0,.05,1,.3,.5,1,0}},bubbles{at=.4,vol=.6,rate={0,30,1,6},hz={220,760},tune={0,1.2,1,.6}}}}
  -- The black head hums below the water. Two tones that are nearly the same beat slowly.
  local hum={.7,1,.85,.7}
  -- cries.lua has the sounds of the family deep, so the head has a name of its own.
  families.blackhead={size=5,loud=1.2,
    call={rate=8000,len=1.8,tail=.4,wet=.8,far=34,{'throat',tones=hum,hz={0,52,.25,78,.7,71,1,44},mouth={0,'m',.3,'u',.6,'o',1,'m'},long=2,damp=.9,bright=.4,rough=.06,breath=.08,shake={2.2,.015},drive=2.4,env={0,0,.25,1,.7,.85,1,0}},{'throat',vol=.8,tones=hum,hz={0,54.5,.25,81,.7,74,1,45.5},mouth={0,'m',.3,'u',.6,'o',1,'m'},long=2,damp=.9,bright=.4,shake={1.7,.02},drive=2.4,env={0,0,.3,1,.7,.8,1,0}},{'air',vol=.55,hz={0,260,.4,760,1,280},wide=.4,env={0,0,.4,1,1,0}},bubbles{at=.9,vol=.3,rate={0,7,1,16},hz={190,480}}},
    hurt={rate=8000,len=.5,tail=.15,wet=.7,{'throat',tones=hum,hz={0,104,.25,150,1,70},mouth={0,'u',.3,'o',1,'u'},long=1.9,damp=.9,bright=.5,rough=.15,breath=.15,drive=2.4,env=cry},{'air',vol=.6,hz={0,500,.2,1300,1,380},wide=.5,env=cry}},
    blow={rate=8000,len=1,tail=.15,wet=.7,{'throat',tones=hum,hz={0,46,.65,98,1,58},mouth={0,'m',.4,'u',.7,'o',1,'u'},long=2,damp=.9,bright=.4,rough=.1,breath=.12,drive=2.4,env=rise},{'air',vol=.7,hz={0,240,.65,1200,1,460},wide=.5,env=rise}},
    fall={rate=8000,len=1.7,tail=.35,wet=.8,{'throat',tones=hum,hz={0,128,.12,112,.6,64,1,34},mouth={0,'o',.4,'u',1,'m'},long=2,damp=.9,bright=.4,rough={0,.1,1,.3},breath=.1,shake={2.4,{0,.01,1,.06}},drive=2.4,env=cry},bubbles{at=.5,vol=.5,rate={0,28,1,5},hz={180,620},tune={0,1.2,1,.6}}}}
  -- The kraken bellows below a scream, and its beak claps.
  local beak={1,1,2.4,.7,4.1,.3}
  families.kraken={size=5,loud=1.35,
    call={rate=8000,len=1.85,tail=.4,far=40,{'throat',hz={0,36,.15,60,.4,88,.7,70,1,32},mouth={0,'u',.3,'a',.7,'o',1,'u'},long=2,damp=1,bright=.6,rough=.45,half=.4,breath=.5,flutter={{0,12,.4,19,1,9},{0,.6,.4,.3,1,.8}},drive=2.8,env={0,0,.12,.8,.4,1,.75,.7,1,0}},{'throat',at=.35,len=1.2,vol=.5,hz={0,230,.3,470,.7,400,1,200},mouth={0,'o',.3,'a',1,'o'},long=1.3,open=.45,bright=.8,rough=.55,breath=.9,flutter={41,.5},env={0,0,.25,1,.7,.7,1,0}},{'knock',vol=.7,count=2,rate=7,hz={620,720},fall=.02,over=beak,snap=1.6}},
    hurt={rate=11025,len=.5,{'throat',hz={0,74,.2,112,1,52},mouth={0,'o',.3,'a',1,'o'},long=2,bright=.6,rough=.5,half=.35,breath=.6,drive=2.6,env=cry},{'throat',vol=.7,hz={0,330,.2,560,1,250},mouth={0,'a',1,'o'},long=1.3,open=.45,rough=.55,breath=.9,flutter={44,.5},env=cry}},
    blow={rate=8000,len=1,tail=.1,{'throat',hz={0,38,.6,86,1,48},mouth={0,'u',.5,'a',1,'o'},long=2,bright=.6,rough=.45,half=.4,breath=.6,flutter={20,.4},drive=2.8,env=rise},{'knock',vol=.8,rate={0,5,.7,13,1,3},hz={600,760},fall=.02,over=beak,snap=1.6,loose=.3,env={0,.3,.7,1,1,.5}}},
    fall={rate=8000,len=1.9,tail=.35,{'throat',hz={0,104,.1,90,.5,54,1,22},mouth={0,'a',.35,'o',1,'m'},long=2,rough={0,.4,1,.6},half=.4,breath=.6,flutter={{0,18,1,7},{0,.2,1,.85}},drive=2.6,env=cry},{'throat',len=1,vol=.5,hz={0,520,.1,440,1,150},mouth={0,'a',1,'o'},long=1.3,open=.45,rough=.55,breath=.9,flutter={36,.6},env=cry},bubbles{at=.8,vol=.5,rate={0,30,1,6},hz={180,700},tune={0,1.2,1,.6}}}}
  -- The Nokk neighs with water in its throat, and the lake gives the sound back.
  local nose={430,1500,2100,3000,3900}
  families.nokk={size=3,loud=.9,
    call={rate=8000,len=1.35,tail=.45,wet=1,far=30,{'throat',hz={0,330,.12,410,.4,520,.7,480,1,270},mouth={0,nose,.7,nose,1,'o'},open=.45,bright=.9,rough={0,.05,1,.25},breath=.2,shake={6.2,{0,0,.3,.02,.6,.06,1,.09}},flutter={6.2,{0,0,.4,.3,1,.85}},env={0,0,.08,.9,.5,1,1,0}},bubbles{vol=.55,rate={0,12,.6,24,1,30},hz={260,900},env={0,.2,.5,.6,1,1}}},
    hurt={rate=11025,len=.34,{'throat',hz={0,620,.2,1040,.6,900,1,480},mouth={0,nose,1,'e'},open=.45,bright=.9,rough=.25,breath=.3,env=cry},bubbles{vol=.5,rate=28,hz={420,1100}}},
    blow={rate=11025,len=.55,{'air',hz={0,500,.3,1200,1,380},wide=1.5,flutter={{0,26,1,14},{0,.6,1,.95}},env={0,0,.08,1,.4,.8,1,0}},bubbles{vol=.8,rate={0,34,1,14},hz={240,800}}},
    fall={rate=8000,len=1.3,tail=.4,wet=1,{'throat',hz={0,600,.15,560,.55,350,1,140},mouth={0,nose,.5,'o',1,'u'},open=.45,bright=.85,rough={0,.1,1,.4},breath={0,.2,1,.6},shake={6,{0,.03,1,.12}},flutter={6,{0,.2,1,.9}},env=cry},bubbles{at=.35,vol=.8,rate={0,34,1,6},hz={200,820},tune={0,1.2,1,.55}}}}
end

-- Rules -----------------------------------------------------------------------------
-- G.sea helps each creature with a wet look. The way of such a creature is: hide, rise, blows, sink.
-- A creature below the water is calm and nobody aims at it, but its own code must keep it still.
-- A blow, a grip and a pull can land on a ship. Their option ship is a ship of ship.lua, and the rules here measure it.
-- From then on, the body knows this ship until it hides, so the next calls do not need the option. Its hands lie on the hull at rest.
-- Without a ship, deck is the height of a deck above the water in pixels of the screen, such as 17, side is the way from the body
-- to the side of the deck in pixels of the ground, and turn is the angle between this way and the way straight through the side.
-- Without side, the normal way of the body counts.
local TILE=16*sqrt(2)      -- The length of one tile on the ground, in pixels.
local TALL=cos(pi/6)       -- One unit of the model is this many pixels high on the screen.
local HIGH=32              -- The highest deck of a ship above the water in pixels, at its stern.
local OVER=12.5            -- No point of a ship is farther than this in front of a body at its side, in the units of e.depth.
function P.game(G)
  local World,Cast=require 'world',require 'cast'
  local rnd=math.random
  local sea={}
  G.sea=sea
  -- Return the measures of a wet body, or nil for another creature. In the rules test, a look is only a name.
  local function body(e)
    local l=e.look
    if type(l)=='table' then return l.m and l.m.wet and l.m or nil end
    local c=type(l)=='string' and Cast[l]
    return c and (c.model=='arm' or c.model=='dome') and P.bodies[c.o.form or 'arm'] or nil
  end
  sea.body=body
  -- The size of a look. A champion is larger than its kind, and each measure of its body grows with it.
  local function scale(e)
    local l=e.look
    if type(l)=='table' then return l.size or 1 end
    local c=Cast[l]
    return c and c.o.k or 1
  end
  -- Return the present movement, its time and the moment of its blow.
  local function acting(m)
    if (m.pose or 0)>0 and m.poseId then return m.poseId,m.poseT-m.pose,m.poseAt end
    return m.hold
  end
  local spray,rain,wake={up=95,life=.8,size=2,fall=190},{up=30,life=.45,size=2,fall=150},{up=9,life=.9,size=2,fall=14}
  local function drops(x,y,power)
    local z=World.z(x,y)
    G.burst(x,y,z,floor(8+9*power),214,236,244,1.1+.9*power,spray) G.burst(x,y,z,floor(5+5*power),120,176,190,.8+.7*power,rain)
  end
  -- Water flies up at a place. power 1 is the hand of the black head, and 2 is the head of the kraken.
  function sea.splash(x,y,power)
    drops(x,y,power)
    G.sound('splash',{x=x,y=y})
    G.shake=max(G.shake,min(.7,.22*power))
  end
  -- Measure a ship in front of a body. Return the height of its deck, the way to its side and the turn of this side,
  -- or nil when the ship is not in front of the body or not in its reach.
  -- The hull has the functions beam and floorAt of ship.lua: half of its width and the height of its deck at a place.
  local function measure(m,s)
    if s.sunk or s.gone then return end
    local hull=s.hull or require 'ship'
    -- The place and the front of the body in the axes of the ship: u goes to the bow and v to the port side.
    -- The hull is in units, and a unit of a small ship is shorter than a tile.
    local z=s.k or 1
    local dx,dy=(m.x-s.x)/z,(m.y-s.y)/z
    local u,v,a,b=dx*s.fx+dy*s.fy,dx*s.fy-dy*s.fx,m.fx*s.fx+m.fy*s.fy,m.fx*s.fy-m.fy*s.fx
    local t,p,q,ends=0,u,v,false
    local wide,far=body(m).ring*scale(m)/z,((body(m).side or 14)+20)*scale(m)/TILE/z
    while abs(p)>4.5 or abs(q)>hull.beam(p) do
      ends=abs(p)>4.5
      t=t+.04
      if t>far then return end
      p,q=u+a*t,v+b*t
    end
    -- The way straight through the side. The hull gets narrow at the bow, so its side turns there.
    -- The whole width of the body counts, but not the tip of the bow in front of a wide body.
    local low,high=max(-4.5,p-wide),min(p+wide,max(3,p+.3))
    local c,d=(hull.beam(high)-hull.beam(low))/(high-low),q<0 and 1 or -1
    if ends then c,d=p<0 and 1 or -1,0
    elseif wide<1.2 then
      -- The hull is a curve, but its side is a straight line for the painter. For an arm behind the ship, this line goes through
      -- the place where the viewer looks over the rail at its foot. e and g are the way to the viewer.
      local e,g=(s.fx+s.fy)*.028,(s.fy-s.fx)*.028
      local r,w=u,v
      if v*g<0 then
        while abs(r)<4.5 and abs(w)>hull.beam(r) do r,w=r+e,w+g end
        -- When the viewer sees the foot past the end of the ship, the ship hides nothing.
        if abs(r)>=4.5 then c=v<0 and -g/e or g/e elseif abs(r-p)>.3 then c=(abs(w)-abs(q))/(r-p) end
      end
    end
    local x,y=c*s.fx+d*s.fy,c*s.fy-d*s.fx
    return hull.floorAt(p+a*.8,q+b*.8)*z,t*TILE*z,max(-.75,min(.75,atan2(m.fx*y-m.fy*x,m.fx*x+m.fy*y)))
  end
  -- Return the same measures in a table with the fields deck, side and turn, or nil.
  function sea.beside(m,s) local deck,side,turn=measure(m,s) return deck and {deck=deck,side=side,turn=turn} or nil end
  -- Turn the height of a deck and the way to a side from pixels into units of the model.
  -- A body that is a little too near to the ship or too far from it reaches over the rail as well as it can.
  local function units(m,deck,side)
    local k,usual=scale(m),body(m).side
    return min(deck,HIGH)/TALL/k,max(usual-10,min(usual+14,side and side/k or usual))
  end
  -- Tell the figure where the ship is. way is the way to a mast or to a person in units of the model.
  -- The water horse never fights a ship, so it gets no deck.
  local none={}
  -- The hold of a figure on the ship. An arm has no hands, so it needs no new pictures for it.
  local function hold(m) return body(m).ring>1 and m.hug or 0 end
  local function tell(m,way,o)
    o=o or none
    local able=body(m).side
    local s=able and (o.ship or not o.deck and m.beside) or nil
    local deck,side,turn=o.deck,o.side,o.turn
    m.hug=s and m.hug or 0
    if s then
      -- Above the water, a body takes hold of a new ship slowly. Below the water, nobody sees it.
      if select(4,P.given(m.extra))==0 then m.hug=acting(m)=='under' and 1 or 0 end
      deck,side,turn=measure(m,s)
      m.near,m.hugT=deck~=nil,.125
    end
    m.beside=s
    if able and deck then
      deck,side=units(m,deck,side)
      m.extra=P.pack(way,deck,o.left,side,turn,hold(m))
    else m.extra=(way or o.left) and P.pack(way,0,o.left) or nil end
  end
  -- A body measures the ship beside it again 8 times a second, because both of them can move and turn.
  -- It takes hold of the ship in .8 seconds and lets go in .4 seconds. idle is true while it has no movement and no blow.
  local function keep(m,idle,dt)
    local way,deck,left,side,turn=P.given(m.extra)
    if idle then way,left=0,false end
    m.hugT=m.hugT-dt
    if m.hugT<=0 then
      m.hugT=.125
      local a,b,c=measure(m,m.beside)
      m.near=a~=nil
      if a and side>0 then
        -- Small steps, so that the hands do not jump when the ship moves or when the deck gets higher.
        a,b=units(m,a,b)
        deck,side,turn=deck+max(-3,min(3,a-deck)),side+max(-3,min(3,b-side)),turn+max(-.1,min(.1,c-turn))
      elseif a and idle then
        -- A ship that comes near in the middle of a blow waits, because the blow is already on its way to the water.
        deck,side=units(m,a,b) turn,m.hug=c,0
      end
    end
    if side>0 then
      m.hug=max(0,min(1,m.hug+(m.near and 1.25 or -2.5)*dt))
      if idle and not m.near and m.hug==0 then deck,side,turn=0,0,nil end
    end
    m.extra=(left or way+deck+side>0) and P.pack(way,deck,left,side,side>0 and turn or nil,hold(m)) or nil
  end
  -- The body waits below the water.
  function sea.hide(m) m.hold,m.pose='under',0 end
  -- It comes up in time seconds. o is the same as for a blow, so the body can know the ship beside it from the start.
  function sea.rise(m,time,o)
    tell(m,nil,o)
    m.hold=nil
    G.act(m,'burst',time or 1.5)
    sea.splash(m.x,m.y,body(m).power)
  end
  -- It goes down in time seconds and waits below the water.
  function sea.sink(m,time) m.hold='under' G.act(m,'sink',time or 1.5) end
  -- The hand, the crown or the arm goes up and stays there, so the player sees the blow before it falls. o is the same as for the blow.
  function sea.raise(m,o) tell(m,nil,o) m.hold='raise' end
  -- The heavy blow, or the wide one with o.act='sweep'. at is the second of the hit. With o.ship or o.deck it lands on a ship,
  -- and with o.left the black head takes its left hand. After sea.raise it starts from above, so the hand does not dip first.
  function sea.strike(m,time,at,o)
    local act,up=o and o.act or 'heavy',acting(m)=='raise'
    if o or not up then tell(m,nil,o) end
    up=up and act=='heavy' and 1.25*at or 0
    m.hold=nil
    G.act(m,act,time+up,at+up)
    m.pose=time
  end
  -- Return the form, the place and the measures of the mark for a blow, such as G.mark(G.sea.mark(m,'heavy',{time=1.2,dmg=30})).
  -- The mark covers the ground that the figure hits. act is heavy or sweep, and bite is the light blow of the kraken and of the water horse.
  function sea.mark(m,act,o)
    o=o or {}
    local q,k=body(m).marks[act or 'heavy'],scale(m)/TILE
    local form,x,y=q[1],m.x,m.y
    o.source,o.kind,o.dx,o.dy,o.r=m,o.kind or 'water',m.fx,m.fy,q[2]*k
    if form=='circle' then
      local a,b=q[3]*k,(o.left and -1 or 1)*q[4]*k
      x,y=x+m.fx*a-m.fy*b,y+m.fy*a+m.fx*b
    else o.half=form=='line' and q[3]*k or q[3] end
    return form,x,y,o
  end
  -- Return true while the body is below the water.
  function sea.deep(m)
    local act,t=acting(m)
    if act=='sink' then return t>m.poseT*.75 end
    return act=='under' or act=='burst' and t<m.poseT*.1
  end
  -- An arm reaches for a place. o can name a ship. Return false when the place is too far for it.
  local function reach(m,x,y,hold,o)
    local way=sqrt((x-m.x)^2+(y-m.y)^2)*TILE/scale(m)
    if way>P.far+4 then return false end
    G.face(m,x,y)
    tell(m,max(P.near,way),o)
    m.hold=hold
    return true
  end
  -- An arm winds around the mast at a place. sea.free lets go.
  function sea.wrap(m,x,y,o) return reach(m,x,y,'grab',o) end
  -- An arm takes the person at a place and holds him high above the water. sea.held returns the place of his feet and their height for e.air.
  function sea.lift(m,x,y,o) return reach(m,x,y,'lift',o) end
  function sea.held(m)
    local d,z=P.held(m.extra)
    local k=scale(m)
    d=d*k/TILE
    return m.x+m.fx*d,m.y+m.fy*d,z*k*TALL-13
  end
  -- A head holds the rail of a ship and pulls. Without a ship, it holds a rail of the normal height.
  local normal={deck=17}
  function sea.pull(m,o) tell(m,nil,o or not m.beside and normal or nil) m.hold='grab' end
  -- An arm or a head lets go of what it holds.
  function sea.free(m) if m.hold=='grab' or m.hold=='lift' then m.hold=nil end end

  G.on('spawn',function(m)
    local q=body(m)
    if not q then return end
    m.shadow=nil
    -- The ring of a target lies around the foam.
    if m.broad then m.broad=q.ring*scale(m) end
    if m.def.voice==nil then m.def.voice=q.voice end
  end)
  -- The ring of a champion lies around the foam too.
  G.on('champion',function(m)
    local q=body(m)
    if not q then return end
    m.halo=q.ring*scale(m)
    if m.broad then m.broad=m.halo end
  end)
  -- Return how far a picture reaches over the ground in front of it, in the units of e.depth.
  local function over(m,q)
    local p=m.figure and m.figure.pose
    if not p then return 0 end
    local act=p.act
    local way,_,_,ship,turn=P.given(m.extra)
    local grip=act=='grab' or act=='lift'
    local c=(m.fx+m.fy)/sqrt(2)
    if ship>0 then
      -- A body behind the ship stays behind it until it reaches over the rail. From there, its picture lies on top of the whole ship.
      -- A body beside the ship or in front of it lies on top all the time, because the bow can be nearer to the viewer than its root.
      local all=(grip or act=='raise') and p.k or p.wind+p.hit+p.follow
      return (c*cos(turn)-(m.fy-m.fx)/sqrt(2)*sin(turn)<.5 or all>=q.board) and OVER or 0
    end
    if grip and p.k>0 or p.hit+p.follow>0 then return max(0,c)*((grip and way>0 and way or q.reach)+4)*scale(m)*sqrt(2)/TILE end
    return 0
  end
  G.on('update',function(dt)
    local work=false
    for _,m in ipairs(G.mobs) do
      local q=not m.dead and body(m)
      if q then
        work=true
        -- A hard hit does not stop the way up or down. Without this, the body jumps to its normal height.
        if m.poseId=='flinch' and (m.pose or 0)>0 and m.way then
          m.poseId,m.pose,m.poseT,m.poseAt=m.way,max(.01,m.wayT-dt),m.wayAll,nil
        end
        local act,t,at=acting(m)
        if act=='burst' or act=='sink' then m.way,m.wayT,m.wayAll=act,m.pose,m.poseT else m.way=nil end
        local deep=sea.deep(m)
        if deep~=(m.deep or false) then
          m.deep=deep
          if deep then m.above,m.side,m.angry,m.target=m.side,'calm',nil,nil if G.target==m then G.target=nil end
          else m.side=m.above or m.side end
        end
        local power=q.power
        if act=='burst' and t<m.poseT*.45 and rnd()<dt*30*power then
          -- Drops run off a body that comes up.
          local a,r=rnd()*TAU,rnd()*power*.9
          G.burst(m.x+cos(a)*r,m.y+sin(a)*r,m.z+14+rnd()*24*power,1,214,236,244,.5,rain)
        elseif act=='heavy' and at and t>=at and t-dt<at and select(2,P.given(m.extra))==0 then
          -- The blow meets the water. An arm meets it along a line.
          local r=q.reach*scale(m)/TILE
          if q.marks.heavy[1]=='line' then for i=1,2 do drops(m.x+m.fx*r*i/3,m.y+m.fy*r*i/3,.5) end end
          sea.splash(m.x+m.fx*r,m.y+m.fy*r,power)
        elseif not deep and (m.moving or 0)>0 and rnd()<dt*9*power then
          -- Foam stays behind a body that swims.
          local a,r=(rnd()-.5)*power,.5+power*.6
          G.burst(m.x-m.fx*r-m.fy*a,m.y-m.fy*r+m.fx*a,m.z+1,1,206,232,238,.25,wake)
        end
        -- The figure needs the place of a mast or of a deck until the arm is back.
        local p=m.figure and m.figure.pose
        local idle=not act and not (p and (p.act or p.wind+p.hit+p.follow>0))
        if act=='under' then m.beside,m.extra=nil,nil elseif m.beside then keep(m,idle,dt) elseif idle then m.extra=nil end
        local far=over(m,q)
        m.depth2=far>0 and m.x+m.y+far or nil
      end
    end
    -- A large body falls slowly on the water.
    for _,b in ipairs(G.bodies) do
      if b.age and b.age<.56 and body(b) then
        work=true
        local p=not b.falls and b.figure and b.figure.pose
        b.falls=true
        if p and (p.act=='burst' or p.act=='sink') then
          -- A body that dies on its way up or down falls from its present height. Without this, it jumps up first.
          local high=max(0,min(1,p.act=='burst' and (p.u-.04)/.22 or (.74-p.u)/.42))
          b.age=.38*(min(1,4-4*high)*(1.05-.6*high))^.55
          -- A body that is already low makes no splash.
          b.wetted=b.age>.3
        end
        -- A body can appear after the time of this step went by, so its age is still 0.
        b.age=max(0,b.age-dt*.68)
        -- The body meets the water. An arm falls to its back.
        if b.age>.24 and not b.wetted then
          local q=body(b)
          local r=q.marks.heavy[1]=='line' and 1.6*scale(b) or 0
          b.wetted=true
          sea.splash(b.x-b.fx*r,b.y-b.fy*r,.7*q.power)
        end
      end
    end
    return work
  end,0.1)
  G.on('scene',function(scene,draw)
    local hero,near=G.hero,false
    for k=1,2 do for _,e in ipairs(k==1 and G.mobs or G.bodies) do
      local q=e.figure and body(e)
      if q and draw.visible(e) then
        near=true
        local act,t=acting(e)
        if k==1 and q.glow and scene.lampPower>0 and not e.deep and (act~='burst' or t>e.poseT*.4) then
          local k=scale(e)
          draw.lamp(e.x+e.fx*q.eye*k/TILE,e.y+e.fy*q.eye*k/TILE,(e.z or 0)+q.high*k,q.glow)
        end
      end
    end end
    -- A large body can stand in front of a boat, so the hero in it shows through.
    if near and hero.boat and scene.inside==0 then scene.hero=hero end
    return near
  end,0.1)
end

-- A scene for scripts/measure-thornkeep.sh: all bodies of this pack move around a boat.
function P.trial(T)
  T.scene('kraken','the kraken, 6 arms, the black head and the water horse around a boat',function()
    local G,X=require 'game',require 'data'
    local h=T.go(500.5,420.5)
    h.boat,h.x,h.y=true,500,420
    T.alone() T.hour(12) T.weather 'clear'
    X.creatures.sea_trial={id='sea_trial',name='Trial of the water',hp=1e6,lo=1,hi=1,ar=0,speed=0,time=1.5,reach=1,sight=1,gold=0,side='prey',size=4,swim=true,xp=0,look='kraken_arm',update=function() return true end}
    local list={}
    for i,q in ipairs{{'kraken_head',-3.7,-3.7},{'kraken_arm',-4.3,.4},{'kraken_arm',.4,-4.3},{'sea_horror',2.4,-1.4},{'kraken_arm',-1.8,2.4},{'kraken_arm',4.2,1.4},{'sea_horror',1.4,4.2},{'black_head',4.6,-3.4},{'water_horse_head',-2.6,5.4}} do
      local m=G.spawn('sea_trial',h.x+q[2],h.y+q[3],{look=G.look(q[1])})
      G.face(m,h.x,h.y)
      list[i]=m
    end
    -- The bodies take turns, so blows, cries and holds show at the same time.
    local acts={'heavy','roar','sweep','flinch','burst'}
    return function(t)
      for i,m in ipairs(list) do
        if (m.pose or 0)<=0 then
          local k=(floor(t)+i)%7+1
          if k==6 then G.sea.raise(m) elseif k==7 then m.hold='grab' else m.hold=nil G.act(m,acts[k],1.5,k%2==1 and k<5 and .7 or nil) end
        end
      end
    end
  end)
end
return P

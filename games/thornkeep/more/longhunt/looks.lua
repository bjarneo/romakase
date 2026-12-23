-- The figures of the rare creatures. Each one is a large animal of its land with a part that no other animal has.
-- The field rare of a look names that part. The body plans of the other packs build the animal, and then the part comes onto its nodes.
local L={sting=24,body=1}     -- The first node of the tail of a scorpion, and the body of a dragon.
local sin,cos,pi,max,min,abs=math.sin,math.cos,math.pi,math.max,math.min,math.abs
function L.models(M,kit)
  local Rig=kit.Rig
  local limb,ball,egg,dot=Rig.limb,Rig.ball,Rig.egg,Rig.dot
  -- The nodes of the plan beast.
  local TRUNK,RUMP,FRONT,NECK,SKULL,JAW=1,2,3,4,5,7
  local decor={}
  -- A branch through the points of a list. Each second joint has a thorn.
  local function briar(s,p,r,c,thorn)
    for i=1,#p-1 do
      local a,b=p[i],p[i+1]
      limb(s,a[1],a[2],a[3],b[1],b[2],b[3],r*(1-.1*i),r*(.9-.1*i),c)
      local x,y,z=(a[1]+b[1])/2,(a[2]+b[2])/2,(a[3]+b[3])/2
      limb(s,x,y,z,x-(i%2==0 and -.6 or .6),y+(y<0 and -1 or 1)*1.1,z+1.7,r*.55,.1,thorn)
    end
  end
  -- A rose with a light heart.
  local function rose(s,x,y,z,r,c) ball(s,x,y,z,r,c) egg(s,x+.2,y,z+r*.45,r*.62,r*.62,r*.5,0xffc6cc) end
  function decor.bramble(s,o,m)
    local R,g,g2,t,red=m.R,0x4f6b2c,0x7a9a3c,0xe9d9a6,0xd83a54
    -- Four branches grow over the back from side to side, and one runs along it.
    for i=0,3 do
      local n=i<2 and FRONT or RUMP
      s.node=n
      local x=(i%2-.4)*R*.95
      local h=R*(1.12+.12*(i%2))
      briar(s,{{x-.6,-R*1.02,-R*.1},{x,-R*.86,h*.72},{x+.6,-R*.2,h*1.22},{x,R*.42,h*1.12},{x-.5,R*.98,R*.2}},.78,i%2==0 and g or 0x5f4a30,t)
      for d=-1,1,2 do egg(s,x+.7,d*R*.66,h*.98,1.25,1.05,.6,g2) end
      rose(s,x+.3,(i%2==0 and -1 or 1)*R*.46,h*1.18,1.35,red)
    end
    s.node=TRUNK briar(s,{{-m.L*.6,-.6,R*1.04},{-m.L*.2,.8,R*1.34},{m.L*.24,-.7,R*1.3},{m.L*.62,.4,R*1.12}},.85,g,t) rose(s,0,1.3,R*1.42,1.5,0xf0607a)
    -- A crown of thorns between the ears.
    s.node=SKULL
    local h=m.hr
    briar(s,{{-h*.3,-h*.8,h*.5},{h*.2,-h*.4,h*1.08},{h*.25,h*.4,h*1.1},{-h*.3,h*.85,h*.5}},.6,0x5f4a30,t) rose(s,h*.1,0,h*1.2,1.2,red)
  end
  -- Ice stands on the shoulders and hangs at the sides.
  function decor.hoar(s,o,m)
    local R=m.R
    for i=0,6 do
      s.node=i<4 and FRONT or RUMP
      local j=i<4 and i or i-4
      local x,y=(1.1-j*.75)*R*.55,(i%2*2-1)*R*(.2+.1*(i%3))
      local l=R*(i<4 and 1.05-.1*j or .6)
      limb(s,x,y,R*.9,x-l*.55,y*1.5,R*.9+l,R*.24,.12,i%2==0 and 0xbfe8ff or 0x8fcdf4,true)
    end
    for d=-1,1,2 do for i=0,2 do s.node=i==2 and RUMP or FRONT local x=(i==1 and -.6 or i==0 and .3 or 0)*R limb(s,x,d*R*.96,-R*.1,x-.4,d*R*1.06,-R*(.75+.15*(i%2)),R*.13,.1,0xd8f4ff) end end
    s.node=SKULL
    local h=m.hr
    for d=-1,1,2 do limb(s,h*.9,d*h*.5,-h*.3,h*.8,d*h*.62,-h*1.15,h*.13,.08,0xd8f4ff) limb(s,h*.2,d*h*.46,h*.8,-h*.3,d*h*.7,h*1.5,h*.17,.1,0xbfe8ff,true) end
  end
  -- Red coals in black fur, and smoke that stays behind it.
  function decor.soot(s,o,m)
    local R=m.R
    for i=0,8 do
      s.node=i<5 and FRONT or RUMP
      local a=(i%5-2)*.62
      local x=(i%3-1)*R*.6
      egg(s,x,sin(a)*R*.98,cos(a)*R*.96+R*.06,R*.2,R*.16,R*.13,i%2==0 and 0xff7a24 or 0xffc04a,true)
    end
    s.node=JAW for d=-1,1,2 do ball(s,m.hr*.7,d*m.hr*.3,m.hr*.1,m.hr*.17,0xffb03a,true) end
    s.node=NECK for i=0,2 do ball(s,-2.2-i*.9,(i%2-.5)*1.6,4.2+i*1.2,1.5-.25*i,0x5a5258) end
  end
  -- Long white whiskers, tufts at the ears and moss on an old back.
  function decor.whisker(s,o,m)
    local h,R=m.hr,m.R
    s.node=SKULL
    for d=-1,1,2 do
      -- Each whisker goes out and then hangs down.
      for i=0,1 do
        local x,y,z=h*(1.05-.2*i),d*h*(1.02-.08*i),-h*(.05+.26*i)
        limb(s,h*1.15,d*h*.42,-h*(.2+.12*i),x,y,z,h*.06,h*.05,0xf4f4f8) limb(s,x,y,z,x-h*.3,d*h*(1.1-.1*i),z-h*(.42+.1*i),h*.05,h*.025,0xe8e8ee)
      end
      limb(s,-h*.22,d*h*.72,h*1,-h*.5,d*h*.9,h*1.85,h*.17,.08,0x33303a)
      limb(s,h*.5,d*h*.7,-h*.3,-h*.1,d*h*.98,-h*1.05,h*.32,h*.1,0xe4e6ec)
    end
    limb(s,h*1.02,h*.18,h*.75,h*1.02,h*.7,h*.1,h*.09,h*.06,0xe8a0a0)
    for i=0,5 do s.node=i<3 and FRONT or RUMP egg(s,(i%3-1)*R*.62,(i%2-.5)*R*.7,R*.98,R*.34,R*.3,R*.17,i%2==0 and 0x6f8f3e or 0x8fae52) end
  end
  -- Each point of the antlers has thorns, and red leaves hang from them.
  function decor.antler(s,o,m)
    local h,k=m.hr,o.hornk or 1
    s.node=SKULL
    for d=-1,1,2 do
      briar(s,{{-.4*k,d*k,h*.7},{-2.6*k,d*3.8*k,h*.7+4.6*k},{-3*k,d*6.6*k,h*.7+8*k},{0,d*8*k,h*.7+11.6*k}},.62,0x5a7a34,0xf4e8c4)
      briar(s,{{-2.4*k,d*3.4*k,h*.7+4.2*k},{1.8*k,d*5.4*k,h*.7+7.4*k},{3.6*k,d*5*k,h*.7+9.6*k}},.55,0x5a7a34,0xf4e8c4)
      egg(s,-2.7*k,d*5*k,h*.7+6.6*k,1.3,1,.6,0xc8383e) egg(s,-1*k,d*7.6*k,h*.7+10.4*k,1.2,1,.6,0xe05a3a) egg(s,1.6*k,d*5*k,h*.7+7.6*k,1.1,1,.5,0xc8383e)
      ball(s,-1.6*k,d*2.6*k,h*.7+2.6*k,.8,0xff7a5a)
    end
    s.node=FRONT for i=0,3 do local a=(i-1.5)*.8 briar(s,{{1.6,sin(a)*m.R*.95,cos(a)*m.R+.2},{0,sin(a+.2)*m.R*1.12,cos(a+.2)*m.R+.4},{-1.8,sin(a+.3)*m.R,cos(a+.3)*m.R}},.42,0x5a7a34,0xf4e8c4) end
  end
  -- The ridge lizard that eats ore: hot teeth, lumps of ore on the head and drops of slag at the jaw.
  function decor.slag(s,o,m)
    s.node=5
    for d=-1,1,2 do for i=0,2 do limb(s,5.4-i*1.3,d*(.75+.2*i),-1.3,5.5-i*1.3,d*(.85+.22*i),-2.9+.3*i,.45,.12,0xffd45a,true) end end
    for i=0,4 do egg(s,-1.6+i%3*1.3,(i%2-.5)*2.6,4.2+(i%3==1 and .8 or 0),1.15,1,1,({0xd8783a,0x9ab4cc,0xffb040})[i%3+1],i%3==2) end
    s.node=6 egg(s,3,0,.5,2.2,.9,.45,0xff8a2a,true) for d=-1,1,2 do limb(s,3.8,d*.7,.2,3.9,d*.75,1.5,.4,.1,0xffd45a,true) end
    s.node=1 for i=0,4 do egg(s,-2+i*2.6,(i%2-.5)*4.4,2+(i%2),1,.8,.8,i%2==0 and 0xffa030 or 0xd8783a,i%2==0) end
    s.node=2 for i=0,2 do ball(s,-2+i*1.7,(i%2-.5)*4,2.4,.95,0xffa030,true) end
  end
  -- The mother of the frogs carries her eggs on her back. Each egg has a small light, and one of the children looks out.
  function decor.brood(s,o,m)
    s.node=1
    for i=0,10 do
      local a,r=i*2.4,.9+i%4*1.25
      local x,y=-3.4+cos(a)*r*1.05,sin(a)*r
      local z=4.4-.14*r*r
      ball(s,x,y,z,1.5-.08*(i%3),i%2==0 and 0xe2f0a0 or 0xc4dc78,i%3==0) ball(s,x+.35,y,z+.7,.62,0x28401c)
    end
    for d=-1,1,2 do ball(s,-1.2+d*.1,d*1.05,6.3,.75,0xffc040,true) end egg(s,-1.6,0,5.4,1.9,1.7,1.2,0x86bc48)
    s.node=2 for i=0,3 do egg(s,3.4+i%2*2,(i-1.5)*1.9,2.4,1.1,.9,.5,0x6f8f3e) end
  end
  -- A tail of glass. The light goes through it and breaks.
  function decor.glass(s,o,m)
    for i=0,6 do s.node=L.sting+i
      egg(s,1.8,0,.4,2.5-i*.05,1.8-i*.07,1.85-i*.06,({0x9ff0ee,0xc8fbff,0x7fd8ea})[i%3+1],true)
      if i<6 then limb(s,1.2,0,1.2,-.6,0,3.7-.2*i,.75,.1,0xe8ffff,true) end
    end
    s.node=L.sting+6 limb(s,3.4,0,.4,6.6,0,-1.4,1.25,.6,0xeaffff,true) limb(s,6.6,0,-1.4,7.6,0,-4.2,.6,.1,0xffffff,true)
  end
  -- A thief among the birds: a ring at its leg, a chain around its neck and a coin in its beak.
  function decor.thief(s,o,m)
    s.node=2 egg(s,4.4,0,-1.1,.35,1.15,1.15,0xffd84a) limb(s,-.4,0,2,-2.6,.6,4.4,.75,.14,o.tip) limb(s,-.9,.4,1.8,-3.4,1.4,3.2,.7,.14,o.wing) limb(s,-.2,-.5,2,-2.2,-1.2,3.9,.65,.14,o.tip)
    s.node=1 for i=0,8 do local a=i*pi/4.5 ball(s,2.6+.5*cos(a),sin(a)*2.5,.8+cos(a)*2.3,.52,i%3==0 and 0xff5a6a or 0xffd84a) end
    for d=-1,1,2 do limb(s,-1,d*2.2,1,-4.4,d*3,-.6,.9,.14,o.tip) end
  end
  -- A lamp hangs from its forehead, and moths of light sit on its fur.
  function decor.lamp(s,o,m)
    s.node=2
    limb(s,.6,0,2.2,4.4,0,5.2,.42,.34,0x4a3428) limb(s,4.4,0,5.2,6.6,0,3.4,.34,.3,0x4a3428)
    limb(s,6.6,0,3.5,6.6,0,2.4,.8,1.1,0xc08a3a) egg(s,6.6,0,.9,1.55,1.55,1.7,0xffe9a0,true) ball(s,6.9,0,.9,.85,0xffffff,true) egg(s,6.6,0,-.8,1.15,1.15,.35,0xc08a3a)
    for d=-1,1,2 do for i=0,3 do limb(s,1.2+i*.9,d*(1.2+i*.62),2.2+i*.9,1.5+i*.9,d*(2.4+i*.62),2.6+i*.8,.2,.06,0xf4e4c0) end limb(s,.8,d*.9,2,5,d*3.6,5.6,.3,.12,0xf4e4c0) end
    s.node=1
    for i=0,7 do local a=i*pi/4 limb(s,2,sin(a)*2.2,.6+cos(a)*2.3,1,sin(a)*4.2,.7+cos(a)*4,1.15,.2,i%2==0 and 0xf4e4c0 or 0xd8c094) end
    for d=-1,1,2 do ball(s,-1.6,d*2.4,1.6,.8,0xffd060,true) ball(s,-3,d*1.4,2.4,.6,0xffd060,true) end
  end
  -- A back of pearl with the pearls of 100 years, and weed at the edge.
  function decor.pearl(s,o,m)
    for i=0,1 do
      local d=1-2*i
      s.node=72+i
      for j=0,3 do ball(s,-1.2-j*2.9,d*(1.5+j%2*1.7),2.7-j%2*1-j*.15,1.05-.1*(j%2),j%2==0 and 0xfff6fa or 0xf0d8e8,true) end
      egg(s,-4,d*2.2,2,3,1.6,1.1,0xf6e2ee) limb(s,-9,d*4,-1.6,-13,d*4.8,-3.4,.7,.15,0x4f8a52) limb(s,-6,d*5.4,-2,-8,d*7,-3.6,.6,.15,0x6fae62)
    end
    s.node=1 ball(s,1,0,4.8,1.9,0xffffff,true) for d=-1,1,2 do egg(s,-.6,d*3.4,3.3,1.5,1.2,1,0xf6e2ee) end
  end
  -- Broken arrows in an old red back, and a crown of smaller horns.
  function decor.aska(s,o,m)
    s.node=L.body
    for i=0,2 do local d=i%2*2-1 limb(s,2-i*2.6,d*2.6,3,1-i*2.8,d*4.4,7.4,.3,.28,0xb08a5a) for j=-1,1,2 do limb(s,1.1-i*2.8,d*4.2,7,.6-i*2.8+j*.8,d*4.8,8.2,.4,.1,0xf0e8dc) end end
  end
  L.decor=decor
  for _,name in ipairs{'beast','spider','bat','dragon','ridge_lizard','giant_frog','fowl','beetle','hyena'} do
    local plan=M[name]
    if plan then
      local build=plan.build
      plan.build=function(s,o,...)
        build(s,o,...)
        local f=o.rare and decor[o.rare]
        if f and not s.adorned then s.adorned=true f(s,o,s.m) end
      end
    end
  end
end
function L.cast(add,C)
  add('old_bramble','beast',{kind='boar',rare='bramble',c=0x5a4636,belly=0x7a6248,back=0x3f3a26,len=8.4,girth=4.8,leg=4.9,lr=1.5,legs=0x3e2e28,head=3.7,snout=1.85,muzzle=0x8a6a56,disc=0xc88c7c,neck=2.4,neckz=-.3,hump=1.6,crest=0x2c2422,ridge=1.8,fur=.5,tusk=1.5,eye=0xffd040,k=1.62},84,72)
  add('slagtooth','ridge_lizard',{rare='slag',c=0x4c4650,back=0x2e2a34,belly=0x8a6a58,rust=0xd8602a,shin=0x3a3640,web=0x8a3420,web2=0xb8482a,heart=0xffa43a,rib=0x241c22,dome=0x7a7078,domec=0xa89ca0,claw=0x1c161c,eye=0xffe04a,k=1.42},112,92)
  add('mother_murk','giant_frog',{rare='brood',c=0x4f7a48,dark=0x1c2c26,belly=0xd8dca0,web=0x9ab04c,eye=0xff9a3a,tongue=0xe06a88,k=1.95},124,100)
  add('murk_child','giant_frog',{c=0x5f8a4e,dark=0x24382c,belly=0xe0e4a8,web=0xb0c45c,eye=0xffb84a,tongue=0xe06a88,k=.52},40,34)
  add('hoarback','beast',{kind='bear',rare='hoar',c=0xdce8f4,belly=0xb4c8de,len=10,girth=6.2,leg=6.8,lr=2.4,legs=0xc4d6e8,sock=0xa8c0d8,head=4.3,snout=1.62,muzzle=0xf4f8fc,cheek=0xeaf2fa,humpc=0xeef6fe,back=0xc0d6ec,neck=3.4,neckz=1.3,hump=2.8,rump=-.5,front=1.06,hind=.95,inner=0x7a92b0,fur=.4,eye=0x46c8ff,k=1.5},112,96)
  add('old_soot','hyena',{rare='soot',c=0x2a2428,back=0x1a161a,belly=0x4a3a38,face=0x221c20,muzzle=0x141014,bridge=0x1a1418,jawc=0x141014,sock=0x161216,legs=0x221c20,crest=0x141014,ridgec=0x141014,ridge2=0xc8481e,spots=0x141014,earc=0x1c161a,inner=0xd85a2a,eye=0xffd23a,tip=0xff7a24,girth=4.6,ridge=2.6,nr=3.2,head=3.8,teeth=0xf1e6c8,k=1.62},92,80)
  add('greywhisker','beast',{kind='cat',rare='whisker',c=0x8a8c98,belly=0xc8c8cc,len=9.4,girth=3.7,leg=6.6,lr=1.4,head=3.3,snout=1.36,neck=3,neckz=2.2,back=0x6a6c78,cheek=0xb8bac2,muzzle=0xe0e0e4,inner=0xb08a94,fur=.7,ruff=0xb0b2bc,ruff2=0x6a6c78,ruffk=.9,tip=0x33303a,eye=0xb8ff6a,k=1.5},88,72)
  add('glasstail','spider',{sting=true,rare='glass',c=0xc89a52,rim=0x8a5c30,mark=0x8fe8f0,tip=0x5a3a22,eye=0x6af4ff,fang=0xffffff,k=1.72},124,112)
  add('old_skrik','fowl',{rare='thief',flap=2.1,c=0xe4e2dc,wing=0x8a94a4,tip=0x2e323e,fan=0xd8d4cc,beak=0xf0a82a,leg=0xe8903a,eye=0xff4a3a,tail=5.4,arm=6.8,hand=11,neck=2.4,hook=true,hops=true,steps={11,20,30,78,4},k=2.5,idle={{'call',2.2},{'look',1.8},{'hop',.8},{'peck',1.7}}},96,84)
  add('aska_red','dragon',{rare='aska',c=0xc02c26,belly=0xf4c07a,wing=0xe85a2a,arm=0x8a1e24,back=0x3a1a22,bone=0xf4e4c4,legs=2,horns='crown',horn=1.05,crest='sail',ridge=1.1,tailEnd='sting',frill=0xf08a3a,fire=0xffb43c,eye=0xfff06a,rich=true,neck=1.1,girth=.96,k=1.62},116,100)
  add('lampwing','bat',{rare='lamp',c=0x6a5646,wing=0xc8a468,belly=0xe8d4a8,ear=0xd8a878,claw=0x3a2a22,eye=0x2a1a1a,beat=2.4,k=2.05},108,92)
  add('pearlback','beetle',{rare='pearl',shell=0xe8cfe0,shell2=0xd0b0d0,c=0x7a5a78,rim=0x5a3e5c,tip=0x33223a,mark=0xfff4fa,club=0xf0b0c0,eye=0x5af0e0,wing=0xf8e8f4,k=1.85},116,92)
  add('thornhorn','beast',{kind='deer',rare='antler',c=0x7a4e32,belly=0xb89468,len=9,girth=4,leg=10.6,lr=1.25,head=2.8,snout=1.9,neck=3.6,neckz=7,nr=2.3,horn='antler',hornk=1.25,hornc=0xd8c69c,muzzle=0xa8805a,patch=0xd8bc90,back=0x5a3822,mane=0x4f3222,ruff=0x4f3222,ruff2=0x38241a,ruffk=1.35,eye=0xff5a3a,k=1.28},96,104)
end
return L

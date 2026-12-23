-- The shapes of the named weapons and shields of the long hunt. arms.lua explains the pens. A shape has at most 23 parts for one hand.
return function(Arms)
  if not Arms or not Arms.weapon then return end
  local iron,gold=0xb8bcc8,0xe0b050
  -- A tooth of Slagtooth. The root still glows.
  Arms.weapon('slagknife','knife',11,{2.4,0,9,0},function(p)
    p.bar(1.8,0,5.4,.5,1.5,1.3,0x6a4a40) p.bar(5.4,.5,8.6,.2,1.3,.8,0xc8703a) p.bar(8.6,.2,11.4,-.7,.8,.1,0xffd08a)
    p.bar(3,-.6,8.4,-.4,.42,.2,0xffa040) for k=-1,1,2 do p.bar(1.5,0,2,k*2.2,.7,.4,0x4a3a3a) p.bar(4+k,k*1,5.6+k,k*2,.4,.1,0x8a5a44) end
    p.rod(-2.6,1.2,.78,.78,0x4a3026) p.ring(-.6,.95,.4,gold) p.ball(p.s,-3.1,0,0,1,0xff8a2e,true)
  end,{glow=true})
  -- The lance of the Pale Knight. A torn ribbon hangs below its head.
  Arms.weapon('pale_lance','spear',26,{14,0,25,0},function(p)
    local pale,dark,light=0xe4e4f0,0x3a3448,0xb8a8ff
    p.rod(-11,13,1.05,.8,dark) for i=0,2 do p.ring(-7+i*6,1.2,.45,pale) end
    p.rod(-3.4,-1.6,2.5,1.4,pale) p.rod(-1.6,-.6,1.4,1.1,0xa8a4bc)
    p.bar(13,0,18,0,1.5,1.15,pale) p.bar(18,0,26.4,0,1.15,.1,0xffffff) p.rod(14,23,.45,.2,light)
    for k=-1,1,2 do p.bar(13,k*.8,14.8,k*2.8,.7,.1,0xa8a4bc) end
    p.bar(12,-1,8.6,-3.4,.7,.4,0x6a5a9a) p.bar(8.6,-3.4,5.4,-2.6,.4,.1,0x8a7ac0) p.ball(p.s,12.4,0,0,1.25,light,true)
  end,{low=10.6,fat=1.4,glow=true})
  -- The sting of Glasstail on a white shaft. Three colours live in the glass.
  Arms.weapon('glass_sting','spear',24,{14,0,23,0},function(p)
    p.rod(-10,11,.85,.8,0xeadfca) for i=0,3 do p.ring(-7+i*4.6,1.1,.4,i%2==0 and 0x3a8a9a or gold) end
    p.ring(11.4,1.5,.9,gold)
    p.ball(p.s,13.6,0,0,2,0x7fe0ea,true) p.bar(14,0,18,1.2,1.7,1.25,0x9ff0f4,true) p.bar(18,1.2,21.6,.8,1.25,.7,0xc8fbff,true) p.bar(21.6,.8,24.6,-1.2,.7,.1,0xffffff,true)
    p.bar(14.6,-1,18.4,-.1,.42,.2,0xf0a0d0) p.bar(14.8,1.4,18.6,2.4,.4,.15,0xffe27a)
    for k=-1,1,2 do p.bar(12.2,k*1.2,14.6,k*3.2,.75,.1,0x3a8a9a) end
  end,{low=9.8,fat=1.4,glow=true})
  -- A wing bone of Aska with a red string.
  Arms.weapon('aska_bow','bow',13.6,{2.6,-10,2.6,10},function(p)
    local bone,red,dark=0xf2e2c0,0xc8402c,0x4a2420
    p.bar(2.4,-2.3,2.4,2.3,1.5,1.5,dark)
    for k=-1,1,2 do
      p.bar(2.5,k*2.2,4.4,k*6,1.4,1.15,bone) p.bar(4.4,k*6,1.6,k*10.4,1.15,.8,bone) p.bar(1.6,k*10.4,-1.4,k*14.6,.8,.1,0xfff6e0)
      p.bar(4.4,k*6,7.4,k*7.6,.8,.1,0xe8c888)
      -- The skin of the wing hangs between two bones.
      p.bar(3.6,k*5,2.4,k*8.6,.6,.3,red) p.bar(4.2,k*6.4,.6,k*12.2,.5,.2,0xe8683a)
    end
    p.ball(p.s,3.8,0,0,1.1,0xff7a3a,true)
  end,{deep=2,string=12.6,glow=true})
  -- The staff of Thornhorn: two branches of antler, and clover in the fork.
  Arms.weapon('thornhorn_staff','staff',17.4,{10,0,15,0},function(p)
    local bark,horn=0x6a4a30,0xd8c49a
    p.rod(-13,9.6,1,.9,bark) p.ring(-4,1.25,.6,0x7a9a4a) p.ring(3,1.2,.5,0x7a9a4a)
    for k=-1,1,2 do
      p.bar(9,0,12.4,k*3,1,.8,horn) p.bar(12.4,k*3,16.4,k*3.4,.8,.45,horn) p.bar(16.4,k*3.4,18.6,k*2,.45,.1,0xfff2d0)
      p.bar(12.6,k*3,13.6,k*5.8,.55,.1,horn) p.bar(15,k*3.3,17,k*5.4,.45,.1,horn)
    end
    p.ball(p.s,12.6,0,0,1.7,0xa8f07a,true) for k=-1,1,2 do p.ball(p.s,11,k*1.2,.6,.95,0x5f9a3a) end p.ball(p.s,14.4,0,.4,.8,0xffffff,true)
  end,{glow=true})
  -- The axe of Hrym. The blade is clear ice around a dark iron heart.
  Arms.weapon('hrym_axe','axe',17,{12,3,12,8},function(p)
    local wood,ice,ice2=0x4a4250,0x9fdcff,0xe8faff
    p.rod(-13,15,1.15,1.05,wood) for i=0,2 do p.ring(-9+i*4,1.4,.6,0xc8b48a) end p.rod(-13,-14.4,1.3,.3,iron)
    p.ring(8.6,1.6,.8,iron) p.ring(13.4,1.6,.8,iron) p.bar(11,0,11,3,2.2,2,0x5a6478)
    p.bar(8.4,4.4,13.8,4.4,1.7,1.7,ice,true) p.bar(6.4,7,15.8,7,1.35,1.35,ice2,true) p.bar(6.4,7,4.6,5.2,1,.1,ice2,true) p.bar(15.8,7,17.8,4.8,1,.1,ice2,true)
    p.bar(8,3,13.6,3,1.4,1.4,0x6aa8d8) p.bar(11,-1,11,-5.4,1.5,.1,ice) p.bar(9.6,-1,8.6,-3.4,.7,.1,ice2)
    p.ball(p.s,11,1.6,0,1.1,0xbff0ff,true)
  end,{fat=1.35,glow=true})
  -- Roots of a rose around a round shield.
  Arms.shield('bramble_buckler',0x6a4a30,function(q)
    local s,limb,ball,egg=q.s,q.limb,q.ball,q.egg
    egg(s,-.2,0,0,.7,6.2,6.2,0x4a3222) egg(s,.3,0,0,.8,5.4,5.4,q.c)
    for i=0,4 do
      local a,b=i*1.2566,(i+1)*1.2566
      limb(s,1.1,math.cos(a)*5.4,math.sin(a)*5.4,1.1,math.cos(b)*5.4,math.sin(b)*5.4,.8,.8,0x5a7a3a)
      limb(s,1.2,math.cos(a+.6)*5.4,math.sin(a+.6)*5.4,2.4,math.cos(a+.7)*7.6,math.sin(a+.7)*7.6,.55,.1,0xe8d8b0)
    end
    ball(s,1.6,0,0,2.2,0xc8344a) ball(s,2.8,.5,.6,1.3,0xf07a86) ball(s,1.7,3.4,-2.4,1.2,0xe85a6a) ball(s,1.7,-2.6,3.2,1.1,0xe85a6a)
  end,{ring={6,6,0}})
  -- One half of an old shell. The ribs run from the hinge to the edge.
  Arms.shield('pearlback_shield',0xe8b8d0,function(q)
    local s,limb,ball,egg=q.s,q.limb,q.ball,q.egg
    egg(s,-.3,0,.4,.9,7.2,8,0x9a7a94) egg(s,.4,0,.4,1.1,6.6,7.4,q.c)
    for i=-3,3 do local a=i*.42 limb(s,1.6,0,-5.6,1.5,math.sin(a)*6.4,-5.6+math.cos(a)*12.4,.7,1.05,i%2==0 and 0xfbe6f0 or 0xc890b4) end
    egg(s,1.7,0,-6,1,2.6,1.3,0x8a6a86) ball(s,2.7,0,-.6,1.9,0xfffaf2,true) ball(s,3.6,.6,.2,.7,0xffffff,true)
  end,{ring={7,8,0}})
end

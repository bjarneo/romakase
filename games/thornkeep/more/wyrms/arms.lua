-- The shapes of three named weapons: Ringhew, Long Winter and Nightcoil. arms.lua explains the pen p.
return function(Arms)
  if not Arms or not Arms.weapon then return end
  local bone,old,dark,teal,pale=0xf0e4c8,0xb09a78,0x2c2434,0x74c4bc,0xc6fff0
  -- Two teeth of Orm stand back to back on a shaft that his skin holds together.
  Arms.weapon('ringhew','double',18.6,{12.6,-7.4,12.6,7.4},function(p)
    local s=p.s
    p.rod(-8.4,16,1.02,1.06,0x33404f) for i=0,2 do p.ring(-6.4+i*4.2,1.32,.6,i%2==0 and teal or 0x5b7690) end p.ring(-8.8,1.45,.9,bone)
    for k=-1,1,2 do
      -- A tooth is a long bow, so its point looks back to the hand.
      p.bar(12.6,k*1,14.6,k*4.6,2.5,2.1,bone) p.bar(14.6,k*4.6,13.2,k*8,2.1,1.3,bone) p.bar(13.2,k*8,8.4,k*9.6,1.3,.12,0xfffaf0,true)
      p.bar(14.9,k*2,16,k*5,1,.8,old) p.bar(11.4,k*2.4,12.4,k*5.6,.7,.5,old)
      p.bar(15.6,k*4.2,14.2,k*8.2,.5,.3,pale,true)
    end
    p.egg(s,12.6,0,0,2.9,2.2,2.4,0x3f5a74) p.ring(10,1.5,.6,teal) p.ring(15.2,1.4,.5,teal) p.ball(s,12.6,1.7,0,1.15,0xffb84a,true)
    p.rod(16,19.4,1,.12,bone)
  end,{low=8,fat=2.4,runes=true})
  -- A bow of ice with a grip of white fur.
  Arms.weapon('long_winter','bow',13,{2.8,-10,2.8,10},function(p)
    local s=p.s
    local ice,deep,snow=0x8fd8ff,0x4a90d0,0xf4feff
    p.bar(2.3,-2.2,2.3,2.2,1.7,1.7,snow) for k=-1,1,2 do
      p.bar(2.4,k*2.1,3.5,k*5.8,1.45,1.25,deep) p.bar(3.5,k*5.8,1.9,k*9.8,1.25,.85,ice,true) p.bar(1.9,k*9.8,-1.8,k*13,.85,.12,snow,true)
      p.bar(3.4,k*3.4,6.6,k*4.6,.8,.1,ice,true) p.bar(3.6,k*6.2,6.2,k*8,.7,.1,snow,true) p.bar(2.2,k*9,4.4,k*11.4,.6,.1,ice,true)
    end
    p.ball(s,3.6,0,0,1.2,0xc6fff0,true)
  end,{deep=2,string=11.4})
  -- A small black wyrm lies around a staff and looks at a star.
  Arms.weapon('nightcoil','staff',18,{11.6,0,17.4,0},function(p)
    local s=p.s
    local skin,belly,star=0x2c2450,0x6a58b0,0xd8b4ff
    p.rod(-9.6,10.6,.86,.92,0x1c1828) p.ring(-9.8,1.3,.7,0x8a6ad8)
    -- Three turns of the body on the shaft. The far half of a turn lies behind it.
    for i=0,2 do local x=1.4+i*2.9 p.bar(x,-1.5,x+1.4,1.5,.86,.86,i%2==0 and skin or 0x3a3068) p.ball(s,x+.7,1.1,0,.8,belly) end
    p.bar(10,-1.4,12.2,-3.6,1.05,1.1,skin) p.bar(12.2,-3.6,15.6,-3.9,1.1,.95,skin) p.bar(15.6,-3.9,18,-1.9,.95,.9,skin) p.bar(18,-1.9,17.3,.9,1.25,.75,0x3a3068)
    p.bar(17.8,-2.4,19.6,-3.7,.45,.08,0x8a6ad8) p.ball(s,18,.9,-.9,.42,0xf07aff,true)
    for i=0,2 do p.ball(s,12.6+i*1.5,.85,-3.8+i*.1,.3,0xf2f4ff,true) end
    p.ball(s,14.4,0,-.3,1.75,star,true) p.ball(s,14.4,.4,-.3,.9,0xffffff,true)
    for k=0,3 do local a=k*1.571+.4 local c,d=math.cos(a),math.sin(a) p.bar(14.4+c*1.6,-.3+d*1.6,14.4+c*3,-.3+d*3,.45,.08,star,true) end
  end,{runes=true})
end

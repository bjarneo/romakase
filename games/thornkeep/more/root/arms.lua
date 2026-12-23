-- The Green Staff, the sword that lay in the tail, and the plate of white root wood. arms.lua explains the pen of a weapon, and plates.lua
-- the pen of an armour.
return function(Arms)
  if Arms and Arms.weapon then
    local wood,dark,leaf,leaf2,sap=0xe6dcc4,0xb09c78,0x7fc05a,0xb4e06a,0xffd05a
    -- Two thin roots wind around each other and hold a drop of sap. Leaves grow where they cross.
    Arms.weapon('linden_staff','staff',18.4,{11.6,0,17.6,0},function(p)
      local s=p.s
      p.rod(-9.8,9.6,.95,.9,wood)
      for i=0,4 do local x=-8+i*3.8 p.bar(x,-1.1,x+1.9,1.1,.55,.55,i%2==0 and dark or wood) end
      p.bar(9.6,0,12.4,-2.8,.95,.85,wood) p.bar(12.4,-2.8,16.2,-2.6,.85,.7,wood) p.bar(16.2,-2.6,18.8,-.3,.7,.2,dark)
      p.bar(9.6,0,12.2,2.6,.9,.75,dark) p.bar(12.2,2.6,15.4,2.7,.75,.5,wood) p.bar(15.4,2.7,17.6,1.6,.5,.15,wood)
      p.ball(s,14.4,0,0,1.75,sap,true) p.ball(s,14.9,.3,-.4,.85,0xfff6d0,true)
      p.bar(12.4,-3,14.6,-6.2,1,.1,leaf) p.bar(16.4,-2.8,19.8,-4.4,.95,.1,leaf2) p.bar(12.6,2.9,13.4,6.4,1,.1,leaf2) p.bar(16,2.8,19.4,4.6,.85,.1,leaf) p.bar(5.6,1,8,3.4,.8,.1,leaf) p.bar(1.4,-1,3.6,-3.2,.7,.1,leaf2)
    end,{runes=true})
    -- A long blade of the old kind, straight and plain, with a line like clouds. It has no sign on it.
    Arms.weapon('nameless_sword','sword',17.8,{3,-1.6,17.4,.2},function(p)
      local s=p.s
      p.rod(-5.6,-.4,.85,.85,0x2c3448) for i=0,1 do p.ring(-4.6+i*2.5,1,.36,0xe0e6f2) end p.ring(-6,1.3,.8,0xc8d4ea)
      p.ring(.3,2.3,.55,0xc8d4ea) p.ring(.9,1.5,.5,0x7088b8)
      p.sabre(.8,{1.4,1.5,0,-1.5,6.6,1.45,0,-1.45,12.4,1.4,0,-1.3,18.2,-.4})
      p.bar(2.2,-.5,7.2,.3,.3,.3,0x9ec8ff,true) p.bar(7.2,.3,11.6,-.4,.3,.26,0xd4ecff,true) p.bar(11.6,-.4,15.8,.2,.26,.1,0x9ec8ff,true)
      p.ball(s,-6.4,0,0,.75,0x9ec8ff,true)
    end,{streak=0xcfe6ff,runes=true})
  end
  local ok,Plates=pcall(require,'plates')
  if not ok or Plates.forms.body.rootwood then return end
  local grain,sap=0xa8966e,0xffc24e
  Plates.form('body','rootwood',function(p)
    local orb,bar,c,e,f=p.orb,p.bar,p.c,p.e,p.f
    -- Roots cross on the breast and close around a drop of sap. Bent roots with moss stand on each shoulder.
    p.on(p.CHEST) orb(0,0,-1.9,3.4,4.6,3.8,c) orb(-.2,0,2.3,2.6,2.9,1.2,e)
    p.pair(function(y)
      bar(2.2,y*3.8,2.3,4.1,y*.5,-1.2,1.15,.85,e) bar(4,y*.6,-1.6,3,y*3,-5.4,.95,.5,c) bar(3.6,y*2.4,.6,3.4,y*3.4,-3.4,.7,.4,grain)
      bar(-2.4,y*3,2.6,-3.6,0,-2.4,1,.7,e)
      orb(-.1,y*4.7,.6,2.9,2.9,2.2,c) orb(.4,y*5.1,1.9,1.6,1.4,.8,f)
      bar(1.2,y*4.9,1.4,1.6,y*8.2,4.6,1.05,.14,e) bar(-1,y*5,1.2,-2.4,y*8.6,3,.95,.12,c)
    end)
    p.gem(4.3,0,-1.2,1.35,sap)
    p.on(p.GUT) orb(0,0,2.4,3,3.5,1,grain) orb(0,0,1,2.9,3.4,.9,e)
    p.on(p.HIP) orb(0,0,2.1,3.2,3.7,.8,f) orb(0,0,.7,3.4,4.1,.95,c)
    p.pair(function(y,i)
      p.on(p.CUISSE+i) bar(.4,y*.6,1.2,4.6,y*.9,1.2,1.8,1,c) bar(.2,y*1.8,.4,5,y*1.7,.2,.9,.3,e)
      p.on(p.ARM+i) orb(2.2,y*.3,0,1.8,2.3,2.3,c) orb(3.6,y*.3,0,.6,2.4,2.4,e)
    end)
  end,{c=0xe4dac6,e=0xf8f2e4,f=0x7f9c4a,g=sap,u=0x5a4a36,shirt=0x6a5a42,sleeve=0x8c7a58,legs=0x5a4c38,boots=0x6e5a40,glove=0x6e5a40})
  -- The art script of this pack draws the icon, so the name is not in the list of all forms.
  local l=Plates.order.body
  if l[#l]=='rootwood' then l[#l]=nil end
end

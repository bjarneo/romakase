-- Two weapons of the elves for the hand of a hero: a bow with its own limbs, and a glaive with a moon at each end.
-- The Leaf Blade comes from the pack peoples. arms.lua explains the pen p.
return function(_,kit)
  local Arms=kit.Arms or require 'arms'
  local function weapon(name,style,tip,line,draw,o)
    Arms.weapon(name,style,tip,line,draw,o)
    -- The art script of this pack draws the icons, so the name is not in the list of all weapons.
    local l=Arms.order
    if l[#l]==name then l[#l]=nil end
  end
  -- Long limbs of yew that bend back twice. A leaf of gold grows from each one.
  weapon('elven_bow','bow',13,{2.6,-10,2.6,10},function(p)
    local wood,dark,leaf=0xc2925a,0x8a5c38,0x7fc05a
    p.bar(2,-2.2,2,2.2,1.2,1.2,0x3f6a4a) p.both(2,2,2.3,3,1.5,1.35,p.f)
    p.both(2.3,2.8,4.1,6.6,1.25,1.1,wood) p.both(4.1,6.6,2.2,10.4,1.1,.8,wood) p.both(2.2,10.4,-1.6,12.4,.8,.5,dark) p.both(-1.6,12.4,-3.4,14.9,.55,.16,p.f)
    p.both(4.2,6.2,6.6,9.2,.95,.12,leaf) p.both(2.6,9.6,5.4,12,.8,.1,0xb4dc6a)
    p.ball(p.s,3,0,0,1.1,0xaaf0d0,true)
  end,{deep=1.8,string=12.4,streak=0xd8ffe4})
  -- A sickle of moon light at the head of the shaft, and a small one at its foot.
  weapon('moon_glaive','double',24.6,{13,-.8,22.4,1.4},function(p)
    local shaft,pale=0x3c4a6e,0xf2f6ff
    p.rod(-9.6,11.4,.85,.85,shaft) p.ring(10.8,1.45,.8,p.f) p.ring(8.4,1.15,.45,p.f) p.ring(-8.6,1.2,.6,p.f)
    p.sabre(.75,{11.4,1.3,.1,-1.5,15.6,.7,-.4,-3.6,20.6,1.7,.1,-3.1,24.8,5.4})
    p.bar(12.6,-.8,21.6,.1,.34,.26,pale,true)
    p.tri(p.s,{11,0,.9},{13.2,0,1.2},{10.4,0,5.6},p.c,0,.5) p.bar(10.4,.8,8.2,3.6,.6,.12,p.f)
    p.sabre(.6,{-9.8,.9,0,-.9,-12.6,.6,-.2,-1.8,-15.2,2.8})
    p.gem(10.6,0,1.2)
  end,{shaft=true,streak=0xcfe0ff,stuff=0xdfe8fa})
end

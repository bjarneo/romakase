-- The body plan of a ballista that aims at the sky: a frame with three legs, a long bed that points up, two arms and a cord.
-- The movement shot draws the cord back until the moment of the blow, and then the arms spring forward and the spear is gone.
local sin,max,min,pi=math.sin,math.max,math.min,math.pi
return function(M,kit)
  local Rig,ROOT=kit.Rig,kit.ROOT
  local limb,ball,egg,box,bond=Rig.limb,Rig.ball,Rig.egg,Rig.box,Rig.bond
  local spot,joint,Z=Rig.spot,Rig.joint,Rig.Z
  local FRAME,BED,ARM,TIP,SLED,SPEAR=1,2,3,5,7,8
  local LEAN=-.78                 -- The bed points up to the sky.
  local function build(s,o)
    local m=s.m
    m.size,m.leg,m.held,m.g,m.rate=o.k or 1,1,.6,1,24
    local wood,dark,iron,cord,cloth=o.wood or 0x8a6238,o.wood2 or 0x64421f,o.iron or 0x7a7f90,0xe8dcb8,o.cloth or 0x4a6a34
    s.node=FRAME
    -- The legs, a ring that turns and the post.
    limb(s,0,0,11,10,0,0,1.9,1.5,wood) limb(s,0,0,11,-7,8.5,0,1.9,1.5,wood) limb(s,0,0,11,-7,-8.5,0,1.9,1.5,dark)
    for _,q in ipairs{{10,0},{-7,8.5},{-7,-8.5}} do egg(s,q[1],q[2],.6,2.2,2.2,1,iron) end
    limb(s,3.6,0,6.6,-3.6,3,6.2,.9,.9,dark) limb(s,3.6,0,6.6,-3.6,-3,6.2,.9,.9,dark)
    egg(s,0,0,11,4,4,1.3,iron) limb(s,0,0,11,0,0,15,2.1,1.9,dark)
    -- A shield of planks and a strip of cloth in front of the shooter.
    s.node=BED
    box(s,1,0,0,31,3.6,2.8,wood) box(s,1,0,1.7,30,1.5,.9,dark)
    box(s,12.5,0,.4,4.2,9.4,4.6,iron) box(s,-12.6,0,0,3.4,5.2,4,dark)
    for e=-1,1,2 do
      ball(s,12.5,e*5.2,.6,2.3,dark) egg(s,12.5,e*5.2,3,1.9,1.9,.7,iron)
      limb(s,-13,e*3.4,0,-13,e*6.6,3,.7,.7,iron) limb(s,-13,e*3.4,0,-13,e*6.6,-3,.7,.7,iron)
    end
    limb(s,14.5,0,-1.8,14.8,1.2,-7,1.5,.5,cloth) limb(s,14.5,-1.4,-1.8,14.6,-1.8,-5.6,1.2,.4,cloth)
    for e=0,1 do
      s.node=ARM+e
      limb(s,0,0,0,6,0,0,1.6,1.4,wood) limb(s,6,0,0,13,0,0,1.4,.9,wood) egg(s,13,0,0,1.2,1.2,1.2,iron) egg(s,4,0,0,1.8,1.8,1.8,iron)
      bond(s,TIP+e,0,0,0,SLED,0,0,0,.42,.42,cord)
    end
    s.node=SLED box(s,0,0,0,3.4,3,2.4,iron)
    s.node=SPEAR
    limb(s,0,0,0,22,0,0,.95,.85,0xb88a50) limb(s,21,0,0,27,0,0,1.6,.1,0xd8deea)
    for e=-1,1,2 do limb(s,1,0,0,6,e*.4,1.6*e,.9,.3,o.cloth and 0xe8dcb8 or 0xc8482c) end
  end
  local function ease(u) return u<=0 and 0 or u>=1 and 1 or u*u*(3-2*u) end
  local function move(s,p)
    local pull,gone,shake=.12,1,0
    if p.act=='shot' then
      local at=p.at or .8
      if p.u<at then
        pull=.12+.88*ease(p.u/at/.85)
        gone=p.u/at<.2 and 1 or 0
        shake=.02*sin(p.u*90)*pull
      else
        local t=(p.u-at)/max(.05,1-at)
        pull=.12*(1-(1-t)^2)-.12*(1-t)*sin(t*22)
        shake=.09*(1-t)*sin(t*16)
      end
    elseif p.act then gone=1 else gone=0 pull=.3 end
    if p.fall>0 then gone=1 end
    local k=ease(p.fall)
    -- A broken ballista falls on its side.
    joint(FRAME,ROOT,0,3*k,1.2*k,0,.12*k,1.05*k)
    joint(BED,FRAME,0,0,16-3*k,.35*k,LEAN+1*k+shake,.3*k)
    local a=.62+.62*pull
    joint(ARM,BED,12.5,5.2,.6,pi/2-.25+a-.55,0,0) joint(ARM+1,BED,12.5,-5.2,.6,-pi/2+.25-a+.55,0,0)
    spot(TIP,ARM,13,0,0) spot(TIP+1,ARM+1,13,0,0)
    spot(SLED,BED,8-17*pull,0,3)
    joint(SPEAR,BED,8.4-17*pull,0,3.4,0,0,0)
    Z[SPEAR]=gone>0 and 0 or 1
  end
  M.ballista={build=build,move=move,held=.6,acts={'shot'}}
end

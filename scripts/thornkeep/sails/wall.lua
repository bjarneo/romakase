-- The rock around the wreck: blue stone in soft layers, with coral, shells and weed on it.
local sin,min,max,abs,floor=math.sin,math.min,math.max,math.abs,math.floor
return function(kit)
  local S,put,world,hash,mix,mul,WH=kit.S,kit.put,kit.world,kit.hash,kit.mix,kit.mul,kit.WH
  local corals={0xd8604a,0xc48ad8,0xe8b07a,0x5ac0a8}
  -- u runs from 0 to 31 over a face, and v from 0 at the top to its foot.
  local function face(u,v,side,k)
    local wave=v+sin(u*.3+k*1.7+side)*2.4+sin(u*.11+k)*3
    local layer=floor(wave/7)
    local c=mix(0x2f4a68,0x4a6e8e,hash(layer,k,2301)*.7+.3*hash(floor(u/3),floor(v/2),2302))
    if wave%7<1.2 then c=0x20344e elseif wave%7<2.4 then c=mix(c,0x86acc4,.4) end
    -- Weed hangs from the edge of the top.
    local long=4+hash(floor(u/2),k*3+side,2303)*17
    if v<long and floor(u/2)%3~=1 then return mix(0x2f6e5a,0x6ab07a,hash(u,floor(v/3),2304)) end
    -- Round corals and barnacles sit on the lower half.
    for i=1,4 do
      local a,b,r=hash(i,k*5+side,2305)*28+2,24+hash(i,k*5+side,2306)*30,1.6+hash(i,k+side,2307)*2.6
      local x,y=u-a,v-b
      local d=x*x+y*y
      if d<r*r then return mix(corals[(i+k+side)%4+1],0xfff0dc,x+y<-r*.5 and .45 or (floor(u+v)%3==0 and .2 or 0)) end
      if d<(r+1)^2 then return 0x1c2c44 end
    end
    if hash(u,v,2308+k)>.985 then return 0xc8dce0 end
    return c
  end
  local function roof(px,py,x,y)
    local n=hash(floor(x/3),floor(y/2),2309)
    if n>.9 then return corals[floor(n*400)%4+1] end
    return mix(0x3c5e7c,0x5a8a92,.5+.5*sin(px*9+sin(py*7)*1.4)*(.6+.4*n))
  end
  kit.styles.reefwall={top=0x4a7088,whole=function(H,_,variant)
    local h=H*2
    local s=S.new(64,32+h,32,h+16) s.density=2
    for x=0,63 do
      local side,u=x<32 and 1 or 2,x%32
      local ridge=floor(min(x,63-x)/2)
      for y=15-ridge,16+ridge do
        local px,py=world((x-31.5)/2,(y+.5)/2)
        local edge=min(px,py,1-px,1-py)
        put(s,x,y,mul(roof(px,py,x,y),(edge<.05 and .7 or .92)+hash(x,y,2310)*.16))
      end
      for v=0,h-1 do
        -- A low wall shows the foot of the face.
        local c=face(u,H<WH and v+(WH-H)*2 or v,side,variant or 1)
        local l=(side==1 and 1 or .68)*(v<2 and 1.2 or v>h-7 and .66 or 1)*(.9+hash(u,v,2311+side)*.18)
        put(s,x,16+ridge+v,side==2 and mul(c,l,l*1.02,l*1.12) or mul(c,l))
      end
    end
    return s
  end}
end

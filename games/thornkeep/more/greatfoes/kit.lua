-- What the great foes share: cloth that hangs around moving legs, blocks of layered stone, loose pieces, and colours.
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local TAU=2*pi
return function(M,B)
  local K={}
  local Rig=B.kit.Rig
  local cloth,spot,joint,Z,N,ease=Rig.cloth,Rig.spot,Rig.joint,Rig.Z,Rig.N,B.ease
  local G=B.GROUND

  -- Colours ----------------------------------------------------------------------
  function K.tone(c,k)
    local function f(v) return min(255,floor(v*k+.5)) end
    return f(floor(c/65536)%256)*65536+f(floor(c/256)%256)*256+f(c%256)
  end
  -- A colour with the finish of polished metal, frost or hair.
  function K.finish(c,name) return c+Rig.finish[name]*16777216 end
  -- A number between 0 and 1 that is always the same for i and seed.
  local function chance(i,seed) local v=sin(i*12.9898+seed*78.233)*43758.5453 return v-floor(v) end
  K.chance=chance

  -- Cloth ------------------------------------------------------------------------
  -- A ring of cloth hangs from the node top, in count panels with 2 rows. The ring at the knees has the nodes from n on, and the
  -- hem has the next ones. Panel 0 is in front, and the angles go to the left side. t holds
  --   n count top     the first node, the number of panels, and the node of the belt
  --   x y z ax ay     the middle of the belt and its half depth and half width
  --   c trim weave edge    the colours, the weave of all panels and the lower edge
  --   more(i,row)     another weave for one panel
  function K.skirt(s,t)
    local n,c=t.n,t.count
    for i=0,c-1 do
      local a,b=(i-.5)*TAU/c,(i+.5)*TAU/c
      local j=(i+1)%c
      local function belt(v) return {(t.x or 0)+cos(v)*t.ax,sin(v)*t.ay,t.z,t.top} end
      local col=type(t.c)=='table' and t.c[i%#t.c+1] or t.c
      -- A panel follows the clock as seen from outside, so its left corner is the one with the smaller angle.
      cloth(s,belt(a),belt(b),{0,0,0,n+j},{0,0,0,n+i},col,(t.weave or 0)+(t.first or 0),t.trim,t.bias)
      cloth(s,{0,0,0,n+i},{0,0,0,n+j},{0,0,0,n+c+j},{0,0,0,n+c+i},col,(t.weave or 0)+(t.edge or 0),t.trim,t.bias)
    end
  end
  -- Place one ring of a skirt around the middle x,y at the height z. ax and ay are its half depth and half width at rest.
  -- parts is a list of 4 numbers for each part of a leg below it: its place and its radius. The ring keeps them inside.
  -- out moves the ring behind the body, which gives a train. wave moves each point a little. All places are on the axes of the root.
  local parts,count={},0
  function K.clear() count=0 end
  function K.part(x,y,r) parts[count+1],parts[count+2],parts[count+3]=x,y,r count=count+3 end
  function K.ring(n,c,x,y,z,ax,ay,out,phase,wave,least)
    for i=0,c-1 do
      local a=(i-.5)*TAU/c
      local u,v=cos(a),sin(a)
      local r=sqrt(ax*u*ax*u+ay*v*ay*v)
      for j=1,count,3 do
        local q=(parts[j]-x)*u+(parts[j+1]-y)*v+parts[j+2]
        if q>r then r=q end
      end
      local w=wave*sin(phase+i*2.2)
      r=r+w
      spot(n+i,0,x+u*r-(u<0 and out*u*u or 0),y+v*r,z+.4*w)
      if least then B.above(n+i,least) end
    end
  end

  -- Stone ------------------------------------------------------------------------
  -- A block of stone with sides like a column. rings goes from the base to the top, and each row holds the height, the middle x and y,
  -- and the half depth and half width. sides is the number of corners. The corners move a little, so no two sides are alike.
  -- Each side is one shape. along turns the block to the axis x. weave gives it layers in the second colour. at holds other nodes for
  -- the rings.
  function K.block(s,t)
    local n=t.sides or 5
    local rows={}
    for i,q in ipairs(t.rings) do
      local r={}
      for k=0,n-1 do
        local a=(k+(t.turn or .5))*TAU/n
        local j=i*16+k*3
        local w=t.rough or .16
        local l=1+(chance(j,t.seed)-.5)*2*w
        local x,y,z=q[2]+cos(a)*q[4]*l,q[3]+sin(a)*q[5]*l,q[1]+(chance(j+1,t.seed)-.5)*2*w*min(q[4],q[5])
        -- A block with along lies on the axis x, for example on an arm.
        if t.along then x,z=z,-x end
        r[k]={x,y,z,t.at and t.at[i] or s.node}
      end
      rows[i]=r
    end
    for i=1,#rows-1 do
      for k=0,n-1 do
        local id=(i-1)*n+k
        local a,b=rows[i],rows[i+1]
        local col=K.tone(t.c,.9+.2*chance(id,t.seed+7))
        -- The upper corners come first, and the left one is the corner with the smaller angle as seen from outside.
        cloth(s,b[k],b[(k+1)%n],a[(k+1)%n],a[k],col,t.weave or 0,t.trim and K.tone(t.trim,.92+.16*chance(id,t.seed+3)) or col,t.bias)
      end
    end
    local function lid(r,c)
      cloth(s,r[0],r[1],r[2],r[n-1],c,0,c,t.bias)
      if n==5 then cloth(s,r[4],r[2],r[3],r[3],c,0,c,t.bias) elseif n==6 then cloth(s,r[5],r[2],r[3],r[4],c,0,c,t.bias) end
    end
    if t.lid then lid(rows[#rows],t.lid) end
    if t.floor then lid(rows[1],t.floor) end
    return rows
  end

  -- Loose pieces -------------------------------------------------------------------
  -- Pieces jump up around a place of the ground and fall. t runs from 0 to 1, low is the distance at the start and big the size.
  function K.burst(first,count,t,x,y,low,big,far)
    for i=0,count-1 do
      local n=first+i
      if t<=0 or t>=1 then Z[n]=0
      else
        local a=i*TAU/count+.4
        local u=min(1,t*(1.15-.12*(i%3)))
        local r=low+(far or 7)*(.8+.2*(i%3))*u
        spot(n,G,x+cos(a)*r,y+sin(a)*r,max(.6,(12+5*(i%3))*4*u*(1-u)*.5*big))
        Z[n]=big*(.8+.25*(i%3))*min(1,t*8)*(1-.55*t)
      end
    end
  end
  -- The progress of the dust of a blow, from 0 to 1. The rules or the pose name its moment.
  function K.after(p,free,long)
    local at=p.at or 1
    if at>=1 or p.free then at=free end
    return p.u>=at and (p.u-at)/long+.01 or 0
  end
  -- Place a node on a parent with the axes of the picture: x to the right, y down and z to the player. near brings it closer, so a
  -- star on it always shows its full form.
  function K.flat(n,parent,x,y,z,near)
    -- A place without a picture has a view of the size 0, and the axes have the length 1 then.
    local size=Rig.k>0 and Rig.k or 1
    spot(n,parent,x,y,z)
    local m=N+n*12
    m[0],m[1],m[2],m[4],m[5],m[6],m[8],m[9],m[10],m[11]=size,0,0,0,size,0,0,0,size,m[11]+near*size
  end
  -- The lower end of a long weapon does not show below the ground or the water. The node n is the end of the shaft: the point far behind
  -- the hand, or the point where the shaft goes into the ground. The node n+1 is that end itself, and it is gone below the ground.
  function K.butt(n,tool,far)
    local a,b=B.height(tool,0,0,0),B.height(tool,-far,0,0)
    local part=b<.4 and a>b and max(.02,min(1,(a-.4)/(a-b))) or 1
    joint(n,tool,-far*part,0,0,0,0,0) joint(n+1,tool,-far,0,0,0,0,0)
    Z[n],Z[n+1]=Z[tool],Z[tool]*ease((b+1.2)/1.2)
    -- An end piece that is nearly gone would show as loose dots.
    if Z[n+1]<.35 then Z[n+1]=0 end
  end
  -- Put a number between two limits.
  function K.keep(v,a,b) return v<a and a or v>b and b or v end
  function K.also(t,more) local q={} for k,v in pairs(t) do q[k]=v end for k,v in pairs(more) do q[k]=v end return q end
  -- Move a node of any part to a place on the ground axes by the part f.
  function K.toward(n,f,x,y,z)
    if f<=0 then return end
    local a,b,c=B.where(n,G)
    B.shift(n,G,(x-a)*f,(y-b)*f,(z-c)*f)
  end
  return K
end

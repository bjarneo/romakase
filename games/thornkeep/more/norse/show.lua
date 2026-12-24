-- What the scene draws for the pack: a pillar that falls to the side of a rime giant,
-- and the light that the eyes of a draugr on the ground throw.
local C=require 'more.norse.core'
local V={}
local floor,abs,atan2,pi=math.floor,math.abs,math.atan2,math.pi
local HEAD=.75                 -- The way from the middle of a draugr to his eyes, in tiles.
local FALL=.45                 -- The seconds of the fall.
local Dead
local halo={176,214,255,34}
local GAP,RISE=.074,10.2         -- Half of the way between his eyes in tiles, and their height above the ground in pixels.
local lying=0                  -- The number of draugr on the ground in this picture, and their list.
local laid={}
local R,shine,white
local ids                      -- The pictures of the fall: 5 directions with 3 pictures each.
local function build()
  local all=require('render').sprites
  R=require 'render'
  ids,Dead,shine,white={},require 'more.norse.draugr',all.halo,all.white
  for d=0,4 do ids[d]={} for f=1,3 do ids[d][f]=all['icefall_'..d..'_'..f] end end
end
-- The white eyes of the dead on the ground. The night does not dim them, so they are the first thing that the player sees.
-- They go dark with the eyes of the figure when he is about to stand up.
local function eyes(_,ox,oy)
  local h=C.G.hero
  local hx,hy=(h.x-h.y)*16+ox,(h.x+h.y)*8-h.z+oy
  for i=1,lying do
    local m=laid[i]
    local x,y=m.x-m.fx*HEAD,m.y-m.fy*HEAD
    local sx,sy=(x-y)*16+ox,(x+y)*8-m.z-RISE+oy
    -- A hero who stands before him hides them.
    if not (abs(sx-hx)<8 and sy>hy-44 and sy<hy and h.x+h.y>x+y) then
      local u,v=(-m.fy-m.fx)*16*GAP,(-m.fy+m.fx)*8*GAP
      R.sprite(shine,sx,sy,140,190,255,120,false,.42)
      R.rect(sx-u-.5,sy-v-.5,1.5,1.5,226,242,255,255) R.rect(sx+u-.5,sy+v-.5,1.5,1.5,226,242,255,255)
    end
  end
end
function V.scene(scene,draw)
  if not ids then build() end
  local G,World=C.G,C.World
  local l=C.fallen
  if l then for i=1,#l do
    local f=l[i]
    local t=(G.time-f.t)/FALL
    -- The figure of the giant holds the pillar on its back, so the picture ends when the pillar reaches him.
    if t>=0 and t<(f.on and .8 or 4) then
      local side=f.dx-f.dy
      local d=floor(atan2(abs(side),f.dx+f.dy)/(pi/4)+.5)
      local e=draw.temp()
      e.x,e.y=f.x,f.y e.z=World.z(f.x,f.y)
      e.sprite=ids[d][t<.45 and 1 or t<1 and 2 or 3] e.flip=side<0
      e.depth2,e.lift,e.alpha=f.x+f.y+.6,0,255
      if t>=1.6 then e.alpha=floor(255*(4-t)/2.4) end
      draw.push(e)
    end
  end end
  -- The dead man lies on his back, with his head away from the side that he looked to. m.shine is false while the eyes blink off.
  lying=0
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if (m.mob=='draugr' or m.mob=='draugr_chief') and not m.dead and m.shine~=false and Dead.down(m) then
      draw.lamp(m.x-m.fx*HEAD,m.y-m.fy*HEAD,m.z+6,halo)
      if draw.visible(m) then lying=lying+1 laid[lying]=m end
    end
  end
  if lying>0 then scene.glows[#scene.glows+1]=eyes end
end
function V.game(G) if love then G.on('scene',V.scene,.1) end end
return V

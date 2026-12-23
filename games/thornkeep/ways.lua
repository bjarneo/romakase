-- The ways of the creatures. The field tells for each tile near the hero how many steps lead to him. It covers up to 63 by 63 tiles,
-- and a fight asks for it four times in a second. This module draws nothing and takes no random numbers.
local ffi=require 'ffi'
local rshift=require('bit').rshift
local D,World=require 'defs',require 'world'
local min,max=math.min,math.max
local W,H=D.W,D.H
local S={}
local FR=31
local FN=FR*2+1
S.FR,S.FN=FR,FN
-- The steps from the tile y*FN+x to the hero, or -1 where no way leads to him.
S.field=ffi.new('int16_t[?]',FN*FN)
-- The search works on a copy with a rim of one tile. open is 1 for a clear tile that the search has not reached, and 0 for all others.
-- A step to a neighbour then needs no branch, so the compiler makes one short loop of the search, and each frame needs the same time.
local ON=FN+2
local open,far,queue=ffi.new('int32_t[?]',ON*ON),ffi.new('int32_t[?]',ON*ON),ffi.new('int32_t[?]',ON*ON+4)
-- Find the steps to the tile cx,cy from each tile up to reach tiles away.
function S.flood(cx,cy,reach)
  local bx,by=cx-FR,cy-FR
  ffi.fill(open,ON*ON*4) ffi.fill(far,ON*ON*4,255)
  local block=World.block
  -- The first column and the first row of the map belong to no way.
  local x0,x1=max(FR-reach,1-bx),min(FR+reach,W-1-bx)
  for y=max(FR-reach,1-by),min(FR+reach,H-1-by) do
    local i,j=(y+1)*ON+1,(by+y)*W+bx
    for x=x0,x1 do open[i+x]=rshift(block[j+x]-1,31) end
  end
  local a,b=0,1
  local i=(FR+1)*ON+FR+1
  queue[0],far[i],open[i]=i,0,0
  while a<b do
    i=queue[a] a=a+1
    local d=far[i]+2
    local k=i+1
    local o=open[k]
    far[k],open[k],queue[b]=far[k]+o*d,0,k b=b+o
    k=i-1 o=open[k]
    far[k],open[k],queue[b]=far[k]+o*d,0,k b=b+o
    k=i+ON o=open[k]
    far[k],open[k],queue[b]=far[k]+o*d,0,k b=b+o
    k=i-ON o=open[k]
    far[k],open[k],queue[b]=far[k]+o*d,0,k b=b+o
  end
  local field=S.field
  for y=0,FN-1 do
    local i,j=(y+1)*ON+1,y*FN
    for x=0,FN-1 do field[j+x]=far[i+x] end
  end
end
return S

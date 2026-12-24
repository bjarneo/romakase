-- Put the entries of a scene in the order of their depth. Entries with the same depth keep their order.
-- A counting step brings each entry close to its place. The last step compares only neighbours, so the time grows with the number of
-- entries and not with its square.
local ffi=require 'ffi'
local floor,min,max=math.floor,math.min,math.max
local PARTS,ROOM=1024,0                  -- Each part is an eighth of a tile, so the parts cover 128 tiles of depth.
local first=ffi.new('int32_t[?]',PARTS+1)
local key,part,at                        -- The depth and the part of each entry, and the entry for each place.
local old={}
-- middle is a depth near the middle of the view.
return function(list,count,middle)
  if count>ROOM then
    ROOM=max(256,count*2)
    key,part,at=ffi.new('double[?]',ROOM+1),ffi.new('int32_t[?]',ROOM+1),ffi.new('int32_t[?]',ROOM+1)
  end
  ffi.fill(first,(PARTS+1)*4)
  local from=middle-PARTS/16
  for i=1,count do
    local e=list[i]
    local d=e.depth
    local p=max(0,min(PARTS-1,floor((d-from)*8)))
    old[i],key[i],part[i]=e,d,p
    first[p+1]=first[p+1]+1
  end
  for p=1,PARTS do first[p]=first[p]+first[p-1] end
  for i=1,count do
    local p=part[i]
    local k=first[p]
    first[p],at[k+1]=k+1,i
  end
  for i=1,count do
    local k=at[i]
    local d=key[k]
    local j=i-1
    while j>0 and key[at[j]]>d do at[j+1]=at[j] j=j-1 end
    at[j+1]=k
  end
  for i=1,count do local k=at[i] list[i]=old[k] old[k]=false end
end

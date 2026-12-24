-- The temporary entries of a scene, such as an arrow, a flame or a shadow. main.lua uses the same tables again in each frame.
-- The compiler writes its code for the layout of a table, and the layout comes from the order in which the fields arrive. So each entry
-- starts as a copy of one empty table that has room for all these fields. An entry can have other fields too, but it is slower.
local names={}
for name in ([[
  x y z depth depth2 sprite look figure def hero body lift shadow scale alpha flip tint rise grow over draw paint topple drop
  spread r of ring metal heat halo bar tall wide broad low thin ghost flash pushX pushY recoilX recoilY lunge fx fy shade boat deep pet
  shapes form style angle time t]]):gmatch '%S+' do names[#names+1]=name end
local rows={}
for i,name in ipairs(names) do rows[i]=name..'=nil' end
local E={names=names}
E.new=assert(loadstring('return {'..table.concat(rows,',')..'}'))
local wipe=assert(loadstring('local e=... e.'..table.concat(names,',e.')..'=nil'))
function E.clear(e)
  wipe(e)
  -- A pack can use a field that is not in the list.
  if next(e)~=nil then for k in pairs(e) do e[k]=nil end end
end
-- A ball of fire, frost or venom. Three dragons show about 90 of them, and each large entry takes 1.5 KB of a small cache. So a ball has a small
-- entry with only its own fields. orb in main.lua writes all of them in each frame, and R.figure draws it in a short way.
function E.ball() return {ball=true,x=0,y=0,z=0,depth=0,depth2=nil,lift=0,sprite=0,shadow=nil,tint=nil,scale=1,alpha=255} end
return E

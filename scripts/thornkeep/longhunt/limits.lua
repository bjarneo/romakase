-- The rare creatures are single strong creatures, and Aska is a dragon. The numbers are the shapes that a look can have.
return function(kit)
  for _,id in ipairs{'hoarback','old_soot','glasstail','mother_murk','pearlback','thornhorn','slagtooth'} do kit.limits[id]=140 end
  kit.limits.aska_red=260
end

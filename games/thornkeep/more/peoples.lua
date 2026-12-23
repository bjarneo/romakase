-- The peoples of the later lands: the elves of Lindenhall, the pirates of Pearl Cay and the Ashkai of the reed land.
-- Each people has a body plan of its own in the folder peoples, so a player knows it from far away. A plan wraps the plan of a person.
local P={}
function P.models(M,kit)
  local K=require('more.peoples.kit')(M,kit)
  require 'more.peoples.wear'(K)
  require 'more.peoples.elf'(M,K)
  require 'more.peoples.pirate'(M,K)
  require 'more.peoples.ashkai'(M,K)
end
function P.cast(add,C)
  for _,name in ipairs{'elf','pirate','ashkai'} do require('more.peoples.looks_'..name)(add,C) end
  local trunks=require'models'.trunks
  if trunks then for _,plan in ipairs{'elf','pirate','ashkai'} do trunks[plan]=1 end end
end
function P.motion(T)
  T.clocks.elf,T.clocks.pirate,T.clocks.ashkai=.4,.4,.4
end
return P

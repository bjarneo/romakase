-- The animals of the old tales: the fox with nine tails, the penghou, the xiezhi, the water horse, the great ram and the thunder ox.
-- Each file in the folder wildtales holds the body plan and the looks of one animal.
local A={}
local files={'fox','penghou','xiezhi','waterhorse','ram','thunderox'}
function A.models(M,kit) for _,name in ipairs(files) do require('more.wildtales.'..name).models(M,kit) end end
function A.cast(add,C) for _,name in ipairs(files) do require('more.wildtales.'..name).cast(add,C) end end
function A.motion(T) for _,name in ipairs(files) do require('more.wildtales.'..name).motion(T) end end
return A

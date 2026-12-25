-- bind.lua LOOK...: print the bones of the skins at rest, in units of the model, as JSON. make.py reads it.
local ffi=require 'ffi' package.path='games/thornkeep/?.lua;'..package.path
local M,Rig,Cast,Skins=require 'models',require 'rig',require 'cast',require 'skins'
-- Before the first build there is no file, so a list that fits every name takes its place.
Skins.all=function() return setmetatable({},{__index=function(_,k) return {id=1,name=k,bones=0,fake=true} end}) end
local real=Rig.skin
Rig.skin=function(s,name,bones) s.bind=s.bind or {} s.bind[#s.bind+1]={name=name,bones=bones} end
local t={}
for _,l in ipairs(arg) do
  local c=Cast[l] local L=M.look(c.model,c.o)
  local out=ffi.new('tk_shape[?]',4096)
  local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=false,fly=false,u=0,k=0,air=0,glide=0,bank=0,at=0}
  M.trace(L,0,p,out,0)
  local N,seen=Rig.N,{}
  local k2=N[0]^2+N[4]^2+N[8]^2
  for _,q in ipairs(L.bind or {}) do if not seen[q.name] then seen[q.name]=true
    local list={}
    for i,b in ipairs(q.bones) do
      Rig.bone(b) local B,m=Rig.B,{}
      for j=0,3 do for i=0,2 do local v=0 for a=0,2 do v=v+N[a*4+i]*(B[a*4+j]-(j==3 and N[a*4+3] or 0)) end m[#m+1]=('%.5f'):format(v/k2) end end
      list[i]='['..table.concat(m,',')..']'
    end
    t[#t+1]='"'..q.name..'":['..table.concat(list,',\n')..']'
  end end
end
print('{'..table.concat(t,',\n')..'}')

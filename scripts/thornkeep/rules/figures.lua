-- The tools for the tests of the figures: the list for the shapes, a look for each name, a check of one picture and a pose at rest.
return function(kit)
  local G,ffi,rig,models,cast=kit.G,require 'ffi',require 'rig',require 'models',require 'cast'
  local shapes=ffi.new('tk_shape[?]',4096)
  local looks={}
  G.look=function(name) looks[name]=looks[name] or models.look(cast[name].model,cast[name].o) return looks[name] end
  local function sound(look,pose,angle)
    local n=models.trace(look,angle or 0,pose,shapes,0)
    local x0,y0,x1,y1=rig.bounds()
    return n>0 and n<=look.shapes and x1>x0 and y1>y0 and x1-x0<=1020 and y1-y0<=508 and x0>-1020 and y0>-508
  end
  local function rest() return {step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=false,fly=false} end
  kit.ffi,kit.shapes,kit.sound,kit.rest=ffi,shapes,sound,rest
end

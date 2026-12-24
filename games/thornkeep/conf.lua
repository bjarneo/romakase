-- LÖVE 11 turns the JIT compiler off on ARM64. In the interpreter, one frame takes 35 to 130 ms on a handheld.
-- A full cache drops all code, and the next frames compile it again. These limits leave room for a long session.
-- Side exits need more runs before they compile, because each new trace costs time in a frame.
if jit then jit.on() jit.opt.start('maxtrace=30000','maxmcode=40000','hotexit=40','tryside=1') end
-- On Wayland, ask SDL to wait for the display right after each picture. The picture then waits less, and love.run knows the time of the refresh.
-- A handheld has little free time. Without this hint, SDL waits before it hands over the next picture, so one finished picture is always in
-- reserve and a single long frame does not show. pulse.lua knows the refreshes then.
pcall(function()
  local ffi=require 'ffi'
  ffi.cdef 'int SDL_SetHint(const char*,const char*); const char *SDL_GetCurrentVideoDriver(void);'
  if not (jit.os=='Linux' and jit.arch=='arm64') then ffi.C.SDL_SetHint('SDL_VIDEO_DOUBLE_BUFFER','1') end
  -- The driver of a handheld knows only an old form of desktop OpenGL, without half precision. With OpenGL ES, each shader takes less time.
  if jit.os=='Linux' and jit.arch=='arm64' then ffi.C.SDL_SetHint('LOVE_GRAPHICS_USE_OPENGLES','1') end
end)
function love.conf(t)
 -- The folder of the saves keeps the first name of the game, so each old save still loads.
 t.identity='romakase-thornkeep'
 t.window.title='Norn'
 t.window.width=1200
 t.window.height=675
 t.window.resizable=true
 t.version='11.5'
 t.window.fullscreen=true
 t.window.fullscreentype='desktop'
end

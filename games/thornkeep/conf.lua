-- LÖVE 11 turns the JIT compiler off on ARM64. In the interpreter, one frame takes 35 to 130 ms on a handheld.
if jit then jit.on() end
function love.conf(t)
 t.identity='romakase-thornkeep'
 t.window.title='Thornkeep'
 t.window.width=1200
 t.window.height=675
 t.window.resizable=true
 t.version='11.5'
 t.window.fullscreen=true
 t.window.fullscreentype='desktop'
end

# Environment defaults for Anbernic Allwinner H700 handhelds.

# 1:1 label-accurate SDL GameController mapping for rocknix-singleadc-joypad
# ("H700 Gamepad", vendor 0x484b, product 0x14df, rev 0x0100).
# Hardware emits: b0=B (South), b1=A (East), b2=Y (West), b3=X (North)
# (matching ROCKNIX's SDL gamecontrollerdb.txt: a:b1,b:b0,x:b3,y:b2).
export SDL_GAMECONTROLLERCONFIG="1900f6a24b480000df14000000010000,H700 Gamepad,platform:Linux,a:b1,b:b0,x:b3,y:b2,back:b8,guide:b10,start:b9,leftshoulder:b4,rightshoulder:b5,lefttrigger:b6,righttrigger:b7,leftstick:b11,rightstick:b12,dpup:b13,dpdown:b14,dpleft:b15,dpright:b16,leftx:a0,lefty:a1,rightx:a2,righty:a3,"
export SDL_GAMECONTROLLER_USE_BUTTON_LABELS=1

export ROMAKASE_HANDHELD=1

# Avoid synchronous CPU untiling fallbacks on Mali-G31 Panfrost.
export MESA_EXTENSION_OVERRIDE="-GL_OES_copy_image -GL_EXT_copy_image -GL_NV_copy_image -GL_ARB_copy_image ${MESA_EXTENSION_OVERRIDE:-}"

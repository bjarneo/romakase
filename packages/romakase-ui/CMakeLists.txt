cmake_minimum_required(VERSION 3.16)
project(romakase-ui LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(PkgConfig REQUIRED)
find_package(Threads REQUIRED)

pkg_check_modules(SDL2 REQUIRED IMPORTED_TARGET sdl2)
pkg_check_modules(SDL3 REQUIRED IMPORTED_TARGET sdl3)
pkg_check_modules(FREETYPE REQUIRED IMPORTED_TARGET freetype2)
pkg_check_modules(WEBP REQUIRED IMPORTED_TARGET libwebp)
pkg_check_modules(PNG REQUIRED IMPORTED_TARGET libpng)
pkg_check_modules(JPEG REQUIRED IMPORTED_TARGET libjpeg)
pkg_check_modules(SNDFILE REQUIRED IMPORTED_TARGET sndfile)
pkg_check_modules(LIBARCHIVE REQUIRED IMPORTED_TARGET libarchive)
pkg_check_modules(ZLIB REQUIRED IMPORTED_TARGET zlib)
pkg_check_modules(CRYPTO REQUIRED IMPORTED_TARGET libcrypto)

add_executable(romakase-ui
    app/main.cpp
    app/archive.cpp
    app/audio.cpp
    app/community.cpp
    app/config.cpp
    app/configgen.cpp
    app/core_audio.cpp
    app/core_input.cpp
    app/core_states.cpp
    app/core_video.cpp
    app/font.cpp
    app/gl_api.cpp
    app/gl_renderer.cpp
    app/image.cpp
    app/input.cpp
    app/launcher.cpp
    app/library.cpp
    app/libretro_core.cpp
    app/net_bt.cpp
    app/pad_device.cpp
    app/pause_menu.cpp
    app/phone_pad.cpp
    app/player.cpp
    app/power_button.cpp
    app/process.cpp
    app/system_update.cpp
    app/qr.cpp
    app/ui.cpp
    app/ui_community.cpp
    app/ui_home.cpp
    app/ui_menu.cpp
    app/ui_profiles.cpp
    app/volume_osd.cpp
    app/webdrop.cpp
    app/webdrop_auth.cpp
)

target_include_directories(romakase-ui PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/third_party
)

target_compile_options(romakase-ui PRIVATE
    -Wall -Wextra -Wpedantic -Wno-unused-parameter -Werror=return-type
    $<$<CONFIG:Release>:-O3 -flto=auto -ffunction-sections -fdata-sections -fvisibility=hidden -fvisibility-inlines-hidden -fno-rtti>
)

target_link_options(romakase-ui PRIVATE
    $<$<CONFIG:Release>:-flto=auto -Wl,--gc-sections -Wl,--as-needed -Wl,-O1>
)

target_link_libraries(romakase-ui PRIVATE
    PkgConfig::SDL2
    PkgConfig::FREETYPE
    PkgConfig::WEBP
    PkgConfig::PNG
    PkgConfig::JPEG
    PkgConfig::SNDFILE
    PkgConfig::LIBARCHIVE
    PkgConfig::ZLIB
    PkgConfig::CRYPTO
    ${CMAKE_DL_LIBS}
    Threads::Threads
)

# The boot picture. The initramfs contains this program, so it needs only libc.
add_executable(romakase-splash splash.cpp)
target_compile_options(romakase-splash PRIVATE -Os -Wall -Wextra -Wpedantic -fno-exceptions -fno-rtti)
target_link_options(romakase-splash PRIVATE -Wl,--gc-sections -Wl,--as-needed)

# Loaded into LÖVE: the loading screen and the frame rate. See love_window.cpp.
add_library(love-window MODULE app/love_window.cpp)
set_target_properties(love-window PROPERTIES PREFIX "")
target_compile_options(love-window PRIVATE -Os -Wall -Wextra -Wpedantic -fno-exceptions -fno-rtti -fno-threadsafe-statics)
target_link_options(love-window PRIVATE -Wl,--as-needed)
target_link_libraries(love-window PRIVATE PkgConfig::SDL2 ${CMAKE_DL_LIBS})

# The same for b2d games, which use SDL 3. See b2d_window.cpp.
add_library(b2d-window MODULE app/b2d_window.cpp)
set_target_properties(b2d-window PROPERTIES PREFIX "")
target_compile_options(b2d-window PRIVATE -Os -Wall -Wextra -Wpedantic -fno-exceptions -fno-rtti -fno-threadsafe-statics)
target_link_options(b2d-window PRIVATE -Wl,--as-needed)
target_link_libraries(b2d-window PRIVATE PkgConfig::SDL3 ${CMAKE_DL_LIBS})

install(TARGETS romakase-ui romakase-splash RUNTIME DESTINATION bin)
install(TARGETS love-window b2d-window LIBRARY DESTINATION lib/romakase)

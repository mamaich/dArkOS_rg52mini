# Built in the same source tree as ES. Keep the executable independent of Skia.
include_directories("${CMAKE_SOURCE_DIR}/es-app/src")
set(deps "${CMAKE_CURRENT_SOURCE_DIR}/deps")
include_directories("${deps}/quick" "${deps}/include" "${deps}")
add_library(metal-js STATIC
    ${deps}/quick/quickjs.c ${deps}/quick/dtoa.c ${deps}/quick/libregexp.c
    ${deps}/quick/libunicode.c ${deps}/quick/cutils.c)
target_compile_definitions(metal-js PRIVATE _GNU_SOURCE CONFIG_VERSION="2025-09-13")
set_target_properties(metal-js PROPERTIES POSITION_INDEPENDENT_CODE ON)
add_library(metal MODULE metal.cpp soundgate.cpp)
set_target_properties(metal PROPERTIES PREFIX "")
add_executable(hud hud.cpp)
foreach(target metal hud)
    target_compile_options(${target} PRIVATE -std=gnu++14)
    target_link_libraries(${target} metal-js "${deps}/libSkiaSharp.so.88.1.0"
        ${ALSA_LIBRARY} pthread dl m)
    set_target_properties(${target} PROPERTIES BUILD_WITH_INSTALL_RPATH ON INSTALL_RPATH "$ORIGIN")
endforeach()
target_link_libraries(metal ${SDL2_LIBRARY} ${SDLMIXER_LIBRARY} ${OPENGLES_LIBRARIES})
add_library(metalgame SHARED metalgame.c)
target_link_libraries(metalgame pthread dl)

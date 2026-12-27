set(THEORA_EXAMPLE_INCLUDE_DIRS
    "${PROJECT_SOURCE_DIR}/include"
    "${CMAKE_CURRENT_SOURCE_DIR}"
)

if(THEORA_NEED_BUNDLED_GETOPT)
    add_library(theora_getopt OBJECT
        "${CMAKE_CURRENT_SOURCE_DIR}/getopt.c"
        "${CMAKE_CURRENT_SOURCE_DIR}/getopt1.c"
    )
    target_include_directories(theora_getopt PRIVATE ${THEORA_EXAMPLE_INCLUDE_DIRS})
    theora_set_common_options(theora_getopt)
endif()

function(theora_add_example target source)
    add_executable(${target} "${CMAKE_CURRENT_SOURCE_DIR}/${source}")
    target_include_directories(${target} PRIVATE ${THEORA_EXAMPLE_INCLUDE_DIRS})
    theora_set_common_options(${target})
    if(UNIX)
        target_link_libraries(${target} PRIVATE m)
    endif()
endfunction()

# Only examples that call getopt_long link the bundled getopt objects
# (mirrors GETOPT_OBJS usage in examples/Makefile.am).
function(theora_enable_getopt target)
    if(THEORA_NEED_BUNDLED_GETOPT)
        target_sources(${target} PRIVATE $<TARGET_OBJECTS:theora_getopt>)
    endif()
endfunction()

theora_add_example(dump_video dump_video.c)
theora_enable_getopt(dump_video)
target_link_libraries(dump_video PRIVATE theoradec Ogg::ogg)
if(THEORA_HAVE_FTIME_COMPAT)
    target_link_libraries(dump_video PRIVATE compat)
endif()

theora_add_example(dump_psnr dump_psnr.c)
theora_enable_getopt(dump_psnr)
target_link_libraries(dump_psnr PRIVATE theoradec Ogg::ogg)

theora_add_example(libtheora_info libtheora_info.c)
target_link_libraries(libtheora_info PRIVATE theoraenc theoradec Ogg::ogg)

# Vorbis >= 1.0.1: installed CMake package first, then pkg-config
# (configure.ac's PKG_CHECK_MODULES), then the XIPH_PATH_VORBIS fallback.
find_package(Vorbis 1.0.1 CONFIG)
set(THEORA_HAVE_VORBIS FALSE)
set(THEORA_VORBIS_TARGET "")
set(THEORA_VORBISENC_TARGET "")
if(TARGET Vorbis::vorbis)
    set(THEORA_HAVE_VORBIS TRUE)
    set(THEORA_VORBIS_TARGET Vorbis::vorbis)
    if(TARGET Vorbis::vorbisenc)
        set(THEORA_VORBISENC_TARGET Vorbis::vorbisenc)
    endif()
    # Config-mode find_package() is silent on success.
    set(_vorbis_found_version "")
    if(Vorbis_VERSION)
        set(_vorbis_found_version " (found version \"${Vorbis_VERSION}\")")
    endif()
    message(STATUS "Found Vorbis: ${Vorbis_DIR}${_vorbis_found_version}")
endif()

if(NOT THEORA_HAVE_VORBIS)
    find_package(PkgConfig QUIET)
    if(PkgConfig_FOUND)
        pkg_check_modules(VORBIS QUIET IMPORTED_TARGET "vorbis>=1.0.1")
        if(TARGET PkgConfig::VORBIS)
            set(THEORA_HAVE_VORBIS TRUE)
            set(THEORA_VORBIS_TARGET PkgConfig::VORBIS)
            if(VORBIS_VERSION)
                message(STATUS "Found Vorbis: pkg-config (found version \"${VORBIS_VERSION}\")")
            else()
                message(STATUS "Found Vorbis: pkg-config")
            endif()
            pkg_check_modules(VORBISENC QUIET IMPORTED_TARGET vorbisenc)
            if(TARGET PkgConfig::VORBISENC)
                set(THEORA_VORBISENC_TARGET PkgConfig::VORBISENC)
            endif()
        endif()
    endif()
endif()

if(NOT THEORA_HAVE_VORBIS)
    find_path(VORBIS_INCLUDE_DIR NAMES vorbis/codec.h
        HINTS ${Vorbis_ROOT}
        PATH_SUFFIXES include
    )
    find_library(VORBIS_LIBRARY NAMES vorbis
        HINTS ${Vorbis_ROOT}
        PATH_SUFFIXES lib
    )
    if(VORBIS_INCLUDE_DIR AND VORBIS_LIBRARY)
        # Verify the API added in 1.0rc3, like XIPH_PATH_VORBIS does.
        set(CMAKE_REQUIRED_INCLUDES "${VORBIS_INCLUDE_DIR}")
        set(CMAKE_REQUIRED_LIBRARIES "${VORBIS_LIBRARY}" Ogg::ogg)
        if(UNIX)
            list(APPEND CMAKE_REQUIRED_LIBRARIES m)
        endif()
        check_c_source_compiles("
            #include <vorbis/codec.h>
            int main(void) {
                vorbis_block vb;
                vorbis_dsp_state vd;
                vorbis_info vi;
                vorbis_info_init(&vi);
                vorbis_analysis_init(&vd, &vi);
                vorbis_block_init(&vd, &vb);
                return 0;
            }
        " THEORA_HAVE_VORBIS_FALLBACK)
        unset(CMAKE_REQUIRED_INCLUDES)
        unset(CMAKE_REQUIRED_LIBRARIES)
        if(THEORA_HAVE_VORBIS_FALLBACK)
            set(THEORA_HAVE_VORBIS TRUE)
            message(STATUS "Found Vorbis: ${VORBIS_LIBRARY}")
            add_library(theora_vorbis INTERFACE)
            target_include_directories(theora_vorbis INTERFACE "${VORBIS_INCLUDE_DIR}")
            target_link_libraries(theora_vorbis INTERFACE "${VORBIS_LIBRARY}" Ogg::ogg)
            set(THEORA_VORBIS_TARGET theora_vorbis)
            find_library(VORBISENC_LIBRARY NAMES vorbisenc
                HINTS ${Vorbis_ROOT}
                PATH_SUFFIXES lib
            )
            if(VORBISENC_LIBRARY)
                set(THEORA_VORBISENC_TARGET "${VORBISENC_LIBRARY}")
            endif()
        endif()
    endif()
endif()

if(THEORA_HAVE_VORBIS AND NOT THEORA_VORBISENC_TARGET)
    find_library(VORBISENC_LIBRARY NAMES vorbisenc
        HINTS ${Vorbis_ROOT}
        PATH_SUFFIXES lib
    )
    if(VORBISENC_LIBRARY)
        set(THEORA_VORBISENC_TARGET "${VORBISENC_LIBRARY}")
    endif()
endif()

if(NOT THEORA_DISABLE_ENCODE)
    if(THEORA_HAVE_VORBIS AND THEORA_VORBISENC_TARGET)
        theora_add_example(encoder_example encoder_example.c)
        theora_enable_getopt(encoder_example)
        target_link_libraries(encoder_example PRIVATE
            theoraenc
            theoradec
            Ogg::ogg
            ${THEORA_VORBIS_TARGET}
            ${THEORA_VORBISENC_TARGET}
        )
    elseif(NOT THEORA_HAVE_VORBIS)
        message(STATUS "Vorbis missing, cannot build example encoder")
    else()
        message(STATUS "Vorbisenc missing, cannot build example encoder")
    endif()
endif()

# png2theora and tiff2theora use POSIX headers and are built whenever
# their dependencies are found (like BUILDABLE_EXAMPLES in configure.ac),
# even if encoding support is disabled.
if(NOT MSVC)
    find_package(PNG QUIET)
    if(PNG_FOUND)
        theora_add_example(png2theora png2theora.c)
        theora_enable_getopt(png2theora)
        target_link_libraries(png2theora PRIVATE
            theoraenc
            theoradec
            Ogg::ogg
            PNG::PNG
        )
    else()
        message(STATUS "libpng not found, cannot build png2theora")
    endif()

    find_package(TIFF QUIET)
    if(TIFF_FOUND)
        theora_add_example(tiff2theora tiff2theora.c)
        theora_enable_getopt(tiff2theora)
        target_link_libraries(tiff2theora PRIVATE
            theoraenc
            theoradec
            Ogg::ogg
            TIFF::TIFF
        )
    else()
        message(STATUS "libtiff not found, cannot build tiff2theora")
    endif()
else()
    message(STATUS "png2theora and tiff2theora are not built on MSVC (POSIX headers required)")
endif()

if(UNIX)
    find_package(PkgConfig QUIET)
    set(THEORA_SDL_TARGET "")
    if(PkgConfig_FOUND)
        pkg_check_modules(SDL QUIET IMPORTED_TARGET sdl)
        if(TARGET PkgConfig::SDL)
            set(THEORA_SDL_TARGET PkgConfig::SDL)
        endif()
    endif()
    if(NOT THEORA_SDL_TARGET)
        find_path(SDL_INCLUDE_DIR NAMES SDL.h PATH_SUFFIXES SDL)
        find_library(SDL_LIBRARY NAMES SDL)
        if(SDL_INCLUDE_DIR AND SDL_LIBRARY)
            add_library(theora_sdl INTERFACE)
            target_include_directories(theora_sdl INTERFACE "${SDL_INCLUDE_DIR}")
            target_link_libraries(theora_sdl INTERFACE "${SDL_LIBRARY}")
            set(THEORA_SDL_TARGET theora_sdl)
        endif()
    endif()
    if(NOT THEORA_SDL_TARGET)
        message(STATUS "Unable to find SDL -- not compiling example player")
    endif()

    check_include_file("sys/soundcard.h" HAVE_SYS_SOUNDCARD_H)
    check_include_file("soundcard.h" HAVE_SOUNDCARD_H)
    check_include_file("machine/soundcard.h" HAVE_MACHINE_SOUNDCARD_H)
    set(THEORA_HAVE_OSS FALSE)
    if(HAVE_SYS_SOUNDCARD_H OR HAVE_SOUNDCARD_H OR HAVE_MACHINE_SOUNDCARD_H)
        set(THEORA_HAVE_OSS TRUE)
    else()
        message(STATUS "OSS audio support not found -- not compiling player_example")
    endif()

    if(THEORA_SDL_TARGET AND THEORA_HAVE_OSS)
        if(THEORA_HAVE_VORBIS)
            theora_add_example(player_example player_example.c)
            target_link_libraries(player_example PRIVATE
                theoradec
                Ogg::ogg
                ${THEORA_VORBIS_TARGET}
                ${THEORA_SDL_TARGET}
            )
            if(CMAKE_SYSTEM_NAME STREQUAL "OpenBSD")
                target_link_libraries(player_example PRIVATE ossaudio)
            endif()
        else()
            message(STATUS "Vorbis missing, cannot build player_example")
        endif()
    endif()
endif()

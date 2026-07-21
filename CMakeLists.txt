cmake_minimum_required(VERSION 3.18)

project(Theora
    LANGUAGES C
)

option(USE_X86_OPTIMIZATIONS "Use x86 optimization" OFF)
option(ENABLE_INSTALL "Enable install target" ON)

list(APPEND CMAKE_MODULE_PATH ${CMAKE_CURRENT_LIST_DIR}/cmake)

set(THEORA_ROOT_FOLDER ${CMAKE_CURRENT_SOURCE_DIR})

# Compile definitions.
set(LIBTHEORA_DEFINITIONS
    "-D_CRT_SECURE_NO_DEPRECATE"
    "-D_CRT_NONSTDC_NO_DEPRECATE"
)
if(USE_X86_OPTIMIZATIONS)
    list(APPEND LIBTHEORA_DEFINITIONS "-DOC_X86_ASM")
endif()
if(BUILD_SHARED_LIBS)
    list(APPEND LIBTHEORA_DEFINITIONS "-DLIBTHEORA_EXPORTS")
endif()

# Find OGG.
set(OGG_REQUIRED_VERSION 1.3.4)
find_package(Ogg "${OGG_REQUIRED_VERSION}" CONFIG REQUIRED)

add_subdirectory("lib")
include("InstallTheora")

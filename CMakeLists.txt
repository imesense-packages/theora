cmake_minimum_required(VERSION 3.18)

if(POLICY CMP0144)
    cmake_policy(SET CMP0144 NEW)
endif()

# Extract project version and libtool versions from configure.ac
file(READ "${CMAKE_CURRENT_SOURCE_DIR}/configure.ac" CONFIGURE_AC_CONTENTS)
string(REGEX MATCH "AC_INIT\\(\\[libtheora\\],\\[([0-9]+\\.[0-9]+\\.[0-9]+)\\]" _ "${CONFIGURE_AC_CONTENTS}")
set(THEORA_VERSION ${CMAKE_MATCH_1})
if(NOT THEORA_VERSION)
    set(THEORA_VERSION 1.2.0)
endif()

project(theora VERSION ${THEORA_VERSION} LANGUAGES C)

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

include(GNUInstallDirs)
include(CheckIncludeFile)
include(CheckSymbolExists)
include(CheckCSourceCompiles)
include(CheckLibraryExists)

# Match autotools docdir ($(datadir)/doc/$(PACKAGE)) with PACKAGE=libtheora.
set(CMAKE_INSTALL_DOCDIR "${CMAKE_INSTALL_DATADIR}/doc/libtheora")

# Output directories: flat for single-config generators,
# per-configuration for multi-config generators
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/${CMAKE_INSTALL_LIBDIR}")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/${CMAKE_INSTALL_LIBDIR}")
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/${CMAKE_INSTALL_BINDIR}")
get_property(_is_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(_is_multi_config)
    foreach(_config Debug Release RelWithDebInfo MinSizeRel)
        string(TOUPPER "${_config}" _config_upper)
        set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY_${_config_upper} "${CMAKE_BINARY_DIR}/${CMAKE_INSTALL_LIBDIR}/${_config}")
        set(CMAKE_LIBRARY_OUTPUT_DIRECTORY_${_config_upper} "${CMAKE_BINARY_DIR}/${CMAKE_INSTALL_LIBDIR}/${_config}")
        set(CMAKE_RUNTIME_OUTPUT_DIRECTORY_${_config_upper} "${CMAKE_BINARY_DIR}/${CMAKE_INSTALL_BINDIR}/${_config}")
    endforeach()
endif()

# Build options
option(BUILD_SHARED_LIBS "Build shared libraries" OFF)
if(APPLE)
    option(BUILD_FRAMEWORK "Build Framework bundle for OSX" OFF)
endif()

if(BUILD_FRAMEWORK)
    set(BUILD_SHARED_LIBS TRUE)
endif()

option(THEORA_ENABLE_ENCODE "Enable encoding support" ON)
option(THEORA_ENABLE_ASM "Enable assembly optimizations" ON)
option(THEORA_ENABLE_ASFLAG_PROBE "Probe assembler flags for ARM instruction set extensions" ON)
option(THEORA_ENABLE_EXAMPLES "Build example programs" ON)
option(THEORA_ENABLE_TELEMETRY "Enable debugging telemetry output (requires cairo)" OFF)
option(THEORA_ENABLE_MEMORY_CONSTRAINT "Abort if frame dimensions exceed 16384x16384" OFF)
option(THEORA_ENABLE_GCC_SANITIZERS "Enable GCC sanitizers (address, undefined)" OFF)
option(THEORA_ENABLE_VALGRIND_TESTING "Run the test suite inside Valgrind" OFF)
option(THEORA_ENABLE_SPEC "Build the format specification (requires pdflatex, bibtex, fig2dev)" ON)

# Install options
option(INSTALL_DOCS "Install documentation" ON)
option(INSTALL_PKG_CONFIG_MODULE "Install pkg-config files" ON)
option(INSTALL_CMAKE_PACKAGE_MODULE "Install CMake package configuration module" ON)

# Documentation options
# AUTO: build if Doxygen is found; ON: require Doxygen; OFF: do not build.
set(THEORA_BUILD_API_DOCS "AUTO" CACHE STRING "Build API documentation with Doxygen (AUTO, ON, OFF)")
set_property(CACHE THEORA_BUILD_API_DOCS PROPERTY STRINGS AUTO ON OFF)

# Extract libtool versioning from configure.ac
# SOVERSION is current - age and VERSION is SOVERSION.age.revision.
function(get_version_info soversion_var version_var current_var_name age_var_name revision_var_name)
    string(REGEX MATCH "${current_var_name}=([0-9]+)" _ "${CONFIGURE_AC_CONTENTS}")
    set(VERSION_INFO_CURRENT ${CMAKE_MATCH_1})
    string(REGEX MATCH "${revision_var_name}=([0-9]+)" _ "${CONFIGURE_AC_CONTENTS}")
    set(VERSION_INFO_REVISION ${CMAKE_MATCH_1})
    string(REGEX MATCH "${age_var_name}=([0-9]+)" _ "${CONFIGURE_AC_CONTENTS}")
    set(VERSION_INFO_AGE ${CMAKE_MATCH_1})

    math(EXPR VERSION_INFO_SOVERSION "${VERSION_INFO_CURRENT} - ${VERSION_INFO_AGE}")

    set(${soversion_var} "${VERSION_INFO_SOVERSION}" PARENT_SCOPE)
    set(${version_var} "${VERSION_INFO_SOVERSION}.${VERSION_INFO_AGE}.${VERSION_INFO_REVISION}" PARENT_SCOPE)
endfunction()

string(REGEX MATCH "THEORA_LIBOGG_REQ_VERSION=([0-9]+\\.[0-9]+\\.[0-9]+)" _ "${CONFIGURE_AC_CONTENTS}")
set(THEORA_LIBOGG_REQ_VERSION ${CMAKE_MATCH_1})
if(NOT THEORA_LIBOGG_REQ_VERSION)
    set(THEORA_LIBOGG_REQ_VERSION 1.3.4)
endif()

# Helper function to configure pkg-config files
function(configure_pkg_config_file pkg_config_file_in)
    set(pkgconfig_install_dir "${CMAKE_INSTALL_LIBDIR}/pkgconfig")
    if(IS_ABSOLUTE "${pkgconfig_install_dir}")
        set(pcfile_dir "${pkgconfig_install_dir}")
    else()
        set(pcfile_dir "${CMAKE_INSTALL_PREFIX}/${pkgconfig_install_dir}")
    endif()
    file(RELATIVE_PATH prefix_rel "${pcfile_dir}" "${CMAKE_INSTALL_PREFIX}")
    string(REGEX REPLACE "/$" "" prefix_rel "${prefix_rel}")
    set(prefix "\${pcfiledir}/${prefix_rel}")
    if(IS_ABSOLUTE "${CMAKE_INSTALL_BINDIR}")
        set(exec_prefix "${CMAKE_INSTALL_BINDIR}")
    else()
        set(exec_prefix "\${prefix}/${CMAKE_INSTALL_BINDIR}")
    endif()
    if(IS_ABSOLUTE "${CMAKE_INSTALL_LIBDIR}")
        set(libdir "${CMAKE_INSTALL_LIBDIR}")
    else()
        set(libdir "\${prefix}/${CMAKE_INSTALL_LIBDIR}")
    endif()
    if(IS_ABSOLUTE "${CMAKE_INSTALL_INCLUDEDIR}")
        set(includedir "${CMAKE_INSTALL_INCLUDEDIR}")
    else()
        set(includedir "\${prefix}/${CMAKE_INSTALL_INCLUDEDIR}")
    endif()
    set(VERSION ${PROJECT_VERSION})
    string(REPLACE ".in" "" pkg_config_file ${pkg_config_file_in})
    configure_file(${pkg_config_file_in} ${pkg_config_file} @ONLY)
endfunction()

# Helper function for common target compile options
function(theora_set_common_options target)
    target_compile_definitions(${target} PRIVATE HAVE_CONFIG_H)
    if(MSVC)
        target_compile_definitions(${target} PRIVATE
            _CRT_SECURE_NO_WARNINGS
            _CRT_SECURE_NO_DEPRECATE
            _CRT_NONSTDC_NO_DEPRECATE
            _BIND_TO_CURRENT_CRT_VERSION
        )
        # Legacy code triggers these implicit conversion warnings at MSVC's
        # default /W3 level; GCC and Clang do not report them by default.
        target_compile_options(${target} PRIVATE /wd4244 /wd4305 /wd4267)
    elseif(CMAKE_C_COMPILER_ID STREQUAL "GNU")
        # Same warning flags as configure.ac's default GCC CFLAGS.
        target_compile_options(${target} PRIVATE
            -Wall
            -Werror=uninitialized
            -Winit-self
            -Wno-parentheses
        )
    endif()
    if(THEORA_ENABLE_GCC_SANITIZERS AND CMAKE_C_COMPILER_ID STREQUAL "GNU")
        # Same as configure.ac's --enable-gcc-sanitizers.
        target_compile_options(${target} PRIVATE
            -fsanitize=address
            -fsanitize=undefined
            -g
        )
        target_link_options(${target} PRIVATE
            -fsanitize=address
            -fsanitize=undefined
        )
    endif()
    target_include_directories(${target} PRIVATE "${PROJECT_BINARY_DIR}")
endfunction()

message(STATUS "Configuring ${PROJECT_NAME} ${PROJECT_VERSION}")

if(THEORA_ENABLE_GCC_SANITIZERS AND NOT CMAKE_C_COMPILER_ID STREQUAL "GNU")
    message(WARNING "THEORA_ENABLE_GCC_SANITIZERS is only supported with GCC")
endif()

# Dependency: Ogg
# By default use an installed Ogg package (Ogg_DIR / CMAKE_PREFIX_PATH / OGG_ROOT),
# then fall back to cmake/FindOgg.cmake (pkg-config and a plain header/library
# search). Optionally, THEORA_OGG_SOURCE_DIR may point to a libogg source tree
# to be built together with Theora.
set(THEORA_OGG_SOURCE_DIR ""
    CACHE PATH "Optional path to a libogg source tree to build together with Theora")

function(theora_add_local_ogg ogg_source_dir)
    # Keep Ogg's own tests and docs out of the Theora build/install tree,
    # but make sure its package metadata is installed for Theora's config files.
    # Save and restore libogg's cache options so we do not leak them globally.
    set(_theora_ogg_options BUILD_TESTING INSTALL_DOCS
        INSTALL_PKG_CONFIG_MODULE INSTALL_CMAKE_PACKAGE_MODULE)
    foreach(_var IN LISTS _theora_ogg_options)
        if(DEFINED CACHE{${_var}})
            set(_had_cache_${_var} TRUE)
        else()
            set(_had_cache_${_var} FALSE)
        endif()
        set(_saved_value_${_var} "${${_var}}")
    endforeach()

    set(BUILD_TESTING OFF CACHE BOOL "Build the testing tree" FORCE)
    set(INSTALL_DOCS OFF CACHE BOOL "Install documentation" FORCE)
    set(INSTALL_PKG_CONFIG_MODULE ON CACHE BOOL "Install ogg.pc file" FORCE)
    set(INSTALL_CMAKE_PACKAGE_MODULE ON CACHE BOOL "Install CMake package configuration module" FORCE)
    add_subdirectory("${ogg_source_dir}" "${CMAKE_BINARY_DIR}/ogg")

    foreach(_var IN LISTS _theora_ogg_options)
        if(_had_cache_${_var})
            set(${_var} "${_saved_value_${_var}}" CACHE BOOL "" FORCE)
        else()
            unset(${_var} CACHE)
            set(${_var} "${_saved_value_${_var}}")
        endif()
    endforeach()
endfunction()

if(THEORA_OGG_SOURCE_DIR)
    if(NOT EXISTS "${THEORA_OGG_SOURCE_DIR}/CMakeLists.txt")
        message(FATAL_ERROR
            "THEORA_OGG_SOURCE_DIR does not contain CMakeLists.txt: ${THEORA_OGG_SOURCE_DIR}"
        )
    endif()
    message(STATUS "Using libogg source tree: ${THEORA_OGG_SOURCE_DIR}")
    theora_add_local_ogg("${THEORA_OGG_SOURCE_DIR}")
    if(NOT TARGET Ogg::ogg)
        message(FATAL_ERROR "libogg source tree does not provide the Ogg::ogg target")
    endif()
else()
    find_package(Ogg ${THEORA_LIBOGG_REQ_VERSION} CONFIG)
    if(NOT TARGET Ogg::ogg)
        find_package(Ogg ${THEORA_LIBOGG_REQ_VERSION})
    endif()
    if(NOT TARGET Ogg::ogg)
        # Without pkg-config the Ogg version is unknown, so the versioned
        # search above fails; retry without a version and let the
        # oggpackB_read() check below verify the required API.
        find_package(Ogg)
    endif()
    if(NOT TARGET Ogg::ogg)
        message(FATAL_ERROR
            "libogg ${THEORA_LIBOGG_REQ_VERSION} or newer not found "
            "(set Ogg_DIR, CMAKE_PREFIX_PATH, OGG_ROOT or THEORA_OGG_SOURCE_DIR)"
        )
    endif()
    if(Ogg_DIR)
        # Config-mode find_package() is silent on success, so report the
        # package like FindOgg.cmake's FPHSA does.
        set(_ogg_found_version "")
        if(Ogg_VERSION)
            set(_ogg_found_version " (found version \"${Ogg_VERSION}\")")
        endif()
        message(STATUS "Found Ogg: ${Ogg_DIR}${_ogg_found_version}")
    endif()
endif()

# configure.ac's pkg-config path checks the Ogg version; its fallback checks
# for oggpackB_read directly. Do both here.
if(THEORA_OGG_SOURCE_DIR)
    file(READ "${THEORA_OGG_SOURCE_DIR}/configure.ac" _ogg_configure_ac)
    string(REGEX MATCH "AC_INIT\\(\\[libogg\\],\\[([0-9]+\\.[0-9]+\\.[0-9]+)\\]" _ "${_ogg_configure_ac}")
    set(_ogg_version "${CMAKE_MATCH_1}")
    if(NOT _ogg_version OR _ogg_version VERSION_LESS "${THEORA_LIBOGG_REQ_VERSION}")
        message(FATAL_ERROR
            "newer libogg version (${THEORA_LIBOGG_REQ_VERSION} or later) required, "
            "found ${_ogg_version}"
        )
    endif()
    # The local tree is not built yet, so only verify the declaration.
    set(_ogg_include_dirs "")
    get_target_property(_ogg_inc Ogg::ogg INTERFACE_INCLUDE_DIRECTORIES)
    if(_ogg_inc)
        foreach(_inc IN LISTS _ogg_inc)
            if(_inc MATCHES "^\\$<BUILD_INTERFACE:(.*)>$")
                list(APPEND _ogg_include_dirs "${CMAKE_MATCH_1}")
            elseif(NOT _inc MATCHES "^\\$<")
                list(APPEND _ogg_include_dirs "${_inc}")
            endif()
        endforeach()
    endif()
    set(CMAKE_REQUIRED_INCLUDES ${_ogg_include_dirs})
    set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
    check_c_source_compiles("
        #include <ogg/ogg.h>
        int main(void) {
            oggpack_buffer b;
            oggpackB_read(&b, 1);
            return 0;
        }
    " THEORA_HAVE_OGGPACKB_READ)
    unset(CMAKE_TRY_COMPILE_TARGET_TYPE)
    unset(CMAKE_REQUIRED_INCLUDES)
else()
    set(CMAKE_REQUIRED_LIBRARIES Ogg::ogg)
    check_symbol_exists(oggpackB_read "ogg/ogg.h" THEORA_HAVE_OGGPACKB_READ)
    unset(CMAKE_REQUIRED_LIBRARIES)
endif()

if(NOT THEORA_HAVE_OGGPACKB_READ)
    message(FATAL_ERROR "newer libogg version (${THEORA_LIBOGG_REQ_VERSION} or later) required")
endif()

# Feature checks
check_include_file("string.h" HAVE_STRING_H)
check_include_file("libintl.h" HAVE_LIBINTL_H)

# Same as configure.ac's AC_CHECK_FUNC(getopt_long); getopt.h is absent on
# MSVC, so the check naturally fails there and the bundled getopt is used.
check_symbol_exists(getopt_long "getopt.h" HAVE_GETOPT_LONG)

check_c_source_compiles("
#include <time.h>
int main(void) {
    struct timespec ts;
    return clock_gettime(CLOCK_REALTIME, &ts);
}
" OP_HAVE_CLOCK_GETTIME)

# Fall back to ftime() like configure.ac's AC_SEARCH_LIBS(ftime, [compat]).
set(THEORA_HAVE_FTIME_COMPAT FALSE)
if(NOT OP_HAVE_CLOCK_GETTIME)
    check_symbol_exists(ftime "sys/timeb.h" THEORA_HAVE_FTIME)
    if(NOT THEORA_HAVE_FTIME)
        check_library_exists(compat ftime "" THEORA_HAVE_FTIME_COMPAT)
    endif()
endif()

if(NOT THEORA_ENABLE_ENCODE)
    set(THEORA_DISABLE_ENCODE ON)
endif()

if(THEORA_ENABLE_MEMORY_CONSTRAINT)
    set(HAVE_MEMORY_CONSTRAINT ON)
endif()

set(THEORA_CAIRO_TARGET "")
if(THEORA_ENABLE_TELEMETRY)
    find_package(PkgConfig QUIET)
    if(PkgConfig_FOUND)
        pkg_check_modules(CAIRO QUIET IMPORTED_TARGET cairo)
        if(TARGET PkgConfig::CAIRO)
            set(THEORA_CAIRO_TARGET PkgConfig::CAIRO)
        endif()
    endif()
    if(NOT THEORA_CAIRO_TARGET)
        find_path(CAIRO_INCLUDE_DIR NAMES cairo.h PATH_SUFFIXES cairo)
        find_library(CAIRO_LIBRARY NAMES cairo)
        if(CAIRO_INCLUDE_DIR AND CAIRO_LIBRARY)
            add_library(theora_cairo INTERFACE)
            target_include_directories(theora_cairo INTERFACE "${CAIRO_INCLUDE_DIR}")
            target_link_libraries(theora_cairo INTERFACE "${CAIRO_LIBRARY}")
            set(THEORA_CAIRO_TARGET theora_cairo)
        endif()
    endif()
    if(THEORA_CAIRO_TARGET)
        set(HAVE_CAIRO ON)
    else()
        message(WARNING "libcairo not found -- not compiling telemetry output support")
    endif()
endif()

# Platform/assembly detection
set(THEORA_CPU_X86_32 FALSE)
set(THEORA_CPU_X86_64 FALSE)
set(THEORA_CPU_ARM FALSE)
set(THEORA_CPU_C64X FALSE)
set(THEORA_X86_USE_VC FALSE)

if(THEORA_ENABLE_ASM)
    if(MSVC)
        if(CMAKE_SIZEOF_VOID_P EQUAL 4 AND NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(arm|ARM|aarch64)")
            set(THEORA_CPU_X86_32 TRUE)
            set(THEORA_X86_USE_VC TRUE)
            set(OC_X86_ASM ON)
        endif()
    elseif(CMAKE_C_COMPILER_ID MATCHES "GNU|Clang")
        if(CMAKE_SIZEOF_VOID_P EQUAL 8 AND CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64|amd64)$")
            set(THEORA_CPU_X86_64 TRUE)
            set(OC_X86_ASM ON)
            set(OC_X86_64_ASM ON)
        elseif(CMAKE_SIZEOF_VOID_P EQUAL 4 AND CMAKE_SYSTEM_PROCESSOR MATCHES "^(i[3-6]86|x86)$")
            set(THEORA_CPU_X86_32 TRUE)
            set(OC_X86_ASM ON)
        elseif(CMAKE_SIZEOF_VOID_P EQUAL 4 AND CMAKE_SYSTEM_PROCESSOR MATCHES "^[Aa][Rr][Mm]")
            set(THEORA_CPU_ARM TRUE)
            set(OC_ARM_ASM ON)
        elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(tic6x|TIC6X)$")
            set(THEORA_CPU_C64X TRUE)
            set(OC_C64X_ASM ON)
        endif()
    endif()
endif()

# ARM assembly feature probing
set(HAVE_ARM_ASM_EDSP 0)
set(HAVE_ARM_ASM_MEDIA 0)
set(HAVE_ARM_ASM_NEON 0)
set(OC_ARM_ASM_EDSP 0)
set(OC_ARM_ASM_MEDIA 0)
set(OC_ARM_ASM_NEON 0)
set(THEORA_ARM_ASM_FLAGS "")

if(THEORA_CPU_ARM)
    find_package(Perl QUIET)
    if(NOT PERL_FOUND)
        message(WARNING "ARM assembly requires perl -- disabling ARM assembly optimizations")
        set(THEORA_CPU_ARM FALSE)
        unset(OC_ARM_ASM)
    else()
        function(theora_check_arm_instruction instruction cache_var flags)
            set(CMAKE_REQUIRED_FLAGS "${flags}")
            # Only compile the probe; no linking is needed (important for
            # bare-metal / cross toolchains without a linkable runtime).
            set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
            check_c_source_compiles("
                int main(void) {
                    __asm__ __volatile__(\"${instruction}\");
                    return 0;
                }
            " ${cache_var})
            unset(CMAKE_REQUIRED_FLAGS)
        endfunction()

        function(theora_probe_arm_asm flags out_neon out_media out_edsp suffix)
            string(REPLACE ";" " " _flags "${flags}")
            theora_check_arm_instruction("vorr d0,d0,d0" THEORA_ARM_NEON_${suffix} "${_flags}")
            theora_check_arm_instruction("shadd8 r3,r3,r3" THEORA_ARM_MEDIA_${suffix} "${_flags}")
            theora_check_arm_instruction("qadd r3,r3,r3" THEORA_ARM_EDSP_${suffix} "${_flags}")
            set(${out_neon} ${THEORA_ARM_NEON_${suffix}} PARENT_SCOPE)
            set(${out_media} ${THEORA_ARM_MEDIA_${suffix}} PARENT_SCOPE)
            set(${out_edsp} ${THEORA_ARM_EDSP_${suffix}} PARENT_SCOPE)
        endfunction()

        # Probe with the toolchain's default assembler flags.
        theora_probe_arm_asm("" _arm_neon _arm_media _arm_edsp DEFAULT)
        if(_arm_neon)
            set(HAVE_ARM_ASM_NEON 1)
        endif()
        if(_arm_media)
            set(HAVE_ARM_ASM_MEDIA 1)
        endif()
        if(_arm_edsp)
            set(HAVE_ARM_ASM_EDSP 1)
        endif()

        # If some instructions are not supported by default, try enabling
        # them with architecture flags (like configure.ac's asflag probe).
        if(THEORA_ENABLE_ASFLAG_PROBE AND NOT (HAVE_ARM_ASM_NEON AND HAVE_ARM_ASM_MEDIA AND HAVE_ARM_ASM_EDSP))
            set(_arm_flags_selected FALSE)

            # NEON implies ARMv7-A, which also supports media and EDSP.
            if(NOT HAVE_ARM_ASM_NEON)
                theora_probe_arm_asm("-mfpu=neon;-march=armv7-a" _arm_neon _arm_media _arm_edsp NEON_FLAGS)
                if(_arm_neon OR (_arm_media AND NOT HAVE_ARM_ASM_MEDIA) OR (_arm_edsp AND NOT HAVE_ARM_ASM_EDSP))
                    set(THEORA_ARM_ASM_FLAGS "-mfpu=neon;-march=armv7-a")
                    if(_arm_neon)
                        set(HAVE_ARM_ASM_NEON 1)
                    endif()
                    if(_arm_media)
                        set(HAVE_ARM_ASM_MEDIA 1)
                    endif()
                    if(_arm_edsp)
                        set(HAVE_ARM_ASM_EDSP 1)
                    endif()
                    set(_arm_flags_selected TRUE)
                endif()
            endif()

            # ARMv6 media instructions also imply EDSP.
            if(NOT _arm_flags_selected AND NOT HAVE_ARM_ASM_NEON AND NOT HAVE_ARM_ASM_MEDIA)
                theora_probe_arm_asm("-march=armv6j" _arm_neon _arm_media _arm_edsp MEDIA_FLAGS)
                if(_arm_media OR (_arm_edsp AND NOT HAVE_ARM_ASM_EDSP))
                    set(THEORA_ARM_ASM_FLAGS "-march=armv6j")
                    if(_arm_media)
                        set(HAVE_ARM_ASM_MEDIA 1)
                    endif()
                    if(_arm_edsp)
                        set(HAVE_ARM_ASM_EDSP 1)
                    endif()
                    set(_arm_flags_selected TRUE)
                endif()
            endif()

            # EDSP alone.
            if(NOT _arm_flags_selected AND NOT HAVE_ARM_ASM_NEON AND NOT HAVE_ARM_ASM_MEDIA AND NOT HAVE_ARM_ASM_EDSP)
                theora_probe_arm_asm("-march=armv5e" _arm_neon _arm_media _arm_edsp EDSP_FLAGS)
                if(_arm_edsp)
                    set(THEORA_ARM_ASM_FLAGS "-march=armv5e")
                    set(HAVE_ARM_ASM_EDSP 1)
                endif()
            endif()
        endif()

        if(HAVE_ARM_ASM_EDSP)
            set(OC_ARM_ASM_EDSP 1)
        endif()
        if(HAVE_ARM_ASM_MEDIA)
            set(OC_ARM_ASM_MEDIA 1)
        endif()
        if(HAVE_ARM_ASM_NEON)
            set(OC_ARM_ASM_NEON 1)
        endif()
    endif()
endif()

if(THEORA_CPU_ARM)
    enable_language(ASM)
endif()

if(THEORA_ENABLE_ASM AND NOT (OC_X86_ASM OR OC_ARM_ASM OR OC_C64X_ASM))
    message(STATUS "Assembly optimizations disabled for this platform/compiler")
endif()

if(NOT HAVE_GETOPT_LONG)
    set(THEORA_NEED_BUNDLED_GETOPT ON)
else()
    set(THEORA_NEED_BUNDLED_GETOPT OFF)
endif()

# Test runner options (configure.ac's --enable-valgrind-testing and TEST_ENV)
set(THEORA_TEST_WRAPPER "")
if(THEORA_ENABLE_VALGRIND_TESTING)
    find_program(VALGRIND_EXECUTABLE valgrind)
    if(VALGRIND_EXECUTABLE)
        set(THEORA_TEST_WRAPPER
            "${VALGRIND_EXECUTABLE}"
            -q
            --error-exitcode=99
            --leak-check=full
            --show-reachable=yes
            --num-callers=50
        )
    else()
        message(WARNING "Valgrind not found -- valgrind testing disabled")
    endif()
endif()

set(THEORA_TEST_ENVIRONMENT "")
if(THEORA_ENABLE_GCC_SANITIZERS AND CMAKE_C_COMPILER_ID STREQUAL "GNU")
    set(THEORA_TEST_ENVIRONMENT "UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1")
endif()

configure_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/config.h.in"
    "${PROJECT_BINARY_DIR}/config.h"
    @ONLY
)

# Libraries
add_subdirectory(lib)

# Examples
# A framework build only provides the combined Theora framework target, so the
# examples and tests that link theoradec/theoraenc separately are skipped.
if(THEORA_ENABLE_EXAMPLES AND NOT BUILD_FRAMEWORK)
    add_subdirectory(examples)
endif()

# Tests
include(CTest)
if(BUILD_TESTING AND NOT BUILD_FRAMEWORK)
    add_subdirectory(tests)
endif()

# pkg-config files
# pkg-config cannot describe frameworks, and a framework build has neither
# libtheora* libraries nor an include/theora directory, so skip the .pc files.
if(NOT BUILD_FRAMEWORK)
    configure_pkg_config_file(theora.pc.in)
    configure_pkg_config_file(theoradec.pc.in)
    configure_pkg_config_file(theoraenc.pc.in)

    if(INSTALL_PKG_CONFIG_MODULE)
        install(FILES
            "${CMAKE_CURRENT_BINARY_DIR}/theora.pc"
            "${CMAKE_CURRENT_BINARY_DIR}/theoradec.pc"
            "${CMAKE_CURRENT_BINARY_DIR}/theoraenc.pc"
            DESTINATION "${CMAKE_INSTALL_LIBDIR}/pkgconfig"
        )
    endif()
endif()

# Documentation
# Mirrors configure.ac's --disable-doc / --enable-doc handling:
#   AUTO: build if Doxygen is found, otherwise warn
#   ON:   require Doxygen
#   OFF:  do not build API documentation
# Building is controlled by THEORA_BUILD_API_DOCS; installation is controlled
# separately by INSTALL_DOCS.
set(THEORA_BUILD_DOCS FALSE)
if(NOT THEORA_BUILD_API_DOCS STREQUAL "OFF")
    find_package(Doxygen QUIET)
    if(DOXYGEN_FOUND)
        set(THEORA_BUILD_DOCS TRUE)
    elseif(THEORA_BUILD_API_DOCS STREQUAL "ON")
        message(FATAL_ERROR "API documentation explicitly requested but Doxygen not found")
    else()
        message(WARNING "Doxygen not found -- API documentation will not be built")
    endif()
endif()

if(THEORA_BUILD_DOCS)
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/doc")
    set(PACKAGE libtheora)
    set(VERSION ${PROJECT_VERSION})
    set(top_srcdir ${PROJECT_SOURCE_DIR})
    configure_file(
        "${CMAKE_CURRENT_SOURCE_DIR}/doc/Doxyfile.in"
        "${CMAKE_CURRENT_BINARY_DIR}/doc/Doxyfile"
        @ONLY
    )
    add_custom_target(theora_docs ALL
        COMMAND "${DOXYGEN_EXECUTABLE}" Doxyfile
        WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/doc"
        DEPENDS "${CMAKE_CURRENT_BINARY_DIR}/doc/Doxyfile"
        COMMENT "Generating API documentation with Doxygen"
    )
endif()

# Format specification (configure.ac's --disable-spec / BUILD_SPEC)
set(THEORA_BUILD_SPEC FALSE)
if(THEORA_ENABLE_SPEC)
    if(CMAKE_CROSSCOMPILING)
        message(STATUS "Format Specification will not be built (cross-compiling)")
    else()
        find_program(PDFLATEX_EXECUTABLE pdflatex)
        find_program(BIBTEX_EXECUTABLE bibtex)
        find_program(FIG2DEV_EXECUTABLE fig2dev)
        if(PDFLATEX_EXECUTABLE AND BIBTEX_EXECUTABLE AND FIG2DEV_EXECUTABLE)
            # Verify every \usepackage in spec.tex (except ltablex) is available.
            file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/doc/spec/spec.tex"
                _theora_tex_pkg_lines REGEX "usepackage")
            set(_theora_tex_pkg_ok TRUE)
            set(_theora_tex_probe_dir "${CMAKE_BINARY_DIR}/CMakeFiles/theora_spec_probe")
            file(MAKE_DIRECTORY "${_theora_tex_probe_dir}")
            foreach(_theora_tex_line IN LISTS _theora_tex_pkg_lines)
                if(_theora_tex_line MATCHES "ltablex"
                   OR NOT _theora_tex_line MATCHES "\\{([^}]+)\\}")
                    continue()
                endif()
                file(WRITE "${_theora_tex_probe_dir}/conftest.tex"
                    "\\documentclass{book}\n${_theora_tex_line}\n"
                    "\\begin{document}\nHello World.\n\\end{document}\n"
                )
                execute_process(
                    COMMAND "${PDFLATEX_EXECUTABLE}" -interaction batchmode -halt-on-error conftest
                    WORKING_DIRECTORY "${_theora_tex_probe_dir}"
                    RESULT_VARIABLE _theora_tex_result
                    OUTPUT_QUIET
                    ERROR_QUIET
                )
                if(NOT _theora_tex_result EQUAL 0)
                    set(_theora_tex_pkg_ok FALSE)
                    break()
                endif()
            endforeach()
            if(_theora_tex_pkg_ok)
                set(THEORA_BUILD_SPEC TRUE)
            endif()
        endif()
        if(NOT THEORA_BUILD_SPEC)
            message(WARNING "Format Specification will not be built")
        endif()
    endif()
endif()

if(THEORA_BUILD_SPEC)
    add_subdirectory(doc/spec)
endif()

if(INSTALL_DOCS)
    install(FILES
        doc/vp3-format.txt
        doc/color.html
        doc/draft-ietf-avt-rtp-theora-00.xml
        doc/draft-ietf-avt-rtp-theora-00.txt
        DESTINATION "${CMAKE_INSTALL_DOCDIR}"
    )
    if(THEORA_BUILD_DOCS)
        # doc/Makefile.am copies the contents of libtheora/* directly into docdir.
        install(DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/doc/libtheora/"
            DESTINATION "${CMAKE_INSTALL_DOCDIR}"
        )
    endif()
    if(THEORA_BUILD_SPEC)
        install(FILES "${CMAKE_CURRENT_BINARY_DIR}/doc/spec/Theora.pdf"
            DESTINATION "${CMAKE_INSTALL_DOCDIR}"
        )
    endif()
endif()

set(CPACK_PACKAGE_VERSION ${PROJECT_VERSION})
include(CPack)

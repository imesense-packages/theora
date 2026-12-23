set(THEORA_PUBLIC_HEADERS
    ../include/theora/codec.h
    ../include/theora/theora.h
    ../include/theora/theoradec.h
    ../include/theora/theoraenc.h
)

set(THEORA_HEADERS
    apiwrapper.h
    bitpack.h
    dct.h
    decint.h
    dequant.h
    encint.h
    enquant.h
    huffdec.h
    huffenc.h
    huffman.h
    internal.h
    mathops.h
    modedec.h
    ocintrin.h
    quant.h
    state.h
    arm/armbits.h
    arm/armcpu.h
    arm/armenc.h
    arm/armint.h
    c64x/c64xdec.h
    c64x/c64xint.h
    x86/mmxloop.h
    x86/sse2trans.h
    x86/x86cpu.h
    x86/x86enc.h
    x86/x86int.h
    x86/x86zigzag.h
)

set(THEORA_DECODER_BASE_SOURCES
    apiwrapper.c
    bitpack.c
    decapiwrapper.c
    decinfo.c
    decode.c
    dequant.c
    fragment.c
    huffdec.c
    idct.c
    info.c
    internal.c
    quant.c
    state.c
)

set(THEORA_ENCODER_UNIQ_BASE_SOURCES
    analyze.c
    fdct.c
    encfrag.c
    encapiwrapper.c
    encinfo.c
    encode.c
    enquant.c
    huffenc.c
    mathops.c
    mcenc.c
    rate.c
    tokenize.c
)

set(THEORA_ENCODER_SHARED_BASE_SOURCES
    apiwrapper.c
    bitpack.c
    dequant.c
    fragment.c
    idct.c
    info.c
    internal.c
    state.c
    quant.c
)

set(THEORA_DECODER_ARCH_SOURCES "")
set(THEORA_ENCODER_SHARED_ARCH_SOURCES "")
set(THEORA_ENCODER_UNIQ_ARCH_SOURCES "")
set(THEORA_ARM_ASM_INCLUDE_DIR "")

if(THEORA_CPU_ARM)
    find_package(Perl REQUIRED)
    set(THEORA_ARM_ASM_DIR "${CMAKE_CURRENT_BINARY_DIR}/arm")
    file(MAKE_DIRECTORY "${THEORA_ARM_ASM_DIR}")
    configure_file(
        arm/armopts.s.in
        "${THEORA_ARM_ASM_DIR}/armopts.s"
        @ONLY
    )

    set(THEORA_ARM_OPTS_ASM "${THEORA_ARM_ASM_DIR}/armopts-gnu.S")
    add_custom_command(
        OUTPUT "${THEORA_ARM_OPTS_ASM}"
        COMMAND "${CMAKE_COMMAND}"
            "-DPERL_EXECUTABLE=${PERL_EXECUTABLE}"
            "-DARM2GNU_SCRIPT=${CMAKE_CURRENT_SOURCE_DIR}/arm/arm2gnu.pl"
            "-DINPUT_FILE=${THEORA_ARM_ASM_DIR}/armopts.s"
            "-DOUTPUT_FILE=${THEORA_ARM_OPTS_ASM}"
            -P "${PROJECT_SOURCE_DIR}/cmake/RunArm2Gnu.cmake"
        DEPENDS
            "${THEORA_ARM_ASM_DIR}/armopts.s"
            "${CMAKE_CURRENT_SOURCE_DIR}/arm/arm2gnu.pl"
            "${PROJECT_SOURCE_DIR}/cmake/RunArm2Gnu.cmake"
        VERBATIM
    )

    function(theora_add_arm_asm out_name src_file)
        get_filename_component(src_file "${src_file}" ABSOLUTE
            BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
        set(out_file "${THEORA_ARM_ASM_DIR}/${out_name}")
        add_custom_command(
            OUTPUT "${out_file}"
            COMMAND "${CMAKE_COMMAND}"
                "-DPERL_EXECUTABLE=${PERL_EXECUTABLE}"
                "-DARM2GNU_SCRIPT=${CMAKE_CURRENT_SOURCE_DIR}/arm/arm2gnu.pl"
                "-DINPUT_FILE=${src_file}"
                "-DOUTPUT_FILE=${out_file}"
                -P "${PROJECT_SOURCE_DIR}/cmake/RunArm2Gnu.cmake"
            DEPENDS
                "${src_file}"
                "${CMAKE_CURRENT_SOURCE_DIR}/arm/arm2gnu.pl"
                "${PROJECT_SOURCE_DIR}/cmake/RunArm2Gnu.cmake"
                "${THEORA_ARM_OPTS_ASM}"
            VERBATIM
        )
    endfunction()

    theora_add_arm_asm(armbits-gnu.S arm/armbits.s)
    theora_add_arm_asm(armfrag-gnu.S arm/armfrag.s)
    theora_add_arm_asm(armidct-gnu.S arm/armidct.s)
    theora_add_arm_asm(armloop-gnu.S arm/armloop.s)
    theora_add_arm_asm(armencfrag-gnu.S arm/armencfrag.s)
    theora_add_arm_asm(armenquant-gnu.S arm/armenquant.s)

    set(THEORA_ARM_SHARED_ASM_SOURCES
        "${THEORA_ARM_ASM_DIR}/armbits-gnu.S"
        "${THEORA_ARM_ASM_DIR}/armfrag-gnu.S"
        "${THEORA_ARM_ASM_DIR}/armidct-gnu.S"
        "${THEORA_ARM_ASM_DIR}/armloop-gnu.S"
    )
    set(THEORA_ARM_ENCODER_UNIQ_ASM_SOURCES
        "${THEORA_ARM_ASM_DIR}/armencfrag-gnu.S"
        "${THEORA_ARM_ASM_DIR}/armenquant-gnu.S"
    )

    if(THEORA_ARM_ASM_FLAGS)
        set_source_files_properties(
            ${THEORA_ARM_SHARED_ASM_SOURCES}
            ${THEORA_ARM_ENCODER_UNIQ_ASM_SOURCES}
            PROPERTIES COMPILE_OPTIONS "${THEORA_ARM_ASM_FLAGS}"
        )
    endif()

    set(THEORA_DECODER_ARCH_SOURCES
        ${THEORA_ARM_SHARED_ASM_SOURCES}
        arm/armcpu.c
        arm/armstate.c
    )
    set(THEORA_ENCODER_SHARED_ARCH_SOURCES
        ${THEORA_ARM_SHARED_ASM_SOURCES}
        arm/armcpu.c
        arm/armstate.c
    )
    set(THEORA_ENCODER_UNIQ_ARCH_SOURCES
        ${THEORA_ARM_ENCODER_UNIQ_ASM_SOURCES}
        arm/armenc.c
    )
    set(THEORA_ARM_ASM_INCLUDE_DIR "${THEORA_ARM_ASM_DIR}")
elseif(THEORA_CPU_X86_32 OR THEORA_CPU_X86_64)
    if(THEORA_X86_USE_VC)
        set(THEORA_DECODER_ARCH_SOURCES
            x86_vc/x86cpu.c
            x86_vc/mmxidct.c
            x86_vc/mmxfrag.c
            x86_vc/mmxstate.c
            x86_vc/x86state.c
        )
        set(THEORA_ENCODER_SHARED_ARCH_SOURCES
            x86_vc/x86cpu.c
            x86_vc/mmxfrag.c
            x86_vc/mmxidct.c
            x86_vc/mmxstate.c
            x86_vc/x86state.c
        )
        set(THEORA_ENCODER_UNIQ_ARCH_SOURCES
            x86_vc/mmxencfrag.c
            x86_vc/mmxfdct.c
            x86_vc/x86enc.c
        )
    else()
        set(THEORA_DECODER_ARCH_SOURCES
            x86/x86cpu.c
            x86/mmxidct.c
            x86/mmxfrag.c
            x86/mmxstate.c
            x86/sse2idct.c
            x86/x86state.c
        )
        set(THEORA_ENCODER_SHARED_ARCH_SOURCES
            x86/x86cpu.c
            x86/mmxfrag.c
            x86/mmxidct.c
            x86/mmxstate.c
            x86/sse2idct.c
            x86/x86state.c
        )
        set(THEORA_ENCODER_UNIQ_ARCH_SOURCES
            x86/mmxencfrag.c
            x86/mmxfdct.c
            x86/sse2encfrag.c
            x86/x86enquant.c
            x86/x86enc.c
        )
        if(THEORA_CPU_X86_64)
            list(APPEND THEORA_ENCODER_UNIQ_ARCH_SOURCES x86/sse2fdct.c)
        endif()
    endif()
elseif(THEORA_CPU_C64X)
    set(THEORA_DECODER_ARCH_SOURCES
        c64x/c64xdec.c
        c64x/c64xfrag.c
        c64x/c64xidct.c
        c64x/c64xstate.c
    )
endif()

set(THEORA_DECODER_SOURCES
    ${THEORA_DECODER_BASE_SOURCES}
    ${THEORA_DECODER_ARCH_SOURCES}
)

if(THEORA_DISABLE_ENCODE)
    set(THEORA_ENCODER_UNIQ_SOURCES encoder_disabled.c)
    set(THEORA_ENCODER_SOURCES encoder_disabled.c)
else()
    set(THEORA_ENCODER_UNIQ_SOURCES
        ${THEORA_ENCODER_UNIQ_BASE_SOURCES}
        ${THEORA_ENCODER_UNIQ_ARCH_SOURCES}
    )
    set(THEORA_ENCODER_SOURCES
        ${THEORA_ENCODER_SHARED_BASE_SOURCES}
        ${THEORA_ENCODER_SHARED_ARCH_SOURCES}
        ${THEORA_ENCODER_UNIQ_SOURCES}
    )
endif()

set(THEORA_SOURCES
    ${THEORA_DECODER_SOURCES}
    ${THEORA_ENCODER_UNIQ_SOURCES}
)

if(WIN32)
    list(APPEND THEORA_DECODER_SOURCES ../win32/xmingw32/libtheoradec-all.def)
    list(APPEND THEORA_ENCODER_SOURCES ../win32/xmingw32/libtheoraenc-all.def)
    list(APPEND THEORA_SOURCES theora.def)
endif()

# A framework bundle keeps its headers flat, while consumers include them as
# <theora/...>. Mirror the public headers into Headers/theora inside the
# bundle so the framework can be consumed with the usual includes.
set(THEORA_FRAMEWORK_HEADER_COPIES)
if(BUILD_FRAMEWORK)
    foreach(_theora_header IN LISTS THEORA_PUBLIC_HEADERS)
        get_filename_component(_theora_header_name "${_theora_header}" NAME)
        set(_theora_header_copy "${CMAKE_CURRENT_BINARY_DIR}/framework-headers/theora/${_theora_header_name}")
        configure_file("${_theora_header}" "${_theora_header_copy}" COPYONLY)
        list(APPEND THEORA_FRAMEWORK_HEADER_COPIES "${_theora_header_copy}")
    endforeach()
    set_source_files_properties(${THEORA_FRAMEWORK_HEADER_COPIES} PROPERTIES
        MACOSX_PACKAGE_LOCATION "Headers/theora"
    )
endif()

set(THEORA_TARGET_SOURCES ${THEORA_HEADERS} ${THEORA_SOURCES})
if(BUILD_FRAMEWORK)
    list(APPEND THEORA_TARGET_SOURCES
        ${THEORA_PUBLIC_HEADERS}
        ${THEORA_FRAMEWORK_HEADER_COPIES}
    )
endif()

add_library(theora ${THEORA_TARGET_SOURCES})
add_library(Theora::theora ALIAS theora)

if(BUILD_FRAMEWORK)
    set(_theora_install_include_dir "${CMAKE_INSTALL_LIBDIR}/Theora.framework/Headers")
else()
    set(_theora_install_include_dir "${CMAKE_INSTALL_INCLUDEDIR}")
endif()

function(theora_configure_library target)
    target_include_directories(${target}
        PUBLIC
            $<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>
            $<INSTALL_INTERFACE:${_theora_install_include_dir}>
        PRIVATE
            ${CMAKE_CURRENT_SOURCE_DIR}
    )
    theora_set_common_options(${target})
    if(THEORA_ARM_ASM_INCLUDE_DIR)
        target_include_directories(${target} PRIVATE "${THEORA_ARM_ASM_INCLUDE_DIR}")
    endif()
endfunction()

theora_configure_library(theora)

target_link_libraries(theora PUBLIC Ogg::ogg)
if(THEORA_CAIRO_TARGET)
    target_link_libraries(theora PRIVATE ${THEORA_CAIRO_TARGET})
endif()

if(BUILD_SHARED_LIBS AND NOT WIN32)
    if(APPLE)
        set(THEORA_INSTALL_RPATH "@loader_path")
    else()
        set(THEORA_INSTALL_RPATH "$ORIGIN")
    endif()
endif()

if(BUILD_FRAMEWORK)
    set_target_properties(theora PROPERTIES
        FRAMEWORK TRUE
        FRAMEWORK_VERSION ${PROJECT_VERSION}
        MACOSX_FRAMEWORK_IDENTIFIER org.xiph.theora
        MACOSX_FRAMEWORK_SHORT_VERSION_STRING ${PROJECT_VERSION}
        MACOSX_FRAMEWORK_BUNDLE_VERSION ${PROJECT_VERSION}
        XCODE_ATTRIBUTE_INSTALL_PATH "@rpath"
        PUBLIC_HEADER "${THEORA_PUBLIC_HEADERS}"
        OUTPUT_NAME Theora
        # Framework binary lives in <lib>/Theora.framework/Versions/<ver>/,
        # so @loader_path/../../.. points at <lib> where sibling frameworks
        # (e.g. Ogg.framework) are installed. Using the install RPATH in the
        # build tree too avoids an absolute build-tree RPATH.
        INSTALL_RPATH "@loader_path/../../.."
        BUILD_WITH_INSTALL_RPATH ON
    )

    install(TARGETS theora
        EXPORT TheoraTargets
        FRAMEWORK DESTINATION ${CMAKE_INSTALL_LIBDIR}
    )
else()
    add_library(theoradec ${THEORA_DECODER_SOURCES})
    add_library(Theora::theoradec ALIAS theoradec)
    add_library(theoraenc ${THEORA_ENCODER_SOURCES})
    add_library(Theora::theoraenc ALIAS theoraenc)

    theora_configure_library(theoradec)
    theora_configure_library(theoraenc)

    get_version_info(THEORADEC_LIB_SOVERSION THEORADEC_LIB_VERSION
        "THDEC_LIB_CURRENT" "THDEC_LIB_AGE" "THDEC_LIB_REVISION")
    get_version_info(THEORAENC_LIB_SOVERSION THEORAENC_LIB_VERSION
        "THENC_LIB_CURRENT" "THENC_LIB_AGE" "THENC_LIB_REVISION")
    get_version_info(THEORA_LIB_SOVERSION THEORA_LIB_VERSION
        "TH_LIB_CURRENT" "TH_LIB_AGE" "TH_LIB_REVISION")

    set_target_properties(theoradec PROPERTIES
        SOVERSION ${THEORADEC_LIB_SOVERSION}
        VERSION ${THEORADEC_LIB_VERSION}
    )
    set_target_properties(theoraenc PROPERTIES
        SOVERSION ${THEORAENC_LIB_SOVERSION}
        VERSION ${THEORAENC_LIB_VERSION}
    )
    set_target_properties(theora PROPERTIES
        SOVERSION ${THEORA_LIB_SOVERSION}
        VERSION ${THEORA_LIB_VERSION}
    )

    if(THEORA_INSTALL_RPATH)
        set_target_properties(theoradec theoraenc theora PROPERTIES
            INSTALL_RPATH "${THEORA_INSTALL_RPATH}"
            BUILD_WITH_INSTALL_RPATH ON
        )
    endif()

    if(APPLE AND BUILD_SHARED_LIBS)
        set_target_properties(theoradec theoraenc theora PROPERTIES
            MACOSX_RPATH ON
            INSTALL_NAME_DIR "@rpath"
        )
    endif()

    target_link_libraries(theoradec PUBLIC Ogg::ogg)
    target_link_libraries(theoraenc PUBLIC Ogg::ogg)

    # configure.ac adds -ltheoradec to the MinGW libtheoraenc link line.
    if(WIN32 AND NOT MSVC AND BUILD_SHARED_LIBS)
        target_link_libraries(theoraenc PRIVATE theoradec)
    endif()

    if(THEORA_CAIRO_TARGET)
        target_link_libraries(theoradec PRIVATE ${THEORA_CAIRO_TARGET})
    endif()

    if(BUILD_SHARED_LIBS)
        if(APPLE)
            target_link_options(theoradec PRIVATE
                "-Wl,-exported_symbols_list,${CMAKE_CURRENT_SOURCE_DIR}/theoradec.exp"
            )
            target_link_options(theoraenc PRIVATE
                "-Wl,-exported_symbols_list,${CMAKE_CURRENT_SOURCE_DIR}/theoraenc.exp"
            )
            target_link_options(theora PRIVATE
                "-Wl,-exported_symbols_list,${CMAKE_CURRENT_SOURCE_DIR}/theora.exp"
            )
            if(THEORA_CPU_X86_32)
                target_link_options(theoradec PRIVATE "-Wl,-read_only_relocs,suppress")
                target_link_options(theoraenc PRIVATE "-Wl,-read_only_relocs,suppress")
                target_link_options(theora PRIVATE "-Wl,-read_only_relocs,suppress")
            endif()
        elseif(CMAKE_SYSTEM_NAME MATCHES "Linux|GNU|kFreeBSD|SunOS")
            # lib/Makefile.am passes -no-undefined to libtool.
            target_link_options(theoradec PRIVATE
                "-Wl,--version-script=${CMAKE_CURRENT_SOURCE_DIR}/Version_script-dec"
                "-Wl,--no-undefined"
            )
            target_link_options(theoraenc PRIVATE
                "-Wl,--version-script=${CMAKE_CURRENT_SOURCE_DIR}/Version_script-enc"
                "-Wl,--no-undefined"
            )
            target_link_options(theora PRIVATE
                "-Wl,--version-script=${CMAKE_CURRENT_SOURCE_DIR}/Version_script"
                "-Wl,--no-undefined"
            )
        endif()
    endif()

    install(FILES ${THEORA_PUBLIC_HEADERS} DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/theora)

    install(TARGETS theoradec theoraenc theora
        EXPORT TheoraTargets
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
        LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
        ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
        FRAMEWORK DESTINATION ${CMAKE_INSTALL_LIBDIR}
    )
endif()

export(EXPORT TheoraTargets NAMESPACE Theora:: FILE TheoraTargets.cmake)

if(INSTALL_CMAKE_PACKAGE_MODULE)
    set(CMAKE_INSTALL_CONFIGDIR ${CMAKE_INSTALL_LIBDIR}/cmake/Theora)

    install(EXPORT TheoraTargets
        DESTINATION ${CMAKE_INSTALL_CONFIGDIR}
        NAMESPACE Theora::
    )

    include(CMakePackageConfigHelpers)

    if(BUILD_FRAMEWORK)
        set(THEORA_FRAMEWORK_BUILD TRUE)
    else()
        set(THEORA_FRAMEWORK_BUILD FALSE)
    endif()

    configure_package_config_file(${PROJECT_SOURCE_DIR}/cmake/TheoraConfig.cmake.in ${PROJECT_BINARY_DIR}/TheoraConfig.cmake
        INSTALL_DESTINATION ${CMAKE_INSTALL_CONFIGDIR}
        PATH_VARS CMAKE_INSTALL_FULL_INCLUDEDIR CMAKE_INSTALL_FULL_LIBDIR
    )

    write_basic_package_version_file(${PROJECT_BINARY_DIR}/TheoraConfigVersion.cmake
        VERSION "${PROJECT_VERSION}"
        COMPATIBILITY SameMajorVersion
    )

    install(FILES ${PROJECT_BINARY_DIR}/TheoraConfig.cmake ${PROJECT_BINARY_DIR}/TheoraConfigVersion.cmake
        DESTINATION ${CMAKE_INSTALL_CONFIGDIR}
    )
endif()

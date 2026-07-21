# Set headers and sources.
file(GLOB LIBTHEORA_HEADERS
    "${THEORA_ROOT_FOLDER}/include/theora/codec.h"
    "${THEORA_ROOT_FOLDER}/include/theora/theora.h"
    "${THEORA_ROOT_FOLDER}/include/theora/theoradec.h"
    "${THEORA_ROOT_FOLDER}/include/theora/theoraenc.h"
)

if(MSVC)
    set(LIBTHEORA_SOURCES_COMMON_X86
        "${THEORA_ROOT_FOLDER}/lib/x86_vc/mmxfrag.c"
        "${THEORA_ROOT_FOLDER}/lib/x86_vc/mmxidct.c"
        "${THEORA_ROOT_FOLDER}/lib/x86_vc/mmxstate.c"
        "${THEORA_ROOT_FOLDER}/lib/x86_vc/x86cpu.c"
        "${THEORA_ROOT_FOLDER}/lib/x86_vc/x86state.c"
    )
else()
    set(LIBTHEORA_SOURCES_COMMON_X86
        "${THEORA_ROOT_FOLDER}/lib/x86/mmxfrag.c"
        "${THEORA_ROOT_FOLDER}/lib/x86/mmxidct.c"
        "${THEORA_ROOT_FOLDER}/lib/x86/mmxstate.c"
        "${THEORA_ROOT_FOLDER}/lib/x86/sse2idct.c"
        "${THEORA_ROOT_FOLDER}/lib/x86/x86cpu.c"
        "${THEORA_ROOT_FOLDER}/lib/x86/x86state.c"
    )
endif()

set(LIBTHEORA_SOURCES_COMMON
    "${THEORA_ROOT_FOLDER}/lib/apiwrapper.c"
    "${THEORA_ROOT_FOLDER}/lib/bitpack.c"
    "${THEORA_ROOT_FOLDER}/lib/dequant.c"
    "${THEORA_ROOT_FOLDER}/lib/fragment.c"
    "${THEORA_ROOT_FOLDER}/lib/idct.c"
    "${THEORA_ROOT_FOLDER}/lib/info.c"
    "${THEORA_ROOT_FOLDER}/lib/internal.c"
    "${THEORA_ROOT_FOLDER}/lib/state.c"
    "${THEORA_ROOT_FOLDER}/lib/quant.c"

    ${LIBTHEORA_SOURCES_COMMON_X86}
)

if(MSVC)
    set(LIBTHEORA_SOURCES_ENCODER_X86
        "${THEORA_ROOT_FOLDER}/lib/x86_vc/mmxencfrag.c"
        "${THEORA_ROOT_FOLDER}/lib/x86_vc/mmxfdct.c"
        "${THEORA_ROOT_FOLDER}/lib/x86_vc/x86enc.c"
    )
else()
    set(LIBTHEORA_SOURCES_ENCODER_X86
        "${THEORA_ROOT_FOLDER}/lib/x86/mmxencfrag.c"
        "${THEORA_ROOT_FOLDER}/lib/x86/mmxfdct.c"
        "${THEORA_ROOT_FOLDER}/lib/x86/x86enc.c"
        "${THEORA_ROOT_FOLDER}/lib/x86/x86enquant.c"
        "${THEORA_ROOT_FOLDER}/lib/x86/sse2encfrag.c"
    )
endif()

set(LIBTHEORA_SOURCES_ENCODER
    "${THEORA_ROOT_FOLDER}/lib/analyze.c"
    "${THEORA_ROOT_FOLDER}/lib/encapiwrapper.c"
    "${THEORA_ROOT_FOLDER}/lib/encfrag.c"
    "${THEORA_ROOT_FOLDER}/lib/encinfo.c"
    "${THEORA_ROOT_FOLDER}/lib/encode.c"
    "${THEORA_ROOT_FOLDER}/lib/enquant.c"
    "${THEORA_ROOT_FOLDER}/lib/fdct.c"
    "${THEORA_ROOT_FOLDER}/lib/huffenc.c"
    "${THEORA_ROOT_FOLDER}/lib/mathops.c"
    "${THEORA_ROOT_FOLDER}/lib/mcenc.c"
    "${THEORA_ROOT_FOLDER}/lib/rate.c"
    "${THEORA_ROOT_FOLDER}/lib/tokenize.c"

    ${LIBTHEORA_SOURCES_ENCODER_X86}
)

set(LIBTHEORA_SOURCES_DECODER
    "${THEORA_ROOT_FOLDER}/lib/decapiwrapper.c"
    "${THEORA_ROOT_FOLDER}/lib/decinfo.c"
    "${THEORA_ROOT_FOLDER}/lib/decode.c"
    "${THEORA_ROOT_FOLDER}/lib/huffdec.c"
)

# Project for Theora object.
project(TheoraCommonCore
    LANGUAGES C
)

add_library(${PROJECT_NAME} OBJECT
    ${LIBTHEORA_HEADERS}
    ${LIBTHEORA_SOURCES_COMMON}
)
target_compile_definitions(${PROJECT_NAME} PRIVATE
    ${LIBTHEORA_DEFINITIONS}
)
target_include_directories(${PROJECT_NAME} PUBLIC
    $<BUILD_INTERFACE:${THEORA_ROOT_FOLDER}/include>
    $<INSTALL_INTERFACE:include>
)

target_link_libraries(${PROJECT_NAME} PUBLIC Ogg::ogg)

# Project for Theora Encoder object.
project(TheoraEncoderCore
    LANGUAGES C
)

add_library(${PROJECT_NAME} OBJECT
    ${LIBTHEORA_HEADERS}
    ${LIBTHEORA_SOURCES_ENCODER}
)
target_compile_definitions(${PROJECT_NAME} PRIVATE
    ${LIBTHEORA_DEFINITIONS}
)
target_include_directories(${PROJECT_NAME} PUBLIC
    $<BUILD_INTERFACE:${THEORA_ROOT_FOLDER}/include>
    $<INSTALL_INTERFACE:include>
)

target_link_libraries(${PROJECT_NAME} PUBLIC Ogg::ogg)

# Project for Theora Decoder object.
project(TheoraDecoderCore
    LANGUAGES C
)

add_library(${PROJECT_NAME} OBJECT
    ${LIBTHEORA_HEADERS}
    ${LIBTHEORA_SOURCES_DECODER}
)
target_compile_definitions(${PROJECT_NAME} PRIVATE
    ${LIBTHEORA_DEFINITIONS}
)
target_include_directories(${PROJECT_NAME} PUBLIC
    $<BUILD_INTERFACE:${THEORA_ROOT_FOLDER}/include>
    $<INSTALL_INTERFACE:include>
)

target_link_libraries(${PROJECT_NAME} PUBLIC Ogg::ogg)

# Project for Theora library
project(Theora
    LANGUAGES C
)

add_library(${PROJECT_NAME}
    $<TARGET_OBJECTS:TheoraCommonCore>
    $<TARGET_OBJECTS:TheoraEncoderCore>
    $<TARGET_OBJECTS:TheoraDecoderCore>
    "${THEORA_ROOT_FOLDER}/lib/theora.def"
)
target_compile_definitions(${PROJECT_NAME} PRIVATE
    ${LIBTHEORA_DEFINITIONS}
)
target_include_directories(${PROJECT_NAME} PUBLIC
    $<BUILD_INTERFACE:${THEORA_ROOT_FOLDER}/include>
    $<INSTALL_INTERFACE:include>
)
set_target_properties(${PROJECT_NAME} PROPERTIES
    OUTPUT_NAME theora
)

add_dependencies(${PROJECT_NAME} TheoraCommonCore)
add_dependencies(${PROJECT_NAME} TheoraEncoderCore)
add_dependencies(${PROJECT_NAME} TheoraDecoderCore)

target_link_libraries(${PROJECT_NAME} PUBLIC Ogg::ogg)

# Project for Theora Encoder library.
project(TheoraEncoder
    LANGUAGES C
)

add_library(${PROJECT_NAME}
    $<TARGET_OBJECTS:TheoraCommonCore>
    $<TARGET_OBJECTS:TheoraEncoderCore>
    "${THEORA_ROOT_FOLDER}/lib/theoraenc.def"
)
target_compile_definitions(${PROJECT_NAME} PRIVATE
    ${LIBTHEORA_DEFINITIONS}
)
target_include_directories(${PROJECT_NAME} PUBLIC
    $<BUILD_INTERFACE:${THEORA_ROOT_FOLDER}/include>
    $<INSTALL_INTERFACE:include>
)
set_target_properties(${PROJECT_NAME} PROPERTIES
    OUTPUT_NAME theoraenc
)

add_dependencies(${PROJECT_NAME} TheoraCommonCore)
add_dependencies(${PROJECT_NAME} TheoraEncoderCore)

target_link_libraries(${PROJECT_NAME} PUBLIC Ogg::ogg)

# Project for Theora Decoder library.
project(TheoraDecoder
    LANGUAGES C
)

add_library(${PROJECT_NAME}
    $<TARGET_OBJECTS:TheoraCommonCore>
    $<TARGET_OBJECTS:TheoraDecoderCore>
    "${THEORA_ROOT_FOLDER}/lib/theoradec.def"
)
target_compile_definitions(${PROJECT_NAME} PRIVATE
    ${LIBTHEORA_DEFINITIONS}
)
target_include_directories(${PROJECT_NAME} PUBLIC
    $<BUILD_INTERFACE:${THEORA_ROOT_FOLDER}/include>
    $<INSTALL_INTERFACE:include>
)
set_target_properties(${PROJECT_NAME} PROPERTIES
    OUTPUT_NAME theoradec
)

add_dependencies(${PROJECT_NAME} TheoraCommonCore)
add_dependencies(${PROJECT_NAME} TheoraDecoderCore)

target_link_libraries(${PROJECT_NAME} PUBLIC Ogg::ogg)

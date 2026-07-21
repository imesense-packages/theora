# Return if not enabled installing
if(NOT ENABLE_INSTALL)
    return()
endif()

include(CMakePackageConfigHelpers)

# Install libraries.
install(
    TARGETS
        Theora
        TheoraEncoder
        TheoraDecoder
    EXPORT
        TheoraTargets
    RUNTIME
        DESTINATION "${CMAKE_INSTALL_BINDIR}"
    LIBRARY
        DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    ARCHIVE
        DESTINATION "${CMAKE_INSTALL_LIBDIR}"
)

# Install headers.
install(
    FILES
        "${THEORA_ROOT_FOLDER}/include/theora/codec.h"
        "${THEORA_ROOT_FOLDER}/include/theora/theora.h"
        "${THEORA_ROOT_FOLDER}/include/theora/theoradec.h"
        "${THEORA_ROOT_FOLDER}/include/theora/theoraenc.h"
    DESTINATION
        "include/theora"
)

# Configure config.
configure_package_config_file(
    "${THEORA_ROOT_FOLDER}/cmake/TheoraConfig.cmake.in"
    "TheoraConfig.cmake"
    INSTALL_DESTINATION "lib/theora"
)

# Install config.
install(
    FILES "${CMAKE_CURRENT_BINARY_DIR}/TheoraConfig.cmake"
    DESTINATION "lib/cmake/theora"
)

# Export targets.
install(
    EXPORT
        TheoraTargets
    NAMESPACE
        Theora::
    DESTINATION
        "lib/cmake/theora"
)

# Configure config.
block(SCOPE_FOR VARIABLES)
    set(prefix "\${pcfiledir}/../..")
    set(libdir "\${prefix}/lib")
    set(exec_prefix "\${prefix}")
    set(includedir "\${prefix}/include")
    set(THEORA_LIBOGG_REQ_VERSION "${OGG_REQUIRED_VERSION}")
    configure_file(
        theora.pc.in
        theora.pc
        @ONLY
    )
    configure_file(
        theoradec.pc.in
        theoradec.pc
        @ONLY
    )
    configure_file(
        theoraenc.pc.in
        theoraenc.pc
        @ONLY
    )
endblock()

# Install config.
install(
    FILES
        "${PROJECT_BINARY_DIR}/theora.pc"
        "${PROJECT_BINARY_DIR}/theoradec.pc"
        "${PROJECT_BINARY_DIR}/theoraenc.pc"
    DESTINATION
        "lib/pkgconfig"
)

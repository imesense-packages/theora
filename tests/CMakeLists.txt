function(theora_add_test_executable target source)
    add_executable(${target} "${CMAKE_CURRENT_SOURCE_DIR}/${source}")
    target_include_directories(${target} PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}")
    theora_set_common_options(${target})
    add_test(NAME ${target} COMMAND ${THEORA_TEST_WRAPPER} $<TARGET_FILE:${target}>)
    if(THEORA_TEST_ENVIRONMENT)
        set_tests_properties(${target} PROPERTIES ENVIRONMENT "${THEORA_TEST_ENVIRONMENT}")
    endif()
endfunction()

theora_add_test_executable(noop_theora noop_theora.c)
target_link_libraries(noop_theora PRIVATE theora Ogg::ogg)

theora_add_test_executable(comment comment.c)
target_link_libraries(comment PRIVATE theoradec Ogg::ogg)

theora_add_test_executable(comment_theoradec comment.c)
target_link_libraries(comment_theoradec PRIVATE theoradec Ogg::ogg)

theora_add_test_executable(comment_theora comment_theora.c)
target_link_libraries(comment_theora PRIVATE theora Ogg::ogg)

if(NOT THEORA_DISABLE_ENCODE)
    theora_add_test_executable(noop noop.c)
    target_link_libraries(noop PRIVATE theoraenc theoradec Ogg::ogg)

    theora_add_test_executable(noop_theoraenc noop_theora.c)
    target_link_libraries(noop_theoraenc PRIVATE theoraenc theoradec Ogg::ogg)

    theora_add_test_executable(granulepos granulepos.c)
    target_link_libraries(granulepos PRIVATE theoraenc theoradec Ogg::ogg)
    if(UNIX)
        target_link_libraries(granulepos PRIVATE m)
    endif()

    theora_add_test_executable(granulepos_theoraenc granulepos_theora.c)
    target_link_libraries(granulepos_theoraenc PRIVATE theoraenc theoradec Ogg::ogg)
    if(UNIX)
        target_link_libraries(granulepos_theoraenc PRIVATE m)
    endif()

    theora_add_test_executable(granulepos_theora granulepos_theora.c)
    target_link_libraries(granulepos_theora PRIVATE theora Ogg::ogg)
    if(UNIX)
        target_link_libraries(granulepos_theora PRIVATE m)
    endif()
endif()

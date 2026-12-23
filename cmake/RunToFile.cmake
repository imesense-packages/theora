if(NOT DEFINED EXECUTABLE OR NOT DEFINED OUTPUT_FILE)
    message(FATAL_ERROR "RunToFile.cmake requires EXECUTABLE and OUTPUT_FILE")
endif()

execute_process(
    COMMAND "${EXECUTABLE}" ${ARGS}
    OUTPUT_FILE "${OUTPUT_FILE}"
    RESULT_VARIABLE _result
    ERROR_VARIABLE _error
)

if(NOT _result EQUAL 0)
    file(REMOVE "${OUTPUT_FILE}")
    message(FATAL_ERROR "Command failed: ${EXECUTABLE} ${ARGS}\n${_error}")
endif()

cmake_minimum_required(VERSION 3.20)

if(VHG_BUILD_ID STREQUAL "" AND VHG_GIT_EXECUTABLE)
  execute_process(
    COMMAND "${VHG_GIT_EXECUTABLE}" rev-parse --verify HEAD
    WORKING_DIRECTORY "${VHG_SOURCE_DIR}"
    RESULT_VARIABLE revision_status
    OUTPUT_VARIABLE revision
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET)
  execute_process(
    COMMAND "${VHG_GIT_EXECUTABLE}" diff --binary --no-ext-diff HEAD --
    WORKING_DIRECTORY "${VHG_SOURCE_DIR}"
    RESULT_VARIABLE diff_status
    OUTPUT_VARIABLE diff
    ERROR_QUIET)
  if(revision_status EQUAL 0 AND diff_status EQUAL 0)
    set(VHG_BUILD_ID "${revision}")
    if(NOT diff STREQUAL "")
      string(SHA256 diff_hash "${diff}")
      string(APPEND VHG_BUILD_ID "-dirty-${diff_hash}")
    endif()
  endif()
endif()

# Keep the generated C++ literal safe, including for user-supplied identities.
if(NOT VHG_BUILD_ID MATCHES "^[A-Za-z0-9._:+/=-]*$")
  message(FATAL_ERROR "VHG_BUILD_ID must contain only letters, digits or ._:+/=-")
endif()
configure_file("${CMAKE_CURRENT_LIST_DIR}/cache_build_id.cpp.in"
  "${VHG_OUTPUT}" @ONLY)

cmake_minimum_required(VERSION 3.20)

string(RANDOM LENGTH 16 ALPHABET 0123456789abcdef test_id)
set(test_dir "${TEST_ROOT}/${test_id}")
file(MAKE_DIRECTORY "${test_dir}")
set(source "${test_dir}/cache_build_id.cpp")

function(generate identity git)
  execute_process(
    COMMAND "${CMAKE_COMMAND}"
      "-DVHG_BUILD_ID=${identity}" "-DVHG_GIT_EXECUTABLE=${git}"
      "-DVHG_SOURCE_DIR=${test_dir}" "-DVHG_OUTPUT=${source}"
      -P "${GENERATOR}"
    RESULT_VARIABLE status)
  if(NOT status EQUAL 0)
    message(FATAL_ERROR "Build identity generation failed: ${status}")
  endif()
  file(READ "${source}" content)
  set(content "${content}" PARENT_SCOPE)
endfunction()

generate("archive-source-v1" "")
if(NOT content MATCHES "archive-source-v1")
  message(FATAL_ERROR "Explicit build identity was not embedded")
endif()
generate("" "")
if(content MATCHES "archive-source-v1")
  message(FATAL_ERROR "Missing identity retained the previous identity")
endif()

if(GIT_EXECUTABLE)
  function(git)
    execute_process(COMMAND "${GIT_EXECUTABLE}" ${ARGN}
      WORKING_DIRECTORY "${test_dir}" RESULT_VARIABLE status
      OUTPUT_VARIABLE output OUTPUT_STRIP_TRAILING_WHITESPACE)
    if(NOT status EQUAL 0)
      message(FATAL_ERROR "git ${ARGN} failed: ${status}")
    endif()
    set(git_output "${output}" PARENT_SCOPE)
  endfunction()

  git(init --quiet)
  file(WRITE "${test_dir}/input.cpp" "initial source\n")
  git(add input.cpp)
  git(-c user.name=Test -c user.email=test@example.com
    -c commit.gpgsign=false commit --quiet -m initial)
  git(rev-parse HEAD)
  set(revision "${git_output}")
  generate("" "${GIT_EXECUTABLE}")
  string(FIND "${content}" "${revision}" revision_position)
  if(revision_position EQUAL -1 OR content MATCHES "-dirty-")
    message(FATAL_ERROR "Clean build identity does not identify HEAD")
  endif()
  set(clean_content "${content}")

  # Re-running generation must not rewrite the translation unit.
  file(TIMESTAMP "${source}" original_time "%s")
  generate("" "${GIT_EXECUTABLE}")
  file(TIMESTAMP "${source}" repeated_time "%s")
  if(NOT content STREQUAL clean_content OR
     NOT original_time STREQUAL repeated_time)
    message(FATAL_ERROR "Unchanged Git state rewrote the build identity")
  endif()

  foreach(edit IN ITEMS first second)
    file(WRITE "${test_dir}/input.cpp" "${edit} edit\n")
    set(previous_content "${content}")
    generate("" "${GIT_EXECUTABLE}")
    if(content STREQUAL previous_content OR NOT content MATCHES "-dirty-")
      message(FATAL_ERROR "Tracked source edits did not change build identity")
    endif()
  endforeach()

  git(add input.cpp)
  git(-c user.name=Test -c user.email=test@example.com
    -c commit.gpgsign=false commit --quiet -m update)
  generate("" "${GIT_EXECUTABLE}")
  if(content STREQUAL clean_content OR content MATCHES "-dirty-")
    message(FATAL_ERROR "New commit did not change the clean build identity")
  endif()
endif()

file(REMOVE_RECURSE "${test_dir}")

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
    COMMAND "${VHG_GIT_EXECUTABLE}" diff --binary --no-ext-diff --no-textconv HEAD --
    WORKING_DIRECTORY "${VHG_SOURCE_DIR}"
    RESULT_VARIABLE diff_status
    OUTPUT_VARIABLE diff
    ERROR_QUIET)
  # Git's quoted path list can be passed directly to hash-object, including
  # filenames with spaces, semicolons or newlines. Hash the names as well as
  # their raw contents so renaming a new source file also changes the identity.
  set(untracked_excludes)
  if(VHG_BINARY_DIR)
    file(RELATIVE_PATH binary_dir "${VHG_SOURCE_DIR}" "${VHG_BINARY_DIR}")
    if(NOT binary_dir STREQUAL "" AND NOT binary_dir MATCHES "^\\.\\.(/|$)")
      list(APPEND untracked_excludes "--exclude=/${binary_dir}/")
    endif()
  endif()
  get_filename_component(output_dir "${VHG_OUTPUT}" DIRECTORY)
  file(MAKE_DIRECTORY "${output_dir}")
  set(untracked_manifest "${VHG_OUTPUT}.untracked")
  file(RELATIVE_PATH output_path "${VHG_SOURCE_DIR}" "${VHG_OUTPUT}")
  list(APPEND untracked_excludes
    "--exclude=/${output_path}" "--exclude=/${output_path}.untracked")
  execute_process(
    COMMAND "${VHG_GIT_EXECUTABLE}" -c core.quotePath=true
      ls-files --others --exclude-standard ${untracked_excludes}
    WORKING_DIRECTORY "${VHG_SOURCE_DIR}"
    RESULT_VARIABLE untracked_status
    OUTPUT_FILE "${untracked_manifest}"
    ERROR_QUIET)
  file(SIZE "${untracked_manifest}" untracked_size)
  set(hash_status 0)
  if(untracked_status EQUAL 0 AND untracked_size GREATER 0)
    execute_process(
      COMMAND "${VHG_GIT_EXECUTABLE}" hash-object --no-filters --stdin-paths
      WORKING_DIRECTORY "${VHG_SOURCE_DIR}"
      INPUT_FILE "${untracked_manifest}"
      RESULT_VARIABLE hash_status
      OUTPUT_VARIABLE untracked_hashes
      ERROR_QUIET)
    file(SHA256 "${untracked_manifest}" names_hash)
    string(APPEND diff "\nuntracked:${names_hash}\n${untracked_hashes}")
  endif()
  file(REMOVE "${untracked_manifest}")
  if(revision_status EQUAL 0 AND diff_status EQUAL 0 AND
     untracked_status EQUAL 0 AND hash_status EQUAL 0)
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

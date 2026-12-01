include("${CMAKE_CURRENT_LIST_DIR}/nested/leaf.cmake")
function(external_echo label)
  message(STATUS "${label}")
endfunction()

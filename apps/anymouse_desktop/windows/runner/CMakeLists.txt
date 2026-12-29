add_executable(${BINARY_NAME} WIN32
  main.cpp
  runner.exe.manifest
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
)
apply_standard_settings(${BINARY_NAME})
target_compile_definitions(${BINARY_NAME} PRIVATE NOMINMAX)
target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/..")
target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app ole32)
add_dependencies(${BINARY_NAME} flutter_assemble)

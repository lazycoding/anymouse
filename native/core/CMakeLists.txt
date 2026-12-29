add_library(anymouse_core STATIC
  src/input_policy.cpp
)
target_include_directories(anymouse_core PUBLIC include)
target_compile_features(anymouse_core PUBLIC cxx_std_20)
set_target_properties(anymouse_core PROPERTIES POSITION_INDEPENDENT_CODE ON)
if(MSVC)
  target_compile_options(anymouse_core PRIVATE /W4 /WX /utf-8)
else()
  target_compile_options(anymouse_core PRIVATE -Wall -Wextra -Wpedantic -Werror)
endif()

if(BUILD_TESTING)
  add_executable(anymouse_core_tests tests/input_policy_test.cpp)
  target_link_libraries(anymouse_core_tests PRIVATE anymouse_core)
  add_test(NAME anymouse_core_tests COMMAND anymouse_core_tests)
endif()

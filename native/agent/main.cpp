#include <iostream>
#include <string_view>

#include "anymouse/input_policy.h"

int main(int argc, char* argv[]) {
  if (argc == 2 && std::string_view(argv[1]) == "--version") {
    std::cout << "anymouse-agent 0.1.0-scaffold\n";
    return 0;
  }
  // A buildable entry point only. It does not install hooks, open sockets,
  // register a service or change local keyboard/mouse behavior.
  anymouse::InputPolicy policy(anymouse::DeviceRole::receiver);
  std::cout << "anymouse native agent scaffold\n"
            << "Input capture, IPC and transport are not connected yet.\n"
            << "Receiver forwards local input: "
            << (policy.CanForwardLocalInput() ? "yes" : "no") << '\n';
}

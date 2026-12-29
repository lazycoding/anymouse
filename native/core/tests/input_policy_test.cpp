#include "anymouse/input_policy.h"

#include <cstdlib>
#include <iostream>

using namespace std::chrono_literals;
using anymouse::DeviceRole;
using anymouse::InputOrigin;
using anymouse::InputPolicy;

namespace {
int checks = 0;
void Check(bool value, const char* name) {
  if (!value) {
    std::cerr << "FAIL: " << name << '\n';
    std::exit(EXIT_FAILURE);
  }
  ++checks;
}
}  // namespace

int main() {
  const InputPolicy::TimePoint start{};
  InputPolicy receiver(DeviceRole::receiver);
  Check(!receiver.CanReceiveRemoteInput(start), "offline blocks remote input");
  receiver.SetConnected(true);
  Check(receiver.CanReceiveRemoteInput(start), "online receiver accepts input");
  Check(!receiver.CanForwardLocalInput(), "receiver never forwards local input");

  receiver.OnActivity(InputOrigin::local_physical, start);
  Check(!receiver.CanReceiveRemoteInput(start + 999ms), "quiet window blocks");
  Check(receiver.CanReceiveRemoteInput(start + 1s), "quiet boundary is inclusive");
  receiver.OnActivity(InputOrigin::remote_injected, start + 1s);
  Check(receiver.CanReceiveRemoteInput(start + 1001ms),
        "injected activity does not extend local quiet window");

  receiver.OnButton(InputOrigin::local_physical, 42, true, start + 2s);
  receiver.OnButton(InputOrigin::local_physical, 42, true, start + 2100ms);
  Check(!receiver.CanReceiveRemoteInput(start + 10s),
        "held local key blocks even without recent motion");
  receiver.OnButton(InputOrigin::local_physical, 42, false, start + 10s);
  Check(!receiver.CanReceiveRemoteInput(start + 10999ms),
        "release restarts quiet window");
  Check(receiver.CanReceiveRemoteInput(start + 11s),
        "repeat does not require duplicate releases");

  receiver.OnButton(InputOrigin::remote_injected, 99, true, start + 11s);
  Check(receiver.CanReceiveRemoteInput(start + 11s),
        "injected button is not physical local activity");
  receiver.SetSharingPaused(true);
  Check(!receiver.CanReceiveRemoteInput(start + 12s), "pause blocks remote");
  receiver.SetSharingPaused(false);
  receiver.SetConnected(false);
  Check(!receiver.CanReceiveRemoteInput(start + 12s), "disconnect blocks remote");
  Check(receiver.role() == DeviceRole::receiver, "receiver role stays fixed");

  InputPolicy master(DeviceRole::master);
  master.SetConnected(true);
  Check(!master.CanReceiveRemoteInput(start), "master refuses remote injection");
  Check(master.CanForwardLocalInput(), "master can forward when connected");
  master.SetSharingPaused(true);
  Check(!master.CanForwardLocalInput(), "pause blocks forwarding");
  master.SetSharingPaused(false);
  master.SetConnected(false);
  Check(!master.CanForwardLocalInput(), "offline master cannot forward");
  std::cout << checks << " policy checks passed\n";
}

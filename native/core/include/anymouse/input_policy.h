#pragma once

#include <chrono>
#include <cstdint>
#include <optional>
#include <set>

namespace anymouse {

// Fixed for the lifetime of this policy. Changing the input target never changes
// the master role. This class has no OS input hooks or network side effects.
enum class DeviceRole { master, receiver };
enum class InputOrigin { local_physical, remote_injected };

// Used only from the agent's serialized input-state thread.
class InputPolicy {
 public:
  using Clock = std::chrono::steady_clock;
  using TimePoint = Clock::time_point;

  explicit InputPolicy(DeviceRole role);

  void SetConnected(bool connected);
  void SetSharingPaused(bool paused);
  void OnActivity(InputOrigin origin, TimePoint now);
  // Codes belong to the normalized input namespace. Mouse buttons and keyboard
  // keys must have distinct codes. Auto-repeat does not increase the held count.
  void OnButton(InputOrigin origin, std::uint32_t code, bool down, TimePoint now);

  [[nodiscard]] bool CanReceiveRemoteInput(TimePoint now) const;
  [[nodiscard]] bool CanForwardLocalInput() const;
  [[nodiscard]] DeviceRole role() const;

 private:
  const DeviceRole role_;
  bool connected_ = false;
  bool sharing_paused_ = false;
  std::optional<TimePoint> last_local_activity_;
  std::set<std::uint32_t> local_held_;
};

}  // namespace anymouse

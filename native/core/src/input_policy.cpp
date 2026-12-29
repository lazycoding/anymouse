#include "anymouse/input_policy.h"

namespace anymouse {

InputPolicy::InputPolicy(DeviceRole role) : role_(role) {}

void InputPolicy::SetConnected(bool connected) { connected_ = connected; }

void InputPolicy::SetSharingPaused(bool paused) { sharing_paused_ = paused; }

void InputPolicy::OnActivity(InputOrigin origin, TimePoint now) {
  if (origin == InputOrigin::local_physical) {
    last_local_activity_ = now;
  }
}

void InputPolicy::OnButton(InputOrigin origin, std::uint32_t code, bool down,
                           TimePoint now) {
  if (origin != InputOrigin::local_physical) {
    return;
  }
  OnActivity(origin, now);
  if (down) {
    local_held_.insert(code);
  } else {
    local_held_.erase(code);
  }
}

bool InputPolicy::CanReceiveRemoteInput(TimePoint now) const {
  if (role_ != DeviceRole::receiver || !connected_ || sharing_paused_ ||
      !local_held_.empty()) {
    return false;
  }
  return !last_local_activity_ ||
         now - *last_local_activity_ >= std::chrono::seconds(1);
}

bool InputPolicy::CanForwardLocalInput() const {
  return role_ == DeviceRole::master && connected_ && !sharing_paused_;
}

DeviceRole InputPolicy::role() const { return role_; }

}  // namespace anymouse

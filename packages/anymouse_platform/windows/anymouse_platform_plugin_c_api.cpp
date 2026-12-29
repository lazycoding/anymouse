#include "include/anymouse_platform/anymouse_platform_plugin_c_api.h"

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include <memory>

namespace {
class PlatformPlugin final : public flutter::Plugin {
 public:
  explicit PlatformPlugin(flutter::PluginRegistrarWindows* registrar)
      : channel_(std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
            registrar->messenger(), "dev.anymouse/platform",
            &flutter::StandardMethodCodec::GetInstance())) {
    channel_->SetMethodCallHandler(
        [](const auto& call, auto result) {
          if (call.method_name() != "getCapabilities") {
            result->NotImplemented();
            return;
          }
          // Actual agent IPC and OS input adapters are a later M0 step.
          // Registration success must not be presented as input capability.
          result->Success(flutter::EncodableValue(flutter::EncodableMap{
              {flutter::EncodableValue("platform"),
               flutter::EncodableValue("windows")},
              {flutter::EncodableValue("agentConnected"),
               flutter::EncodableValue(false)},
              {flutter::EncodableValue("canCapture"),
               flutter::EncodableValue(false)},
              {flutter::EncodableValue("canInject"),
               flutter::EncodableValue(false)},
              {flutter::EncodableValue("canControlUac"),
               flutter::EncodableValue(false)},
          }));
        });
  }

  ~PlatformPlugin() override { channel_->SetMethodCallHandler(nullptr); }

 private:
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};
}  // namespace

void AnymousePlatformPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  auto* windows_registrar =
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar);
  windows_registrar->AddPlugin(
      std::make_unique<PlatformPlugin>(windows_registrar));
}

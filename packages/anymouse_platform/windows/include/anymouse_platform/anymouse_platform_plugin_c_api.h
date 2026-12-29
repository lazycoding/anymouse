#ifndef ANYMOUSE_PLATFORM_PLUGIN_C_API_H_
#define ANYMOUSE_PLATFORM_PLUGIN_C_API_H_

#include <flutter_plugin_registrar.h>

#ifdef FLUTTER_PLUGIN_IMPL
#define ANYMOUSE_PLUGIN_EXPORT __declspec(dllexport)
#else
#define ANYMOUSE_PLUGIN_EXPORT __declspec(dllimport)
#endif

#if defined(__cplusplus)
extern "C" {
#endif

ANYMOUSE_PLUGIN_EXPORT void AnymousePlatformPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar);

#if defined(__cplusplus)
}
#endif
#endif

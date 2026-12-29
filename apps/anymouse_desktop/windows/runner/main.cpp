#include <windows.h>

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <cstdlib>
#include <memory>

#include "flutter/generated_plugin_registrant.h"

namespace {
std::unique_ptr<flutter::FlutterViewController> controller;

void ResizeFlutterView(HWND parent) {
  if (!controller) {
    return;
  }
  RECT rect{};
  GetClientRect(parent, &rect);
  MoveWindow(controller->view()->GetNativeWindow(), 0, 0,
             rect.right - rect.left, rect.bottom - rect.top, TRUE);
}

LRESULT CALLBACK WindowProc(HWND window, UINT message, WPARAM wparam,
                            LPARAM lparam) {
  if (controller) {
    auto result = controller->HandleTopLevelWindowProc(
        window, message, wparam, lparam);
    if (result) {
      return *result;
    }
  }
  switch (message) {
    case WM_SIZE:
      ResizeFlutterView(window);
      return 0;
    case WM_DPICHANGED: {
      const auto* rect = reinterpret_cast<const RECT*>(lparam);
      SetWindowPos(window, nullptr, rect->left, rect->top,
                   rect->right - rect->left, rect->bottom - rect->top,
                   SWP_NOZORDER | SWP_NOACTIVATE);
      return 0;
    }
    case WM_SETFOCUS:
      if (controller) {
        SetFocus(controller->view()->GetNativeWindow());
      }
      return 0;
    case WM_DESTROY:
      controller.reset();
      PostQuitMessage(0);
      return 0;
    default:
      return DefWindowProc(window, message, wparam, lparam);
  }
}
}  // namespace

int APIENTRY wWinMain(HINSTANCE instance, HINSTANCE, wchar_t*, int show) {
  const auto initialized = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  if (FAILED(initialized)) {
    return EXIT_FAILURE;
  }
  WNDCLASS window_class{};
  window_class.lpfnWndProc = WindowProc;
  window_class.hInstance = instance;
  window_class.lpszClassName = L"ANYMOUSE_DESKTOP";
  window_class.hCursor = LoadCursor(nullptr, IDC_ARROW);
  RegisterClass(&window_class);
  HWND window = CreateWindow(
      window_class.lpszClassName, L"anymouse",
      WS_OVERLAPPEDWINDOW, CW_USEDEFAULT, CW_USEDEFAULT, 1280, 850,
      nullptr, nullptr, instance, nullptr);
  if (!window) {
    CoUninitialize();
    return EXIT_FAILURE;
  }
  flutter::DartProject project(L"data");
  controller = std::make_unique<flutter::FlutterViewController>(1280, 800, project);
  if (!controller->engine() || !controller->view()) {
    DestroyWindow(window);
    CoUninitialize();
    return EXIT_FAILURE;
  }
  RegisterPlugins(controller->engine());
  SetParent(controller->view()->GetNativeWindow(), window);
  ResizeFlutterView(window);
  ShowWindow(window, show);
  controller->ForceRedraw();
  MSG message{};
  int status;
  while ((status = static_cast<int>(GetMessage(&message, nullptr, 0, 0))) > 0) {
    TranslateMessage(&message);
    DispatchMessage(&message);
  }
  controller.reset();
  CoUninitialize();
  return status == -1 ? EXIT_FAILURE : EXIT_SUCCESS;
}

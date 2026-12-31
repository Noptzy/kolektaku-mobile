#include "desktop_window.h"

#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>
#include <netlistmgr.h>
#include <wrl/client.h>

#include <algorithm>

namespace {

constexpr int kSmallestWidth = 480;
constexpr int kSmallestHeight = 640;
constexpr int kFirstWidth = 1440;
constexpr int kFirstHeight = 900;
constexpr wchar_t kStoreKey[] = L"Software\\Kolektaku";
constexpr wchar_t kStoreValue[] = L"Window";
constexpr char kAwakeName[] = "app.kolektaku.mobile/awake";
constexpr char kScreenName[] = "app.kolektaku.mobile/window";

SIZE OuterSize(HWND window, int width, int height) {
  const UINT dpi = FlutterDesktopGetDpiForHWND(window);
  RECT box = {0, 0, MulDiv(width, dpi, 96), MulDiv(height, dpi, 96)};
  AdjustWindowRectExForDpi(&box, WS_OVERLAPPEDWINDOW, FALSE, 0, dpi);
  return {box.right - box.left, box.bottom - box.top};
}

MONITORINFO MonitorOf(HWND window) {
  MONITORINFO info = {sizeof(MONITORINFO)};
  GetMonitorInfo(MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST), &info);
  return info;
}

bool IsOnline() {
  Microsoft::WRL::ComPtr<INetworkListManager> manager;
  if (FAILED(CoCreateInstance(CLSID_NetworkListManager, nullptr, CLSCTX_ALL,
                              IID_PPV_ARGS(&manager)))) {
    return true;
  }
  VARIANT_BOOL connected = VARIANT_TRUE;
  if (FAILED(manager->get_IsConnectedToInternet(&connected))) {
    return true;
  }
  return connected != VARIANT_FALSE;
}

bool Flag(const flutter::MethodCall<flutter::EncodableValue>& call) {
  const auto* value = std::get_if<bool>(call.arguments());
  return value != nullptr && *value;
}

}  // namespace

DesktopWindow::DesktopWindow(HWND window) : window_(window) { Restore(); }

void DesktopWindow::Listen(flutter::BinaryMessenger* messenger) {
  const auto* codec = &flutter::StandardMethodCodec::GetInstance();
  awake_ = std::make_unique<Channel>(messenger, kAwakeName, codec);
  awake_->SetMethodCallHandler([](const auto& call, auto result) {
    if (call.method_name() != "keepOn") {
      result->NotImplemented();
      return;
    }
    const EXECUTION_STATE wanted =
        Flag(call) ? ES_DISPLAY_REQUIRED | ES_SYSTEM_REQUIRED : 0;
    SetThreadExecutionState(ES_CONTINUOUS | wanted);
    result->Success();
  });
  screen_ = std::make_unique<Channel>(messenger, kScreenName, codec);
  screen_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() == "fullscreen") {
      SetFullscreen(Flag(call));
      result->Success();
    } else if (call.method_name() == "online") {
      result->Success(flutter::EncodableValue(IsOnline()));
    } else {
      result->NotImplemented();
    }
  });
}

void DesktopWindow::StopListening() {
  awake_ = nullptr;
  screen_ = nullptr;
}

void DesktopWindow::LimitSize(HWND window, MINMAXINFO* info) {
  const SIZE least = OuterSize(window, kSmallestWidth, kSmallestHeight);
  info->ptMinTrackSize = {least.cx, least.cy};
}

void DesktopWindow::Remember() {
  WINDOWPLACEMENT place = {sizeof(WINDOWPLACEMENT)};
  if (fullscreen_) {
    place = before_;
  } else if (!GetWindowPlacement(window_, &place)) {
    return;
  }
  RegSetKeyValue(HKEY_CURRENT_USER, kStoreKey, kStoreValue, REG_BINARY, &place,
                 sizeof(place));
}

void DesktopWindow::Restore() {
  WINDOWPLACEMENT place = {};
  DWORD size = sizeof(place);
  const LSTATUS read = RegGetValue(HKEY_CURRENT_USER, kStoreKey, kStoreValue,
                                   RRF_RT_REG_BINARY, nullptr, &place, &size);
  if (read != ERROR_SUCCESS || size != sizeof(place) ||
      place.length != sizeof(place)) {
    PlaceInMiddle();
    return;
  }
  if (place.showCmd == SW_SHOWMAXIMIZED) {
    show_command_ = SW_SHOWMAXIMIZED;
  }
  place.showCmd = SW_HIDE;
  SetWindowPlacement(window_, &place);
}

void DesktopWindow::PlaceInMiddle() {
  const RECT room = MonitorOf(window_).rcWork;
  const SIZE wanted = OuterSize(window_, kFirstWidth, kFirstHeight);
  const LONG width = std::min(wanted.cx, (room.right - room.left) * 9 / 10);
  const LONG height = std::min(wanted.cy, (room.bottom - room.top) * 9 / 10);
  SetWindowPos(window_, nullptr, (room.left + room.right - width) / 2,
               (room.top + room.bottom - height) / 2, width, height,
               SWP_NOZORDER | SWP_NOACTIVATE);
}

void DesktopWindow::SetFullscreen(bool on) {
  if (on == fullscreen_) {
    return;
  }
  const LONG_PTR style = GetWindowLongPtr(window_, GWL_STYLE);
  constexpr UINT flags = SWP_NOOWNERZORDER | SWP_FRAMECHANGED;
  if (on) {
    GetWindowPlacement(window_, &before_);
    const RECT whole = MonitorOf(window_).rcMonitor;
    fullscreen_ = true;
    SetWindowLongPtr(window_, GWL_STYLE, style & ~WS_OVERLAPPEDWINDOW);
    SetWindowPos(window_, HWND_TOP, whole.left, whole.top,
                 whole.right - whole.left, whole.bottom - whole.top, flags);
  } else {
    fullscreen_ = false;
    SetWindowLongPtr(window_, GWL_STYLE, style | WS_OVERLAPPEDWINDOW);
    SetWindowPlacement(window_, &before_);
    SetWindowPos(window_, nullptr, 0, 0, 0, 0,
                 flags | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER);
  }
}

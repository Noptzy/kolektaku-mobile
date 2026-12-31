#ifndef RUNNER_DESKTOP_WINDOW_H_
#define RUNNER_DESKTOP_WINDOW_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>

class DesktopWindow {
 public:
  explicit DesktopWindow(HWND window);

  void Listen(flutter::BinaryMessenger* messenger);
  void StopListening();
  void Remember();
  int ShowCommand() const { return show_command_; }

  static void LimitSize(HWND window, MINMAXINFO* info);

 private:
  using Channel = flutter::MethodChannel<flutter::EncodableValue>;

  void Restore();
  void PlaceInMiddle();
  void SetFullscreen(bool on);

  HWND window_;
  bool fullscreen_ = false;
  int show_command_ = SW_SHOWNORMAL;
  WINDOWPLACEMENT before_ = {sizeof(WINDOWPLACEMENT)};
  std::unique_ptr<Channel> awake_;
  std::unique_ptr<Channel> screen_;
};

#endif

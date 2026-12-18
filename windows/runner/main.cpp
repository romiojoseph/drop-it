#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <string>

#include "flutter_window.h"
#include "utils.h"

namespace {

bool RegisterDropItUrlProtocol() {
  std::vector<wchar_t> executable_path(32768);
  const DWORD path_length = ::GetModuleFileNameW(
      nullptr, executable_path.data(),
      static_cast<DWORD>(executable_path.size()));
  if (path_length == 0 || path_length >= executable_path.size()) {
    ::OutputDebugStringW(L"DropIt could not resolve its executable path.\n");
    return false;
  }

  const std::wstring protocol_key =
      L"Software\\Classes\\dropit";
  HKEY protocol_handle = nullptr;
  if (::RegCreateKeyExW(HKEY_CURRENT_USER, protocol_key.c_str(), 0, nullptr,
                        REG_OPTION_NON_VOLATILE, KEY_WRITE, nullptr,
                        &protocol_handle, nullptr) != ERROR_SUCCESS) {
    ::OutputDebugStringW(L"DropIt could not register its URL protocol.\n");
    return false;
  }

  const wchar_t protocol_description[] = L"URL:DropIt Protocol";
  const wchar_t empty_value[] = L"";
  const DWORD description_size = sizeof(protocol_description);
  const DWORD empty_size = sizeof(empty_value);
  LONG result = ::RegSetValueExW(
      protocol_handle, nullptr, 0, REG_SZ,
      reinterpret_cast<const BYTE*>(protocol_description), description_size);
  if (result == ERROR_SUCCESS) {
    result = ::RegSetValueExW(
        protocol_handle, L"URL Protocol", 0, REG_SZ,
        reinterpret_cast<const BYTE*>(empty_value), empty_size);
  }
  ::RegCloseKey(protocol_handle);
  if (result != ERROR_SUCCESS) {
    ::OutputDebugStringW(L"DropIt could not configure its URL protocol.\n");
    return false;
  }

  HKEY command_handle = nullptr;
  if (::RegCreateKeyExW(
          HKEY_CURRENT_USER,
          L"Software\\Classes\\dropit\\shell\\open\\command", 0, nullptr,
          REG_OPTION_NON_VOLATILE, KEY_WRITE, nullptr, &command_handle,
          nullptr) != ERROR_SUCCESS) {
    ::OutputDebugStringW(L"DropIt could not register its URL command.\n");
    return false;
  }

  const std::wstring command =
      L"\"" + std::wstring(executable_path.data(), path_length) + L"\" \"%1\"";
  result = ::RegSetValueExW(
      command_handle, nullptr, 0, REG_SZ,
      reinterpret_cast<const BYTE*>(command.c_str()),
      static_cast<DWORD>((command.size() + 1) * sizeof(wchar_t)));
  ::RegCloseKey(command_handle);
  if (result != ERROR_SUCCESS) {
    ::OutputDebugStringW(L"DropIt could not configure its URL command.\n");
    return false;
  }
  return true;
}

std::wstring GetRunnerSiblingPath(const wchar_t* filename) {
  std::vector<wchar_t> module_path(32768);
  const DWORD length = ::GetModuleFileNameW(
      nullptr, module_path.data(), static_cast<DWORD>(module_path.size()));
  if (length == 0 || length >= module_path.size()) return {};

  std::wstring path(module_path.data(), length);
  const size_t separator = path.find_last_of(L"\\/");
  if (separator == std::wstring::npos) return {};
  path.resize(separator + 1);
  path.append(filename);
  return path;
}

std::string JsonEscape(const std::wstring& value) {
  const std::string utf8 = Utf8FromUtf16(value.c_str());
  std::string escaped;
  escaped.reserve(utf8.size());
  for (const char character : utf8) {
    if (character == '\\' || character == '"') escaped.push_back('\\');
    escaped.push_back(character);
  }
  return escaped;
}

bool WriteNativeHostManifest(const std::wstring& manifest_path,
                             const std::wstring& host_path) {
  const std::string host_path_json = JsonEscape(host_path);
  if (host_path_json.empty()) return false;

  const std::string manifest =
      "{\"name\":\"com.dropit.native_host\","
      "\"description\":\"DropIt browser extension host\","
      "\"path\":\"" +
      host_path_json +
      "\",\"type\":\"stdio\","
      "\"allowed_origins\":["
      "\"chrome-extension://njbacdioojppboplflbfjefnnpojaboi/\"]}";

  HANDLE file = ::CreateFileW(
      manifest_path.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS,
      FILE_ATTRIBUTE_NORMAL, nullptr);
  if (file == INVALID_HANDLE_VALUE) return false;

  DWORD bytes_written = 0;
  const BOOL written = ::WriteFile(
      file, manifest.data(), static_cast<DWORD>(manifest.size()),
      &bytes_written, nullptr);
  ::CloseHandle(file);
  return written && bytes_written == manifest.size();
}

bool RegisterNativeHostForBrowser(const wchar_t* registry_path,
                                  const std::wstring& manifest_path) {
  HKEY host_key = nullptr;
  if (::RegCreateKeyExW(HKEY_CURRENT_USER, registry_path, 0, nullptr,
                        REG_OPTION_NON_VOLATILE, KEY_WRITE, nullptr, &host_key,
                        nullptr) != ERROR_SUCCESS) {
    return false;
  }

  const LONG result = ::RegSetValueExW(
      host_key, nullptr, 0, REG_SZ,
      reinterpret_cast<const BYTE*>(manifest_path.c_str()),
      static_cast<DWORD>((manifest_path.size() + 1) * sizeof(wchar_t)));
  ::RegCloseKey(host_key);
  return result == ERROR_SUCCESS;
}

std::wstring GetNativeHostManifestPath() {
  std::vector<wchar_t> local_app_data(32768);
  const DWORD length = ::GetEnvironmentVariableW(
      L"LOCALAPPDATA", local_app_data.data(),
      static_cast<DWORD>(local_app_data.size()));
  if (length == 0 || length >= local_app_data.size()) return {};

  std::wstring directory(local_app_data.data(), length);
  directory.append(L"\\DropIt");
  if (!::CreateDirectoryW(directory.c_str(), nullptr) &&
      ::GetLastError() != ERROR_ALREADY_EXISTS) {
    return {};
  }
  directory.append(L"\\dropit_native_host.json");
  return directory;
}

bool RegisterDropItNativeMessagingHost() {
  const std::wstring host_path =
      GetRunnerSiblingPath(L"dropit_native_host.exe");
  const std::wstring manifest_path = GetNativeHostManifestPath();
  if (host_path.empty() || manifest_path.empty() ||
      ::GetFileAttributesW(host_path.c_str()) == INVALID_FILE_ATTRIBUTES ||
      !WriteNativeHostManifest(manifest_path, host_path)) {
    ::OutputDebugStringW(
        L"DropIt could not prepare its browser native messaging host.\n");
    return false;
  }

  const bool chrome_registered = RegisterNativeHostForBrowser(
      L"Software\\Google\\Chrome\\NativeMessagingHosts\\com.dropit.native_host",
      manifest_path);
  const bool edge_registered = RegisterNativeHostForBrowser(
      L"Software\\Microsoft\\Edge\\NativeMessagingHosts\\com.dropit.native_host",
      manifest_path);
  if (!chrome_registered && !edge_registered) {
    ::OutputDebugStringW(
        L"DropIt could not register its browser native messaging host.\n");
    return false;
  }
  return true;
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  RegisterDropItUrlProtocol();
  RegisterDropItNativeMessagingHost();

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"DropIt", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}

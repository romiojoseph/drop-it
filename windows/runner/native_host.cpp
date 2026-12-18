#include <windows.h>

#include <fcntl.h>
#include <io.h>
#include <stdint.h>

#include <iostream>
#include <string>
#include <string_view>
#include <vector>

namespace {

constexpr uint32_t kMaxMessageBytes = 32768;

bool ReadPayload(std::string_view message, std::string* payload) {
  const size_t key_position = message.find("\"payload\"");
  if (key_position == std::string_view::npos) return false;

  const size_t colon_position = message.find(':', key_position + 9);
  if (colon_position == std::string_view::npos) return false;

  size_t value_position = colon_position + 1;
  while (value_position < message.size() &&
         (message[value_position] == ' ' || message[value_position] == '\t' ||
          message[value_position] == '\r' || message[value_position] == '\n')) {
    ++value_position;
  }
  if (value_position == message.size() || message[value_position] != '"') {
    return false;
  }

  ++value_position;
  while (value_position < message.size() &&
         message[value_position] != '"') {
    const char character = message[value_position++];
    const bool is_base64url =
        (character >= 'A' && character <= 'Z') ||
        (character >= 'a' && character <= 'z') ||
        (character >= '0' && character <= '9') || character == '-' ||
        character == '_';
    if (!is_base64url || payload->size() >= 24000) return false;
    payload->push_back(character);
  }
  return value_position < message.size() && !payload->empty();
}

bool WriteResponse(bool ok) {
  const std::string response = ok ? "{\"ok\":true}" : "{\"ok\":false}";
  const uint32_t size = static_cast<uint32_t>(response.size());
  std::cout.write(reinterpret_cast<const char*>(&size), sizeof(size));
  std::cout.write(response.data(), response.size());
  std::cout.flush();
  return std::cout.good();
}

std::wstring GetSiblingPath(const wchar_t* filename) {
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

bool LaunchDropIt(const std::string& payload) {
  const std::wstring executable = GetSiblingPath(L"DropIt.exe");
  if (executable.empty() ||
      ::GetFileAttributesW(executable.c_str()) == INVALID_FILE_ATTRIBUTES) {
    return false;
  }

  std::wstring url = L"dropit://add?payload=";
  for (const char character : payload) {
    url.push_back(static_cast<wchar_t>(character));
  }
  std::wstring command =
      L"\"" + executable + L"\" \"" + url + L"\"";
  std::vector<wchar_t> mutable_command(command.begin(), command.end());
  mutable_command.push_back(L'\0');

  STARTUPINFOW startup_info{};
  startup_info.cb = sizeof(startup_info);
  PROCESS_INFORMATION process_info{};
  const BOOL launched = ::CreateProcessW(
      executable.c_str(), mutable_command.data(), nullptr, nullptr, FALSE,
      DETACHED_PROCESS | CREATE_NEW_PROCESS_GROUP, nullptr, nullptr,
      &startup_info, &process_info);
  if (!launched) return false;

  ::CloseHandle(process_info.hThread);
  ::CloseHandle(process_info.hProcess);
  return true;
}

}  // namespace

int main() {
  _setmode(_fileno(stdin), _O_BINARY);
  _setmode(_fileno(stdout), _O_BINARY);

  uint32_t message_size = 0;
  std::cin.read(reinterpret_cast<char*>(&message_size), sizeof(message_size));
  if (std::cin.gcount() != sizeof(message_size) ||
      message_size == 0 || message_size > kMaxMessageBytes) {
    return EXIT_FAILURE;
  }

  std::string message(message_size, '\0');
  std::cin.read(message.data(), message_size);
  if (std::cin.gcount() != message_size) return EXIT_FAILURE;

  std::string payload;
  const bool launched =
      ReadPayload(message, &payload) && LaunchDropIt(payload);
  return WriteResponse(launched) ? EXIT_SUCCESS : EXIT_FAILURE;
}

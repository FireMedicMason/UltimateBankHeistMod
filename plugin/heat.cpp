// vault_drill_heat.asi: ends the police's "heat" (the red stars) after the alarm bypass is won. No menu or window.
//
// VISE Luau cannot write game memory, so the mod only counts its requests in its saved data
// (scripts\.data\vault_drill.json, "heat_clear"). This plugin watches that file and, when the number changes, sets the
// heat tier of every police record to 0, which the game takes as "Heat cleared".
//
// The record layout and the search (heat_scan.h) are from Kerosene (MIT, KEROSENE-LICENSE.txt), research by Gamen0ut,
// checked there on game build 1.0.2.1. Only memory that matches the whole record is written.
#include <windows.h>

#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <string>

#include "heat_scan.h"

namespace {

std::wstring g_data, g_log;
std::atomic<bool> g_stop{false};

void log(const char* format, ...) {
    FILE* f = nullptr;
    if (_wfopen_s(&f, g_log.c_str(), L"a") || !f) return;
    SYSTEMTIME t;
    GetLocalTime(&t);
    fprintf(f, "[%02d:%02d:%02d] ", t.wHour, t.wMinute, t.wSecond);
    va_list args;
    va_start(args, format);
    vfprintf(f, format, args);
    va_end(args);
    fputc('\n', f);
    fclose(f);
}

// The mod's request count: 0 when there is none yet, -1 when the file could not be read whole (being written).
long long requests() {
    HANDLE h = CreateFileW(g_data.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr,
                           OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h == INVALID_HANDLE_VALUE) {
        const DWORD e = GetLastError();
        return e == ERROR_FILE_NOT_FOUND || e == ERROR_PATH_NOT_FOUND ? 0 : -1;
    }
    std::string text;
    char buffer[4096];
    DWORD got = 0;
    while (text.size() < (1u << 20) && ReadFile(h, buffer, sizeof buffer, &got, nullptr) && got) text.append(buffer, got);
    CloseHandle(h);
    const size_t last = text.find_last_not_of(" \t\r\n");
    if (last == std::string::npos || text[last] != '}') return -1;
    size_t at = text.find("\"heat_clear\"");
    if (at == std::string::npos) return 0;
    at = text.find(':', at);
    return at == std::string::npos ? -1 : static_cast<long long>(strtod(text.c_str() + at + 1, nullptr));
}

// One search; how many police records had their heat ended.
int clearOnce() {
    int cleared = 0;
    heatscan::Stats stats;
    const ULONGLONG start = GetTickCount64();
    heatscan::search(heatscan::kScanFrom, heatscan::kScanTo, heatscan::Pages::Resident, nullptr, 0, g_stop, stats,
                     [&](uintptr_t record, uint32_t) {
                         uint32_t tier = 0;  // read again right before the write, which only replaces that value
                         if (heatscan::isRecord(record, &tier) && heatscan::swap32(record + heatscan::kTierOff, tier, 0)) {
                             ++cleared;
                             log("heat level %d ended", heatscan::tierOf(tier));
                         }
                         return cleared < 32;
                     });
    log("searched %llu MB in %llu ms: %d police record(s) cleared", stats.searched >> 20, GetTickCount64() - start, cleared);
    return cleared;
}

DWORD WINAPI watch(LPVOID) {
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL);  // the game's threads first
    long long seen = requests();                                          // a request from an earlier session is not acted on
    log("started");
    while (!g_stop) {
        Sleep(500);
        const long long now = requests();
        if (now < 0 || now == seen) continue;
        const bool first = seen < 0;
        seen = now;
        if (first || now == 0) continue;
        log("request %lld", now);
        // the game may only make the record a moment after the stars go, so look again while there is none
        for (const DWORD wait : {0u, 3000u, 7000u}) {
            Sleep(wait);
            if (clearOnce() > 0) break;
        }
    }
    return 0;
}

}  // namespace

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, LPVOID) {
    if (reason != DLL_PROCESS_ATTACH) return TRUE;
    DisableThreadLibraryCalls(self);
    // the watching thread runs this code for as long as the game does
    HMODULE pinned = nullptr;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_PIN,
                       reinterpret_cast<LPCWSTR>(&watch), &pinned);
    wchar_t path[MAX_PATH * 4];
    const DWORD n = GetModuleFileNameW(self, path, MAX_PATH * 4);
    if (!n || n >= MAX_PATH * 4) return TRUE;
    const std::wstring file(path, n);
    const std::wstring plugins = file.substr(0, file.find_last_of(L'\\'));
    const std::wstring root = plugins.substr(0, plugins.find_last_of(L'\\'));
    g_data = root + L"\\scripts\\.data\\vault_drill.json";
    g_log = plugins + L"\\vault_drill_heat.log";
    if (HANDLE t = CreateThread(nullptr, 0, watch, nullptr, 0, nullptr)) CloseHandle(t);
    return TRUE;
}

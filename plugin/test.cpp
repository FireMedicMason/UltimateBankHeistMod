// Loads the built .asi against a fake runner folder and fake police records in this process: build.ps1 runs it.
#include <windows.h>

#include <cstdio>
#include <cstring>
#include <string>

#include "heat_scan.h"

int failures = 0;
void expect(bool ok, const char* what) {
    printf("%s %s\n", ok ? "PASS" : "FAIL", what);
    failures += !ok;
}

void write(const std::wstring& path, const char* text) {
    FILE* f = nullptr;
    _wfopen_s(&f, path.c_str(), L"w");
    fputs(text, f);
    fclose(f);
}

void make(uint8_t* r, uint32_t tier, uint32_t tag, uint32_t head1) {
    const uint32_t head[2] = {1, head1}, pair[2] = {6, 6}, t[2] = {tier, tag};
    memcpy(r, head, 8);
    memcpy(r + heatscan::kPairOff, pair, 8);
    memcpy(r + heatscan::kTierOff, t, 8);
}

uint32_t tierAt(const uint8_t* r) {
    uint32_t t;
    memcpy(&t, r + heatscan::kTierOff, 4);
    return t;
}

int wmain(int argc, wchar_t** argv) {  // argv[1]: an empty folder, argv[2]: the .asi
    if (argc != 3) return 2;
    const std::wstring root = argv[1];
    for (const wchar_t* d : {L"\\plugins", L"\\scripts", L"\\scripts\\.data"}) CreateDirectoryW((root + d).c_str(), nullptr);
    const std::wstring asi = root + L"\\plugins\\vault_drill_heat.asi", data = root + L"\\scripts\\.data\\vault_drill.json";
    if (!CopyFileW(argv[2], asi.c_str(), FALSE)) return 2;

    // the plugin only looks below 8 GB, where the game's records are
    auto* mem = static_cast<uint8_t*>(VirtualAlloc(reinterpret_cast<void*>(0x30000000), 0x10000, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE));
    if (!mem) return 2;
    uint8_t *one = mem + 0x100, *two = mem + 0x2000, *other = mem + 0x4000, *wrong = mem + 0x6000;
    make(one, heatscan::kTiers[2], heatscan::kTierTag, 1);
    make(two, heatscan::kTiers[0], heatscan::kTierTag, 1);
    make(other, heatscan::kTiers[2], 0x12345678, 1);             // no tag
    make(wrong, heatscan::kTiers[2], heatscan::kTierTag, 7);     // not a record head

    write(data, "{\"charges\":1,\"heat_clear\":4}");
    expect(LoadLibraryW(asi.c_str()) != nullptr, "plugin loads");
    Sleep(2000);
    expect(tierAt(one) == heatscan::kTiers[2], "a request left from before the game started is ignored");
    write(data, "{\"charges\":1,\"heat_clear\":5");  // half written
    Sleep(1500);
    expect(tierAt(one) == heatscan::kTiers[2], "a half-written file is ignored");
    write(data, "{\"charges\":1,\"heat_clear\":5}");
    for (int i = 0; i < 300 && (tierAt(one) || tierAt(two)); ++i) Sleep(100);
    expect(!tierAt(one) && !tierAt(two), "a new request ends the heat in every record");
    expect(tierAt(other) == heatscan::kTiers[2], "memory without the tag is left alone");
    expect(tierAt(wrong) == heatscan::kTiers[2], "memory without a record head is left alone");
    return failures ? 1 : 0;
}

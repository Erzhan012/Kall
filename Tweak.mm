// fog.mm, arm64 iOS dylib, IL2CPP StickWar3
#import <Foundation/Foundation.h>
#include <mach-o/dyld.h>
#include <stdint.h>
#include <string.h>
#include "dobby.h"

// RVA из script.json (Il2CppDumper). Регенить при каждом патче.
namespace off {
    constexpr uintptr_t FogOfWar_HasFogOfWar          = 33317868;
    constexpr uintptr_t FogOfWarView_get_IsShown      = 33318212;
    constexpr uintptr_t FogOfWarView_ManagedTick      = 33319640;
    constexpr uintptr_t FogOfWarView_UpdateVisibility = 33321224;
    constexpr uintptr_t EffectsListener_HiddenByFog   = 34287820;
    // поле из dump.cs: public bool alwaysVisible; // 0x50
    constexpr uintptr_t FogOfWarView_alwaysVisible    = 0x50;
}

struct Vec3 { float x, y, z; };
struct MethodInfo;

static uintptr_t g_base = 0;

static inline void* at(uintptr_t rva) { return (void*)(g_base + rva); }

static inline void set_always_visible(void* self, bool v) {
    *(volatile bool*)((uint8_t*)self + off::FogOfWarView_alwaysVisible) = v;
}

// оригиналы
static bool (*o_HasFogOfWar)(void* self, MethodInfo* m);
static bool (*o_get_IsShown)(void* self, MethodInfo* m);
static void (*o_ManagedTick)(void* self, MethodInfo* m);
static void (*o_UpdateVisibility)(void* self, bool shouldShow, MethodInfo* m);
static bool (*o_HiddenByFog)(void* self, void* frame, Vec3 pos, MethodInfo* m);

// хуки
static bool h_HasFogOfWar(void* self, MethodInfo* m) {
    return false;                                  // оверлей тумана выключен
}

static bool h_get_IsShown(void* self, MethodInfo* m) {
    return true;
}

static void h_ManagedTick(void* self, MethodInfo* m) {
    set_always_visible(self, true);                // alwaysVisible = true каждый тик
    o_ManagedTick(self, m);
}

static void h_UpdateVisibility(void* self, bool shouldShow, MethodInfo* m) {
    o_UpdateVisibility(self, true, m);             // форс видимости юнитов
}

static bool h_HiddenByFog(void* self, void* frame, Vec3 pos, MethodInfo* m) {
    return false;                                  // эффекты не режутся туманом
}

extern "C" void fog_disable(void) {
    if (!g_base) return;

    int r = 0;
    r |= DobbyHook(at(off::FogOfWar_HasFogOfWar),          (void*)h_HasFogOfWar,      (void**)&o_HasFogOfWar);
    r |= DobbyHook(at(off::FogOfWarView_get_IsShown),      (void*)h_get_IsShown,      (void**)&o_get_IsShown);
    r |= DobbyHook(at(off::FogOfWarView_ManagedTick),      (void*)h_ManagedTick,      (void**)&o_ManagedTick);
    r |= DobbyHook(at(off::FogOfWarView_UpdateVisibility), (void*)h_UpdateVisibility, (void**)&o_UpdateVisibility);
    r |= DobbyHook(at(off::EffectsListener_HiddenByFog),   (void*)h_HiddenByFog,      (void**)&o_HiddenByFog);

    NSLog(@"[fog] disable %s", r == 0 ? "ok" : "FAILED (check RVAs)");
}

__attribute__((constructor))
static void fog_entry(void) {
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char* name = _dyld_get_image_name(i);
        if (name && strstr(name, "UnityFramework")) {
            g_base = (uintptr_t)_dyld_get_image_header(i);
            break;
        }
    }
    fog_disable();
}

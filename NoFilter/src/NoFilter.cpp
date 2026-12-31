// SPDX-License-Identifier: GPL-3.0-only
// Port of keiranross/nofilter (a7ced02), 2026-12-31.
// Uses Kerosene's addon API for controls, persistence and picture ownership.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include "kerosene_addon.h"

KEROSENE_ADDON_MANIFEST("local.nofilter", "No Filter", "1.0.0", 4);

namespace {
enum Group { Vignette, Colour, Grain, Lens, Haze };
struct Filter {
    const char* label;
    const char* description;
    int initial;
    int keep = 0;
    KeroItem row = 0;
};

Filter filters[] = {
    {"暗角与渐变", "调节边缘和画面上方的阴影。0% 去除，100% 保留原效果。", 0},
    {"黄绿色调", "调节原有的暖色温与绿色偏移。0% 去除，100% 保留原效果。", 0},
    {"胶片颗粒", "调节画面噪点。0% 去除，100% 保留原效果。", 100},
    {"镜头色差与畸变", "调节边缘彩边和镜头形变。0% 去除，100% 保留原效果。", 100},
    {"热浪", "调节路面和地表的热空气波动。0% 去除，100% 保留原效果。", 100},
};

struct Variable {
    Group group;
    const char* name;
    float neutral;
    float base = 0;
    bool held = false;
    int error = KEROSENE_OK;
};

Variable variables[] = {
    {Vignette, "postfx_vignette_intensity", 0},
    {Vignette, "postfx_grad_top_col_mult", 1},
    {Vignette, "postfx_grad_middle_col_mult", 1},
    {Vignette, "postfx_grad_bottom_col_mult", 1},
    {Vignette, "postfx_grad_top_dynamic_mult", 0},
    {Vignette, "postfx_grad_middle_dynamic_mult", 0},
    {Vignette, "postfx_grad_bot_dynamic_mult", 0},
    {Vignette, "postfx_grad_left_dynamic_mult", 0},
    {Vignette, "postfx_grad_center_dynamic_mult", 0},
    {Vignette, "postfx_grad_right_dynamic_mult", 0},
    {Vignette, "postfx_grad_dynamic_contrast_heuristic_enable", 0},
    {Colour, "color_temperature_target", 0},
    {Colour, "color_temperature_tint", 0},
    {Grain, "postfx_noise", 0},
    {Lens, "chrom_aberration_coeff", 0},
    {Lens, "chrom_aberration_coeff2", 0},
    {Lens, "lens_dist_coeff", 0},
    {Lens, "lens_dist_cube_coeff", 0},
    {Haze, "hh_ly1_minIntensity", 0},
    {Haze, "hh_ly1_maxIntensity", 0},
    {Haze, "hh_ly2_minIntensity", 0},
    {Haze, "hh_ly2_maxIntensity", 0},
    {Haze, "hh_ly3_minIntensity", 0},
    {Haze, "hh_ly3_maxIntensity", 0},
    {Haze, "hh_ly4_minIntensity", 0},
    {Haze, "hh_ly4_maxIntensity", 0},
};

struct Session {
    const KeroseneApiV1* api = nullptr;
    KeroItem master = 0;
    bool enabled = true;
    bool comparing = false;
    bool liveBase = false;
    bool dirty = true;
    double follow = 0;
    double retry = 0;
    int applied = 0;
    int requested = 0;
} state;

void report(Variable& var, int result) {
    if (result == var.error) return;
    var.error = result;
    if (result == KEROSENE_OK) return;
    char message[144];
    std::snprintf(message, sizeof message, "%s: picture API error %d", var.name, result);
    state.api->log(state.api->context, KEROSENE_LOG_WARNING, message);
}

void release(Variable& var) {
    if (var.held) {
        int result = state.api->picture_value_clear(state.api->context, var.name);
        report(var, result);
        if (result == KEROSENE_OK) var.held = false;
    } else {
        var.error = KEROSENE_OK;
    }
}

void apply(Variable& var, int keep) {
    const auto* api = state.api;
    // VISE returns the unmodified frame. Native ViceHook reads back our
    // own override, so keep its original sample until the next release.
    if (!var.held || (state.liveBase && keep > 0)) {
        float sample = 0;
        int result = api->picture_value_get(api->context, var.name, &sample);
        if (result == KEROSENE_OK && !std::isfinite(sample)) result = KEROSENE_ERROR;
        if (result != KEROSENE_OK) {
            report(var, result);
            return;
        }
        var.base = sample;
    }
    float target = var.neutral + (var.base - var.neutral) * (keep / 100.0f);
    int result = api->picture_value_set(api->context, var.name, target);
    report(var, result);
    if (result == KEROSENE_OK) var.held = true;
}

void tick(void*, double dt) {
    state.follow += dt;
    state.retry += dt;
    const bool full = state.dirty || state.retry >= 2.0;
    if (!full && (!state.liveBase || state.follow < 0.1)) return;
    state.follow = 0;
    if (full) state.retry = 0;
    state.dirty = false;
    const int previousApplied = state.applied;
    const int previousRequested = state.requested;
    state.applied = state.requested = 0;
    const bool active = state.enabled && !state.comparing;

    // Free unused slots first, including when the user lowered the quota.
    if (full) {
        for (auto& var : variables) {
            if (!active || filters[var.group].keep == 100) release(var);
        }
    }
    if (!active) return;
    for (auto& var : variables) {
        const int keep = filters[var.group].keep;
        if (keep == 100) continue;
        ++state.requested;
        if (full || (keep > 0 && var.error == KEROSENE_OK)) apply(var, keep);
        if (var.held && var.error == KEROSENE_OK) ++state.applied;
    }
    if (previousApplied != state.applied || previousRequested != state.requested) {
        char line[96];
        std::snprintf(line, sizeof line, "No Filter: %d/%d picture values applied", state.applied, state.requested);
        state.api->log(state.api->context, KEROSENE_LOG_INFO, line);
    }
}

void enable(void*, int32_t on) {
    state.enabled = on != 0;
    state.comparing = false;
    state.dirty = true;
}

void strength(void* user, int32_t keep) {
    static_cast<Filter*>(user)->keep = std::clamp<int>(keep, 0, 100);
    state.dirty = true;
}

void compare(void*) {
    const auto* api = state.api;
    if (!state.enabled) {
        api->notify(api->context, "请先启用 No Filter");
        return;
    }
    state.comparing = !state.comparing;
    state.dirty = true;
    api->notify(api->context, state.comparing ? "已暂停 No Filter，显示原效果" : "已恢复 No Filter 设置");
}

void hotkey(void*, KeroHotkey, uint32_t event) {
    if (event == KEROSENE_HOTKEY_DOWN) compare(nullptr);
}

void effectsOff(void*, const KeroEventV1*) {
    enable(nullptr, 0);
    state.api->item_set_toggle(state.api->context, state.master, 0);
}

void reset(void*) {
    for (auto& f : filters) {
        strength(&f, f.initial);
        state.api->item_set_int(state.api->context, f.row, f.initial);
    }
    enable(nullptr, 1);
    state.api->item_set_toggle(state.api->context, state.master, 1);
}

void status(void*, char* out, uint32_t capacity) {
    if (!state.enabled) std::snprintf(out, capacity, "已关闭");
    else if (state.comparing) std::snprintf(out, capacity, "原效果对比中");
    else if (state.dirty) std::snprintf(out, capacity, "正在应用");
    else if (!state.requested) std::snprintf(out, capacity, "全部保留");
    else std::snprintf(out, capacity, "已应用 %d/%d", state.applied, state.requested);
}

bool createMenu() {
    const auto* api = state.api;
    void* c = api->context;
    const KeroMenu page = api->menu_create(c, "No Filter");
    if (!page) return false;
    state.master = api->add_toggle(c, page, "启用去滤镜", "关闭时释放本扩展的所有画面参数。", 1, enable, nullptr);
    if (!state.master || api->item_set_saved(c, state.master, 1) != KEROSENE_OK) return false;
    const char* help = state.liveBase ? "部分保留时，每秒跟随游戏原值更新 10 次。"
                                     : "部分保留时使用启用前的原值。切换原效果再切回可重新取样。";
    if (!api->add_info(c, page, "画面参数", help, status, nullptr)) return false;
    for (auto& f : filters) {
        f.keep = f.initial;
        f.row = api->add_int(c, page, f.label, f.description, f.initial, 0, 100, 1, "保留 %d%%", strength, &f);
        if (!f.row || api->item_set_saved(c, f.row, 1) != KEROSENE_OK) return false;
    }
    if (!api->add_action(c, page, "切换原效果", "暂时释放画面参数，再按一次恢复当前设置。", compare, nullptr)) return false;
    KeroHotkeyDescV1 key{};
    key.size = sizeof key;
    key.id = "compare";
    key.name = "原效果对比键";
    key.description = "关闭菜单后按此键对比画面，可重新绑定。";
    key.key = 'U';
    key.callback = hotkey;
    const KeroHotkey handle = api->register_hotkey(c, &key);
    if (handle) api->add_hotkey_row(c, page, handle);
    else api->log(c, KEROSENE_LOG_WARNING, "Compare hotkey unavailable. Use the menu action.");
    return api->add_action(c, page, "恢复默认设置", "启用去滤镜，只去除暗角、渐变和黄绿色调。", reset, nullptr) != 0;
}
} // namespace

extern "C" KEROSENE_EXPORT int32_t KEROSENE_CALL kerosene_addon_info(KeroseneAddonInfoV1* out) {
    if (!out || out->size < sizeof *out) return KEROSENE_BAD_ARG;
    const auto& manifest = kerosene_addon_manifest;
    out->abi_major = manifest.abi_major;
    out->abi_minor = manifest.abi_minor;
    out->flags = 0;
    std::snprintf(out->id, sizeof out->id, "%s", manifest.id);
    std::snprintf(out->name, sizeof out->name, "%s", manifest.name);
    std::snprintf(out->version, sizeof out->version, "%s", manifest.version);
    return KEROSENE_OK;
}

extern "C" KEROSENE_EXPORT int32_t KEROSENE_CALL kerosene_addon_init(const KeroseneApiV1* api) {
    if (!api || !KEROSENE_API_HAS(api, picture_value_clear) ||
        api->abi_major != KEROSENE_ADDON_ABI_MAJOR || api->abi_minor < kerosene_addon_manifest.abi_minor ||
        !api->picture_value_get || !api->picture_value_set || !api->picture_value_clear)
        return KEROSENE_UNSUPPORTED_ABI;

    char why[256]{};
    if (api->has_feature(api->context, "picture_value", why, sizeof why) == KEROSENE_FEATURE_NO) {
        api->log(api->context, KEROSENE_LOG_ERROR, *why ? why : "Picture API unavailable");
        return KEROSENE_ERROR;
    }
    state = {};
    state.api = api;
    const HMODULE vice = GetModuleHandleW(L"ViceHook.dll");
    state.liveBase = vice && GetProcAddress(vice, "vise_compat_vicehook_init");
    for (auto& var : variables) {
        var.held = false;
        var.error = KEROSENE_OK;
    }
    if (!createMenu() || api->subscribe(api->context, KEROSENE_EVENT_EFFECTS_OFF, effectsOff, nullptr) <= 0 ||
        api->register_tick(api->context, tick, nullptr) != KEROSENE_OK) {
        state = {};
        return KEROSENE_ERROR;
    }
    api->log(api->context, KEROSENE_LOG_INFO, state.liveBase ? "No Filter: VISE live sampling" : "No Filter: native snapshot");
    return KEROSENE_OK;
}

extern "C" KEROSENE_EXPORT void KEROSENE_CALL kerosene_addon_shutdown() {
    if (state.api) state.api->picture_value_clear(state.api->context, nullptr);
    state = {};
}

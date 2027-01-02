#include "launcher.hpp"
#include <json-glib/json-glib.h>
#include <stdexcept>
#include <unistd.h>

namespace launcher {
void add_windows(Menu &menu, GDesktopAppInfo *app, const string &icon) {
    if (!g_getenv("HYPRLAND_INSTANCE_SIGNATURE"))
        return;
    // Keep desktop actions available even if the compositor doesn't answer.
    g_autofree char *json = nullptr;
    if (!g_spawn_command_line_sync("timeout 1 hyprctl -j clients", &json, nullptr, nullptr,
                                   nullptr) ||
        !json)
        return;
    g_autoptr(JsonParser) parser = json_parser_new();
    if (!json_parser_load_from_data(parser, json, -1, nullptr))
        return;
    auto *root = json_parser_get_root(parser);
    if (!root || !JSON_NODE_HOLDS_ARRAY(root))
        return;
    auto *clients = json_node_get_array(root);
    auto id = value(g_app_info_get_id(G_APP_INFO(app)));
    id.resize(id.size() - string_view(".desktop").size());
    auto wm = value(g_desktop_app_info_get_startup_wm_class(app));
    for (guint i = 0; i < json_array_get_length(clients); ++i) {
        auto *client = json_array_get_object_element(clients, i);
        if (!json_object_get_boolean_member_with_default(client, "mapped", false))
            continue;
        auto cls = json_object_get_string_member_with_default(client, "class", "");
        if (!*cls || (g_ascii_strcasecmp(cls, id.c_str()) && g_ascii_strcasecmp(cls, wm.c_str())))
            continue;
        auto title = json_object_get_string_member_with_default(client, "title", "");
        auto address = json_object_get_string_member_with_default(client, "address", "");
        menu.row(string("Focus  ·  ") + title, address, icon);
    }
}

bool focus_window(const string &address) {
    if (!address.starts_with("0x") || address.size() <= 2 ||
        address.find_first_not_of("0123456789abcdefABCDEF", 2) != string::npos)
        return false;
    string target = "hl.dsp.focus({ window = \"address:" + address + "\" })";
    dup2(STDERR_FILENO, STDOUT_FILENO);
    execlp("hyprctl", "hyprctl", "dispatch", target.c_str(), nullptr);
    throw std::runtime_error("Could not start hyprctl");
}
} // namespace launcher

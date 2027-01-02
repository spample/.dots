#include "launcher.hpp"
#include <algorithm>
#include <filesystem>
#include <fstream>
#include <stdexcept>
#include <unistd.h>
#include <unordered_map>
#include <vector>

namespace launcher {
namespace fs = std::filesystem;
using List = std::vector<string>;
static const auto state = fs::path(g_get_user_state_dir()) / "rofi";
static const auto cache = fs::path(g_get_user_cache_dir());

static List lines(const fs::path &path) {
    std::ifstream file(path);
    List result;
    for (string line; std::getline(file, line);)
        result.push_back(line);
    return result;
}

static void write_file(const fs::path &path, const string &contents) {
    fs::create_directories(path.parent_path());
    g_autoptr(GError) error = nullptr;
    if (!g_file_set_contents_full(path.c_str(), contents.data(), contents.size(),
                                  G_FILE_SET_CONTENTS_CONSISTENT, 0600, &error))
        throw std::runtime_error(error->message);
}

static void save(const fs::path &path, const List &items) {
    string contents;
    for (const auto &id : items)
        contents += id + '\n';
    write_file(path, contents);
}

static string icon_name(GAppInfo *app) {
    auto *icon = g_app_info_get_icon(app);
    if (G_IS_FILE_ICON(icon)) {
        g_autofree char *path = g_file_get_path(g_file_icon_get_file(G_FILE_ICON(icon)));
        if (path)
            return path;
    }
    if (G_IS_THEMED_ICON(icon)) {
        auto names = g_themed_icon_get_names(G_THEMED_ICON(icon));
        if (names && names[0])
            return names[0];
    }
    return "application-x-executable";
}

static string escape(const string &text) {
    g_autofree char *escaped = g_markup_escape_text(text.c_str(), -1);
    return escaped;
}

static string fold(const string &text) {
    g_autofree char *folded = g_utf8_casefold(text.c_str(), -1);
    return folded;
}

Menu applications(string_view message) {
    Menu menu;
    menu.header("data", "");
    menu.header("prompt", "󰀻  Apps");
    menu.header("markup-rows", "true");
    menu.header("use-hot-keys", "true");
    menu.header("message", message.empty()
                               ? "Shift + Enter   Actions      Alt + P   Pin      ?   Help"
                               : message);

    const auto pins = lines(state / "favorites");
    std::unordered_map<string, size_t> rank;
    for (const auto &id : pins)
        rank.try_emplace(id, rank.size());
    for (const auto &id : lines(state / "recent"))
        rank.try_emplace(id, rank.size());
    for (const auto &line : lines(cache / "rofi3.druncache")) {
        if (auto space = line.find(' '); space != string::npos)
            rank.try_emplace(line.substr(space + 1), rank.size());
    }

    struct Entry {
        size_t rank;
        string folded;
        GAppInfo *app;
    };
    std::vector<Entry> apps;
    g_autolist(GAppInfo) all = g_app_info_get_all();
    for (auto *node = all; node; node = node->next) {
        auto *app = G_APP_INFO(node->data);
        const char *id = g_app_info_get_id(app);
        if (!id || !G_IS_DESKTOP_APP_INFO(app) || !g_app_info_should_show(app))
            continue;
        apps.push_back(
            {rank.contains(id) ? rank.at(id) : rank.size(), fold(g_app_info_get_name(app)), app});
    }
    std::ranges::stable_sort(apps, [](const Entry &a, const Entry &b) {
        return std::tie(a.rank, a.folded) < std::tie(b.rank, b.folded);
    });
    for (const auto &entry : apps) {
        auto *app = entry.app;
        auto *desktop = G_DESKTOP_APP_INFO(app);
        const string id = g_app_info_get_id(app);
        const string name = g_app_info_get_name(app);
        const auto generic = value(g_desktop_app_info_get_generic_name(desktop));
        auto meta = value(g_app_info_get_executable(app)) + " " + generic;
        auto keywords = g_desktop_app_info_get_keywords(desktop);
        for (; keywords && *keywords; ++keywords)
            meta += string(" ") + *keywords;
        auto label = (std::ranges::contains(pins, id) ? "★  " : "") + escape(name);
        if (!generic.empty() && fold(generic) != entry.folded)
            label += "   <span size=\"small\" alpha=\"70%\">" + escape(generic) + "</span>";
        menu.row(name, id, icon_name(app), meta, label);
    }
    return menu;
}

Menu refresh() {
    auto menu = applications();
    write_file(cache / "rofi/apps", menu.bytes);
    return menu;
}

static Menu actions(GDesktopAppInfo *app, const string &id) {
    Menu menu;
    const auto icon = icon_name(G_APP_INFO(app));
    menu.header("markup-rows", "false");
    menu.header("data", id);
    menu.header("message", escape(g_app_info_get_name(G_APP_INFO(app))));
    bool pinned = std::ranges::contains(lines(state / "favorites"), id);
    menu.row(pinned ? "Unpin from favorites" : "Pin to favorites", "pin", "starred");
    add_windows(menu, app, icon);
    menu.row("Launch", "open", icon);
    for (auto a = g_desktop_app_info_list_actions(app); a && *a; ++a) {
        g_autofree char *name = g_desktop_app_info_get_action_name(app, *a);
        menu.row(value(name), string("action:") + *a, icon);
    }
    menu.row("Back to applications", "back", "go-previous");
    return menu;
}

Menu handle_app(int event, const string &context, const string &info) {
    const auto &id = context.empty() ? info : context;
    g_autoptr(GDesktopAppInfo) app =
        id.ends_with(".desktop") ? g_desktop_app_info_new(id.c_str()) : nullptr;
    if (!app)
        return applications("No match. Try ? for search shortcuts.");
    if (event == 11 || (!context.empty() && info == "pin")) {
        auto pins = lines(state / "favorites");
        if (!std::erase(pins, id))
            pins.insert(pins.begin(), id);
        save(state / "favorites", pins);
        return refresh();
    }
    if (event == 10)
        return actions(app, id);
    if (event != 1)
        return applications();
    if (!context.empty() && focus_window(info))
        return {};

    // A child inheriting the script pipe would keep Rofi waiting for EOF.
    dup2(STDERR_FILENO, STDOUT_FILENO);
    if (context.empty() || info == "open") {
        g_autoptr(GError) error = nullptr;
        if (!g_app_info_launch(G_APP_INFO(app), nullptr, nullptr, &error))
            throw std::runtime_error(error->message);
    } else if (info.starts_with("action:") &&
               g_strv_contains(g_desktop_app_info_list_actions(app), info.c_str() + 7)) {
        g_desktop_app_info_launch_action(app, info.c_str() + 7, nullptr);
    } else
        return {};
    auto recent = lines(state / "recent");
    std::erase(recent, id);
    recent.insert(recent.begin(), id);
    if (recent.size() > 20)
        recent.resize(20);
    save(state / "recent", recent);
    refresh();
    return {};
}
} // namespace launcher

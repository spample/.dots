#pragma once
#include <filesystem>
#include <gio/gdesktopappinfo.h>
#include <string>
#include <string_view>
#include <vector>

namespace launcher {
using std::string;
using std::string_view;

inline string value(const char *s) { return s ? s : ""; }

// Rofi script messages contain embedded NULs. Keep them length-delimited.
struct Menu {
    string bytes;
    void header(string_view key, string_view text);
    void row(string_view label, string_view info, string_view icon, string_view meta = {},
             string_view display = {});
};

using List = std::vector<string>;
List lines(const std::filesystem::path &path);
void save(const std::filesystem::path &path, const List &items);
Menu emoji_picker(int event);
Menu applications(string_view message = {});
Menu refresh();
Menu handle_app(int event, const string &context, const string &info);
void add_windows(Menu &menu, GDesktopAppInfo *app, const string &icon);
bool focus_window(const string &address);
bool handle_query(Menu &menu, const string &input);
} // namespace launcher

#include "launcher.hpp"
#include <clocale>
#include <cstdlib>
#include <iostream>
#include <stdexcept>
#include <unistd.h>

namespace launcher {
static string clean(string_view s) {
    string out(s);
    for (auto &ch : out)
        if (ch == '\r' || ch == '\n' || ch == '\x1f' || ch == '\0')
            ch = ' ';
    return out;
}

void Menu::header(string_view key, string_view text) {
    bytes += '\0';
    bytes += key;
    bytes += '\x1f' + clean(text) + '\n';
}

void Menu::row(string_view label, string_view info, string_view icon, string_view meta,
               string_view display) {
    bytes += clean(label) + '\0';
    bytes += "info\x1f" + clean(info) + "\x1ficon\x1f" + clean(icon);
    bytes += "\x1fmeta\x1f" + clean(meta);
    if (!display.empty())
        bytes += "\x1f"
                 "display\x1f" +
                 clean(display);
    bytes += '\n';
}

static Menu respond(int event, const char *selection) {
    const auto context = value(g_getenv("ROFI_DATA"));
    const auto info = value(g_getenv("ROFI_INFO"));
    if (event == 0 || (!context.empty() && info == "back"))
        return applications();
    if (context == "result") {
        if (event == 1 && !info.empty()) {
            dup2(STDERR_FILENO, STDOUT_FILENO);
            execlp("wl-copy", "wl-copy", "--", info.c_str(), nullptr);
            throw std::runtime_error("Could not start wl-copy");
        }
        return {};
    }
    if (context.empty() && (event == 1 || event == 2)) {
        const char *input = g_getenv("ROFI_INPUT");
        auto text = value(input ? input : selection);
        g_strstrip(text.data());
        Menu menu;
        if (handle_query(menu, text.c_str()))
            return menu;
    }
    return handle_app(event, context, info);
}
} // namespace launcher

int main(int argc, char **argv) {
    std::setlocale(LC_ALL, "");
    const int event = std::atoi(g_getenv("ROFI_RETV") ? g_getenv("ROFI_RETV") : "0");
    try {
        if (argc >= 2 && std::string_view(argv[1]) == "--emoji") {
            std::cout << launcher::emoji_picker(event).bytes;
            return 0;
        }
        if (event == 0 && argc == 2 && std::string_view(argv[1]) == "--refresh") {
            launcher::refresh();
        } else {
            std::cout << launcher::respond(event, argc > 1 ? argv[1] : "").bytes;
        }
    } catch (const std::exception &error) {
        std::cerr << "rofi-apps: " << error.what() << '\n';
        if (event != 0) {
            dup2(STDERR_FILENO, STDOUT_FILENO);
            execlp("notify-send", "notify-send", "Rofi", error.what(), nullptr);
        }
        return 1;
    }
}

#include "launcher.hpp"
#include <algorithm>
#include <fstream>
#include <stdexcept>
#include <unistd.h>
#include <unordered_map>

namespace launcher {
Menu emoji_picker(int event) {
    const auto dir = std::filesystem::path(g_get_user_state_dir()) / "rofi/emoji";
    auto pins = lines(dir / "favorites");
    auto recent = lines(dir / "recent");
    const auto selected = value(g_getenv("ROFI_INFO"));

    if (event == 1 && !selected.empty()) {
        std::erase(recent, selected);
        recent.insert(recent.begin(), selected);
        if (recent.size() > 24)
            recent.resize(24);
        save(dir / "recent", recent);
        dup2(STDERR_FILENO, STDOUT_FILENO);
        execlp("wl-copy", "wl-copy", "--", selected.c_str(), nullptr);
        throw std::runtime_error("Could not start wl-copy");
    }
    if (event == 10 && !selected.empty()) {
        if (!std::erase(pins, selected))
            pins.insert(pins.begin(), selected);
        save(dir / "favorites", pins);
    }

    Menu menu;
    menu.header("no-custom", "true");
    menu.header("use-hot-keys", "true");
    menu.header("message", "Enter   Copy       Alt + P   Pin / unpin       Esc   Close");

    // rofi-emoji has five tab-separated fields. Preserve complete Unicode
    // sequences in the display and clipboard, including modifiers and joiners.
    std::ifstream db("/usr/share/rofi-emoji/all_emojis.txt");
    if (!db)
        throw std::runtime_error("Install rofi-emoji for the emoji database");
    struct Entry {
        string glyph, name, terms;
        bool shown = false;
    };
    std::vector<Entry> entries;
    std::unordered_map<string, size_t> index;
    auto key = [](string glyph) {
        // Ignore the emoji presentation selector only for duplicate detection.
        for (size_t i; (i = glyph.find("\xef\xb8\x8f")) != string::npos;)
            glyph.erase(i, 3);
        return glyph;
    };
    for (string line; std::getline(db, line);) {
        g_auto(GStrv) fields = g_strsplit(line.c_str(), "\t", 5);
        if (g_strv_length(fields) != 5)
            continue;
        string glyph(fields[0]);
        auto [it, added] = index.try_emplace(key(glyph), entries.size());
        if (added)
            entries.push_back({glyph, fields[3], fields[2]});
        auto &entry = entries[it->second];
        if (glyph.size() > entry.glyph.size())
            entry.glyph = glyph;
        if (*fields[4])
            entry.terms += string(" ") + fields[4];
    }

    size_t pinned = 0;
    for (auto group : {&pins, &recent}) {
        for (const auto &glyph : *group) {
            auto it = index.find(key(glyph));
            if (it == index.end())
                continue;
            auto &entry = entries[it->second];
            if (entry.shown)
                continue;
            bool favorite = group == &pins;
            menu.row(entry.name, entry.glyph, "",
                     entry.terms + (favorite ? " pinned favorites" : " recent"), entry.glyph);
            if (favorite)
                ++pinned;
            entry.shown = true;
        }
    }
    if (pinned)
        menu.header("active", "0-" + std::to_string(pinned - 1));
    // Show base emoji before joined sequences and skin-tone variants.
    std::stable_partition(entries.begin(), entries.end(), [](const Entry &entry) {
        for (auto p = entry.glyph.c_str(); *p; p = g_utf8_next_char(p)) {
            auto cp = g_utf8_get_char(p);
            if (cp == 0x200d || (cp >= 0x1f3fb && cp <= 0x1f3ff))
                return false;
        }
        return true;
    });
    for (const auto &entry : entries)
        if (!entry.shown)
            menu.row(entry.name, entry.glyph, "", entry.terms, entry.glyph);
    return menu;
}
} // namespace launcher

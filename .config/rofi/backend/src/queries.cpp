#include "launcher.hpp"
#include <decimal.hh>
#include <filesystem>
#include <stdexcept>
#include <unistd.h>

namespace launcher {
using decimal::Decimal;

namespace {
struct Invalid {};

// Bounded by the input length. Only decimal literals, signs, parentheses
// and the five arithmetic operators are part of this grammar.
class Expression {
    string_view rest;

    bool take(char c) {
        while (!rest.empty() && rest.front() == ' ')
            rest.remove_prefix(1);
        if (rest.empty() || rest.front() != c)
            return false;
        rest.remove_prefix(1);
        return true;
    }

    Decimal factor() {
        if (take('-'))
            return -factor();
        if (take('+'))
            return factor();
        if (take('(')) {
            auto number = sum();
            if (!take(')'))
                throw Invalid{};
            return number;
        }
        auto len = std::min(rest.size(), rest.find_first_not_of("0123456789."));
        if (len == 0)
            throw Invalid{};
        auto number = Decimal(string(rest.substr(0, len)));
        rest.remove_prefix(len);
        return number;
    }

    Decimal product() {
        auto result = factor();
        while (true) {
            if (take('*'))
                result *= factor();
            else if (take('/'))
                result /= factor();
            else if (take('%'))
                result %= factor();
            else
                return result;
        }
    }

    Decimal sum() {
        auto result = product();
        while (true) {
            if (take('+'))
                result += product();
            else if (take('-'))
                result -= product();
            else
                return result;
        }
    }

  public:
    explicit Expression(string_view input) : rest(input) {}
    Decimal parse() {
        auto number = sum();
        if (!rest.empty())
            throw Invalid{};
        return number;
    }
};

Decimal convert(const Decimal &n, string_view from, string_view to) {
    if (from == "c" && to == "f")
        return n * 9 / 5 + 32;
    if (from == "f" && to == "c")
        return (n - 32) * 5 / 9;
    struct Unit {
        string_view name, group;
        const char *scale;
    };
    static constexpr Unit units[] = {
        {"m", "length", "1"},      {"km", "length", "1000"},     {"cm", "length", ".01"},
        {"mm", "length", ".001"},  {"mi", "length", "1609.344"}, {"ft", "length", ".3048"},
        {"in", "length", ".0254"}, {"yd", "length", ".9144"},    {"kg", "mass", "1"},
        {"g", "mass", ".001"},     {"lb", "mass", ".45359237"},  {"oz", "mass", ".028349523125"},
        {"s", "time", "1"},        {"min", "time", "60"},        {"h", "time", "3600"},
        {"day", "time", "86400"}};
    auto unit = [](string_view name) {
        for (auto u : units)
            if (u.name == name)
                return u;
        throw Invalid{};
    };
    auto a = unit(from), b = unit(to);
    if (a.group != b.group)
        throw Invalid{};
    return n * Decimal(a.scale) / Decimal(b.scale);
}

void result(Menu &menu, const string &text, bool color = false) {
    menu.header("data", "result");
    menu.header("message", "Enter   Copy to clipboard");
    menu.header("markup-rows", "true");
    auto swatch = color ? "<span foreground=\"" + text + "\">████</span>   " : "";
    menu.row(swatch + text, text, "edit-copy");
    menu.row("Back to applications", "back", "go-previous");
}

[[noreturn]] void open(const string &target) {
    dup2(STDERR_FILENO, STDOUT_FILENO);
    execlp("xdg-open", "xdg-open", target.c_str(), nullptr);
    throw std::runtime_error("Could not start xdg-open");
}
} // namespace

bool handle_query(Menu &menu, const string &input) {
    if (input == "?") {
        menu = applications(
            "= 24 * 7    ·    10 km to mi    ·    #ff8040    ·    g / yt / gh + search");
        return true;
    }
    if (input.starts_with("~/")) {
        string path = g_get_home_dir() + input.substr(1);
        if (std::filesystem::is_directory(path))
            open(path);
        menu = applications("Folder not found");
        return true;
    }
    static constexpr std::pair<string_view, string_view> engines[] = {
        {"g ", "https://www.google.com/search?q="},
        {"gh ", "https://github.com/search?q="},
        {"yt ", "https://www.youtube.com/results?search_query="}};
    for (auto [prefix, url] : engines) {
        if (!input.starts_with(prefix))
            continue;
        auto start = input.find_first_not_of(' ', prefix.size());
        if (start == string::npos)
            return false;
        g_autofree char *escaped = g_uri_escape_string(input.c_str() + start, nullptr, false);
        string terms(escaped);
        for (size_t i = 0; (i = terms.find("%20", i)) != string::npos; ++i)
            terms.replace(i, 3, "+");
        open(string(url) + terms);
    }
    if (input.size() == 7 && input[0] == '#' &&
        input.find_first_not_of("0123456789abcdefABCDEF", 1) == string::npos) {
        result(menu, input, true);
        return true;
    }
    bool arithmetic = input.starts_with('=');
    if (!arithmetic && (input.empty() || input.find_first_of("0123456789+-.") != 0))
        return false;
    if (input.size() > 160) {
        menu = applications("Expression too long");
        return true;
    }
    decimal::context.prec(16);
    try {
        Decimal number;
        if (arithmetic) {
            number = Expression(string_view(input).substr(1)).parse();
        } else {
            g_autoptr(GRegex) pattern =
                g_regex_new(R"(^([+-]?(?:\d+\.?\d*|\.\d+))\s*([a-z]+)\s+to\s+([a-z]+)$)",
                            G_REGEX_DEFAULT, G_REGEX_MATCH_DEFAULT, nullptr);
            g_autofree char *lower = g_ascii_strdown(input.c_str(), -1);
            g_autoptr(GMatchInfo) match = nullptr;
            if (!g_regex_match(pattern, lower, G_REGEX_MATCH_DEFAULT, &match))
                return false;
            g_auto(GStrv) fields = g_match_info_fetch_all(match);
            number = convert(Decimal(fields[1]), fields[2], fields[3]);
        }
        if (!number.isfinite())
            throw Invalid{};
        result(menu, number.reduce().format("f"));
        return true;
    } catch (const Invalid &) {
    } catch (const decimal::DecimalException &) {
    }
    menu = applications("Check the calculation or units");
    return true;
}
} // namespace launcher

#pragma once

#include <algorithm>
#include <charconv>
#include <cstdint>
#include <cstdio>
#include <string>

namespace rk {

// A small reader and writer for the JSON files of the launcher.

inline std::string json_escape(const std::string& s) {
    std::string out;
    out.reserve(s.size() + 8);
    for (unsigned char c : s) {
        switch (c) {
            case '"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (c < 0x20) {
                    char buf[8];
                    std::snprintf(buf, sizeof(buf), "\\u%04x", c);
                    out += buf;
                } else {
                    out.push_back(static_cast<char>(c));
                }
        }
    }
    return out;
}

struct JsonCursor {
    const std::string& src;
    size_t pos = 0;

    void skip_ws() {
        while (pos < src.size() && (src[pos] == ' ' || src[pos] == '\t' || src[pos] == '\r' || src[pos] == '\n')) {
            ++pos;
        }
    }
    bool consume(char c) {
        skip_ws();
        if (pos < src.size() && src[pos] == c) {
            ++pos;
            return true;
        }
        return false;
    }
    bool parse_string(std::string& out) {
        skip_ws();
        if (pos >= src.size() || src[pos] != '"') return false;
        ++pos;
        out.clear();
        while (pos < src.size()) {
            char c = src[pos++];
            if (c == '"') return true;
            if (c == '\\' && pos < src.size()) {
                char e = src[pos++];
                switch (e) {
                    case '"': out.push_back('"'); break;
                    case '\\': out.push_back('\\'); break;
                    case '/': out.push_back('/'); break;
                    case 'n': out.push_back('\n'); break;
                    case 'r': out.push_back('\r'); break;
                    case 't': out.push_back('\t'); break;
                    case 'b':
                    case 'f': out.push_back(' '); break;
                    case 'u': append_utf8(out, parse_code_point()); break;
                    default: out.push_back(e); break;
                }
            } else {
                out.push_back(c);
            }
        }
        return false;
    }
    bool parse_int64(std::int64_t& out) {
        skip_ws();
        size_t start = pos;
        if (pos < src.size() && src[pos] == '-') ++pos;
        while (pos < src.size() && src[pos] >= '0' && src[pos] <= '9') ++pos;
        if (pos == start) return false;
        try {
            out = std::stoll(src.substr(start, pos - start));
            return true;
        } catch (...) {
            return false;
        }
    }
    bool parse_bool(bool& out) {
        skip_ws();
        if (src.compare(pos, 4, "true") == 0) {
            pos += 4;
            out = true;
            return true;
        }
        if (src.compare(pos, 5, "false") == 0) {
            pos += 5;
            out = false;
            return true;
        }
        return false;
    }
    void skip_value() {
        skip_ws();
        if (pos >= src.size()) return;
        char c = src[pos];
        if (c == '"') {
            std::string dummy;
            parse_string(dummy);
        } else if (c == '{') {
            ++pos;
            while (pos < src.size() && !consume('}')) {
                std::string k;
                if (!parse_string(k)) break;
                consume(':');
                skip_value();
                consume(',');
            }
        } else if (c == '[') {
            ++pos;
            while (pos < src.size() && !consume(']')) {
                skip_value();
                consume(',');
            }
        } else {
            const size_t start = pos;
            while (pos < src.size() && src[pos] != ',' && src[pos] != '}' && src[pos] != ']') ++pos;
            if (pos == start) pos = src.size(); // not JSON: stop here
        }
    }

private:
    unsigned parse_hex4() {
        unsigned value = 0;
        const char* end = src.data() + std::min(src.size(), pos + 4);
        const auto result = std::from_chars(src.data() + std::min(src.size(), pos), end, value, 16);
        pos = static_cast<size_t>(result.ptr - src.data());
        return value;
    }
    // Two \u values make one character above U+FFFF.
    unsigned parse_code_point() {
        const unsigned high = parse_hex4();
        if (high < 0xD800 || high > 0xDFFF) return high;
        if (high > 0xDBFF || src.compare(pos, 2, "\\u") != 0) return 0xFFFD;
        pos += 2;
        const unsigned low = parse_hex4();
        return low < 0xDC00 || low > 0xDFFF ? 0xFFFD : 0x10000 + ((high - 0xD800) << 10) + (low - 0xDC00);
    }
    static void append_utf8(std::string& out, unsigned c) {
        const auto tail = [&](int shift) { out.push_back(static_cast<char>(0x80 | ((c >> shift) & 0x3F))); };
        if (c < 0x80) {
            out.push_back(static_cast<char>(c));
        } else if (c < 0x800) {
            out.push_back(static_cast<char>(0xC0 | (c >> 6)));
            tail(0);
        } else if (c < 0x10000) {
            out.push_back(static_cast<char>(0xE0 | (c >> 12)));
            tail(6);
            tail(0);
        } else {
            out.push_back(static_cast<char>(0xF0 | (c >> 18)));
            tail(12);
            tail(6);
            tail(0);
        }
    }
};

} // namespace rk

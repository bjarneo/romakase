#pragma once

#include <chrono>
#include <deque>
#include <mutex>
#include <string>

namespace rk {

// The Web Drop login. The secret is the password from romakase-access, or the
// code of this start that the launcher shows. The browser sends only a proof,
// because Web Drop has no HTTPS and the password also opens SSH:
//   key   = hex(PBKDF2-HMAC-SHA256(secret, salt, rounds))
//   proof = hex(HMAC-SHA256(key, nonce))
// The salt, the nonce and the key go into these functions as hex text.
class WebDropAuth {
public:
    enum class Result { Ok, Wrong, Blocked };

    // key_file holds one line from make_password_key(). Without it, only the code works.
    explicit WebDropAuth(const std::string& key_file);

    const std::string& code() const { return code_; }
    // Opens only the phone gamepad. A guest with this code cannot read or change files.
    const std::string& pad_code() const { return pad_code_; }

    // JSON for the login page: {"nonce":"...","salt":"...","rounds":N}
    std::string challenge();
    // Each nonce works once. Too many wrong proofs block the login for a minute.
    // With `for_pad`, the code of the gamepad works too, and the session opens only the gamepad.
    Result login(const std::string& nonce, const std::string& proof, std::string& out_session, bool for_pad = false);
    bool has_session(const std::string& session);
    bool has_pad_session(const std::string& session);
    void logout(const std::string& session);

private:
    using Clock = std::chrono::steady_clock;
    struct Nonce {
        std::string value;
        Clock::time_point expires;
    };

    std::mutex mutex_;
    int rounds_;
    std::string salt_;
    std::string password_key_;
    std::string code_;
    std::string code_key_;
    std::string pad_code_;
    std::string pad_code_key_;
    std::deque<Nonce> nonces_;
    std::deque<Clock::time_point> failures_;
    std::deque<std::string> sessions_;
    std::deque<std::string> pad_sessions_;
};

// One line for the key file: "<rounds> <salt> <key>".
std::string make_password_key(const std::string& password);
// Compares a password with such a line.
bool check_password_key(const std::string& line, const std::string& password);

} // namespace rk

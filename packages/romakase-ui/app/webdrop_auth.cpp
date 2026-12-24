#include "webdrop_auth.hpp"

#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <openssl/crypto.h>
#include <openssl/evp.h>
#include <openssl/hmac.h>
#include <openssl/rand.h>
#include <sstream>

namespace rk {

namespace {

constexpr int kRounds = 100000;
constexpr int kMaxRounds = 10000000;
constexpr size_t kMaxNonces = 64;
constexpr size_t kMaxSessions = 32;
constexpr size_t kMaxFailures = 10;
constexpr std::chrono::seconds kFailureWindow{60};
constexpr std::chrono::seconds kNonceLife{120};

std::string to_hex(const unsigned char* data, size_t len) {
    static const char* digits = "0123456789abcdef";
    std::string out;
    out.reserve(len * 2);
    for (size_t i = 0; i < len; ++i) {
        out.push_back(digits[data[i] >> 4]);
        out.push_back(digits[data[i] & 15]);
    }
    return out;
}

void random_bytes(unsigned char* out, size_t len) {
    if (RAND_bytes(out, static_cast<int>(len)) != 1) std::abort();
}

std::string random_hex(size_t len) {
    unsigned char buf[32];
    random_bytes(buf, len);
    return to_hex(buf, len);
}

std::string random_code() {
    std::uint32_t n = 0;
    do {
        random_bytes(reinterpret_cast<unsigned char*>(&n), sizeof(n));
    } while (n >= 4200000000u); // Keep all codes equally likely.
    char buf[9];
    std::snprintf(buf, sizeof(buf), "%08u", static_cast<unsigned>(n % 100000000u));
    return buf;
}

std::string derive_key(const std::string& secret, const std::string& salt, int rounds) {
    unsigned char out[32];
    if (PKCS5_PBKDF2_HMAC(secret.data(), static_cast<int>(secret.size()),
                          reinterpret_cast<const unsigned char*>(salt.data()), static_cast<int>(salt.size()),
                          rounds, EVP_sha256(), sizeof(out), out) != 1) {
        std::abort();
    }
    return to_hex(out, sizeof(out));
}

bool proves(const std::string& key, const std::string& nonce, const std::string& proof) {
    if (key.empty()) return false;
    unsigned char out[EVP_MAX_MD_SIZE];
    unsigned int len = 0;
    HMAC(EVP_sha256(), key.data(), static_cast<int>(key.size()),
         reinterpret_cast<const unsigned char*>(nonce.data()), nonce.size(), out, &len);
    const std::string want = to_hex(out, len);
    return proof.size() == want.size() && CRYPTO_memcmp(proof.data(), want.data(), want.size()) == 0;
}

} // namespace

std::string make_password_key(const std::string& password) {
    const std::string salt = random_hex(16);
    return std::to_string(kRounds) + " " + salt + " " + derive_key(password, salt, kRounds);
}

bool check_password_key(const std::string& line, const std::string& password) {
    std::istringstream in(line);
    int rounds = 0;
    std::string salt, key;
    if (!(in >> rounds >> salt >> key) || rounds < 1 || rounds > kMaxRounds) return false;
    const std::string want = derive_key(password, salt, rounds);
    return key.size() == want.size() && CRYPTO_memcmp(key.data(), want.data(), want.size()) == 0;
}

WebDropAuth::WebDropAuth(const std::string& key_file) : rounds_(kRounds), salt_(random_hex(16)), code_(random_code()),
                                                    pad_code_(random_code()) {
    int rounds = 0;
    std::string salt, key;
    if (std::ifstream in(key_file); in >> rounds >> salt >> key) {
        const auto is_hex = [](const std::string& s) {
            return s.find_first_not_of("0123456789abcdef") == std::string::npos;
        };
        if (rounds >= 1000 && rounds <= kMaxRounds && salt.size() == 32 && key.size() == 64 && is_hex(salt) && is_hex(key)) {
            rounds_ = rounds;
            salt_ = salt;
            password_key_ = key;
        } else {
            std::fprintf(stderr, "romakase-webdrop: %s is not valid\n", key_file.c_str());
        }
    }
    // The page does not know which secret the person types, so all keys have one salt.
    code_key_ = derive_key(code_, salt_, rounds_);
    pad_code_key_ = derive_key(pad_code_, salt_, rounds_);
}

std::string WebDropAuth::challenge() {
    std::lock_guard lock(mutex_);
    if (nonces_.size() >= kMaxNonces) nonces_.pop_front();
    nonces_.push_back({random_hex(16), Clock::now() + kNonceLife});
    return "{\"nonce\":\"" + nonces_.back().value + "\",\"salt\":\"" + salt_ +
           "\",\"rounds\":" + std::to_string(rounds_) + "}";
}

WebDropAuth::Result WebDropAuth::login(const std::string& nonce, const std::string& proof, std::string& out_session,
                                       bool for_pad) {
    std::lock_guard lock(mutex_);
    const auto now = Clock::now();
    while (!failures_.empty() && now - failures_.front() > kFailureWindow) failures_.pop_front();
    if (failures_.size() >= kMaxFailures) return Result::Blocked;

    const auto it = std::find_if(nonces_.begin(), nonces_.end(), [&](const Nonce& n) { return n.value == nonce; });
    const bool fresh = it != nonces_.end() && it->expires > now;
    if (it != nonces_.end()) nonces_.erase(it);
    if (!fresh || !(proves(password_key_, nonce, proof) || proves(code_key_, nonce, proof) ||
                    (for_pad && proves(pad_code_key_, nonce, proof)))) {
        failures_.push_back(now);
        return Result::Wrong;
    }

    out_session = random_hex(32);
    auto& sessions = for_pad ? pad_sessions_ : sessions_;
    if (sessions.size() >= kMaxSessions) sessions.pop_front();
    sessions.push_back(out_session);
    return Result::Ok;
}

static bool contains(const std::deque<std::string>& sessions, const std::string& session) {
    return std::any_of(sessions.begin(), sessions.end(), [&](const std::string& s) {
        return s.size() == session.size() && CRYPTO_memcmp(s.data(), session.data(), s.size()) == 0;
    });
}

bool WebDropAuth::has_session(const std::string& session) {
    std::lock_guard lock(mutex_);
    return contains(sessions_, session);
}

bool WebDropAuth::has_pad_session(const std::string& session) {
    std::lock_guard lock(mutex_);
    return contains(pad_sessions_, session);
}

void WebDropAuth::logout(const std::string& session) {
    std::lock_guard lock(mutex_);
    std::erase(sessions_, session);
}

} // namespace rk

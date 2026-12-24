#pragma once

#include "pad_device.hpp"

#include <condition_variable>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

namespace rk {

// The page of the gamepad for a phone, at /pad. It has the login of Web Drop, see login_js.hpp.
std::string phone_pad_page();

// The phones that are gamepads. Each phone holds one WebSocket.
class PhonePads {
public:
    // Answers the handshake and follows the phone until it leaves. `key` is Sec-WebSocket-Key, and `early`
    // has the bytes that came after the headers. The thread of the connection waits here.
    void serve(int fd, const std::string& session, const std::string& key, std::string early);

private:
    struct Pad {
        std::string session;
        unsigned owner = 0; // the connection that controls the pad
        PadDevice device;
    };

    std::mutex mutex_;
    std::condition_variable changed_;
    std::vector<std::shared_ptr<Pad>> pads_;
    unsigned connections_ = 0;
};

// The value of Sec-WebSocket-Accept.
std::string websocket_accept(const std::string& key);

} // namespace rk

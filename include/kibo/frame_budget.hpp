#pragma once
#include <chrono>
#include <cstddef>

namespace kibo {
// Cooperative budget. A managed call already in progress cannot be preempted.
class FrameBudget {
public:
    explicit FrameBudget(std::size_t steps, std::chrono::microseconds time = std::chrono::microseconds{750})
        : remaining_(steps), deadline_(std::chrono::steady_clock::now() + time) {}
    bool Take() {
        if (!remaining_ || (started_ && std::chrono::steady_clock::now() >= deadline_)) return false;
        started_ = true;
        --remaining_;
        return true;
    }
private:
    std::size_t remaining_;
    std::chrono::steady_clock::time_point deadline_;
    bool started_{};
};
}

#pragma once
#include <string>

namespace kibo { class Il2cpp; }
namespace kibo::menu_input {
// Request only publishes menu ownership; safe on Render/window threads.
void Request(bool blocked) noexcept;
// A closed menu can ask Game to expedite a pending restoration.
void RequestRestore() noexcept;
// All managed/native game operations and hook lifecycle run on Game.
bool Tick(const Il2cpp& api, bool blocked, std::string& error);
bool Stop(std::string& error);
void Panic() noexcept;
bool Blocked() noexcept;
}

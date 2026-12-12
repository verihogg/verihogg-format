#pragma once

#include <optional>
#include <string>

namespace format {

// Embedded at build time from Git or an explicit source identity supplied by
// the packager. Returns nullopt when neither is available, disabling caching.
[[nodiscard]] auto formatterBuildId() -> const std::optional<std::string>&;

}  // namespace format

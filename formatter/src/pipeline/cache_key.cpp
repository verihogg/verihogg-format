#include "pipeline/cache_key.h"

#include <picosha2.h>

#include <array>
#include <cstdint>
#include <stdexcept>
#include <string>
#include <string_view>

namespace format {

namespace {

// Binding every member makes adding or removing a FormatStyle field a
// compile error here until the key is updated. Bump the key format version
// when changing the encoding.
auto styleKey(const FormatStyle& style) -> std::string {
  const auto& [column_limit, indentation_spaces, wrap_spaces,
               line_break_penalty, over_column_limit_penalty, line_terminator,
               port_declarations_alignment, module_net_variable_alignment,
               assignment_statement_alignment, formal_parameters_alignment,
               named_parameter_alignment, named_port_alignment,
               named_port_paren_alignment, named_parameter_paren_alignment,
               parameter_declaration_alignment, case_items_alignment,
               enum_assignment_statement_alignment,
               struct_union_members_alignment, class_member_variable_alignment,
               distribution_items_alignment, module_body_indentation,
               port_declarations_indentation, formal_parameters_indentation,
               named_parameter_indentation, named_port_indentation,
               module_parameter_list_opening, module_port_list_opening,
               port_list_comma_placement, parameter_list_comma_placement,
               break_after_parameter_override, alignment_group_boundary,
               port_declarations_right_align_packed_dimensions,
               port_declarations_right_align_unpacked_dimensions,
               packed_dimension_separator, spacing_before_unpacked_dimensions,
               named_port_paren_padding, named_parameter_paren_padding,
               compact_indexing_and_selections, class_parameter_space,
               expand_coverpoints, try_wrap_long_lines, wrap_end_else_clauses] =
      style;
  const std::array values{
      static_cast<uint64_t>(column_limit),
      static_cast<uint64_t>(indentation_spaces),
      static_cast<uint64_t>(wrap_spaces),
      static_cast<uint64_t>(line_break_penalty),
      static_cast<uint64_t>(over_column_limit_penalty),
      static_cast<uint64_t>(line_terminator),
      static_cast<uint64_t>(port_declarations_alignment),
      static_cast<uint64_t>(module_net_variable_alignment),
      static_cast<uint64_t>(assignment_statement_alignment),
      static_cast<uint64_t>(formal_parameters_alignment),
      static_cast<uint64_t>(named_parameter_alignment),
      static_cast<uint64_t>(named_port_alignment),
      static_cast<uint64_t>(named_port_paren_alignment),
      static_cast<uint64_t>(named_parameter_paren_alignment),
      static_cast<uint64_t>(parameter_declaration_alignment),
      static_cast<uint64_t>(case_items_alignment),
      static_cast<uint64_t>(enum_assignment_statement_alignment),
      static_cast<uint64_t>(struct_union_members_alignment),
      static_cast<uint64_t>(class_member_variable_alignment),
      static_cast<uint64_t>(distribution_items_alignment),
      static_cast<uint64_t>(module_body_indentation),
      static_cast<uint64_t>(port_declarations_indentation),
      static_cast<uint64_t>(formal_parameters_indentation),
      static_cast<uint64_t>(named_parameter_indentation),
      static_cast<uint64_t>(named_port_indentation),
      static_cast<uint64_t>(module_parameter_list_opening),
      static_cast<uint64_t>(module_port_list_opening),
      static_cast<uint64_t>(port_list_comma_placement),
      static_cast<uint64_t>(parameter_list_comma_placement),
      static_cast<uint64_t>(break_after_parameter_override),
      static_cast<uint64_t>(alignment_group_boundary),
      static_cast<uint64_t>(port_declarations_right_align_packed_dimensions),
      static_cast<uint64_t>(port_declarations_right_align_unpacked_dimensions),
      static_cast<uint64_t>(packed_dimension_separator),
      static_cast<uint64_t>(spacing_before_unpacked_dimensions),
      static_cast<uint64_t>(named_port_paren_padding),
      static_cast<uint64_t>(named_parameter_paren_padding),
      static_cast<uint64_t>(compact_indexing_and_selections),
      static_cast<uint64_t>(class_parameter_space),
      static_cast<uint64_t>(expand_coverpoints),
      static_cast<uint64_t>(try_wrap_long_lines),
      static_cast<uint64_t>(wrap_end_else_clauses),
  };
  std::string result;
  for (const auto value : values) {
    result += std::to_string(value) + ":";
  }
  return result;
}

}  // namespace

auto sha256(std::string_view contents) -> std::string {
  return picosha2::hash256_hex_string(contents.begin(), contents.end());
}

auto makeCacheKey(std::string_view contents, const FormatStyle& style,
                  std::string_view build_id) -> std::string {
  if (build_id.empty()) {
    throw std::invalid_argument("Cache requires a formatter build identity");
  }
  // Digests have fixed lengths, so arbitrary source and build identity bytes
  // cannot be confused with field separators. Bump v2 if this encoding changes.
  return sha256("verihogg-check-cache-key-v2:" + sha256(build_id) +
                styleKey(style) + sha256(contents));
}

}  // namespace format

#!/bin/bash
set -euo pipefail

INPUT_FILE="$1"
OUTPUT_FILE="$2"

# Clean YAML before yq
awk '/^---$/ {exit} {print}' artifacts/_inputs_raw.yaml > artifacts/_inputs_raw_clean.yaml
mv artifacts/_inputs_raw_clean.yaml artifacts/_inputs_raw.yaml

yq eval '
  to_entries
  | map({
      key: .key,
      group: .value._input_group_name,
      group_desc: (.value._input_group_desc // ""),
      required: (.value | has("default") | not),
      default: (.value.default // ""),
      description: (.value.description // "")
    })
  | group_by(.group)
  | .[] as $group_block
  | (
      "### \($group_block[0].group // \"Ungrouped\")\n\n\($group_block[0].group_desc)\n\n" +
      "| Name | Required | Default | Description |\n" +
      "|------|----------|---------|-------------|\n" +
      (
        $group_block
        | map("| \(.key) | \(.required) | \(.default | @json) | \(.description) |")
        | join("\n")
      ) + "\n"
    )
' "$INPUT_FILE" > "$OUTPUT_FILE"
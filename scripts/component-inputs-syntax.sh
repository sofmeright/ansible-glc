#!/bin/bash
set -euo pipefail

COMPONENT_SPEC_FILE="$1"
OUTPUT_MD_FILE="$2"

mkdir -p "$(dirname "$OUTPUT_MD_FILE")"

# Step 1: Extract inputs as clean JSON
yq eval -o=json '.spec.inputs' "$COMPONENT_SPEC_FILE" > inputs.json

# Step 2: Use jq to group by _input_group_name and generate markdown
jq -r '
  # Convert object to array of entries with needed fields
  to_entries
  | map({
      key: .key,
      group: (.value._input_group_name // "Ungrouped"),
      group_desc: (.value._input_group_desc // ""),
      required: (has(.value.default) | not),
      default: (.value.default // ""),
      description: (.value.description // "")
    })
  # Group by group name
  | group_by(.group)
  | map(
      # For each group, produce markdown block
      ("### " + (.[0].group) + "\n") +
      (if .[0].group_desc != "" then ("_Description: " + .[0].group_desc + "\n") else "" end) +
      "| Name | Required | Default | Description |\n" +
      "|------|----------|---------|-------------|\n" +
      (
        map(
          "| " + .key + 
          " | " + (if .required then "✅" else "🚫" end) +
          " | " + (if (.default | tostring) == "" then "None" else (.default | tostring) end) +
          " | " + (.description | gsub("\\|"; "\\|")) + " |"
        ) | join("\n")
      ) + "\n"
    )
  | join("\n")
' inputs.json > "$OUTPUT_MD_FILE"
#!/bin/bash
# Script to completely reset Firefox geo settings

echo "Resetting Firefox geo settings..."
echo ""

PROFILES=(
    "$HOME/Library/Application Support/Firefox/Profiles/skxo1acb.default-release-1/prefs.js"
    "$HOME/Library/Application Support/Firefox/Profiles/oisff1s8.default-release/prefs.js"
)

for prefs_file in "${PROFILES[@]}"; do
    if [ -f "$prefs_file" ]; then
        echo "Cleaning: $prefs_file"
        # Remove geo settings from prefs.js
        sed -i '' '/geo\./d' "$prefs_file"
        sed -i '' '/intl\.accept_languages/d' "$prefs_file"
        sed -i '' '/general\.useragent\.locale/d' "$prefs_file"
        sed -i '' '/browser\.search\.region/d' "$prefs_file"
        sed -i '' '/browser\.search\.countryCode/d' "$prefs_file"
        sed -i '' '/browser\.search\.isUS/d' "$prefs_file"
        sed -i '' '/browser\.region\.update\.enabled/d' "$prefs_file"
        echo "  ✓ Cleaned"
    fi
done

echo ""
echo "Done! Now restart Firefox completely."
echo "Firefox will use your system's default location settings."

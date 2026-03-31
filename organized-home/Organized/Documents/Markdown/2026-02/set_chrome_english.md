# Set Chrome to English

## Method 1: Chrome Settings (Recommended)
1. Open Chrome
2. Go to: `chrome://settings/languages`
3. Find "English" in the list
4. Click the three dots next to English → "Move to the top"
5. Remove Ukrainian if it's at the top (click three dots → Remove)
6. Restart Chrome

## Method 2: System Settings
System locale is currently set to Ukraine (uk_UA). To change system-wide:
- System Preferences → Language & Region
- Drag "English" to the top
- Or run: `defaults write -g AppleLocale en_US`

## Quick Command
Run this to set system language to English:
```bash
defaults write -g AppleLocale en_US
defaults write -g AppleLanguages -array "en"
```

Then log out and back in for full effect.

# How to Find Python Console in Maltego

## Method 1: View Menu (Most Common)
1. In Maltego, look at the top menu bar
2. Click **"View"** menu
3. Look for **"Python Console"** or **"Scripting Console"**
4. Click it to open

## Method 2: Keyboard Shortcut
- Try: **Ctrl+Shift+P** (Windows/Linux) or **Cmd+Shift+P** (Mac)
- Or: **Ctrl+`** (backtick key)

## Method 3: Window Menu
1. Click **"Window"** menu (if available)
2. Look for **"Python Console"** or **"Scripting"**

## Method 4: Right-Click Context Menu
1. Right-click in the graph area
2. Look for **"Python Console"** or **"Scripting"** option

## Method 5: If You Can't Find It
Some Maltego versions don't have a built-in Python console. In that case:

### Alternative: Use Transforms Instead
1. Right-click on an entity in your graph
2. Select **"Run Transform"**
3. Choose a transform to add related entities

### Alternative: Manual Entity Creation
Since the console might not be available, use the quick manual method:

1. Click the **"Add Entity"** button (usually top toolbar)
2. Select entity type (Person, IPv4Address, etc.)
3. Enter the value
4. Click OK

## Quick Reference: Entity Types to Create

**People:**
- Person: Makayla Allisa Fennell
- Person: Michael Albert Fennell
- Person: Miriam A Scott
- Person: Jeff Scott

**IPs:**
- IPv4Address: 73.15.155.38
- IPv4Address: 98.51.0.114

**Other:**
- PhoneNumber: 415-799-1189
- Location: 2304 Warfield Wy C, San Jose CA 95122
- Document: Case 21CR000362
- Organization: American Canyon Police Department

## If Python Console Exists But Doesn't Work

1. Make sure you're in a graph view (not transform editor)
2. Try creating a new graph first
3. Check Maltego version - older versions may not have Python console
4. Look for "Scripting" or "Transform" menu instead

## Maltego Version Differences

- **Maltego CE (Community Edition)**: May not have Python console
- **Maltego Classic**: Usually has Python console in View menu
- **Maltego Desktop**: Check View → Python Console

If you can't find it, the manual method is just as effective - it just takes a few minutes longer!



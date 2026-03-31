#!/bin/bash
# Script to check attack logs for Verizon IPs that might match phone 925-393-6490

echo "=== CHECKING FOR VERIZON IPs IN ATTACK LOGS ==="
echo ""
echo "Phone: 925-393-6490"
echo "Carrier: Verizon Wireless"
echo "Location: Walnut Creek, CA"
echo ""

# Verizon ASNs
VERIZON_ASNS="AS701 AS702 AS703 AS704 AS705 AS706 AS707 AS708 AS709 AS710 AS711 AS712 AS713 AS714 AS715 AS716 AS717 AS718 AS719 AS720 AS721 AS722 AS723 AS724 AS725 AS726 AS727 AS728 AS729 AS730 AS731 AS732 AS733 AS734 AS735 AS736 AS737 AS738 AS739 AS740 AS741 AS742 AS743 AS744 AS745 AS746 AS747 AS748 AS749 AS750 AS751 AS752 AS753 AS754 AS755 AS756 AS757 AS758 AS759 AS760 AS761 AS762 AS763 AS764 AS765 AS766 AS767 AS768 AS769 AS770 AS771 AS772 AS773 AS774 AS775 AS776 AS777 AS778 AS779 AS780 AS781 AS782 AS783 AS784 AS785 AS786 AS787 AS788 AS789 AS790 AS791 AS792 AS793 AS794 AS795 AS796 AS797 AS798 AS799 AS800"

echo "Verizon ASNs to check: AS701-AS800 (and others)"
echo ""
echo "Verizon IPv6 prefixes typically start with:"
echo "  - 2600::/12"
echo "  - 2607::/12"
echo "  - 2001:4860::/32 (some areas)"
echo ""

echo "To check attack logs, search for:"
echo "1. AS701-AS800 (Verizon ASNs)"
echo "2. IPv6 addresses starting with 2600: or 2607:"
echo "3. IPs geolocated to Walnut Creek, CA"
echo "4. IPs geolocated to East Bay (Contra Costa County)"
echo ""

echo "If you have attack log files, we can:"
echo "- Search for Verizon ASNs"
echo "- Extract IPv6 addresses"
echo "- Check geolocation"
echo "- Correlate with timestamps"
echo ""

echo "Do you have attack log files to analyze?"

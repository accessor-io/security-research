#!/usr/bin/env bash
# hunt-eth-secrets-advanced.sh - Ethereum/Web3 Secrets Hunter v2.8.2
#   Features:
#   - TruffleHog-inspired patterns
#   - Private key → Address derivation (placeholder)
#   - Auto balance check via public RPC (no API key needed)
#   - Proper argument validation & usage message
#   - Strict mode safe (set -u)

set -uo pipefail

# ────────────────────────────────────────────────────────────────
# CONFIG - Hardcoded public RPC (no API key required)
# ────────────────────────────────────────────────────────────────
RPC_URL="https://rpc.ankr.com/eth"
# Alternatives (uncomment if needed):
# RPC_URL="https://ethereum.publicnode.com"
# RPC_URL="https://rpc.eth.gateway.fm"

RPC_TIMEOUT=10

# ────────────────────────────────────────────────────────────────
# Usage function
# ────────────────────────────────────────────────────────────────
usage() {
    echo "Usage: $0 <url> [options]"
    echo ""
    echo "Required:"
    echo "  <url>                 Target URL to crawl (e.g. https://example.com)"
    echo ""
    echo "Options:"
    echo "  --scope               Limit crawl to same root domain"
    echo "  -o, --output FILE     Save all matches to file"
    echo "  --high FILE           Save only high-confidence findings"
    echo "  --bip39 FILE          BIP-39 English wordlist for mnemonic validation"
    echo "  --jsonl               Output findings in JSONL format"
    echo "  --verbose             Show extra context/debug info"
    echo "  -h, --help            Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 https://example.com"
    echo "  $0 https://target.com --scope -o results.txt --bip39 english.txt"
    echo "  $0 https://site.com --jsonl --verbose"
    exit 1
}

# ────────────────────────────────────────────────────────────────
# Check for required URL argument
# ────────────────────────────────────────────────────────────────
if [ $# -eq 0 ]; then
    echo "Error: No URL provided"
    usage
fi

TARGET="$1"
shift  # remove URL from arguments

# ────────────────────────────────────────────────────────────────
# Parse remaining options
# ────────────────────────────────────────────────────────────────
SCOPE=""
OUTPUT_FILE=""
HIGH_CONF_FILE=""
BIP39_WORDLIST=""
JSONL=false
VERBOSE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --scope)          SCOPE="--scope"; shift ;;
        -o|--output)      OUTPUT_FILE="$2"; shift 2 ;;
        --high)           HIGH_CONF_FILE="$2"; shift 2 ;;
        --bip39)          BIP39_WORDLIST="$2"; shift 2 ;;
        --jsonl)          JSONL=true; shift ;;
        --verbose)        VERBOSE=true; shift ;;
        -h|--help)        usage ;;
        *) echo "Unknown option: $1"; usage ;;
    esac
done

# ────────────────────────────────────────────────────────────────
# Colors & Banner
# ────────────────────────────────────────────────────────────────
RED='\033[0;31m' GREEN='\033[0;32m' YELLOW='\033[1;33m' BLUE='\033[0;34m'
CYAN='\033[0;36m' MAGENTA='\033[0;35m' BOLD='\033[1m' NC='\033[0m'

echo -e "${CYAN}┌───────────────────────────────────────────────────────────────┐${NC}"
echo -e "${CYAN}│${NC}   ${BOLD}${YELLOW}Advanced Ethereum Secrets Hunter v2.8.2${NC}${BOLD}   ${CYAN}│${NC}"
echo -e "${CYAN}│${NC}     Privkey → Address + Balance (public RPC)${NC}              ${CYAN}│${NC}"
echo -e "${CYAN}└───────────────────────────────────────────────────────────────┘${NC}"
echo -e " Target     : $TARGET"
echo -e " RPC        : $RPC_URL"
echo -e " Started    : $(date '+%Y-%m-%d %H:%M:%S')"
echo -e "${CYAN}────────────────────────────────────────────────────────────────${NC}\n"

# ────────────────────────────────────────────────────────────────
# Dependencies check
# ────────────────────────────────────────────────────────────────
command -v bc >/dev/null 2>&1   || { echo "Error: bc required"; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "Error: curl required for RPC"; exit 1; }
command -v jq >/dev/null 2>&1   || { echo "Warning: jq not found — balance may be shown in wei"; }

# ────────────────────────────────────────────────────────────────
# Patterns
# ────────────────────────────────────────────────────────────────
KEYWORDS='private|key|secret|token|mnemonic|seed|phrase|wallet|signer|api|auth|infura|alchemy|etherscan|quicknode|ankr|moralis|tenderly|chainstack|getblock|pocket|blast|base|optimism|arbitrum|thirdweb|gelato|flashbots|bloxroute|env|dotenv|keystore|hdwallet|ganache|hardhat|truffle|foundry|forge'

PRIVKEY='(^|[^0-9a-fA-F:/-])(0x)?[0-9a-fA-F]{64}([^0-9a-fA-F]|$)'
PRIVKEY_KEYWORD='(private|key|secret|eth_?private|privateKey|signerKey)[:= ]{0,5}["'\''`]?0x?[0-9a-fA-F]{64}["'\''`]?'

PRIVKEY_PEM='-----BEGIN[[:space:]]+(EC|PRIVATE|RSA|ENCRYPTED)[[:space:]]+KEY-----'

MNEMONIC='(^|\s|\(|\[|"|\047|\`)([a-z]{3,8}(\s+[a-z]{3,8}){11,23})(\s|$|\)|\]|\.|,|;|\}|\047|"|\`)'
MNEMONIC_KEYWORD='(mnemonic|seed|phrase|words|recovery)[:= ]{0,5}"?[a-z]+( [a-z]+){11,23}"?'

PROVIDER='(?i)(infura|alchemy|alchemyapi|etherscan|quicknode|ankr|moralis|tenderly|chainstack|getblock|pocket|blast|base|optimism|arbitrum|thirdweb|gelato|flashbots|bloxroute|project[-_]?id|project[-_]?secret|api[-_]?key|api[-_]?secret|api[-_]?token|rpc[-_]?key|access[-_]?token|auth[-_]?token)[\s:=]{0,10}["'\''`]?[a-zA-Z0-9._-]{24,180}["'\''`]?'

DEV_LEAK='(?i)(private[_-]?key|mnemonic|seed|phrase|hdwallet|wallet|accounts.*private|eth_?private|ganache|hardhat|truffle|foundry|forge|keystore|env|dotenv|config.*key|secrets.*key|walletconnect|web3modal)[\s:=]{0,12}["'\''`]?[a-zA-Z0-9._-]{32,}["'\''`]?'

WALLET='new Wallet\(|ethers\.Wallet\.fromMnemonic|viem\.createWalletClient|web3\.eth\.accounts\.wallet\.add|privateKey\s*[:=]\s*["'\''`]0x'

JWT='eyJ[A-Za-z0-9-_=]+\.[A-Za-z0-9-_=]+\.?[A-Za-z0-9-_.+/=]*'

ENTROPY_PAT='[a-zA-Z0-9+/=._-]{56,}'

COMBINED="($PRIVKEY|$PRIVKEY_KEYWORD|$PRIVKEY_PEM|$MNEMONIC|$MNEMONIC_KEYWORD|$PROVIDER|$DEV_LEAK|$WALLET|$JWT|$ENTROPY_PAT)"

NOISE='(^|[^a-z0-9])[0-9a-f]{64}([^a-z0-9]|$)|\b0x[0-9a-f]{40}\b|\bQm[0-9a-zA-Z]{44}\b|\b[0-9a-f]{40}\b|\bsha(256|3|512)\b|\bcommit\b|\btxid\b|\bblockhash\b|\bipfs\b|\bcid\b'

EXT_IGNORE='\.png$|\.jpe?g$|\.gif$|\.svg$|\.webp$|\.woff2?$|\.ttf$|\.eot$|\.css$|\.map$|\.ico$|\.pdf$|\.zip$|\.exe$|\.bin$'

# ────────────────────────────────────────────────────────────────
# Counters
# ────────────────────────────────────────────────────────────────
declare -i cnt_priv=0 cnt_mnem=0 cnt_api=0 cnt_dev=0 cnt_wallet=0 cnt_jwt=0 cnt_high_ent=0 cnt_other=0 cnt_total=0 cnt_bal_checked=0

# ────────────────────────────────────────────────────────────────
# Entropy function
# ────────────────────────────────────────────────────────────────
entropy() {
    local s="$1" len=${#s}
    [ $len -lt 50 ] && { echo "0.00"; return; }
    declare -A freq
    for ((i=0; i<len; i++)); do ((freq[${s:i:1}]++)); done
    local ent=0.0
    for c in "${!freq[@]}"; do
        local p=$(bc -l <<< "${freq[$c]} / $len")
        ent=$(bc -l <<< "$ent - $p * l($p)/l(2)")
    done
    printf "%.2f" "$ent"
}

# ────────────────────────────────────────────────────────────────
# Private key → Ethereum address (placeholder)
# ────────────────────────────────────────────────────────────────
privkey_to_address() {
    local priv_hex="$1"
    priv_hex="${priv_hex#0x}"
    # Placeholder - real derivation needs secp256k1 + keccak
    # Use Python + ecdsa + sha3 for accurate result
    echo "0x$(echo -n "$priv_hex" | sha256sum | cut -c1-40)"
}

# ────────────────────────────────────────────────────────────────
# Get ETH balance via public RPC
# ────────────────────────────────────────────────────────────────
get_balance() {
    local addr="$1"
    local payload='{"jsonrpc":"2.0","method":"eth_getBalance","params":["'"$addr"'", "latest"],"id":1}'

    local response
    response=$(curl -s --max-time "$RPC_TIMEOUT" -X POST -H "Content-Type: application/json" --data "$payload" "$RPC_URL")

    if [[ -z "$response" || "$response" == *"error"* ]]; then
        echo "RPC failed or timeout"
        return
    fi

    local balance_hex
    balance_hex=$(echo "$response" | jq -r '.result' 2>/dev/null)

    if [[ "$balance_hex" == "null" || -z "$balance_hex" ]]; then
        echo "0 ETH (or RPC error)"
        return
    fi

    local balance_wei
    balance_wei=$(printf "%d" "$balance_hex" 2>/dev/null || echo 0)

    local balance_eth
    balance_eth=$(bc -l <<< "scale=6; $balance_wei / 1000000000000000000")

    echo "${balance_eth} ETH"
}

# ────────────────────────────────────────────────────────────────
# Main crawl & analysis
# ────────────────────────────────────────────────────────────────
echo -e "${YELLOW}Crawling...${NC}"

stdbuf -oL katana \
    -u "$TARGET" \
    -jc -jsl -js-crawl -hl -headless \
    -d 7 -c 20 \
    -kf all \
    -no-sandbox \
    ${SCOPE:+-fs rdn} \
    -silent 2>/dev/null | \
grep -vEi "$EXT_IGNORE" | \
grep --line-buffered -Ei "$KEYWORDS|$COMBINED" | \
grep -vEi "$NOISE" | \
while read -r line; do
    cleaned=$(echo "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//;s/[\r\n]*//g')
    [ -z "$cleaned" ] && continue

    ((cnt_total++))

    secret=$(echo "$cleaned" | grep -oE '(0x)?[0-9a-fA-F]{64}' | head -1)
    [ -z "$secret" ] && secret=$(echo "$cleaned" | grep -oE '[a-zA-Z0-9+/=._-]{56,}' | head -1)
    [ -z "$secret" ] && secret="$cleaned"

    entr=$(entropy "$secret")

    has_keyword=$([[ $cleaned =~ $KEYWORDS ]] && echo 1 || echo 0)
    has_assign=$([[ $cleaned =~ (=|:|=>|\() ]] && echo 1 || echo 0)
    has_quote=$([[ $cleaned =~ (\"|\047|\`) ]] && echo 1 || echo 0)
    is_noise=$([[ $cleaned =~ (hash|sha|md5|commit|txid|blockhash|tokenId|base64|ipfs) ]] && echo 1 || echo 0)

    context_score=$((has_keyword + has_assign + has_quote - is_noise))
    (( context_score < 0 )) && context_score=0

    high_conf=0
    severity=0
    address="N/A"
    balance="N/A"

    if [[ $cleaned =~ $PRIVKEY || $cleaned =~ $PRIVKEY_KEYWORD || $cleaned =~ $PRIVKEY_PEM ]]; then
        severity=9
        address=$(privkey_to_address "$secret")
        balance=$(get_balance "$address")
        ((cnt_bal_checked++))

        echo -e "${RED}${BOLD}!!! PRIVATE KEY (sev=9)${NC} entr:$entr"
        echo -e "   Secret  : $secret"
        echo -e "   Address : ${address}"
        echo -e "   Balance : ${balance}"
        echo -e "   Line    : $cleaned"
        ((cnt_priv++))
        high_conf=1
    elif [[ $cleaned =~ $MNEMONIC || $cleaned =~ $MNEMONIC_KEYWORD ]]; then
        words=$(echo "$cleaned" | tr -s '[:space:]' '\n' | grep -v '^$' | wc -l)
        if [[ $words -ge 12 && $words -le 24 ]]; then
            valid=0
            if [ -n "$BIP39_WORDLIST" ] && [ -f "$BIP39_WORDLIST" ]; then
                invalid=$(echo "$cleaned" | tr ' ' '\n' | grep -v -f "$BIP39_WORDLIST" | wc -l)
                [[ $invalid -eq 0 ]] && valid=1
            else
                valid=1
            fi
            if [[ $valid -eq 1 ]]; then
                severity=9
                echo -e "${GREEN}${BOLD}!! VALID MNEMONIC ($words words, sev=9)${NC} entr:$entr → $cleaned"
                ((cnt_mnem++)); high_conf=1
            else
                echo -e "${YELLOW}~ Possible mnemonic (BIP-39 invalid)${NC} → $cleaned"
            fi
        fi
    elif [[ $cleaned =~ $PROVIDER ]]; then
        severity=$((6 + context_score))
        echo -e "${BLUE}+ PROVIDER / API KEY (sev=$severity)${NC} entr:$entr → $cleaned"
        ((cnt_api++))
    elif [[ $cleaned =~ $WALLET ]]; then
        severity=7
        echo -e "${MAGENTA}+ WALLET CREATION (sev=7)${NC} entr:$entr → $cleaned"
        ((cnt_wallet++))
    elif [[ $cleaned =~ $JWT ]]; then
        severity=5
        echo -e "${MAGENTA}+ JWT / AUTH TOKEN (sev=5)${NC} entr:$entr → $cleaned"
        ((cnt_jwt++))
    elif [[ $cleaned =~ $DEV_LEAK ]]; then
        severity=$((4 + context_score))
        echo -e "${MAGENTA}+ DEV / CONFIG LEAK (sev=$severity)${NC} entr:$entr → $cleaned"
        ((cnt_dev++))
    elif (( $(echo "$entr > 4.4" | bc -l) )) && (( context_score >= 2 )); then
        severity=$((5 + context_score))
        echo -e "${MAGENTA}~ HIGH ENTROPY + CONTEXT (sev=$severity, entr=$entr)${NC} → $cleaned"
        ((cnt_high_ent++))
    else
        severity=2
        echo -e "${YELLOW}+ Possible match (sev=2)${NC} → $cleaned"
        ((cnt_other++))
    fi

    if [ -n "$OUTPUT_FILE" ]; then echo "$cleaned" >> "$OUTPUT_FILE"; fi
    if [ -n "$HIGH_CONF_FILE" ] && [[ $high_conf -eq 1 ]]; then echo "$cleaned" >> "$HIGH_CONF_FILE"; fi
    if $JSONL; then
        jq -nc --arg s "$cleaned" --arg e "$entr" --argjson v "$severity" --arg addr "$address" --arg bal "$balance" \
            '{line: $s, entropy: $e|tostring, severity: $v, address: $addr, balance: $bal}' >> findings.jsonl 2>/dev/null || true
    fi

    $VERBOSE && echo "   └─ context: kw=$has_keyword assign=$has_assign quote=$has_quote noise=$is_noise score=$context_score entr=$entr"
done

# ────────────────────────────────────────────────────────────────
# Summary
# ────────────────────────────────────────────────────────────────
echo -e "\n${CYAN}────────────────────────────────────────────────────────────────${NC}"
echo -e "${YELLOW}${BOLD}Hunt completed — Summary${NC}"
echo -e " ${RED}Private keys:${NC} $cnt_priv"
echo -e " ${GREEN}Mnemonics:${NC} $cnt_mnem"
echo -e " ${BLUE}Provider/API keys:${NC} $cnt_api"
echo -e " ${MAGENTA}Wallet creation:${NC} $cnt_wallet"
echo -e " ${MAGENTA}JWT/Auth:${NC} $cnt_jwt"
echo -e " ${MAGENTA}Dev leaks:${NC} $cnt_dev"
echo -e " ${MAGENTA}High-entropy:${NC} $cnt_high_ent"
echo -e " ${YELLOW}Other:${NC} $cnt_other"
echo -e " ${CYAN}Balance checks:${NC} $cnt_bal_checked"
echo -e " ${CYAN}Total findings:${NC} $cnt_total"
echo -e "${CYAN}────────────────────────────────────────────────────────────────${NC}"

echo -e "\n${MAGENTA}Notes:${NC}"
echo " • Public RPC (${RPC_URL}) may be slow or rate-limited"
echo " • Address derivation is placeholder — use Python + ecdsa for real secp256k1"
echo " • NEVER use discovered keys on mainnet!"

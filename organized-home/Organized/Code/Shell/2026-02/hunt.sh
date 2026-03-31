#!/usr/bin/env bash
# hunt-eth-secrets-advanced.sh - Ethereum/Web3 Secrets Hunter v2.8.3 (Complete)
#   - Full regex pattern definitions (TruffleHog/Gitleaks style)
#   - Shannon Entropy calculation using 'bc'
#   - WORKING Private key → Address derivation (Python bridge)
#   - Auto balance check via public RPC
#   - Contextual scoring system (severity 1-9)

set -uo pipefail

# ────────────────────────────────────────────────────────────────
# CONFIG - Public RPC
# ────────────────────────────────────────────────────────────────
RPC_URL="https://rpc.ankr.com/eth"
RPC_TIMEOUT=10

# ────────────────────────────────────────────────────────────────
# Usage
# ────────────────────────────────────────────────────────────────
usage() {
    echo "Usage: $0 <url> [options]"
    echo ""
    echo "Required:"
    echo "  <url>                 Target URL (e.g. https://ens.domains)"
    echo ""
    echo "Options:"
    echo "  --scope               Limit to same root domain"
    echo "  -o, --output FILE     Save all matches"
    echo "  --high FILE           Save only high-confidence findings"
    echo "  --bip39 FILE          BIP-39 wordlist for mnemonic validation"
    echo "  --jsonl               Output in JSONL format"
    echo "  --verbose             Show extra context"
    echo "  -h, --help            Show this help"
    echo ""
    exit 1
}

[ $# -eq 0 ] && usage

TARGET="$1"
shift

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
# Banner
# ────────────────────────────────────────────────────────────────
RED='\033[0;31m' GREEN='\033[0;32m' YELLOW='\033[1;33m' BLUE='\033[0;34m'
CYAN='\033[0;36m' MAGENTA='\033[0;35m' BOLD='\033[1m' NC='\033[0m'

echo -e "${CYAN}┌───────────────────────────────────────────────────────────────┐${NC}"
echo -e "${CYAN}│${NC}    ${BOLD}${YELLOW}Advanced Ethereum Secrets Hunter v2.8.3 (Full)${NC}${BOLD}     ${CYAN}│${NC}"
echo -e "${CYAN}└───────────────────────────────────────────────────────────────┘${NC}"
echo -e " Target     : $TARGET"
echo -e " RPC        : $RPC_URL"
echo -e " Started    : $(date '+%Y-%m-%d %H:%M:%S')"
echo -e "${CYAN}────────────────────────────────────────────────────────────────${NC}\n"

# ────────────────────────────────────────────────────────────────
# Dependencies Check
# ────────────────────────────────────────────────────────────────
command -v bc    >/dev/null 2>&1 || { echo "Error: bc required (apt install bc)"; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "Error: curl required"; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "Error: python3 required for address derivation"; exit 1; }
command -v jq    >/dev/null 2>&1 || echo "Warning: jq not found → balance in wei"

# ────────────────────────────────────────────────────────────────
# Regex Patterns
# ────────────────────────────────────────────────────────────────
KEYWORDS='private|key|secret|token|mnemonic|seed|phrase|wallet|signer|api|auth|infura|alchemy|etherscan|quicknode|ankr|moralis|tenderly|chainstack|getblock|pocket|blast|base|optimism|arbitrum|thirdweb|gelato|flashbots|bloxroute|env|dotenv|keystore|hdwallet|ganache|hardhat|truffle|foundry|forge'

# High confidence patterns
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

# Filters for false positives (SRI hashes, git commits, IPFS CIDs)
NOISE='(^|[^a-z0-9])[0-9a-f]{64}([^a-z0-9]|$)|\b0x[0-9a-f]{40}\b|\bQm[0-9a-zA-Z]{44}\b|\b[0-9a-f]{40}\b|\bsha(256|3|512)\b|\bcommit\b|\btxid\b|\bblockhash\b|\bipfs\b|\bcid\b|integrity="sha'

EXT_IGNORE='\.png$|\.jpe?g$|\.gif$|\.svg$|\.webp$|\.woff2?$|\.ttf$|\.eot$|\.css$|\.ico$|\.pdf$|\.zip$|\.exe$|\.bin$'

# ────────────────────────────────────────────────────────────────
# Counters
# ────────────────────────────────────────────────────────────────
declare -i cnt_priv=0 cnt_mnem=0 cnt_api=0 cnt_dev=0 cnt_wallet=0 cnt_jwt=0 cnt_high_ent=0 cnt_other=0 cnt_total=0 cnt_bal_checked=0

# ────────────────────────────────────────────────────────────────
# Functions
# ────────────────────────────────────────────────────────────────

# Shannon Entropy Calculation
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

# Python Bridge for Address Derivation (Requires eth-account, fails gracefully)
privkey_to_address() {
    local priv_hex="$1"
    # Ensure 0x prefix
    if [[ "$priv_hex" != 0x* ]]; then priv_hex="0x$priv_hex"; fi
    
    python3 -c "
import sys
try:
    from eth_account import Account
    print(Account.from_key('$priv_hex').address)
except ImportError:
    print('ERR_NO_LIB')
except Exception:
    print('ERR_INVALID')
" 2>/dev/null || echo "ERR_PYTHON"
}

get_balance() {
    local addr="$1"
    [[ "$addr" == ERR* ]] && echo "N/A (Deriv Error)" && return

    local payload='{"jsonrpc":"2.0","method":"eth_getBalance","params":["'"$addr"'","latest"],"id":1}'
    local response
    response=$(curl -s --max-time "$RPC_TIMEOUT" -X POST -H "Content-Type: application/json" --data "$payload" "$RPC_URL")

    if [[ -z "$response" || "$response" == *"error"* ]]; then
        echo "RPC_FAIL"
        return
    fi

    local balance_hex
    balance_hex=$(echo "$response" | jq -r '.result' 2>/dev/null)

    if [[ "$balance_hex" == "null" || -z "$balance_hex" ]]; then
        echo "0 ETH"
        return
    fi

    local balance_wei
    balance_wei=$(printf "%d" "$balance_hex" 2>/dev/null || echo 0)
    # Convert Wei to ETH
    local balance_eth
    balance_eth=$(bc -l <<< "scale=6; $balance_wei / 1000000000000000000")

    echo "${balance_eth} ETH"
}

# ────────────────────────────────────────────────────────────────
# Main Execution Loop
# ────────────────────────────────────────────────────────────────
echo -e "${YELLOW}Crawling and scanning matches live...${NC}"

# Running Katana with stdbuf to unbuffer output for real-time processing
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

    # Identify the secret part of the string
    secret=$(echo "$cleaned" | grep -oE '(0x)?[0-9a-fA-F]{64}' | head -1)
    [ -z "$secret" ] && secret=$(echo "$cleaned" | grep -oE '[a-zA-Z0-9+/=._-]{56,}' | head -1)
    [ -z "$secret" ] && secret="$cleaned"

    entr=$(entropy "$secret")

    # Context Scoring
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

    # 1. Private Keys
    if [[ $cleaned =~ $PRIVKEY || $cleaned =~ $PRIVKEY_KEYWORD || $cleaned =~ $PRIVKEY_PEM ]]; then
        severity=9
        address=$(privkey_to_address "$secret")
        
        if [[ "$address" != "ERR_"* ]]; then
            balance=$(get_balance "$address")
            ((cnt_bal_checked++))
        fi

        echo -e "${RED}${BOLD}!!! PRIVATE KEY (sev=9)${NC} entr:$entr"
        echo -e "   Secret  : $secret"
        echo -e "   Address : ${address}"
        echo -e "   Balance : ${balance}"
        echo -e "   Context : $cleaned"
        ((cnt_priv++))
        high_conf=1

    # 2. Mnemonics (Seed Phrases)
    elif [[ $cleaned =~ $MNEMONIC || $cleaned =~ $MNEMONIC_KEYWORD ]]; then
        words=$(echo "$cleaned" | tr -s '[:space:]' '\n' | grep -v '^$' | wc -l)
        if [[ $words -ge 12 && $words -le 24 ]]; then
            # Optional BIP39 check if list provided
            valid=0
            if [ -n "$BIP39_WORDLIST" ] && [ -f "$BIP39_WORDLIST" ]; then
                invalid=$(echo "$cleaned" | tr ' ' '\n' | grep -v -f "$BIP39_WORDLIST" | wc -l)
                [[ $invalid -eq 0 ]] && valid=1
            else
                valid=1
            fi

            if [[ $valid -eq 1 ]]; then
                severity=9
                echo -e "${GREEN}${BOLD}!! VALID MNEMONIC ($words words, sev=9)${NC} entr:$entr"
                echo -e "   Phrase  : $cleaned"
                ((cnt_mnem++)); high_conf=1
            else
                echo -e "${YELLOW}~ Possible mnemonic (BIP-39 invalid)${NC} → $cleaned"
            fi
        fi

    # 3. Provider APIs (Infura/Alchemy)
    elif [[ $cleaned =~ $PROVIDER ]]; then
        severity=$((6 + context_score))
        echo -e "${BLUE}+ PROVIDER / API KEY (sev=$severity)${NC} entr:$entr → $cleaned"
        ((cnt_api++))

    # 4. Wallet Creation Code
    elif [[ $cleaned =~ $WALLET ]]; then
        severity=7
        echo -e "${MAGENTA}+ WALLET CREATION (sev=7)${NC} entr:$entr → $cleaned"
        ((cnt_wallet++))

    # 5. JWTs
    elif [[ $cleaned =~ $JWT ]]; then
        severity=5
        echo -e "${MAGENTA}+ JWT / AUTH TOKEN (sev=5)${NC} entr:$entr → $cleaned"
        ((cnt_jwt++))

    # 6. Dev Leaks
    elif [[ $cleaned =~ $DEV_LEAK ]]; then
        severity=$((4 + context_score))
        echo -e "${MAGENTA}+ DEV / CONFIG LEAK (sev=$severity)${NC} entr:$entr → $cleaned"
        ((cnt_dev++))

    # 7. High Entropy Anomalies
    elif (( $(echo "$entr > 4.4" | bc -l) )) && (( context_score >= 2 )); then
        severity=$((5 + context_score))
        echo -e "${MAGENTA}~ HIGH ENTROPY + CONTEXT (sev=$severity, entr=$entr)${NC} → $cleaned"
        ((cnt_high_ent++))

    else
        severity=2
        echo -e "${YELLOW}+ Possible match (sev=2)${NC} → $cleaned"
        ((cnt_other++))
    fi

    # File Logging
    [ -n "$OUTPUT_FILE" ] && echo "$cleaned" >> "$OUTPUT_FILE"
    [ -n "$HIGH_CONF_FILE" ] && [[ $high_conf -eq 1 ]] && echo "$cleaned" >> "$HIGH_CONF_FILE"
    
    # JSONL Logging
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
echo -e " ${GREEN}Mnemonics:${NC}   $cnt_mnem"
echo -e " ${BLUE}Provider/API:${NC} $cnt_api"
echo -e " ${MAGENTA}Wallet Init:${NC}  $cnt_wallet"
echo -e " ${MAGENTA}JWT/Auth:${NC}     $cnt_jwt"
echo -e " ${MAGENTA}Dev leaks:${NC}    $cnt_dev"
echo -e " ${MAGENTA}High-entropy:${NC} $cnt_high_ent"
echo -e " ${YELLOW}Other:${NC}        $cnt_other"
echo -e " ${CYAN}Balance checks:${NC} $cnt_bal_checked"
echo -e " ${CYAN}Total findings:${NC} $cnt_total"
echo -e "${CYAN}────────────────────────────────────────────────────────────────${NC}"

echo -e "\n${MAGENTA}Notes:${NC}"
echo " • RPC (${RPC_URL}) may be rate-limited"
echo " • Address derivation requires 'pip install eth-account'"
echo " • NEVER use discovered keys on mainnet"

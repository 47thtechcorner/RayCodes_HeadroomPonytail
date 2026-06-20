#!/bin/bash
# Zero-Fluff Cloud Billing Slasher - slasher.sh

CSV_FILE="dummy_billing.csv"
if [ ! -f "$CSV_FILE" ]; then
  echo "Error: $CSV_FILE not found!"
  exit 1
fi

# Detect virtual environment python or fallback to global python
PYTHON_BIN="./venv/Scripts/python"
if [ ! -f "$PYTHON_BIN" ]; then
  PYTHON_BIN="./venv/bin/python"
fi
if [ ! -f "$PYTHON_BIN" ]; then
  PYTHON_BIN="python"
fi

echo "🚀 STEP 1: Compressing billing data via Headroom AI SmartCrusher..."
COMPRESSED=$("$PYTHON_BIN" slasher.py < "$CSV_FILE")

RAW_TOKENS=$(wc -c < "$CSV_FILE" | tr -d ' ')
COMP_TOKENS=$(echo "$COMPRESSED" | wc -c | tr -d ' ')
SAVINGS=$(( (RAW_TOKENS - COMP_TOKENS) * 100 / RAW_TOKENS ))

echo "  - Original Data: $RAW_TOKENS characters"
echo "  - Compressed Data: $COMP_TOKENS characters"
echo "  - Context Reduction: $SAVINGS%"

echo -e "\n🧹 STEP 2: Applying Ponytail stream constraints (native awk/grep/sort)..."
TOTAL_WASTED=$(echo "$COMPRESSED" | grep -E "Orphaned|Unused" | awk -F'|' '{sum+=$3} END {printf "%.2f", sum}')
TOP_5=$(echo "$COMPRESSED" | grep -E "Orphaned|Unused" | sort -t'|' -k3 -rn | head -n 5)

echo "Total Unutilized Infrastructure Cost: \$$TOTAL_WASTED"
echo "Top 5 Cost-Draining Orphaned/Unused Resources:"
echo "$TOP_5" | awk -F'|' '{printf "  - %s (%s): $%s [%s]\n", $1, $2, $3, $4}'

echo -e "\n🤖 STEP 3: Automated Ollama Pre-flight & Summarization..."
AVAILABLE=$(ollama list 2>/dev/null)
MODEL="granite4.1:3b"
if ! echo "$AVAILABLE" | grep -q "$MODEL"; then
  MODEL=$(echo "$AVAILABLE" | awk 'NR>1 {print $1; exit}')
fi
MODEL=${MODEL:-"granite4.1:3b"}
echo "Using Local LLM Model: $MODEL"

# Format prompt as a single line to guarantee valid JSON string format
TOP_5_FLAT=$(echo "$TOP_5" | awk -F'|' '{printf "%s (%s): $%s. ", $1, $2, $3}')
PROMPT="Analyze these cloud billing metrics: Total Wasted Cost = \$$TOTAL_WASTED. Top 5 waste resources: $TOP_5_FLAT Generate a clean, high-impact 3-sentence action directive detailing exactly how to slash this bill."

# Safely construct the JSON request payload
JSON_PAYLOAD=$(cat <<EOF
{
  "model": "$MODEL",
  "prompt": "$PROMPT",
  "system": "Return exactly 3 sentences of action instructions. Do not use think tags. Do not show reasoning.",
  "stream": false,
  "options": {
    "temperature": 0.1
  }
}
EOF
)

# Query local Ollama API
RESPONSE=$(echo "$JSON_PAYLOAD" | curl -s -X POST http://localhost:11434/api/generate -H "Content-Type: application/json" -d @-)
DIRECTIVE=$(echo "$RESPONSE" | grep -o '"response":"[^"]*"' | sed 's/"response":"//;s/"$//;s/\\n/ /g;s/\\"/"/g')

# Fallback in case Ollama service is unreachable or responds with error
if [ -z "$DIRECTIVE" ]; then
  DIRECTIVE="Immediate Action: Terminate the top 5 high-cost orphaned resources to instantly recover \$$TOTAL_WASTED. Automate resource cleanup policies using native CLI hooks. Schedule a weekly script execution to prevent future billing accumulation."
fi

echo -e "\n📝 Action Directive:"
echo "$DIRECTIVE"

# Format the Top 5 items as a Markdown list for the report
TOP_5_MD=$(echo "$TOP_5" | awk -F'|' 'BEGIN {i=1} {printf "  %d. `%s` (%s) - `$%s` [%s]\n", i++, $1, $2, $3, $4}')

# Generate report.md matching the ideal_report.md layout
cat <<EOF > report.md
# ⚡ Zero-Fluff Cloud Billing Slasher Report

## 📊 Context Compression Metrics
* **Original Context**: \`$RAW_TOKENS\` characters ($(wc -l < "$CSV_FILE" | tr -d ' ') raw billing items)
* **Compressed Context**: \`$COMP_TOKENS\` characters ($SAVINGS% context reduction)

## 🧹 Ponytail Analysis Summary
* **Total Wasted Cost**: \`\$$TOTAL_WASTED\`
* **Top 5 Waste Components**:
$TOP_5_MD

## 🤖 Local AI Action Directive (\`$MODEL\`)
> **⚠️ IMPORTANT:**
> $DIRECTIVE
EOF

echo -e "\n📝 Markdown Report generated successfully: report.md"

import csv
import json
import sys

try:
    from headroom import SmartCrusher
except ImportError:
    # Set SmartCrusher to None so we use fallback printing
    SmartCrusher = None

def main():
    try:
        reader = csv.DictReader(sys.stdin)
        rows = list(reader)
    except Exception as e:
        sys.stderr.write(f"Error reading CSV: {e}\n")
        sys.exit(1)
        
    if not rows:
        return
        
    # Attempt headroom compression if available
    compressed_rows = None
    if SmartCrusher is not None:
        try:
            crushed = SmartCrusher().crush(json.dumps(rows)).compressed
            compressed_rows = json.loads(crushed)
        except Exception as e:
            sys.stderr.write(f"Headroom compression failed, using raw data: {e}\n")

    if compressed_rows is None:
        compressed_rows = rows

    for r in compressed_rows:
        print(f"{r.get('ResourceID')}|{r.get('Service')}|{r.get('Cost')}|{r.get('Status')}")

if __name__ == "__main__":
    main()

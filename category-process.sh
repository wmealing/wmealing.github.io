#!/bin/bash

echo "Starting batch conversion..."

# Function to generate an index page
generate_index() {
    local TAG=$1
    local FILENAME=$2
    local TITLE=$3
    local DESC=${4:-"Articles by Wade Mealing about ${TITLE%% posts}."}

    echo "Generating index for $TAG ($FILENAME)..."
    
    local INDEX_FILE="${FILENAME}.org"
    
    echo "#+TITLE: $TITLE" > "$INDEX_FILE"
    echo "#+DESCRIPTION: $DESC" >> "$INDEX_FILE"
    echo "#+SETUPFILE: \"./setupfile.org\"" >> "$INDEX_FILE"
    echo "#+INCLUDE: \"navbar.html\" export html" >> "$INDEX_FILE"
    echo "" >> "$INDEX_FILE"
    echo "* Posts tagged with $TAG" >> "$INDEX_FILE"
    echo "" >> "$INDEX_FILE"

    # Find all org files with the matching tag and extract their titles
    # We use a more precise grep to match the tag within the :colon:separated:list:
    grep -l "#+FILETAGS: .*:$TAG:" *.org | while read -r f; do
        # Skip the index file itself if it happens to match
        if [[ "$f" != "$INDEX_FILE" ]]; then
            TITLE_VAL=$(grep "^#+TITLE:" "$f" | sed 's/#+TITLE: //')
            # If no title found, use filename
            if [ -z "$TITLE_VAL" ]; then TITLE_VAL="$f"; fi
            
            HTML_FILE="${f%.org}.html"
            echo "- [[file:$HTML_FILE][$TITLE_VAL]]" >> "$INDEX_FILE"
        fi
    done

    INDEX_FILES+=("$INDEX_FILE")
}

INDEX_FILES=()

# 1. Generate Main Category Pages
# Systems
generate_index "systems" "systems" "Systems programming posts"
# Security
generate_index "security" "security" "Linux security posts"
# Tooling
generate_index "tooling" "tooling" "Developer tooling posts"
# Personal
generate_index "personal" "personal" "Personal posts" "Wade Mealing on work ethic, habits, growing up in the Queensland bush, and life outside of code."

# 2. Generate Subcategory Pages
# Systems Subcategories
for SUB in erlang clojure lfe cellium lisp cobol midi; do
    CAP_SUB=$(echo "$SUB" | awk '{print toupper(substr($0,1,1))tolower(substr($0,2))}')
    if [[ "$SUB" == "lfe" ]]; then CAP_SUB="Lisp Flavored Erlang (LFE)"; fi
    if [[ "$SUB" == "erlang" ]]; then CAP_SUB="Erlang/OTP"; fi
    if [[ "$SUB" == "lisp" ]]; then CAP_SUB="Common Lisp"; fi
    if [[ "$SUB" == "cobol" ]]; then CAP_SUB="COBOL"; fi
    if [[ "$SUB" == "midi" ]]; then CAP_SUB="MIDI"; fi
    if [[ "$SUB" == "cellium" ]]; then CAP_SUB="Cellium (Erlang TUI)"; fi
    generate_index "$SUB" "systems-${SUB}" "$CAP_SUB posts"
done

# Security Subcategories
for SUB in kernel ebpf malware rust; do
    CAP_SUB=$(echo "$SUB" | awk '{print toupper(substr($0,1,1))tolower(substr($0,2))}')
    if [[ "$SUB" == "ebpf" ]]; then CAP_SUB="eBPF"; fi
    if [[ "$SUB" == "kernel" ]]; then CAP_SUB="Linux kernel security"; fi
    if [[ "$SUB" == "malware" ]]; then CAP_SUB="Malware analysis"; fi
    generate_index "$SUB" "security-${SUB}" "$CAP_SUB posts"
done

# Tooling Subcategories
for SUB in emacs cicd openscad git janet; do
    CAP_SUB=$(echo "$SUB" | awk '{print toupper(substr($0,1,1))tolower(substr($0,2))}')
    if [[ "$SUB" == "cicd" ]]; then CAP_SUB="CI/CD"; fi
    if [[ "$SUB" == "openscad" ]]; then CAP_SUB="OpenSCAD"; fi
    generate_index "$SUB" "tooling-${SUB}" "$CAP_SUB posts"
done

# 3. Export the generated indexes to HTML, several at a time
printf '%s\0' "${INDEX_FILES[@]}" | xargs -0 -n 1 -P "${JOBS:-4}" sh -c '
    emacs --batch -l ./canonical.el "$1" --eval "(setq org-export-with-broken-links t)" -f org-html-export-to-html
' sh

echo "Category and subcategory generation complete."

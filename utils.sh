function compare_version() {
    # Compare two version strings and return "greater", "less" or "equal"
    if [[ "$1" = "$2" ]]; then
        echo "equal"
    elif [[ $(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n 1) = "$2" ]]; then
        echo "greater"
    else
        echo "less"
    fi
}
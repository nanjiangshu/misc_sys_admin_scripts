#!/bin/bash
PrintHelp()
{
    echo "Usage: swapfile.sh file1 file2"
    echo "  shell script for swapping the content of two files"
    echo "Last modified 2006-05-02, Nanjiang Shu"
}

case "$1" in
    -h|--help) PrintHelp; exit 0;;
esac

if [ $# -ne 2 ]; then
    PrintHelp
    exit 1
fi

file1=$1
file2=$2
for f in "$file1" "$file2"; do
    if [ ! -e "$f" ] && [ ! -L "$f" ]; then
        echo "Error: '$f' does not exist" >&2
        exit 1
    fi
done
if [ "$file1" -ef "$file2" ]; then
    echo "Error: '$file1' and '$file2' are the same file" >&2
    exit 1
fi

# private temp dir next to file1, so the first mv stays on the same
# filesystem and cannot collide with an existing file
tmpdir=$(mktemp -d "$(dirname -- "$file1")/.swapfile.XXXXXX") || exit 1
tmpfile="$tmpdir/file"

mv -- "$file1" "$tmpfile" || { rmdir "$tmpdir"; exit 1; }
if ! mv -- "$file2" "$file1"; then
    # put file1 back where it was
    mv -- "$tmpfile" "$file1" && rmdir "$tmpdir"
    exit 1
fi
if ! mv -- "$tmpfile" "$file2"; then
    echo "Error: the content of '$file1' is left in '$tmpfile'" >&2
    exit 1
fi
rmdir "$tmpdir"

#!/bin/bash

# Text to PDF Converter
# Converts one or more plain text files to PDF format with the same base filenames
# Supports optional column layout (default: 1 column)

# Default values
COLUMNS=1

# Parse command-line options
while [ "$#" -gt 0 ]
do
    case "$1" in
        -c|--columns)
            case "$2" in
                ''|*[!0-9]*)
                    echo "Error: Invalid column count '$2'" 1>&2
                    exit 1
                    ;;
                *)
                    if [ "$2" -lt 1 ]; then
                        echo "Error: Invalid column count '$2'" 1>&2
                        exit 1
                    fi
                    COLUMNS="$2"
                    shift 2
                    ;;
            esac
            ;;
        --columns=*)
		val="$(echo "$1" | sed 's/^--columns=//')"
            case "$val" in
                ''|*[!0-9]*)
                    echo "Error: Invalid column count '$val'" 1>&2
                    exit 1
                    ;;
                *)
                    if [ "$val" -lt 1 ]; then
                        echo "Error: Invalid column count '$val'" 1>&2
                        exit 1
                    fi
                    COLUMNS="$val"
                    shift
                    ;;
            esac
            ;;
        -*)
            echo "Error: Unknown option '$1'" 1>&2
            exit 1
            ;;
        *)
            break
            ;;
    esac
done

# Check if input files were provided
if [ "$#" -eq 0 ]; then
    echo "Error: Please provide one or more text files as arguments" >&2
    echo "Usage: $0 [-c N|--columns=N] <file1> [file2] [file3] ..." >&2
    echo "  -c N, --columns=N  Set number of columns (default: 1)" >&2
    exit 1
fi

# Check for required dependencies
if ! command -v enscript 1> /dev/null 2>&1 || ! command -v ps2pdf 1> /dev/null 2>&1; then
    echo "Error: Required packages 'enscript' and 'ghostscript' are not installed" >&2
    exit 1
fi

# Initialize counters
success_count=0
fail_count=0

# Process each file
while [ "$#" -gt 0 ]; do
    input_file="$1"
    shift

    # Verify file exists
    if [ ! -f "$input_file" ]; then
        echo "Warning: File '$input_file' does not exist - skipping" 1>&2
	fail_count="$(expr "$fail_count" + 1)"
        continue
    fi

    # Verify file is readable
    if [ ! -r "$input_file" ]; then
        echo "Warning: Cannot read file '$input_file' - skipping" 1>&2
	fail_count="$(expr "$fail_count" + 1)"
        continue
    fi

    # Get filename without extension
    input_file="$(realpath "${input_file}")"
    base_name="${input_file%.*}"

    # Set output PDF filename
    output_file="${base_name}.pdf"

    echo "Converting '$input_file' to '$output_file' (${COLUMNS} column(s))..."

    if [ "$COLUMNS" = 1 ]; then
        # Single column
        enscript "$input_file" --output=- | ps2pdf - "$output_file"
        stat="$?"
    else
        if command -v psnup >/dev/null 2>&1; then
            enscript "$input_file" --output=- | psnup -"$COLUMNS" | ps2pdf - "$output_file"
            stat="$?"
        else
            echo "Warning: 'psnup' not found - using enscript's native column support" 1>&2
            enscript "$input_file" --columns="$COLUMNS" --output=- | ps2pdf - "$output_file"
            stat="$?"
        fi
    fi

    if [ "$stat" -eq 0 ]; then
        echo "Success: Created '$output_file'"
	success_count="$(expr "$success_count" + 1)"
    else
        echo "Error: Failed to convert '$input_file'" 1>&2
	fail_count="$(expr "$fail_count" + 1)"
    fi
done

echo "Conversion complete: $success_count succeeded, $fail_count failed"

if [ "$fail_count" -gt 0 ]
then
    exit 1
else
    exit 0
fi

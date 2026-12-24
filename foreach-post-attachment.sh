#!/bin/sh
# Parse multipart form-data from stdin (HTTP request); run the given command once per attachment, with the attachment piped to its stdin.
# Usage: request | ./httpostin.sh ./foreach-post-attachment.sh command [args...]  (each field part piped to "command args..." stdin)
# Read request line and headers to extract multipart boundary.
read -r request_line
boundary=""
while IFS= read -r header; do
  header=$(printf '%s' "$header" | tr -d '\r')
  [ -n "$header" ] || break
  case $header in
    *boundary=*) boundary=${header#*boundary=} ;;
  esac
done
# Buffer each attachment part (filename= present), then pipe it to the command at its closing boundary; no temp files.
# Plain fields (no filename=) are skipped.
part=""
in_part=
NL='
'
while IFS= read -r line; do
  line=$(printf '%s' "$line" | tr -d '\r')
  case $line in
    "--$boundary--")
      [ -n "$in_part" ] && printf '%s\n' "$part" | "$@"
      break ;;
    "--$boundary")
      [ -n "$in_part" ] && printf '%s\n' "$part" | "$@"
      part=""
      in_part= ;;
    *filename=*) in_part=x ;;
    *) [ -n "$in_part" ] && part="$part$line$NL" ;;
  esac
done
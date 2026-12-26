# Source from Bash. The helper restricts both names and values.
rescue_values=$(/usr/bin/python3 -I "$(dirname "${BASH_SOURCE[0]}")/host-config") || exit 1
while IFS='=' read -r rescue_name rescue_value; do
  printf -v "$rescue_name" '%s' "$rescue_value"
done <<< "$rescue_values"
unset rescue_values rescue_name rescue_value

#!/bin/sh
# Writes the API address the browser should call. Set API_URL on the container.
set -e
: "${API_URL:=http://localhost:5017/}"
printf '{\n  "serviceUrl": "%s"\n}\n' "$API_URL" > /usr/share/nginx/html/config.json
echo "CreditBridge web: API_URL=$API_URL"

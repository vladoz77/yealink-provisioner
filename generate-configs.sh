
#!/usr/bin/env bash

set -euo pipefail

export LANG=C.UTF-8
export LC_ALL=C.UTF-8

CSV_FILE="phones.csv"
OUTPUT_DIR="prov"
SIP_SERVER="pbx.example.com"
SIP_PORT="5060"

# Проверяем наличие CSV
if [[ ! -f "$CSV_FILE" ]]; then
    echo "Error: CSV file not found: $CSV_FILE"
    exit 1
fi

mkdir -p "$OUTPUT_DIR"
chmod 755 "$OUTPUT_DIR"

# Пропускаем заголовок CSV
while IFS=, read -r mac username user pass || [[ -n "$mac$username$user$pass" ]]; do

    mac=$(printf '%s' "$mac" |
        tr -d '[:space:]\r:-' |
        tr '[:upper:]' '[:lower:]')

    username=$(printf '%s' "$username" | tr -d '\r')
    
    user=$(printf '%s' "$user" | tr -d '\r')
    pass=$(printf '%s' "$pass" | tr -d '\r')

    # Пропускаем пустые строки
    [[ -z "$mac" ]] && continue

    # Проверяем MAC
    if [[ ! "$mac" =~ ^[0-9a-f]{12}$ ]]; then
        echo "Invalid MAC: $mac"
        continue
    fi

    # Проверяем SIP username
    if [[ -z "$user" || -z "$pass" ]]; then
        echo "Invalid SIP credentials for MAC: $mac"
        continue
    fi

    # Генерируем конфигурацию
    cat > "$OUTPUT_DIR/$mac.cfg" <<EOF
#!version:1.0.0.1

account.1.enable = 1
account.1.label = $username
account.1.display_name = $username
account.1.user_name = $user
account.1.auth_name = $user
account.1.password = $pass
account.1.sip_server.1.address = $SIP_SERVER
account.1.sip_server_host.legacy = $SIP_SERVER
EOF

    chmod 644 "$OUTPUT_DIR/$mac.cfg"

    echo "Generated: $OUTPUT_DIR/$mac.cfg"

done < <(tail -n +2 "$CSV_FILE")

echo
echo "Provisioning configs generated!"


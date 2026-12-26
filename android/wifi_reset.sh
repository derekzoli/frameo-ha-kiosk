#!/system/bin/sh
# Mini-server della cornice (netcat su 127.0.0.1:8099, avviato da kiosk_start.sh) usato dalla pagina:
#   GET /rssi -> potenza del segnale Wi-Fi in dBm (es. -45), "0" se non collegata
#   GET /caps -> "reboot": dice alla pagina di mostrare il pulsantino di riavvio
#   GET /reboot -> riavvia la cornice
#   GET /wifi -> spegne e riaccende il Wi-Fi (al massimo una volta ogni 30 s)
read -r REQ
ok() { printf 'HTTP/1.0 200 OK\r\nContent-Type: text/plain\r\nAccess-Control-Allow-Origin: *\r\nCache-Control: no-store\r\nContent-Length: %s\r\nConnection: close\r\n\r\n%s' "${#1}" "$1"; }
case "$REQ" in
  *" /rssi"*)
    R=0
    set -- $(grep wlan0 /proc/net/wireless)
    [ -n "$4" ] && R=${4%.}
    ok "$R"
    ;;
  *" /wifi"*)
    ok "ok"
    L=/data/local/tmp/wifi_reset.last
    NOW=$(date +%s); LAST=$(cat $L 2>/dev/null || echo 0)
    if [ $((NOW - LAST)) -ge 30 ]; then
      echo $NOW > $L
      ( sleep 1; svc wifi disable; sleep 4; svc wifi enable ) < /dev/null > /dev/null 2>&1 &
    fi
    ;;
  *" /caps"*) ok "reboot" ;;
  *" /reboot"*)
    ok "ok"
    # non nei primi 2 minuti dall'accensione, per evitare riavvii a catena
    UP=$(cut -d. -f1 /proc/uptime)
    [ "$UP" -ge 120 ] && ( sleep 1; sync; reboot ) < /dev/null > /dev/null 2>&1 &
    ;;
  *) ok "?" ;;
esac

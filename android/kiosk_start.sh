#!/system/bin/sh
# Avvia Fully Kiosk sulla cornice (il firmware Rockchip blocca BOOT_COMPLETED per le app scaricate).
# Va in /system/bin/ e si richiama in fondo a /system/bin/install-recovery.sh:
#   /system/bin/sh /system/bin/kiosk_start.sh > /dev/null 2>&1 &
# ATTENZIONE: salvare con fine riga Unix (LF), non Windows (CRLF).
while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
sleep 8
am start -n de.ozerov.fully/.MainActivity

# Rete di sicurezza Wi-Fi: se la cornice e' bloccata su un access point (riga bssid= nella
# configurazione) e dopo 3 minuti non raggiunge Home Assistant, rimette la configurazione
# originale (.orig, senza blocco) e riavvia il Wi-Fi.
C=/data/misc/wifi/wpa_supplicant.conf
HA=192.168.1.10   # <-- IP di Home Assistant / Home Assistant IP
if grep -q 'bssid=' $C && [ -f $C.orig ]; then
  n=0; ok=0
  while [ $n -lt 36 ]; do
    if ping -c 1 -W 2 $HA > /dev/null 2>&1; then ok=1; break; fi
    n=$((n + 1)); sleep 5
  done
  if [ $ok = 0 ]; then
    cat $C.orig > $C
    svc wifi disable; sleep 4; svc wifi enable
  fi
fi

# se Fully si chiude, lo riapre
while true; do
  sleep 60
  if ! ps | grep -q 'de.ozerov.fully$'; then am start -n de.ozerov.fully/.MainActivity; fi
done

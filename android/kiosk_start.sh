#!/system/bin/sh
# Avvia Fully Kiosk sulla cornice (il firmware Rockchip blocca BOOT_COMPLETED per le app scaricate).
# Va in /system/bin/ e si richiama in fondo a /system/bin/install-recovery.sh:
#   /system/bin/sh /system/bin/kiosk_start.sh > /dev/null 2>&1 &
# ATTENZIONE: salvare con fine riga Unix (LF), non Windows (CRLF).
while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
sleep 8
am start -n de.ozerov.fully/.MainActivity

# Mini-server locale (solo 127.0.0.1:8099) per il pulsante "riavvia Wi-Fi" della pagina.
SRVPID=/data/local/tmp/wifi_srv.pid
srv() { toybox nc -s 127.0.0.1 -p 8099 -L /system/bin/wifi_reset.sh > /dev/null 2>&1 & echo $! > $SRVPID; }
srv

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

# Controllo rete: ogni minuto 15 ping a Home Assistant e, se vanno male, al router.
# Male = almeno 15% persi o ritardo medio di 800 ms, su tutti e due. Dopo 3 controlli negativi di
# fila riavvia il Wi-Fi; poi aspetta 10 minuti (20, 40, 60 se continua ad andare male).
GW=192.168.1.1    # <-- IP del router / router IP
WLOG=/data/local/tmp/wifi_watch.log
bad=0; pause=10; nexttry=0
quality() {  # stampa "persi ritardo"; ritorna 0 se la rete va bene
  O=$(ping -c 15 -i 1 -W 3 $1 2>/dev/null)
  L=100; M=9999
  case "$O" in *'% packet loss'*) L=${O%%'% packet loss'*}; L=${L##* } ;; esac
  case "$O" in *'mdev = '*) M=${O##*'mdev = '}; M=${M#*/}; M=${M%%.*} ;; esac
  echo "$L% $M ms"
  [ "$L" -lt 15 ] && [ "$M" -lt 800 ]
}
watch_net() {
  if Q=$(quality $HA) || Q=$(quality $GW); then
    [ $bad = 0 ] && pause=10
    bad=0; return
  fi
  bad=$((bad + 1))
  UP=$(cut -d. -f1 /proc/uptime)
  AP=$(dumpsys wifi | grep -m1 -oE 'BSSID: [0-9a-f:]+')
  echo "$(date '+%m-%d %T') rete male ($bad/3): $Q $AP" >> $WLOG
  if [ $bad -ge 3 ] && [ $UP -ge $nexttry ]; then
    echo "$(date '+%m-%d %T') riavvio Wi-Fi (prossimo non prima di $pause min)" >> $WLOG
    svc wifi disable; sleep 4; svc wifi enable
    nexttry=$((UP + pause * 60)); bad=0
    pause=$((pause * 2)); [ $pause -gt 60 ] && pause=60
  fi
  tail -n 200 $WLOG > $WLOG.tmp && mv $WLOG.tmp $WLOG
}

# se Fully si chiude, lo riapre
while true; do
  sleep 60
  [ -d /proc/$(cat $SRVPID 2>/dev/null) ] || srv
  if ! ps | grep -q 'de.ozerov.fully$'; then am start -n de.ozerov.fully/.MainActivity; fi
  watch_net
done

# Guida passo-passo: cornice Frameo → pannello Home Assistant

Procedura usata su due cornici Frameo economiche con chip Rockchip e Android 6.0.1 (root già presente):
una **Jeemak F15** (15,6", 1280x800) e una **BMY-107**. Vale per molte cornici simili: prima di tutto
si verificano le caratteristiche (passo 2) e si adatta.

> Nessun segreto nei file: il token di Home Assistant si inserisce a mano nella cornice, mai nel codice.
> Negli esempi `192.168.1.10` è l'IP di Home Assistant e `192.168.1.20` quello della cornice: usate i vostri.

---

## 0. Cosa serve
- PC con **ADB** (Windows: `winget install Google.PlatformTools`).
- **Cavo USB dati** collegato **direttamente al PC**: con un hub USB la cornice non viene vista.
- Home Assistant raggiungibile per **IP** (Android 6 NON risolve i nomi `.local`).
- Un **token di accesso a lungo termine** di HA (Profilo → Sicurezza).

## 1. Attivare ADB sulla cornice
Frameo → Impostazioni → Informazioni → **Programma Beta** ON → collegare USB → `adb devices` → accettare
"Consenti sempre" sullo schermo. Se non compare nulla: cavo solo-ricarica o hub.

## 2. Verificare l'hardware (decide tutto il resto)
```
adb shell getprop ro.build.version.release   # 6.0.1
adb shell getprop ro.board.platform           # rk312x (32 bit, 1 GB RAM)
adb shell su -c id                            # uid=0(root) -> root gia' presente
adb shell wm size                             # 1280x800
adb shell dumpsys package com.android.webview | grep versionName   # 44 (del 2015!)
adb shell dumpsys wifi | grep mWifiInfo       # velocita' del collegamento Wi-Fi
```
Conseguenze:
- WebView 44 → la dashboard standard di HA non funziona. Si usa una **pagina HTML leggera** (ES5, XMLHttpRequest).
- kiosk alternativi che richiedono Android 7 non si installano. Si usa **Fully Kiosk (versione gratuita)**.
- Il Wi-Fi decide la modalità video: con un buon collegamento `stream` (video continuo), con uno debole `snap` (foto in sequenza).

## 3. La pagina del pannello: `www/cancello.html`
Copiarla in HA in `/config/www/cancello.html` (servita come `/local/cancello.html`), insieme a `www/dingdong.wav`.

Indirizzo da aprire sulla cornice (token DOPO il `#`, così il browser non lo invia mai al server):
```
http://192.168.1.10:8123/local/cancello.html?cam=camera.XXX&btn=script.apri_cancello&mode=snap&every=300#TOKEN
```

| parametro | default | note |
|---|---|---|
| `cam` | — | entità telecamera. Meglio lo stream **secondario** |
| `btn` / `label` | — / APRI CANCELLO | automation / script / button / input_button / lock |
| `btn2` / `label2` | `button.vimar_intercom_apri_porta` / APRI CANCELLINO | `none` per toglierlo |
| `mode` | snap | `snap` = foto in sequenza, `stream` = video MJPEG continuo |
| `every` | 1000 | ms tra una foto e l'altra (`snap`) |
| `par` | 1 | foto richieste in parallelo (max 4). Con Wi-Fi lento o ripetitore: 3 |
| `ring` | `event.vimar_intercom_doorbell` | entità del campanello; `none` per disattivare |
| `decline` | `button.vimar_intercom_rifiuta` | chiude la chiamata su tutto l'impianto |
| `sound` / `ringsec` | `/local/dingdong.wav` / 180 | suono in ripetizione, si ferma da solo |
| `zoom` / `zoomsec` | 2 / 30 | doppio tocco = zoom sul punto; ritorno automatico |
| `wifibtn` | 0 | `1` = icona Wi-Fi colorata in base al segnale e pulsante di riavvio (servono gli script del passo 5) |
| `energia` | 0 | `1` = mostra in alto produzione solare / consumo casa / prelievo rete |
| `esole` / `ecasa` / `eprel` | sensori di esempio | entità dei tre valori di energia |

Funzioni: telecamera a schermo intero, ora e data, pulsanti con **doppio tocco di conferma**, campanella che
pulsa con suono continuo e ANNULLA, zoom a doppio tocco, avviso grande **"SEGNALE PERSO… IN ATTESA DI
RICONNESSIONE"** con clessidra, ripresa automatica dopo un riavvio di HA o un calo di Wi-Fi.

### Una pagina, cornici diverse
Ogni cornice apre la stessa pagina con parametri diversi, quindi ognuna ha la sua "plancia" senza
duplicare il codice. Nel nostro caso:
- **Cornice con Wi-Fi buono:** `mode=stream` → video fluido.
- **Cornice su ripetitore Wi-Fi:** `mode=snap&every=300&par=3` con una telecamera ridotta (sotto) e
  `energia=1` per vedere anche i consumi di casa.

### Telecamera ridotta per Wi-Fi lento
`homeassistant/proxy-camera.yaml`: una telecamera `proxy` a 960 px e qualità 70 (~130 KB a foto invece di 450).
Insieme a `par=3` una cornice su ripetitore è passata da una foto ogni 2–4 s a una ogni 0,6 s.

### Qualità del video (`mode=stream`)
HA ricodifica il video MJPEG con ffmpeg e senza parametri esce molto compresso.
HA → integrazione ONVIF → Configura → Argomenti FFmpeg aggiuntivi: `-pred 1 -q:v 3` (2 = massima qualità, 31 = minima).

## 4. Installare Fully Kiosk e impostarlo
APK ufficiale da fully-kiosk.com. `adb install fully.apk`, avviarlo una volta.

**Le impostazioni vanno modificate SOLO così** (altrimenti Fully le sovrascrive o le azzera):
1. `su -c 'pm disable de.ozerov.fully'`
2. copiare `/data/data/de.ozerov.fully/shared_prefs/de.ozerov.fully_preferences.xml` sul PC
3. modificarlo sul PC (non con `sed` sulla cornice: ha azzerato tutto e perso il token)
4. ricaricarlo con `cat file > destinazione` (mantiene proprietario e permessi), poi `pm enable de.ozerov.fully`

Valori: `startURL` (l'indirizzo sopra, con `&amp;` al posto di `&`), `launchOnBoot=true`, `forceImmersive=true`,
`reloadOnWifiOn=true`, `reloadPageFailure=15`, `cacheMode=2` (HA manda i file di `/local` con 31 giorni di cache:
senza questo la cornice non vede le modifiche), `autoplayAudio=true`, `mdmDisableADB=false`, **`kioskMode=false`**.

⚠️ Il kiosk mode di Fully è a pagamento: senza licenza mostra "Please Get a License". Non serve.

## 5. Togliere Frameo e far partire Fully all'accensione
```
su -c 'pm disable net.frameo.frame; pm hide net.frameo.frame'
su -c 'pm disable com.adups.fota; pm disable com.adups.fota.sysoper; pm disable android.rockchip.update.service'
```
- Collegare prima il Wi-Fi dalle impostazioni Android.
- Senza un'app "home" Android resta sul logo all'avvio → installare **KISS Launcher** (F-Droid).
- Il firmware Rockchip **blocca l'avvio automatico** delle app scaricate (`process is bad`), quindi
  `launchOnBoot` non basta. Soluzione: `android/kiosk_start.sh` in `/system/bin/`, richiamato in fondo a
  `/system/bin/install-recovery.sh` (eseguito da root a ogni avvio):
  ```
  mount -o remount,rw /system
  cp -p /system/bin/install-recovery.sh /system/bin/install-recovery.sh.orig
  cp kiosk_start.sh wifi_reset.sh /system/bin/ && chmod 755 /system/bin/kiosk_start.sh /system/bin/wifi_reset.sh
  echo '/system/bin/sh /system/bin/kiosk_start.sh > /dev/null 2>&1 &' >> /system/bin/install-recovery.sh
  mount -o remount,ro /system
  ```
  Lo script apre Fully a fine avvio e lo riapre se si chiude. Va salvato con fine riga Unix (LF).
  Prima di copiarlo, scrivere in `kiosk_start.sh` gli IP di Home Assistant (`HA=`) e del router (`GW=`).

### Pulsanti Wi-Fi e riavvio, controllo automatico della rete
`kiosk_start.sh` avvia `wifi_reset.sh`, un mini-server raggiungibile solo dalla cornice stessa (127.0.0.1:8099).
Con `wifibtn=1` la pagina mostra due icone in basso:
- **Wi-Fi**: verde, gialla, arancio o rossa in base al segnale (grigia se il mini-server non risponde).
  Due tocchi spengono e riaccendono il Wi-Fi.
- **Riavvio**: due tocchi riavviano la cornice (ignorato nei primi 2 minuti dall'accensione).

Inoltre ogni minuto lo script fa 15 ping a Home Assistant e, se vanno male, al router. Dopo 3 controlli negativi di fila
(almeno 15% persi o 800 ms di ritardo medio, su entrambi) riavvia il Wi-Fi, poi aspetta 10, 20, 40, 60 minuti prima di riprovare.
Il registro è `/data/local/tmp/wifi_watch.log` e nasce solo se la rete va male.
Finora il riavvio automatico è stato provato solo in simulazione.

## 6. ADB via Wi-Fi
`su -c 'setprop persist.adb.tcp.port 5555'` → `adb connect 192.168.1.20:5555`.
Con Wi-Fi debole la connessione cade spesso: riconnettere e lanciare comandi brevi, o usare il cavo.

## 7. Audio e fuso orario
- Volume di fabbrica basso: `service call audio 3 i32 3 i32 15 i32 0 s16 com.android.shell`.
- WebView 44 ignora `pause()` su un `<audio loop>`: la pagina ripete il suono a mano e per fermarlo toglie la sorgente.
- Una cornice era su `America/New_York`: `su -c 'setprop persist.sys.timezone Europe/Rome; service call alarm 3 s16 Europe/Rome'`.

## 8. Citofono Vimar Elvox Tab 7S Wi-Fi (40507)
- Integrazione non ufficiale **Vimar Intercom** (github.com/ha-vimar/ha-vimar-intercom), locale via SIP.
- Il QR code che il Tab mostra per l'app View è una chiave: non condividerlo.
- Entità usate: `event.vimar_intercom_doorbell` (squillo), `button.vimar_intercom_apri_porta`,
  `button.vimar_intercom_rifiuta` (zittisce tutta la casa).
- Per il cellulare: `www/citofono.html` dentro una plancia HA con una scheda pagina web
  (`homeassistant/dashboard-citofono.json`); usa l'accesso dell'app HA, niente token.
- `homeassistant/doorbell-history.yaml`: quando suonano arriva la notifica con la foto e si salvano le foto del cancello e
  del videocitofono in `/media/campanello`, tenute 15 giorni. Nella pagina il tasto **STORICO** le sfoglia (con zoom) e
  **SVUOTA STORICO** le cancella tutte dopo doppia conferma. Contiene anche gli script usati dai pulsanti della pagina.

## 9. Problemi incontrati e soluzioni
| sintomo | causa | soluzione |
|---|---|---|
| Cornice bloccata dopo un riavvio di HA | la pagina perdeva la sessione | la pagina riprova da sola e si ricarica quando HA torna; Fully `reloadPageFailure=15` |
| Modifiche alla pagina non visibili | cache di 31 giorni su `/local` | Fully `cacheMode=2` |
| Foto a scatti di 2–4 s | cornice agganciata a un **ripetitore Wi-Fi** collegato via radio | telecamera ridotta + `par=3`; meglio ancora un ripetitore collegato via cavo |
| La cornice vicinissima al router si scollega dopo 2 s ("reason 34") | radio saturata a -30 dBm | qualche metro di distanza dall'access point |
| Bloccare l'access point con `bssid=` | Android 6 lo rimette ad "any" | non funziona; `kiosk_start.sh` ha una rete di sicurezza che ripristina la configurazione |
| Segnale forte ma rete pessima (15–40% di pacchetti persi) | collegamento Wi-Fi degradato, non il segnale | riavvio della cornice; ora c'è il controllo automatico (passo 5) |
| "SEGNALE PERSO" frequente | soglie troppo sensibili su Wi-Fi con perdite | avviso solo dopo 10 s senza foto, ricarica solo se HA manca da ≥30 s |
| "SEGNALE PERSO" fisso, icona immagine rotta | la **telecamera** non dava più le foto (servizio HTTP instabile), il video RTSP sì | passare la cornice a `mode=stream`; pulsanti di riavvio telecamere in plancia (`homeassistant/camera-reboot-section.yaml`) |
| Video MJPEG pieno di quadrettoni | ffmpeg di HA troppo compresso | `-pred 1 -q:v 3` nelle opzioni ONVIF |

Strumenti utili per la diagnosi:
- simulare HA spento senza riavviarlo: sulla cornice `iptables -I OUTPUT -d IP_HA -p tcp --dport 8123 -j REJECT` (poi `-D`);
- errori di HA: websocket `system_log/list`.

## 10. Ripristino
- Riattivare Frameo: `su -c 'pm unhide net.frameo.frame; pm enable net.frameo.frame'`
- Togliere l'avvio automatico: ripristinare `/system/bin/install-recovery.sh.orig`.
- Token perso: crearne uno nuovo in HA e reimpostare `startURL` con la procedura del passo 4.

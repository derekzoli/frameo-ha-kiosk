# Cornice Frameo → pannello Home Assistant per cancello e citofono

*[English](README.md)*

Cornici digitali Frameo economiche (Rockchip, Android 6, circa 50 €) trasformate in pannelli per
Home Assistant: telecamera del cancello in diretta, pulsanti **apri cancello** / **apri cancellino**,
squillo del citofono con suono e, se serve, una barra con i consumi di casa.

| Cornice con Wi-Fi buono: video in diretta | Cornice su ripetitore: foto veloci + consumi |
|---|---|
| ![Cornice con video](docs/images/frame-b-stream.jpg) | ![Cornice con consumi](docs/images/frame-a-energy.jpg) |

## Perché
Queste cornici costano poco e hanno un buon schermo, l'altoparlante e il Wi-Fi. Però hanno anche
una WebView del 2015, un firmware che impedisce alle app di partire all'accensione e un chip Wi-Fi debole.
La plancia standard di Home Assistant non ci gira. Qui raccontiamo come abbiamo aggirato ciascuno di questi limiti.

## Cosa fa il pannello
- Telecamera a schermo intero, ora e data
- Pulsanti rotondi grandi con doppio tocco di conferma (cancello, cancellino)
- Citofono: campanella che pulsa, din-don in ripetizione, pulsante **ANNULLA** che chiude anche la chiamata
- Zoom con doppio tocco sull'immagine
- Avviso grande **"SEGNALE PERSO… IN ATTESA DI RICONNESSIONE"** con clessidra e ripresa automatica
  dopo un riavvio di HA o un calo del Wi-Fi
- Barra dei consumi (sole, casa, prelievo dalla rete), facoltativa
- Icona Wi-Fi facoltativa (`wifibtn=1`), colorata in base al segnale: con due tocchi riavvia il Wi-Fi della cornice.
  Una seconda icona riavvia la cornice, sempre con due tocchi
- Sul cellulare: notifica con foto quando suonano e storico delle foto da sfogliare, con zoom

## Una pagina, cornici diverse
Ogni cornice apre **la stessa pagina** con parametri diversi nell'indirizzo, così ognuna ha la sua
plancia senza duplicare il codice:

```
# cornice con Wi-Fi buono: video fluido
.../local/cancello.html?cam=camera.cancello_sub&btn=script.apri_cancello&mode=stream#TOKEN

# cornice su ripetitore: 3 foto in parallelo da una telecamera ridotta, più i consumi
.../local/cancello.html?cam=camera.cancello_cornice&btn=script.apri_cancello&mode=snap&every=300&par=3&energia=1&wifibtn=1#TOKEN
```

Il token di Home Assistant va **dopo il `#`**: il browser non lo invia mai al server e non è scritto
nella pagina (i file in `/local` sono leggibili senza login).

## Contenuto
| percorso | cosa |
|---|---|
| `www/cancello.html` | il pannello della cornice (ES5 + XMLHttpRequest, gira su WebView 44) |
| `www/citofono.html` | lo stesso pannello per il cellulare, dentro una plancia HA (senza token) |
| `www/dingdong.wav` | suono del campanello |
| `android/kiosk_start.sh` | avvia Fully Kiosk all'accensione, lo riapre se si chiude, controllo automatico del Wi-Fi |
| `android/wifi_reset.sh` | mini-server locale (127.0.0.1:8099) per le icone Wi-Fi e riavvio |
| `homeassistant/proxy-camera.yaml` | telecamera ridotta per Wi-Fi lento |
| `homeassistant/dashboard-citofono.json` | plancia citofono per il cellulare |
| `homeassistant/doorbell-history.yaml` | notifica con foto, storico di 15 giorni, script della chiamata |
| `homeassistant/camera-reboot-section.yaml` | pulsanti di riavvio delle telecamere |
| `docs/GUIDA.it.md` | **guida completa passo-passo** con tutti i problemi incontrati |

## Da dove partire
Leggete [docs/GUIDA.it.md](docs/GUIDA.it.md): spiega come attivare ADB, verificare l'hardware,
installare Fully Kiosk, far partire il pannello all'accensione e risolvere i problemi di Wi-Fi e telecamera.

I nomi delle entità negli esempi (`script.apri_cancello`, `button.vimar_intercom_apri_porta`, …) sono i nostri:
sostituiteli con i vostri.

## Licenza
MIT. Vedi [LICENSE](LICENSE).

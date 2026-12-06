# Audit Odin2 Portal e baseline LineageOS 24.0

Verifica documentale del 6 dicembre 2026 per la [Issue #6](https://github.com/vincenzociriello91-hub/ODIN-DECK-OS/issues/6).

**Esito.** LineageOS 24.0 è una baseline upstream documentata per AYN Odin2 Portal (`odin2portal`, modello esatto `Odin2Portal`). Il manifest punta anche al tag AOSP `android-17.0.0_r1` per il remote AOSP e Hudson dichiara il target settimanale `odin2portal userdebug lineage-24.0 W`. La guida ufficiale richiede firmware **stock Android 13**. La compatibilità di ODIN-DECK-OS e delle singole funzioni rimane da misurare su hardware. La pagina di download non è risultata consultabile durante l'audit, quindi disponibilità, firma, checksum e revisione di una specifica build ufficiale restano da accertare. [Guida LineageOS](https://lineageos.github.io/lineage_wiki/devices/odin2portal/install/) · [Scheda LineageOS](https://lineageos.github.io/lineage_wiki/devices/odin2portal/) · [Download LineageOS](https://download.lineageos.org/devices/odin2portal/builds)

## Sorgenti e revisioni

Le revisioni sono le teste osservate con `git ls-remote` su `lineage-24.0`, salvo Hudson (`main`). Rappresentano uno snapshot dei riferimenti consultati. Per riprodurre una build specifica occorrono il manifest risolto di quella build e i relativi artefatti vendor.

| Ruolo | Repository e commit |
| --- | --- |
| Manifest di piattaforma | [LineageOS/android · 4843590](https://github.com/LineageOS/android/blob/4843590fdd7a4eff6b0e97f68643cffce352b3dd/default.xml) |
| Target ufficiale | [LineageOS/hudson · c3667dc](https://github.com/LineageOS/hudson/blob/c3667dc7ebde0c10c723dbe96bddd4766348d7c2/lineage-build-targets) |
| Device tree del Portal | [LineageOS/android_device_ayn_odin2portal · 52bc3d2](https://github.com/LineageOS/android_device_ayn_odin2portal/tree/52bc3d2fb89c0cac6c5b6aff1e2c858f1a47f461) |
| Device tree comune AYN | [LineageOS/android_device_ayn_qcs8550-common · 9223cd8](https://github.com/LineageOS/android_device_ayn_qcs8550-common/tree/9223cd806601dba561e34294c4828bc7fc5e59da) |
| Hardware AYN | [LineageOS/android_hardware_ayn · 3f7b4c7](https://github.com/LineageOS/android_hardware_ayn/tree/3f7b4c74220056a0a203978e02447cb9bb975f30) |
| Kernel AYN QCS8550 (5.15.223 nel Makefile) | [LineageOS/android_kernel_ayn_qcs8550 · 5646ff2](https://github.com/LineageOS/android_kernel_ayn_qcs8550/blob/5646ff2f4a184a5c45e6f57d35668323efa608e3/Makefile) |
| Device tree del kernel | [LineageOS/android_kernel_ayn_qcs8550-devicetrees · e6b822d](https://github.com/LineageOS/android_kernel_ayn_qcs8550-devicetrees/tree/e6b822df79b5ac99cc669bdcea28ee03a5301eb2) |
| Moduli kernel QCS8550 | [LineageOS/android_kernel_ayn_qcs8550-modules · 263cce3](https://github.com/LineageOS/android_kernel_ayn_qcs8550-modules/tree/263cce3b46f6acf59762584272c9346b6aa75cd5) |
| Moduli kernel comuni | [LineageOS/android_kernel_ayn_common-modules · 1a6f0aa](https://github.com/LineageOS/android_kernel_ayn_common-modules/tree/1a6f0aa5a52734d0a80e1b10766363396c24f433) |
| Vendor Portal, sorgente secondaria | [TheMuppets/proprietary_vendor_ayn_odin2portal · 4fbb84c](https://github.com/TheMuppets/proprietary_vendor_ayn_odin2portal/tree/4fbb84cf6abb706b4542a9b384f64a95c934a185) |
| Vendor comune, sorgente secondaria | [TheMuppets/proprietary_vendor_ayn_qcs8550-common · 72d467d](https://github.com/TheMuppets/proprietary_vendor_ayn_qcs8550-common/tree/72d467dbe995128c12dca773575d8d48ced7a498) |

Il tree Portal eredita configurazione e dipendenze da QCS8550-common e include makefile vendor specifici. La lista proprietaria attribuisce i blob per default a `Odin2P.20260319.182423` e annota un file di calibrazione display da Ayaneo Pocket Evo con hash. Quella versione è un dato di provenienza, mentre la guida stabilisce il requisito di installazione indipendente del firmware Android 13. I repository vendor secondari confermano la disponibilità dei riferimenti e delle configurazioni generate. Provenienza completa, integrità e diritto di redistribuzione dei binari restano da verificare prima di un import. Nessun blob o codice upstream è stato importato. [Dipendenze comuni](https://github.com/LineageOS/android_device_ayn_qcs8550-common/blob/9223cd806601dba561e34294c4828bc7fc5e59da/lineage.dependencies) · [Inventario proprietario Portal](https://github.com/LineageOS/android_device_ayn_odin2portal/blob/52bc3d2fb89c0cac6c5b6aff1e2c858f1a47f461/proprietary-files.txt) · [Guida build LineageOS](https://lineageos.github.io/lineage_wiki/devices/odin2portal/build/)

## Matrice di compatibilità

| Area | Evidenza verificata | Verifica mancante |
| --- | --- | --- |
| SoC e kernel | AYN dichiara Snapdragon 8 Gen 2. Il tree LineageOS usa la configurazione comune AYN QCS8550, kernel 5.15 e DTBO specifico Portal. | Avvio e corrispondenza tra kernel, DTBO, moduli e firmware per una build precisa. |
| A/B e OTA | Il tree comune dichiara A/B e Virtual A/B con ramdisk vendor. La lista include anche partizioni dinamiche e immagini di avvio. | Slot, geometria e stato snapshot della console. Firma, aggiornamento, merge snapshot e rollback effettivi. |
| Boot, init_boot e vendor_boot | Il tree elenca tutte e tre le immagini e usa header v4 per boot e init_boot. La guida elenca boot, DTBO, vbmeta e vendor_boot come immagini aggiuntive per la recovery. | Confronto tra stock e LineageOS, immagini dalla stessa build e compatibilità della catena di avvio. Il ruolo di init_boot nel build non implica un passaggio aggiuntivo nella guida. |
| Recovery | Il tree dichiara una recovery dedicata e imposta la rotazione per il Portal. La guida indica Lineage Recovery. | Avvio, orientamento, input, compatibilità con aggiornamenti e percorso di recupero su hardware. |
| AVB | BoardConfig abilita AVB e dichiara catene e indici di rollback. Alcuni parametri dipendono dalla configurazione di build. | Stato effettivo, chiavi e policy di rollback, soprattutto prima di qualsiasi ipotesi di riblocco. |
| Magisk | La guida Magisk sceglie l’immagine in base alla disposizione effettiva del ramdisk e al firmware. | Immagine corretta per la build, compatibilità con AVB e aggiornamenti A/B, ripristino dopo perdita di root. |
| Controller | La scheda LineageOS riporta il gamepad integrato e il vendor elenca firmware MCU. | Mappatura completa, tasti posteriori, zone morte, sospensione e ripresa. |
| GPU | Snapdragon 8 Gen 2 e Adreno 740 sono documentati. Il tree comune dichiara funzionalità Vulkan. | Driver effettivo, stabilità Vulkan/OpenGL ES, prestazioni e sospensione. |
| Display | AYN dichiara OLED da 7 pollici a 120 Hz. Il tree Portal ha una configurazione specifica per densità e recupero. | Modalità effettive, tocco, luminosità, calibrazione e uscita video. |
| Audio | Il tree comune include HAL audio Qualcomm e il tree Portal elenca firmware amplificatore/ADSP. | Altoparlanti, jack, microfono, USB e commutazione Bluetooth. |
| Wi-Fi | La scheda AYN dichiara Wi-Fi 7. Il tree comune configura servizio, HAL e firmware Wi-Fi. | Bande e modalità realmente negoziate, stabilità e riconnessione su LineageOS. |
| Termica | Il tree comune include il servizio termico Qualcomm. AYN pubblicizza il raffreddamento attivo. | Sensori, comportamento della ventola, limiti sostenuti e parità con stock. |

Fonti della matrice. [Scheda AYN](https://www.ayntec.com/products/odin2-portal) · [BoardConfig comune](https://github.com/LineageOS/android_device_ayn_qcs8550-common/blob/9223cd806601dba561e34294c4828bc7fc5e59da/BoardConfigCommon.mk) · [Prodotto comune](https://github.com/LineageOS/android_device_ayn_qcs8550-common/blob/9223cd806601dba561e34294c4828bc7fc5e59da/common.mk) · [BoardConfig Portal](https://github.com/LineageOS/android_device_ayn_odin2portal/blob/52bc3d2fb89c0cac6c5b6aff1e2c858f1a47f461/BoardConfig.mk) · [Magisk](https://topjohnwu.github.io/Magisk/install.html)

## Inventario in sola lettura

Lo [script](../scripts/odin2portal-audit.sh) usa una lista chiusa di proprietà, nomi di partizione e feature. Restituisce valori predefiniti e scarta i dettagli diagnostici dei comandi Android e ADB. Non legge seriali o identificativi personali, il contenuto dei dischi o log di sistema. Non richiede root. Termux e la shell ADB possono avere visibilità diversa. `unknown` indica una proprietà non riconosciuta o un risultato indisponibile. `unconfirmed` indica un nome assente o non accessibile alla shell. Una feature dichiarata dal framework richiede comunque un test funzionale.

Per una futura sessione autorizzata, usare una delle due modalità:

- **Termux.** Da una copia locale dello script sulla console, eseguire `sh odin2portal-audit.sh --local`.
- **ADB.** Da un host con Android Platform Tools e una sola console USB già autorizzata, eseguire `sh scripts/odin2portal-audit.sh --adb`. La modalità usa USB e invia lo script alla shell via standard input.

Lo script si arresta se codename e modello non corrispondono ai valori ammessi. Per una variante legittima, verificare prima il modello con la documentazione AYN. Riesaminare il report prima di pubblicarlo, soprattutto se accompagnato da altre informazioni raccolte manualmente.

## Piano di recupero e prove

1. Prima di prove hardware, registrare in privato modello esatto, build stock Android 13, stato di avvio e disponibilità del backup utente. Verificare che il backup sia leggibile e ripristinabile.
2. Ottenere da AYN o dal suo supporto il pacchetto stock corretto e la procedura di recupero per quel modello. Conservare il riferimento, la revisione e le somme di controllo fornite dal produttore. Pacchetto stock di recupero e procedura esatta restano da confermare.
3. Per una prova futura annotare build e checksum di ROM e immagini della stessa release; verificare il percorso di recupero previsto per avvio normale, recovery e bootloader. In caso di firmware sconosciuto, immagini discordanti, perdita d'accesso o errore AVB, fermarsi e coinvolgere il proprietario o il supporto AYN prima di ulteriori operazioni.
4. Registrare nello stesso ordine le prove di controller, display, GPU, audio, Wi-Fi e termica su stock e sulla build candidata. Rimandare OTA, rollback e Magisk finché il recupero stock non è documentato e il proprietario non autorizza una prova separata.

Controlli di questa fase: sintassi POSIX con `sh -n` e prove simulate di Termux/ADB, incluse proprietà indisponibili, dati inattesi, dispositivo errato e trasporto ADB fallito. Nessuna esecuzione sulla console e nessun test di ROM, OTA, recupero o Magisk su hardware.

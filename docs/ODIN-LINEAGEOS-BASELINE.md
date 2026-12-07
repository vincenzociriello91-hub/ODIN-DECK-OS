# Baseline di sviluppo LineageOS per Odin 2 Portal

Baseline scelta per lo sviluppo: `lineage-24.0-20261207-nightly-odin2portal-signed.zip`,
pubblicata il 7 dicembre 2026. Si tratta della build più recente nel catalogo
ufficiale consultato durante la selezione. Il [run di verifica](https://github.com/vincenzociriello91-hub/ODIN-DECK-OS/actions/runs/47765374763)
ha letto anche il manifest della build del 30 novembre.

| Build | SHA-256 dal catalogo ufficiale | Manifest |
| --- | --- | --- |
| 7 dicembre 2026, baseline di sviluppo | `014ec2168d0d31f6f925d85cebce7cd4c5edcc904398b2593ab1b551e8bd382c` | [build-manifest.xml](https://mirrorbits.lineageos.org/full/odin2portal/20261207/build-manifest.xml) |
| 30 novembre 2026, riferimento di confronto | `d49221acabc34b2ec0876696d4fdeda9eb1d92df59305553e240bd901473ee70` | [build-manifest.xml](https://mirrorbits.lineageos.org/full/odin2portal/20261130/build-manifest.xml) |

Le build hanno lo stesso commit kernel `5646ff2f4a184a5c45e6f57d35668323efa608e3`.
Sono cambiati il device tree Portal, il tree comune, l'hardware AYN, il tree
del kernel e i moduli QCS8550. Il commit del solo kernel è insufficiente per
identificare la piattaforma. Per i dettagli del dispositivo vedere
l'[audit](ODIN2PORTAL-AUDIT.md).

Il [CI di firma](https://github.com/vincenzociriello91-hub/ODIN-DECK-OS/actions/runs/47812145634)
ha verificato SHA-256 e firma LineageOS dello ZIP del 7 dicembre. Un
[secondo CI](https://github.com/vincenzociriello91-hub/ODIN-DECK-OS/actions/runs/47815287726)
ha verificato gli hash di boot, dtbo, recovery, vbmeta e vendor_boot.
Installazione, root, OTA e recupero richiedono validazione separata.

## Riproducibilità delle sorgenti

Il [CI del catalogo del 7 dicembre](https://github.com/vincenzociriello91-hub/ODIN-DECK-OS/actions/runs/47812145513)
ha risolto queste sette revisioni dal manifest pubblicato.

| Repository LineageOS | Revisione |
| --- | --- |
| `android_device_ayn_odin2portal` | [`52bc3d2fb89c0cac6c5b6aff1e2c858f1a47f461`](https://github.com/LineageOS/android_device_ayn_odin2portal/commit/52bc3d2fb89c0cac6c5b6aff1e2c858f1a47f461) |
| `android_device_ayn_qcs8550-common` | [`9223cd806601dba561e34294c4828bc7fc5e59da`](https://github.com/LineageOS/android_device_ayn_qcs8550-common/commit/9223cd806601dba561e34294c4828bc7fc5e59da) |
| `android_hardware_ayn` | [`3f7b4c74220056a0a203978e02447cb9bb975f30`](https://github.com/LineageOS/android_hardware_ayn/commit/3f7b4c74220056a0a203978e02447cb9bb975f30) |
| `android_kernel_ayn_qcs8550` | [`5646ff2f4a184a5c45e6f57d35668323efa608e3`](https://github.com/LineageOS/android_kernel_ayn_qcs8550/commit/5646ff2f4a184a5c45e6f57d35668323efa608e3) |
| `android_kernel_ayn_qcs8550-devicetrees` | [`e6b822df79b5ac99cc669bdcea28ee03a5301eb2`](https://github.com/LineageOS/android_kernel_ayn_qcs8550-devicetrees/commit/e6b822df79b5ac99cc669bdcea28ee03a5301eb2) |
| `android_kernel_ayn_qcs8550-modules` | [`263cce3b46f6acf59762584272c9346b6aa75cd5`](https://github.com/LineageOS/android_kernel_ayn_qcs8550-modules/commit/263cce3b46f6acf59762584272c9346b6aa75cd5) |
| `android_kernel_ayn_common-modules` | [`1a6f0aa5a52734d0a80e1b10766363396c24f433`](https://github.com/LineageOS/android_kernel_ayn_common-modules/commit/1a6f0aa5a52734d0a80e1b10766363396c24f433) |

Il device tree richiede i makefile generati sotto `vendor/ayn/odin2portal`.
Il tree comune richiede `vendor/ayn/qcs8550-common`. Entrambi i tree fissati
contengono `extract-files.py` e `proprietary-files.txt`. Riferimenti:
[device.mk](https://github.com/LineageOS/android_device_ayn_odin2portal/blob/52bc3d2fb89c0cac6c5b6aff1e2c858f1a47f461/device.mk),
[common.mk](https://github.com/LineageOS/android_device_ayn_qcs8550-common/blob/9223cd806601dba561e34294c4828bc7fc5e59da/common.mk).

Per dichiarare riproducibile la build servono l'intero manifest risolto,
la provenienza dei file vendor e la verifica dell'estrazione con le liste
alle revisioni sopra. Il controllo si può eseguire prima di sincronizzare
le sorgenti Android o compilare.

### Provenienza dei file proprietari

Le liste fissate dal manifest dichiarano queste origini, con eventuali
eccezioni annotate nelle singole voci.

| Lista upstream | Release dichiarata | Voci |
| --- | --- | --- |
| [Odin 2 Portal](https://github.com/LineageOS/android_device_ayn_odin2portal/blob/52bc3d2fb89c0cac6c5b6aff1e2c858f1a47f461/proprietary-files.txt) | `Odin2P.20260319.182423` | 66 in `vendor` |
| [AYN QCS8550 comune](https://github.com/LineageOS/android_device_ayn_qcs8550-common/blob/9223cd806601dba561e34294c4828bc7fc5e59da/proprietary-files.txt) | `Thor.20260112.215904` | 739 in `vendor`, 33 in `system_ext`, 2 in `system` |
| [Firmware Odin 2 Portal](https://github.com/LineageOS/android_device_ayn_odin2portal/blob/52bc3d2fb89c0cac6c5b6aff1e2c858f1a47f461/proprietary-firmware.txt) | Come da lista Portal | 21 immagini A/B |

L'[estrattore Portal](https://github.com/LineageOS/android_device_ayn_odin2portal/blob/52bc3d2fb89c0cac6c5b6aff1e2c858f1a47f461/extract-files.py)
carica anche il modulo comune, applica una correzione al profilo del
display e usa un'estensione AYN per generare la lista MCU. La release
Thor è una fonte dichiarata di file per il tree comune. Le immagini
firmware da usare come riferimento per la Portal sono quelle della
lista Portal.

L'OTA LineageOS firmata è una candidata per verificare la disponibilità
dei file già integrati. Il supporto di `payload.bin` in
[extract-utils](https://github.com/LineageOS/android_tools_extract-utils/blob/lineage-24.0/extract_utils/extract.py)
conferma il formato d'ingresso. La copertura delle tre liste e la
compatibilità dei file già elaborati con le correzioni dell'estrattore
richiedono una prova sul pacchetto. La prova deve contare le voci
presenti e mancanti per lista, convalidare gli hash dichiarati e
tenere i binari fuori dal repository. La procedura di ripristino
stock AYN rimane una verifica separata.

Per misurare la presenza dei file Portal e comuni in un'OTA già
estratta, usare le liste alle revisioni sopra:

```sh
python3 scripts/odin-vendor-coverage.py /percorso/dump portal-proprietary-files.txt common-proprietary-files.txt
```

La radice del dump deve contenere i percorsi per partizione, ad esempio
`vendor/` e `system_ext/`. Il controllo usa il nome di destinazione
dei file rinominati e verifica gli SHA-1 dichiarati nelle liste, usando
l'hash dopo le correzioni quando presente. Riporta i file mancanti e le
difformità con codice di uscita 1. I file senza hash sono verificati
per presenza. La firma dell'OTA e le immagini firmware richiedono
controlli separati. Lo script usa Python 3.11 o successivo.

## Aggiornamenti upstream

Usare `python3 scripts/odin-lineage-catalog.py` per ispezionare la release
più recente o aggiungere `--date YYYY-MM-DD` per una data precisa. Per
adottare una nuova baseline, confrontare i manifest risolti e le correzioni
upstream, controllare il firmware e i componenti vendor, portare le patch
ODIN-DECK-OS su un branch e verificarle prima di aggiornare questa tabella
tramite PR. Conservare il riferimento precedente per confronto e recupero.

Misurare separatamente build a freddo e incrementali. L'eventuale OTA
incrementale richiede una build sorgente esatta, immagini firmate compatibili
e prove di aggiornamento e recupero. Nessun aggiornamento automatico della
console è previsto da questo controllo.

## Firma della futura release ODIN-DECK-OS

La verifica dell'OTA LineageOS autentica il pacchetto upstream. Per la
release ODIN-DECK-OS occorrono chiavi del progetto e prove distinte per
firma del pacchetto, verifica del payload A/B e catena di avvio AVB.

Il [BoardConfig comune fissato](https://github.com/LineageOS/android_device_ayn_qcs8550-common/blob/9223cd806601dba561e34294c4828bc7fc5e59da/BoardConfigCommon.mk#L192)
usa una chiave AVB di test come fallback per le immagini concatenate e
passa `--flags 3` a vbmeta quando `WITH_AVB` è diverso da `true`.
Impostare una chiave personalizzata e verificare i flag delle immagini
prodotte sono quindi controlli distinti. Il tree assegna indici di
rollback separati per boot, recovery e vbmeta_system, derivati dalla data
della patch di sicurezza. La configurazione effettiva della release e
il comportamento del bootloader vanno verificati sulle immagini e con
prove autorizzate.

Per la prima release, conservare nel rapporto SHA-256, impronte delle
chiavi pubbliche, metadati AVB delle immagini, manifest risolto e
risultati a partire dalla versione effettivamente installata. Conservare
le chiavi private fuori da repository, artifact e log. Verificare che
l'aggiornamento fra due build firmate dal progetto funzioni e provare
separatamente il percorso di recupero. La transizione da LineageOS
ufficiale o dal sistema AYN richiede una procedura verificata per
quella sorgente prima di essere annunciata come aggiornamento.

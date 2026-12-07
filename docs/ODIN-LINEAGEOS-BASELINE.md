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

Il CI ha letto i metadati e i manifest. Non ha scaricato gli ZIP, ricalcolato
i digest dei pacchetti o verificato le firme. La selezione è per sviluppo.
Installazione, root, OTA e recupero richiedono validazione separata sul
pacchetto esatto e sul firmware compatibile.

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

# Preflight Windows per Odin 2 Portal

Il programma [odin-preflight.ps1](../scripts/windows/odin-preflight.ps1)
prepara il flusso «collega la Odin e premi Invio». Funziona in sola lettura
e cerca una sola console USB già avviata in Android. Richiede Android SDK
Platform-Tools ufficiali nel PATH e il debug USB autorizzato sulla console.

Da PowerShell, nella radice del checkout:

```powershell
.\scripts\windows\odin-preflight.ps1
```

Per controllare anche un file locale, fornire il suo SHA-256 atteso, ottenuto
separatamente da una fonte attendibile:

```powershell
.\scripts\windows\odin-preflight.ps1 -Package 'C:\Odin\pacchetto.zip' -ExpectedSha256 '<64 cifre esadecimali>'
```

Usare `-NonInteractive` solo per eseguire il controllo senza prompt. Codici
di uscita: `0` modello riconosciuto e hash corrispondente, `1` errore,
`2` modello riconosciuto senza pacchetto. Lo script non scarica dipendenze,
non legge seriali o identificativi personali, non riavvia Android e non invoca
Fastboot. Il modello e la versione Android sono proprietà dichiarate dal
sistema. Un hash corrispondente non autentica il pacchetto.

## Requisiti prima di abilitare l'installazione

- Selezionare una build specifica per `odin2portal`, con manifest risolto,
  firma attendibile e hash di ogni immagine approvati.
- Verificare su hardware il firmware stock richiesto, il percorso ufficiale
  di installazione e recupero, la compatibilità della build e il backup.
- Definire un piano di installazione vincolato a quel pacchetto. Il programma
  dovrà fermarsi davanti a mismatch o errori e richiedere un consenso esplicito
  prima di qualsiasi scrittura. Il prompt corrente avvia solo la diagnosi.

Riferimenti. [Guida ufficiale LineageOS](https://lineageos.github.io/lineage_wiki/devices/odin2portal/install/) ·
[Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) ·
[Audit Odin2 Portal](ODIN2PORTAL-AUDIT.md)

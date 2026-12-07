# Launcher Android ODIN DECK OS

Prototipo apribile dal menu delle applicazioni. Le sezioni Home, Giochi, Cloud
e Impostazioni mostrano stati iniziali espliciti. Sinistra e destra sul D-pad
spostano il focus e selezionano la sezione, senza saltare dal primo all'ultimo
elemento. Il tocco seleziona direttamente la sezione. Android salva la selezione
quando ricrea l'Activity. L'app non si registra come schermata Home di sistema,
non richiede root o permessi e non comunica con servizi esterni.

Il modulo `app` usa Java e le viste native Android senza dipendenze runtime
esterne. `Sections` contiene la navigazione e il ripristino del modello senza
dipendere da Android. `LauncherActivity` collega quel modello al focus e alle
viste. La struttura Gradle è isolata dal resto di ODIN-DECK-OS.

## Verifica eseguita

Dalla radice del repository, con un runtime che include il modulo
`jdk.compiler`:

```sh
classes=$(mktemp -d)
java -m jdk.compiler/com.sun.tools.javac.Main -source 17 -target 17 -Xlint:-options -d "$classes" \
  launcher/app/src/main/java/dev/odindeck/launcher/Sections.java \
  launcher/tests/SectionsTest.java &&
java -cp "$classes" dev.odindeck.launcher.SectionsTest
result=$?
rm -rf "$classes"
test "$result" -eq 0
```

Risultato in Codex Cloud: `14 navigation and state assertions passed.`.
Verificati anche la struttura del manifest, i riferimenti alle stringhe e
l'assenza di dichiarazioni di permessi. I test JVM coprono il modello.
Focus reale, rendering e compatibilità del controller richiedono un test
Android separato.

## Compilazione Android da verificare

Questa sessione dispone di Java, mentre Android SDK e Gradle non sono
disponibili. Nessun APK è stato prodotto. Il percorso previsto richiede
JDK 17, Gradle 8.9 e Android SDK Platform 35 con i build tools richiesti da
Android Gradle Plugin 8.7.3. Da un ambiente cloud già autorizzato e verificato
a costo aggiuntivo zero:

```sh
gradle -p launcher :app:assembleDebug
```

Output atteso, non osservato: `launcher/app/build/outputs/apk/debug/app-debug.apk`.
La prima prova Android dovrebbe verificare focus iniziale, tutti i passaggi
D-pad, i due bordi, selezione al tocco e ripristino dopo ricreazione. Nessun
workflow aggiunto. Per ritirare il prototipo basta rimuovere `launcher/`.

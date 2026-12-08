# Baseline di memoria per Odin 2 Portal da 8 GB

La prima ottimizzazione è tenere il launcher leggero e documentare il
comportamento della build prima di modificare zram, servizi o kernel.
Lo [script di audit](../scripts/odin2portal-audit.sh) legge solo valori
aggregati di memoria, swap e pressione PSI. Non richiede root, non
raccoglie processi o nomi delle app e non cambia alcuna impostazione.

## Raccolta confrontabile

In una futura sessione hardware autorizzata, usare il comando documentato
nell'[audit](ODIN2PORTAL-AUDIT.md). Annotare in modo separato la build,
l'impostazione grafica, la scena e il tempo trascorso. Con lo stesso gioco
e profilo, raccogliere un campione a riposo, uno dopo un tratto di gioco
ripetibile e uno subito dopo il ritorno al launcher. Ripetere almeno tre
volte prima di paragonare due build o impostazioni.

- `memory.available_kib` stima la memoria disponibile per nuove attività,
  inclusa una parte recuperabile delle cache. Il totale osservato può
  essere inferiore agli 8 GB nominali.
- La differenza fra `memory.swap_total_kib` e `memory.swap_free_kib` indica
  lo swap occupato. Da sola non identifica il mezzo di swap o un problema.
- Se il sistema espone PSI, `some` indica che almeno un'attività era
  bloccata dalla pressione di memoria. `full` indica che tutte le attività
  non inattive erano bloccate contemporaneamente. `avg10` è la media in
  percentuale sui 10 secondi. Un valore non disponibile non equivale a zero.
- Annotare anche scatti, ricaricamenti e temperatura con misure indipendenti.
  Lo script non misura FPS o temperatura e non attribuisce una causa agli
  scatti.

## Valutazione delle modifiche

Partire dai valori stock e dai default LineageOS. Provare una modifica
reversibile per volta, accettandola solo se riduce ricaricamenti o pressione
nei confronti ripetuti senza peggiorare frametime, temperature o stabilità.
Preferire ridurre il lavoro in background del launcher e dei nostri servizi.
Valutare la zram solo dopo aver verificato che il carico sia limitato dalla
memoria. Lasciare lo swap su memoria interna disattivato nelle modifiche
proposte finché non ci sono misure che giustifichino un cambiamento.

Nessun benchmark sulla console è stato eseguito. Le misure iniziali sono
un prerequisito per scegliere eventuali profili o cambiamenti al sistema.

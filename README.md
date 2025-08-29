
---

# Progetto di Sistemi Complessi: Modelli e Simulazione

**Apprendimento della guida autonoma in Godot: confronto tra Curriculum Learning e Imitation Learning**

## Abstract

L’obiettivo del progetto è sviluppare un *vehicle game* in **Godot**, ambiente open source, per simulare scenari di guida autonoma.
I veicoli agiscono come agenti autonomi in grado di apprendere comportamenti di guida tramite l’interazione con l’ambiente.

L’addestramento avviene secondo due approcci principali:

* **Curriculum Learning (CL):** aumenta gradualmente la difficoltà degli scenari, migliorando la capacità di generalizzazione dell’agente.
* **Imitation Learning (IL):** sfrutta dimostrazioni esperte tramite algoritmi di *Behavioural Cloning*.

Gli agenti percepiscono informazioni come velocità, distanza da ostacoli e traguardo, e utilizzano tali osservazioni per migliorare il comportamento con episodi ripetuti. L’obiettivo finale è completare autonomamente un giro del circuito.

Il progetto sviluppa un sistema complesso, che richiede conoscenze ampie e specialistiche, ma in cui le relazioni causa-effetto rimangono chiare e determinabili.

---

## Implementazione

Per l’implementazione del **reinforcement learning** è stata impiegata l’estensione **GodotRL**, interfacciata con la libreria **Stable Baselines3** per l’esecuzione degli algoritmi.

---

## Training Agenti

### Curriculum Learning

Per il Curriculum Learning è stata creata la scena `curriculum_training.tscn`, responsabile della gestione del training direttamente in Godot.
In questa struttura si inseriscono:

* le scene da mostrare agli agenti
* il numero di agenti per parallelizzare l’apprendimento

**Esecuzione training:**

```bash
cd ./Training
./training.sh
```

---

### Imitation Learning

Per l’Imitation Learning è stato scelto l’algoritmo di **Behavioural Cloning**, che apprende la policy dell’agente in modo supervisionato a partire dalle esperienze di un esperto.

Le dimostrazioni devono essere registrate in Godot e salvate in file `.json`.

**Esecuzione training:**
> la path alle demo sono da inserire all'interno del file 'im_training.sh'
```bash
cd ./Training
./im_training.sh
```

---

## Contatti

Autori:
- Alessandro Verdi, 886134
- Chiara Santoro, 933546
- Gabriele Maggi, 886197

> Contatti:
> {a.verdi2, c.santoro21, g.maggi24}@campus.unimib.it
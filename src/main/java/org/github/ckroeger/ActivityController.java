package org.github.ckroeger;

/**
 * Startet und stoppt die Aktivitaetssimulation in einem eigenen Hintergrund-Thread.
 * Wird vom Tray-Modus verwendet, um Bewegung und Modus zur Laufzeit umzuschalten.
 */
class ActivityController {

    /** Wird aufgerufen, wenn sich Laufzustand oder Modus geaendert haben (aus beliebigem Thread). */
    interface Listener {
        void stateChanged(boolean running, int mode);
    }

    private static final long STOP_TIMEOUT_MS = 2000;

    private final Listener listener;
    private Thread worker;
    private int mode;

    ActivityController(int mode, Listener listener) {
        this.mode = mode;
        this.listener = listener;
    }

    synchronized boolean isRunning() {
        return worker != null && worker.isAlive();
    }

    synchronized int getMode() {
        return mode;
    }

    synchronized void start() {
        if (isRunning()) {
            return;
        }
        final int currentMode = mode;
        Thread t = new Thread(() -> runWorker(currentMode), "simple-activiti-worker");
        t.setDaemon(true);
        worker = t;
        t.start();
        Main.logInfo("Bewegung gestartet (Modus " + currentMode + ").");
        fireStateChanged();
    }

    synchronized void stop() {
        Thread t = worker;
        if (t == null) {
            return;
        }
        worker = null;
        t.interrupt();
        try {
            t.join(STOP_TIMEOUT_MS);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
        Main.logInfo("Bewegung gestoppt.");
        fireStateChanged();
    }

    /** Wechselt den Modus; laeuft die Bewegung gerade, wird sie im neuen Modus neu gestartet. */
    synchronized void setMode(int newMode) {
        if (newMode == mode) {
            return;
        }
        boolean wasRunning = isRunning();
        if (wasRunning) {
            stop();
        }
        mode = newMode;
        Main.logInfo("Modus gewechselt auf " + newMode + ".");
        if (wasRunning) {
            start();
        } else {
            fireStateChanged();
        }
    }

    private void runWorker(int workerMode) {
        try {
            Main.runMovement(workerMode);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            return; // regulaer gestoppt
        } catch (RuntimeException e) {
            Main.logSevere("Bewegung unerwartet beendet: " + e);
        }
        // Worker endete ohne stop() (z. B. Robot nicht verfuegbar): Zustand aktualisieren
        synchronized (this) {
            if (worker == Thread.currentThread()) {
                worker = null;
            }
        }
        fireStateChanged();
    }

    private void fireStateChanged() {
        if (listener != null) {
            boolean running;
            int currentMode;
            synchronized (this) {
                running = worker != null;
                currentMode = mode;
            }
            listener.stateChanged(running, currentMode);
        }
    }
}

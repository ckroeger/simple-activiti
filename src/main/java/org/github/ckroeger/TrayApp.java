package org.github.ckroeger;

import java.awt.*;
import java.awt.event.ItemEvent;
import java.awt.geom.Path2D;
import java.awt.image.BufferedImage;

/**
 * Tray-Modus: Symbol im Infobereich, ueber dessen Menue die Bewegung an-/ausgeschaltet
 * und der Modus gewechselt werden kann. Doppelklick auf das Symbol schaltet die Bewegung um.
 */
final class TrayApp {

    private static final Color COLOR_ACTIVE = new Color(0x2E, 0x9E, 0x4F);
    private static final Color COLOR_PAUSED = new Color(0x8A, 0x8A, 0x8A);

    private final ActivityController controller;
    private final TrayIcon trayIcon;
    private final CheckboxMenuItem activeItem = new CheckboxMenuItem("Bewegung aktiv");
    private final CheckboxMenuItem mode1Item = new CheckboxMenuItem("Modus 1: Einfach");
    private final CheckboxMenuItem mode2Item = new CheckboxMenuItem("Modus 2: Natuerlich");
    private final Image activeImage;
    private final Image pausedImage;

    private TrayApp(int mode) {
        Dimension size = SystemTray.getSystemTray().getTrayIconSize();
        activeImage = createIcon(size, COLOR_ACTIVE);
        pausedImage = createIcon(size, COLOR_PAUSED);

        controller = new ActivityController(mode, (running, m) -> EventQueue.invokeLater(() -> updateUi(running, m)));

        PopupMenu menu = new PopupMenu();
        menu.add(activeItem);
        menu.addSeparator();
        menu.add(mode1Item);
        menu.add(mode2Item);
        menu.addSeparator();
        MenuItem exitItem = new MenuItem("Beenden");
        menu.add(exitItem);

        activeItem.addItemListener(e -> {
            if (e.getStateChange() == ItemEvent.SELECTED) {
                controller.start();
            } else {
                controller.stop();
            }
        });
        // CheckboxMenuItems verhalten sich wie Radio-Buttons: Abwaehlen des aktiven Modus wird rueckgaengig gemacht
        mode1Item.addItemListener(e -> selectMode(1));
        mode2Item.addItemListener(e -> selectMode(2));
        exitItem.addActionListener(e -> exit());

        if (Main.isWayland()) {
            // Unter Wayland wird nur systemd-inhibit genutzt, der Modus spielt keine Rolle
            mode1Item.setEnabled(false);
            mode2Item.setEnabled(false);
        }

        trayIcon = new TrayIcon(pausedImage, "Simple Activiti", menu);
        trayIcon.setImageAutoSize(true);
        // Doppelklick (bzw. Linksklick, je nach Plattform) schaltet die Bewegung um
        trayIcon.addActionListener(e -> {
            if (controller.isRunning()) {
                controller.stop();
            } else {
                controller.start();
            }
        });
    }

    /**
     * Startet den Tray-Modus mit aktiver Bewegung im angegebenen Modus.
     *
     * @return false, wenn kein System-Tray verfuegbar ist
     */
    static boolean start(int mode) {
        if (GraphicsEnvironment.isHeadless() || !SystemTray.isSupported()) {
            return false;
        }
        try {
            final TrayApp[] app = new TrayApp[1];
            final AWTException[] error = new AWTException[1];
            EventQueue.invokeAndWait(() -> {
                try {
                    app[0] = new TrayApp(mode);
                    SystemTray.getSystemTray().add(app[0].trayIcon);
                } catch (AWTException e) {
                    error[0] = e;
                }
            });
            if (error[0] != null) {
                Main.logSevere("Tray-Symbol konnte nicht hinzugefuegt werden: " + error[0]);
                return false;
            }
            app[0].controller.start();
            return true;
        } catch (Exception e) {
            Main.logSevere("Tray-Modus konnte nicht gestartet werden: " + e);
            return false;
        }
    }

    private void selectMode(int mode) {
        controller.setMode(mode);
        // Haekchen immer neu setzen, auch wenn der bereits aktive Modus abgewaehlt wurde
        updateUi(controller.isRunning(), controller.getMode());
    }

    private void updateUi(boolean running, int mode) {
        activeItem.setState(running);
        mode1Item.setState(mode == 1);
        mode2Item.setState(mode == 2);
        trayIcon.setImage(running ? activeImage : pausedImage);
        String modeText = Main.isWayland() ? "Wayland-Fallback" : (mode == 1 ? "Modus 1: Einfach" : "Modus 2: Natuerlich");
        trayIcon.setToolTip("Simple Activiti - " + (running ? "aktiv" : "pausiert") + " (" + modeText + ")");
    }

    private void exit() {
        controller.stop();
        SystemTray.getSystemTray().remove(trayIcon);
        Main.logInfo("--- Simple Activiti beendet ---");
        System.exit(0);
    }

    /** Zeichnet einen weissen Mauszeiger auf farbigem Kreis (gruen = aktiv, grau = pausiert). */
    private static Image createIcon(Dimension size, Color background) {
        int w = Math.max(16, size.width);
        int h = Math.max(16, size.height);
        BufferedImage img = new BufferedImage(w, h, BufferedImage.TYPE_INT_ARGB);
        Graphics2D g = img.createGraphics();
        g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g.setColor(background);
        g.fillOval(0, 0, w - 1, h - 1);

        // Pfeil im Einheitsquadrat, auf Icongroesse skaliert
        double s = Math.min(w, h);
        double[][] pts = {
                {0.32, 0.18}, {0.32, 0.78}, {0.46, 0.64}, {0.56, 0.86},
                {0.65, 0.82}, {0.55, 0.60}, {0.74, 0.60}
        };
        Path2D.Double arrow = new Path2D.Double();
        arrow.moveTo(pts[0][0] * s, pts[0][1] * s);
        for (int i = 1; i < pts.length; i++) {
            arrow.lineTo(pts[i][0] * s, pts[i][1] * s);
        }
        arrow.closePath();
        g.setColor(Color.WHITE);
        g.fill(arrow);
        g.dispose();
        return img;
    }
}

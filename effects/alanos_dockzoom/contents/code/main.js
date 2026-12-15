/*
    Alan-OS "Open from Dock": app windows grow out of the bottom centre of their screen (where the
    dock is) and close back into it, narrow like the Magic Lamp minimize. Dialogs and other
    windows get a quick zoom in and a short shrink + fade out.
    Based on KWin's Scale effect.
    SPDX-FileCopyrightText: 2018, 2021 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-License-Identifier: GPL-2.0-or-later
*/
"use strict";

const blacklist = {
    "ksmserver ksmserver": [],
    "ksmserver-logout-greeter ksmserver-logout-greeter": [],
    "ksplashqml ksplashqml": [],
    "spectacle org.kde.spectacle": ["region-editor"],
};

class DockZoomEffect {
    constructor() {
        effect.animationEnded.connect(this.cleanupForcedRoles.bind(this));
        effects.windowAdded.connect(this.slotWindowAdded.bind(this));
        effects.windowClosed.connect(this.slotWindowClosed.bind(this));
        effects.windowDataChanged.connect(this.slotWindowDataChanged.bind(this));
        // App windows open out of the dock and close back into it, narrowing first like the
        // Magic Lamp minimize; timings close to Magic Lamp's.
        this.openDuration = animationTime(300);
        this.closeDuration = animationTime(260);
        this.dialogDuration = animationTime(160);
        this.dialogCloseDuration = animationTime(140);
    }

    static isAnimated(window) {
        if (window.windowClass == "plasmashell plasmashell" || window.windowClass == "plasmashell org.kde.plasmashell") {
            return window.hasDecoration;
        }
        const tags = blacklist[window.windowClass];
        if (tags && (tags.length === 0 || tags.includes(window.tag))) return false;
        if (window.hasDecoration) return true;
        if (window.popupWindow || window.lockScreen || window.outline || !window.managed) return false;
        return window.normalWindow || window.dialog;
    }

    // App windows (not dialogs or child windows) come from the dock.
    static fromDock(window) {
        return window.normalWindow && !window.transient && !window.modal;
    }

    // Offset from the window's centre to the dock (bottom centre of its screen).
    static toDock(window) {
        const s = window.screen.geometry, g = window.geometry;
        return { value1: (s.x + s.width / 2) - (g.x + g.width / 2),
                 value2: (s.y + s.height - 40) - (g.y + g.height / 2) };
    }

    setupForcedRoles(window) {
        window.setData(Effect.WindowForceBackgroundContrastRole, true);
        window.setData(Effect.WindowForceBlurRole, true);
    }

    cleanupForcedRoles(window) {
        window.setData(Effect.WindowForceBackgroundContrastRole, null);
        window.setData(Effect.WindowForceBlurRole, null);
    }

    slotWindowAdded(window) {
        if (effects.hasActiveFullScreenEffect || !DockZoomEffect.isAnimated(window) || !window.visible) return;
        if (effect.isGrabbed(window, Effect.WindowAddedGrabRole)) return;
        this.setupForcedRoles(window);
        if (DockZoomEffect.fromDock(window) && window.screen) {
            const d = DockZoomEffect.toDock(window);
            window.dockZoomIn = animate({
                window: window,
                curve: QEasingCurve.OutCubic,
                duration: this.openDuration,
                animations: [
                    { type: Effect.Scale, from: DockZoomEffect.LAMP, to: { value1: 1, value2: 1 } },
                    { type: Effect.Translation, from: d, to: { value1: 0, value2: 0 } },
                    { type: Effect.Opacity, from: 0.25, to: 1 },
                ],
            });
        } else {
            window.dockZoomIn = animate({
                window: window,
                curve: QEasingCurve.OutCubic,
                duration: this.dialogDuration,
                animations: [{ type: Effect.Scale, from: 0.9 }, { type: Effect.Opacity, from: 0 }],
            });
        }
    }

    slotWindowClosed(window) {
        if (effects.hasActiveFullScreenEffect || !DockZoomEffect.isAnimated(window)) return;
        if (!window.visible || window.skipsCloseAnimation) return;
        if (effect.isGrabbed(window, Effect.WindowClosedGrabRole)) return;
        if (window.dockZoomIn) {
            cancel(window.dockZoomIn);
            delete window.dockZoomIn;
        }
        this.setupForcedRoles(window);
        if (DockZoomEffect.fromDock(window) && window.screen) {
            window.dockZoomOut = animate({
                window: window,
                curve: QEasingCurve.InCubic,
                duration: this.closeDuration,
                animations: [
                    { type: Effect.Scale, from: { value1: 1, value2: 1 }, to: DockZoomEffect.LAMP },
                    { type: Effect.Translation, from: { value1: 0, value2: 0 }, to: DockZoomEffect.toDock(window) },
                    { type: Effect.Opacity, from: 1, to: 0.2 },
                ],
            });
        } else {
            window.dockZoomOut = animate({
                window: window,
                curve: QEasingCurve.InCubic,
                duration: this.dialogCloseDuration,
                animations: [{ type: Effect.Scale, to: 0.92 }, { type: Effect.Opacity, to: 0 }],
            });
        }
    }

    slotWindowDataChanged(window, role) {
        if (role == Effect.WindowAddedGrabRole && window.dockZoomIn && effect.isGrabbed(window, role)) {
            cancel(window.dockZoomIn);
            delete window.dockZoomIn;
            this.cleanupForcedRoles(window);
        } else if (role == Effect.WindowClosedGrabRole && window.dockZoomOut && effect.isGrabbed(window, role)) {
            cancel(window.dockZoomOut);
            delete window.dockZoomOut;
            this.cleanupForcedRoles(window);
        }
    }
}

// Narrow and short, like a window squeezed into the dock by Magic Lamp.
DockZoomEffect.LAMP = { value1: 0.06, value2: 0.2 };

new DockZoomEffect();

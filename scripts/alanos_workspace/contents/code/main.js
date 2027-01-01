function appPatterns(key, fallback) {
    return String(readConfig(key, fallback)).toLowerCase().split(",")
        .map(entry => entry.trim()).filter(Boolean);
}

// Categories are ordered left to right when they share a display.
const categories = {
    browser: appPatterns("BrowserApps", "firefox,librewolf,zen,brave,brave-origin,chromium,google-chrome,vivaldi,opera,microsoft-edge"),
    editor: appPatterns("EditorApps", "code,code-oss,codium,cursor,zed,kate,kdevelop,jetbrains-*"),
    preferredTerminal: appPatterns("PreferredTerminalApps", "herdr,herdr-app"),
    terminal: appPatterns("TerminalApps", "ghostty,konsole,kitty,alacritty,wezterm,foot,herdr-app"),
    chat: appPatterns("ChatAndDocsApps", "beeper,discord,vesktop,slack,signal,telegram,thunderbird,obsidian,libreoffice*,onlyoffice*")
};

// KWin combines vertical (1) and horizontal (2) maximization in this flag.
const fullyMaximized = 3;

function matchesApp(id, pattern) {
    if (pattern.endsWith("*")) {
        const prefix = pattern.slice(0, -1);
        return id.startsWith(prefix) || id.includes("." + prefix);
    }
    return id === pattern || id.endsWith("." + pattern);
}

function toggleCenteredTerminal(window, center) {
    if (!window.minimized && workspace.activeWindow === window && window.minimizable) {
        const area = workspace.clientArea(KWin.MaximizeArea, center, workspace.currentDesktopForScreen(center));
        const maximized = window.maximizeMode === undefined
            ? window.x === area.x && window.y === area.y && window.width === area.width && window.height === area.height
            : window.maximizeMode === fullyMaximized;
        if (maximized) {
            window.minimized = true;
            return;
        }
    }

    window.minimized = false;
    if (window.tile)
        window.tile = null;
    window.setMaximize(true, true);
    workspace.activeWindow = window;
}

function arrangeWorkspace() {
    const outputs = Array.from(workspace.screens).sort((a, b) =>
        a.geometry.x - b.geometry.x || a.geometry.y - b.geometry.y);
    if (!outputs.length)
        return;

    const configuredCenter = String(readConfig("CenterOutput", ""));
    const center = outputs.find(output => output.name === configuredCenter) ||
        outputs[Math.floor((outputs.length - 1) / 2)];
    const centerIndex = outputs.indexOf(center);
    const roles = Object.keys(categories);
    const groups = {};
    for (const role of roles)
        groups[role] = [];
    const centeredTerminals = [];
    const activity = workspace.currentActivity;

    for (const window of workspace.windowList()) {
        if (!window.normalWindow || !window.moveable || !window.resizeable || window.fullScreen ||
            (!window.onAllDesktops &&
                !Array.from(window.desktops).includes(workspace.currentDesktopForScreen(window.output))) ||
            (window.activities.length && !window.activities.includes(activity))) {
            continue;
        }

        const ids = [window.desktopFileName, window.resourceClass].map(id =>
            String(id).toLowerCase().split("/").pop().replace(/\.desktop$/, ""));
        const role = roles.find(role =>
            categories[role].some(pattern => ids.some(id => matchesApp(id, pattern))));
        if (role === "preferredTerminal" && window.output === center && window.maximizable)
            centeredTerminals.push(window);
        if (role && !window.minimized)
            groups[role].push(window);
    }

    if (centeredTerminals.length) {
        const terminal = centeredTerminals.find(window => window === workspace.activeWindow) ||
            Array.from(workspace.stackingOrder).reverse().find(window => centeredTerminals.includes(window)) ||
            centeredTerminals[0];
        toggleCenteredTerminal(terminal, center);
        return;
    }

    const placements = [
        { role: "browser", output: outputs[centerIndex - 1] || center, windows: groups.browser },
        { role: "editor", output: center, windows: groups.editor },
        { role: "terminal", output: center, windows: groups.preferredTerminal.length ?
            groups.preferredTerminal : groups.terminal },
        { role: "chat", output: outputs[centerIndex + 1] || center, windows: groups.chat }
    ];

    const gap = 12;
    for (const output of outputs) {
        const slots = placements.filter(slot => slot.output === output && slot.windows.length);
        if (!slots.length)
            continue;

        const area = workspace.clientArea(KWin.MaximizeArea, output, workspace.currentDesktopForScreen(output));
        const columns = Math.min(slots.length, 2);
        const rows = Math.ceil(slots.length / columns);
        const usableWidth = area.width - gap * (columns + 1);
        const editorAndTerminal = slots.length === 2 && slots[0].role === "editor" && slots[1].role === "terminal";
        const firstColumnWidth = Math.floor(usableWidth * (editorAndTerminal ? 0.6 : 1 / columns));
        const cellHeight = (area.height - gap * (rows + 1)) / rows;
        for (const [index, slot] of slots.entries()) {
            const column = index % columns;
            const row = Math.floor(index / columns);
            for (const window of slot.windows) {
                if (window.tile)
                    window.tile = null;
                window.setMaximize(false, false);
                if (window.output !== output)
                    workspace.sendClientToScreen(window, output);
                window.frameGeometry = {
                    x: area.x + gap + column * (firstColumnWidth + gap),
                    y: area.y + gap + Math.round(row * (cellHeight + gap)),
                    width: column === 0 ? firstColumnWidth : Math.floor(usableWidth) - firstColumnWidth,
                    height: Math.floor(cellHeight)
                };
            }
        }
    }

    if (groups.preferredTerminal.length && !groups.preferredTerminal.includes(workspace.activeWindow))
        workspace.activeWindow = groups.preferredTerminal[0];
}

// Focus mode: the terminal maximized on the centre screen; unlike Arrange Workspace, never minimizes it.
function bringTerminalForward() {
    const outputs = Array.from(workspace.screens).sort((a, b) =>
        a.geometry.x - b.geometry.x || a.geometry.y - b.geometry.y);
    const configuredCenter = String(readConfig("CenterOutput", ""));
    const center = outputs.find(output => output.name === configuredCenter) ||
        outputs[Math.floor((outputs.length - 1) / 2)];
    const windows = Array.from(workspace.stackingOrder).reverse().filter(window => window.normalWindow);
    for (const role of ["preferredTerminal", "terminal"]) {
        const window = windows.find(window => [window.desktopFileName, window.resourceClass].some(id =>
            categories[role].some(pattern => matchesApp(
                String(id).toLowerCase().split("/").pop().replace(/\.desktop$/, ""), pattern))));
        if (!window)
            continue;
        window.minimized = false;
        if (window.output !== center)
            workspace.sendClientToScreen(window, center);
        if (window.tile)
            window.tile = null;
        window.setMaximize(true, true);
        workspace.activeWindow = window;
        return;
    }
}

registerShortcut("Alan-OS Bring Terminal Forward", "Alan-OS: Bring Terminal Forward", "", bringTerminalForward);
registerShortcut("Alan-OS Arrange Workspace", "Alan-OS: Arrange Workspace", "Meta+Alt+Return", arrangeWorkspace);
registerShortcut("Alan-OS Arrange Workspace Keypad", "Alan-OS: Arrange Workspace (keypad)",
    "Meta+Alt+Num+Enter", arrangeWorkspace);

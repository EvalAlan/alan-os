# Alan-OS: the lock screen. Copies Plasma's own lockscreen QML and restyles it: a large thin
# clock with the date at the top, a rounded slate glass password field with a teal focus ring,
# and media controls on glass. Every edit is anchored on the installed QML; if Plasma changes
# and an anchor is missing, nothing is written and the stock lock screen stays in use.
# Usage: lockscreen.py SRC_DIR OUT_DIR      (colours and sizes from palette.env via the environment)
import os
import shutil
import sys
import tempfile
from pathlib import Path


class AnchorError(Exception):
    def __init__(self, name):
        super().__init__(f"lock screen: anchor not found: {name}")
        self.name = name


CLOCK_ANCHOR = """        Clock {
            id: clock
            property Item shadow: clockShadow
            visible: y > 0 && config.alwaysShowClock
            anchors.horizontalCenter: parent.horizontalCenter
            y: (mainBlock.userList.y + mainStack.y)/2 - height/2
            Layout.alignment: Qt.AlignBaseline
        }
"""

CLOCK = """        Column {
            id: clock
            property Item shadow: clockShadow
            property date now: new Date()
            visible: config.alwaysShowClock
            anchors.horizontalCenter: parent.horizontalCenter
            y: Kirigami.Units.gridUnit * 3
            spacing: 0
            Timer {
                interval: 1000; running: true; repeat: true
                onTriggered: clock.now = new Date()
            }
            PlasmaComponents3.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(clock.now, "dddd, d MMMM")
                color: "white"
                font.pixelSize: {size_date}
                font.weight: Font.Medium
            }
            PlasmaComponents3.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clock.now, Qt.locale().timeFormat(Locale.ShortFormat))
                color: "white"
                font.pixelSize: {size}
                font.weight: Font.Light
            }
        }
"""

FIELD_ANCHOR = """            id: passwordBox
            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
"""

FIELD = """            id: passwordBox
            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
            color: "{text}"
            placeholderTextColor: Qt.alpha("{text}", 0.55)
            leftPadding: Kirigami.Units.largeSpacing
            topPadding: Kirigami.Units.smallSpacing * 2
            bottomPadding: Kirigami.Units.smallSpacing * 2
            background: Rectangle {
                radius: {radius}
                color: Qt.alpha("{card}", {opacity})
                border.width: passwordBox.activeFocus ? 2 : 1
                border.color: passwordBox.activeFocus ? "{accent}" : Qt.alpha("#ffffff", 0.18)
            }
"""

BUTTON_ANCHOR = """            id: loginButton
"""

BUTTON = """            id: loginButton
            background: Rectangle {
                radius: {radius}
                color: Qt.alpha("{card}", {opacity})
                border.width: loginButton.activeFocus ? 2 : 1
                border.color: loginButton.activeFocus ? "{accent}" : Qt.alpha("#ffffff", 0.18)
            }
"""

MEDIA_ANCHOR = """Item {
    visible: instantiator.count > 0
"""

MEDIA = """Item {
    visible: instantiator.count > 0

    Rectangle {
        anchors.fill: parent
        anchors.margins: -Kirigami.Units.smallSpacing
        radius: {radius}
        color: Qt.alpha("#0f172a", 0.35)
    }
"""

EDITS = {
    "LockScreenUi.qml": [("clock", CLOCK_ANCHOR, CLOCK)],
    "MainBlock.qml": [("password field", FIELD_ANCHOR, FIELD), ("unlock button", BUTTON_ANCHOR, BUTTON)],
    "MediaControls.qml": [("media controls", MEDIA_ANCHOR, MEDIA)],
}


def fill(template, palette):
    size = int(palette.get("LOCK_CLOCK_SIZE", "96"))
    values = {
        "size": str(size),
        "size_date": str(round(size * 0.22)),
        "radius": palette.get("LOCK_CARD_RADIUS", "18"),
        "opacity": palette.get("LOCK_CARD_OPACITY", "0.55"),
        "card": palette.get("BAR_COLOR", "#283444"),
        "accent": palette.get("ACCENT_COLOR", "#1fc9b3"),
        "text": palette.get("LOCK_TEXT_COLOR", "#f8fafc"),
    }
    for key, value in values.items():
        template = template.replace("{" + key + "}", value)
    return template


def patch(src: Path, out: Path, palette: dict) -> None:
    src, out = Path(src), Path(out)
    texts = {}
    for name, edits in EDITS.items():
        text = (src / name).read_text()
        for label, anchor, replacement in edits:
            if text.count(anchor) != 1:
                raise AnchorError(label)
            text = text.replace(anchor, fill(replacement, palette))
        texts[name] = text
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = Path(tempfile.mkdtemp(prefix=".lockscreen-", dir=out.parent))
    try:
        stage = tmp / "lockscreen"
        shutil.copytree(src, stage)
        for name, text in texts.items():
            (stage / name).write_text(text)
        if out.exists():
            shutil.rmtree(out)
        stage.rename(out)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def main(argv):
    if len(argv) != 3:
        print("usage: lockscreen.py SRC_DIR OUT_DIR", file=sys.stderr)
        return 2
    try:
        patch(Path(argv[1]), Path(argv[2]), dict(os.environ))
    except AnchorError as e:
        print(e, file=sys.stderr)
        return 3
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

// Alan-OS Edit Dock. The argument after "--" is a JSON file: { pinned, apps, separator }, each app { id, name, icon }.
// Save prints "ALANOS-DOCK [ids]" for alanos-dock-edit, which does the rest.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: win
    title: "Edit Dock"
    width: Kirigami.Units.gridUnit * 24
    height: Kirigami.Units.gridUnit * 34
    visible: true
    property var apps: []
    property var separator: ({})
    readonly property string file: Qt.application.arguments[Qt.application.arguments.indexOf("--") + 1] || ""

    function load(d) { apps = d.apps; separator = d.separator; dockModel.clear(); d.pinned.forEach(a => dockModel.append(a)); }
    function ids() { const o = []; for (let i = 0; i < dockModel.count; i++) o.push(dockModel.get(i).id); return o; }
    function matches(text) {
        const have = ids(), t = text.trim().toLowerCase();
        return t ? apps.filter(a => !have.includes(a.id) && a.name.toLowerCase().includes(t)).slice(0, 6) : [];
    }
    function add(a) { dockModel.append(a); list.positionViewAtEnd(); search.clear(); }
    function save() { console.log("ALANOS-DOCK " + JSON.stringify(ids())); Qt.quit(); }

    Component.onCompleted: {
        if (!file) return;
        const x = new XMLHttpRequest();
        x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE) load(JSON.parse(x.responseText)); };
        x.open("GET", "file://" + file);
        x.send();
    }
    ListModel { id: dockModel }

    pageStack.initialPage: Kirigami.Page {
        title: "Edit Dock"
        ColumnLayout {
            anchors.fill: parent
            QQC2.Label { text: "Drag the handles to reorder."; opacity: 0.7 }
            QQC2.ScrollView {
                Layout.fillWidth: true; Layout.fillHeight: true
                ListView {
                    id: list
                    objectName: "list"
                    clip: true
                    model: dockModel
                    moveDisplaced: Transition { NumberAnimation { properties: "y"; duration: 150 } }
                    delegate: Item {   // the handle moves its item, so that has to sit inside the delegate
                        id: cell
                        required property int index
                        required property string name
                        required property string icon
                        width: ListView.view.width; height: row.height
                        QQC2.ItemDelegate {
                            id: row
                            width: cell.width
                            hoverEnabled: true
                            contentItem: RowLayout {
                                Kirigami.ListItemDragHandle {
                                    listItem: row; listView: list
                                    onMoveRequested: (from, to) => dockModel.move(from, to, 1)
                                }
                                Kirigami.Icon { source: cell.icon; implicitWidth: 32; implicitHeight: 32 }
                                QQC2.Label { text: cell.name; elide: Text.ElideRight; Layout.fillWidth: true }
                                QQC2.ToolButton {
                                    icon.name: "list-remove"
                                    Accessible.name: "Remove " + cell.name
                                    onClicked: dockModel.remove(cell.index)
                                }
                            }
                        }
                    }
                }
            }
            Repeater {
                model: win.matches(search.text)
                delegate: QQC2.ItemDelegate {
                    required property var modelData
                    Layout.fillWidth: true
                    icon.name: modelData.icon
                    text: "Add " + modelData.name
                    onClicked: win.add(modelData)
                }
            }
            RowLayout {
                Kirigami.SearchField {
                    id: search
                    Layout.fillWidth: true
                    placeholderText: "Add an app…"
                    onAccepted: { const m = win.matches(text); if (m.length) win.add(m[0]); }
                }
                QQC2.Button { text: "Add Separator"; onClicked: win.add(win.separator) }
            }
            RowLayout {
                Layout.topMargin: Kirigami.Units.smallSpacing
                Item { Layout.fillWidth: true }
                QQC2.Button { text: "Cancel"; onClicked: Qt.quit() }
                QQC2.Button { text: "Save"; highlighted: true; onClicked: win.save() }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

ScrollView {
    id: scroll
    contentWidth: availableWidth
    Component.onCompleted: {
        const x = new XMLHttpRequest();
        x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE) body.text = x.responseText; };
        x.open("GET", win.url(win.args[4] || win.path));
        x.send();
    }
    Text {
        id: body
        width: scroll.availableWidth
        textFormat: win.name.toLowerCase().endsWith(".md") ? Text.MarkdownText : Text.PlainText
        color: Kirigami.Theme.textColor
        linkColor: Kirigami.Theme.linkColor
        font.family: textFormat === Text.PlainText ? "monospace" : Kirigami.Theme.defaultFont.family
        wrapMode: Text.Wrap
    }
}

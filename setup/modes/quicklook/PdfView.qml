import QtQuick
import QtQuick.Pdf

PdfMultiPageView {
    id: pages
    document: PdfDocument { source: win.url(win.path) }
    // the first page fills the width
    readonly property size page: document.status === PdfDocument.Ready ? document.pagePointSize(0) : Qt.size(0, 0)
    onPageChanged: fit()
    onWidthChanged: fit()
    function fit() { if (page.width > 0 && width > 40) renderScale = (width - 48) / page.width; }
}

import QtQuick

// Texto con la fuente de ZYRON. "tenue": gris secundario; "mini": tamano pequeno.
Text {
    property bool tenue: false
    property bool mini: false

    color: tenue ? Tema.secundario : Tema.texto
    font.family: Tema.fuente
    font.pixelSize: mini ? 11 : 12
    elide: Text.ElideRight
}

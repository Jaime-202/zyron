import QtQuick

// Mensaje dentro de una pestana: sin adaptador, apagado, error... "error" lo pone en rojo.
Rectangle {
    id: aviso

    property string glifo: "\u{f02fd}"
    property string texto: ""
    property bool error: false
    property string accion: ""       // texto de un boton opcional (p. ej. "Desbloquear")

    signal pulsado()

    width: parent ? parent.width : 300
    height: fila.implicitHeight + 20
    radius: 8
    color: Tema.superficie
    border.width: 1
    border.color: error ? Qt.rgba(0.88, 0.44, 0.37, 0.5) : Tema.borde

    Row {
        id: fila
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 24
        spacing: 10

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: aviso.glifo
            color: aviso.error ? Tema.error : Tema.secundario
            font.family: Tema.fuente
            font.pixelSize: 15
        }
        Text {
            width: parent.width - 30 - (boton.visible ? boton.width + 10 : 0)
            anchors.verticalCenter: parent.verticalCenter
            text: aviso.texto
            wrapMode: Text.Wrap
            color: aviso.error ? Tema.error : Tema.secundario
            font.family: Tema.fuente
            font.pixelSize: 12
        }
        Boton {
            id: boton
            visible: aviso.accion !== ""
            anchors.verticalCenter: parent.verticalCenter
            texto: aviso.accion
            destacado: true
            onPulsado: aviso.pulsado()
        }
    }
}

import QtQuick

// Una fila de lista (una red, un dispositivo, una salida de sonido): glifo, nombre, una linea
// de estado y, a la derecha, un glifo o texto corto. Al pulsarla avisa con "pulsado"; si
// "abierto", muestra debajo lo que se le ponga dentro (botones, campo de contrasena...).
Rectangle {
    id: fila

    property string glifo: ""
    property color colorGlifo: resaltado ? Tema.acento : Tema.secundario
    property string titulo: ""
    property string detalle: ""
    property color colorDetalle: Tema.secundario
    property string derecha: ""
    property bool resaltado: false     // conectado, en uso
    property bool abierto: false
    property bool ocupado: false       // conectando, emparejando...
    default property alias contenido: extra.data

    signal pulsado()

    width: parent ? parent.width : 300
    implicitHeight: cabecera.height + (abierto ? extra.childrenRect.height + 10 : 0)
    height: implicitHeight
    radius: 8
    color: abierto || zona.containsMouse ? Tema.superficie2 : "transparent"
    border.width: resaltado || abierto ? 1 : 0
    border.color: resaltado ? Qt.rgba(Tema.acento.r, Tema.acento.g, Tema.acento.b, 0.45) : Tema.borde
    clip: true

    Behavior on implicitHeight { NumberAnimation { duration: Tema.rapido; easing.type: Easing.OutCubic } }

    Item {
        id: cabecera
        width: parent.width
        height: 46

        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: fila.titulo + (fila.detalle !== "" ? ", " + fila.detalle : "")
        Accessible.onPressAction: fila.pulsado()
        Keys.onReturnPressed: evento => { fila.pulsado(); evento.accepted = true; }
        Keys.onEnterPressed: evento => { fila.pulsado(); evento.accepted = true; }
        Keys.onSpacePressed: evento => { fila.pulsado(); evento.accepted = true; }

        Text {
            id: icono
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            horizontalAlignment: Text.AlignHCenter
            text: fila.glifo
            color: fila.colorGlifo
            font.family: Tema.fuente
            font.pixelSize: 17

            SequentialAnimation on opacity {
                running: fila.ocupado && Tema.rapido > 0
                loops: Animation.Infinite
                alwaysRunToEnd: true
                NumberAnimation { to: 0.3; duration: 500 }
                NumberAnimation { to: 1; duration: 500 }
            }
        }

        Column {
            anchors.left: icono.right
            anchors.leftMargin: 10
            anchors.right: textoDerecha.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Texto {
                width: parent.width
                text: fila.titulo
                font.weight: fila.resaltado ? Font.DemiBold : Font.Normal
            }
            Texto {
                width: parent.width
                visible: fila.detalle !== ""
                text: fila.detalle
                mini: true
                color: fila.colorDetalle
            }
        }

        Text {
            id: textoDerecha
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: fila.derecha
            color: Tema.secundario
            font.family: Tema.fuente
            font.pixelSize: 13
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 7
            color: "transparent"
            border.color: Tema.texto
            border.width: 2
            visible: cabecera.activeFocus
        }

        MouseArea {
            id: zona
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: fila.pulsado()
        }
    }

    Item {
        id: extra
        anchors.top: cabecera.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        height: childrenRect.height
        visible: fila.abierto
    }
}

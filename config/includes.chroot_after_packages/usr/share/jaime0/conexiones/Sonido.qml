import QtQuick
import Quickshell.Services.Pipewire

// Pestana Sonido: volumen de salida y del microfono, eleccion del altavoz o auriculares y
// del microfono, y volumen de cada aplicacion que suena. Habla con PipeWire a traves de
// Quickshell.Services.Pipewire; lo demas (perfiles de la tarjeta) queda en "Avanzado".
Column {
    id: sonido

    spacing: 8


    readonly property var nodos: Pipewire.nodes ? Pipewire.nodes.values : []
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    readonly property var salidas: nodos.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var entradas: nodos.filter(n => n.audio && !n.isSink && !n.isStream)
    // Aplicaciones que reproducen: flujos que envian sonido (no los que graban).
    readonly property var aplicaciones: nodos.filter(n => n.audio && n.isStream && !n.isSink)

    property bool eligiendoSalida: false
    property bool eligiendoEntrada: false

    // Sin seguirlos, PipeWire no da su volumen ni su nombre.
    PwObjectTracker {
        objects: sonido.salidas.concat(sonido.entradas, sonido.aplicaciones)
    }

    function nombre(n) {
        if (!n) return "";
        return n.description || n.nickname || n.name;
    }

    function nombreApp(n) {
        const p = n.properties || {};
        return p["application.name"] || p["media.name"] || nombre(n);
    }

    function glifoSalida(n) {
        const t = ((n && n.name) || "") + " " + nombre(n).toLowerCase();
        if (t.indexOf("bluez") >= 0) return "\u{f02cb}";
        if (t.indexOf("hdmi") >= 0 || t.indexOf("displayport") >= 0) return "\u{f0379}";
        if (t.indexOf("headphone") >= 0 || t.indexOf("auricular") >= 0) return "\u{f02cb}";
        return "\u{f04c3}";
    }

    function glifoVolumen(n) {
        if (!n || !n.audio || n.audio.muted) return "\u{f075f}";
        const v = n.audio.volume;
        return v < 0.01 ? "\u{f0e08}" : v < 0.34 ? "\u{f057f}" : v < 0.67 ? "\u{f0580}" : "\u{f057e}";
    }

    Aviso {
        visible: !Pipewire.ready
        glifo: "\u{f075f}"
        texto: "Conectando con PipeWire…"
    }

    // Un bloque de volumen: titulo con el aparato elegido, silencio, deslizador y lista para
    // cambiar de aparato.
    component Bloque: Rectangle {
        id: bloque

        property string titulo: ""
        property var nodo: null
        property var opciones: []
        property bool eligiendo: false
        property string glifoAparato: ""
        property string glifoSilencio: ""
        property string glifoSonando: ""
        property string sinAparato: ""

        signal alternar()
        signal elegir(var n)

        readonly property bool hay: nodo !== null && nodo.audio !== null

        width: parent ? parent.width : 300
        height: columna.implicitHeight + 24
        radius: 8
        color: Tema.superficie
        border.width: 1
        border.color: Tema.borde

        Column {
            id: columna
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 10

            // Aparato elegido: al pulsar se despliega la lista de los demas.
            Item {
                width: parent.width
                height: 22

                Text {
                    id: glifoAparato
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    text: bloque.glifoAparato
                    color: Tema.acento
                    font.family: Tema.fuente
                    font.pixelSize: 15
                }
                Column {
                    anchors.left: glifoAparato.right
                    anchors.leftMargin: 8
                    anchors.right: flecha.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    Texto {
                        width: parent.width
                        mini: true
                        tenue: true
                        text: bloque.titulo
                    }
                    Texto {
                        width: parent.width
                        text: bloque.hay ? sonido.nombre(bloque.nodo) : bloque.sinAparato
                        font.weight: Font.DemiBold
                    }
                }
                Text {
                    id: flecha
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: bloque.opciones.length > 1
                    text: bloque.eligiendo ? "\u{f0143}" : "\u{f0140}"
                    color: zonaAparato.containsMouse ? Tema.texto : Tema.secundario
                    font.family: Tema.fuente
                    font.pixelSize: 15
                }
                MouseArea {
                    id: zonaAparato
                    anchors.fill: parent
                    anchors.margins: -4
                    enabled: bloque.opciones.length > 1
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bloque.alternar()
                }
            }

            Item {
                visible: bloque.hay
                width: parent.width
                height: 28

                Boton {
                    id: silencio
                    anchors.verticalCenter: parent.verticalCenter
                    glifo: bloque.hay && bloque.nodo.audio.muted ? bloque.glifoSilencio : bloque.glifoSonando
                    nombre: bloque.hay && bloque.nodo.audio.muted ? "Activar el sonido" : "Silenciar"
                    onPulsado: bloque.nodo.audio.muted = !bloque.nodo.audio.muted
                }
                Deslizador {
                    anchors.left: silencio.right
                    anchors.leftMargin: 8
                    anchors.right: cifra.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    nombre: "Volumen: " + bloque.titulo
                    valor: bloque.hay ? bloque.nodo.audio.volume : 0
                    apagado: bloque.hay && bloque.nodo.audio.muted
                    onMovido: nuevo => {
                        bloque.nodo.audio.volume = nuevo;
                        if (bloque.nodo.audio.muted && nuevo > 0)
                            bloque.nodo.audio.muted = false;
                    }
                }
                Texto {
                    id: cifra
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    horizontalAlignment: Text.AlignRight
                    tenue: bloque.hay && bloque.nodo.audio.muted
                    text: bloque.hay ? Math.round(bloque.nodo.audio.volume * 100) + "%" : ""
                }
            }

            Column {
                visible: bloque.eligiendo
                width: parent.width
                spacing: 2

                Repeater {
                    model: bloque.eligiendo ? bloque.opciones : []

                    Elemento {
                        required property var modelData
                        glifo: modelData === bloque.nodo ? "\u{f012c}" : ""
                        titulo: sonido.nombre(modelData)
                        resaltado: modelData === bloque.nodo
                        onPulsado: bloque.elegir(modelData)
                    }
                }
            }
        }
    }

    Bloque {
        visible: Pipewire.ready
        titulo: "Salida"
        nodo: sonido.salida
        opciones: sonido.salidas
        eligiendo: sonido.eligiendoSalida
        glifoAparato: sonido.glifoSalida(sonido.salida)
        glifoSonando: sonido.glifoVolumen(sonido.salida)
        glifoSilencio: "\u{f075f}"
        sinAparato: "Sin salida de sonido"
        onAlternar: sonido.eligiendoSalida = !sonido.eligiendoSalida
        onElegir: n => {
            Pipewire.preferredDefaultAudioSink = n;
            sonido.eligiendoSalida = false;
        }
    }

    Bloque {
        visible: Pipewire.ready
        titulo: "Micrófono"
        nodo: sonido.entrada
        opciones: sonido.entradas
        eligiendo: sonido.eligiendoEntrada
        glifoAparato: "\u{f036c}"
        glifoSonando: "\u{f036c}"
        glifoSilencio: "\u{f036d}"
        sinAparato: "Sin micrófono"
        onAlternar: sonido.eligiendoEntrada = !sonido.eligiendoEntrada
        onElegir: n => {
            Pipewire.preferredDefaultAudioSource = n;
            sonido.eligiendoEntrada = false;
        }
    }

    Seccion {
        visible: Pipewire.ready && sonido.aplicaciones.length > 0
        text: "Aplicaciones"
    }

    Repeater {
        model: Pipewire.ready ? sonido.aplicaciones : []

        Rectangle {
            id: app
            required property var modelData
            readonly property bool hay: modelData.audio !== null

            width: sonido.width
            height: 58
            radius: 8
            color: Tema.superficie
            border.width: 1
            border.color: Tema.borde

            Texto {
                x: 12
                y: 8
                width: parent.width - 24
                text: sonido.nombreApp(app.modelData)
                mini: true
            }
            Item {
                x: 12
                y: 26
                width: parent.width - 24
                height: 26

                Boton {
                    id: silencioApp
                    anchors.verticalCenter: parent.verticalCenter
                    glifo: sonido.glifoVolumen(app.modelData)
                    nombre: "Silenciar " + sonido.nombreApp(app.modelData)
                    onPulsado: if (app.hay) app.modelData.audio.muted = !app.modelData.audio.muted
                }
                Deslizador {
                    anchors.left: silencioApp.right
                    anchors.leftMargin: 8
                    anchors.right: cifraApp.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    nombre: "Volumen de " + sonido.nombreApp(app.modelData)
                    valor: app.hay ? app.modelData.audio.volume : 0
                    apagado: app.hay && app.modelData.audio.muted
                    onMovido: nuevo => { if (app.hay) app.modelData.audio.volume = nuevo; }
                }
                Texto {
                    id: cifraApp
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    horizontalAlignment: Text.AlignRight
                    tenue: true
                    text: app.hay ? Math.round(app.modelData.audio.volume * 100) + "%" : ""
                }
            }
        }
    }

}

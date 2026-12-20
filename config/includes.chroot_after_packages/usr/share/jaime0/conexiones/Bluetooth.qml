import QtQuick
import Quickshell.Bluetooth

// Pestana Bluetooth: encender y apagar, dispositivos emparejados (conectar, desconectar,
// olvidar, bateria) y busqueda de nuevos para emparejarlos. Habla con BlueZ a traves de
// Quickshell.Bluetooth. Los que piden escribir un PIN se emparejan en "Avanzado" (blueman).
Column {
    id: bt

    spacing: 8

    property bool activa: true          // la pestana esta a la vista: solo entonces se busca
    signal desbloquear()

    readonly property var adaptador: Bluetooth.defaultAdapter
    readonly property bool encendido: adaptador !== null && adaptador.enabled
    readonly property bool bloqueado: adaptador !== null && adaptador.state === BluetoothAdapterState.Blocked
    readonly property bool cambiando: adaptador !== null && (adaptador.state === BluetoothAdapterState.Enabling
                                                            || adaptador.state === BluetoothAdapterState.Disabling)
    readonly property var todos: adaptador && adaptador.devices ? adaptador.devices.values : []

    property string abierto: ""          // direccion del dispositivo con los botones a la vista
    property var errores: ({})           // direccion -> texto del ultimo fallo
    property var intentos: ({})          // direccion -> "conectar" | "emparejar"
    property bool encenderTrasDesbloquear: false

    // Quien desbloquea el Bluetooth es para usarlo: se enciende en cuanto se puede.
    onBloqueadoChanged: {
        if (!bloqueado && encenderTrasDesbloquear && adaptador) {
            encenderTrasDesbloquear = false;
            adaptador.enabled = true;
        }
    }

    function nombreReal(d) {
        // Sin nombre, BlueZ usa la direccion con guiones: esos no se muestran al buscar.
        return d.deviceName !== "" && d.name !== d.address.replace(/:/g, "-");
    }

    readonly property var emparejados: todos.filter(d => d.paired)
        .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
    readonly property var nuevos: todos.filter(d => !d.paired && nombreReal(d))
        .sort((a, b) => a.name.localeCompare(b.name))

    function glifo(d) {
        const i = d.icon || "";
        if (i.indexOf("headset") >= 0) return "\u{f02ce}";
        if (i.indexOf("headphone") >= 0) return "\u{f02cb}";
        if (i.indexOf("audio") >= 0) return "\u{f04c3}";
        if (i.indexOf("keyboard") >= 0) return "\u{f030c}";
        if (i.indexOf("mouse") >= 0) return "\u{f037d}";
        if (i.indexOf("gaming") >= 0) return "\u{f0297}";
        if (i.indexOf("phone") >= 0) return "\u{f011c}";
        if (i.indexOf("computer") >= 0) return "\u{f0322}";
        if (i.indexOf("display") >= 0 || i.indexOf("video") >= 0) return "\u{f0379}";
        if (i.indexOf("printer") >= 0) return "\u{f042a}";
        return "\u{f00af}";
    }

    function marcar(mapa, clave, valor) {
        const m = Object.assign({}, mapa);
        if (valor === undefined || valor === "")
            delete m[clave];
        else
            m[clave] = valor;
        return m;
    }

    function conectar(d) {
        errores = marcar(errores, d.address, "");
        intentos = marcar(intentos, d.address, "conectar");
        d.connect();
    }

    function emparejar(d) {
        errores = marcar(errores, d.address, "");
        intentos = marcar(intentos, d.address, "emparejar");
        d.pair();
    }

    function pulsar(d) {
        if (abierto === d.address) {
            abierto = "";
        } else if (!d.paired) {
            if (!d.pairing)
                emparejar(d);
        } else if (d.connected || d.state !== BluetoothDeviceState.Disconnected) {
            abierto = d.address;
        } else {
            abierto = d.address;    // conecta y deja a mano "Olvidar"
            conectar(d);
        }
    }

    // Busca dispositivos nuevos mientras la pestana esta a la vista. BlueZ para la busqueda
    // por su cuenta cuando el panel se cierra.
    Binding {
        target: bt.adaptador
        when: bt.encendido && bt.activa
        property: "discovering"
        value: true
        restoreMode: Binding.RestoreBindingOrValue
    }

    // Cabecera: interruptor del Bluetooth.
    Rectangle {
        width: parent.width
        height: 52
        radius: 8
        color: Tema.superficie
        border.width: 1
        border.color: Tema.borde

        Text {
            id: iconoCabecera
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: bt.encendido ? "\u{f00af}" : "\u{f00b2}"
            color: bt.encendido ? Tema.acento : Tema.secundario
            font.family: Tema.fuente
            font.pixelSize: 18
        }
        Column {
            anchors.left: iconoCabecera.right
            anchors.leftMargin: 12
            anchors.right: interruptorBt.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            Texto {
                width: parent.width
                text: "Bluetooth"
                font.weight: Font.DemiBold
            }
            Texto {
                width: parent.width
                mini: true
                tenue: true
                text: {
                    if (!bt.adaptador) return "Sin adaptador Bluetooth (¿está en marcha el servicio bluetooth?)";
                    if (bt.bloqueado) return "Bloqueado por el modo avión";
                    if (bt.cambiando) return bt.adaptador.state === BluetoothAdapterState.Enabling ? "Encendiendo…" : "Apagando…";
                    if (!bt.encendido) return "Apagado";
                    const n = bt.emparejados.filter(d => d.connected).length;
                    const nombre = "Visible como «" + bt.adaptador.name + "»";
                    return n === 0 ? nombre : (n === 1 ? "1 conectado" : n + " conectados") + " · " + nombre;
                }
            }
        }
        Interruptor {
            id: interruptorBt
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            nombre: "Bluetooth"
            activo: bt.encendido
            esperando: bt.cambiando
            habilitado: bt.adaptador !== null && !bt.bloqueado
            onCambiado: nuevo => bt.adaptador.enabled = nuevo
        }
    }

    Aviso {
        id: avisoBloqueo
        visible: bt.bloqueado
        glifo: "\u{f001d}"
        texto: fallido ? "No se ha podido desbloquear: lo bloquea el interruptor o la tecla del portátil."
                       : "El Bluetooth está bloqueado (modo avión)."
        accion: fallido || espera.running ? "" : "Desbloquear"
        property bool fallido: false
        onPulsado: { bt.encenderTrasDesbloquear = true; bt.desbloquear(); espera.start(); }
        Timer {
            id: espera
            interval: 2500
            onTriggered: avisoBloqueo.fallido = bt.bloqueado
        }
    }

    Seccion {
        visible: bt.encendido && bt.emparejados.length > 0
        text: "Mis dispositivos"
    }

    Column {
        width: parent.width
        spacing: 2
        visible: bt.encendido

        Repeater {
            model: bt.encendido ? bt.emparejados : []
            delegate: dispositivo
        }
    }

    Row {
        visible: bt.encendido
        width: parent.width
        spacing: 8

        Seccion {
            id: tituloNuevos
            text: "Otros dispositivos"
        }
        Text {
            anchors.bottom: tituloNuevos.bottom
            visible: bt.adaptador !== null && bt.adaptador.discovering
            text: "buscando…"
            color: Tema.acento
            font.family: Tema.fuente
            font.pixelSize: 10

            SequentialAnimation on opacity {
                running: parent.visible && Tema.rapido > 0
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 700 }
                NumberAnimation { to: 1; duration: 700 }
            }
        }
    }

    Aviso {
        visible: bt.encendido && bt.nuevos.length === 0
        glifo: "\u{f0349}"
        texto: "Pon el dispositivo en modo de emparejamiento para que aparezca aquí."
    }

    Column {
        width: parent.width
        spacing: 2
        visible: bt.encendido

        Repeater {
            model: bt.encendido ? bt.nuevos : []
            delegate: dispositivo
        }
    }


    Component {
        id: dispositivo

        Elemento {
            id: fila
            required property var modelData
            readonly property var d: modelData
            readonly property string error: bt.errores[d.address] || ""

            glifo: bt.glifo(d)
            titulo: d.name
            resaltado: d.connected
            abierto: bt.abierto === d.address
            ocupado: d.pairing || d.state === BluetoothDeviceState.Connecting
                     || d.state === BluetoothDeviceState.Disconnecting
            colorDetalle: error !== "" ? Tema.error : (d.connected ? Tema.acento : Tema.secundario)
            detalle: {
                if (error !== "") return error;
                if (d.pairing) return "Emparejando…";
                if (d.state === BluetoothDeviceState.Connecting) return "Conectando…";
                if (d.state === BluetoothDeviceState.Disconnecting) return "Desconectando…";
                if (d.connected) return "Conectado";
                if (d.paired) return "Emparejado";
                return "Pulsa para emparejar";
            }
            derecha: d.batteryAvailable ? "\u{f0079} " + Math.round(d.battery * 100) + "%" : ""

            onPulsado: bt.pulsar(d)

            Connections {
                target: fila.d
                function onPairedChanged() {
                    if (fila.d.paired && bt.intentos[fila.d.address] === "emparejar") {
                        // Recien emparejado: de confianza (se reconecta solo) y conectado.
                        fila.d.trusted = true;
                        bt.conectar(fila.d);
                    }
                }
                function onPairingChanged() {
                    if (!fila.d.pairing && !fila.d.paired && bt.intentos[fila.d.address] === "emparejar") {
                        bt.intentos = bt.marcar(bt.intentos, fila.d.address, "");
                        bt.errores = bt.marcar(bt.errores, fila.d.address,
                            "No se pudo emparejar. Si pide un PIN, usa Avanzado");
                    }
                }
                function onStateChanged() {
                    const intento = bt.intentos[fila.d.address];
                    if (fila.d.connected) {
                        bt.intentos = bt.marcar(bt.intentos, fila.d.address, "");
                        bt.errores = bt.marcar(bt.errores, fila.d.address, "");
                    } else if (intento === "conectar" && fila.d.state === BluetoothDeviceState.Disconnected) {
                        bt.intentos = bt.marcar(bt.intentos, fila.d.address, "");
                        bt.errores = bt.marcar(bt.errores, fila.d.address,
                            "No se pudo conectar: ¿está encendido y cerca?");
                    }
                }
            }

            Row {
                spacing: 6
                Boton {
                    visible: fila.d.connected
                    glifo: "\u{f00b0}"
                    texto: "Desconectar"
                    onPulsado: { bt.abierto = ""; fila.d.disconnect(); }
                }
                Boton {
                    visible: !fila.d.connected && fila.d.state === BluetoothDeviceState.Disconnected
                    glifo: "\u{f00b1}"
                    texto: "Conectar"
                    destacado: true
                    onPulsado: { bt.abierto = ""; bt.conectar(fila.d); }
                }
                Boton {
                    glifo: "\u{f0a7a}"
                    texto: "Olvidar"
                    peligro: true
                    onPulsado: { bt.abierto = ""; fila.d.forget(); }
                }
            }
        }
    }
}

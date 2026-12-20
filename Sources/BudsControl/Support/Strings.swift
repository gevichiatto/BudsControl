import Foundation

/// User-facing strings in English and Brazilian Portuguese, chosen from the system
/// language (override with `BUDSCONTROL_LANG=en|pt`). Kept in code because SwiftPM
/// resource bundles are awkward to ship inside a hand-assembled `.app`.
enum L10n {
    private static let isPortuguese: Bool = {
        let language = ProcessInfo.processInfo.environment["BUDSCONTROL_LANG"]
            ?? Locale.preferredLanguages.first ?? "en"
        return language.hasPrefix("pt")
    }()

    private static func t(_ en: String, _ pt: String) -> String { isPortuguese ? pt : en }

    static let searching = t("Searching…", "Procurando…")
    static let connecting = t("Connecting…", "Conectando…")
    static let connected = t("Connected", "Conectado")
    static let connectionFailed = t("Connection failed", "Falha na conexão")

    static let left = t("Left", "Esquerdo")
    static let right = t("Right", "Direito")
    static let chargingCase = t("Case", "Estojo")
    static let inEar = t("In ear", "No ouvido")
    static let outOfEar = t("Out of ear", "Fora do ouvido")
    static let inCase = t("In case", "No estojo")

    static let noiseControl = t("NOISE CONTROL", "CONTROLE DE RUÍDO")
    static let noiseCancelling = t("Noise canceling", "Cancelamento")
    static let ambientSound = t("Ambient", "Ambiente")
    static let off = t("Off", "Desligado")
    static let oneEarbudWarning = t(
        "Only one earbud is in. The earbuds block noise canceling and ambient sound until “Noise controls with one earbud” is turned on in Galaxy Wearable.",
        "Só um fone no ouvido. Os Buds bloqueiam cancelamento e som ambiente até você ativar “controle de ruído com um fone” no Galaxy Wearable."
    )

    static let touchControls = t("Touch controls", "Controles por toque")
    static let touchControlsOn = t("Tap and hold gestures work", "Toques e gestos ativados")
    static let touchControlsOff = t("Touchpad locked", "Touchpad bloqueado")

    static let reconnect = t("Reconnect", "Reconectar")
    static let openAtLogin = t("Open at Login", "Abrir ao iniciar sessão")
    static let quit = t("Quit BudsControl", "Sair do BudsControl")
    static let settings = t("Settings", "Opções")
    static let bluetoothDenied = t(
        "BudsControl needs Bluetooth access. Allow it in System Settings › Privacy & Security › Bluetooth.",
        "O BudsControl precisa de acesso ao Bluetooth. Permita em Ajustes do Sistema › Privacidade e Segurança › Bluetooth."
    )
}

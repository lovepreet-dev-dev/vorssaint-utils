// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

struct NetworkUsageStrings {
    /// Heading of the data usage block in the Network card.
    let title: String
    /// Scope choice that counts traffic across every network.
    let scopeAll: String
    /// Scope choice that counts traffic only on the current Wi-Fi network.
    let scopeWiFi: String
    /// Label for the combined download and upload amount.
    let total: String
    /// Button that clears the counters.
    let reset: String
    /// Title of the confirmation shown before clearing the counters.
    let resetQuestion: String
    /// Body of that confirmation.
    let resetExplanation: String
    /// When counting started. Exactly one %@, which takes a date.
    let sinceFormat: String
    /// Shown in the Wi-Fi scope when the Mac is not on Wi-Fi.
    let notOnWiFi: String
    /// Why Location access is needed to name the Wi-Fi network.
    let locationNeeded: String
    /// Shown when Location access was refused.
    let locationDenied: String
    /// Button that asks macOS for Location access.
    let allowLocation: String
    /// Button that opens the Location Services pane of System Settings.
    let openLocationSettings: String
}

extension FeatureStrings {
    static func networkUsage(_ language: AppLanguage) -> NetworkUsageStrings {
        switch language {
        case .enUS: return .enUS
        case .ptBR: return .ptBR
        case .tr: return .tr
        case .ru: return .ru
        case .es: return .es
        case .sk: return .sk
        case .de: return .de
        case .fr: return .fr
        case .it: return .it
        case .ja: return .ja
        case .ko: return .ko
        case .zhHans: return .zhHans
        case .zhTW: return .zhTW
        case .zhHK: return .zhHK
        case .uk: return .uk
        }
    }
}

extension NetworkUsageStrings {
    static let enUS = NetworkUsageStrings(
        title: "Data usage",
        scopeAll: "All",
        scopeWiFi: "This Wi-Fi",
        total: "Total",
        reset: "Reset",
        resetQuestion: "Reset data usage?",
        resetExplanation: "Totals for all networks start again from zero.",
        sinceFormat: "Since %@",
        notOnWiFi: "Not connected to Wi-Fi.",
        locationNeeded: "macOS shows the Wi-Fi network name only to apps with Location access.",
        locationDenied: "Location access is off for Vorssaint, so the Wi-Fi network name is hidden.",
        allowLocation: "Allow Location Access",
        openLocationSettings: "Open Location Settings"
    )

    static let ptBR = NetworkUsageStrings(
        title: "Uso de dados",
        scopeAll: "Todas",
        scopeWiFi: "Este Wi-Fi",
        total: "Total",
        reset: "Redefinir",
        resetQuestion: "Redefinir o uso de dados?",
        resetExplanation: "Os totais de todas as redes voltam a zero.",
        sinceFormat: "Desde %@",
        notOnWiFi: "Sem conexão Wi-Fi.",
        locationNeeded: "O macOS só mostra o nome da rede Wi-Fi para apps com acesso à Localização.",
        locationDenied: "O acesso à Localização está desativado para o Vorssaint, então o nome da rede Wi-Fi fica oculto.",
        allowLocation: "Permitir acesso à Localização",
        openLocationSettings: "Abrir ajustes de Localização"
    )

    static let tr = NetworkUsageStrings(
        title: "Veri kullanımı",
        scopeAll: "Tümü",
        scopeWiFi: "Bu Wi-Fi",
        total: "Toplam",
        reset: "Sıfırla",
        resetQuestion: "Veri kullanımı sıfırlansın mı?",
        resetExplanation: "Tüm ağların toplamları yeniden sıfırdan başlar.",
        sinceFormat: "%@ tarihinden beri",
        notOnWiFi: "Wi-Fi’ye bağlı değil.",
        locationNeeded: "macOS, Wi-Fi ağının adını yalnızca Konum erişimi olan uygulamalara gösterir.",
        locationDenied: "Vorssaint için Konum erişimi kapalı, bu yüzden Wi-Fi ağının adı gizli.",
        allowLocation: "Konum erişimine izin ver",
        openLocationSettings: "Konum ayarlarını aç"
    )

    static let ru = NetworkUsageStrings(
        title: "Трафик",
        scopeAll: "Все",
        scopeWiFi: "Эта сеть Wi-Fi",
        total: "Всего",
        reset: "Сбросить",
        resetQuestion: "Сбросить трафик?",
        resetExplanation: "Счётчики всех сетей начнутся заново с нуля.",
        sinceFormat: "С %@",
        notOnWiFi: "Нет подключения к Wi-Fi.",
        locationNeeded: "macOS показывает имя сети Wi-Fi только приложениям с доступом к геопозиции.",
        locationDenied: "Доступ к геопозиции для Vorssaint выключен, поэтому имя сети Wi-Fi скрыто.",
        allowLocation: "Разрешить доступ к геопозиции",
        openLocationSettings: "Открыть настройки геолокации"
    )

    static let es = NetworkUsageStrings(
        title: "Uso de datos",
        scopeAll: "Todas",
        scopeWiFi: "Este Wi-Fi",
        total: "Total",
        reset: "Restablecer",
        resetQuestion: "¿Restablecer el uso de datos?",
        resetExplanation: "Los totales de todas las redes vuelven a empezar desde cero.",
        sinceFormat: "Desde %@",
        notOnWiFi: "Sin conexión Wi-Fi.",
        locationNeeded: "macOS solo muestra el nombre de la red Wi-Fi a las apps con acceso a la ubicación.",
        locationDenied: "El acceso a la ubicación está desactivado para Vorssaint, así que el nombre de la red Wi-Fi está oculto.",
        allowLocation: "Permitir acceso a la ubicación",
        openLocationSettings: "Abrir ajustes de ubicación"
    )

    static let sk = NetworkUsageStrings(
        title: "Využitie dát",
        scopeAll: "Všetky",
        scopeWiFi: "Táto Wi-Fi",
        total: "Spolu",
        reset: "Vynulovať",
        resetQuestion: "Vynulovať využitie dát?",
        resetExplanation: "Súčty pre všetky siete začnú znova od nuly.",
        sinceFormat: "Od %@",
        notOnWiFi: "Nie ste pripojení k Wi-Fi.",
        locationNeeded: "macOS zobrazuje názov siete Wi-Fi len aplikáciám s prístupom k polohe.",
        locationDenied: "Prístup k polohe je pre Vorssaint vypnutý, preto je názov siete Wi-Fi skrytý.",
        allowLocation: "Povoliť prístup k polohe",
        openLocationSettings: "Otvoriť nastavenia polohy"
    )

    static let de = NetworkUsageStrings(
        title: "Datennutzung",
        scopeAll: "Alle",
        scopeWiFi: "Dieses WLAN",
        total: "Gesamt",
        reset: "Zurücksetzen",
        resetQuestion: "Datennutzung zurücksetzen?",
        resetExplanation: "Die Summen aller Netzwerke beginnen wieder bei null.",
        sinceFormat: "Seit %@",
        notOnWiFi: "Nicht mit einem WLAN verbunden.",
        locationNeeded: "macOS zeigt den WLAN-Namen nur Apps mit Standortzugriff.",
        locationDenied: "Der Standortzugriff ist für Vorssaint deaktiviert, daher ist der WLAN-Name ausgeblendet.",
        allowLocation: "Standortzugriff erlauben",
        openLocationSettings: "Ortungsdienste öffnen"
    )

    static let fr = NetworkUsageStrings(
        title: "Utilisation des données",
        scopeAll: "Tous",
        scopeWiFi: "Ce Wi-Fi",
        total: "Total",
        reset: "Réinitialiser",
        resetQuestion: "Réinitialiser l’utilisation des données\u{00A0}?",
        resetExplanation: "Les totaux de tous les réseaux repartent de zéro.",
        sinceFormat: "Depuis %@",
        notOnWiFi: "Non connecté au Wi-Fi.",
        locationNeeded: "macOS n’affiche le nom du réseau Wi-Fi qu’aux apps ayant accès à la localisation.",
        locationDenied: "L’accès à la localisation est désactivé pour Vorssaint, le nom du réseau Wi-Fi est donc masqué.",
        allowLocation: "Autoriser l’accès à la localisation",
        openLocationSettings: "Ouvrir les réglages de localisation"
    )

    static let it = NetworkUsageStrings(
        title: "Utilizzo dati",
        scopeAll: "Tutte",
        scopeWiFi: "Questo Wi-Fi",
        total: "Totale",
        reset: "Azzera",
        resetQuestion: "Azzerare l’utilizzo dati?",
        resetExplanation: "I totali di tutte le reti ripartono da zero.",
        sinceFormat: "Dal %@",
        notOnWiFi: "Non connesso al Wi-Fi.",
        locationNeeded: "macOS mostra il nome della rete Wi-Fi solo alle app con accesso alla posizione.",
        locationDenied: "L’accesso alla posizione è disattivato per Vorssaint, quindi il nome della rete Wi-Fi è nascosto.",
        allowLocation: "Consenti accesso alla posizione",
        openLocationSettings: "Apri impostazioni di localizzazione"
    )

    static let ja = NetworkUsageStrings(
        title: "データ使用量",
        scopeAll: "すべて",
        scopeWiFi: "この Wi-Fi",
        total: "合計",
        reset: "リセット",
        resetQuestion: "データ使用量をリセットしますか？",
        resetExplanation: "すべてのネットワークの合計が 0 から再開されます。",
        sinceFormat: "%@ 以降",
        notOnWiFi: "Wi-Fi に接続されていません。",
        locationNeeded: "macOS は、位置情報へのアクセスを許可したアプリにのみ Wi-Fi ネットワーク名を表示します。",
        locationDenied: "Vorssaint の位置情報へのアクセスがオフのため、Wi-Fi ネットワーク名は表示されません。",
        allowLocation: "位置情報へのアクセスを許可",
        openLocationSettings: "位置情報サービスの設定を開く"
    )

    static let ko = NetworkUsageStrings(
        title: "데이터 사용량",
        scopeAll: "전체",
        scopeWiFi: "이 Wi-Fi",
        total: "합계",
        reset: "재설정",
        resetQuestion: "데이터 사용량을 재설정할까요?",
        resetExplanation: "모든 네트워크의 합계가 0부터 다시 시작됩니다.",
        sinceFormat: "%@부터",
        notOnWiFi: "Wi-Fi에 연결되어 있지 않습니다.",
        locationNeeded: "macOS는 위치 접근 권한이 있는 앱에만 Wi-Fi 네트워크 이름을 보여줍니다.",
        locationDenied: "Vorssaint의 위치 접근 권한이 꺼져 있어 Wi-Fi 네트워크 이름이 숨겨져 있습니다.",
        allowLocation: "위치 접근 허용",
        openLocationSettings: "위치 서비스 설정 열기"
    )

    static let uk = NetworkUsageStrings(
        title: "Трафік",
        scopeAll: "Усі",
        scopeWiFi: "Ця мережа Wi-Fi",
        total: "Усього",
        reset: "Скинути",
        resetQuestion: "Скинути трафік?",
        resetExplanation: "Лічильники всіх мереж почнуть знову з нуля.",
        sinceFormat: "З %@",
        notOnWiFi: "Немає підключення до Wi-Fi.",
        locationNeeded: "macOS показує назву мережі Wi-Fi лише програмам із доступом до геолокації.",
        locationDenied: "Доступ до геолокації для Vorssaint вимкнено, тому назву мережі Wi-Fi приховано.",
        allowLocation: "Дозволити доступ до геолокації",
        openLocationSettings: "Відкрити параметри геолокації"
    )

    static let zhHans = NetworkUsageStrings(
        title: "数据用量",
        scopeAll: "全部",
        scopeWiFi: "此无线局域网",
        total: "总计",
        reset: "重置",
        resetQuestion: "要重置数据用量吗？",
        resetExplanation: "所有网络的总计将从零重新开始。",
        sinceFormat: "自 %@ 起",
        notOnWiFi: "未连接无线局域网。",
        locationNeeded: "macOS 仅向拥有定位权限的 App 显示无线局域网名称。",
        locationDenied: "Vorssaint 的定位权限已关闭，因此无线局域网名称已隐藏。",
        allowLocation: "允许访问位置",
        openLocationSettings: "打开定位服务设置"
    )

    static let zhTW = NetworkUsageStrings(
        title: "資料用量",
        scopeAll: "全部",
        scopeWiFi: "此 Wi-Fi",
        total: "總計",
        reset: "重設",
        resetQuestion: "要重設資料用量嗎？",
        resetExplanation: "所有網路的總計將從零重新開始。",
        sinceFormat: "自 %@ 起",
        notOnWiFi: "未連接 Wi-Fi。",
        locationNeeded: "macOS 只會向擁有定位權限的 App 顯示 Wi-Fi 網路名稱。",
        locationDenied: "Vorssaint 的定位權限已關閉，因此 Wi-Fi 網路名稱已隱藏。",
        allowLocation: "允許取用位置",
        openLocationSettings: "開啟定位服務設定"
    )

    static let zhHK = NetworkUsageStrings(
        title: "數據用量",
        scopeAll: "全部",
        scopeWiFi: "此 Wi-Fi",
        total: "總計",
        reset: "重設",
        resetQuestion: "要重設數據用量嗎？",
        resetExplanation: "所有網絡的總計會由零重新開始。",
        sinceFormat: "自 %@ 起",
        notOnWiFi: "未連接 Wi-Fi。",
        locationNeeded: "macOS 只會向擁有定位權限的 App 顯示 Wi-Fi 網絡名稱。",
        locationDenied: "Vorssaint 的定位權限已關閉，因此 Wi-Fi 網絡名稱已隱藏。",
        allowLocation: "允許取用位置",
        openLocationSettings: "開啟定位服務設定"
    )
}

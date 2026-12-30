# Впничка (VPNichka) — VPN-клиент для iPhone на Rust

Rust-ядро (загрузка/парсинг/пинг бесплатных серверов) + SwiftUI-интерфейс +
`PacketTunnelProvider` под Network Extension. Иконка — `ios/Assets.xcassets/AppIcon.appiconset/icon-1024.png`
(нарисована кодом: `tools/make_icon.ps1` / `.py` — генератор картинок был недоступен).

## Что умеет ядро (Rust, `src/`)

- **Бесплатные серверы из открытых источников**: VPNGate API
  (`https://www.vpngate.net/api/iphone/`) — парсит CSV, достаёт `.ovpn`-конфиг
  (base64), страну, скорость (`src/fetch.rs`).
- **Подписки**: загрузка URL и парсинг `vless:// vmess:// trojan:// ss:// wg://`,
  включая base64-подписки (`src/parse.rs`).
- **Пинг**: TCP-connect замер, сортировка по скорости отклика (`src/ping.rs`).
- **FFI для Swift**: `vpn_fetch_servers_json`, `vpn_fetch_subscription_json`,
  `vpn_version`, `vpn_free_string` (`src/ffi.rs`).

## Быстрая проверка на компьютере (Windows/macOS/Linux)

```sh
cargo test
cargo run            # печатает список реальных VPNGate-серверов с пингом
```

## ☁️ Сборка IPA в облаке (GitHub Actions, без Mac)

Готовый workflow: `.github/workflows/build-ipa.yml` (раннер `macos-14`:
Rust → `libvpn_client.a` → XcodeGen-проект из `project.yml` → unsigned `.ipa`).

1. Создайте пустой репозиторий на github.com, загрузите в него содержимое
   `vpn-client-github.zip` (или файлы этого проекта).
2. Вкладка **Actions → Build IPA → Run workflow** (при push запустится сам).
3. По завершении скачайте артефакт **`VPNClient-ipa`** → внутри `VPNClient-unsigned.ipa`.

IPA **неподписанный**: ставится через Sideloadly/AltStore (переподписывается
вашим Apple ID на месте). Системный VPN при такой подписи не заработает —
для него нужен платный Developer-аккаунт и одобренный entitlement (см. ниже).

## Сборка для iPhone (нужен Mac + Xcode)

1. `rustup target add aarch64-apple-ios aarch64-apple-ios-sim`
2. `sh ios/build-rust.sh` → `ios/VPNClientApp/lib/libvpn_client.a`
3. В Xcode: создать проект iOS App (SwiftUI), добавить файлы из
   `ios/VPNClientApp/`, bridging header (`ios/VPNClientApp/bridging-header.h`),
   линковать `libvpn_client.a`, положить `Assets.xcassets` с иконкой.
4. Добавить target **Packet Tunnel Provider** из `ios/PacketTunnelProvider/`
   как app extension основного приложения.
5. Capabilities: Network Extensions + Packet Tunnel.

## Честные ограничения (важно)

- **Нужен платный Apple Developer аккаунт (99 $/год)** и одобренный Apple
  entitlement на VPN — без этого iOS не даст приложению поднять системный VPN.
  Бесплатного способа «поставить и заработало» на iPhone нет.
- **Сам туннель ещё не подключён**: `PacketTunnelProvider.swift` содержит TODO.
  Apple запрещает «сырому» Rust-бинарнику быть системным VPN на iPhone —
  внутри Packet Tunnel нужно линковать готовый движок трафика:
  WireGuardKit (для WireGuard), OpenVPN tunnel library (для `.ovpn` с VPNGate)
  или sing-box/Xray iOS-сборку (для VLESS/Trojan/VMess). Rust-ядро уже отдаёт
  каждому серверу его `config` (URI или текст `.ovpn`) для этого движка.
- Бесплатные серверы из открытых источников публичны: их видят все, они часто
  медленные/недоступные, OVPN-конфиги VPNGate стоит проверять перед
  использованием. Для приватности это компромисс, а не замена платному VPN.

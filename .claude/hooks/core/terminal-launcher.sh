#!/bin/bash

# ============================================================================
# terminal-launcher.sh - クロスプラットフォーム対応ターミナル起動
# ============================================================================
# OS別にターミナルウィンドウを起動してコマンドを実行します
# ============================================================================

set -euo pipefail

# ログ関数
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2
}

log_error() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*" >&2
}

# ============================================================================
# macOSでターミナルを起動
# ============================================================================
launch_terminal_macos() {
    local command="$1"
    local title="${2:-Claude Code Hook}"

    log "Launching Terminal.app on macOS"

    osascript <<EOF
tell application "Terminal"
    do script "$command"
    set custom title of front window to "$title"
    activate
end tell
EOF
}

# ============================================================================
# Linuxでターミナルを起動
# ============================================================================
launch_terminal_linux() {
    local command="$1"
    local title="${2:-Claude Code Hook}"

    log "Launching terminal on Linux"

    # gnome-terminalを優先
    if command -v gnome-terminal &> /dev/null; then
        gnome-terminal --title="$title" -- bash -c "$command; echo ''; echo 'Press any key to close...'; read -n 1"
    # 次にxtermを試す
    elif command -v xterm &> /dev/null; then
        xterm -title "$title" -e bash -c "$command; echo ''; echo 'Press any key to close...'; read -n 1"
    # konsoleを試す
    elif command -v konsole &> /dev/null; then
        konsole --title "$title" -e bash -c "$command; echo ''; echo 'Press any key to close...'; read -n 1"
    # 最後にx-terminal-emulator
    elif command -v x-terminal-emulator &> /dev/null; then
        x-terminal-emulator -e bash -c "$command; echo ''; echo 'Press any key to close...'; read -n 1"
    else
        log_error "No suitable terminal emulator found on Linux"
        return 1
    fi
}

# ============================================================================
# Windowsでターミナルを起動
# ============================================================================
launch_terminal_windows() {
    local command="$1"
    local title="${2:-Claude Code Hook}"

    log "Launching terminal on Windows"

    # Windows Terminalを優先
    if command -v wt.exe &> /dev/null; then
        wt.exe new-tab --title "$title" bash -c "$command; echo ''; echo 'Press any key to close...'; read -n 1"
    # 次にcmd.exeを試す
    elif command -v cmd.exe &> /dev/null; then
        cmd.exe /c start "$title" cmd.exe /k "bash -c \"$command; echo ''; echo 'Press any key to close...'; read -n 1\""
    else
        log_error "No suitable terminal found on Windows"
        return 1
    fi
}

# ============================================================================
# バックグラウンドでコマンドを実行（ターミナルなし）
# ============================================================================
run_in_background() {
    local command="$1"
    local log_file="${2:-/tmp/claude-hook-$(date +%s).log}"

    log "Running command in background, output to: $log_file"

    # バックグラウンドで実行し、ログファイルに出力
    bash -c "$command" > "$log_file" 2>&1 &

    echo "$log_file"
}

# ============================================================================
# メイン処理
# ============================================================================
main() {
    local mode="${1:-terminal}"
    local command="${2:-}"
    local title="${3:-Claude Code Hook}"

    if [ -z "$command" ]; then
        log_error "Usage: $0 {terminal|background} <command> [title]"
        exit 1
    fi

    case "$mode" in
        terminal)
            # ターミナルウィンドウで実行
            case "$OSTYPE" in
                darwin*)
                    launch_terminal_macos "$command" "$title"
                    ;;
                linux*)
                    launch_terminal_linux "$command" "$title"
                    ;;
                msys*|cygwin*|win32)
                    launch_terminal_windows "$command" "$title"
                    ;;
                *)
                    log_error "Unsupported OS: $OSTYPE"
                    exit 1
                    ;;
            esac
            ;;
        background)
            # バックグラウンドで実行
            run_in_background "$command" "$title"
            ;;
        *)
            log_error "Invalid mode: $mode (must be 'terminal' or 'background')"
            exit 1
            ;;
    esac
}

# スクリプトが直接実行された場合のみmainを呼ぶ
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    main "$@"
fi

#!/bin/bash

# ============================================================================
# hook-runner.sh - Claude Code Hookシステムの実行基盤
# ============================================================================
# このスクリプトは無限ループ対策とハンドラー実行を管理します
#
# 使い方:
#   hook-runner.sh <trigger> <handler_name>
#
# 引数:
#   trigger: SessionEnd または PreCompact
#   handler_name: 実行するハンドラー名（例: suggest-claude-md）
# ============================================================================

set -euo pipefail

# スクリプトのディレクトリを取得
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOKS_DIR="$(dirname "$SCRIPT_DIR")"
CLAUDE_DIR="$(dirname "$HOOKS_DIR")"
PROJECT_ROOT="$(dirname "$CLAUDE_DIR")"

# 設定ファイル
CONFIG_FILE="$HOOKS_DIR/config.json"

# ログ関数
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2
}

log_error() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*" >&2
}

# ============================================================================
# 無限ループ防止
# ============================================================================
# Hook内でclaudeコマンドを実行すると、そのclaudeの終了時に再度
# SessionEndフックが発火し、無限ループになるのを防ぐ
# ============================================================================
prevent_infinite_loop() {
    local env_var="CLAUDE_HOOK_RUNNING"

    if [ "${!env_var:-}" = "1" ]; then
        log "Hook already running, exiting to prevent infinite loop"
        exit 0
    fi

    # フラグを立てる（子プロセスにも継承される）
    export CLAUDE_HOOK_RUNNING=1
}

# ============================================================================
# 設定ファイルの読み込み
# ============================================================================
load_config() {
    if [ ! -f "$CONFIG_FILE" ]; then
        log_error "Config file not found: $CONFIG_FILE"
        return 1
    fi

    if ! command -v jq &> /dev/null; then
        log_error "jq is required but not installed"
        return 1
    fi
}

# ============================================================================
# ハンドラーが有効かチェック
# ============================================================================
is_handler_enabled() {
    local handler_name="$1"
    local trigger="$2"

    # config.jsonから設定を読み込み
    local enabled=$(jq -r ".\"$handler_name\".enabled // false" "$CONFIG_FILE")

    if [ "$enabled" != "true" ]; then
        log "Handler '$handler_name' is disabled"
        return 1
    fi

    # トリガーがサポートされているかチェック
    local triggers=$(jq -r ".\"$handler_name\".triggers // [] | .[]" "$CONFIG_FILE")

    if ! echo "$triggers" | grep -q "^$trigger$"; then
        log "Handler '$handler_name' does not support trigger '$trigger'"
        return 1
    fi

    return 0
}

# ============================================================================
# ハンドラーの実行
# ============================================================================
run_handler() {
    local trigger="$1"
    local handler_name="$2"

    local handler_script="$HOOKS_DIR/handlers/$handler_name.sh"

    if [ ! -f "$handler_script" ]; then
        log_error "Handler script not found: $handler_script"
        return 1
    fi

    if [ ! -x "$handler_script" ]; then
        log_error "Handler script is not executable: $handler_script"
        return 1
    fi

    log "Running handler '$handler_name' for trigger '$trigger'"

    # ハンドラーを実行（環境変数を引き継ぐ）
    "$handler_script" "$trigger"

    local exit_code=$?

    if [ $exit_code -eq 0 ]; then
        log "Handler '$handler_name' completed successfully"
    else
        log_error "Handler '$handler_name' failed with exit code $exit_code"
    fi

    return $exit_code
}

# ============================================================================
# メイン処理
# ============================================================================
main() {
    # 引数チェック
    if [ $# -lt 2 ]; then
        log_error "Usage: $0 <trigger> <handler_name>"
        exit 1
    fi

    local trigger="$1"
    local handler_name="$2"

    # トリガーの検証
    if [[ "$trigger" != "SessionEnd" && "$trigger" != "PreCompact" ]]; then
        log_error "Invalid trigger: $trigger (must be SessionEnd or PreCompact)"
        exit 1
    fi

    log "Hook triggered: $trigger"
    log "Handler: $handler_name"

    # 無限ループ防止
    prevent_infinite_loop

    # 設定ファイル読み込み
    if ! load_config; then
        exit 1
    fi

    # ハンドラーが有効かチェック
    if ! is_handler_enabled "$handler_name" "$trigger"; then
        exit 0
    fi

    # ハンドラーを実行
    run_handler "$trigger" "$handler_name"
}

# スクリプト実行
main "$@"

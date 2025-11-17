#!/bin/bash

# ============================================================================
# custom-handler-template.sh - カスタムハンドラーのテンプレート
# ============================================================================
# このファイルをコピーして、独自のハンドラーを作成してください
#
# 使い方:
#   1. このファイルをコピーして新しいハンドラー名にリネーム
#      例: cp custom-handler-template.sh my-handler.sh
#
#   2. 下記の設定とメイン処理をカスタマイズ
#
#   3. 実行権限を付与
#      chmod +x my-handler.sh
#
#   4. config.jsonに設定を追加
#      {
#        "my-handler": {
#          "enabled": true,
#          "triggers": ["SessionEnd", "PreCompact"]
#        }
#      }
#
#   5. settings.jsonのhooksセクションに追加
# ============================================================================

set -euo pipefail

# ============================================================================
# 設定（カスタマイズ可能）
# ============================================================================

# ハンドラー名（このスクリプトのファイル名と一致させる）
HANDLER_NAME="custom-handler-template"

# ハンドラーの説明
HANDLER_DESCRIPTION="カスタムハンドラーのテンプレート"

# ============================================================================
# 共通設定（通常は変更不要）
# ============================================================================

# スクリプトのディレクトリを取得
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CORE_DIR="$(dirname "$SCRIPT_DIR")/core"
HOOKS_DIR="$(dirname "$SCRIPT_DIR")"
CLAUDE_DIR="$(dirname "$HOOKS_DIR")"
PROJECT_ROOT="$(dirname "$CLAUDE_DIR")"

# コアスクリプトを読み込み（必要に応じて）
source "$CORE_DIR/conversation-parser.sh"
# source "$CORE_DIR/terminal-launcher.sh"

# 設定ファイル
CONFIG_FILE="$HOOKS_DIR/config.json"

# ============================================================================
# ユーティリティ関数
# ============================================================================

# ログ関数
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$HANDLER_NAME] $*" >&2
}

log_error() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$HANDLER_NAME] ERROR: $*" >&2
}

# ============================================================================
# 設定を読み込み（カスタマイズ可能）
# ============================================================================
load_config() {
    if [ ! -f "$CONFIG_FILE" ]; then
        log_error "Config file not found: $CONFIG_FILE"
        return 1
    fi

    # config.jsonから設定を読み込む例
    # CUSTOM_SETTING=$(jq -r ".$HANDLER_NAME.custom_setting // \"default_value\"" "$CONFIG_FILE")

    log "Configuration loaded"
}

# ============================================================================
# メイン処理（ここをカスタマイズ）
# ============================================================================
run_handler() {
    local trigger="$1"

    log "Running handler for trigger: $trigger"

    # ここにカスタム処理を記述
    # 例1: 会話履歴を取得して処理
    # local conversation_file=$(find_conversation_file)
    # local conversation_text=$(parse_conversation "$conversation_file")
    # echo "$conversation_text" | your_custom_command

    # 例2: プロジェクトファイルを処理
    # cd "$PROJECT_ROOT"
    # find . -name "*.js" -exec your_command {} \;

    # 例3: 外部APIを呼び出し
    # curl -X POST https://api.example.com/webhook \
    #      -H "Content-Type: application/json" \
    #      -d "{\"trigger\": \"$trigger\", \"project\": \"$PROJECT_ROOT\"}"

    log "Handler processing completed"
}

# ============================================================================
# メイン関数
# ============================================================================
main() {
    local trigger="${1:-SessionEnd}"

    log "Starting $HANDLER_DESCRIPTION"
    log "Trigger: $trigger"
    log "Project root: $PROJECT_ROOT"

    # 設定を読み込み
    if ! load_config; then
        exit 1
    fi

    # ハンドラーを実行
    run_handler "$trigger"

    log "Handler completed successfully"
}

# ============================================================================
# スクリプト実行
# ============================================================================
main "$@"

#!/bin/bash

# ============================================================================
# save-conversation.sh - 会話ログ保存ハンドラー
# ============================================================================
# セッション終了時に会話履歴を自動保存します
# ============================================================================

set -euo pipefail

# スクリプトのディレクトリを取得
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CORE_DIR="$(dirname "$SCRIPT_DIR")/core"
HOOKS_DIR="$(dirname "$SCRIPT_DIR")"
CLAUDE_DIR="$(dirname "$HOOKS_DIR")"
PROJECT_ROOT="$(dirname "$CLAUDE_DIR")"

# コアスクリプトを読み込み
source "$CORE_DIR/conversation-parser.sh"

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
# 設定を読み込み
# ============================================================================
load_config() {
    if [ ! -f "$CONFIG_FILE" ]; then
        log_error "Config file not found: $CONFIG_FILE"
        return 1
    fi

    # 設定値を取得
    SAVE_DIR=$(jq -r '."save-conversation"."save_dir" // ".claude/conversations"' "$CONFIG_FILE")
    SAVE_FORMAT=$(jq -r '."save-conversation"."format" // "markdown"' "$CONFIG_FILE")
    INCLUDE_STATS=$(jq -r '."save-conversation"."include_stats" // true' "$CONFIG_FILE")

    # 保存ディレクトリを作成（プロジェクトルートからの相対パス）
    local full_save_dir="$PROJECT_ROOT/$SAVE_DIR"
    mkdir -p "$full_save_dir"

    SAVE_DIR="$full_save_dir"
}

# ============================================================================
# Markdown形式で保存
# ============================================================================
save_as_markdown() {
    local conversation_file="$1"
    local output_file="$2"

    log "Saving conversation as Markdown: $output_file"

    # ヘッダー
    {
        echo "# Claude Code 会話ログ"
        echo ""
        echo "**日時**: $(date '+%Y年%m月%d日 %H:%M:%S')"
        echo "**会話ID**: $(get_conversation_id "$conversation_file")"
        echo ""

        # 統計情報
        if [ "$INCLUDE_STATS" = "true" ]; then
            echo "## 統計情報"
            echo ""
            get_conversation_stats "$conversation_file"
            echo ""
        fi

        echo "---"
        echo ""
        echo "## 会話内容"
        echo ""

        # 会話内容
        parse_conversation "$conversation_file"

    } > "$output_file"

    log "Conversation saved successfully"
}

# ============================================================================
# テキスト形式で保存
# ============================================================================
save_as_text() {
    local conversation_file="$1"
    local output_file="$2"

    log "Saving conversation as plain text: $output_file"

    # ヘッダー
    {
        echo "=========================================="
        echo "Claude Code 会話ログ"
        echo "=========================================="
        echo ""
        echo "日時: $(date '+%Y年%m月%d日 %H:%M:%S')"
        echo "会話ID: $(get_conversation_id "$conversation_file")"
        echo ""

        # 統計情報
        if [ "$INCLUDE_STATS" = "true" ]; then
            echo "=========================================="
            echo "統計情報"
            echo "=========================================="
            echo ""
            get_conversation_stats "$conversation_file"
            echo ""
        fi

        echo "=========================================="
        echo "会話内容"
        echo "=========================================="
        echo ""

        # 会話内容
        parse_conversation "$conversation_file"

    } > "$output_file"

    log "Conversation saved successfully"
}

# ============================================================================
# JSON形式で保存（元のJSONLファイルをコピー）
# ============================================================================
save_as_json() {
    local conversation_file="$1"
    local output_file="$2"

    log "Saving conversation as JSON: $output_file"

    cp "$conversation_file" "$output_file"

    log "Conversation saved successfully"
}

# ============================================================================
# 会話を保存
# ============================================================================
save_conversation() {
    local trigger="$1"

    log "Starting conversation save for trigger: $trigger"

    # 最新の会話ファイルを取得
    local conversation_file=$(find_conversation_file)

    if [ -z "$conversation_file" ]; then
        log_error "Could not find conversation file"
        return 1
    fi

    log "Found conversation file: $conversation_file"

    # 会話IDとタイムスタンプ
    local conversation_id=$(get_conversation_id "$conversation_file")
    local timestamp=$(date +%Y%m%d-%H%M%S)

    # 出力ファイル名
    local output_file="$SAVE_DIR/conversation-$timestamp-$conversation_id"

    # フォーマットに応じて保存
    case "$SAVE_FORMAT" in
        markdown|md)
            output_file="${output_file}.md"
            save_as_markdown "$conversation_file" "$output_file"
            ;;
        text|txt)
            output_file="${output_file}.txt"
            save_as_text "$conversation_file" "$output_file"
            ;;
        json|jsonl)
            output_file="${output_file}.jsonl"
            save_as_json "$conversation_file" "$output_file"
            ;;
        *)
            log_error "Unknown format: $SAVE_FORMAT"
            return 1
            ;;
    esac

    log "Conversation saved to: $output_file"
}

# ============================================================================
# メイン処理
# ============================================================================
main() {
    local trigger="${1:-SessionEnd}"

    log "Starting save-conversation handler"
    log "Trigger: $trigger"

    # 設定を読み込み
    if ! load_config; then
        exit 1
    fi

    # 会話を保存
    save_conversation "$trigger"

    log "Handler completed"
}

# スクリプト実行
main "$@"

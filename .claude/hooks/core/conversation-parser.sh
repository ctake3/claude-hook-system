#!/bin/bash

# ============================================================================
# conversation-parser.sh - 会話履歴の抽出と解析
# ============================================================================
# Claude CodeのJSONLファイルから会話履歴を抽出します
# クロスプラットフォーム対応（macOS/Linux/Windows）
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
# Claude Codeの会話履歴ファイルを検索
# ============================================================================
find_conversation_file() {
    local claude_data_dir=""

    # OSに応じたデータディレクトリを特定
    case "$OSTYPE" in
        darwin*)  # macOS
            claude_data_dir="$HOME/Library/Application Support/Claude/claude_desktop_config"
            ;;
        linux*)   # Linux
            claude_data_dir="$HOME/.config/Claude"
            ;;
        msys*|cygwin*|win32)  # Windows
            claude_data_dir="$APPDATA/Claude"
            ;;
        *)
            log_error "Unsupported OS: $OSTYPE"
            return 1
            ;;
    esac

    if [ ! -d "$claude_data_dir" ]; then
        log_error "Claude data directory not found: $claude_data_dir"
        return 1
    fi

    # 最新の会話ファイルを検索（.jsonl形式）
    local latest_file=$(find "$claude_data_dir" -name "*.jsonl" -type f -print0 | xargs -0 ls -t 2>/dev/null | head -1)

    if [ -z "$latest_file" ]; then
        log_error "No conversation file found in $claude_data_dir"
        return 1
    fi

    echo "$latest_file"
}

# ============================================================================
# 会話履歴をテキスト形式に変換
# ============================================================================
parse_conversation() {
    local jsonl_file="$1"

    if [ ! -f "$jsonl_file" ]; then
        log_error "File not found: $jsonl_file"
        return 1
    fi

    if ! command -v jq &> /dev/null; then
        log_error "jq is required but not installed"
        return 1
    fi

    log "Parsing conversation from: $jsonl_file"

    # JSONLファイルを1行ずつ処理
    while IFS= read -r line; do
        # 空行をスキップ
        if [ -z "$line" ]; then
            continue
        fi

        # roleとcontentを抽出
        local role=$(echo "$line" | jq -r '.role // empty')
        local content_type=$(echo "$line" | jq -r '.content | type')

        if [ -z "$role" ]; then
            continue
        fi

        # contentの型に応じて処理を分岐
        if [ "$content_type" = "array" ]; then
            # contentが配列の場合（text typeのみ抽出）
            local content=$(echo "$line" | jq -r '.content[] | select(.type == "text") | .text // empty' | tr '\n' ' ')
        elif [ "$content_type" = "string" ]; then
            # contentが文字列の場合
            local content=$(echo "$line" | jq -r '.content // empty')
        else
            continue
        fi

        # 空のコンテンツをスキップ
        if [ -z "$content" ] || [ "$content" = " " ]; then
            continue
        fi

        # ロールに応じてフォーマット
        case "$role" in
            user)
                echo "==== ユーザー ===="
                echo "$content"
                echo ""
                ;;
            assistant)
                echo "==== アシスタント ===="
                echo "$content"
                echo ""
                ;;
            system)
                echo "==== システム ===="
                echo "$content"
                echo ""
                ;;
        esac
    done < "$jsonl_file"
}

# ============================================================================
# 会話の統計情報を取得
# ============================================================================
get_conversation_stats() {
    local jsonl_file="$1"

    if [ ! -f "$jsonl_file" ]; then
        log_error "File not found: $jsonl_file"
        return 1
    fi

    local total_messages=$(wc -l < "$jsonl_file" | tr -d ' ')
    local user_messages=$(grep -c '"role":"user"' "$jsonl_file" || echo 0)
    local assistant_messages=$(grep -c '"role":"assistant"' "$jsonl_file" || echo 0)

    echo "会話統計:"
    echo "  総メッセージ数: $total_messages"
    echo "  ユーザーメッセージ: $user_messages"
    echo "  アシスタントメッセージ: $assistant_messages"
}

# ============================================================================
# 会話IDを取得（ファイル名から）
# ============================================================================
get_conversation_id() {
    local jsonl_file="$1"
    basename "$jsonl_file" .jsonl
}

# ============================================================================
# メイン処理
# ============================================================================
main() {
    local action="${1:-parse}"
    local file="${2:-}"

    case "$action" in
        find)
            # 最新の会話ファイルを検索
            find_conversation_file
            ;;
        parse)
            # 会話履歴を解析
            if [ -z "$file" ]; then
                file=$(find_conversation_file)
            fi
            parse_conversation "$file"
            ;;
        stats)
            # 統計情報を取得
            if [ -z "$file" ]; then
                file=$(find_conversation_file)
            fi
            get_conversation_stats "$file"
            ;;
        id)
            # 会話IDを取得
            if [ -z "$file" ]; then
                file=$(find_conversation_file)
            fi
            get_conversation_id "$file"
            ;;
        *)
            log_error "Usage: $0 {find|parse|stats|id} [file]"
            exit 1
            ;;
    esac
}

# スクリプトが直接実行された場合のみmainを呼ぶ
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    main "$@"
fi

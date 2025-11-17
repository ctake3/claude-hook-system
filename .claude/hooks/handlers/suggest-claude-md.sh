#!/bin/bash

# ============================================================================
# suggest-claude-md.sh - CLAUDE.mdへの自動提案ハンドラー
# ============================================================================
# 会話履歴を分析して、CLAUDE.mdに追加すべき内容を提案します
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
source "$CORE_DIR/terminal-launcher.sh"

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
    LOG_DIR=$(jq -r '."suggest-claude-md"."log_dir" // "/tmp/claude-hooks"' "$CONFIG_FILE")
    MIN_CONVERSATION_LENGTH=$(jq -r '."suggest-claude-md"."min_conversation_length" // 5' "$CONFIG_FILE")
    COMMAND_FILE=$(jq -r '."suggest-claude-md"."command_file" // ".claude/commands/suggest-claude-md.md"' "$CONFIG_FILE")

    # ログディレクトリを作成
    mkdir -p "$LOG_DIR"
}

# ============================================================================
# 会話が分析する価値があるかチェック
# ============================================================================
is_conversation_worth_analyzing() {
    local jsonl_file="$1"

    # メッセージ数をチェック
    local message_count=$(wc -l < "$jsonl_file" | tr -d ' ')

    if [ "$message_count" -lt "$MIN_CONVERSATION_LENGTH" ]; then
        log "Conversation too short ($message_count messages), skipping analysis"
        return 1
    fi

    return 0
}

# ============================================================================
# CLAUDE.md提案を生成
# ============================================================================
generate_suggestion() {
    local trigger="$1"

    log "Generating CLAUDE.md suggestion for trigger: $trigger"

    # 最新の会話ファイルを取得
    local conversation_file=$(find_conversation_file)

    if [ -z "$conversation_file" ]; then
        log_error "Could not find conversation file"
        return 1
    fi

    log "Found conversation file: $conversation_file"

    # 会話が分析する価値があるかチェック
    if ! is_conversation_worth_analyzing "$conversation_file"; then
        return 0
    fi

    # 会話IDとタイムスタンプ
    local conversation_id=$(get_conversation_id "$conversation_file")
    local timestamp=$(date +%Y%m%d-%H%M%S)

    # ログファイル
    local log_file="$LOG_DIR/suggest-claude-md-$conversation_id-$timestamp.log"

    log "Output will be saved to: $log_file"

    # 会話履歴を抽出
    local conversation_text=$(parse_conversation "$conversation_file")

    # スラッシュコマンドが存在するかチェック
    local full_command_path="$PROJECT_ROOT/$COMMAND_FILE"

    if [ ! -f "$full_command_path" ]; then
        log_error "Command file not found: $full_command_path"
        log "Creating default command file..."
        create_default_command_file "$full_command_path"
    fi

    # claude コマンドを構築（会話履歴をプロンプトとして渡す）
    local claude_command="cd '$PROJECT_ROOT' && echo '$conversation_text' | claude --prompt-file '$full_command_path' > '$log_file' 2>&1"

    # ターミナルで実行（macOS/Linux/Windowsに対応）
    log "Launching analysis in new terminal window..."

    launch_terminal_macos "$claude_command" "CLAUDE.md Suggestion - $conversation_id" || \
    launch_terminal_linux "$claude_command" "CLAUDE.md Suggestion - $conversation_id" || \
    launch_terminal_windows "$claude_command" "CLAUDE.md Suggestion - $conversation_id" || {
        log "Could not launch terminal, running in background..."
        run_in_background "$claude_command" "$log_file"
    }

    log "Analysis started. Results will be saved to: $log_file"
}

# ============================================================================
# デフォルトのコマンドファイルを作成
# ============================================================================
create_default_command_file() {
    local file_path="$1"
    local dir_path=$(dirname "$file_path")

    mkdir -p "$dir_path"

    cat > "$file_path" <<'EOF'
# CLAUDE.md提案生成プロンプト

あなたはClaude Codeとの会話履歴を分析し、プロジェクトのCLAUDE.mdに追加すべき内容を提案するアシスタントです。

## 役割

以下の会話履歴から、**今後のAIとの対話で役立つルールや知見**を抽出し、CLAUDE.mdに追記すべき内容として提案してください。

## 分析基準

以下のパターンに該当する場合、提案対象として検討してください：

### 1. プロジェクト独自のルール
- 標準的な実装ではなく、このプロジェクト特有の実装パターンが使われている
- 特定のライブラリやフレームワークの使用が推奨されている
- コーディング規約やディレクトリ構造に関する決まりがある

### 2. 修正指示の繰り返し
- 同じ種類の修正指示が2回以上出現している
- 複数のファイルで類似の修正が行われている
- AIが間違えた実装パターンが繰り返されている

### 3. 関連箇所の統一パターン
- 複数箇所での実装統一が指示されている
- 特定の実装方法への統一が求められている

## 出力フォーマット

提案がある場合は、以下の形式で出力してください：

```markdown
## CLAUDE.mdへの提案

### [カテゴリ名]

[具体的な提案内容]

**理由**: [なぜこの提案が必要か]

**例**:
\`\`\`
[コード例や具体例]
\`\`\`
```

提案がない場合は、「この会話からCLAUDE.mdへの提案はありません」と出力してください。

## 禁止事項

- 会話の要約や説明は不要です。提案内容のみを出力してください
- 一時的な判断や、このセッション限りの内容は除外してください
- すでにCLAUDE.mdに記載されている可能性が高い一般的な内容は避けてください
- 技術的に正確でない内容は提案しないでください

## 会話履歴

以下が分析対象の会話履歴です：
EOF

    log "Created default command file: $file_path"
}

# ============================================================================
# メイン処理
# ============================================================================
main() {
    local trigger="${1:-SessionEnd}"

    log "Starting suggest-claude-md handler"
    log "Trigger: $trigger"

    # 設定を読み込み
    if ! load_config; then
        exit 1
    fi

    # 提案を生成
    generate_suggestion "$trigger"

    log "Handler completed"
}

# スクリプト実行
main "$@"

# Claude Code Hookシステム 使い方ガイド

このドキュメントでは、Claude Code Hookシステムの使い方を説明します。

## 📚 目次

1. [概要](#概要)
2. [インストールと設定](#インストールと設定)
3. [利用可能なハンドラー](#利用可能なハンドラー)
4. [カスタムハンドラーの作成](#カスタムハンドラーの作成)
5. [トラブルシューティング](#トラブルシューティング)

## 概要

Claude Code Hookシステムは、Claude Codeのセッション終了時やコンテキスト圧縮前に自動で処理を実行する仕組みです。

### 主な特徴

- **クロスプラットフォーム対応**: macOS、Linux、Windows で動作
- **プラグイン設計**: 独自のハンドラーを簡単に追加可能
- **無限ループ対策**: Hook内でclaudeを実行しても安全
- **柔軟な設定**: JSONファイルで各ハンドラーを制御

### アーキテクチャ

```
.claude/
├── settings.json          # Hook設定（どのイベントで何を実行するか）
├── hooks/
│   ├── config.json        # 各ハンドラーの詳細設定
│   ├── core/              # コア機能
│   │   ├── hook-runner.sh
│   │   ├── conversation-parser.sh
│   │   └── terminal-launcher.sh
│   └── handlers/          # 具体的な処理
│       ├── suggest-claude-md.sh
│       ├── save-conversation.sh
│       └── custom-handler-template.sh
└── commands/
    └── suggest-claude-md.md
```

## インストールと設定

### 必要な環境

- **Bash**: 4.0以上
- **jq**: JSONパーサー（`brew install jq` でインストール）
- **claude**: Claude Codeコマンド

### 初期設定

すでに必要なファイルは作成されているので、以下の手順で有効化できます：

1. **jqをインストール**（まだの場合）
   ```bash
   # macOS
   brew install jq

   # Linux (Ubuntu/Debian)
   sudo apt-get install jq

   # Linux (RHEL/CentOS)
   sudo yum install jq
   ```

2. **実行権限の確認**
   ```bash
   # すでに設定済みですが、念のため確認
   ls -la .claude/hooks/core/*.sh
   ls -la .claude/hooks/handlers/*.sh
   ```

3. **設定の確認**

   `.claude/settings.json` でHookの有効化を確認：
   ```json
   {
     "hooks": {
       "SessionEnd": [...],
       "PreCompact": [...]
     }
   }
   ```

4. **動作テスト**

   Claude Codeセッションを終了して、Hookが動作することを確認してください。

## 利用可能なハンドラー

### 1. suggest-claude-md

**機能**: 会話履歴を分析して、CLAUDE.mdに追加すべき内容を提案

**トリガー**: SessionEnd, PreCompact

**設定** (`.claude/hooks/config.json`):
```json
{
  "suggest-claude-md": {
    "enabled": true,
    "triggers": ["SessionEnd", "PreCompact"],
    "log_dir": "/tmp/claude-hooks",
    "min_conversation_length": 5,
    "command_file": ".claude/commands/suggest-claude-md.md"
  }
}
```

**カスタマイズ可能な項目**:
- `enabled`: ハンドラーの有効/無効
- `triggers`: 実行するトリガー（SessionEnd, PreCompact）
- `log_dir`: 提案結果の保存先
- `min_conversation_length`: 分析対象とする最小メッセージ数
- `command_file`: 分析プロンプトのファイルパス

**使い方**:
1. 通常通りClaude Codeで作業
2. セッション終了時に自動で会話が分析される
3. ターミナルが開いて分析が実行される
4. 結果は `log_dir` に保存される

**結果の確認**:
```bash
# 最新の提案を確認
ls -lt /tmp/claude-hooks/suggest-claude-md-*.log | head -1
cat $(ls -t /tmp/claude-hooks/suggest-claude-md-*.log | head -1)
```

### 2. save-conversation

**機能**: セッション終了時に会話履歴を自動保存

**トリガー**: SessionEnd

**設定** (`.claude/hooks/config.json`):
```json
{
  "save-conversation": {
    "enabled": true,
    "triggers": ["SessionEnd"],
    "save_dir": ".claude/conversations",
    "format": "markdown",
    "include_stats": true
  }
}
```

**カスタマイズ可能な項目**:
- `enabled`: ハンドラーの有効/無効
- `save_dir`: 保存先ディレクトリ（プロジェクトルートからの相対パス）
- `format`: 保存形式（markdown, text, json）
- `include_stats`: 統計情報を含めるかどうか

**保存される場所**:
```
.claude/conversations/
└── conversation-20250117-143025-abc123.md
```

**使い方**:
1. 通常通りClaude Codeで作業
2. セッション終了時に自動で会話が保存される
3. `.claude/conversations/` ディレクトリに保存される

## カスタムハンドラーの作成

独自のHook処理を追加する手順を説明します。

### ステップ1: テンプレートをコピー

```bash
cp .claude/hooks/handlers/custom-handler-template.sh .claude/hooks/handlers/my-handler.sh
chmod +x .claude/hooks/handlers/my-handler.sh
```

### ステップ2: ハンドラーをカスタマイズ

`my-handler.sh` を編集：

```bash
# ハンドラー名を変更
HANDLER_NAME="my-handler"
HANDLER_DESCRIPTION="私のカスタムハンドラー"

# run_handler関数を実装
run_handler() {
    local trigger="$1"

    # ここにカスタム処理を記述
    log "Running my custom handler!"

    # 例: 会話履歴を取得
    local conversation_file=$(find_conversation_file)
    local conversation_text=$(parse_conversation "$conversation_file")

    # 例: 外部コマンドに渡す
    echo "$conversation_text" | your_command
}
```

### ステップ3: config.jsonに設定を追加

`.claude/hooks/config.json`:
```json
{
  "my-handler": {
    "enabled": true,
    "triggers": ["SessionEnd"],
    "description": "私のカスタムハンドラー",
    "custom_option": "value"
  }
}
```

### ステップ4: settings.jsonに登録

`.claude/settings.json`:
```json
{
  "hooks": {
    "SessionEnd": [
      {
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/core/hook-runner.sh",
            "args": ["SessionEnd", "my-handler"]
          }
        ]
      }
    ]
  }
}
```

### ステップ5: テスト

```bash
# 直接実行してテスト
.claude/hooks/handlers/my-handler.sh SessionEnd

# または hook-runner経由で実行
.claude/hooks/core/hook-runner.sh SessionEnd my-handler
```

## トラブルシューティング

### Hookが実行されない

**確認事項**:
1. `settings.json` にHookが登録されているか
   ```bash
   cat .claude/settings.json
   ```

2. `config.json` でハンドラーが有効になっているか
   ```bash
   jq '.["your-handler"].enabled' .claude/hooks/config.json
   ```

3. スクリプトに実行権限があるか
   ```bash
   ls -l .claude/hooks/core/*.sh
   ls -l .claude/hooks/handlers/*.sh
   ```

4. jqがインストールされているか
   ```bash
   which jq
   ```

### 無限ループが発生する

環境変数 `CLAUDE_HOOK_RUNNING` が正しく設定されているか確認：

```bash
# Hook内で確認
echo "CLAUDE_HOOK_RUNNING=$CLAUDE_HOOK_RUNNING"
```

`hook-runner.sh` が無限ループ対策を実行しているか確認：
```bash
grep -A5 "prevent_infinite_loop" .claude/hooks/core/hook-runner.sh
```

### 会話履歴が見つからない

**確認事項**:
1. Claude Codeのデータディレクトリが正しいか
   ```bash
   # macOS
   ls "$HOME/Library/Application Support/Claude/claude_desktop_config"

   # Linux
   ls "$HOME/.config/Claude"
   ```

2. JSONLファイルが存在するか
   ```bash
   find "$HOME/Library/Application Support/Claude" -name "*.jsonl"
   ```

### ターミナルが開かない

OSに応じたターミナルがインストールされているか確認：

```bash
# macOS
osascript -e 'tell application "Terminal" to do script "echo test"'

# Linux
which gnome-terminal || which xterm || which konsole
```

### パーミッションエラー

すべてのスクリプトに実行権限を付与：

```bash
chmod +x .claude/hooks/core/*.sh
chmod +x .claude/hooks/handlers/*.sh
```

### デバッグモード

各スクリプトの冒頭に `-x` を追加してデバッグ出力を有効化：

```bash
#!/bin/bash
set -euxo pipefail  # -x を追加
```

## よくある質問

### Q: Hookを一時的に無効にするには？

A: `config.json` で `enabled: false` に設定：
```json
{
  "suggest-claude-md": {
    "enabled": false
  }
}
```

### Q: 複数のハンドラーを同時に実行できる？

A: はい、`settings.json` の `hooks` 配列に複数登録できます：
```json
{
  "hooks": {
    "SessionEnd": [
      {
        "hooks": [
          {"type": "command", "command": "...", "args": ["SessionEnd", "handler1"]},
          {"type": "command", "command": "...", "args": ["SessionEnd", "handler2"]}
        ]
      }
    ]
  }
}
```

### Q: ログファイルはどこに保存される？

A: `config.json` の各ハンドラー設定で指定されています：
- `suggest-claude-md`: `/tmp/claude-hooks/suggest-claude-md-*.log`
- `save-conversation`: `.claude/conversations/conversation-*.md`

### Q: Windows (WSL) で動作する？

A: はい、WSL環境で動作します。ただし、ターミナル起動は環境に応じて調整が必要な場合があります。

## 参考リンク

- [元記事1: チームでCLAUDE.mdを育てる仕組み](https://zenn.dev/appbrew/articles/7eb12fff5738f4)
- [元記事2: Hook機能を使ったCLAUDE.md自動更新](https://zenn.dev/appbrew/articles/e2f38677f6a0ce)

## サポート

問題が解決しない場合は、以下を確認してください：

1. スクリプトのログ出力
2. `config.json` と `settings.json` の設定
3. 実行権限
4. 依存ツール（jq、claude）のインストール状況

---

このHookシステムにより、Claude Codeとの作業がより効率的になることを願っています！

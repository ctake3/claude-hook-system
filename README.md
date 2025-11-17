# Claude Hook System

Claude Codeのセッション終了時に自動で会話履歴を分析し、CLAUDE.mdへの改善提案を生成するHookシステムです。

## 🌟 特徴

- **自動分析**: セッション終了時やコンテキスト圧縮前に会話履歴を自動分析
- **改善提案生成**: プロジェクト固有のルールやパターンを抽出してCLAUDE.mdへの追記内容を提案
- **会話履歴保存**: セッションの会話を自動的にマークダウン形式で保存
- **クロスプラットフォーム**: macOS、Linux、Windowsで動作
- **無限ループ対策**: Hook内でclaudeを実行しても安全
- **プラグイン設計**: カスタムハンドラーを簡単に追加可能

## 📋 必要環境

- **Bash**: 4.0以上
- **jq**: JSONパーサー
- **claude**: Claude Codeコマンド

## 🚀 クイックスタート

### 1. jqのインストール

```bash
# macOS
brew install jq

# Linux (Ubuntu/Debian)
sudo apt-get install jq

# Linux (RHEL/CentOS)
sudo yum install jq
```

### 2. リポジトリのクローン

```bash
git clone https://github.com/ctake3/claude-hook-system.git
cd claude-hook-system
```

### 3. プロジェクトへの配置

```bash
# 既存のプロジェクトの.claudeディレクトリにコピー
cp -r .claude/* /path/to/your/project/.claude/

# または、このプロジェクト自体をテンプレートとして使用
```

### 4. 実行権限の付与

```bash
chmod +x .claude/hooks/core/*.sh
chmod +x .claude/hooks/handlers/*.sh
```

### 5. 動作確認

Claude Codeでセッションを開始して終了すると、自動的にHookが実行されます。

## 📁 プロジェクト構造

```
.claude/
├── CLAUDE.md              # Claude Code用の設定ファイル
├── settings.json          # Hook設定（どのイベントで何を実行するか）
├── hooks/
│   ├── config.json        # 各ハンドラーの詳細設定
│   ├── core/              # コア機能
│   │   ├── hook-runner.sh           # Hookランナー
│   │   ├── conversation-parser.sh   # 会話履歴パーサー
│   │   └── terminal-launcher.sh     # ターミナル起動
│   └── handlers/          # 具体的な処理
│       ├── suggest-claude-md.sh     # CLAUDE.md提案生成
│       ├── save-conversation.sh     # 会話履歴保存
│       └── custom-handler-template.sh  # カスタムハンドラーのテンプレート
├── commands/
│   └── suggest-claude-md.md         # 分析プロンプト
└── agents/               # サブエージェント定義
    ├── code-reviewer.md
    ├── test-runner.md
    └── ...
```

## 🔧 利用可能なハンドラー

### suggest-claude-md

会話履歴を分析して、CLAUDE.mdに追加すべき内容を提案します。

**トリガー**: SessionEnd, PreCompact

**設定例**:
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

**提案結果の確認**:
```bash
cat $(ls -t /tmp/claude-hooks/suggest-claude-md-*.log | head -1)
```

### save-conversation

セッション終了時に会話履歴を自動保存します。

**トリガー**: SessionEnd

**保存先**: `.claude/conversations/conversation-YYYYMMDD-HHMMSS-xxxxx.md`

## ✨ カスタムハンドラーの作成

### 1. テンプレートをコピー

```bash
cp .claude/hooks/handlers/custom-handler-template.sh .claude/hooks/handlers/my-handler.sh
chmod +x .claude/hooks/handlers/my-handler.sh
```

### 2. ハンドラーをカスタマイズ

```bash
# ハンドラー名を変更
HANDLER_NAME="my-handler"
HANDLER_DESCRIPTION="私のカスタムハンドラー"

# run_handler関数を実装
run_handler() {
    local trigger="$1"

    # カスタム処理を記述
    log "Running my custom handler!"

    # 会話履歴を取得
    local conversation_file=$(find_conversation_file)
    local conversation_text=$(parse_conversation "$conversation_file")

    # 独自の処理
    echo "$conversation_text" | your_command
}
```

### 3. config.jsonに設定を追加

```json
{
  "my-handler": {
    "enabled": true,
    "triggers": ["SessionEnd"],
    "description": "私のカスタムハンドラー"
  }
}
```

### 4. settings.jsonに登録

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

## 🎯 使い方

### 基本的な使い方

1. Claude Codeで通常通り作業
2. セッション終了時に自動で会話が分析される
3. 新しいターミナルウィンドウで分析が実行される
4. 結果は `/tmp/claude-hooks/` に保存される

### ハンドラーの有効/無効切り替え

```bash
# config.jsonを編集
vim .claude/hooks/config.json

# enabled を false に設定
{
  "suggest-claude-md": {
    "enabled": false
  }
}
```

## 🐛 トラブルシューティング

### Hookが実行されない

1. `settings.json` にHookが登録されているか確認
2. `config.json` でハンドラーが有効になっているか確認
3. スクリプトに実行権限があるか確認
4. jqがインストールされているか確認

### 会話履歴が見つからない

Claude Codeのデータディレクトリを確認：

```bash
# macOS
ls "$HOME/Library/Application Support/Claude/claude_desktop_config"

# Linux
ls "$HOME/.config/Claude"
```

### デバッグモード

各スクリプトの冒頭に `-x` を追加：

```bash
#!/bin/bash
set -euxo pipefail  # -x を追加
```

## 📚 詳細ドキュメント

詳しい使い方は [HOOKS_GUIDE.md](./HOOKS_GUIDE.md) を参照してください。

## 🤝 コントリビューション

プルリクエストを歓迎します！

1. このリポジトリをフォーク
2. 機能ブランチを作成 (`git checkout -b feature/amazing-feature`)
3. 変更をコミット (`git commit -m 'Add some amazing feature'`)
4. ブランチにプッシュ (`git push origin feature/amazing-feature`)
5. プルリクエストを作成

## 📝 ライセンス

MIT License

## 🙏 参考

- [チームでCLAUDE.mdを育てる仕組み](https://zenn.dev/appbrew/articles/7eb12fff5738f4)
- [Hook機能を使ったCLAUDE.md自動更新](https://zenn.dev/appbrew/articles/e2f38677f6a0ce)

## 📧 サポート

問題や質問がある場合は、[Issues](https://github.com/ctake3/claude-hook-system/issues)で報告してください。

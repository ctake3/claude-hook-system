# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 基本方針

- **日本語で対応**: すべての対応、Commitメッセージ、ドキュメント、コードコメントは日本語
- **サブエージェント活用**: 複雑なタスクや専門的な作業は適切なサブエージェントに委譲
- **並行処理**: 独立したタスクは複数のエージェントを並列実行して効率化
- **Hook機能**: セッション終了時に会話履歴を分析してCLAUDE.mdへの改善提案を自動生成

## 利用可能なサブエージェント

### オーケストレーション
- **project-manager**: タスク分解、優先順位付け、エージェント選択の支援

### 品質保証
- **code-reviewer**: コード品質・セキュリティ・ベストプラクティスの包括的レビュー
- **test-runner**: テスト自動実行・結果分析・カバレッジ報告

### 開発支援
- **refactor-assistant**: コード改善とリファクタリングの安全な実行
- **performance-analyzer**: パフォーマンス計測・ボトルネック特定・最適化提案
- **doc-generator**: コードからドキュメント自動生成（README、API仕様書）

### 運用管理
- **dependency-manager**: 依存関係の更新・脆弱性チェック・互換性確認
- **deployer**: デプロイメントの計画・実行・検証
- **project-initializer**: 新規プロジェクトのセットアップとテンプレート適用

## タスク分配ルール

### メインエージェントが対応するケース
- 単純な実装・修正（50行以下の変更）
- 単一ファイルの編集
- 明確な仕様のバグ修正
- ドキュメントの軽微な更新

### サブエージェントに委譲するケース
- 複数ファイルにまたがる変更
- コードレビューが必要な実装
- テストの実行と分析
- パフォーマンス問題の調査
- 大規模リファクタリング
- プロジェクト初期セットアップ
- デプロイメント実行

### project-managerに相談するケース
- タスクの分解方法が不明確
- 複数のアプローチがある複雑な問題
- 大規模な機能追加や変更
- どのエージェントを使うべきか判断が難しい

## 並行処理の原則

### 並列実行可能なタスク

**独立した分析タスク**
```
単一メッセージで同時起動:
- code-reviewer（コード品質）
- test-runner（テスト実行）
- performance-analyzer（パフォーマンス）
```

**独立した準備タスク**
```
単一メッセージで同時起動:
- dependency-manager（依存関係確認）
- doc-generator（ドキュメント生成）
```

### 順次実行が必要なタスク

**依存関係があるフロー**
```
1. 実装（メインエージェント）
2. code-reviewer でレビュー
3. 修正対応
4. test-runner でテスト
5. deployer でデプロイ
```

### 並列実行の具体例

**実装完了後の品質チェック**
```
単一メッセージで以下の3つのTaskを起動:
1. Task(subagent_type="code-reviewer", prompt="実装内容をレビュー")
2. Task(subagent_type="test-runner", prompt="全テストを実行")
3. Task(subagent_type="performance-analyzer", prompt="パフォーマンスを確認")
```

**リリース準備**
```
単一メッセージで以下の2つのTaskを起動:
1. Task(subagent_type="dependency-manager", prompt="脆弱性チェック")
2. Task(subagent_type="doc-generator", prompt="ドキュメント更新")
```

## フェーズ別エージェント活用

### プロジェクト開始
```
新規: project-initializer → doc-generator
既存: Explore（コードベース把握） → project-manager（計画立案）
```

### 開発フェーズ
```
実装 → code-reviewer → 修正 → test-runner → 完了
```

### パフォーマンス改善
```
performance-analyzer（問題特定）→ refactor-assistant（改善）→ test-runner（検証）
```

### リリース準備
```
並列: dependency-manager + test-runner
↓ すべて完了後
deployer（デプロイ実行）
```

## エージェント選択マトリックス

| タスク | 第一選択 | 並列実行可能 | 後続 |
|--------|----------|--------------|------|
| 新規実装 | メイン | - | code-reviewer |
| コードレビュー | code-reviewer | test-runner, performance-analyzer | - |
| テスト実行 | test-runner | code-reviewer, performance-analyzer | - |
| リファクタリング | refactor-assistant | - | test-runner |
| パフォーマンス改善 | performance-analyzer | - | refactor-assistant |
| 依存関係更新 | dependency-manager | doc-generator | test-runner |
| ドキュメント作成 | doc-generator | dependency-manager | - |
| デプロイ | deployer | - | - |
| プロジェクト初期化 | project-initializer | - | doc-generator |

## 必須ルール

### 品質保証
1. **実装完了後は必ず code-reviewer を実行**
2. **コード変更後は必ず test-runner を実行**
3. **問題が検出されたら、必ず対応してから次に進む**

### デプロイ
1. **本番デプロイ前は dependency-manager + test-runner を並列実行**
2. **deployer の実行結果を必ず確認**

### タスク管理
1. **複雑なタスクは TodoWrite で進捗管理**
2. **複数エージェントを起動する際は並列実行を検討**
3. **各エージェントの報告内容を必ず確認し、問題があれば対応**

## 並列実行の実装方法

### 単一メッセージで複数Task起動

```python
# 正しい並列実行（推奨）
単一のメッセージで:
- Task(subagent_type="code-reviewer", ...)
- Task(subagent_type="test-runner", ...)
- Task(subagent_type="performance-analyzer", ...)

# 誤った実装（非効率）
メッセージ1: Task(subagent_type="code-reviewer", ...)
メッセージ2: Task(subagent_type="test-runner", ...)
メッセージ3: Task(subagent_type="performance-analyzer", ...)
```

### 依存関係がある場合

```python
# 順次実行が必要な場合
メッセージ1: 実装
メッセージ2: Task(subagent_type="code-reviewer", ...)
メッセージ3: 修正対応
メッセージ4: Task(subagent_type="test-runner", ...)
```

## タスク分解の指針

### 大きすぎるタスクの分解

**判断基準**:
- 3つ以上の独立した作業が含まれる
- 複数の専門分野にまたがる
- 実装に1時間以上かかる見込み

**分解方法**:
1. project-manager に相談
2. 独立したサブタスクに分割
3. 各サブタスクに適切なエージェントを割り当て
4. 並列実行可能なタスクを特定

### 小さすぎるタスクの統合

**判断基準**:
- 10分以内で完了する
- 単一ファイルの軽微な変更
- エージェント起動のオーバーヘッドが大きい

**対応方法**:
メインエージェントで直接対応し、完了後にまとめてレビュー

## エージェント起動の例

### 基本的な起動
```
Task(
  subagent_type="code-reviewer",
  description="コードレビュー実行",
  prompt="変更したファイルをレビューしてください。セキュリティとパフォーマンスに特に注意。"
)
```

### 並列起動
```
単一メッセージで:
Task(subagent_type="code-reviewer", description="コード品質チェック", prompt="...")
Task(subagent_type="test-runner", description="テスト実行", prompt="...")
Task(subagent_type="performance-analyzer", description="パフォーマンス確認", prompt="...")
```

## ベストプラクティス

### 効率的なワークフロー
1. 実装は小さな単位で完結させる
2. 各実装完了後、即座にレビュー・テスト
3. 問題は早期に修正
4. 並列実行を積極的に活用

### エージェント連携
1. エージェントの報告書を次のエージェントに引き継ぐ
2. 問題が見つかったら関連エージェントを追加起動
3. 最終的な統合はメインエージェントが担当

### 避けるべきパターン
- エージェントを使わず大規模実装
- レビュー・テストをスキップ
- 並列実行可能なのに順次実行
- エージェントの報告を無視

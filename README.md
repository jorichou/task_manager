# 課題管理アプリ

学習・資格試験・院試などの目標とタスクをローカルで管理する Flutter アプリです。

## 動作環境

| 項目 | 内容 |
|------|------|
| OS | Windows 10 (21H2 以降) / Windows 11 |
| Flutter | 3.x stable |
| Dart | 3.x |

## セットアップ

### 1. Flutter のインストール

https://docs.flutter.dev/get-started/install/windows/desktop を参考に Flutter SDK をインストールしてください。

```
flutter doctor
```

`Windows (desktop)` にチェックが入っていることを確認してください。

### 2. 依存パッケージのインストール

```bash
cd task_manager
flutter pub get
```

### 3. Windows デスクトップビルドを有効化

```bash
flutter config --enable-windows-desktop
```

### 4. 起動

```bash
flutter run -d windows
```

## プロジェクト構成

```
lib/
├── main.dart                   # エントリポイント
├── app.dart                    # MaterialApp / テーマ定義
├── models/                     # データクラス
│   ├── goal.dart               # 目標モデル
│   └── task.dart               # タスクモデル（TaskType / TaskStatus / Priority 列挙型含む）
├── repositories/               # DB アクセス層
│   ├── goal_repository.dart
│   └── task_repository.dart
├── services/                   # ビジネスロジック・外部連携
│   ├── goal_service.dart
│   ├── task_service.dart
│   ├── google_calendar_service.dart
│   ├── secure_token_storage.dart
│   └── export_service.dart
├── providers/
│   └── providers.dart          # Riverpod プロバイダー全定義
├── screens/                    # 画面ウィジェット
│   ├── main_screen.dart        # SCR-01 メイン画面（2カラム / 1カラム レスポンシブ）
│   ├── goal_edit_screen.dart   # SCR-02 目標作成・編集
│   ├── task_edit_screen.dart   # SCR-03 タスク作成・編集
│   ├── calendar_view_screen.dart  # SCR-04 カレンダービュー
│   ├── gantt_view_screen.dart     # SCR-05 ガントチャート
│   ├── calendar_picker_screen.dart # SCR-06 カレンダー選択
│   └── settings_screen.dart    # SCR-07 設定
├── widgets/
│   └── priority_badge.dart     # 優先度バッジウィジェット
└── utils/
    ├── database_helper.dart    # SQLite 初期化
    ├── date_utils.dart         # 日付ユーティリティ
    ├── validators.dart         # 入力バリデーション
    └── color_utils.dart        # 色変換ユーティリティ
```

## Google カレンダー連携の設定

タスクを Google カレンダーに追加する機能を使うには、Google Cloud Console での設定が必要です。

1. [Google Cloud Console](https://console.cloud.google.com/) でプロジェクトを作成
2. **Google Calendar API** を有効化
3. **OAuth 2.0 クライアント ID** を作成（アプリケーションの種類: デスクトップアプリ）
4. ダウンロードした `client_secret.json` を `assets/` に配置
5. `pubspec.yaml` の `assets` セクションに追記:

```yaml
flutter:
  assets:
    - assets/client_secret.json
```

> **Phase 2（スマホ版）** では Redirect URI にカスタム URL スキームを追加登録してください。

## データの保存場所

| プラットフォーム | DB ファイル |
|-----------------|------------|
| Windows | `%APPDATA%\task_manager\task_manager.db` |
| iOS | アプリサンドボックス内 |
| Android | 内部ストレージ |

## エクスポート

設定画面から CSV / JSON 形式でエクスポートできます。

## Phase 2（スマホ版）への移行

`specification_v3.md` の「7-4. Phase 2 移行時の対応チェックリスト」を参照してください。

主な追加作業:
- `flutter_local_notifications` による通知実装
- Google OAuth の Redirect URI をモバイル向けに追加登録
- `share_plus` による OS シェア連携
- 端末間データ同期方式の設計

## 技術スタック

| 項目 | 採用技術 |
|------|----------|
| UI フレームワーク | Flutter 3.x |
| 言語 | Dart 3.x |
| 状態管理 | Riverpod 2.x |
| ローカル DB | SQLite (sqflite) |
| Google 認証 | google_sign_in |
| Google カレンダー | googleapis (Calendar v3) |
| 認証トークン管理 | flutter_secure_storage |
| エクスポート | file_picker + csv |

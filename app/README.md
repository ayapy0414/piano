# KidsPianoGame(ステップ1の試作)

`docs/design.md` のステップ1(わが家版)を、仮の絵で動かすための SwiftUI のコード。

## できること
- **メニュー(妖精の家)**:ピアノ=ひく、クローゼット=おしゃれする(仮の画面)、カセット=おぼえる(親の確認のあと打ち込み)
- **ひく**:曲を選ぶ → 指の位置合わせ(ドレミファソ)→ 声の返事 → ビートで 1・2・3・4 → まってくれるモードで演奏 → お星さま
  - 止まったら 2秒/4秒/6秒/8秒 で、音符が跳ねる → 音名を言う → 指が光る → 音を聞かせる
  - 2回続けて間違えたら指を光らせる
- **おぼえる**:電子ピアノで弾くと、選んだ長さで音符が入る。ためしに聞く、1つ消す、保存
- 最初から3曲入っている(ドレミファソ、メリーさんのひつじ、ちょうちょう。メロディーだけ)

## 仮のもの
- 妖精、部屋、ピアノなどの絵は図形で描いた仮の絵
- 妖精の声は端末の読み上げ機能
- ピアノの音色は AVAudioUnitSampler の標準の音(SoundFont 未設定)
- ト音記号は「みぎて」という文字で代用

## Xcode への入れ方
1. Xcode のプロジェクト(`~/Developer/KidsPianoGame`)を開く
2. テンプレートで作られた `KidsPianoGameApp.swift` と `ContentView.swift` を削除する(「Move to Trash」)
   - このフォルダの `KidsPianoGameApp.swift` に `@main` があるため、2つあるとビルドできない
3. このリポジトリの `app/KidsPianoGame/` フォルダの中身を、Xcode の左側のプロジェクト一覧にドラッグする
   - 「Copy items if needed」にチェック、「Create groups」を選ぶ、ターゲット `KidsPianoGame` にチェック
4. ターゲットの設定
   - **General → Minimum Deployments**:iOS 17.0 以上
   - **General → Supported Destinations**:iPad(iPhone は外してよい)
   - **General → Deployment Info → iPad Orientation**:Landscape Left と Landscape Right だけにする
   - **Info** タブで項目を追加:`Privacy - Microphone Usage Description` = 「ようせいへの おへんじ(こえ)を きくために マイクを つかいます。ろくおんは しません。」
5. iPad の実機かシミュレーターを選んで実行する

## 画像を差し替えるとき
アセットカタログ(`Assets.xcassets`)に次の名前で画像を入れると、仮の絵の代わりに表示される。
| 名前 | 使う場所 |
|---|---|
| `kira` | 右手の妖精(きらちゃん) |
| `moko` | もこちゃん |
| `menu_bg` | メニューと曲選びの背景(妖精の家) |

`img` フォルダの Gemini の試作画像を、背景を透明にしてから入れるのがおすすめ(妖精は正方形くらいで、透明な背景)。

## 電子ピアノのつなぎ方
- USB:iPad の USB-C(または Lightning の USB カメラアダプタ)と電子ピアノの USB 端子をつなぐ
- 画面の右上の鍵盤ボタンで、テスト用の画面の鍵盤を出し入れできる。電子ピアノが見つからないときは自動で出る
- シミュレーターでは、テスト用の画面の鍵盤で確認する

## ビルドで困ったら
- このコードは Mac 以外の環境で書いたため、まだ一度もビルドしていない。エラーが出たら、エラーの文をそのまま伝えてもらえれば直す
- Swift の並行処理(concurrency)の警告やエラーが多い場合:ターゲットの Build Settings で
  - `Swift Language Version` を Swift 5 にする
  - `Default Actor Isolation` がある場合は `nonisolated` にする
- 声の返事が反応しにくい/反応しすぎる:`Practice/PracticeSession.swift` の `voiceThreshold`(今は 0.03)を調整する

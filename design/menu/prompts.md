# メニュー画面(妖精の家)の画像生成プロンプト

Gemini アプリに貼って使う。設計は `docs/design.md` の「1.1 メニュー画面」を参照。

## ① イメージ確認用(妖精も入った完成図)

```
Cartoon-style illustration of a cozy fairy house interior for a children's piano learning app menu screen. iPad landscape, 4:3 aspect ratio.

The room is inside a big hollow tree stump, round and cozy, with curved wooden walls, a round window letting in warm sunlight, small mushrooms, flowers, ivy, fairy lights and tiny musical note decorations.

Three large objects stand clearly separated across the room, each easy to recognize at a glance:
- Left: a cute pastel wardrobe/closet with heart and ribbon details, doors slightly open showing tiny dresses inside.
- Center (largest, the main focus): a small pastel pink upright piano with rounded corners, sheet music on the stand, a sparkle on top.
- Right, slightly smaller and near the edge: a retro cassette tape player (boombox) in mint green with a big cassette tape, decorated with stickers.

Two tiny fairy girls in the room: a fox-eared fairy girl in yellow sitting on top of the piano, and a small bear-eared fairy girl in light green waving near the wardrobe. Both have small translucent wings, chibi proportions (about 2 heads tall), big sparkly eyes.

Style: bold soft outlines, flat colors with gentle shading, pastel palette (pink, mint, lavender, butter yellow, warm wood brown), playful and warm, for girls aged 3 to 5. Clean composition with empty space below each object for labels. No text, no letters, no logos.
```

## ② アプリで使う背景(妖精なし)

①の「Two tiny fairy girls …」の段落を、次の1文に差し替える。

```
No characters in the scene; the room is empty and ready for characters to be added later.
```

## 日本語版(参考)

```
子ども向けピアノ練習アプリのメニュー画面に使う、カートゥーン調の「妖精の家」の部屋のイラスト。iPadの横長、4:3。
大きな木の切り株の中にある、まるくて居心地のいい部屋。丸窓から暖かい光、小さなきのこや花、つる草、豆電球、音符の飾り。
部屋の中に大きな物を3つ、離して置く:左にリボンとハートの付いたパステルのクローゼット(扉が少し開いて小さなドレスが見える)、中央にいちばん大きく、角の丸いパステルピンクのアップライトピアノ(譜面台に楽譜)、右端に少し小さめのミントグリーンのラジカセとカセットテープ(シールで飾ってある)。
太めのやわらかい線、パステル色、やさしい陰影。3〜5歳の女の子向けの、かわいくて明るい雰囲気。それぞれの物の下に文字を置ける余白を空ける。文字やロゴは入れない。
```

## 生成のコツ

- 文字は入れない。ボタン名(ひく、おしゃれする、おぼえる)はアプリ側で重ねる
- 配置がずれたら「ピアノを中央に、クローゼットを左に、ラジカセを右端に」と追加で頼む
- 気に入った1枚ができたら、同じ会話で「この絵の雰囲気のまま、妖精なしの版を作って」と頼むと、背景の絵柄がそろいやすい

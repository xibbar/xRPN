# xRPN 1.0 掲載案

iPhone・iPad向け、無料、広告なし。Bundle ID は `net.xibbar.xRPN`。旧登録とは別の新規アプリとして準備する。

## 日本語

**アプリ名**　xRPN

**サブタイトル**　数値を並べ替えて計算できる逆ポーランド記法電卓

**キーワード**　RPN,電卓,逆ポーランド記法,スタック,四則演算,計算履歴,消費税,坪,平方メートル,面積換算

**説明文**

10から3を引くなら、10 → ENTER → 3 → −。xRPNは、数値を先に入力してから演算する電卓です。

途中の答えは画面上のスタックに残ります。計算の順番を変えたくなったら、数値を長押しして上下にドラッグ。使い終わった数値は左にスワイプして削除できます。

・数値をタップして、表示用に丸める前の値をコピー
・直前の1操作を取り消し
・直近100件の計算履歴から結果を再利用
・アプリを閉じても入力途中から再開
・坪換算係数、消費税率、小数の表示桁数を設定
・日本語と英語、ライトモードとダークモードに対応

広告やアカウント登録はありません。オフラインで計算できます。

## English

**Name**  xRPN

**Subtitle**  RPN calculator with history

**Keywords**  postfix,stack,reverse,polish,notation,tax,tsubo,area,arithmetic,offline,undo

**Description**

To subtract 3 from 10, tap 10 → ENTER → 3 → −. In xRPN, the numbers come first and the operator comes last.

Keep intermediate results in view. Drag a stack row to change the order, swipe left to remove it, or tap a value to copy it before rounding.

• Undo your last action.
• Reuse results from your last 100 calculations.
• Resume an unfinished calculation after closing the app.
• Set the tax rate, square meters per tsubo and decimal places.
• Use English or Japanese in light or dark mode.

Free to use, with no ads or account required. Calculations work offline.

## スクリーンショット撮影案

実際の画面で日英それぞれ撮影する。撮影にはテスト用データを使用する。

1. 「途中の答えを並べて計算」 / “Keep results in view” — 8 ENTER 3 ENTER 5 の入力中
2. 「履歴からもう一度」 / “Reuse a result” — 10 − 3、5 × 5、100 × 1.1 の履歴
3. 「坪と税をワンタッチで入力」 / “Enter conversion factors” — 設定画面の初期値
4. 「広い画面で計算」 / “Room for your stack” — iPad横向きの左右分割

## 公開前の確認

- GitHub Pages は gh-pages ブランチから公開。サポート https://xibbar.github.io/xRPN/ とプライバシーポリシー https://xibbar.github.io/xRPN/privacy.html を登録する。
- 旧登録での名称とSKUの使用状況、新しいBundle IDと署名チームを確認する。
- TestFlightで履歴の復元、削除、コピー、表示言語、iPad回転、設定内のプライバシーポリシーを確認する。

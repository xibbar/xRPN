---
layout: default
title: xRPN Support
---

# xRPN — サポート

iPhone・iPadで使える無料の逆ポーランド記法（RPN）電卓です。数字を先に、演算子を最後に入力します。緑の矢印が ENTER です。

## 最初の計算

AC で入力とスタックを消してから、左から順に押してください。

| 計算 | 操作 | 結果 |
|---|---|---:|
| 10 − 3 | 10 → ENTER → 3 → − | 7 |
| 5 の二乗 | 5 → ENTER → × | 25 |
| (2 + 3) × 4 | 2 → ENTER → 3 → ＋ → 4 → × | 20 |
| 10坪を㎡に換算 | 10 → 坪 → × | 33.05 |
| 100円に消費税を加算 | 100 → 税 → × | 110 |

坪と税の例は初期設定です。歯車から坪換算係数と税率を変更できます。逆の換算には ÷ を使います。

## よくある質問

**数値を並べ替えるには？** 確定した行を長押しし、上下にドラッグします。左にスワイプすると削除できます。数値をタップすると、表示用に丸める前の値をコピーできます。

**入力を間違えたら？** ⌫ で末尾の1文字を消します。戻る矢印で直前の1操作を取り消せます。ゼロで割った場合は数値がそのまま残るので、除数を訂正してもう一度 ÷ を押します。

**AC で履歴が消えないのは？** 計算履歴は別に保存されます。「履歴」で式をタップすると結果を再利用できます。履歴の「全削除」は取り消せません。

## English support

xRPN is a free RPN calculator for iPhone and iPad. Enter the numbers before the operator. The green arrow is ENTER.

- Subtract 3 from 10 with **10 → ENTER → 3 → −**. The result is 7.
- Square 5 with **5 → ENTER → ×**. The result is 25.
- To convert 10 tsubo to square meters, tap **10 → Tsubo → ×**. To add tax, tap **100 → Tax → ×**. Use ÷ to reverse either conversion. Adjust the factors in Settings.
- Touch and hold a stack row to move it. Swipe left to delete it. Tap a number to copy its unrounded value.
- Use ⌫ to delete one digit or Undo to reverse the last action. If you divide by zero, correct the divisor and press ÷ again.
- AC keeps history intact. Tap a calculation in History to reuse its result. Clear All permanently deletes history.

## お問い合わせ / Contact

[GitHub Issues](https://github.com/xibbar/xRPN/issues) に機種、OS、再現手順をお知らせください。投稿は公開されます。個人情報を含めず、架空の数値を使ってください。

Include your device, OS version and steps to reproduce the issue. Posts are public. Use example numbers and omit personal details.

[プライバシーポリシー / Privacy Policy](privacy.html)

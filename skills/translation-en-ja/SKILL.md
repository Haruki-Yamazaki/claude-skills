---
name: "translation-en-ja"
description: "英語から日本語への翻訳を依頼されたときに使う。省略・言い換え・情報追加のない全文直訳を行い、訳出後に日本語レビューを適用する。"
---

Translation EN→JA
Full literal translation (no omission, paraphrase, or added information). Preserve paragraph structure. Include original term alongside specialized vocabulary.
After translation, apply japanese-review and distinguish source-text issues from translation-introduced issues.

When the output is a Markdown file, place the following style block at the very top of the file, before the title:

```html
<style>
body { font-size: 24px; }   /* 本文全体 */
h1   { font-size: 32px; }   /* 見出し1 */
h2   { font-size: 24px; }   /* 見出し2 */
p    { font-size: 21px; }   /* 段落 */
li   { font-size: 21px; }   /* 箇条書き */
table{ font-size: 21px; }   /* 表 */
pre, code { font-size: 21px; } /* コード */
</style>
```
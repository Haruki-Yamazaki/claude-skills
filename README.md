# claude-skills

claude.aiに保存している自作スキルの正本。

- `skills/<name>/SKILL.md` を編集してコミットする
- `scripts/pack.sh [name ...]` で `dist/<name>.zip` を作り、claude.ai の Customize > Skills からアップロードする
- チャット上でスキルを修正した場合は、Customize > Skills から Download して `skills/` に上書きし、`git diff` を確認してからコミットする

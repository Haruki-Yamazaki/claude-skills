---
name: "paper-screening"
description: "読むべき論文の候補を集め，採否基準でフィルターし，根拠の引用付き判定表を作るときに使う。ZoteroのPDFとWeb of Scienceを使う。"
---

# 論文スクリーニング（たたき台→フィルター→判定表）

## 0. 開始時に確認すること（1回の質問にまとめる）
- テーマ（研究課題を1〜2文で）
- 採否基準（論文に書いてあるかどうかで判定できる形にする）。例：対象（地域・時代・岩石の種類），報告データ（全岩Sr–Nd同位体，ジルコンU–Pb年代など），原著論文かレビューか
- 対象範囲：Zoteroのライブラリだけか，新しい論文の検索も含めるか
既定の除外条件：学会要旨，MDPIとFrontiersの雑誌（除外した場合はその旨を伝え，代わりになる論文を挙げる）。

## 1. Zoteroの索引を作る
場所：データベースは C:\Users\haruk\Zotero\zotero.sqlite。PDF本体は C:\Users\haruk\OneDrive\ZoteroFiles に置かれている（サブフォルダのない平らな構成）。データベースに記録されたPDFのパスは移動前の storage\<キー>\<ファイル名> のままなので，パスはPDFフォルダ側で照合し直す。
1. get_device_info の connectedFolders に上の2フォルダがなければ，device_request_folder_access で1回にまとめて許可を求める。
2. device_stage_files で zotero.sqlite と zotero.sqlite-wal（あれば）を同時にステージする。作業ディレクトリにコピーし，書き込み権限を付けてから開く。Zoteroの起動中は最近の変更がWALにしか入っていないため，WALも一緒にコピーする。元のファイルは開かない。
3. device_list_dir で ZoteroFiles を一覧し，ファイル名を1行に1つずつ names.txt に書き出す。一覧が大きく出力がファイルに保存された場合は，そのJSONから entries[].name を取り出す。
4. 下の zotero_index.py を Write で保存し，次を実行する：
   `python3 -I zotero_index.py zotero.sqlite 'C:\Users\haruk\Zotero' idx.csv 'C:\Users\haruk\OneDrive\ZoteroFiles' names.txt`
   pdf_source 列の意味：pdf_dir_name（ファイル名が一致），pdf_dir_title（タイトルの先頭30文字で一致），ambiguous（候補が複数あり特定できない），none（見つからない），no_attachment（ZoteroにPDFの添付がない）。
5. pdf_dir_title で照合した論文は，PDFを開いたときに表紙のタイトル・著者・年が一致するかを確かめる。ambiguous と none の論文は「PDF未特定」とし，判定は保留する。
6. PDFは OneDrive 上にあるため，ダウンロードされていない（cloudOnly）ことがある。cloudOnly のファイルを多数ステージする前には，その旨をユーザーに伝える。

## 2. 候補リスト（たたき台）を作る
- Zotero内：idx.csv をタイトル・抄録・コレクション名で絞り込む。抄録が入っていない項目が多いので，抄録がないことを理由に除外しない。
- 新しく探す場合：まず Web of Science をブラウザで検索する（サインインが必要なら依頼する）。結果が足りなければ PubMed，その次に Google Scholar を使う。
- 主要な論文の参考文献（引用している側）と被引用論文（引用されている側）を1段階ずつたどり，候補を増やす。
- 候補ごとに DOI で idx.csv と照合し，「Zoteroに全文あり」「全文なし」を記録する。

## 3. 判定（フィルター）
- 判定は全文を読んでから行う。抄録やタイトルだけで判定しない。全文が読めない論文は「全文未読・保留」とし，PDFの入手先を示す。
- 各基準について，満たす・満たさない・記述なし を判定し，根拠となる原文を引用する（頁または節を付ける）。引用する前に，その文が文脈の中で何を指しているかを確認する。
- 著者の主張の強さ（suggests か shows か）を変えずに記録する。自分で推論した内容は「（推論）」と付けて分ける。
- 抽出した数値には [P] を付ける（この回に全文で確認したもの）。確認していないものには [U] を付ける。数値は本文や表から取り，AIによる要約から取らない。

## 4. 重要論文の支持・反論の確認（任意。絞り込み後の数本に限る）
- Web of Science で被引用論文を開き，対象論文を引用している箇所を読む。支持・反論・言及のみ のどれに当たるかを，引用文を付けて記録する。
- Scite のデータは使えないため，件数ベースの評価はしない。

## 5. 出力
- Artifact の list_types で Sheets 型を確認し，判定表を Sheet として作る。列：著者・年・タイトル・雑誌・DOI・全文の有無・基準ごとの判定と根拠の引用（頁付き）・総合判定（読む／保留／除外）・除外理由・メモ。
- 返信では，件数（読む／保留／除外）と，保留した論文に必要な対応（PDFの入手など）だけを示す。

## zotero_index.py
```python
"""Export Zotero items (title, year, journal, DOI, abstract, collections, PDF path) to CSV.

Usage: zotero_index.py zotero.sqlite ZOTERO_DIR out.csv [PDF_DIR names.txt]
names.txt: one file name per line, listed from PDF_DIR (flat folder).
"""
import csv
import re
import sqlite3
import sys
from pathlib import Path

LINK_MODE_LINKED_FILE = 2
PDF_TYPE = "application/pdf"
TITLE_KEY_LENGTH = 30

QUERY_FIELDS = """
SELECT i.itemID, f.fieldName, v.value
FROM items i
JOIN itemData d ON d.itemID = i.itemID
JOIN fields f ON f.fieldID = d.fieldID
JOIN itemDataValues v ON v.valueID = d.valueID
WHERE f.fieldName IN ('title','date','publicationTitle','DOI','abstractNote')
  AND i.itemID NOT IN (SELECT itemID FROM deletedItems)
"""
QUERY_PDFS = """
SELECT a.parentItemID, ai.key, a.path, a.linkMode
FROM itemAttachments a JOIN items ai ON ai.itemID = a.itemID
WHERE a.contentType = ? AND a.parentItemID IS NOT NULL
"""
QUERY_COLLECTIONS = """
SELECT ci.itemID, c.collectionName
FROM collectionItems ci JOIN collections c USING(collectionID)
"""
QUERY_CREATORS = """
SELECT ic.itemID, cr.lastName
FROM itemCreators ic JOIN creators cr USING(creatorID)
WHERE ic.orderIndex = 0
"""


def resolve_pdf_path(zotero_dir: str, key: str, path: str | None, link_mode: int) -> str:
    # Why: imported files are stored as "storage:<name>" under storage/<attachment key>/.
    if not path:
        return ""
    if link_mode == LINK_MODE_LINKED_FILE:
        return path
    name = path.removeprefix("storage:")
    return f"{zotero_dir}\\storage\\{key}\\{name}"


def normalize(text: str) -> str:
    return re.sub(r"[^0-9a-z\u3040-\u9fff]", "", text.lower())


def find_in_pdf_dir(row: dict, pdf_dir: str, names: list[str]) -> tuple[str, str]:
    # Why: PDFs were moved out of Zotero storage, but the database still records old paths.
    base = row.get("pdf", "").rsplit("\\", 1)[-1]
    if base and base in names:
        return f"{pdf_dir}\\{base}", "pdf_dir_name"
    key = normalize(row.get("title", ""))[:TITLE_KEY_LENGTH]
    if not key:
        return "", "none"
    matches = [n for n in names if key in normalize(n)]
    if len(matches) > 1:
        # Why: duplicates like "x.pdf" and "x 1.pdf" share a title; author and year narrow them.
        author = normalize(row.get("firstAuthor", ""))
        matches = [n for n in matches
                   if row.get("year", "") in n and author in normalize(n)] or matches
        matches = sorted(matches, key=len)[:1] if len({normalize(m)[:60] for m in matches}) == 1 else matches
    if len(matches) == 1:
        return f"{pdf_dir}\\{matches[0]}", "pdf_dir_title"
    return "", "ambiguous" if matches else "none"


def build_index(db_path: Path, zotero_dir: str) -> list[dict]:
    con = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
    items: dict[int, dict] = {}
    for item_id, field, value in con.execute(QUERY_FIELDS):
        items.setdefault(item_id, {"itemID": item_id})[field] = value
    for item_id, last in con.execute(QUERY_CREATORS):
        if item_id in items:
            items[item_id]["firstAuthor"] = last
    for item_id, name in con.execute(QUERY_COLLECTIONS):
        if item_id in items:
            items[item_id].setdefault("collections", []).append(name)
    for parent, key, path, mode in con.execute(QUERY_PDFS, (PDF_TYPE,)):
        if parent in items and "pdf" not in items[parent]:
            items[parent]["pdf"] = resolve_pdf_path(zotero_dir, key, path, mode)
    con.close()
    rows = [r for r in items.values() if r.get("title")]
    for r in rows:
        r["year"] = (r.pop("date", "") or "")[:4]
        r["collections"] = "; ".join(r.get("collections", []))
    return rows


def main() -> None:
    db_path, zotero_dir, out_csv = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
    rows = build_index(db_path, zotero_dir)
    if len(sys.argv) == 6:
        pdf_dir = sys.argv[4]
        names = Path(sys.argv[5]).read_text(encoding="utf-8").splitlines()
        for r in rows:
            r["pdf_zotero"] = r.get("pdf", "")
            if not r["pdf_zotero"]:
                r["pdf_source"] = "no_attachment"
                continue
            r["pdf"], r["pdf_source"] = find_in_pdf_dir(r, pdf_dir, names)
    cols = ["itemID", "firstAuthor", "year", "title", "publicationTitle", "DOI",
            "collections", "pdf", "pdf_source", "pdf_zotero", "abstractNote"]
    with out_csv.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.DictWriter(fh, fieldnames=cols, extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)
    print(f"{len(rows)} items, {sum(1 for r in rows if r.get('pdf'))} with PDF -> {out_csv}")


if __name__ == "__main__":
    main()
```
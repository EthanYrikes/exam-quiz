"""校验 EXAM 多书题库。

用法:
    python tools/validate_books.py
    python tools/validate_books.py assets/books.json

检查书目清单、题库文件、题目字段、重复 id、答案与选项是否匹配。
只读，不修改任何文件；发现问题时以非零状态退出。
"""
from __future__ import annotations

import json
import os
import re
import sys
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_BOOKS = os.path.join(ROOT, "assets", "books.json")
TYPE_NAMES = {"single": "单选", "multi": "多选", "judge": "判断"}
ANSWER_KEYS = set("ABCDEFGH")


def fail(errors: list[str], message: str) -> None:
    errors.append(message)


def load_json(path: str, errors: list[str]):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        fail(errors, f"找不到文件：{path}")
    except json.JSONDecodeError as exc:
        fail(errors, f"JSON 解析失败：{path} 第 {exc.lineno} 行：{exc.msg}")
    return None


def check_question(q: dict, index: int, book_id: str, errors: list[str], warnings: list[str]) -> None:
    where = f"{book_id} 第 {index + 1} 条"
    if not isinstance(q, dict):
        fail(errors, f"{where}：不是对象")
        return

    qid = q.get("id")
    if not isinstance(qid, str) or not qid.strip():
        fail(errors, f"{where}：缺少 id")
    elif not re.fullmatch(r"[A-Za-z0-9_-]+", qid):
        warnings.append(f"{where}：id「{qid}」含非常规字符（建议字母/数字/下划线/短横线）")

    qtype = q.get("type")
    if qtype not in TYPE_NAMES:
        fail(errors, f"{where}：type 必须是 single / multi / judge，当前为 {qtype!r}")
        return

    if not isinstance(q.get("no"), int):
        fail(errors, f"{where}：no 必须是整数")

    stem = q.get("stem")
    if not isinstance(stem, str) or not stem.strip():
        fail(errors, f"{where}：stem 不能为空")

    options = q.get("options", [])
    if not isinstance(options, list):
        fail(errors, f"{where}：options 必须是数组")
        options = []

    keys: list[str] = []
    for oi, opt in enumerate(options):
        if not isinstance(opt, dict):
            fail(errors, f"{where} 选项 {oi + 1}：不是对象")
            continue
        key = opt.get("key")
        text = opt.get("text")
        if not isinstance(key, str) or key.upper() not in ANSWER_KEYS:
            fail(errors, f"{where} 选项 {oi + 1}：key 必须是 A–H，当前为 {key!r}")
        else:
            keys.append(key.upper())
        if not isinstance(text, str) or not text.strip():
            fail(errors, f"{where} 选项 {key or oi + 1}：text 不能为空")

    if len(set(keys)) != len(keys):
        fail(errors, f"{where}：选项 key 重复：{keys}")
    keys = sorted(set(keys))
    if options and keys != sorted(keys):
        warnings.append(f"{where}：选项未按 A–H 顺序排列")

    answer = q.get("answer")
    if qtype == "judge":
        if answer not in ("√", "×"):
            fail(errors, f"{where}：判断题 answer 必须是 √ 或 ×，当前为 {answer!r}")
        if options:
            warnings.append(f"{where}：判断题通常不需要 options，App 会自动显示正确/错误")
    else:
        if not isinstance(answer, str):
            fail(errors, f"{where}：answer 必须是字符串")
        else:
            chars = sorted(set(answer.upper().replace(" ", "")))
            if not chars:
                fail(errors, f"{where}：answer 不能为空")
            elif not set(chars) <= ANSWER_KEYS:
                fail(errors, f"{where}：answer 含非法字母：{answer!r}")
            elif not set(chars) <= set(keys):
                fail(errors, f"{where}：answer={answer!r} 不在选项 {keys} 中")
            elif qtype == "single" and len(chars) != 1:
                fail(errors, f"{where}：单选题答案必须是一个字母，当前为 {answer!r}")
            elif qtype == "multi" and len(chars) < 2:
                fail(errors, f"{where}：多选题答案至少两个字母，当前为 {answer!r}")

    page = q.get("page")
    if page is not None and not isinstance(page, (str, int)):
        fail(errors, f"{where}：page 只能是字符串/数字/空")


def check_book(book: dict, errors: list[str], warnings: list[str]) -> None:
    book_id = book.get("id")
    if not isinstance(book_id, str) or not book_id:
        fail(errors, "books.json：书目缺少 id")
        return
    if not re.fullmatch(r"[a-z0-9_]+", book_id):
        warnings.append(f"书目 {book_id}：id 建议小写字母/数字/下划线")

    for field in ("title", "shortTitle", "subtitle", "publisher", "edition", "isbn", "seal", "description"):
        if field in book and not isinstance(book[field], str):
            fail(errors, f"书目 {book_id}：{field} 必须是字符串")
    for field in ("pages", "questionCount"):
        if field in book and not isinstance(book[field], int):
            fail(errors, f"书目 {book_id}：{field} 必须是整数")

    asset = book.get("asset") or f"assets/books/{book_id}.json"
    path = asset if os.path.isabs(asset) else os.path.join(ROOT, asset)
    if not os.path.exists(path):
        fail(errors, f"书目 {book_id}：题库文件不存在：{asset}")
        return

    data = load_json(path, errors)
    if data is None:
        return
    if not isinstance(data, list):
        fail(errors, f"书目 {book_id}：题库顶层必须是数组")
        return

    declared = book.get("questionCount")
    if isinstance(declared, int) and declared != len(data):
        fail(errors, f"书目 {book_id}：questionCount={declared}，实际 {len(data)} 题")

    ids = [q.get("id") for q in data if isinstance(q, dict) and isinstance(q.get("id"), str)]
    duplicates = [qid for qid, n in Counter(ids).items() if n > 1]
    if duplicates:
        fail(errors, f"书目 {book_id}：题目 id 重复：{', '.join(duplicates[:10])}")

    nos = [
        (q.get("type"), q.get("no"))
        for q in data
        if isinstance(q, dict) and isinstance(q.get("no"), int)
    ]
    no_duplicates = [no for no, n in Counter(nos).items() if n > 1]
    if no_duplicates:
        warnings.append(
            "书目 "
            f"{book_id}：同一题型内原题号重复："
            + ", ".join(f"{TYPE_NAMES.get(t, t)} {no}" for t, no in no_duplicates[:10])
        )

    for i, q in enumerate(data):
        before = len(errors)
        check_question(q, i, book_id, errors, warnings)
        if len(errors) > before + 20:
            fail(errors, f"书目 {book_id}：错误过多，已停止逐题检查（先修前面的问题）")
            break

    types = Counter(q.get("type") for q in data if isinstance(q, dict))
    print(f"  {book_id}: {len(data)} 题  " + " / ".join(f"{TYPE_NAMES.get(k, k)} {v}" for k, v in sorted(types.items())))


def main() -> int:
    books_path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_BOOKS
    errors: list[str] = []
    warnings: list[str] = []

    data = load_json(books_path, errors)
    if data is None:
        for e in errors:
            print(f"错误：{e}")
        return 1
    if not isinstance(data, list):
        print("错误：books.json 顶层必须是数组")
        return 1

    print(f"书目清单：{books_path}（{len(data)} 本）")
    ids: list[str] = []
    for book in data:
        if isinstance(book, dict) and isinstance(book.get("id"), str):
            ids.append(book["id"])
        if isinstance(book, dict):
            check_book(book, errors, warnings)
        else:
            fail(errors, "books.json：书目项必须是对象")

    duplicates = [book_id for book_id, n in Counter(ids).items() if n > 1]
    if duplicates:
        fail(errors, f"books.json：书目 id 重复：{', '.join(duplicates)}")

    for w in warnings[:40]:
        print(f"提示：{w}")
    if len(warnings) > 40:
        print(f"提示：还有 {len(warnings) - 40} 条提示未显示")
    for e in errors:
        print(f"错误：{e}")

    if errors:
        print(f"\n结果：{len(errors)} 个错误，{len(warnings)} 个提示")
        return 1
    print(f"\n结果：通过（{len(warnings)} 个提示）")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/env python3
"""Anonymized structural validator for official WeChat/Alipay statements.

Uses only the Python standard library. It never prints counterparties, account
numbers, order numbers, descriptions, notes, or row-level data. The mobile app
does not require Python; this tool mirrors the Android native parser for source
format regression checks.
"""
from __future__ import annotations

import argparse
import csv
import re
import zipfile
import xml.etree.ElementTree as ET
from collections import Counter
from pathlib import Path

NS = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
REL_NS = {"r": "http://schemas.openxmlformats.org/package/2006/relationships"}
WB_REL = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"


def clean(value: object) -> str:
    if value is None:
        return ""
    return str(value).replace("\ufeff", "").replace("\t", "").replace("\r", "").strip()


def column_index(reference: str) -> int:
    letters = "".join(ch for ch in reference if ch.isalpha())
    value = 0
    for ch in letters.upper():
        value = value * 26 + (ord(ch) - ord("A") + 1)
    return max(0, value - 1)


def read_shared_strings(book: zipfile.ZipFile) -> list[str]:
    try:
        root = ET.fromstring(book.read("xl/sharedStrings.xml"))
    except KeyError:
        return []
    values: list[str] = []
    for item in root.findall("m:si", NS):
        values.append("".join(node.text or "" for node in item.findall(".//m:t", NS)))
    return values


def first_worksheet_path(book: zipfile.ZipFile) -> str:
    workbook = ET.fromstring(book.read("xl/workbook.xml"))
    sheet = workbook.find("m:sheets/m:sheet", NS)
    if sheet is None:
        raise ValueError("XLSX contains no worksheet")
    relation_id = sheet.attrib.get(WB_REL)
    if not relation_id:
        return "xl/worksheets/sheet1.xml"
    relations = ET.fromstring(book.read("xl/_rels/workbook.xml.rels"))
    for relation in relations.findall("r:Relationship", REL_NS):
        if relation.attrib.get("Id") == relation_id:
            target = relation.attrib.get("Target", "worksheets/sheet1.xml").lstrip("/")
            return target if target.startswith("xl/") else f"xl/{target}"
    return "xl/worksheets/sheet1.xml"


def read_xlsx_rows(path: Path) -> list[list[str]]:
    with zipfile.ZipFile(path) as book:
        shared = read_shared_strings(book)
        root = ET.fromstring(book.read(first_worksheet_path(book)))
        rows: list[list[str]] = []
        for row_node in root.findall(".//m:sheetData/m:row", NS):
            values: list[str] = []
            for cell in row_node.findall("m:c", NS):
                ref = cell.attrib.get("r", "A1")
                index = column_index(ref)
                while len(values) <= index:
                    values.append("")
                kind = cell.attrib.get("t")
                if kind == "inlineStr":
                    raw = "".join(node.text or "" for node in cell.findall(".//m:t", NS))
                else:
                    value_node = cell.find("m:v", NS)
                    raw = value_node.text if value_node is not None and value_node.text else ""
                    if kind == "s" and raw:
                        shared_index = int(raw)
                        raw = shared[shared_index] if 0 <= shared_index < len(shared) else ""
                values[index] = clean(raw)
            rows.append(values)
        return rows


def amount_value(raw: str) -> float:
    cleaned = re.sub(r"[^0-9.\-]", "", clean(raw))
    try:
        return float(cleaned or "0")
    except ValueError:
        return 0


def anonymized_stats(
    records: list[dict[str, str]],
    *,
    source: str,
    direction: str,
    amount: str,
    status: str,
    category: str,
) -> dict[str, object]:
    counts = Counter(clean(row.get(direction, "")) or "空" for row in records)
    zero_amount = sum(amount_value(row.get(amount, "")) == 0 for row in records)
    invalid_status = sum(
        any(word in clean(row.get(status, "")) for word in ("关闭", "失败", "撤销"))
        for row in records
    )
    if source == "wechat":
        refund_rows = sum(
            clean(row.get(direction, "")) == "收入"
            and ("退款" in clean(row.get(category, "")) or "退款" in clean(row.get(status, "")))
            for row in records
        )
        refunded_original_rows = sum(
            clean(row.get(direction, "")) == "支出"
            and ("退款" in clean(row.get(status, "")) or "退还" in clean(row.get(status, "")))
            for row in records
        )
    else:
        refund_rows = sum(
            "退款" in clean(row.get(category, "")) or "退款" in clean(row.get(status, ""))
            for row in records
        )
        refunded_original_rows = 0
    return {
        "records": len(records),
        "directions": dict(counts),
        "zero_amount_rows": zero_amount,
        "refund_income_rows": refund_rows,
        "refunded_original_rows": refunded_original_rows,
        "invalid_status_rows": invalid_status,
    }


def validate_wechat(path: Path) -> dict[str, object]:
    rows = [[clean(cell) for cell in row] for row in read_xlsx_rows(path)]
    header_index = next(
        index for index, row in enumerate(rows)
        if "交易时间" in row and "交易类型" in row and "收/支" in row
    )
    header = rows[header_index]
    records = [dict(zip(header, row)) for row in rows[header_index + 1:] if any(row)]
    return {
        "kind": "WeChat XLSX",
        "header_row_1_based": header_index + 1,
        "columns": header,
        **anonymized_stats(
            records,
            source="wechat",
            direction="收/支",
            amount="金额(元)",
            status="当前状态",
            category="交易类型",
        ),
    }


def decode_alipay(data: bytes) -> tuple[str, str]:
    for encoding in ("utf-8-sig", "gb18030", "gbk"):
        try:
            return data.decode(encoding), encoding
        except UnicodeDecodeError:
            pass
    raise ValueError("Unsupported CSV encoding")


def validate_alipay(path: Path) -> dict[str, object]:
    text, encoding = decode_alipay(path.read_bytes())
    rows = [[clean(cell) for cell in row] for row in csv.reader(text.splitlines())]
    header_index = next(
        index for index, row in enumerate(rows)
        if "交易时间" in row and "交易分类" in row and "收/支" in row
    )
    header = rows[header_index]
    records = [dict(zip(header, row)) for row in rows[header_index + 1:] if any(row)]
    base = anonymized_stats(
        records,
        source="alipay",
        direction="收/支",
        amount="金额",
        status="交易状态",
        category="交易分类",
    )
    inferred_investment_income = 0
    inferred_investment_amount = 0.0
    neutral_transfer_rows = 0
    explicit_valid_income = 0
    for row in records:
        direction = clean(row.get("收/支", ""))
        category = clean(row.get("交易分类", ""))
        description = clean(row.get("商品说明", ""))
        counterparty = clean(row.get("交易对方", ""))
        status = clean(row.get("交易状态", ""))
        invalid = any(word in status for word in ("关闭", "失败", "撤销"))
        text_value = f"{category}|{counterparty}|{description}"
        investment_context = any(word in text_value for word in ("投资理财", "余额宝", "货币", "基金"))
        yield_signal = any(word in text_value for word in (
            "收益发放", "收益到账", "收益结转", "利息发放", "利息到账", "分红发放", "分红到账"
        ))
        if direction == "收入" and not invalid and amount_value(row.get("金额", "")) > 0:
            explicit_valid_income += 1
        elif direction not in ("收入", "支出") and investment_context and yield_signal and not invalid:
            inferred_investment_income += 1
            inferred_investment_amount += amount_value(row.get("金额", ""))
        elif direction not in ("收入", "支出") and investment_context:
            neutral_transfer_rows += 1
    return {
        "kind": "Alipay CSV",
        "encoding": encoding,
        "header_row_1_based": header_index + 1,
        "columns": header,
        **base,
        "explicit_valid_income_rows": explicit_valid_income,
        "inferred_investment_income_rows": inferred_investment_income,
        "inferred_investment_income_amount": round(inferred_investment_amount, 2),
        "neutral_investment_transfer_rows": neutral_transfer_rows,
    }


def format_result(result: dict[str, object]) -> str:
    lines = [f"[{result['kind']}]", f"表头行（从 1 开始）：{result['header_row_1_based']}"]
    if "encoding" in result:
        lines.append(f"编码：{result['encoding']}")
    lines.extend([
        f"字段：{', '.join(result['columns'])}",
        f"明细行：{result['records']}",
        f"收支分布：{result['directions']}",
        f"零金额行：{result['zero_amount_rows']}",
        f"退款入账行：{result['refund_income_rows']}",
        f"原交易已退款/退还行：{result['refunded_original_rows']}",
        f"关闭/失败/撤销状态行：{result['invalid_status_rows']}",
    ])
    if result.get("kind") == "Alipay CSV":
        lines.extend([
            f"原文件明确且有效的收入：{result['explicit_valid_income_rows']} 行",
            f"由“不计收支”纠正为投资收益：{result['inferred_investment_income_rows']} 行，合计 {result['inferred_investment_income_amount']:.2f} 元",
            f"继续保留为中性资金划转：{result['neutral_investment_transfer_rows']} 行",
        ])
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--wechat", type=Path)
    parser.add_argument("--alipay", type=Path)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    results: list[dict[str, object]] = []
    if args.wechat:
        results.append(validate_wechat(args.wechat))
    if args.alipay:
        results.append(validate_alipay(args.alipay))
    if not results:
        parser.error("provide --wechat and/or --alipay")
    body = "\n\n".join(format_result(item) for item in results)
    body += "\n\n隐私说明：本报告仅包含表结构和汇总计数，不包含商户、账号、订单号、商品或备注。\n"
    if args.output:
        args.output.write_text(body, encoding="utf-8")
    else:
        print(body)


if __name__ == "__main__":
    main()

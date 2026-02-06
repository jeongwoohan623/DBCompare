#!/usr/bin/env python3
"""
DBCompare Python Backend
SQLite DB 비교 및 단어 검색 엔진

Usage:
    python3 db_comparator.py compare <db1> <db2>
    python3 db_comparator.py search <db> <word>
    python3 db_comparator.py lookup <db1> <db2> <pk_value>
"""

import sqlite3
import json
import sys
import os

MAX_ROWS_PER_CATEGORY = 1000


def get_connection(db_path):
    if not os.path.exists(db_path):
        raise FileNotFoundError(f"DB 파일을 찾을 수 없습니다: {db_path}")
    conn = sqlite3.connect(db_path)
    conn.row_factory = sqlite3.Row
    return conn


def get_table_names(conn):
    cursor = conn.execute(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name"
    )
    return [row[0] for row in cursor.fetchall()]


def get_primary_key(conn, table_name):
    cursor = conn.execute(f"PRAGMA table_info('{table_name}')")
    columns = cursor.fetchall()
    pk_cols = [col[1] for col in columns if col[5] > 0]
    if pk_cols:
        return pk_cols[0] if len(pk_cols) == 1 else pk_cols
    if columns:
        return columns[0][1]
    return None


def get_column_names(conn, table_name):
    cursor = conn.execute(f"PRAGMA table_info('{table_name}')")
    return [col[1] for col in cursor.fetchall()]


def get_candidate_fk_columns(conn, table_name):
    """FK 후보 컬럼 반환: _cd, _id, _key, _no 로 끝나거나 PK인 컬럼"""
    cursor = conn.execute(f"PRAGMA table_info('{table_name}')")
    cols = cursor.fetchall()
    candidates = []
    for col in cols:
        name = col[1].lower()
        if (name.endswith('_cd') or name.endswith('_id')
                or name.endswith('_key') or name.endswith('_no')
                or col[5] > 0):
            candidates.append(col[1])
    return candidates


def get_all_rows_as_dicts(conn, table_name):
    cursor = conn.execute(f"SELECT * FROM [{table_name}]")
    columns = [desc[0] for desc in cursor.description]
    rows = []
    for row in cursor.fetchall():
        rows.append(dict(zip(columns, row)))
    return columns, rows


def row_to_comparable(row_dict, columns):
    return tuple(str(row_dict.get(c, "")) for c in columns)


def serialize_row(row_dict):
    return {k: str(v) if v is not None else "" for k, v in row_dict.items()}


def find_related_records(conn, pk_value, max_depth=3):
    """주어진 PK 값으로 모든 테이블에서 연관 레코드를 BFS로 다단계 검색한다.

    depth 0: pk_value로 직접 매칭되는 테이블 검색
    depth 1+: 매칭된 레코드의 FK 후보 값으로 추가 테이블 검색
    이를 통해 word_cd → studyword_lnk → study_mas → course_info 체인을 따라감
    """
    all_related = {}
    tables = get_table_names(conn)

    # FK 후보 컬럼 캐시
    fk_cache = {}
    for table in tables:
        if table != "android_metadata":
            fk_cache[table] = get_candidate_fk_columns(conn, table)

    visited_values = {str(pk_value)}
    current_values = {str(pk_value)}

    for depth in range(max_depth + 1):
        if not current_values:
            break

        next_values = set()

        for val in current_values:
            for table in tables:
                if table == "android_metadata":
                    continue
                if table in all_related:
                    continue  # 이미 찾은 테이블은 스킵
                candidate_cols = fk_cache.get(table, [])
                if not candidate_cols:
                    continue

                for col in candidate_cols:
                    try:
                        cursor = conn.execute(
                            f"SELECT * FROM [{table}] WHERE [{col}] = ?",
                            (val,),
                        )
                        rows = cursor.fetchall()
                        if rows:
                            col_names = [desc[0] for desc in cursor.description]
                            row_dicts = [
                                {cn: str(v) if v is not None else ""
                                 for cn, v in zip(col_names, row)}
                                for row in rows
                            ]
                            all_related[table] = {
                                "match_column": col,
                                "columns": col_names,
                                "rows": row_dicts,
                            }
                            # 다음 홉을 위해 이 행들의 FK 후보 값 수집
                            for row_dict in row_dicts:
                                for fk_col in candidate_cols:
                                    fk_val = row_dict.get(fk_col, "")
                                    if fk_val and fk_val not in visited_values:
                                        next_values.add(fk_val)
                            break  # 이 테이블에서 매치 찾음
                    except sqlite3.OperationalError:
                        continue

        visited_values.update(next_values)
        current_values = next_values

    return all_related


# ─── Compare ──────────────────────────────────────────────────────────

def compare_databases(db1_path, db2_path):
    conn1 = get_connection(db1_path)
    conn2 = get_connection(db2_path)

    try:
        tables1 = set(get_table_names(conn1))
        tables2 = set(get_table_names(conn2))
        all_tables = sorted(tables1 | tables2)

        result_tables = []

        for table_name in all_tables:
            if table_name == "android_metadata":
                continue

            in_db1 = table_name in tables1
            in_db2 = table_name in tables2

            if not in_db1 or not in_db2:
                if in_db1:
                    cols1, rows1 = get_all_rows_as_dicts(conn1, table_name)
                    columns = cols1
                    added = []
                    deleted = rows1[:MAX_ROWS_PER_CATEGORY]
                    modified = []
                    db1_count = len(rows1)
                    db2_count = 0
                else:
                    cols2, rows2 = get_all_rows_as_dicts(conn2, table_name)
                    columns = cols2
                    added = rows2[:MAX_ROWS_PER_CATEGORY]
                    deleted = []
                    modified = []
                    db1_count = 0
                    db2_count = len(rows2)

                result_tables.append({
                    "table_name": table_name,
                    "db1_row_count": db1_count,
                    "db2_row_count": db2_count,
                    "added_count": len(added),
                    "deleted_count": len(deleted),
                    "modified_count": 0,
                    "truncated": False,
                    "columns": columns,
                    "primary_key": None,
                    "added": added,
                    "deleted": deleted,
                    "modified": [],
                })
                continue

            columns1, rows1 = get_all_rows_as_dicts(conn1, table_name)
            columns2, rows2 = get_all_rows_as_dicts(conn2, table_name)
            columns = columns1

            pk = get_primary_key(conn1, table_name)
            pk_str = pk if isinstance(pk, str) else (pk[0] if pk else None)

            if pk_str:
                db1_by_pk = {}
                for row in rows1:
                    key = str(row.get(pk_str, ""))
                    db1_by_pk[key] = row

                db2_by_pk = {}
                for row in rows2:
                    key = str(row.get(pk_str, ""))
                    db2_by_pk[key] = row

                pk1_set = set(db1_by_pk.keys())
                pk2_set = set(db2_by_pk.keys())

                added_keys = sorted(pk2_set - pk1_set)
                deleted_keys = sorted(pk1_set - pk2_set)
                common_keys = sorted(pk1_set & pk2_set)

                added_rows = [db2_by_pk[k] for k in added_keys]
                deleted_rows = [db1_by_pk[k] for k in deleted_keys]

                modified_rows = []
                for k in common_keys:
                    r1 = db1_by_pk[k]
                    r2 = db2_by_pk[k]
                    changed_cols = []
                    for col in columns:
                        v1 = str(r1.get(col, ""))
                        v2 = str(r2.get(col, ""))
                        if v1 != v2:
                            changed_cols.append(col)
                    if changed_cols:
                        modified_rows.append({
                            "primary_key_value": k,
                            "db1_row": serialize_row(r1),
                            "db2_row": serialize_row(r2),
                            "changed_columns": changed_cols,
                        })
            else:
                set1 = set(row_to_comparable(r, columns) for r in rows1)
                set2 = set(row_to_comparable(r, columns) for r in rows2)

                added_tuples = set2 - set1
                deleted_tuples = set1 - set2

                added_rows = [dict(zip(columns, t)) for t in added_tuples]
                deleted_rows = [dict(zip(columns, t)) for t in deleted_tuples]
                modified_rows = []

            total_added = len(added_rows)
            total_deleted = len(deleted_rows)
            total_modified = len(modified_rows)

            truncated = (
                total_added > MAX_ROWS_PER_CATEGORY
                or total_deleted > MAX_ROWS_PER_CATEGORY
                or total_modified > MAX_ROWS_PER_CATEGORY
            )

            if total_added == 0 and total_deleted == 0 and total_modified == 0:
                continue

            result_tables.append({
                "table_name": table_name,
                "db1_row_count": len(rows1),
                "db2_row_count": len(rows2),
                "added_count": total_added,
                "deleted_count": total_deleted,
                "modified_count": total_modified,
                "truncated": truncated,
                "columns": columns,
                "primary_key": pk_str,
                "added": [serialize_row(r) for r in added_rows[:MAX_ROWS_PER_CATEGORY]],
                "deleted": [serialize_row(r) for r in deleted_rows[:MAX_ROWS_PER_CATEGORY]],
                "modified": modified_rows[:MAX_ROWS_PER_CATEGORY],
            })

        return {"success": True, "tables": result_tables}

    finally:
        conn1.close()
        conn2.close()


# ─── Search ───────────────────────────────────────────────────────────

def search_word(db_path, word):
    conn = get_connection(db_path)
    try:
        results = []
        errors = []

        # tbl_word_mas 에서 기본 단어 정보 검색
        try:
            cursor = conn.execute(
                """
                SELECT wm_word_cd, wm_word_nm, wm_word_pos, wm_word_mean,
                       wm_word_phonetic
                FROM tbl_word_mas
                WHERE wm_word_nm LIKE ?
                ORDER BY wm_word_nm
                """,
                (f"%{word}%",),
            )
            word_rows = cursor.fetchall()
        except sqlite3.OperationalError as e:
            errors.append(f"tbl_word_mas 조회 실패: {e}")
            word_rows = []

        for wr in word_rows:
            word_cd = str(wr[0])
            word_nm = str(wr[1]) if wr[1] else ""
            word_pos = str(wr[2]) if wr[2] else ""
            word_mean = str(wr[3]) if wr[3] else ""
            word_phonetic = str(wr[4]) if wr[4] else ""

            # 제네릭 연관 레코드 검색: 모든 테이블에서 word_cd로 검색
            related_tables = find_related_records(conn, word_cd)

            results.append({
                "word_cd": word_cd,
                "word_nm": word_nm,
                "word_pos": word_pos,
                "word_mean": word_mean,
                "word_phonetic": word_phonetic,
                "related_tables": related_tables,
            })

        return {"success": True, "results": results, "errors": errors}

    finally:
        conn.close()


# ─── Lookup (PK 기반 전체 조회) ──────────────────────────────────────

def lookup_pk(db1_path, db2_path, pk_value):
    """두 DB에서 PK 값으로 연관된 모든 레코드를 찾는다."""
    result = {"success": True, "pk_value": pk_value, "db1": {}, "db2": {}}

    for label, db_path in [("db1", db1_path), ("db2", db2_path)]:
        conn = get_connection(db_path)
        try:
            result[label] = find_related_records(conn, pk_value)
        finally:
            conn.close()

    return result


# ─── Main ─────────────────────────────────────────────────────────────

def main():
    if len(sys.argv) < 2:
        print(json.dumps({
            "success": False,
            "error": "사용법: compare <db1> <db2> | search <db> <word> | lookup <db1> <db2> <pk>"
        }))
        sys.exit(1)

    command = sys.argv[1]

    try:
        if command == "compare":
            if len(sys.argv) < 4:
                print(json.dumps({"success": False, "error": "비교할 DB 파일 2개를 지정하세요"}))
                sys.exit(1)
            result = compare_databases(sys.argv[2], sys.argv[3])
            print(json.dumps(result, ensure_ascii=False))

        elif command == "search":
            if len(sys.argv) < 4:
                print(json.dumps({"success": False, "error": "DB 파일과 검색어를 지정하세요"}))
                sys.exit(1)
            result = search_word(sys.argv[2], sys.argv[3])
            print(json.dumps(result, ensure_ascii=False))

        elif command == "lookup":
            if len(sys.argv) < 5:
                print(json.dumps({"success": False, "error": "DB 2개와 PK 값을 지정하세요"}))
                sys.exit(1)
            result = lookup_pk(sys.argv[2], sys.argv[3], sys.argv[4])
            print(json.dumps(result, ensure_ascii=False))

        else:
            print(json.dumps({"success": False, "error": f"알 수 없는 명령: {command}"}))
            sys.exit(1)

    except Exception as e:
        print(json.dumps({"success": False, "error": str(e)}))
        sys.exit(1)


if __name__ == "__main__":
    main()

"""Shared Excel I/O helpers for the metadata dashboard.

Every tab that writes back to the master workbook needs the same three things:
read the full sheet, translate the config's ``column_id`` <-> column-index
mapping, and write the result back atomically (temp file + ``os.replace``) so a
crash mid-write can never corrupt the workbook. These primitives live here so a
fix or hardening happens once instead of in six near-identical copies.
"""

import os
import tempfile

import pandas as pd


def load_full_sheet(config: dict) -> pd.DataFrame:
    """Read the entire master sheet with its header row intact."""
    excel_path = config['excel_path']
    sheet = config['excel_interpreter_spec']['sheet_name']
    return pd.read_excel(excel_path, sheet_name=sheet, header=0, engine='openpyxl')


# Phase 2 columns the dashboard expects to exist on the working frame.
PHASE2_COLUMNS = ['ind_confirm', 'ide_python', 'ide_sql', 'txt_usecase_data',
                  'txt_usecase_visual', 'txt_usecase_automate', 'ind_session',
                  'ind_waitlist', 'ind_facilitate', 'ind_review_phasetwo']
PHASE2_INT_COLUMNS = ['ind_confirm', 'ind_facilitate', 'ind_session',
                      'ind_waitlist', 'ind_review_phasetwo']


def load_mapped_dataframe(config: dict) -> pd.DataFrame:
    """Load the dashboard's working frame from the master workbook.

    Reads only the configured ``usecols`` (header-less, skipping the header
    row), then maps each raw column index onto its ``column_id`` and keeps just
    the mapped columns, preserving the config's column order. May raise
    ``FileNotFoundError`` (missing workbook) or other read errors — the caller
    owns surfacing those to the user.
    """
    excel_path = config['excel_path']
    sheet = config['excel_interpreter_spec']['sheet_name']
    columns = config['excel_interpreter_spec']['columns']

    usecols = [col['column'] for col in columns]
    df = pd.read_excel(excel_path, sheet_name=sheet, header=None, usecols=usecols,
                       skiprows=1, engine='openpyxl')
    df.columns = [str(i) for i in usecols]

    # Map raw column indices onto their column_id.
    for col_spec in columns:
        if col_spec['column_id'] != 'skip':
            column_idx = str(col_spec['column'])
            if column_idx in df.columns:
                df[col_spec['column_id']] = df[column_idx]

    mapped_columns = [col_spec['column_id'] for col_spec in columns if col_spec['column_id'] != 'skip']
    return df[mapped_columns]


def ensure_phase2_columns(df: pd.DataFrame) -> pd.DataFrame:
    """Ensure Phase 2 columns exist with correct types. Idempotent."""
    for col in PHASE2_COLUMNS:
        if col not in df.columns:
            df[col] = 0 if col.startswith('ind_') else ''

    for col in PHASE2_INT_COLUMNS:
        if col in df.columns:
            df[col] = pd.to_numeric(df[col], errors='coerce').fillna(0).astype(int)
    return df


def build_column_id_to_index(config: dict) -> dict:
    """Map each ``column_id`` to its column index, skipping ``skip`` columns."""
    columns = config['excel_interpreter_spec']['columns']
    return {col['column_id']: col['column'] for col in columns if col['column_id'] != 'skip'}


def build_column_index_to_id(config: dict) -> dict:
    """Inverse of :func:`build_column_id_to_index`, keyed by column index."""
    return {index: col_id for col_id, index in build_column_id_to_index(config).items()}


def find_id_column_name(full_df: pd.DataFrame, config: dict) -> str:
    """Return the workbook column name that holds the ``id`` field.

    Falls back to the first column when the config has no ``id`` mapping.
    """
    id_index = build_column_id_to_index(config).get('id', 0)
    return full_df.columns[id_index]


def atomic_write_sheet(full_df: pd.DataFrame, config: dict) -> None:
    """Write ``full_df`` to the configured sheet atomically.

    The frame is written to a temp file in the same directory, then swapped in
    with ``os.replace`` so the original is never left half-written.
    """
    excel_path = config['excel_path']
    sheet = config['excel_interpreter_spec']['sheet_name']
    with tempfile.NamedTemporaryFile(delete=False, suffix='.xlsx', dir=os.path.dirname(excel_path)) as tmp_file:
        tmp_path = tmp_file.name
    with pd.ExcelWriter(tmp_path, engine='openpyxl') as writer:
        # security-exempt: the workshop reads this workbook back as its own store, so a cell keeps its exact text
        full_df.to_excel(writer, sheet_name=sheet, index=False)
    # security-exempt: excel_path comes from the operator's own config.json; no page field or URL sets it
    os.replace(tmp_path, excel_path)


def update_columns_for_ids(updates: dict, config: dict) -> None:
    """Apply targeted per-id cell updates to the master sheet, atomically.

    ``updates`` maps each row id (the value stored in the workbook's id column)
    to a ``{column_id: value}`` mapping of the cells to overwrite for that row.
    Only ``column_id``s present in the config's column map are written; ids not
    found in the sheet are skipped. This is the partial-update counterpart to
    :func:`save_dataframe_to_excel` (which rewrites whole rows), shared by every
    tab that edits a handful of cells for known ids.
    """
    full_df = load_full_sheet(config)
    column_map = build_column_id_to_index(config)
    id_column = find_id_column_name(full_df, config)

    for row_id, col_values in updates.items():
        row_mask = full_df[id_column] == row_id
        if not row_mask.any():
            continue
        full_idx = full_df[row_mask].index[0]
        for col_id, value in col_values.items():
            col_idx = column_map.get(col_id)
            if col_idx is not None and col_idx < len(full_df.columns):
                full_df.at[full_idx, full_df.columns[col_idx]] = value

    atomic_write_sheet(full_df, config)


def save_dataframe_to_excel(df: pd.DataFrame, config: dict) -> None:
    """Persist the working ``df`` (keyed by ``id``) back to the master workbook.

    Loads the full sheet, drops rows no longer present in ``df`` (handles
    deletes), updates the rows that remain and appends new ones, mapping each
    ``column_id`` back to its original workbook column, then writes atomically.
    """
    full_df = load_full_sheet(config)
    column_map = build_column_id_to_index(config)
    id_column = find_id_column_name(full_df, config)

    # Keep only rows that still exist in df (handles deletes).
    full_df = full_df[full_df[id_column].isin(df['id'])].reset_index(drop=True)

    existing_ids = set(full_df[id_column].values)
    for _, row in df.iterrows():
        row_id = row['id']
        if row_id in existing_ids:
            full_idx = full_df[full_df[id_column] == row_id].index[0]
            for col_id, value in row.items():
                if col_id in column_map:
                    full_df.at[full_idx, full_df.columns[column_map[col_id]]] = value
        else:
            new_row = {}
            for col in full_df.columns:
                if col == id_column:
                    new_row[col] = row['id']
                else:
                    col_id = next((cid for cid, cidx in column_map.items() if full_df.columns[cidx] == col), None)
                    new_row[col] = row.get(col_id) if col_id else None
            full_df = pd.concat([full_df, pd.DataFrame([new_row])], ignore_index=True)

    atomic_write_sheet(full_df, config)

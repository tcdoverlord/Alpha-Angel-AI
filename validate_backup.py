"""Check an offline backup without touching its source files."""
import shutil, sqlite3, sys, tempfile
from pathlib import Path

def check(root):
    root = Path(root)
    files = sorted(set(root.rglob('*.sqlite3')) | set(root.rglob('*.db')) | set(root.rglob('*.sqlite')))
    if not files:
        print('No SQLite database found. Files copied; database integrity not established.')
        return 2
    for path in files:
        with tempfile.TemporaryDirectory() as tmp:
            db = Path(tmp) / path.name
            shutil.copy2(path, db)
            for suffix in ('-wal','-shm'):
                side = Path(str(path)+suffix)
                if side.exists(): shutil.copy2(side, Path(str(db)+suffix))
            conn = sqlite3.connect(db)
            try:
                rows = conn.execute('PRAGMA integrity_check').fetchall()
                if rows != [('ok',)]:
                    print(f'FAIL {path.relative_to(root)}: {rows}')
                    return 1
                print(f'PASS {path.relative_to(root)}')
            finally: conn.close()
    return 0

if __name__ == '__main__':
    raise SystemExit(check(sys.argv[1]))

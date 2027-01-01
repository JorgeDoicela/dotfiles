#!/usr/bin/env python3
# ==============================================================================
# SELECTOR DINÁMICO DE LIBROS Y ESTUDIO PARA SIOYEK (HYPRLAND / ROFI)
# ==============================================================================
# - Interfaz Fullscreen con pestañas superiores generadas DINÁMICAMENTE
# - Cada subcarpeta detectada en disco se convierte automáticamente en una pestaña
# - Filtrado y búsqueda instantánea sin mezclar categorías
# ==============================================================================
import json
import os
import sys
import shutil
import sqlite3
import subprocess

home = os.path.expanduser("~")
db_local = os.path.join(home, ".local/share/sioyek/local.db")
db_shared = os.path.join(home, ".local/share/sioyek/shared.db")

dir_libros = os.path.join(home, "Documentos/Libros")
dir_cristianos = os.path.join(home, "Documentos/Libros cristianos")
search_dirs = [dir_libros, dir_cristianos]
valid_extensions = (".pdf", ".epub", ".djvu")


def open_target_book(book_path):
    """Abre el libro seleccionado en Sioyek o visor predeterminado de forma desacoplada."""
    if not book_path or not os.path.isfile(book_path):
        sys.exit(0)
    viewer = "sioyek" if shutil.which("sioyek") else "xdg-open"
    # Desacoplar por completo el visor de los descriptores de archivo (pipes) de Rofi
    # para evitar que Rofi quede bloqueado esperando EOF en stdout/stderr
    subprocess.Popen(
        [viewer, book_path],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
        close_fds=True,
    )
    try:
        sys.stdout.close()
        sys.stderr.close()
    except Exception:
        pass
    # Forzar el cierre inmediato y limpio de Rofi para liberar el foco y el layer surface
    subprocess.Popen(
        ["pkill", "-x", "rofi"],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    sys.exit(0)


def get_recent_books():
    """Obtiene los últimos libros leídos desde el historial SQLite de Sioyek."""
    recent = []
    seen = set()
    if os.path.isfile(db_local) and os.path.isfile(db_shared):
        try:
            con = sqlite3.connect(db_local)
            con.execute(f'ATTACH DATABASE "{db_shared}" AS shared')
            query = """
            SELECT d.path, s.last_access_time
            FROM document_hash d
            JOIN shared.opened_books s ON d.hash = s.path
            ORDER BY s.last_access_time DESC
            LIMIT 14
            """
            for path, _ in con.execute(query):
                if os.path.isfile(path) and path not in seen:
                    title = os.path.splitext(os.path.basename(path))[0].replace("\n", " ")
                    parent_dir = os.path.basename(os.path.dirname(path))
                    tag = f" [{parent_dir}]" if parent_dir not in ("Libros", "Libros cristianos") else ""
                    recent.append((f"[Reciente] {title}{tag}", path))
                    seen.add(path)
        except Exception:
            pass
    return recent


def scan_directory(target_dir, is_recursive=True):
    """Escanea un directorio y devuelve tuplas (display_text, full_path)."""
    results = []
    if not os.path.isdir(target_dir):
        return results

    visited_dirs = set()

    for root, dirs, files in os.walk(target_dir, followlinks=True):
        real_root = os.path.realpath(root)
        if real_root in visited_dirs:
            dirs[:] = []
            continue
        visited_dirs.add(real_root)

        dirs[:] = [d for d in dirs if not d.startswith(".")]

        rel_dir = os.path.relpath(root, target_dir)
        tag = f" [{rel_dir}]" if (rel_dir != "." and is_recursive) else ""

        for f in files:
            if f.startswith("."):
                continue
            if f.lower().endswith(valid_extensions):
                full_path = os.path.join(root, f)
                title = os.path.splitext(f)[0].replace("\n", " ")
                results.append((f"{title}{tag}", full_path))

        if not is_recursive:
            break

    return results


def print_items(items, prompt=None):
    """Imprime los elementos con metadatos de Rofi manejando broken pipes."""
    try:
        if prompt:
            clean_prompt = prompt.replace("\x00", "").replace("\x1f", "").replace("\n", " ")
            print(f"\0prompt\x1f{clean_prompt}")
        for display, info in items:
            clean_display = display.replace("\x00", "").replace("\x1f", "")
            print(f"{clean_display}\0info\x1f{info}")
        sys.stdout.flush()
    except BrokenPipeError:
        sys.exit(0)


def list_categories():
    """Lista todas las subcarpetas con libros y su conteo para navegacion drill-down."""
    categories = []
    library_labels = [
        (dir_libros, "Libros"),
        (dir_cristianos, "Cristianos"),
    ]
    for sdir, lib_tag in library_labels:
        if not os.path.isdir(sdir):
            continue
        sub_entries = []
        try:
            with os.scandir(sdir) as it:
                for entry in it:
                    if entry.is_dir() and not entry.name.startswith("."):
                        books = scan_directory(entry.path, is_recursive=True)
                        if books:
                            sub_entries.append((entry.name, entry.path, len(books)))
        except Exception:
            pass
        sub_entries.sort(key=lambda x: x[0].lower())
        for name, path, count in sub_entries:
            categories.append((f"[{lib_tag}] {name} ({count})", f"cat:{path}"))
    return categories


def handle_mode_dispatch():
    """Maneja las peticiones de datos de cada modo o la selección de un libro/categoría."""
    rofi_info = os.environ.get("ROFI_INFO", "").strip()
    if rofi_info.startswith("book:"):
        open_target_book(rofi_info[5:])
    elif rofi_info.startswith("cat:"):
        target_dir = rofi_info[4:]
        if os.path.isdir(target_dir):
            books = scan_directory(target_dir, is_recursive=True)
            books.sort(key=lambda x: x[0].lower())
            items = [("← Volver a Categorías", "back:categories")]
            items.extend((display, f"book:{path}") for display, path in books)
            folder_name = os.path.basename(target_dir)
            if len(folder_name) > 28:
                folder_name = folder_name[:27] + "…"
            print_items(items, prompt=folder_name)
            return
    elif rofi_info == "back:categories":
        print_items(list_categories(), prompt="Categorías")
        return

    mode = sys.argv[2] if len(sys.argv) >= 3 else "all"

    if mode == "recent":
        print_items([(d, f"book:{p}") for d, p in get_recent_books()])
    elif mode == "lib-libros":
        books = scan_directory(dir_libros, is_recursive=True)
        books.sort(key=lambda x: x[0].lower())
        print_items([(d, f"book:{p}") for d, p in books])
    elif mode == "lib-cristianos":
        books = scan_directory(dir_cristianos, is_recursive=True)
        books.sort(key=lambda x: x[0].lower())
        print_items([(d, f"book:{p}") for d, p in books])
    elif mode == "categories":
        print_items(list_categories(), prompt="Categorías")
    else:  # "all"
        all_items = []
        seen = set()

        # Recientes primero
        for display, path in get_recent_books():
            all_items.append((display, f"book:{path}"))
            seen.add(path)

        # Toda la biblioteca
        books_list = []
        for sdir in search_dirs:
            if not os.path.isdir(sdir):
                continue
            base_name = os.path.basename(sdir)
            for display, path in scan_directory(sdir, is_recursive=True):
                if path not in seen:
                    rel = os.path.relpath(path, sdir)
                    parent = os.path.dirname(rel)
                    tag = f" [{base_name} » {parent}]" if parent and parent != "." else f" [{base_name}]"
                    title = os.path.splitext(os.path.basename(path))[0].replace("\n", " ")
                    books_list.append((f"{title}{tag}", f"book:{path}"))
                    seen.add(path)

        books_list.sort(key=lambda x: x[0].lower())
        all_items.extend(books_list)
        print_items(all_items)


def build_dynamic_modes(script_path):
    """Genera 5 pestañas fijas y legibles con navegación drill-down para todas las subcategorías."""
    modes = [
        f"Todos:{script_path} --mode all",
        f"Recientes:{script_path} --mode recent",
        f"Libros:{script_path} --mode lib-libros",
        f"Cristianos:{script_path} --mode lib-cristianos",
        f"Categorías:{script_path} --mode categories",
    ]
    return ",".join(modes)


def main():
    # Si fue invocado por Rofi para un modo específico
    if len(sys.argv) >= 2 and sys.argv[1] == "--mode":
        handle_mode_dispatch()
        return

    # Invocación principal (al presionar Super + L)
    script_path = os.path.expanduser("~/.local/bin/selector-libros.sh")
    if not os.path.isfile(script_path):
        script_path = os.path.abspath(__file__)

    theme_path = os.path.expanduser("~/.config/rofi/books.rasi")
    if not os.path.isfile(theme_path):
        repo_theme = os.path.expanduser("~/dotfiles/raw_configs/rofi/books.rasi")
        if os.path.isfile(repo_theme):
            theme_path = repo_theme
        else:
            theme_path = os.path.expanduser("~/.config/rofi/config.rasi")

    modes_arg = build_dynamic_modes(script_path)

    rofi_cmd = [
        "rofi",
        "-show", "Todos",
        "-modes", modes_arg,
        "-theme", theme_path,
    ]

    # Compensación dinámica del margen izquierdo reservado (addreserved) del monitor activo en Hyprland
    if shutil.which("hyprctl"):
        try:
            proc = subprocess.run(
                ["hyprctl", "monitors", "-j"],
                capture_output=True,
                text=True,
                timeout=1,
                check=False,
            )
            if proc.returncode == 0 and proc.stdout:
                monitors = json.loads(proc.stdout)
                for mon in monitors:
                    if mon.get("focused"):
                        reserved = mon.get("reserved") or [0, 0, 0, 0]
                        reserved_left = int(reserved[0]) if reserved else 0
                        if reserved_left > 0:
                            rofi_cmd.extend([
                                "-theme-str",
                                f"window {{ padding: 0px 0px 0px {reserved_left}px; }}",
                            ])
                        break
        except (OSError, ValueError, subprocess.SubprocessError):
            pass

    os.execvp("rofi", rofi_cmd)


if __name__ == "__main__":
    main()
